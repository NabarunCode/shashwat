// Local check of the Worker's signature gate with a fake R2 bucket.
// Run: node test.mjs
import worker from "./src/index.js";
import { createHmac } from "node:crypto";

const KEY = "test-key";
const files = { "v1/en/02/2.47.opus": new Uint8Array([1, 2, 3]) };
const env = {
  AUDIO_KEY: KEY,
  ADMIN_KEY: "admin",
  AUDIO: {
    async put(k, b) {
      files[k] = new Uint8Array(b);
    },
    async head(k) {
      return files[k] ? { size: files[k].length } : null;
    },
    async get(k) {
      const b = files[k];
      return b ? { body: b, size: b.length, httpEtag: '"x"' } : null;
    },
  },
};
const sign = (p, t) => createHmac("sha256", KEY).update(`${p}\n${t}`).digest("hex");
const now = Math.floor(Date.now() / 1000);
const u = (p, t = now, s = sign(p, t)) => `https://x.workers.dev${p}?t=${t}&s=${s}`;
const cases = [
  [u("/v1/en/02/2.47.opus"), 200],
  [u("/v1/en/02/2.48.opus"), 404],
  [`https://x.workers.dev/v1/en/02/2.47.opus`, 403],
  [u("/v1/en/02/2.47.opus", now, "0".repeat(64)), 403],
  [u("/v1/en/02/2.47.opus", now - 4 * 86400), 403],
  [u("/v1/../secret"), 404],
  [u("/v1/xx/02/2.47.opus"), 404],
  [u("/v1/en/19/19.1.opus"), 404],
  [u("/v1/manifest.json"), 404],
  [u("/v1/packs/en/02.pack"), 404],
  [u("/v1/packs/en/19.pack"), 404],
  [u("/v1/packs/xx/02.pack"), 404],
  [`https://x.workers.dev/v1/packs/en/02.pack`, 403],
];
let bad = 0;
for (const [url, want] of cases) {
  const r = await worker.fetch(new Request(url), env);
  const ok = r.status === want;
  if (!ok) bad++;
  console.log(ok ? "ok  " : "FAIL", want, r.status, url.slice(0, 70));
}
const p = await worker.fetch(new Request(u("/v1/en/02/2.47.opus"), { method: "POST" }), env);
console.log(p.status === 405 ? "ok  " : "FAIL", 405, p.status, "POST");
const put = (p, auth, body = new Uint8Array([9])) =>
  worker.fetch(new Request(`https://x.workers.dev${p}`, { method: "PUT", headers: { authorization: auth }, body }), env);
for (const [p, auth, want] of [
  ["/v1/hi/18/18.66.opus", "Bearer admin", 200],
  ["/v1/en/13/13.0.opus", "Bearer admin", 200],
  ["/v1/hi/18/18.66.opus", "Bearer nope", 403],
  ["/v1/hi/../x", "Bearer admin", 404],
  ["/v1/packs/bn/18.pack", "Bearer admin", 200],
  ["/v1/packs/bn/18.pack", "Bearer nope", 403],
  // New recordings beside the old ones; nothing in use is replaced (D112).
  ["/v1/en/02/2.47.opus", "Bearer admin", 409],
  ["/v1/packs/bn/18.pack", "Bearer admin", 409],
  ["/v1/bn/01/1.44-ada320ed728303f5.opus", "Bearer admin", 200],
  ["/v1/bn/01/1.44-ada320ed728303f5.opus", "Bearer admin", 409],
  ["/v1/bn/01/1.44-xyz.opus", "Bearer admin", 404],
  ["/v1/packs/bn/01-ada320ed728303f5.pack", "Bearer admin", 200],
  ["/v1/manifest.json", "Bearer admin", 200],
  ["/v1/manifest.json", "Bearer admin", 409],
  ["/v1/manifest-2.json", "Bearer admin", 200],
  ["/v1/manifest-2.json", "Bearer admin", 200],
  ["/v1/manifest-0.json", "Bearer admin", 404],
]) {
  const r = await put(p, auth);
  if (r.status !== want) bad++;
  console.log(r.status === want ? "ok  " : "FAIL", want, r.status, "PUT", p);
}
const own = await worker.fetch(new Request(u("/v1/bn/01/1.44-ada320ed728303f5.opus")), env);
if (own.status !== 200) bad++;
console.log(own.status === 200 ? "ok  " : "FAIL", 200, own.status, "GET a new recording");
const got = await worker.fetch(new Request(u("/v1/hi/18/18.66.opus")), env);
console.log(got.status === 200 ? "ok  " : "FAIL", 200, got.status, "GET after PUT");
if (got.status !== 200) bad++;
// A pack may be bigger than a verse file, but not without limit.
const big = await put("/v1/packs/en/02.pack", "Bearer admin", new Uint8Array(3 * 1024 * 1024));
const huge = await put("/v1/en/02/2.1.opus", "Bearer admin", new Uint8Array(3 * 1024 * 1024));
console.log(big.status === 200 ? "ok  " : "FAIL", 200, big.status, "PUT 3 MB pack");
console.log(huge.status === 413 ? "ok  " : "FAIL", 413, huge.status, "PUT 3 MB verse file");
if (big.status !== 200 || huge.status !== 413) bad++;
const gp = await worker.fetch(new Request(u("/v1/packs/en/02.pack")), env);
const okp = gp.status === 200 && gp.headers.get("content-type") === "application/octet-stream" && gp.headers.get("cache-control") === "no-cache";
console.log(okp ? "ok  " : "FAIL", 200, gp.status, "GET pack", gp.headers.get("content-type"));
if (!okp) bad++;
process.exit(bad || p.status !== 405 ? 1 : 0);
