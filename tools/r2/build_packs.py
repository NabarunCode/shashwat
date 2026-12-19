#!/usr/bin/env python3
"""Build one pack per chapter of each audio set and upload them (D74).

Why: every request to the free audio Worker counts toward its 100,000-a-day
limit, shared by every reader. "Download all audio" took 1,402 requests (one
per file); with packs it takes 36, and the background chapter fetch after a
Listen tap takes 2 instead of about 150.

Usage (on Nabarun's PC, from the repo folder):
  ADMIN_KEY=... python3 tools/r2/build_packs.py <worker url> [--dry-run]
      [--cache <folder>]

It reads the live manifest, downloads every listed verse file through the
Worker (signed with the app's key, read from lib/audio/audio_config.dart),
keeping copies in the cache folder so a re-run downloads only changed files.
Each file is checked against the manifest's size and checksum. It then builds
the 90 packs (5 sets x 18 chapters), uploads the packs that changed and,
last, the manifest with a "packs" entry added, so the app never sees a pack
listed before it exists. The first run makes about 3,500 Worker requests
(3.5% of one day's limit); later runs only the changed files and packs.

upload_audio.py calls build_and_upload() itself after uploading new verse
files, with those files read from the local folder.

Pack format (also read by lib/audio/audio_store.dart, readPack):
  b"SHPK1\\n", 4-byte big-endian header length, UTF-8 JSON header
  {"files": [[path, size, short hash], ...]}, then the files' bytes one
  after another in the header's order. Paths are sorted by verse number.

Standard library only.
"""
import hashlib, hmac, json, os, re, struct, sys, time, urllib.request, urllib.error
from concurrent.futures import ThreadPoolExecutor

MAGIC = b"SHPK1\n"
VERSE = re.compile(r"^(sa-spoken|sa-chant|en|hi|bn)/(0[1-9]|1[0-8])/(\d+)\.(\d+)\.opus$")
MAX_PACK = 16 * 1024 * 1024  # the Worker's upload limit for a pack


def short_hash(b):
    return hashlib.sha256(b).hexdigest()[:16]


def pack_bytes(entries):
    """entries: list of (path, bytes) in order. Returns the pack."""
    header = json.dumps(
        {"files": [[p, len(b), short_hash(b)] for p, b in entries]},
        separators=(",", ":"), ensure_ascii=True).encode()
    return MAGIC + struct.pack(">I", len(header)) + header + b"".join(b for _, b in entries)


def read_pack(raw):
    """The (path, size, hash, bytes) list of a pack; raises ValueError."""
    if raw[:6] != MAGIC:
        raise ValueError("not a pack")
    (n,) = struct.unpack(">I", raw[6:10])
    files = json.loads(raw[10:10 + n])["files"]
    at, out = 10 + n, []
    for p, size, h in files:
        out.append((p, size, h, raw[at:at + size]))
        at += size
    if at != len(raw):
        raise ValueError("bad length")
    return out


def verse_order(path):
    m = VERSE.match(path)
    return (int(m.group(3)), int(m.group(4)))


def groups(manifest_files):
    """{"en/02": [paths sorted by verse]} for every verse file listed."""
    out = {}
    for p in manifest_files:
        m = VERSE.match(p)
        if m:
            out.setdefault(f"{m.group(1)}/{m.group(2)}", []).append(p)
    return {k: sorted(v, key=verse_order) for k, v in sorted(out.items())}


def build_all(manifest, get_bytes):
    """{key: pack bytes}. get_bytes(path) returns the checked file."""
    packs = {}
    for key, paths in groups(manifest["files"]).items():
        entries = []
        for p in paths:
            b = get_bytes(p)
            size, h = manifest["files"][p]
            if len(b) != size or short_hash(b) != h:
                raise RuntimeError(f"{p} does not match the manifest")
            entries.append((p, b))
        packs[key] = pack_bytes(entries)
        if len(packs[key]) > MAX_PACK:
            raise RuntimeError(f"pack {key} is {len(packs[key])} bytes, over the limit")
    return packs


def put(url, key, body, tries=4):
    for i in range(tries):
        req = urllib.request.Request(url, data=body, method="PUT",
                                     headers={"authorization": f"Bearer {key}",
                                              "user-agent": "shashwat-upload"})
        try:
            with urllib.request.urlopen(req, timeout=120) as r:
                return r.status
        except urllib.error.HTTPError as e:
            if e.code in (403, 404, 413):
                raise
        except Exception:
            pass
        time.sleep(2 ** i)
    raise RuntimeError(f"upload failed: {url}")


def build_and_upload(base, admin_key, manifest, get_bytes, old_packs=None, dry=False):
    """Builds every pack, uploads the changed ones, then the manifest with
    "packs". Returns the new manifest. old_packs: the "packs" entry of the
    manifest now live, so unchanged packs are not uploaded again."""
    old_packs = old_packs or {}
    packs = build_all(manifest, get_bytes)
    entries = {k: [len(b), short_hash(b)] for k, b in packs.items()}
    todo = [k for k in packs if old_packs.get(k) != entries[k]]
    sizes = sorted(len(b) for b in packs.values())
    print(f"{len(packs)} packs, {sum(sizes) / 1e6:.1f} MB in all, largest "
          f"{sizes[-1] / 1e6:.2f} MB | to upload: {len(todo)}", flush=True)
    new = dict(manifest)
    new["packs"] = entries
    if dry or not admin_key:
        print("dry run" if dry else "ADMIN_KEY not set: dry run")
        return new
    with ThreadPoolExecutor(4) as ex:
        list(ex.map(lambda k: put(f"{base}/v1/packs/{k}.pack", admin_key, packs[k]), todo))
    body = json.dumps(new, separators=(",", ":")).encode()
    put(f"{base}/v1/manifest.json", admin_key, body)
    print(f"uploaded {len(todo)} packs and the manifest ({len(body)} bytes)", flush=True)
    return new


# Reading through the Worker ---------------------------------------------------

def app_key(repo):
    """The app's signing key, rebuilt the way audio_config.dart does."""
    src = open(os.path.join(repo, "lib", "audio", "audio_config.dart")).read()
    lists = {}
    for name in ("_a", "_b"):
        m = re.search(r"const " + name + r" = <int>\[(.*?)\];", src, re.S)
        lists[name] = [int(x) for x in re.findall(r"\d+", m.group(1))]
    return "".join(chr(x ^ y) for x, y in zip(lists["_a"], lists["_b"]))


def signed_get(base, key, path, tries=4):
    p = f"/v1/{path}"
    for i in range(tries):
        t = str(int(time.time()))
        s = hmac.new(key.encode(), f"{p}\n{t}".encode(), hashlib.sha256).hexdigest()
        req = urllib.request.Request(f"{base}{p}?t={t}&s={s}",
                                     headers={"user-agent": "shashwat-packs"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return r.read()
        except urllib.error.HTTPError as e:
            if e.code in (403, 404):
                raise
        except Exception:
            pass
        time.sleep(2 ** i)
    raise RuntimeError(f"download failed: {path}")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    dry = "--dry-run" in sys.argv
    base = args[0].rstrip("/")
    repo = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))
    cache = os.path.join(repo, "build", "audio-cache")
    if "--cache" in sys.argv:
        cache = sys.argv[sys.argv.index("--cache") + 1]
        args = [a for a in args if a != cache]
    key = app_key(repo)
    manifest = json.loads(signed_get(base, key, "manifest.json"))
    files = manifest["files"]
    want = [p for g in groups(files).values() for p in g]

    def cached(p):
        f = os.path.join(cache, p)
        if os.path.exists(f):
            b = open(f, "rb").read()
            if [len(b), short_hash(b)] == files[p]:
                return b
        return None

    todo = [p for p in want if cached(p) is None]
    print(f"{len(want)} verse files listed, {len(todo)} to download", flush=True)
    done = 0

    def fetch(p):
        b = signed_get(base, key, p)
        if [len(b), short_hash(b)] != files[p]:
            raise RuntimeError(f"{p} does not match the manifest")
        f = os.path.join(cache, p)
        os.makedirs(os.path.dirname(f), exist_ok=True)
        open(f + ".part", "wb").write(b)
        os.replace(f + ".part", f)

    with ThreadPoolExecutor(8) as ex:
        for _ in ex.map(fetch, todo):
            done += 1
            if done % 500 == 0:
                print(f"{done}/{len(todo)}", flush=True)
    build_and_upload(base, os.environ.get("ADMIN_KEY", ""), manifest,
                     lambda p: cached(p), old_packs=manifest.get("packs"), dry=dry)


if __name__ == "__main__":
    main()
