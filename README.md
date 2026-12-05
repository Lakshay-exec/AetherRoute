# AetherRoute V7

A Windows split-routing app with Wi-Fi-only dual relays, an HTTP CONNECT proxy, a Render setup guide, and a custom-game hostname dialog.

## What V7 does

- Sends configured game TCP hostnames through Render first. Other proxy-aware TCP connections use the Cloudflare Worker when configured.
- Sends `chess.com` and `chesscomfiles.com` through Render only. It skips Cloudflare for these hosts because the Worker cannot connect to Cloudflare-fronted destinations. `hcaptcha.com` stays direct.
- Keeps bulk patch/CDN hosts and UDP traffic direct. Game voice and other UDP services are not tunneled.
- Lets you copy a research prompt for your AI agent, then validate and save the exact hostnames it returns.
- Encrypts the relay key in a per-Windows-user profile. The key is never included in this repository.

The relay listens at `127.0.0.1:18775`. In Wi-Fi-only relay mode, AetherRoute enables the per-user Windows HTTP/HTTPS proxy after the local listener is ready, then restores the prior setting when routing stops. A watchdog also restores it if the app exits unexpectedly. If another proxy is already enabled, AetherRoute leaves it unchanged. Browsers and other apps that follow Windows' HTTP proxy can use the relay. This is not a transparent VPN: apps that ignore HTTP proxy settings connect directly, and UDP gameplay and voice traffic stay direct. In particular, this proxy does not carry Valorant gameplay or voice UDP.

Chess.com's matchmaking uses a persistent real-time connection. Its site and image hostnames use Render only to avoid the direct Wi-Fi TLS inspection observed on the affected network. It can help only while the browser follows the automatic Windows proxy and the Render relay is reachable. Render is also subject to its monthly outbound bandwidth allowance, so these domains use Render only while Chess.com is in use.

## Build and run

Run `AetherRoute_V7.exe` as administrator. The app uses the data files beside the executable; keep `domains.txt`, `direct-domains.txt`, and `render-only-domains.txt` with it.

To rebuild from Windows PowerShell in this folder:

```powershell
 powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Build-V7.ps1
```

The build uses the Windows .NET Framework C# compiler and the installed Windows PowerShell automation assembly. It writes `AetherRoute_V7.exe` in this folder.

## Host the relays

### Render

Use the public GitHub repository and branch `V7`. Create a Node web service with root directory `relay`, build command `npm install`, start command `npm start`, and health check path `/health`. Set a random 32–128 character URL-safe `TUNNEL_KEY` in Render's environment settings. Do not put the key in a URL or commit it.

### Cloudflare Worker

From the repository root, run `npx wrangler login`, then `npx wrangler secret put TUNNEL_KEY` and enter the same key used in Render. Deploy with `npx wrangler deploy`. Add the resulting Worker HTTPS URL in AetherRoute. The Worker requires the configured secret and has no built-in fallback key.

In AetherRoute, open **Wi-Fi Only → Tetherless relay**, add the relay URLs and key, use **Test key**, then save and activate. Enabled relay details save to the current Windows user profile even if a key check fails, so you can correct them without re-entering everything. The key is encrypted for that Windows account. The relay supports TCP ports 80, 443, and 5223 only. UDP remains direct.

## Project contents

- `AetherRoute_V7.ps1`: WPF app, routing engine, custom-game dialog, and setup walkthrough.
- `AetherRouteHost.cs`, `AetherGlass.cs`, `AetherRelayProxy.cs`: native launcher, glass UI support, and dual-relay HTTP CONNECT proxy.
- `domains.txt`, `direct-domains.txt`, `render-only-domains.txt`: built-in routing lists.
- `relay/`: authenticated Render-compatible Node relay.
- `worker/worker.js` and `wrangler.jsonc`: Cloudflare Worker relay.
- `Build-V7.ps1`: reproducible executable build.

## Routing lists

`domains.txt` contains Render-first game and service hostnames. `render-only-domains.txt` contains Chess.com and its asset domain; Render failure returns an error instead of trying Cloudflare. `direct-domains.txt` bypasses both relays and takes priority. The custom-game dialog adds hostnames to the Render-first list. Keep large downloads and patch/CDN hostnames direct to conserve Render bandwidth.

Never commit `aether.conf`, relay keys, environment files, local user profiles, or Wrangler credentials.
