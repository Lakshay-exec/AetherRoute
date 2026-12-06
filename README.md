# AetherRoute V7

A Windows split-routing app with Wi-Fi-only dual relays, transparent DNS/TLS routing, a Render setup guide, and a custom-game hostname dialog.

## What V7 does

- Uses the local DNS resolver and loopback TLS listeners for configured hostnames. It does not set the Windows HTTP proxy, so applications do not need proxy support.
- Sends Riot game TCP hostnames through Render first. Sends Steam hostnames through Cloudflare only to reserve Render bandwidth for Valorant. Keeps Chess.com on the normal Wi-Fi connection because both configured relay providers reject its destinations. `hcaptcha.com` stays direct.
- Routes only configured hostnames. Add Cloudflare-first hostnames to `cloudflare-only-domains.txt`; large download/CDN hosts remain direct.
- Keeps bulk patch/CDN hosts and UDP traffic direct. Game voice and other UDP services are not tunneled.
- Lets you copy a research prompt for your AI agent, then validate and save the exact hostnames it returns.
- Encrypts the relay key in a per-Windows-user profile. The key is never included in this repository.

In Wi-Fi-only relay mode, AetherRoute points the selected Wi-Fi adapter's IPv4 DNS to `127.0.0.1` and IPv6 DNS to `::1` when available, then binds local DNS/TCP listeners on ports 53, 80, 443, and 5223. Port 80 is best-effort; 53, 443, and 5223 must be available. A watchdog restores the original per-family DHCP or static DNS settings if the app exits unexpectedly. DNS and relay listeners are local to this PC; the Windows HTTP proxy is left alone. This is not a full VPN: DNS-over-HTTPS can bypass the DNS routing, and UDP gameplay and voice traffic stay direct.

Chess.com's hostnames stay direct. The current Render endpoint returns HTTP 403 for its TLS destinations, and the Cloudflare Worker returns HTTP 502, so routing Chess.com through either relay prevents its persistent matchmaking connection. This route relies on the normal Wi-Fi path for Chess.com.

## Choose a routing mode

| Mode | What it does | When to use it |
| --- | --- | --- |
| Split Route (tethered) | Requires Wi-Fi plus Ethernet/USB tethering. Ethernet/USB is the default route; AetherRoute detects UDP server endpoints from Valorant, CS2, and eFootball, then adds a route for those server IPs through Wi-Fi. | Use when you want the tethered link for normal traffic and detected game servers on Wi-Fi. |
| Wi-Fi Only | Uses Wi-Fi for normal traffic. With Tetherless relay enabled, listed hostnames' TCP connections use Render or Cloudflare. The Windows HTTP proxy is not changed. | Use without USB tethering for configured TCP services. |
| Ethernet Only | Uses Ethernet/USB as the default route. | Use when Ethernet/USB should carry all normal traffic. |

Tetherless relaying carries TCP ports 80, 443, and 5223. It does not tunnel UDP gameplay or voice. Valorant voice uses UDP, so the Wi-Fi-only relay cannot fix voice traffic blocked on Wi-Fi. Split Route's detected game UDP routes may also carry voice if it shares a game server IP, but that is not guaranteed. Downloads, CDNs, direct-list entries, and Chess.com stay on the regular connection. Secure DNS/DoH can bypass local DNS routing.

## Get help from an AI assistant

Click **Help** in the top-right of AetherRoute, then **Copy full prompt**. Paste it into your AI chat and add your question. The prompt explains each mode, the current relay map, setup steps, limitations, and safe troubleshooting. Never paste your `TUNNEL_KEY` or relay profile into an AI chat.

The same prompt is available as [`AetherRoute_V7_SUPPORT_PROMPT.txt`](AetherRoute_V7_SUPPORT_PROMPT.txt) for copying from the release bundle.

For relay setup, choose **Wi-Fi Only → Tetherless relay**, enable it, enter the Render URL, optional Cloudflare Worker URL, and the same `TUNNEL_KEY` configured on both services. Click **Test key**, then **Save**. Return to the main screen and activate routing. Deactivation restores the saved DNS settings.

## Build and run

Download `AetherRoute_V7.exe` from the [latest GitHub Release](https://github.com/Lakshay-exec/AetherRoute/releases/latest) and run it as administrator. The app uses the data files beside the executable; keep `domains.txt`, `direct-domains.txt`, `render-only-domains.txt`, and `cloudflare-only-domains.txt` with it.

To rebuild from Windows PowerShell in this folder:

```powershell
powershell.exe -NoProfile -ExecutionPolicy Bypass -File .\Build-V7.ps1
```

The build uses the Windows .NET Framework C# compiler and the installed Windows PowerShell automation assembly. It writes `AetherRoute_V7.exe` in this folder.

## Host the relays

### Render

Use the public GitHub repository and branch `main`. Create a Node web service with root directory `relay`, build command `npm install`, start command `npm start`, and health check path `/health`. Set a random 32–128 character URL-safe `TUNNEL_KEY` in Render's environment settings. Do not put the key in a URL or commit it.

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

`domains.txt` contains game and service hostnames. Riot hostnames use Render first; Steam hostnames appear only in `cloudflare-only-domains.txt`, so they use Cloudflare only. `render-only-domains.txt` is reserved for hosts that must use Render and skip Cloudflare. `direct-domains.txt` bypasses both relays and takes priority; it includes bulk video, image, update, and patch/CDN hosts, plus Chess.com because neither relay accepts its destinations. The custom-game dialog adds hostnames to the Render-first list. Keep large downloads and patch/CDN hostnames direct to conserve Render bandwidth.

Never commit `aether.conf`, relay keys, environment files, local user profiles, or Wrangler credentials.
