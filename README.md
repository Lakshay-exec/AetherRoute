# AetherRoute V7

A Windows split-routing app with Wi-Fi-only dual relays, transparent DNS/TLS routing, a Render setup guide, and a custom-game hostname dialog.

## What V7 does

- Uses the local DNS resolver and loopback TLS listeners for configured hostnames. It does not set the Windows HTTP proxy, so applications do not need proxy support.
- Sends Riot game TCP hostnames through Render first. Sends Steam hostnames through Cloudflare only to reserve Render bandwidth for Valorant. Sends `chess.com` and `chesscomfiles.com` through Render only because the Worker cannot reach those Cloudflare-fronted destinations. `hcaptcha.com` stays direct.
- Routes only configured hostnames. Add Cloudflare-first hostnames to `cloudflare-only-domains.txt`; large download/CDN hosts remain direct.
- Keeps bulk patch/CDN hosts and UDP traffic direct. Game voice and other UDP services are not tunneled.
- Lets you copy a research prompt for your AI agent, then validate and save the exact hostnames it returns.
- Encrypts the relay key in a per-Windows-user profile. The key is never included in this repository.

In Wi-Fi-only relay mode, AetherRoute points the selected Wi-Fi adapter's IPv4 DNS to `127.0.0.1` and IPv6 DNS to `::1` when available, then binds local DNS/TCP listeners on ports 53, 80, 443, and 5223. Port 80 is best-effort; 53, 443, and 5223 must be available. A watchdog restores the original per-family DHCP or static DNS settings if the app exits unexpectedly. DNS and relay listeners are local to this PC; the Windows HTTP proxy is left alone. This is not a full VPN: DNS-over-HTTPS can bypass the DNS routing, and UDP gameplay and voice traffic stay direct.

Chess.com's matchmaking uses a persistent real-time connection. Its site and image hostnames use Render only to avoid the direct Wi-Fi TLS inspection observed on the affected network. It requires the browser to use system DNS; Secure DNS/DoH can bypass this routing. Render is also subject to its monthly outbound bandwidth allowance, so these domains use Render only while Chess.com is in use.

## Build and run

Run `AetherRoute_V7.exe` as administrator. The app uses the data files beside the executable; keep `domains.txt`, `direct-domains.txt`, `render-only-domains.txt`, and `cloudflare-only-domains.txt` with it.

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
- `AetherRouteHost.cs`, `AetherGlass.cs`, `AetherTransparentRelay.cs`: native launcher, glass UI support, credential checks, and transparent DNS/TLS dual relay.
- `domains.txt`, `direct-domains.txt`, `render-only-domains.txt`, `cloudflare-only-domains.txt`: built-in routing lists.
- `relay/`: authenticated Render-compatible Node relay.
- `worker/worker.js` and `wrangler.jsonc`: Cloudflare Worker relay.
- `Build-V7.ps1`: reproducible executable build.

## Routing lists

`domains.txt` contains game and service hostnames. Riot hostnames use Render first; Steam hostnames listed in `cloudflare-only-domains.txt` use Cloudflare only; Chess.com hostnames in `render-only-domains.txt` use Render only. `direct-domains.txt` bypasses both relays and takes priority. The custom-game dialog adds hostnames to the Render-first list. Keep large downloads and patch/CDN hostnames direct to conserve Render bandwidth.

Never commit `aether.conf`, relay keys, environment files, local user profiles, or Wrangler credentials.
