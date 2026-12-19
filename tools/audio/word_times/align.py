# One-off Hugging Face job (D82; ran 19 Dec 2026 on an A10G, about 1 h): time every word of the meaning audio (en, hi, bn) against
# the Plain text the app shows, with Whisper large-v3 (MIT) via stable-ts (MIT).
# Output: word-times.json {lang: {verse: {"b": file bytes, "w": [[start_cs, end_cs], ...], "p": [prob...]}}}
import json, os, sys, time
import stable_whisper
from huggingface_hub import hf_hub_download, snapshot_download, HfApi

R = 'hinabarun/shashwat-audio-samples'
langs = sys.argv[1].split(',') if len(sys.argv) > 1 else ['en', 'hi', 'bn']
root = snapshot_download(R, repo_type='dataset', allow_patterns=[f'v1/{l}/**' for l in langs] + ['jobs/word-times/gita.json'])
gita = json.load(open(f'{root}/jobs/word-times/gita.json'))
model = stable_whisper.load_model('large-v3', device='cuda')
out = {}
t0 = time.time()
for lang in langs:
    out[lang] = {}
    lim = int(os.environ.get('LIMIT', '0')) or None  # a quick trial run
    for v in gita['verses'][:lim]:
        text = ((v.get('translations') or {}).get(lang) or {}).get('plain')
        ch, n = v['id'].split('.')
        path = f'{root}/v1/{lang}/{int(ch):02d}/{v["id"]}.opus'
        if not text or not os.path.exists(path):
            continue
        words = text.split()
        try:
            res = model.align(path, ' '.join(words), language=lang, verbose=None,
                              original_split=False, regroup=False)
            ws = [w for s in res.segments for w in s.words]
        except Exception as e:
            out[lang][v['id']] = {'b': os.path.getsize(path), 'err': str(e)[:200]}
            continue
        got = [w.word.strip() for w in ws]
        rec = {'b': os.path.getsize(path)}
        if got == words:
            rec['w'] = [[round(w.start * 100), round(w.end * 100)] for w in ws]
            rec['p'] = [round(w.probability, 2) for w in ws]
        else:
            rec['err'] = f'words differ: {len(got)} vs {len(words)}'
            rec['got'] = got[:80]
        out[lang][v['id']] = rec
    print(lang, len(out[lang]), 'done', round(time.time() - t0), 's', flush=True)
json.dump(out, open('/tmp/word-times.json', 'w'), ensure_ascii=False)
if lim: print(json.dumps(out, ensure_ascii=False)[:3000]); sys.exit(0)
HfApi().upload_file(path_or_fileobj='/tmp/word-times.json', path_in_repo=f'jobs/word-times/word-times-{"-".join(langs)}.json',
                    repo_id=R, repo_type='dataset')
print('uploaded', flush=True)
