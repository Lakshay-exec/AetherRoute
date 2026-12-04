# AetherRoute relay setup

Deploy the files from this folder together. The 7.5 backend expects bearer authentication, so update any older AetherRelay deployment before connecting the new client.

If you already have a Render service, open it in the dashboard and copy its HTTPS URL. View or replace `TUNNEL_KEY` under **Environment**. Keep the service and redeploy it from the updated `server.js` and `package.json` on its linked branch. Leave the key in Render's environment settings when updating the branch.

## Create your relay secret

Generate a random secret on your computer with Node.js installed.

```powershell
node -p "require('node:crypto').randomBytes(32).toString('hex')"
```

Set the result as `TUNNEL_KEY` in your hosting dashboard and enter the same value in AetherRoute. A hosting API key is unnecessary. If you previously used a default relay secret, replace it. Keep the value private and out of Git.

## Render

1. In Render, choose **New → Web Service → Public Git Repository**. Paste `https://github.com/Lakshay-exec/AetherRoute` and click **Connect**.
2. Select branch `main` and set **Root Directory** to `relay`. Set the runtime to Node, the build command to `npm install`, the start command to `npm start`, and the health-check path to `/health`.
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

1. In AetherRoute, select **Wi-Fi Only → Tetherless relay**. Enable it and enter the relay’s base HTTPS URL and `TUNNEL_KEY`. The Personal build saves these settings for the current Windows account, using Windows encryption for the key.
2. Click **Test key**. Version 7.7 verifies your credentials against `/check` before saving an enabled relay or changing network routes. If an existing service lacks this endpoint, use **Manual Deploy → Deploy latest commit** in Render. A successful check confirms authentication.
3. Click **Activate Routing**. **LOCAL TCP PROXY READY** means AetherRoute started a loopback listener on `127.0.0.1:18775`. It does not change your system proxy settings or confirm any game traffic. Only supported apps explicitly configured to use an HTTP proxy can use it. The relay accepts HTTPS CONNECT for the approved destinations listed in `server.js`.
4. Click **Deactivate Routing** when finished. AetherRoute stops its local proxy and restores routing settings while leaving the window open.

In-game voice comms are unsupported through the TCP-only relay. Apps that ignore HTTP proxy settings, including some native game clients, won’t use this route. A `/health` response verifies the service is running. Test a proxy-aware app separately to verify the tunnel. Use this feature on networks and services where you’re authorized to relay traffic.

For voice, try the game’s direct network path first. If you need to route the game’s UDP traffic and your network allows it, use an approved UDP-capable VPN such as WireGuard on a server you manage. An Azure VM can accept a UDP listener through its network security group and host firewall. The Render HTTPS relay in this guide does not provide that UDP path.
