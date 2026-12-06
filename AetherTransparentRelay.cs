using System;
using System.Collections;
using System.Collections.Concurrent;
using System.Collections.Generic;
using System.IO;
using System.Linq;
using System.Net;
using System.Net.Sockets;
using System.Net.WebSockets;
using System.Text;
using System.Text.RegularExpressions;
using System.Threading;
using System.Threading.Tasks;

// Transparent DNS/TLS relay used by Wi-Fi-only mode. It does not configure
// Windows' HTTP proxy. Selected DNS answers point to loopback, where TLS SNI
// identifies the real destination and the stream is carried over WSS.
public sealed class AetherTransparentRelay : IDisposable
{
    private readonly Uri renderEndpoint;
    private readonly Uri workerEndpoint;
    private readonly string key;
    private readonly HashSet<string> routedDomains;
    private readonly HashSet<string> renderOnlyDomains;
    private readonly HashSet<string> cloudflareOnlyDomains;
    private readonly HashSet<string> directDomains;
    private readonly string[] upstreamDns;
    private readonly Queue logQueue;
    private readonly UdpClient dnsServer;
    private UdpClient dnsServerV6;
    private readonly TcpListener httpListener = new TcpListener(IPAddress.Loopback, 80);
    private readonly TcpListener tlsListener = new TcpListener(IPAddress.Loopback, 443);
    private readonly TcpListener altTlsListener = new TcpListener(IPAddress.Loopback, 5223);
    private readonly CancellationTokenSource shutdown = new CancellationTokenSource();
    private readonly CancellationToken shutdownToken;
    private readonly SemaphoreSlim slots = new SemaphoreSlim(128);
    private readonly ConcurrentDictionary<string, DateTime> workerRetryAfter = new ConcurrentDictionary<string, DateTime>(StringComparer.OrdinalIgnoreCase);
    private readonly object dnsSendLock = new object();
    private int disposed;
    private bool httpListenerStarted;
    public bool Ipv6DnsAvailable { get; private set; }

    static AetherTransparentRelay()
    {
        try
        {
            ServicePointManager.SecurityProtocol = (SecurityProtocolType)3072 | (SecurityProtocolType)12288;
        }
        catch
        {
            ServicePointManager.SecurityProtocol = SecurityProtocolType.Tls12;
        }
        ServicePointManager.DefaultConnectionLimit = 128;
        ServicePointManager.Expect100Continue = false;
    }

    public static Uri Validate(string address, string secret)
    {
        return ValidateEndpoint(address, secret, "Enter the Render relay HTTPS address, with no key in the URL.");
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

    public static void VerifyCredentials(string address, string secret)
    {
        Uri endpoint = Validate(address, secret);
        var check = new UriBuilder(endpoint) { Scheme = "https", Port = endpoint.Port, Path = "/check", Query = String.Empty };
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
            throw new InvalidOperationException("Could not reach the Render relay securely. Check its URL and deployment status.");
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

    public AetherTransparentRelay(string renderAddress, string workerAddress, string secret,
        string domainsPath, string customDomainsPath, string defaultDirectDomainsPath,
        string directDomainsPath, string renderOnlyDomainsPath, string cloudflareOnlyDomainsPath,
        string[] upstreamDnsServers,
        Queue logQueue)
    {
        shutdownToken = shutdown.Token;
        renderEndpoint = Validate(renderAddress, secret);
        workerEndpoint = ValidateWorker(workerAddress, secret);
        key = secret;
        routedDomains = LoadDomains(domainsPath);
        routedDomains.UnionWith(LoadDomains(customDomainsPath));
        renderOnlyDomains = LoadDomains(renderOnlyDomainsPath);
        cloudflareOnlyDomains = LoadDomains(cloudflareOnlyDomainsPath);
        directDomains = LoadDomains(defaultDirectDomainsPath);
        directDomains.UnionWith(LoadDomains(directDomainsPath));
        upstreamDns = (upstreamDnsServers ?? new string[0])
            .Where(IsIPv4Address).Distinct(StringComparer.OrdinalIgnoreCase).ToArray();
        this.logQueue = logQueue;

        dnsServer = new UdpClient(new IPEndPoint(IPAddress.Loopback, 53));
        try
        {
            dnsServerV6 = new UdpClient(new IPEndPoint(IPAddress.IPv6Loopback, 53));
            Ipv6DnsAvailable = true;
        }
        catch (Exception error)
        {
            Log("IPv6 local DNS listener unavailable: " + error.GetBaseException().Message);
        }
        try
        {
            try
            {
                httpListener.Start(128);
                httpListenerStarted = true;
            }
            catch (SocketException error)
            {
                Log("Local TCP port 80 is busy; HTTP-only destinations will stay unavailable: " + error.Message);
            }
            tlsListener.Start(128);
            altTlsListener.Start(128);
        }
        catch
        {
            dnsServer.Close();
            if (dnsServerV6 != null) dnsServerV6.Close();
            httpListener.Stop();
            tlsListener.Stop();
            altTlsListener.Stop();
            throw;
        }

        Task.Run(() => DnsLoop(dnsServer));
        if (dnsServerV6 != null) Task.Run(() => DnsLoop(dnsServerV6));
        if (httpListenerStarted) Task.Run(() => AcceptClients(httpListener, 80));
        Task.Run(() => AcceptClients(tlsListener, 443));
        Task.Run(() => AcceptClients(altTlsListener, 5223));
        Log("Local DNS/TLS relay ready on 127.0.0.1 (DNS 53, TCP 80/443/5223); Windows HTTP proxy unchanged.");
    }

    private static bool IsIPv4Address(string value)
    {
        IPAddress address;
        return IPAddress.TryParse(value, out address) && address.AddressFamily == AddressFamily.InterNetwork &&
            !IPAddress.IsLoopback(address) && !address.Equals(IPAddress.Any);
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
        if (String.IsNullOrWhiteSpace(host)) return false;
        string name = host.TrimEnd('.');
        foreach (string domain in domains)
            if (name.Equals(domain, StringComparison.OrdinalIgnoreCase) ||
                name.EndsWith("." + domain, StringComparison.OrdinalIgnoreCase)) return true;
        return false;
    }

    private bool IsRelayEndpoint(string host)
    {
        return String.Equals(host, renderEndpoint.Host, StringComparison.OrdinalIgnoreCase) ||
            (workerEndpoint != null && String.Equals(host, workerEndpoint.Host, StringComparison.OrdinalIgnoreCase));
    }

    private bool IsDirect(string host) { return MatchesDomain(host, directDomains); }

    private bool ShouldRelayDns(string host)
    {
        if (String.IsNullOrWhiteSpace(host) || IsDirect(host) || IsRelayEndpoint(host) || IsLocalHostName(host)) return false;
        if (MatchesDomain(host, cloudflareOnlyDomains)) return workerEndpoint != null;
        return MatchesDomain(host, routedDomains) || MatchesDomain(host, renderOnlyDomains);
    }

    private static bool IsLocalHostName(string host)
    {
        string name = host.TrimEnd('.');
        return name.IndexOf('.') < 0 || name.EndsWith(".local", StringComparison.OrdinalIgnoreCase) ||
            name.EndsWith(".localhost", StringComparison.OrdinalIgnoreCase) ||
            name.EndsWith(".lan", StringComparison.OrdinalIgnoreCase) ||
            name.EndsWith(".home.arpa", StringComparison.OrdinalIgnoreCase);
    }

    private void DnsLoop(UdpClient server)
    {
        while (!shutdownToken.IsCancellationRequested)
        {
            try
            {
                IPEndPoint remote = new IPEndPoint(IPAddress.Any, 0);
                byte[] request = server.Receive(ref remote);
                if (request == null || request.Length < 12) continue;
                ThreadPool.QueueUserWorkItem(_ => HandleDns(request, remote, server));
            }
            catch (ObjectDisposedException) { return; }
            catch (SocketException) { if (shutdownToken.IsCancellationRequested) return; }
            catch (Exception error) { Log("DNS listener error: " + error.GetBaseException().Message); }
        }
    }

    private static bool ParseQuestion(byte[] packet, out string host, out int qType, out int qClass, out int qEnd)
    {
        host = String.Empty; qType = 0; qClass = 0; qEnd = 12;
        try
        {
            int pos = 12;
            var name = new StringBuilder();
            while (pos < packet.Length)
            {
                int length = packet[pos++];
                if (length == 0) break;
                if ((length & 0xC0) != 0 || length > 63 || pos + length > packet.Length) return false;
                if (name.Length > 0) name.Append('.');
                name.Append(Encoding.ASCII.GetString(packet, pos, length));
                pos += length;
            }
            if (pos + 4 > packet.Length) return false;
            qType = (packet[pos] << 8) | packet[pos + 1];
            qClass = (packet[pos + 2] << 8) | packet[pos + 3];
            qEnd = pos + 4;
            host = name.ToString().TrimEnd('.');
            return host.Length > 0;
        }
        catch { return false; }
    }

    private void HandleDns(byte[] request, IPEndPoint client, UdpClient server)
    {
        string host; int qType, qClass, qEnd;
        if (!ParseQuestion(request, out host, out qType, out qClass, out qEnd))
        {
            byte[] passthrough = QueryUpstream(request);
            if (passthrough != null) SendDnsReply(passthrough, client, server);
            return;
        }

        if (ShouldRelayDns(host) && qClass == 1)
        {
            if (qType == 1)
            {
                SendDnsReply(BuildLoopbackAnswer(request, qEnd), client, server);
                return;
            }
            if (qType == 28 || qType == 64 || qType == 65)
            {
                SendDnsReply(BuildNoDataAnswer(request, qEnd), client, server);
                return;
            }
        }

        byte[] response = QueryUpstream(request);
        if (response != null) SendDnsReply(response, client, server);
    }

    private static byte[] BuildLoopbackAnswer(byte[] request, int qEnd)
    {
        int questionLength = qEnd - 12;
        byte[] response = new byte[12 + questionLength + 16];
        response[0] = request[0]; response[1] = request[1];
        response[2] = 0x81; response[3] = 0x80;
        response[5] = 1; response[7] = 1;
        Buffer.BlockCopy(request, 12, response, 12, questionLength);
        int p = 12 + questionLength;
        response[p] = 0xC0; response[p + 1] = 0x0C;
        response[p + 2] = 0; response[p + 3] = 1;
        response[p + 4] = 0; response[p + 5] = 1;
        response[p + 9] = 30;
        response[p + 11] = 4;
        response[p + 12] = 127; response[p + 13] = 0; response[p + 14] = 0; response[p + 15] = 1;
        return response;
    }

    private static byte[] BuildNoDataAnswer(byte[] request, int qEnd)
    {
        int questionLength = qEnd - 12;
        byte[] response = new byte[12 + questionLength];
        response[0] = request[0]; response[1] = request[1];
        response[2] = 0x81; response[3] = 0x80;
        response[5] = 1;
        Buffer.BlockCopy(request, 12, response, 12, questionLength);
        return response;
    }

    private byte[] QueryUpstream(byte[] request)
    {
        var candidates = upstreamDns.Concat(new[] { "1.1.1.1", "8.8.8.8" })
            .Distinct(StringComparer.OrdinalIgnoreCase);
        foreach (string candidate in candidates)
        {
            try
            {
                using (var udp = new UdpClient())
                {
                    udp.Client.ReceiveTimeout = 1800;
                    udp.Send(request, request.Length, new IPEndPoint(IPAddress.Parse(candidate), 53));
                    IPEndPoint from = new IPEndPoint(IPAddress.Any, 0);
                    return udp.Receive(ref from);
                }
            }
            catch { }
        }
        return null;
    }

    private void SendDnsReply(byte[] response, IPEndPoint client, UdpClient server)
    {
        lock (dnsSendLock)
        {
            try { server.Send(response, response.Length, client); } catch { }
        }
    }

    private async Task AcceptClients(TcpListener source, int port)
    {
        while (!shutdownToken.IsCancellationRequested)
        {
            TcpClient client;
            try { client = await source.AcceptTcpClientAsync().ConfigureAwait(false); }
            catch (SocketException) { return; }
            catch (ObjectDisposedException) { return; }
            if (slots.Wait(0))
                ThreadPool.QueueUserWorkItem(_ => Serve(client, port).GetAwaiter().GetResult());
            else client.Close();
        }
    }

    private async Task Serve(TcpClient client, int port)
    {
        try
        {
            using (client)
            using (shutdownToken.Register(client.Close))
            {
                client.NoDelay = true;
                NetworkStream local = client.GetStream();
                byte[] initial;
                string host;
                if (port == 80)
                {
                    initial = await ReadHttpHeader(local, shutdownToken).ConfigureAwait(false);
                    host = ExtractHttpHost(initial);
                }
                else
                {
                    initial = await ReadTlsClientHello(local, shutdownToken).ConfigureAwait(false);
                    host = ExtractSni(initial);
                }

                if (initial == null || String.IsNullOrWhiteSpace(host) || Uri.CheckHostName(host) != UriHostNameType.Dns)
                {
                    Log("Dropped a loopback connection because its destination hostname was not available (TLS SNI/ECH or malformed request).");
                    return;
                }

                host = host.TrimEnd('.').ToLowerInvariant();
                if (IsDirect(host))
                {
                    Log("Ignored a stale loopback DNS answer for direct hostname " + host + "; refresh DNS and retry.");
                    return;
                }

                bool renderOnly = MatchesDomain(host, renderOnlyDomains);
                bool cloudflareOnly = MatchesDomain(host, cloudflareOnlyDomains);
                bool gameRoute = MatchesDomain(host, routedDomains) || renderOnly;
                ClientWebSocket remote = await ConnectRelay(host, port, gameRoute, renderOnly, cloudflareOnly).ConfigureAwait(false);
                if (remote == null)
                {
                    Log("Relay connection failed for " + host + ":" + port);
                    return;
                }
                using (remote)
                {
                    await remote.SendAsync(new ArraySegment<byte>(initial), WebSocketMessageType.Binary, true, shutdownToken).ConfigureAwait(false);
                    Log("Connected " + host + ":" + port + " through the configured relay.");
                    await BridgeWebSocket(local, remote).ConfigureAwait(false);
                }
            }
        }
        catch (IOException) { }
        catch (SocketException) { }
        catch (WebSocketException error) { Log("Relay socket error: " + error.GetBaseException().Message); }
        catch (OperationCanceledException) { }
        catch (InvalidOperationException) { }
        catch (Exception error) { Log("Relay session error: " + error.GetBaseException().Message); }
        finally
        {
            try { slots.Release(); }
            catch (ObjectDisposedException) { }
        }
    }

    private async Task<ClientWebSocket> ConnectRelay(string host, int port, bool renderFirst, bool renderOnly, bool cloudflareOnly)
    {
        if (renderOnly)
        {
            ClientWebSocket render = await ConnectEndpoint(renderEndpoint, host, port, 12, "[RN-WSS]").ConfigureAwait(false);
            if (render == null) Log("Render-only destination unavailable; Cloudflare skipped for " + host);
            return render;
        }

        if (cloudflareOnly) return await ConnectWorker(host, port).ConfigureAwait(false);

        if (renderFirst)
        {
            ClientWebSocket render = await ConnectEndpoint(renderEndpoint, host, port, 12, "[RN-WSS]").ConfigureAwait(false);
            if (render != null) return render;
            if (workerEndpoint == null) return null;
            Log("Render unavailable; trying Cloudflare for " + host);
        }

        if (workerEndpoint == null) return null;
        return await ConnectWorker(host, port).ConfigureAwait(false);
    }

    private async Task<ClientWebSocket> ConnectWorker(string host, int port)
    {
        DateTime retryAt;
        if (workerRetryAfter.Count > 256)
        {
            DateTime now = DateTime.UtcNow;
            foreach (KeyValuePair<string, DateTime> entry in workerRetryAfter)
            {
                if (entry.Value <= now)
                {
                    DateTime ignored;
                    workerRetryAfter.TryRemove(entry.Key, out ignored);
                }
            }
        }
        if (workerRetryAfter.TryGetValue(host, out retryAt))
        {
            if (retryAt > DateTime.UtcNow) return null;
            DateTime ignored;
            workerRetryAfter.TryRemove(host, out ignored);
        }
        ClientWebSocket worker = await ConnectEndpoint(workerEndpoint, host, port, 7, "[CF-WSS]").ConfigureAwait(false);
        if (worker == null) workerRetryAfter[host] = DateTime.UtcNow.AddSeconds(20);
        return worker;
    }

    private async Task<ClientWebSocket> ConnectEndpoint(Uri endpoint, string host, int port, int timeoutSeconds, string routeTag)
    {
        var socket = new ClientWebSocket();
        socket.Options.Proxy = new WebProxy();
        socket.Options.KeepAliveInterval = TimeSpan.FromSeconds(25);
        socket.Options.SetRequestHeader("Authorization", "Bearer " + key);
        try
        {
            var uri = new UriBuilder(endpoint) { Query = "host=" + Uri.EscapeDataString(host) + "&port=" + port };
            using (var timeout = CancellationTokenSource.CreateLinkedTokenSource(shutdownToken))
            {
                timeout.CancelAfter(TimeSpan.FromSeconds(timeoutSeconds));
                await socket.ConnectAsync(uri.Uri, timeout.Token).ConfigureAwait(false);
            }
            Log(routeTag + " " + host + ":" + port);
            return socket;
        }
        catch (Exception error)
        {
            Log(routeTag + " unavailable for " + host + ":" + port + " (" + error.GetBaseException().Message + ")");
            socket.Dispose();
            return null;
        }
    }

    private static async Task<byte[]> ReadTlsClientHello(NetworkStream stream, CancellationToken token)
    {
        byte[] header = new byte[5];
        if (!await ReadExact(stream, header, 0, header.Length, token).ConfigureAwait(false)) return null;
        if (header[0] != 0x16 || header[1] != 0x03) return null;
        int length = (header[3] << 8) | header[4];
        if (length < 4 || length > 18432) return null;
        byte[] record = new byte[5 + length];
        Buffer.BlockCopy(header, 0, record, 0, 5);
        if (!await ReadExact(stream, record, 5, length, token).ConfigureAwait(false)) return null;
        return record;
    }

    private static async Task<byte[]> ReadHttpHeader(NetworkStream stream, CancellationToken token)
    {
        var buffer = new byte[8192];
        for (int i = 0; i < buffer.Length; i++)
        {
            if (await stream.ReadAsync(buffer, i, 1, token).ConfigureAwait(false) == 0) return null;
            if (i >= 3 && buffer[i - 3] == 13 && buffer[i - 2] == 10 && buffer[i - 1] == 13 && buffer[i] == 10)
                return buffer.Take(i + 1).ToArray();
        }
        return null;
    }

    private static string ExtractHttpHost(byte[] header)
    {
        if (header == null) return null;
        string text = Encoding.ASCII.GetString(header);
        Match match = Regex.Match(text, @"(?im)^Host\s*:\s*([^\s:]+)(?::[0-9]+)?\s*$");
        return match.Success ? match.Groups[1].Value.Trim().TrimEnd('.') : null;
    }

    private static async Task<bool> ReadExact(NetworkStream stream, byte[] buffer, int offset, int count, CancellationToken token)
    {
        int total = 0;
        while (total < count)
        {
            int read = await stream.ReadAsync(buffer, offset + total, count - total, token).ConfigureAwait(false);
            if (read <= 0) return false;
            total += read;
        }
        return true;
    }

    private static string ExtractSni(byte[] record)
    {
        try
        {
            if (record == null || record.Length < 45 || record[0] != 0x16 || record[5] != 0x01) return null;
            int pos = 9; // Skip TLS record header and handshake header.
            if (pos + 2 > record.Length) return null;
            pos += 2 + 32; // Skip the legacy version and the fixed 32-byte ClientHello random.
            if (pos >= record.Length) return null;
            pos += 1 + record[pos]; // session id
            if (pos + 2 > record.Length) return null;
            int cipherLength = (record[pos] << 8) | record[pos + 1];
            pos += 2 + cipherLength;
            if (pos >= record.Length) return null;
            int compressionLength = record[pos++];
            pos += compressionLength;
            if (pos + 2 > record.Length) return null;
            int extensionLength = (record[pos] << 8) | record[pos + 1];
            pos += 2;
            int end = Math.Min(record.Length, pos + extensionLength);
            while (pos + 4 <= end)
            {
                int type = (record[pos] << 8) | record[pos + 1];
                int length = (record[pos + 2] << 8) | record[pos + 3];
                pos += 4;
                if (pos + length > end) return null;
                if (type == 0 && length >= 5)
                {
                    int listLength = (record[pos] << 8) | record[pos + 1];
                    int p = pos + 2;
                    int listEnd = Math.Min(pos + length, p + listLength);
                    while (p + 3 <= listEnd)
                    {
                        int nameType = record[p];
                        int nameLength = (record[p + 1] << 8) | record[p + 2];
                        p += 3;
                        if (p + nameLength > listEnd) return null;
                        if (nameType == 0) return Encoding.ASCII.GetString(record, p, nameLength);
                        p += nameLength;
                    }
                }
                pos += length;
            }
        }
        catch { }
        return null;
    }

    private async Task BridgeWebSocket(NetworkStream local, ClientWebSocket remote)
    {
        using (var connection = CancellationTokenSource.CreateLinkedTokenSource(shutdownToken))
        {
            Task upload = Upload(local, remote, connection.Token);
            Task download = Download(remote, local, connection.Token);
            await Task.WhenAny(upload, download).ConfigureAwait(false);
            if (upload.Status == TaskStatus.RanToCompletion && !download.IsCompleted)
            {
                try { await Task.WhenAny(download, Task.Delay(TimeSpan.FromSeconds(3), shutdownToken)).ConfigureAwait(false); } catch (ObjectDisposedException) { }
            }
            connection.Cancel();
            remote.Abort();
            try { await Task.WhenAll(upload, download).ConfigureAwait(false); } catch { }
        }
    }

    private static async Task Upload(NetworkStream local, ClientWebSocket remote, CancellationToken token)
    {
        var buffer = new byte[16384];
        int count;
        while ((count = await local.ReadAsync(buffer, 0, buffer.Length, token).ConfigureAwait(false)) > 0)
            await remote.SendAsync(new ArraySegment<byte>(buffer, 0, count), WebSocketMessageType.Binary, true, token).ConfigureAwait(false);
    }

    private static async Task Download(ClientWebSocket remote, NetworkStream local, CancellationToken token)
    {
        var buffer = new byte[16384];
        while (true)
        {
            var part = await remote.ReceiveAsync(new ArraySegment<byte>(buffer), token).ConfigureAwait(false);
            if (part.MessageType == WebSocketMessageType.Close) return;
            if (part.MessageType == WebSocketMessageType.Binary && part.Count > 0)
                await local.WriteAsync(buffer, 0, part.Count, token).ConfigureAwait(false);
        }
    }

    private void Log(string message)
    {
        if (logQueue != null) logQueue.Enqueue(message);
    }

    public void Dispose()
    {
        if (Interlocked.Exchange(ref disposed, 1) != 0) return;
        try { shutdown.Cancel(); } catch { }
        try { dnsServer.Close(); } catch { }
        try { if (dnsServerV6 != null) dnsServerV6.Close(); } catch { }
        try { httpListener.Stop(); } catch { }
        try { tlsListener.Stop(); } catch { }
        try { altTlsListener.Stop(); } catch { }
        try { shutdown.Dispose(); } catch { }
    }
}

public sealed class AetherRelayCredentialCheck
{
    private readonly string renderAddress;
    private readonly string workerAddress;
    private readonly string secret;
    private readonly Task completion;

    public string RenderFailure { get; private set; }
    public string WorkerFailure { get; private set; }
    public bool IsCompleted { get { return completion.IsCompleted; } }

    public AetherRelayCredentialCheck(string renderUrl, string workerUrl, string relaySecret)
    {
        renderAddress = renderUrl;
        workerAddress = workerUrl;
        secret = relaySecret;
        completion = Task.Run((Action)Run);
    }

    private void Run()
    {
        RenderFailure = String.Empty;
        WorkerFailure = String.Empty;
        if (!String.IsNullOrWhiteSpace(workerAddress))
        {
            try { AetherTransparentRelay.VerifyWorker(workerAddress, secret); }
            catch (Exception error) { WorkerFailure = error.GetBaseException().Message; }
        }
        try { AetherTransparentRelay.VerifyCredentials(renderAddress, secret); }
        catch (Exception error) { RenderFailure = error.GetBaseException().Message; }
    }

    public void Complete()
    {
        completion.GetAwaiter().GetResult();
    }
}
