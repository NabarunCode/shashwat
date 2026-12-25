#!/usr/bin/env python3
"""Put new recordings of one set beside the old ones on R2 (D112).

Nothing that an app already in use relies on is touched: each new file has its
checksum in its name (bn/01/1.44-<checksum>.opus), chapter packs too, and a
NEW numbered list names them. Only app versions made with that number
(audioList in lib/audio/audio_config.dart) read it.

Usage, on Nabarun's PC, from the repo folder:
  python tools/r2/new_takes.py <folder> <set> <base list> <new list> <worker url>
      [--key-file FILE] [--upload]

  <folder>     holds CC/C.V.opus, for example 01/1.44.opus
  <set>        sa-spoken, sa-chant, en, hi or bn
  <base list>  the list to start from, for example manifest.json
  <new list>   for example manifest-2.json

Without --upload it only looks and says what it would do. A verse whose file
is the same as in the base list keeps its old place. The order is files, packs,
then the list; then everything is read back and compared. A run that was cut
off can simply be started again: what is there already is not sent twice.
Never send a list again once an app that reads it is public: use a new number.
Standard library only. The admin key is never printed.
"""
import json, os, re, sys, time, urllib.error
from concurrent.futures import ThreadPoolExecutor

sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from build_packs import MAX_PACK, app_key, groups, pack_bytes, put, short_hash, signed_get  # noqa: E402

REPO = os.path.dirname(os.path.dirname(os.path.dirname(os.path.abspath(__file__))))


def served_at(path, entry):
    """Same as servedAt in lib/audio/audio_store.dart."""
    if len(entry) < 3:
        return path
    stem, ext = os.path.splitext(path)
    return f"{stem}-{entry[1]}{ext}"


def plan(base, folder, name, fetch):
    """(new list, {server path: bytes}). fetch(path, entry) returns a file
    that is already on the server."""
    files = {p: list(e) for p, e in base["files"].items()}
    packs = {k: list(e) for k, e in base.get("packs", {}).items()}
    new = {}
    for dp, _, names in os.walk(folder):
        for n in names:
            if not n.endswith(".opus"):
                continue
            rel = os.path.relpath(os.path.join(dp, n), folder).replace(os.sep, "/")
            if not re.fullmatch(r"(0[1-9]|1[0-8])/\d+\.\d+\.opus", rel) or int(rel[:2]) != int(n.split(".")[0]):
                raise SystemExit(f"bad path {rel}: nothing uploaded")
            b = open(os.path.join(dp, n), "rb").read()
            if not 1024 <= len(b) <= 1024 * 1024 or b[:4] != b"OggS":
                raise SystemExit(f"bad file {rel}: nothing uploaded")
            p = f"{name}/{rel}"
            if p not in files:
                raise SystemExit(f"{p} is not in the base list: nothing uploaded")
            if files[p][:2] != [len(b), short_hash(b)]:
                new[p] = b
                files[p] = [len(b), short_hash(b), 1]
    out = {served_at(p, files[p]): b for p, b in new.items()}
    for key, paths in groups(files).items():
        if not any(p in new for p in paths):
            continue
        body = pack_bytes([(p, new[p] if p in new else fetch(p, files[p])) for p in paths])
        if len(body) > MAX_PACK:
            raise SystemExit(f"pack {key} is too big: nothing uploaded")
        packs[key] = [len(body), short_hash(body), 1]
        out[served_at(f"packs/{key}.pack", packs[key])] = body
    return {**base, "files": files, "packs": packs}, out


def main():
    args, key_file = sys.argv[1:], None
    if "--key-file" in args:
        i = args.index("--key-file")
        key_file = args[i + 1]
        del args[i:i + 2]
    upload = "--upload" in args
    folder, name, base_list, new_list, url = [a for a in args if a != "--upload"]
    if not re.fullmatch(r"manifest-[1-9]\d?\.json", new_list) or new_list == base_list:
        raise SystemExit("the new list needs its own number, like manifest-2.json")
    url, sign = url.rstrip("/"), app_key(REPO)

    def fetch(p, e):
        b = signed_get(url, sign, served_at(p, e))
        if [len(b), short_hash(b)] != e[:2]:
            raise SystemExit(f"{p} on the server does not match its list")
        return b

    raw = signed_get(url, sign, base_list)
    base = json.loads(raw)
    new, out = plan(base, folder, name, fetch)
    verses = [p for p in out if p.endswith(".opus")]
    body = json.dumps(new, separators=(",", ":")).encode()
    print(f"{base_list}: {len(base['files'])} files, {len(base.get('packs', {}))} packs")
    print(f"new: {len(verses)} files and {len(out) - len(verses)} packs, "
          f"{sum(map(len, out.values())) / 1e6:.1f} MB; {new_list}: {len(body)} bytes", flush=True)
    if not upload:
        print("LOOKED ONLY, nothing uploaded")
        return
    admin = os.environ.get("ADMIN_KEY", "")
    if key_file:
        admin = open(key_file, encoding="utf-8-sig").read().strip().removeprefix("ADMIN_KEY=")
    if not admin or any(c.isspace() for c in admin):
        raise SystemExit("no admin key: nothing uploaded")

    def send(p):
        for i in range(4):
            try:
                return put(f"{url}/v1/{p}", admin, out[p], tries=1)
            except urllib.error.HTTPError:
                raise
            except RuntimeError:
                # Sent before (a cut-off run, or a lost answer)? The name holds
                # the checksum, so the same name means the same file.
                try:
                    if signed_get(url, sign, p, tries=1) == out[p]:
                        return 409
                except Exception:
                    pass
                time.sleep(2 ** i)
        raise RuntimeError(f"upload failed: {p}")

    def each(work, paths, word):
        with ThreadPoolExecutor(8) as ex:
            for i, _ in enumerate(ex.map(work, paths), 1):
                if i % 200 == 0 or i == len(paths):
                    print(f"{word} {i}/{len(paths)}", flush=True)

    each(send, verses, "files sent")
    each(send, [p for p in out if p not in verses], "packs sent")
    put(f"{url}/v1/{new_list}", admin, body)

    def same(p):
        if signed_get(url, sign, p) != out[p]:
            raise SystemExit(f"READ BACK DIFFERS: {p}")

    each(same, list(out), "read back")
    if signed_get(url, sign, new_list) != body or signed_get(url, sign, base_list) != raw:
        raise SystemExit("READ BACK DIFFERS: a list")
    print(f"UPLOADED AND VERIFIED: {len(out)} files and {new_list}; {base_list} is unchanged")


if __name__ == "__main__":
    main()
