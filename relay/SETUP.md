# AetherRoute relay setup

Deploy the files from this folder together. The relay supports bearer authentication and the `key` query parameter used by the Cloudflare Worker client. Update any older AetherRelay deployment before connecting the new client.

If you already have a Render service, open it in the dashboard and copy its HTTPS URL. View or replace `TUNNEL_KEY` under **Environment**. Keep the service and redeploy it from the updated `server.js` and `package.json` on its linked branch. Leave the key in Render's environment settings when updating the branch.

## Create your relay secret

Generate a random secret on your computer with Node.js installed.

```powershell
node -p "require('node:crypto').randomBytes(32).toString('hex')"
```

Set the result as `TUNNEL_KEY` in your hosting dashboard and enter the same value in AetherRoute. A hosting API key is unnecessary. If you previously used a default relay secret, replace it. Keep the value private and out of Git.

## Render

1. In Render, choose **New → Web Service → Public Git Repository**. Paste `https://github.com/Lakshay-exec/AetherRoute` and click **Connect**.
2. Select branch `V7` and set **Root Directory** to `relay`. Set the runtime to Node, the build command to `npm install`, the start command to `npm start`, and the health-check path to `/health`.
3. Add an environment variable named exactly `TUNNEL_KEY` and set its value to a new random secret. To use Render’s free compute plan, choose **Free** with 0.1 CPU and 512 MB RAM before deploying. Free instances can sleep. Open the service’s HTTPS URL with `/health` appended and check that it returns `ok`.
4. Copy the base `https://…onrender.com` URL into AetherRoute. Use **Manual Deploy** when you want to pull an update to the relay.

[Render deployment](https://render.com/docs/deploy-node-express-app) · [Environment variables](https://render.com/docs/configure-environment-variables)

## Azure App Service

1. Create a **Web App** in Azure App Service. Choose **Code**, **Linux** and a supported Node.js runtime version 22 or newer. Review the selected plan in Azure before creating the app.
2. Put the contents of this folder at the root of a GitHub repo. In the Web App’s **Deployment Center**, connect that repo and branch through GitHub Actions and wait for deployment.
3. In **Settings → Environment variables**, add `TUNNEL_KEY` under **App settings**. Use `npm start` as the startup command. Enable WebSockets if the setting is exposed for your hosting configuration.
4. Open the app’s HTTPS URL with `/health` appended and check that it returns `ok`. Use the base HTTPS URL shown in the Azure portal in AetherRoute.

[Azure GitHub deployment](https://learn.microsoft.com/azure/app-service/deploy-github-actions) · [App settings](https://learn.microsoft.com/azure/app-service/configure-common)

## Another server you manage

Run `npm install` and `npm start` using Node.js 22 or newer, with `TUNNEL_KEY` supplied to the service. Put the Node process behind an HTTPS reverse proxy that supports WebSocket upgrades on `/tunnel`. Keep the internal Node port private and enter the public HTTPS address in AetherRoute.

## Connect an app

1. Deploy the fallback from this folder as above. In PowerShell, change to the project folder containing `wrangler.jsonc`, then run `npx wrangler login`, `npx wrangler secret put TUNNEL_KEY` and paste the same random key already set in Render, then run `npx wrangler deploy`. The deployed Worker prints its `https://…workers.dev` URL.
2. In AetherRoute, select **Wi-Fi Only → Tetherless relay**. Enable it, enter the Render URL and `TUNNEL_KEY`, and paste the Worker URL. The key is encrypted for the current Windows account.
3. Click **Test key**. AetherRoute verifies the key against Render's `/check` and the Worker's authenticated `/check`. A sleeping Render service can take a minute to wake.
4. Click **Activate Routing**. AetherRoute binds local DNS/TCP listeners, points Wi-Fi IPv4 DNS to `127.0.0.1` and IPv6 DNS to `::1` when supported, and leaves the Windows HTTP proxy unchanged. Apps need no proxy settings. It restores the previous DNS configuration when routing stops, and a watchdog does the same after an unexpected exit. Riot hostnames and custom game hosts use Render first; Steam hosts use Cloudflare only; `chess.com` and `chesscomfiles.com` use Render only; listed direct/CDN bypasses stay on Wi-Fi. DNS-over-HTTPS can bypass this routing. UDP gameplay and voice remain direct.
5. Click **Deactivate Routing** when finished. AetherRoute stops the local DNS/TLS listeners and restores routing settings while leaving the window open.

## Custom game hostnames

Open **Custom game domains…** in Tetherless relay settings. Enter the game name, click **Copy AI prompt**, and give it to your AI agent. Paste the returned small TCP service hostnames into the single list and save. Patch/CDN, UDP gameplay, and voice hosts are excluded by the prompt and stay direct. Custom game domains are stored under `%LOCALAPPDATA%\AetherRoute`; built-in `domains.txt` entries remain. Enter exact public DNS hostnames, one per line.

Relay hostnames use TCP ports 80, 443, and 5223. Hosts listed in `cloudflare-only-domains.txt` use Cloudflare; Render-first and Render-only hosts follow the other lists. Render rejects private IPv4 destinations. Keep large-download hosts in the direct list to conserve Render bandwidth.

This relay carries TCP over WebSockets. Real-time voice media normally uses UDP, so game voice remains on your direct connection; adding its hostname to either list will not tunnel the UDP audio. Render web services accept HTTP/WebSocket traffic, not arbitrary UDP game traffic. Cloudflare Spectrum can proxy UDP, but custom game UDP applications need a paid Spectrum add-on/Enterprise access and a different client/server design. Apps that bypass system DNS with DNS-over-HTTPS, or use unsupported TCP ports, won’t use this route.

Render Hobby workspaces include 5 GB/month of outbound bandwidth shared across the workspace's services. Use Render-first only for the small game TCP services you need and keep downloads direct. Cloudflare Workers Free currently includes 100,000 requests/day and 10 ms CPU per request; it is not an unlimited relay. See [Render bandwidth limits](https://render.com/docs/outbound-bandwidth) and [Cloudflare Workers limits](https://developers.cloudflare.com/workers/platform/limits/).

A `/health` response verifies the service is running. Test a routed app separately to verify its DNS and TCP path. Use this feature on networks and services where you’re authorized to relay traffic.
