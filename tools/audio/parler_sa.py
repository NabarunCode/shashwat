"""Spoken Sanskrit (default Listen voice, D39) with Indic Parler-TTS, voice Aryan.
Renders v1/sa-spoken/CC/ID.opus, resumes, pushes every 60 after the loudness gate.
Parler sometimes stops early, so each verse must last 0.17 to 0.45 s per syllable;
otherwise it is re-tried with other seeds, and logged as FAIL if none fit."""
import sys, os, re, time, torch, soundfile as sf
sys.path.insert(0, os.path.dirname(os.path.abspath(__file__))); from common import *
from parler_tts import ParlerTTSForConditionalGeneration
from transformers import AutoTokenizer
dev = 'cuda'; M = 'ai4bharat/indic-parler-tts'
model = ParlerTTSForConditionalGeneration.from_pretrained(M).to(dev)
tok = AutoTokenizer.from_pretrained(M); dtok = AutoTokenizer.from_pretrained(model.config.text_encoder._name_or_path)
DESC = ("Aryan recites slowly and steadily in a deep, calm, devotional voice, with clear pauses between lines."
        " The recording is of very high quality, with the speaker's voice sounding clear and very close up.")
SEEDS = (7, 23, 11, 42, 99)
CONS = 'क-हक़-य़'; VIR = '्'; IND = 'अ-औॠॡ'
def syllables(t):
    return len(re.findall(f'[{CONS}](?!{VIR})', t)) + len(re.findall(f'[{IND}]', t))
def render(text, seed):
    torch.manual_seed(seed)
    d = dtok(DESC, return_tensors='pt').to(dev); p = tok(text, return_tensors='pt').to(dev)
    a = model.generate(input_ids=d.input_ids, attention_mask=d.attention_mask,
                       prompt_input_ids=p.input_ids, prompt_attention_mask=p.attention_mask).cpu().numpy().squeeze()
    return a, model.config.sampling_rate
have = done('v1/sa-spoken/'); n = 0; t0 = time.time(); log = []
for v in verses():
    c = v['id'].split('.')[0].zfill(2); f = f'v1/sa-spoken/{c}/{v["id"]}.opus'
    if f in have: continue
    syl = max(1, syllables(v['sa'])); ok = False
    for s in SEEDS:
        try:
            a, sr = render(v['sa'], s); per = len(a) / sr / syl
            if 0.17 <= per <= 0.45:
                sf.write('/tmp/t.wav', a, sr); opus('/tmp/t.wav', 'out/' + f); n += 1; ok = True
                if s != 7: log.append(f'{v["id"]} seed {s}')
                break
            print('retry', v['id'], 'seed', s, f'{per:.3f} s/syl', flush=True)
        except Exception as e: print('err', v['id'], s, e, flush=True)
    if not ok: print('FAIL', v['id'], flush=True)
    if n and n % 60 == 0 and ok: print('done', n, int(time.time() - t0), 's', flush=True); push(f'sa-spoken batch {n}'); os.system('rm -rf out/v1')
os.makedirs('out/v1', exist_ok=True); open(f'out/v1/sa-spoken-seeds-{int(t0)}.txt', 'w').write('\n'.join(log))
push('sa-spoken final'); print('ALL DONE', n, int(time.time() - t0), flush=True)
