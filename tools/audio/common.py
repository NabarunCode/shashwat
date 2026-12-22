"""Shared helpers for the Hugging Face audio render jobs (D31, D33, D38).
Every file is loudness-normalised on encode, and every batch is gated
(tools/audio/loudness.py) before it is pushed to the dataset."""
import json, lzma, os, sys, time
from huggingface_hub import hf_hub_download, HfApi
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__)))
from loudness import normalise_to_opus, gate

R = 'hinabarun/shashwat-audio-samples'


def verses():
    a = json.load(open(hf_hub_download(R, 'input/v12.json', repo_type='dataset')))
    b = json.loads(lzma.decompress(open(hf_hub_download(R, 'input/rest.json.xz', repo_type='dataset'), 'rb').read()))
    v = a + b; print('verses', len(v), flush=True); return v


def done(prefix):
    try: return {f for f in HfApi().list_repo_files(R, repo_type='dataset') if f.startswith(prefix)}
    except Exception: return set()


def opus(wav, out):
    """Encode one rendered wav: -16 LUFS, peak <= -1.5 dBTP, Opus 32 kbps mono. Raises on a miss."""
    normalise_to_opus(wav, out)


def push(msg):
    """Gate everything in out/ (D38), then upload. A failed gate stops the job."""
    rep, fails = gate('out')
    print('GATE', rep, flush=True)
    if fails:
        for p, pr in fails[:20]: print('GATE FAIL', p, pr, flush=True)
        raise SystemExit('loudness gate failed: not uploading')
    for i in range(4):
        try: HfApi().upload_folder(folder_path='out', repo_id=R, repo_type='dataset', commit_message=msg); return
        except Exception as e: print('upload retry', e, flush=True); time.sleep(20 * (i + 1))
