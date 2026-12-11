"""Bengali meanings (D35, D40) in Nabarun's own voice, cloned with IndicF5.
Reference: input/bn-ref/track37.wav (his recording of script clip 4, chosen 10 Dec).
Renders v1/bn/CC/ID.opus from input/bn.json (Plain Bengali), resumes, pushes every 60
after the loudness gate (D38). Checks per verse:
- length: 0.09 to 0.20 s per Bengali letter (his voice reads about 0.14), else retry;
- Whisper transcript vs text similarity: below 0.45 retry, below 0.65 logged for review.
Verses that fail every seed are logged as FAIL and listed in v1/bn-report-*.json."""
import sys, os, re, json, time, difflib, numpy as np, soundfile as sf, torch
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from common import *
from transformers import AutoModel, pipeline
REF = hf_hub_download(R, 'input/bn-ref/track37.wav', repo_type='dataset')
REF_TEXT = ('বৃষ্টির দিনে ঝালমুড়ি আর ভাঁড়ের চা, এর চেয়ে ভালো আর কী হতে পারে? '
            'পাড়ার রকে বসে আড্ডা, হাসিঠাট্টা, পুরোনো গল্প।')
TEXT = {k: v.replace('"', '') for k, v in json.load(open(hf_hub_download(R, 'input/bn.json', repo_type='dataset'))).items()}  # quote marks confused 11.21
SEEDS = (7, 23, 11, 42)
letters = lambda t: len(re.findall(r'[ঀ-৿]', t))
norm = lambda t: re.sub(r'[^ঀ-৿]', '', t)
# Whisper often writes this voice's Bengali in Roman letters (10 Dec: 15 verses
# scored 0 though the audio was right), so also compare a rough romanisation.
ROM = dict(zip(list('অআইঈউঊঋএঐওঔকখগঘঙচছজঝঞটঠডঢণতথদধনপফবভমযরলশষসহৎংঃ'),
    'a a i i u u ri e oi o ou k kh g gh ng ch chh j jh n t th d dh n t th d dh n p ph b bh m j r l sh sh s h t ng h'.split()))
ROM.update({'\u09dc': 'r', '\u09dd': 'rh', '\u09df': 'y', '\u09bc': ''})  # precomposed and nukta forms
assert len(ROM) == 50
VOW = dict(zip('ািীুূৃেৈোৌ', 'a i i u u ri e oi o ou'.split()))
def roman(t):
    return re.sub(r'[^a-z]', '', ''.join(ROM.get(c) or VOW.get(c) or (c.lower() if c.isascii() else '') for c in t))
def similar(text, heard):
    a = difflib.SequenceMatcher(None, norm(text), norm(heard)).ratio()
    b = difflib.SequenceMatcher(None, roman(text), roman(heard)).ratio()
    return max(a, b)
model = AutoModel.from_pretrained('ai4bharat/IndicF5', trust_remote_code=True).to('cuda')
asr = pipeline('automatic-speech-recognition', model='openai/whisper-large-v3', torch_dtype=torch.float16, device='cuda')
def render(text, seed):
    torch.manual_seed(seed); np.random.seed(seed)
    a = np.asarray(model(text, ref_audio_path=REF, ref_text=REF_TEXT))
    return a.astype(np.float32) / 32768.0 if a.dtype == np.int16 else a.astype(np.float32)
have = done('v1/bn/'); n = 0; t0 = time.time(); rep = {'seeds': {}, 'review': {}, 'fail': []}
for vid, text in TEXT.items():
    c = vid.split('.')[0].zfill(2); f = f'v1/bn/{c}/{vid}.opus'
    if f in have: continue
    ok = False; best = None
    for s in SEEDS:
        try:
            a = render(text, s); per = len(a) / 24000 / max(1, letters(text))
            if not 0.09 <= per <= 0.20:
                print('retry', vid, 'seed', s, f'{per:.3f} s/letter', flush=True); continue
            heard = asr({'raw': a, 'sampling_rate': 24000}, generate_kwargs={'language': 'bengali', 'task': 'transcribe'})['text']
            sim = similar(text, heard)
            if sim < 0.45:
                print('retry', vid, 'seed', s, f'sim {sim:.2f}', flush=True); continue
            sf.write('/tmp/t.wav', a, 24000); opus('/tmp/t.wav', 'out/' + f); n += 1; ok = True
            if s != 7: rep['seeds'][vid] = s
            if sim < 0.65: rep['review'][vid] = round(sim, 2); print('review', vid, f'sim {sim:.2f}', heard, flush=True)
            break
        except Exception as e: print('err', vid, s, e, flush=True)
    if not ok: rep['fail'].append(vid); print('FAIL', vid, flush=True)
    if ok and n % 60 == 0: print('done', n, int(time.time() - t0), 's', flush=True); push(f'bn batch {n}'); os.system('rm -rf out/v1')
os.makedirs('out/v1', exist_ok=True); json.dump(rep, open(f'out/v1/bn-report-{int(t0)}.json', 'w'), ensure_ascii=False, indent=1)
push('bn final'); print('ALL DONE', n, 'fail', len(rep['fail']), 'review', len(rep['review']), int(time.time() - t0), flush=True)
