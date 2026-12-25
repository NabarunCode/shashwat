// Shashwat audio gate (D42). A Cloudflare Worker on the free workers.dev
// address, in front of the private R2 bucket `shashwat-audio`.
//
// It hands out a file only when the request carries the app's signature:
//   GET /v1/en/02/2.47.opus?t=<unix seconds>&s=<hex HMAC-SHA256>
// where the HMAC key is AUDIO_KEY (a Worker secret, also inside the app) and
// the signed text is "<path>\n<t>". This stops casual link sharing and bulk
// downloads; it is not DRM (the key ships in the app), which Nabarun accepted.
//
// Why this can never cost money (checked against Cloudflare's docs, 10 Dec):
// - Workers Free plan: 100,000 requests a day; past that Cloudflare answers
//   error 1027 instead of billing. There is no paid plan on the account.
// - Every request reads R2 at most once (one Class B operation). Rejected
//   requests read nothing. So R2 reads stay under 100,000 x 31 = 3.1 million
//   a month, below the 10 million free Class B operations.
// - Storage is about 130 MB of the 10 GB free; uploads are a few thousand
//   Class A operations of the 1 million free. Egress from R2 is free.
// - No custom domain, no r2.dev public URL, no cache rules, no paid add-ons.

const PATH = new RegExp(
  "^/v1/(?:(?:sa-spoken|sa-chant|en|hi|bn)/(?:0[1-9]|1[0-8])/" +
    "(?:[1-9]|1[0-8])\\.(?:0|[1-9]\\d?)(?:-[0-9a-f]{16})?\\.opus" +
    "|bed/[a-z0-9-]{1,24}\\.opus|manifest(?:-[1-9]\\d?)?\\.json" +
    // One file per chapter of each set (D74): "Download all" and the
    // background chapter fetch take one request per chapter, not per verse.
    "|packs/(?:sa-spoken|sa-chant|en|hi|bn)/(?:0[1-9]|1[0-8])(?:-[0-9a-f]{16})?\\.pack)$",
);

// What app versions already in use rely on is never replaced (D112): a new
// recording has its checksum in its name and a new list has a new number.
// Only a numbered list may be sent again, to correct it before release.
const REPLACEABLE = /^\/v1\/manifest-[1-9]\d?\.json$/;

// Signatures are accepted for 3 days either side of the phone's clock, so a
// phone with a slightly wrong date still plays.
const WINDOW_S = 3 * 24 * 3600;

// Uploads (our own render jobs only): PUT with header
// "authorization: Bearer <ADMIN_KEY>", at most 1 MB a verse file and
// 16 MB a chapter pack (the largest is a few MB), same paths.
const MAX_UPLOAD = 1024 * 1024;
const MAX_PACK = 16 * 1024 * 1024;

export default {
  async fetch(request, env) {
    if (request.method === "PUT") return upload(request, env);
    if (request.method !== "GET" && request.method !== "HEAD") {
      return text(405, "Method not allowed");
    }
    const url = new URL(request.url);
    const path = url.pathname;
    if (!PATH.test(path)) return text(404, "Not found");

    const t = url.searchParams.get("t") ?? "";
    const s = (url.searchParams.get("s") ?? "").toLowerCase();
    if (!/^\d{9,11}$/.test(t) || !/^[0-9a-f]{64}$/.test(s)) {
      return text(403, "Forbidden");
    }
    const now = Math.floor(Date.now() / 1000);
    if (Math.abs(now - Number(t)) > WINDOW_S) return text(403, "Expired");
    if (!(await validSignature(env.AUDIO_KEY, `${path}\n${t}`, s))) {
      return text(403, "Forbidden");
    }

    // One R2 read (Class B) per accepted request, never more.
    const object = await env.AUDIO.get(path.slice(1));
    if (object === null) return text(404, "Not found");

    const headers = new Headers();
    headers.set(
      "content-type",
      path.endsWith(".json")
        ? "application/json"
        : path.endsWith(".pack")
          ? "application/octet-stream"
          : "audio/ogg",
    );
    headers.set("content-length", String(object.size));
    headers.set("etag", object.httpEtag);
    // The manifest changes when verses are re-recorded; audio never does
    // (a new recording goes under a new version folder). A pack is rebuilt
    // when one of its verses changes, so it is not cached either.
    headers.set(
      "cache-control",
      path.endsWith(".json") || path.endsWith(".pack")
        ? "no-cache"
        : "private, max-age=31536000",
    );
    return new Response(request.method === "HEAD" ? null : object.body, {
      headers,
    });
  },
};

async function upload(request, env) {
  const path = new URL(request.url).pathname;
  const auth = request.headers.get("authorization") ?? "";
  if (!env.ADMIN_KEY || !(await sameText(auth, `Bearer ${env.ADMIN_KEY}`))) {
    return text(403, "Forbidden");
  }
  if (!PATH.test(path)) return text(404, "Not found");
  const body = await request.arrayBuffer();
  const max = path.endsWith(".pack") ? MAX_PACK : MAX_UPLOAD;
  if (body.byteLength === 0 || body.byteLength > max) {
    return text(413, "Too large");
  }
  if (!REPLACEABLE.test(path) && (await env.AUDIO.head(path.slice(1)))) {
    return text(409, "Already there, never replaced");
  }
  // One R2 write (Class A) per upload.
  await env.AUDIO.put(path.slice(1), body);
  return text(200, `Stored ${path} (${body.byteLength} bytes)`);
}

async function sameText(a, b) {
  const enc = new TextEncoder();
  const [x, y] = await Promise.all([
    crypto.subtle.digest("SHA-256", enc.encode(a)),
    crypto.subtle.digest("SHA-256", enc.encode(b)),
  ]);
  const u = new Uint8Array(x);
  const v = new Uint8Array(y);
  let diff = 0;
  for (let i = 0; i < u.length; i++) diff |= u[i] ^ v[i];
  return diff === 0;
}

async function validSignature(secret, message, hex) {
  if (!secret) return false;
  const enc = new TextEncoder();
  const key = await crypto.subtle.importKey(
    "raw",
    enc.encode(secret),
    { name: "HMAC", hash: "SHA-256" },
    false,
    ["verify"],
  );
  const sig = new Uint8Array(hex.length / 2);
  for (let i = 0; i < sig.length; i++) {
    sig[i] = parseInt(hex.slice(i * 2, i * 2 + 2), 16);
  }
  // crypto.subtle.verify compares in constant time.
  return crypto.subtle.verify("HMAC", key, sig, enc.encode(message));
}

function text(status, body) {
  return new Response(body, {
    status,
    headers: { "content-type": "text/plain", "cache-control": "no-store" },
  });
}
