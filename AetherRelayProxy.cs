using System;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.Collections;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Net.WebSockets;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;
using System.Runtime.InteropServices;

public sealed class AetherRelayProxy : IDisposable
{
    public const int Port = 18775;
    private const int InternetOptionSettingsChanged = 39;
    private const int InternetOptionRefresh = 37;

    [DllImport("wininet.dll", SetLastError = true)]
    private static extern bool InternetSetOption(IntPtr internet, int option, IntPtr buffer, int bufferLength);

    public static void RefreshSystemProxySettings()
    {
        InternetSetOption(IntPtr.Zero, InternetOptionSettingsChanged, IntPtr.Zero, 0);
        InternetSetOption(IntPtr.Zero, InternetOptionRefresh, IntPtr.Zero, 0);
    }

    private readonly Uri fallbackEndpoint;
    private readonly Uri workerEndpoint;
    private readonly string key;
    private readonly HashSet<string> routedDomains;
    private readonly HashSet<string> renderOnlyDomains;
    private readonly HashSet<string> directDomains;
    private readonly Queue logQueue;
    private readonly TcpListener listener = new TcpListener(IPAddress.Loopback, Port);
    private readonly CancellationTokenSource shutdown = new CancellationTokenSource();
    private readonly SemaphoreSlim slots = new SemaphoreSlim(24);
    private readonly ConcurrentDictionary<string, DateTime> workerRetryAfter = new ConcurrentDictionary<string, DateTime>(StringComparer.OrdinalIgnoreCase);

    public static Uri Validate(string address, string secret)
    {
        return ValidateEndpoint(address, secret, "Enter the Render fallback HTTPS address, with no key in the URL.");
    }

    public static Uri ValidateWorker(string address, string secret)
    {
        if (String.IsNullOrWhiteSpace(address)) return null;
        return ValidateEndpoint(address, secret, "Enter the Cloudflare Worker HTTPS address, with no key in the URL.");
    }

    private static Uri ValidateEndpoint(string address, string secret, string message)
    {
        Uri uri;
        if (!Uri.TryCreate((address ?? String.Empty).Trim(), UriKind.Absolute, out uri) ||
            (uri.Scheme != "https" && uri.Scheme != "wss") ||
            uri.HostNameType != UriHostNameType.Dns || uri.UserInfo.Length != 0 ||
            uri.Query.Length != 0 || uri.Fragment.Length != 0 ||
            (uri.AbsolutePath != "/" && uri.AbsolutePath != "/tunnel"))
            throw new ArgumentException(message);
        if (!Regex.IsMatch(secret ?? String.Empty, @"\A[A-Za-z0-9_-]{32,128}\z"))
            throw new ArgumentException("Enter the 32–128 character relay secret from your hosting settings.");
        return new UriBuilder(uri) { Scheme = "wss", Port = uri.Port, Path = "/tunnel" }.Uri;
    }

    public AetherRelayProxy(string fallbackAddress, string workerAddress, string secret, string domainsPath,
        string customDomainsPath, string defaultDirectDomainsPath, string directDomainsPath,
        string renderOnlyDomainsPath, Queue logQueue)
    {
        fallbackEndpoint = Validate(fallbackAddress, secret);
        workerEndpoint = ValidateWorker(workerAddress, secret);
        key = secret;
        routedDomains = LoadDomains(domainsPath);
        routedDomains.UnionWith(LoadDomains(customDomainsPath));
        renderOnlyDomains = LoadDomains(renderOnlyDomainsPath);
        directDomains = LoadDomains(defaultDirectDomainsPath);
        directDomains.UnionWith(LoadDomains(directDomainsPath));
        this.logQueue = logQueue;
        ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
        listener.Server.ExclusiveAddressUse = true;
        listener.Start(24);
        Task.Run((Func<Task>)AcceptClients);
    }

    private static HashSet<string> LoadDomains(string path)
    {
        var result = new HashSet<string>(StringComparer.OrdinalIgnoreCase);
        if (File.Exists(path))
        {
            foreach (string line in File.ReadAllLines(path))
            {
                string domain = line.Trim().TrimEnd('.').ToLowerInvariant();
                if (domain.Length == 0 || domain.StartsWith("#", StringComparison.Ordinal)) continue;
                if (Uri.CheckHostName(domain) == UriHostNameType.Dns) result.Add(domain);
            }
        }
        return result;
    }

    private static bool MatchesDomain(string host, HashSet<string> domains)
    {
        string name = host.TrimEnd('.');
        foreach (string domain in domains)
            if (name.Equals(domain, StringComparison.OrdinalIgnoreCase) ||
                name.EndsWith("." + domain, StringComparison.OrdinalIgnoreCase)) return true;
        return false;
    }

    public static void VerifyCredentials(string address, string secret)
    {
        Uri endpoint = Validate(address, secret);
        ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
        var check = new UriBuilder(endpoint) { Scheme = "https", Port = endpoint.Port, Path = "/check" };
        var request = (HttpWebRequest)WebRequest.Create(check.Uri);
        request.Proxy = new WebProxy();
        request.AllowAutoRedirect = false;
        request.Timeout = 90000;
        request.Headers[HttpRequestHeader.Authorization] = "Bearer " + secret;
        try
        {
            using (var response = (HttpWebResponse)request.GetResponse())
            {
                if (response.StatusCode == HttpStatusCode.NoContent && response.Headers["X-AetherRelay-Check"] == "1") return;
            }
        }
        catch (WebException error)
        {
            using (var response = error.Response as HttpWebResponse)
            {
                if (response != null && response.StatusCode == HttpStatusCode.Unauthorized && response.Headers["X-AetherRelay-Check"] == "1")
                    throw new InvalidOperationException("Render rejected the key. Check TUNNEL_KEY in the service settings.");
                if (response != null && response.StatusCode == HttpStatusCode.NotFound)
                    throw new InvalidOperationException("Render relay key check is missing. Redeploy the latest relay files.");
            }
            throw new InvalidOperationException("Could not reach the Render fallback securely. Check its URL and deployment status.");
        }
        throw new InvalidOperationException("Render did not return a valid AetherRoute key check.");
    }

    public static void VerifyWorker(string address, string secret)
    {
        if (String.IsNullOrWhiteSpace(address)) return;
        Uri endpoint = ValidateWorker(address, secret);
        var check = new UriBuilder(endpoint) { Scheme = "https", Port = endpoint.Port, Path = "/check", Query = String.Empty };
        var request = (HttpWebRequest)WebRequest.Create(check.Uri);
        request.Proxy = new WebProxy();
        request.AllowAutoRedirect = false;
        request.Timeout = 10000;
        request.Headers[HttpRequestHeader.Authorization] = "Bearer " + secret;
        try
        {
            using (var response = (HttpWebResponse)request.GetResponse())
                if (response.StatusCode == HttpStatusCode.NoContent && response.Headers["X-AetherRelay-Check"] == "1") return;
        }
        catch (WebException error)
        {
            using (var response = error.Response as HttpWebResponse)
            {
                if (response != null && response.StatusCode == HttpStatusCode.Unauthorized)
                    throw new InvalidOperationException("Cloudflare Worker rejected TUNNEL_KEY. Set the same secret in Cloudflare and Render.");
            }
            throw new InvalidOperationException("Could not verify the Cloudflare Worker. Check its URL, secret, and deployment.");
        }
        throw new InvalidOperationException("Cloudflare Worker key check did not return the expected response.");
    }

    private async Task AcceptClients()
    {
        while (!shutdown.IsCancellationRequested)
        {
            TcpClient client;
            try { client = await listener.AcceptTcpClientAsync().ConfigureAwait(false); }
            catch (SocketException) { return; }
            catch (ObjectDisposedException) { return; }
            if (slots.Wait(0)) StartClient(client);
            else client.Close();
        }
    }

    private void StartClient(TcpClient client) { Task.Run(() => Serve(client)); }

    private async Task Serve(TcpClient client)
    {
        try
        {
            using (client)
            using (shutdown.Token.Register(client.Close))
            {
                NetworkStream local = client.GetStream();
                string request;
                using (var timeout = CancellationTokenSource.CreateLinkedTokenSource(shutdown.Token))
                {
                    timeout.CancelAfter(TimeSpan.FromSeconds(10));
                    request = await ReadRequest(local, timeout.Token).ConfigureAwait(false);
                }
                Match target = Regex.Match(request, @"\ACONNECT ([a-z0-9.-]+):([0-9]{1,5}) HTTP/1\.[01]\r\n", RegexOptions.IgnoreCase);
                int port;
                string host = target.Success ? target.Groups[1].Value.TrimEnd('.').ToLowerInvariant() : String.Empty;
                if (!target.Success || Uri.CheckHostName(host) != UriHostNameType.Dns ||
                    !Int32.TryParse(target.Groups[2].Value, out port) || port < 1 || port > 65535)
                {
                    await Reply(local, "405 Method Not Allowed", shutdown.Token).ConfigureAwait(false);
                    return;
                }

                bool renderOnly = MatchesDomain(host, renderOnlyDomains);
                bool gameRoute = (MatchesDomain(host, routedDomains) || renderOnly) && !MatchesDomain(host, directDomains);
                bool relay = (port == 80 || port == 443 || port == 5223) &&
                    !MatchesDomain(host, directDomains) && (gameRoute || workerEndpoint != null);
                if (relay)
                {
                    ClientWebSocket remote = await ConnectRelay(host, port, gameRoute, renderOnly).ConfigureAwait(false);
                    if (remote == null)
                    {
                        await Reply(local, "502 Bad Gateway", shutdown.Token).ConfigureAwait(false);
                        return;
                    }
                    using (remote)
                    {
                        await Reply(local, "200 Connection Established", shutdown.Token).ConfigureAwait(false);
                        await BridgeWebSocket(local, remote).ConfigureAwait(false);
                    }
                }
                else
                {
                    using (var remote = new TcpClient())
                    {
                        Task connect = remote.ConnectAsync(host, port);
                        Task done = await Task.WhenAny(connect, Task.Delay(TimeSpan.FromSeconds(5), shutdown.Token)).ConfigureAwait(false);
                        if (done != connect)
                        {
                            await Reply(local, "504 Gateway Timeout", shutdown.Token).ConfigureAwait(false);
                            return;
                        }
                        await connect.ConfigureAwait(false);
                        remote.NoDelay = true;
                        await Reply(local, "200 Connection Established", shutdown.Token).ConfigureAwait(false);
                        await BridgeTcp(local, remote.GetStream()).ConfigureAwait(false);
                    }
                }
            }
        }
        catch (IOException) { }
        catch (SocketException) { }
        catch (WebSocketException) { }
        catch (OperationCanceledException) { }
        catch (InvalidOperationException) { }
        catch (AggregateException) { }
        finally { slots.Release(); }
    }

    private async Task<ClientWebSocket> ConnectRelay(string host, int port, bool renderFirst, bool renderOnly)
    {
        if (renderFirst)
        {
            ClientWebSocket render = await ConnectRender(host, port).ConfigureAwait(false);
            if (render != null) return render;
            if (renderOnly)
            {
                if (logQueue != null) logQueue.Enqueue("[RN-WSS] Render unavailable; Cloudflare skipped for " + host);
                return null;
            }
            if (workerEndpoint == null) return null;
            if (logQueue != null) logQueue.Enqueue("[CF-WSS] game fallback for " + host);
            return await ConnectWorker(host, port).ConfigureAwait(false);
        }

        if (workerEndpoint == null) return null;
        return await ConnectWorker(host, port).ConfigureAwait(false);
    }

    private async Task<ClientWebSocket> ConnectWorker(string host, int port)
    {
        DateTime retryAt;
        if (workerRetryAfter.TryGetValue(host, out retryAt))
        {
            if (retryAt > DateTime.UtcNow) return null;
            DateTime ignored;
            workerRetryAfter.TryRemove(host, out ignored);
        }
        ClientWebSocket worker = new ClientWebSocket();
        worker.Options.Proxy = new WebProxy();
        worker.Options.KeepAliveInterval = TimeSpan.FromSeconds(25);
        worker.Options.SetRequestHeader("Authorization", "Bearer " + key);
        try
        {
            var uri = new UriBuilder(workerEndpoint) { Query = "host=" + Uri.EscapeDataString(host) + "&port=" + port };
            using (var timeout = CancellationTokenSource.CreateLinkedTokenSource(shutdown.Token))
            {
                timeout.CancelAfter(TimeSpan.FromSeconds(6));
                await worker.ConnectAsync(uri.Uri, timeout.Token).ConfigureAwait(false);
            }
            if (logQueue != null) logQueue.Enqueue("[CF-WSS] " + host + ":" + port);
            return worker;
        }
        catch
        {
            worker.Dispose();
            workerRetryAfter[host] = DateTime.UtcNow.AddSeconds(30);
            return null;
        }
    }

    private async Task<ClientWebSocket> ConnectRender(string host, int port)
    {
        ClientWebSocket fallback = new ClientWebSocket();
        fallback.Options.Proxy = new WebProxy();
        fallback.Options.KeepAliveInterval = TimeSpan.FromSeconds(25);
        fallback.Options.SetRequestHeader("Authorization", "Bearer " + key);
        try
        {
            var uri = new UriBuilder(fallbackEndpoint) { Query = "host=" + Uri.EscapeDataString(host) + "&port=" + port };
            using (var timeout = CancellationTokenSource.CreateLinkedTokenSource(shutdown.Token))
            {
                timeout.CancelAfter(TimeSpan.FromSeconds(20));
                await fallback.ConnectAsync(uri.Uri, timeout.Token).ConfigureAwait(false);
            }
            if (logQueue != null) logQueue.Enqueue("[RN-WSS] game " + host + ":" + port);
            return fallback;
        }
        catch
        {
            fallback.Dispose();
            return null;
        }
    }

    private async Task BridgeWebSocket(NetworkStream local, ClientWebSocket remote)
    {
        using (var connection = CancellationTokenSource.CreateLinkedTokenSource(shutdown.Token))
        {
            Task upload = Upload(local, remote, connection.Token);
            Task download = Download(remote, local, connection.Token);
            await Task.WhenAny(upload, download).ConfigureAwait(false);
            connection.Cancel();
            remote.Abort();
            try { await Task.WhenAll(upload, download).ConfigureAwait(false); } catch { }
        }
    }

    private async Task BridgeTcp(NetworkStream local, NetworkStream remote)
    {
        using (var connection = CancellationTokenSource.CreateLinkedTokenSource(shutdown.Token))
        {
            Task upload = Copy(local, remote, connection.Token);
            Task download = Copy(remote, local, connection.Token);
            await Task.WhenAny(upload, download).ConfigureAwait(false);
            connection.Cancel();
            try { await Task.WhenAll(upload, download).ConfigureAwait(false); } catch { }
        }
    }

    private static async Task<string> ReadRequest(NetworkStream stream, CancellationToken token)
    {
        var buffer = new byte[8192];
        for (int i = 0; i < buffer.Length; i++)
        {
            if (await stream.ReadAsync(buffer, i, 1, token).ConfigureAwait(false) == 0) break;
            if (i >= 3 && buffer[i - 3] == 13 && buffer[i - 2] == 10 && buffer[i - 1] == 13 && buffer[i] == 10)
                return Encoding.ASCII.GetString(buffer, 0, i + 1);
        }
        return String.Empty;
    }

    private static Task Reply(NetworkStream stream, string status, CancellationToken token)
    {
        byte[] bytes = Encoding.ASCII.GetBytes("HTTP/1.1 " + status + "\r\n\r\n");
        return stream.WriteAsync(bytes, 0, bytes.Length, token);
    }

    private static async Task Upload(NetworkStream local, ClientWebSocket remote, CancellationToken token)
    {
        var bytes = new byte[16384];
        int count;
        while ((count = await local.ReadAsync(bytes, 0, bytes.Length, token).ConfigureAwait(false)) > 0)
            await remote.SendAsync(new ArraySegment<byte>(bytes, 0, count), WebSocketMessageType.Binary, true, token).ConfigureAwait(false);
    }

    private static async Task Download(ClientWebSocket remote, NetworkStream local, CancellationToken token)
    {
        var bytes = new byte[16384];
        while (true)
        {
            var part = await remote.ReceiveAsync(new ArraySegment<byte>(bytes), token).ConfigureAwait(false);
            if (part.MessageType != WebSocketMessageType.Binary || part.Count == 0) return;
            await local.WriteAsync(bytes, 0, part.Count, token).ConfigureAwait(false);
        }
    }

    private static async Task Copy(NetworkStream source, NetworkStream destination, CancellationToken token)
    {
        var bytes = new byte[16384];
        int count;
        while ((count = await source.ReadAsync(bytes, 0, bytes.Length, token).ConfigureAwait(false)) > 0)
            await destination.WriteAsync(bytes, 0, count, token).ConfigureAwait(false);
    }

    public void Dispose()
    {
        shutdown.Cancel();
        listener.Stop();
    }
}

public sealed class AetherRelayCredentialCheck
{
    private readonly string address;
    private readonly string workerAddress;
    private readonly string secret;
    private readonly Task completion;

    public string RenderFailure { get; private set; }
    public string WorkerFailure { get; private set; }
    public bool IsCompleted { get { return completion.IsCompleted; } }

    public AetherRelayCredentialCheck(string renderAddress, string cloudflareAddress, string relaySecret)
    {
        address = renderAddress;
        workerAddress = cloudflareAddress;
        secret = relaySecret;
        completion = Task.Run((Action)Run);
    }

    private void Run()
    {
        RenderFailure = String.Empty;
        WorkerFailure = String.Empty;
        if (!String.IsNullOrWhiteSpace(workerAddress))
        {
            try { AetherRelayProxy.VerifyWorker(workerAddress, secret); }
            catch (Exception error) { WorkerFailure = error.GetBaseException().Message; }
        }
        try { AetherRelayProxy.VerifyCredentials(address, secret); }
        catch (Exception error) { RenderFailure = error.GetBaseException().Message; }
    }

    public void Complete()
    {
        completion.GetAwaiter().GetResult();
    }
}
