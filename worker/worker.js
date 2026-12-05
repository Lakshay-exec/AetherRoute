import { connect } from "cloudflare:sockets";

const ALLOWED_PORTS = new Set([80, 443, 5223]);
const HOSTNAME_RE = /^(?=.{1,253}$)(?:[a-zA-Z0-9](?:[a-zA-Z0-9-]{0,61}[a-zA-Z0-9])?\.)+[a-zA-Z]{2,63}$/;
const PRIVATE_IP_RE = /^(?:10\.|127\.|0\.|169\.254\.|192\.168\.|172\.(?:1[6-9]|2\d|3[01])\.)/;

function getConfiguredKey(env) {
  const key = env.TUNNEL_KEY;
  return typeof key === "string" && /^[A-Za-z0-9_-]{32,128}$/.test(key) ? key : null;
}

function timeout(ms) {
  return new Promise((_, reject) => {
    setTimeout(() => reject(new Error("connect timeout")), ms);
  });
}

async function websocketDataToBytes(data) {
  if (typeof data === "string") return new TextEncoder().encode(data);
  if (data instanceof ArrayBuffer) return new Uint8Array(data);
  if (ArrayBuffer.isView(data)) {
    return new Uint8Array(data.buffer, data.byteOffset, data.byteLength);
  }
  if (typeof Blob !== "undefined" && data instanceof Blob) {
    return new Uint8Array(await data.arrayBuffer());
  }
  throw new TypeError("unsupported websocket message data");
}

export default {
  async fetch(request, env, ctx) {
    const url = new URL(request.url);

    if (request.method === "GET" && url.pathname === "/health") {
      return new Response("ok", { status: 200, headers: { "Content-Type": "text/plain" } });
    }

    if (request.method === "GET" && url.pathname === "/check") {
      const expectedKey = getConfiguredKey(env);
      if (!expectedKey) {
        return new Response("TUNNEL_KEY is not configured", {
          status: 503,
          headers: { "Cache-Control": "no-store", "X-AetherRelay-Check": "1" },
        });
      }
      const supplied = request.headers.get("Authorization") === "Bearer " + expectedKey ||
        url.searchParams.get("key") === expectedKey;
      return new Response(null, {
        status: supplied ? 204 : 401,
        headers: { "Cache-Control": "no-store", "X-AetherRelay-Check": "1" },
      });
    }

    if (url.pathname !== "/tunnel" || request.headers.get("Upgrade") !== "websocket") {
      return new Response("not found", { status: 404 });
    }

    const expectedKey = getConfiguredKey(env);
    if (!expectedKey) return new Response("TUNNEL_KEY is not configured", { status: 503 });
    const key = url.searchParams.get("key") ||
      (request.headers.get("Authorization") || "").replace(/^Bearer\s+/i, "");
    const host = (url.searchParams.get("host") || "").trim().toLowerCase();
    const port = parseInt(url.searchParams.get("port"), 10);

    if (!key || key !== expectedKey) {
      return new Response("unauthorized", { status: 401 });
    }

    if (!ALLOWED_PORTS.has(port) || !HOSTNAME_RE.test(host) || PRIVATE_IP_RE.test(host) || host === "localhost") {
      return new Response("bad request", { status: 400 });
    }

    let tcp;
    try {
      tcp = connect({ hostname: host, port });
      await Promise.race([tcp.opened, timeout(3500)]);
    } catch {
      try {
        if (tcp) await tcp.close();
      } catch {}
      return new Response("fallback", { status: 502 });
    }

    const pair = new WebSocketPair();
    const client = pair[0];
    const server = pair[1];
    // Cloudflare Workers now defaults binary WebSocket messages to Blob on
    // newer compatibility dates. Keep the hot path synchronous, while the
    // conversion helper below still accepts Blob for compatibility.
    server.binaryType = "arraybuffer";
    server.accept();

    const writer = tcp.writable.getWriter();
    const reader = tcp.readable.getReader();
    let writeChain = Promise.resolve();
    let closed = false;

    const cleanup = () => {
      if (closed) return;
      closed = true;
      try { writer.releaseLock(); } catch {}
      try { reader.cancel().catch(() => {}); } catch {}
      try { tcp.close().catch(() => {}); } catch {}
      try { server.close(1000, "closed"); } catch {}
    };

    server.addEventListener("message", (event) => {
      if (closed) return;
      writeChain = writeChain
        .then(() => websocketDataToBytes(event.data))
        .then((bytes) => writer.write(bytes))
        .catch(() => cleanup());
    });

    server.addEventListener("close", () => {
      writeChain.then(() => writer.close().catch(() => {})).finally(cleanup);
    });

    server.addEventListener("error", cleanup);

    ctx.waitUntil(
      (async () => {
        try {
          while (!closed) {
            const { value, done } = await reader.read();
            if (done) break;
            if (value && value.byteLength > 0) {
              server.send(value);
            }
          }
        } catch {
          // ignore read error
        } finally {
          cleanup();
        }
      })()
    );

    return new Response(null, { status: 101, webSocket: client });
  }
};
