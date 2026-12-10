"""Meaning audio with Indic Parler-TTS (Apache-2.0). Usage: python parler.py en|hi.
Voices: en Mary, hi Divya, seed 7 (D31). Renders v1/<lang>/CC/ID.opus, resumes, pushes every 60."""
import sys,os,json,torch,soundfile as sf,time
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from common import *
from parler_tts import ParlerTTSForConditionalGeneration
from transformers import AutoTokenizer
lang=sys.argv[1]; spk={'en':'Mary','hi':'Divya'}[lang]
dev='cuda'; M='ai4bharat/indic-parler-tts'
model=ParlerTTSForConditionalGeneration.from_pretrained(M).to(dev)
tok=AutoTokenizer.from_pretrained(M); dtok=AutoTokenizer.from_pretrained(model.config.text_encoder._name_or_path)
Q=" The recording is of very high quality, with the speaker's voice sounding clear and very close up."
def say(text,desc,seed,out):
    torch.manual_seed(seed)
    d=dtok(desc,return_tensors='pt').to(dev); p=tok(text,return_tensors='pt').to(dev)
    a=model.generate(input_ids=d.input_ids,attention_mask=d.attention_mask,prompt_input_ids=p.input_ids,prompt_attention_mask=p.attention_mask)
    sf.write('/tmp/t.wav',a.cpu().numpy().squeeze(),model.config.sampling_rate); opus('/tmp/t.wav',out)
have=done(f'v1/{lang}/'); man={}; n=0; t0=time.time()
for v in verses():
    c=v['id'].split('.')[0].zfill(2); f=f'v1/{lang}/{c}/{v["id"]}.opus'
    if f in have: continue
    try: say(v[lang],f'{spk} speaks at a calm, moderate pace with a warm, clear voice.'+Q,7,'out/'+f); n+=1
    except Exception as e: print('FAIL',v['id'],e,flush=True)
    if n and n%60==0: print('done',n,int(time.time()-t0),'s',flush=True); push(f'{lang} batch {n}'); os.system('rm -rf out/v1')
push(f'{lang} final'); print('ALL DONE',n,int(time.time()-t0),flush=True)
