"""Every Bengali meaning again, in Nabarun's voice (25 Dec 2026): IndicF5 from one clip (track35), every try checked, retried
until it passes. env: ONLY (verse ids), MAXS (stop after so many seconds), OUT (dataset folder), ROUNDS."""
import sys,os,json,time,threading,shutil,subprocess as sp
H=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,H)
import numpy as np
from concurrent.futures import ProcessPoolExecutor,ThreadPoolExecutor
import multiprocessing as mp
MAXS=float(os.environ.get('MAXS','900'));OUT=os.environ['OUT'];ROUNDS=int(os.environ.get('ROUNDS','12'));REPO='hinabarun/shashwat-audio-samples'
SOFT=dict(speed=2,pitch=2)
def dec(p):return np.frombuffer(sp.run(['ffmpeg','-v','error','-i',p,'-ac','1','-ar','16000','-f','f32le','-'],capture_output=True,check=True).stdout,np.float32)
def voice_flags(a,text):
    import parselmouth,re
    p=parselmouth.Sound(a.astype(float),16000).to_pitch_ac(time_step=.01,pitch_floor=65,pitch_ceiling=400).selected_array['frequency'];p=p[p>0];f0=float(np.median(p))
    q=len(a)//320;db=20*np.log10(np.sqrt((a[:q*320].reshape(q,320)**2).mean(1))+1e-6);sp_=len(re.findall('[ঀ-৿]',text))/((db>np.percentile(db,90)-26).sum()*.02)
    o=[]
    if not 138<=f0<=168:o.append(('pitch','',2))
    if not 10<=sp_<=14.2:o.append(('speed','',2))
    return o,round(f0,1),round(float(sp_),2)
def pauses(a):
    n=len(a)//160;db=20*np.log10(np.sqrt((a[:n*160].reshape(n,160)**2).mean(1))+1e-6);quiet=db<db.max()-32;out=[];st=None
    for i in range(n):
        if quiet[i] and st is None:st=i
        elif not quiet[i] and st is not None:
            if i-st>=18 and st>0:out.append((st,i))
            st=None
    return out
def timing(a,text,lb):
    """Word starts and the last word's end, in hundredths: the rules of tools/audio/word_times/second_pass.py."""
    import check
    ws=text.split();L=[[c for c in check.norm(w) if c in check.vb] for w in ws]
    if not all(L):return None,'no letters'
    own=[i for i,l in enumerate(L) for _ in l];cs=len(a)/160/len(lb);S0={};last=0
    for t,q in enumerate(check.vit(lb,[check.vb[c] for l in L for c in l])):
        if q%2:S0.setdefault(own[q//2],round(t*cs));last=round((t+1)*cs)
    if len(S0)<len(ws):return None,'a word without sound'
    st=[S0[i] for i in range(len(ws))];gp=pauses(a)
    for s,e in gp:
        i=max((i for i,x in enumerate(st) if x<e),default=None)
        # a word heard right at the end of the pause means word i was said before it
        if i is not None and i+1<len(st) and st[i+1]-e<6 and st[i]<e:st[i]=max(min(st[i],s-8),(st[i-1]+6) if i else 0)
        elif i is not None and st[i]>=s-20:st[i]=e
    # a breath or the end of a word between two pauses starts no word
    nx=[s for s,_ in gp[1:]]+[10**6];off=max((min(abs(e-x) for x in st) for (_,e),n in zip(gp,nx) if n-e>22),default=0);d=np.diff(st+[last])
    return st+[last],'order' if (d<=0).any() else 'a word over 3 s' if d.max()>300 else f'pause {off/100} s from any word' if off>25 else None
def score(a,text,ems,final=False):
    import check
    try:
        f,i=check.faults(a,text,True,ems);g,f0,s=voice_flags(a,text);t=timing(a,text,ems[0]) if final else None;return f+g,dict(times=t,gaps=i['gaps'],miss=i['miss'],stop=i['stop'],pause=i['pause'],f0=f0,speed=s)
    except Exception as e:return [('error',repr(e)[:80],9)],dict(times=None,gaps=[],miss=[],stop=[],pause=[],f0=150,speed=12)
def stretch(w,sr,gaps):
    """Longer pauses where a comma or full stop has a real but short one. Returns the sound and the pauses' new places."""
    m=int(sr*.008);out=[];at=0;add=0.;ng=[];n=0;w=w.copy();k=int(sr*.03);w[-k:]*=np.linspace(1,0,k);w[:k//3]*=np.linspace(0,1,k//3)
    for pc,g,s,e in gaps:
        want=.32 if pc==',' else .5 if pc and pc in '।?!' else 0
        if want and .05<=g<(.22 if pc==',' else .32) and int((s+e)/2*sr)-at>2*m:
            c=int((s+e)/2*sr);x=w[at:c].copy();x[-m:]*=np.linspace(1,0,m)
            if at:x[:m]*=np.linspace(0,1,m)
            q=int((want-g)*sr);out+=[x,np.zeros(q,w.dtype)];ng.append((pc,want,s+add,e+add+q/sr));add+=q/sr;at=c;n+=1
        elif pc not in ',।?!:;-' and g>=.38 and int((s+e)/2*sr)-at>2*m:
            # a stop in the middle of a phrase: keep the first and last tenth of a second of it
            c=int((s+.1)*sr);x=w[at:c].copy();x[-m:]*=np.linspace(1,0,m)
            if at:x[:m]*=np.linspace(0,1,m)
            at=int((e-.1)*sr);out.append(x);ng.append((pc,.2,s+add,s+add+.2));add-=e-s-.2;n+=1
        else:ng.append((pc,g,s+add,e+add))
    x=w[at:].copy()
    if at:x[:m]*=np.linspace(0,1,m)
    return np.concatenate(out+[x]),ng,n
FIX=('comma','stop_pause')
def left(flags,gaps):
    """Faults that stay after stretch(): a short but real pause is repaired there."""
    return [q for q in flags if q[0]!='split' and not(q[0] in FIX and len(q)>3 and q[3]<len(gaps) and .05<=gaps[q[3]][1])]
def pieces(w,sr,gaps,flags,commas):
    """Cuts one try at its sentence ends (and commas): {(first word, last word): (penalty, sound)}, None where a cut has no silence."""
    cuts=[i for i,g in enumerate(gaps) if g[0] and (g[0] in '।?!' or commas and g[0]==',')];o={};a=0;t=0
    for i in cuts+[len(gaps)]:
        end=len(w) if i==len(gaps) else int((gaps[i][2]+gaps[i][3])/2*sr);ok=(i==len(gaps) or gaps[i][1]>=.2) and (a==0 or gaps[a-1][1]>=.2)
        if ok and end-t>sr*.15:o[(a,i)]=(sum(q[2] for q in flags if len(q)<4 or a<=q[3]<=i),w[t:end])
        a=i+1;t=end
    return o,[(x,y) for x,y in zip([0]+[c+1 for c in cuts],cuts+[len(gaps)])]
def join(P,sr):
    def lv(x):
        q=len(x)//480;r=np.sqrt((x[:q*480].reshape(q,480)**2).mean(1));return np.sqrt((r[r>r.max()*.1]**2).mean())
    L_=[lv(x) for x in P];med=np.median(L_);m=int(sr*.005);o=[]
    for x,l in zip(P,L_):
        x=x*np.clip(med/l,.7,1.4);x[:m]*=np.linspace(0,1,m);x[-m:]*=np.linspace(1,0,m);o.append(x.astype(np.float32))
    return np.concatenate(o)
def tempo(w,sr,speed):
    """A little faster or slower, same pitch, when a try is just outside the wanted speed."""
    k=10.5/speed if 9.2<=speed<10.3 else 13.8/speed if 14<speed<=15.6 else 1
    if k==1:return w
    r=sp.run(['ffmpeg','-v','error','-f','f32le','-ar',str(sr),'-ac','1','-i','-','-af',f'atempo={k:.4f}','-f','f32le','-'],input=w.astype(np.float32).tobytes(),capture_output=True,check=True).stdout
    return np.frombuffer(r,np.float32).copy()
def finish(w,sr,out):
    """Loudness and Opus."""
    import loudness as L,soundfile as sf
    t=out[:-5]+'.wav';sf.write(t,np.concatenate([w,np.zeros(int(sr*.15),w.dtype)]),sr);L.normalise_to_opus(t,out);bad=L.check_one(out);os.remove(t);return dec(out),bad
if __name__=='__main__':
    from huggingface_hub import snapshot_download,HfApi
    P=snapshot_download('ai4bharat/IndicF5');sys.path.insert(0,P)
    import torch,soundfile as sf,torchaudio.functional as AF
    import f5_tts.infer.utils_infer as U
    from f5_tts.model import DiT,CFM
    from f5_tts.model.utils import get_tokenizer,convert_char_to_pinyin
    from safetensors.torch import load_file
    from transformers import WavLMForXVector
    import spell,check
    from g2p import norm
    D='cuda';vm,vs=get_tokenizer(P+'/checkpoints/vocab.txt','custom')
    m=CFM(transformer=DiT(dim=1024,depth=22,heads=16,ff_mult=2,text_dim=512,conv_layers=4,text_num_embeds=vs,mel_dim=100),mel_spec_kwargs=dict(n_fft=1024,hop_length=256,win_length=1024,n_mel_channels=100,target_sample_rate=24000,mel_spec_type='vocos'),odeint_kwargs=dict(method='euler'),vocab_char_map=vm)
    sd=load_file(P+'/model.safetensors');voc=U.load_vocoder(vocoder_name='vocos',is_local=False,device='cpu')
    print(m.load_state_dict({k.replace('ema_model._orig_mod.',''):v for k,v in sd.items() if k.startswith('ema_model')},strict=False),voc.load_state_dict({k.replace('vocoder._orig_mod.',''):v for k,v in sd.items() if k.startswith('vocoder')},strict=False));del sd
    m.eval().to(D);voc.to(D);wl=WavLMForXVector.from_pretrained('microsoft/wavlm-base-plus-sv').eval().to(D)
    # bf16 for the transformer only; the rest stays float32 (an fp16 run gave unusable sound)
    if os.environ.get('BF16','1')=='1':
        of=m.transformer.forward
        def fw(*a,**k):
            with torch.autocast('cuda',torch.bfloat16):return of(*a,**k).float()
        m.transformer.forward=fw
    RT='সকালবেলা গঙ্গার ঘাটে বসে ছিলাম। ঠান্ডা হাওয়া, ছোট ছোট ঢেউ, দূরে মন্দিরের ঘণ্টা। মনটা ধীরে ধীরে শান্ত হয়ে এল।. '
    x,sr=sf.read(f'{H}/r35.wav');assert sr==24000;X=torch.tensor(x,dtype=torch.float32)[None];r=X.square().mean().sqrt();X=X*.1/r if r<.1 else X;X=torch.cat([X,torch.zeros(1,1200)],1).to(D);LN=X.shape[-1]//256
    def emb(a):
        a=torch.tensor((a-a.mean())/(a.std()+1e-7),dtype=torch.float32)[None,:320000].to(D)
        with torch.inference_mode():return torch.nn.functional.normalize(wl(a).embeddings[0],dim=0).cpu().numpy()
    REF=emb(AF.resample(X[0].cpu(),24000,16000).numpy())
    def syn(text,seeds,extra):
        d=LN+int(LN/len(RT.encode())*len(text.encode()))+int(extra*24000/256);n=len(seeds)
        torch.manual_seed(seeds[0])
        with torch.inference_mode():
            g,_=m.sample(cond=X.expand(n,-1),text=convert_char_to_pinyin([RT+text]*n),duration=d,steps=32,cfg_strength=2.0,sway_sampling_coef=-1)
            return voc.decode(g.float()[:,LN:].permute(0,2,1)).cpu().numpy()
    ems=lambda a:(check.em(check.MB,a),check.em(check.MX,a))
    G=json.load(open(f'{H}/texts.json'));ids=os.environ.get('ONLY','').split() or list(G)
    S={v:dict(sp={},ex=.35,tries=0,best=None,seg=({},{}),keys=[None,None]) for v in ids};done={};T='/o';os.makedirs(T,exist_ok=True);t0=time.time();api=HfApi()
    path=lambda v,r=T:f"{r}/{int(v.split('.')[0]):02d}/{v}.opus"
    # carry on from an earlier job with the same OUT
    try:
        P0=snapshot_download(REPO,repo_type='dataset',allow_patterns=[OUT+'/*'],local_dir='/prev')+'/'+OUT;old=json.load(open(P0+'/report.json'))
        for v,b in old.items():
            if v not in S or not b['best'] or not os.path.exists(path(v,P0)):continue
            os.makedirs(os.path.dirname(path(v)),exist_ok=True);shutil.copy(path(v,P0),path(v));S[v].update({k:b[k] for k in('best','tries','sp','ex')})
            if not b['best']['flags']:done[v]=1
        print('carried on:',len(done),'done',flush=True)
    except Exception as e:print('fresh start',repr(e)[:80],flush=True)
    R0=int(os.environ.get('FIRST','0'))
    def report():return {v:{k:s[k] for k in('best','tries','sp','ex')} for v,s in S.items()}
    def save():
        json.dump(report(),open(T+'/report.json','w'),ensure_ascii=False,default=float)
        for k in range(3):
            try:api.upload_folder(folder_path=T,path_in_repo=OUT,repo_id=REPO,repo_type='dataset',ignore_patterns=['*.wav','*.try*','*.t.opus']);return
            except Exception as e:print('upload',repr(e)[:150],flush=True);time.sleep(5)
    pool=ProcessPoolExecutor(int(os.environ.get('WORKERS','3')),mp_context=mp.get_context('spawn'));th=ThreadPoolExecutor(int(os.environ.get('WORKERS','3'))+1);up=None;tu=t0
    N0=int(os.environ.get('BATCH','4'));stop=False;tg=0
    if os.environ.get('RECHECK'):
        # files carried on are checked again, with the checks as they are now: those named in bad.json, or all
        q=[]
        B_=f'{H}/bad.json';BAD=set(json.load(open(B_)) if os.path.exists(B_) else ids)
        for v in ids:
            if S[v]['best'] and v in BAD:a=dec(path(v));q.append((v,pool.submit(score,a,G[v],ems(a),True)))
        for v,fu in q:
            fl,i=fu.result();b=S[v]['best'];b.update(flags=fl+[z for z in b['flags'] if z[0]=='voice'],times=i['times'],f0=i['f0'],speed=i['speed'],stop=i['stop']);b['score']=round(sum(z[2] for z in b['flags'])+abs(b['f0']-152)/40+abs(b['speed']-12)/4,2)
            done.pop(v,None) if b['flags'] else done.update({v:1})
        print('checked again:',len(q),'clean',len(done),[(v,[z[:2] for z in S[v]['best']['flags']]) for v in ids if v not in done],round(time.time()-t0),flush=True)
    for v in os.environ.get('SKIP','').split():done[v]=1
    def settle(v,ws,fs):
        """Finish the good raw tries of one verse and keep the best encoded one."""
        s=S[v];R=[f.result() for f in fs];C=[]
        for i,(fl,inf) in enumerate(R):
            fl=left(fl,inf['gaps']);w2,g2,n=stretch(ws[i],24000,inf['gaps'])
            q0=len(w2);w2=tempo(w2,24000,inf['speed']);k_=len(w2)/q0;g2=[(p_,g_*k_,s_*k_,e_*k_) for p_,g_,s_,e_ in g2];fl=[q for q in fl if q[0]!='speed' or not 9.2<=inf['speed']<=15.6]
            C.append((sum(q[2] for q in fl)+abs(inf['f0']-152)/40+abs(inf['speed']-12)/4,w2,[q for q in fl if q[0]=='cut'],0))
            # the best sound so far for each sentence, and for each phrase between commas
            for cm in (0,1):
                P,keys=pieces(w2,24000,g2,fl,cm);s['keys'][cm]=keys
                for k,(pen,x) in P.items():
                    pen+=abs(inf['f0']-152)/60
                    if k not in s['seg'][cm] or pen<s['seg'][cm][k][0]:s['seg'][cm][k]=(pen,x)
        C.sort(key=lambda c:c[0]);C=C[:2];best=C[0][0]
        for cm in (0,1):
            sg=[s['seg'][cm].get(k) for k in s['keys'][cm]]
            if len(sg)>1 and all(sg) and (max(x[0] for x in sg)<1.4 or cm==0) and sum(x[0] for x in sg)<best-.9:
                C.append((sum(x[0] for x in sg),join([x[1] for x in sg],24000),[],1+cm));break
        J=[]
        for i,(pen,w,cutoff,kind) in enumerate(C):
            o=path(v)[:-5]+f'.{i}.t.opus';os.makedirs(os.path.dirname(o),exist_ok=True)
            try:a,bad=finish(w,24000,o)
            except Exception as e:print('finish',v,repr(e)[:100]);continue
            J.append((i,cutoff,o,a,bad,kind))
        return R,J
    for rd in range(R0,R0+ROUNDS):
        todo=[v for v in ids if v not in done]
        if not todo or stop:break
        cnt={};pend=[];N=3 if rd==0 and N0>3 else N0
        def close(item):
            v,fut=item;s=S[v];R,J=fut.result();ok=False
            fl=[pool.submit(score,a,G[v],ems(a),True) for _,_,_,a,_,_ in J]
            for (i,cutoff,o,a,bad,sl),f in zip(J,fl):
                q,info=f.result();sim=float(REF@emb(a));q=q+cutoff+([('voice','',3)] if sim<.94 else [])+([('loudness',str(bad),9)] if bad else []);sc=sum(z[2] for z in q)+abs(info['f0']-152)/40+abs(info['speed']-12)/4
                if s['best'] is None or sc<s['best']['score']:
                    s['best']=dict(score=round(sc,2),flags=q,f0=info['f0'],speed=info['speed'],sim=round(sim,3),stop=info['stop'],commas=[round(g[1],2) for g in info['gaps'] if g[0]==','],pause=info['pause'],joined=sl,times=info['times'],round=rd,bytes=os.path.getsize(o));os.replace(o,path(v))
                    if not q:ok=True
                else:os.remove(o)
            if ok or (s['best'] and not s['best']['flags']):done[v]=1;s['seg']=({},{});return
            nc=ns=0
            for q,i in R:
                for z in q:cnt[z[0]]=cnt.get(z[0],0)+1
                nc+=any(z[0] in('comma','swallowed') for z in q)
                for w,k in i['miss']:s['sp'].setdefault(w,[]);k in s['sp'][w] or s['sp'][w].append(k)
            if nc*2>=len(R):s['ex']=min(.75,s['ex']+.15)
        for n,v in enumerate(todo):
            if time.time()-t0>MAXS:stop=True;break
            s=S[v];ov={w:spell.norm(w) for w in s['sp']}
            for w,ks in s['sp'].items():
                b=spell.R0.get(w,w)
                if b==w:
                    for k in sorted(ks,reverse=True):b=spell.with_o(b,k)
                ov[w]=b
            for w,x in spell.ALT.items():ov[w]=x[rd%len(x)]
            text=spell.spoken(spell.vowels(G[v],rd),{**(spell.R1 if rd%2 else spell.R0),**ov});tg0=time.time()
            ws=syn(text,[1000*rd+n%997+7],s['ex']*text.count(',')+.25) if N==1 else syn(text,[1000*rd+7+k for k in range(N)],s['ex']*text.count(',')+.25)
            s['tries']+=N;tg+=time.time()-tg0
            ws=[w for w in ws if np.isfinite(w).all()]
            if len(ws)<N:print('BAD',v,N-len(ws),flush=True)
            if not ws:continue
            fs=[]
            for w in ws:
                a=AF.resample(torch.tensor(w),24000,16000).numpy();fs.append(pool.submit(score,a,G[v],ems(a)))
            pend.append((v,th.submit(settle,v,ws,fs)))
            while pend and (len(pend)>12 or pend[0][1].done()):close(pend.pop(0))
            if n<3 or n%25==0:print('round',rd,n,'of',len(todo),'done',len(done),'t',round(time.time()-t0),'gen',round(tg),flush=True)
            if time.time()-tu>900 and (up is None or not up.is_alive()):tu=time.time();up=threading.Thread(target=save);up.start()
        while pend:close(pend.pop(0))
        print('ROUND',rd,'done',len(done),'of',len(ids),'t',round(time.time()-t0),sorted(cnt.items(),key=lambda z:-z[1])[:12],flush=True)
    if up:up.join()
    save();print('ALL DONE',len(done),'of',len(ids),round(time.time()-t0),flush=True)
    for v in ids:
        if v not in done and len(ids)<60:print(v,S[v]['best'] and (S[v]['best']['flags'],S[v]['tries']),S[v]['sp'],S[v]['ex'],flush=True)
