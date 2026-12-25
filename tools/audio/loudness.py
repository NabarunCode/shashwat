"""Loudness normalise and gate for every Listen-mode audio file (D38).

Target (all languages, all voices): integrated loudness -16 LUFS +/- 1,
true peak at or below -1.5 dBTP. Every rendered file goes through
normalise_to_opus(); every batch goes through gate() before anyone hears it.
Needs ffmpeg on PATH.

CLI:  python tools/audio/loudness.py check DIR      # gate a folder, exit 1 on any miss
      python tools/audio/loudness.py fix IN_DIR OUT_DIR   # normalise a folder, then gate it
"""
import json, os, subprocess, sys
from concurrent.futures import ThreadPoolExecutor

TARGET_LUFS = -16.0
LUFS_TOLERANCE = 1.0
MAX_TRUE_PEAK = -1.5
MIN_SECONDS = 1.0
# Limiter ceilings tried in order (about -2, -3, -4.4, -6 dBFS sample peak).
LIMITS = (0.79, 0.7, 0.6, 0.5)
EXTS = (".opus", ".ogg", ".wav", ".mp3")


def measure(path):
    """Return dict(lufs, tp, lra, thresh, offset, seconds) for one file."""
    r = subprocess.run(
        ["ffmpeg", "-hide_banner", "-nostats", "-i", path, "-af",
         f"loudnorm=I={TARGET_LUFS}:TP={MAX_TRUE_PEAK}:LRA=11:print_format=json",
         "-f", "null", "-"], capture_output=True, text=True)
    err = r.stderr
    j = json.loads(err[err.rindex("{"):err.rindex("}") + 1])
    d = subprocess.run(["ffprobe", "-v", "error", "-show_entries", "format=duration",
                        "-of", "csv=p=0", path], capture_output=True, text=True).stdout.strip()
    return dict(lufs=float(j["input_i"]), tp=float(j["input_tp"]), lra=float(j["input_lra"]),
                thresh=float(j["input_thresh"]), offset=float(j["target_offset"]),
                seconds=float(d or 0))


def normalise_to_opus(src, out, bitrate="32k"):
    """Gain to -16 LUFS plus a peak limiter, then Opus mono 48 kHz.
    Tries the gentlest limiter ceiling first (Opus at 32 kbps can add up to
    about 2 dB of peak overshoot), re-measures the encoded file and corrects
    the gain. Raises if no setting passes the gate. Returns the source measurement."""
    m0 = measure(src)
    os.makedirs(os.path.dirname(out) or ".", exist_ok=True)
    problems = ["not tried"]
    for limit in LIMITS:
        gain = TARGET_LUFS - m0["lufs"]
        for _ in range(4):
            f = f"volume={gain:.2f}dB,alimiter=limit={limit}:level=false:attack=2:release=60"
            subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", src, "-af", f,
                            "-ar", "48000", "-ac", "1", "-c:a", "libopus", "-b:a", bitrate, out], check=True)
            m = measure(out)
            problems = check_one(out, m)
            if not problems and abs(m["lufs"] - TARGET_LUFS) <= 0.4:
                return m0
            if m["tp"] > MAX_TRUE_PEAK:
                break  # ceiling too high for this file: try a lower one
            gain += TARGET_LUFS - m["lufs"]
        if not problems:
            return m0
    # Fallback for spiky voices where Opus overshoot is erratic: sweep gain
    # in small steps per ceiling and keep the passing file closest to target.
    best = None
    for limit in LIMITS:
        base = TARGET_LUFS - m0["lufs"]
        for step in range(-4, 9):
            gain = base + 0.25 * step
            tmp = out + ".try.opus"
            f = f"volume={gain:.2f}dB,alimiter=limit={limit}:level=false:attack=2:release=60"
            subprocess.run(["ffmpeg", "-y", "-hide_banner", "-loglevel", "error", "-i", src, "-af", f,
                            "-ar", "48000", "-ac", "1", "-c:a", "libopus", "-b:a", bitrate, tmp], check=True)
            m = measure(tmp)
            if not check_one(tmp, m) and (best is None or abs(m["lufs"] - TARGET_LUFS) < best[0]):
                best = (abs(m["lufs"] - TARGET_LUFS), tmp + ".best")
                os.replace(tmp, best[1])
        if best and best[0] <= 0.5:
            break
    for leftover in (out + ".try.opus",):
        if os.path.exists(leftover):
            os.remove(leftover)
    if best:
        os.replace(best[1], out)
        return m0
    raise RuntimeError(f"{out}: {'; '.join(problems)}")


def check_one(path, m=None):
    m = m or measure(path)
    p = []
    if abs(m["lufs"] - TARGET_LUFS) > LUFS_TOLERANCE:
        p.append(f"loudness {m['lufs']:.1f} LUFS (want {TARGET_LUFS:g} +/- {LUFS_TOLERANCE:g})")
    if m["tp"] > MAX_TRUE_PEAK:
        p.append(f"peak {m['tp']:.1f} dBTP (max {MAX_TRUE_PEAK:g})")
    if m["seconds"] < MIN_SECONDS:
        p.append(f"only {m['seconds']:.2f} s long")
    return p


def files_in(root):
    return sorted(os.path.join(d, f) for d, _, fs in os.walk(root) for f in fs if f.endswith(EXTS))


def gate(root):
    """Measure every file under root. Returns (report, failures). Any failure fails the batch."""
    fs = files_in(root)
    def one(p):
        try:
            m = measure(p); return p, m, check_one(p, m)
        except Exception as e:
            return p, None, [f"could not measure: {e}"]
    with ThreadPoolExecutor(os.cpu_count()) as ex:
        res = list(ex.map(one, fs))
    fails = [(p, pr) for p, _, pr in res if pr]
    ok = [m for _, m, pr in res if m and not pr]
    report = dict(files=len(fs), passed=len(ok), failed=len(fails))
    if ok:
        lu = sorted(m["lufs"] for m in ok); tp = sorted(m["tp"] for m in ok)
        report.update(lufs_min=lu[0], lufs_max=lu[-1], peak_max=tp[-1])
    return report, fails


def main(argv):
    if len(argv) >= 2 and argv[0] == "check":
        rep, fails = gate(argv[1])
    elif len(argv) >= 3 and argv[0] == "fix":
        src, dst = argv[1], argv[2]
        def one(p):
            rel = os.path.splitext(os.path.relpath(p, src))[0] + ".opus"
            try:
                m = normalise_to_opus(p, os.path.join(dst, rel)); return rel, m, None
            except Exception as e:
                return rel, None, str(e)
        with ThreadPoolExecutor(os.cpu_count()) as ex:
            done = list(ex.map(one, files_in(src)))
        for rel, _, e in done:
            if e: print("FIX FAILED", rel, "|", e)
        rep, fails = gate(dst)
        before = [m for _, m, _ in done if m]
        if before:
            rep.update(before_lufs_min=min(m["lufs"] for m in before),
                       before_lufs_max=max(m["lufs"] for m in before),
                       before_peak_max=max(m["tp"] for m in before))
    else:
        print(__doc__); return 2
    for p, pr in fails[:50]:
        print("FAIL", p, "|", "; ".join(pr))
    print("GATE", "PASS" if not fails else "FAIL", json.dumps(rep))
    return 0 if not fails and rep["files"] else 1


if __name__ == "__main__":
    sys.exit(main(sys.argv[1:]))
