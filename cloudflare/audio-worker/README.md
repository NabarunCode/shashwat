# Shashwat audio Worker (D42)

Listen-mode audio for the app. The files live in a **private** Cloudflare R2
bucket, `shashwat-audio`. This Worker is the only way in. It runs on the free
`workers.dev` address: https://shashwat-audio.shashwat-app.workers.dev
(account subdomain `shashwat-app`; deployed 10 Dec 2026 from Nabarun's PC,
folder `OneDrive\projects\shashwat-cloudflare`).

```
phone app ──signed GET──▶ Worker (free plan) ──one read──▶ R2 bucket (private)
upload script ──PUT + admin key──▶ Worker ──one write──▶ R2 bucket
```

## The rule it is built around
Nothing may ever be charged to the owner's card (Nabarun, 10 Dec 2026).
Checked against Cloudflare's docs on 10 Dec:

| Piece | Free allowance | Past it | Why we stay inside |
|---|---|---|---|
| Worker requests | 100,000 a day | error 1027, **no bill** (Free plan) | hard cap by Cloudflare |
| R2 reads (Class B) | 10 million a month | **billed** | each request reads at most once, so at most 3.1 million a month |
| R2 writes (Class A) | 1 million a month | billed | only our uploads, a few thousand per batch |
| R2 storage | 10 GB | billed | about 130 MB of audio; uploads are capped at 1 MB a file |
| Egress | free | free | |

No custom domain, no r2.dev public URL, no routes, no paid plan, no cache
rules. R2 is the only part that *can* bill, which is why it is private and
reachable only through the Worker. In the dashboard R2 shows as "R2 Paid"
at $0: that is normal, R2 is always pay-as-you-go with a free allowance and
no hard cap of its own. Workers is on the Free plan (no Workers Paid
subscription), and that plan's daily cap is what bounds R2 reads.

## Who can get a file
- **The app.** `GET /v1/<path>?t=<unix seconds>&s=<hex>`, where `s` is
  HMAC-SHA256 of `"/v1/<path>\n<t>"` with `AUDIO_KEY`. Accepted for 3 days
  either side of the phone's clock. The same key is inside the app
  (`lib/audio/audio_config.dart`, kept as two XORed byte lists), so this
  stops casual link sharing and bulk copying, not a determined person. That
  trade-off was accepted: the app is free and the Sanskrit is public domain;
  what we protect is the free quota.
- **Uploads.** `PUT /v1/<path>` with `authorization: Bearer <ADMIN_KEY>`,
  1 MB at most. `ADMIN_KEY` exists only on Nabarun's PC
  (`OneDrive\projects\shashwat-cloudflare\ADMIN_KEY.secret.txt`) and as a
  Worker secret. Never commit it. If it is lost, make a new one and set it
  again with `wrangler secret put ADMIN_KEY`; nothing else changes.
- Everything else: 403 (bad or missing signature), 404 (any path outside the
  layout below), 405 (other methods).

## Layout (same on R2 and on the phone, under `audio/`)
```
v1/manifest.json            every file: [size, first 16 hex of SHA-256]; "bed" = background file
v1/sa-spoken/CC/C.V.opus    Aryan, spoken Sanskrit (default, D39)
v1/sa-chant/CC/C.V.opus     Vagdhenu chant (Settings option; "sa" in the render dataset)
v1/en/ hi/ bn/CC/C.V.opus   meanings (D31, D40)
v1/bed/tanpura.opus         background drone (D43)
```
CC is the two-digit chapter: `v1/en/02/2.47.opus`, `v1/hi/13/13.0.opus`.

New recordings (D112): each has its checksum in its name
(`v1/bn/01/1.44-<16 hex>.opus`, `v1/packs/bn/01-<16 hex>.pack`) and is named
only in a new numbered list (`v1/manifest-2.json`, read by code 50 and later).
Codes 45 to 49 read `v1/manifest.json`. A PUT to anything that exists is
refused (409), except a numbered list, which may be corrected before release.

## Deploy (from a folder holding these files)
```
npx wrangler login
npx wrangler deploy
type AUDIO_KEY.secret.txt | npx wrangler secret put AUDIO_KEY
type ADMIN_KEY.secret.txt | npx wrangler secret put ADMIN_KEY
npx wrangler r2 bucket dev-url get shashwat-audio     # must say disabled
node test.mjs                                          # local checks, no network
```

## Upload a batch
`tools/r2/new_takes.py <folder> <set> manifest.json manifest-2.json <worker url>
--key-file ... --upload`. It refuses the whole batch if any path or file is
wrong, writes the new list last, and reads everything back. Every batch must pass the loudness
gate (`tools/audio/loudness.py`, D38) first.
