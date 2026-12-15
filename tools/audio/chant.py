"""Sanskrit chant with Vagdhenu (Apache-2.0, voice of Prof. Prathosh A P). Run inside a
vagdhenu checkout (see README). Renders v1/sa/CC/ID.opus, resumes, pushes every 60."""
import sys,os,time,unicodedata,json,importlib,subprocess,soundfile as sf,numpy as np
sys.path.insert(0,os.path.dirname(os.path.abspath(__file__))); from common import *
def find(sym):
    p=subprocess.run(['grep','-rl',f'^def {sym}\\|^class {sym}','src'],capture_output=True,text=True).stdout.split()
    m=p[0][4:-3].replace('/','.'); return getattr(importlib.import_module(m),sym)
Renderer=find('Renderer'); det=find('detect_meter_key')
r=Renderer('models/voice_steer_ema_2026-06-17.pt','models/voc_bigvgan_EMA_2026-06-11.pth','src/reference_bank/bank.json',device='cuda',vocab_file='models/vocab.txt')
keys=list(json.load(open('src/reference_bank/bank.json')).keys())
norm=lambda s:''.join(ch for ch in unicodedata.normalize('NFD',s.lower()) if not unicodedata.combining(ch)).replace('sh','s')
K={norm(k):k for k in keys}
have=done('v1/sa/'); n=0; t0=time.time(); meters={}
for v in verses():
    c=v['id'].split('.')[0].zfill(2); f=f'v1/sa/{c}/{v["id"]}.opus'
    if f in have: continue
    try:
        try: m=K.get(norm(det(v['sa'])),'anuṣṭubh')
        except Exception: m='anuṣṭubh'
        meters[v['id']]=m
        sr,a=r.render_one(v['sa'],m,seed=60); sf.write('/tmp/c.wav',np.asarray(a).squeeze(),sr); opus('/tmp/c.wav','out/'+f); n+=1
    except Exception as e: print('FAIL',v['id'],e,flush=True)
    if n and n%60==0: print('done',n,int(time.time()-t0),'s',flush=True); push(f'sa batch {n}'); os.system('rm -rf out/v1')
os.makedirs('out/v1',exist_ok=True); json.dump(meters,open(f'out/v1/sa-meters-{int(t0)}.json','w'),ensure_ascii=False)
push('sa final'); print('ALL DONE',n,int(time.time()-t0),flush=True)
