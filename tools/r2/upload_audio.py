#!/usr/bin/env python3
"""Upload Listen audio to R2 through the audio Worker (D42), then the manifest.

Usage:
  ADMIN_KEY=... python3 upload_audio.py <local v1 folder> <worker url> [--dry-run]

The local folder mirrors the server: <dir>/sa-spoken/02/2.47.opus,
<dir>/sa-chant/..., <dir>/en/..., <dir>/hi/..., <dir>/bn/..., <dir>/bed/x.opus.
(The render dataset calls the chant folder "sa"; copy it to "sa-chant".)

Every file is checked first: Opus in Ogg, 1 KB to 1 MB. Files already on the
server with the same checksum (per the current manifest) are skipped, so a
re-run uploads only new or re-recorded verses. Then the chapter packs whose
verses changed are rebuilt and uploaded (D74, build_packs.py). The manifest
goes last, so the app never sees a file or pack listed before it exists.
Standard library only.
"""
import hashlib, json, os, re, sys, time, urllib.request, urllib.error
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_packs import build_and_upload  # noqa: E402

PATH = re.compile(
    r"^(?:(?:sa-spoken|sa-chant|en|hi|bn)/(?:0[1-9]|1[0-8])/(?:[1-9]|1[0-8])\.(?:0|[1-9]\d?)\.opus"
    r"|bed/[a-z0-9-]{1,24}\.opus)$")


def short_hash(b):
    return hashlib.sha256(b).hexdigest()[:16]


def put(url, key, body, tries=4):
    for i in range(tries):
        req = urllib.request.Request(url, data=body, method="PUT",
                                     headers={"authorization": f"Bearer {key}",
                                              "user-agent": "shashwat-upload"})
        try:
            with urllib.request.urlopen(req, timeout=60) as r:
                return r.status
        except urllib.error.HTTPError as e:
            if e.code in (403, 404, 413):
                raise
        except Exception:
            pass
        time.sleep(2 ** i)
    raise RuntimeError(f"upload failed: {url}")


def main():
    args = [a for a in sys.argv[1:] if not a.startswith("--")]
    dry = "--dry-run" in sys.argv
    root, base = args[0], args[1].rstrip("/")
    key = os.environ.get("ADMIN_KEY", "")
    files, bad = {}, []
    for dp, _, names in os.walk(root):
        for n in names:
            full = os.path.join(dp, n)
            rel = os.path.relpath(full, root).replace(os.sep, "/")
            if rel in ("manifest.json", "manifest.previous.json") or rel.endswith(".part"):
                continue
            if not PATH.match(rel):
                bad.append(f"bad path {rel}")
                continue
            b = open(full, "rb").read()
            if not (1024 <= len(b) <= 1024 * 1024) or b[:4] != b"OggS":
                bad.append(f"bad file {rel} ({len(b)} bytes)")
                continue
            files[rel] = b
    if bad:
        print("\n".join(bad[:20]), f"\n{len(bad)} problems: nothing uploaded")
        sys.exit(1)
    manifest = {"files": {p: [len(b), short_hash(b)] for p, b in sorted(files.items())}}
    beds = sorted(p for p in files if p.startswith("bed/"))
    if beds:
        manifest["bed"] = beds[0]
    old, old_packs = {}, {}
    mf = os.path.join(root, "manifest.previous.json")
    if os.path.exists(mf):
        prev = json.load(open(mf))
        old, old_packs = prev.get("files", {}), prev.get("packs", {})
    todo = [p for p in sorted(files) if old.get(p) != manifest["files"][p]]
    sets = {}
    for p in files:
        sets[p.split("/")[0]] = sets.get(p.split("/")[0], 0) + 1
    print("files per set:", sets, "| to upload:", len(todo))
    if dry or not key:
        print("dry run" if dry else "ADMIN_KEY not set: dry run")
        build_and_upload(base, "", manifest, lambda p: files[p], old_packs, dry=True)
        return
    done = 0
    with ThreadPoolExecutor(8) as ex:
        for _ in ex.map(lambda p: put(f"{base}/v1/{p}", key, files[p]), todo):
            done += 1
            if done % 200 == 0:
                print(f"{done}/{len(todo)}", flush=True)
    print(f"uploaded {done} files", flush=True)
    # Packs, then the manifest with files and packs together.
    manifest = build_and_upload(base, key, manifest, lambda p: files[p], old_packs)
    open(mf, "w").write(json.dumps(manifest))


if __name__ == "__main__":
    main()
