"use strict";

const http = require("node:http");
const net = require("node:net");
const dns = require("node:dns").promises;
const { timingSafeEqual } = require("node:crypto");
const { WebSocket, WebSocketServer } = require("ws");

const secret = process.env.TUNNEL_KEY || "";
if (!/^[A-Za-z0-9_-]{32,128}$/.test(secret)) {
  throw new Error("Set TUNNEL_KEY to a random 32–128 character URL-safe secret.");
}
const expected = Buffer.from("Bearer " + secret);
const domains = [
  "riotgames.com", "pvp.net", "playvalorant.com", "valorant.com",
  "rgpub.io", "leagueoflegends.com", "lolstatic.com", "riotcdn.net",
  "vnggames.com", "vnggames.app", "hcaptcha.com",
  "steampowered.com", "steamcommunity.com", "steamgames.com",
  "steamserver.net", "steamstatic.com", "valve.net",
  "epicgames.com", "unrealengine.com", "fortnite.com",
];
const ports = new Set([80, 443, 5223, 27015, 27016, 27017, 27018, 27019, 27020]);
const bufferLimit = 256 * 1024;
let active = 0;

function hasValidKey(request, url) {
  const candidates = [
    request.headers.authorization || "",
    "Bearer " + (url.searchParams.get("key") || ""),
  ];
  return candidates.some(value => {
    const candidate = Buffer.from(value);
    return candidate.length === expected.length && timingSafeEqual(candidate, expected);
  });
}

function isPublicIpv4(address) {
  const [a, b, c] = address.split(".").map(Number);
  return a > 0 && a < 224 && a !== 10 && a !== 127 &&
    !(a === 100 && b >= 64 && b <= 127) &&
    !(a === 169 && b === 254) &&
    !(a === 172 && b >= 16 && b <= 31) &&
    !(a === 192 && (b === 0 || b === 168 || (b === 88 && c === 99))) &&
    !(a === 198 && (b === 18 || b === 19 || (b === 51 && c === 100))) &&
    !(a === 203 && b === 0 && c === 113);
}

const server = http.createServer((req, res) => {
  if (req.method === "GET" && req.url === "/health") {
    res.writeHead(200, { "Content-Type": "text/plain" });
    res.end("ok");
  } else if (req.method === "GET" && req.url === "/check") {
    res.setHeader("Cache-Control", "no-store");
    res.setHeader("X-AetherRelay-Check", "1");
    res.writeHead(hasValidKey(req, new URL(req.url, "http://localhost")) ? 204 : 401);
    res.end();
  } else {
    res.writeHead(404);
    res.end();
  }
});
const wss = new WebSocketServer({ noServer: true, maxPayload: 16384, perMessageDeflate: false });

server.on("upgrade", (request, socket, head) => {
  const reject = (status) => socket.end("HTTP/1.1 " + status + "\r\nConnection: close\r\n\r\n");
  let url;
  try {
    url = new URL(request.url, "http://localhost");
  } catch {
    reject("400 Bad Request");
    return;
  }
  const host = (url.searchParams.get("host") || "").toLowerCase().replace(/\.$/, "");
  const port = Number(url.searchParams.get("port"));
  if (url.pathname !== "/tunnel") {
    console.warn(`[tunnel] rejected path=${url.pathname}`);
    reject("404 Not Found");
    return;
  }
  if (!hasValidKey(request, url)) {
    console.warn(`[tunnel] rejected invalid key host=${host || "(empty)"} port=${port || "(empty)"}`);
    reject("403 Forbidden");
    return;
  }
  if (!ports.has(port)) {
    console.warn(`[tunnel] rejected unsupported port=${port} host=${host || "(empty)"}`);
    reject("403 Forbidden");
    return;
  }
  if (!/^[a-z0-9.-]+$/.test(host) ||
      !domains.some(domain => host === domain || host.endsWith("." + domain))) {
    console.warn(`[tunnel] rejected hostname or domain not allowed host=${host || "(empty)"} port=${port}`);
    reject("403 Forbidden");
    return;
  }
  if (active >= 48) {
    reject("503 Service Unavailable");
    return;
  }

  active++;
  let tcp;
  let ws;
  let released = false;
  function close() {
    if (released) return;
    released = true;
    active--;
    if (tcp) tcp.destroy();
    if (ws) ws.terminate();
    clearTimeout(connectTimeout);
  }
  socket.once("error", close);
  socket.once("close", close);
  const connectTimeout = setTimeout(() => {
    if (released) return;
    reject("504 Gateway Timeout");
    close();
  }, 10000);

  dns.lookup(host, { family: 4, all: true }).then(addresses => {
    if (released) return;
    const target = addresses.find(entry => isPublicIpv4(entry.address));
    if (!target) {
      console.warn(`[tunnel] rejected no public IPv4 host=${host} resolved=${addresses.map(entry => entry.address).join(",") || "(none)"}`);
      reject("403 Forbidden");
      close();
      return;
    }
    tcp = net.createConnection({ host: target.address, port });
    tcp.once("error", error => {
      console.warn(`[tunnel] outbound connect failed host=${host} port=${port} ip=${target.address} error=${error.code || error.message}`);
      if (!ws && !released) reject("502 Bad Gateway");
      close();
    });
    tcp.once("close", close);
    tcp.once("connect", () => {
      if (released) return;
      console.info(`[tunnel] connected host=${host} port=${port} ip=${target.address}`);
      clearTimeout(connectTimeout);
      tcp.setNoDelay(true);
      tcp.setTimeout(120000, close);
      wss.handleUpgrade(request, socket, head, connection => {
        ws = connection;
        ws.on("error", close);
        ws.on("close", close);
        ws.on("message", (data, binary) => {
          if (!binary || tcp.writableLength + data.length > bufferLimit) {
            close();
            return;
          }
          tcp.write(data);
        });
        tcp.on("data", data => {
          if (ws.readyState !== WebSocket.OPEN) return;
          tcp.pause();
          ws.send(data, { binary: true }, error => {
            if (error) close();
            else tcp.resume();
          });
        });
      });
    });
  }).catch(() => {
    if (released) return;
    reject("502 Bad Gateway");
    close();
  });
});

server.listen(Number(process.env.PORT || 10000), "0.0.0.0");
