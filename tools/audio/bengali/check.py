"""All Bengali checks on one clip (25 Dec 2026): comma pauses, pitch at full stops, dropped or added o, e/ae, open/closed o,
aspirates, RR/r, s/sh, swallowed words, pauses inside a phrase, cut-off end. faults(audio16k, text) -> [(kind, word, weight)]."""
import sys,os,re,json,glob,difflib
H=os.path.dirname(os.path.abspath(__file__));sys.path.insert(0,H)
import numpy as np,torch,parselmouth
from huggingface_hub import hf_hub_download
from transformers import Wav2Vec2ForCTC
import lex
from g2p import g2p,IDX_of,norm,C
DEV='cuda' if torch.cuda.is_available() else 'cpu'
MB='arijitx/wav2vec2-xls-r-300m-bengali';MX='facebook/wav2vec2-xlsr-53-espeak-cv-ft'
vb=json.load(open(hf_hub_download(MB,'vocab.json')));vx=json.load(open(hf_hub_download(MX,'vocab.json')))
iv={i:c for c,i in vb.items()};IDX=IDX_of(vx);PX=vx['<pad>'];PB=vb['[PAD]'];_m={}
def model(n):
    if n not in _m:_m[n]=Wav2Vec2ForCTC.from_pretrained(n).eval().to(DEV)
    return _m[n]
def em(n,a):
    x=(a-a.mean())/(a.std()+1e-7)
    with torch.inference_mode():return torch.log_softmax(model(n)(torch.tensor(x,dtype=torch.float32)[None].to(DEV)).logits[0].float(),-1).cpu().numpy()
def vit(lp,T):
    n=2*len(T)+1;lab=[PB if i%2==0 else T[i//2] for i in range(n)]
    sk=np.array([i%2==1 and i>1 and lab[i]!=lab[i-2] for i in range(n)])
    s=np.full(n,-1e9);s[:2]=lp[0,lab[:2]];bk=np.zeros((len(lp),n),np.int8);e=lp[:,lab]
    for t in range(1,len(lp)):
        c=np.stack([s,np.r_[-1e9,s[:-1]],np.where(sk,np.r_[-1e9,-1e9,s[:-2]],-1e9)]);bk[t]=c.argmax(0);s=c.max(0)+e[t]
    k=n-1 if s[-1]>s[-2] else n-2;o=[]
    for t in range(len(lp)-1,-1,-1): o.append(k);k-=int(bk[t,k])
    return o[::-1]
# first vowel of each word by its place in the verse: the same letters can be said two ways (দেখে: dyakhe, sees; dekhe, having seen)
_T=json.load(open(H+'/texts.json'));VOW={_T[v]:d for v,d in json.load(open(H+'/vowels.json')).items()}
def lse(a):m=a.max(-1);return m+np.log(np.exp(a-m[...,None]).sum(-1))
def ctc(E,seq,gar):
    n=2*len(seq)+3;T=len(gar);lab=np.empty((T,n));lab[:,0]=gar;lab[:,-1]=gar
    for i in range(1,n-1): lab[:,i]=E['_'] if i%2 else E[seq[i//2-1]]
    s=np.full(n,-1e9);s[:3]=lab[0,:3]
    can=np.array([i>=2 and i%2==0 and (i==2 or i==n-1 or seq[i//2-1]!=seq[i//2-2]) for i in range(n)])
    for t in range(1,T): s=np.maximum(np.maximum(s,np.r_[-1e9,s[:-1]]),np.where(can,np.r_[-1e9,-1e9,s[:-2]],-1e9))+lab[t]
    return float(max(s[-1],s[-2],s[-3]))
st=lambda f:12*np.log2(f/100)
NFC=lambda w:norm(w)
DEC=lambda w:w.replace('\u09dc','\u09a1\u09bc').replace('\u09dd','\u09a2\u09bc').replace('\u09df','\u09af\u09bc')
SW={'খ':'ক','ঘ':'গ','ছ':'চ','ঝ':'জ','ঠ':'ট','ঢ':'ড','থ':'ত','ধ':'দ','ফ':'প','ভ':'ব'}
def faults(a,text,detail=False,ems=None):
    a=a.astype(np.float32);ws=text.split();clean=[re.sub('[^\u0980-\u09ff]','',NFC(w)) for w in ws]
    lb,lx=ems or (em(MB,a),em(MX,a));dur=len(a)/16000;out=[];miss=[]
    L=[[c for c in NFC(w) if c in vb] for w in ws];own=[i for i,l in enumerate(L) for _ in l];ch=[c for l in L for c in l]
    p=vit(lb,[vb[c] for c in ch]);dt=dur/len(lb);W=[[None,None] for _ in ws];LT=[{} for _ in ws]
    for t,k in enumerate(p):
        if k%2:
            w=W[own[k//2]]
            if w[0] is None:w[0]=t*dt
            w[1]=(t+1)*dt;LT[own[k//2]].setdefault(k//2,t*dt+dt/2)
    LT=[[(ch[k],t) for k,t in d.items()] for d in LT]
    m=len(a)//80;db=20*np.log10(np.sqrt((a[:m*80].reshape(m,80)**2).mean(1))+1e-6);p90=np.percentile(db,90);th=p90-26
    snd=parselmouth.Sound(a.astype(float),16000);f=snd.to_pitch_ac(time_step=.01,pitch_floor=65,pitch_ceiling=350);f0=f.selected_array['frequency'];ft=f.xs()
    def gap(i):
        A,B=W[i][1],W[i+1][0]
        if A is None or B is None:return None
        lo=max(0,int((A-.12)/.005));hi=min(m,int((B+.10)/.005));best=(0,lo);run=0
        for k in range(lo,hi):
            run=run+1 if db[k]<th else 0
            if run>best[0]:best=(run,k)
        if best[1]==hi-1:
            k=hi
            while k<m and db[k]<th:k+=1
            best=(best[0]+k-hi,k-1)
        e=(best[1]+1)*.005;return best[0]*.005,e-best[0]*.005,e
    allm=st(f0[f0>0]);med=np.median(allm)
    def tail(te,tb):
        q=(f0>0)&(ft<te+.02)&(ft>max(tb,te-.6));t=ft[q];s=st(f0[q]);ok=abs(s-med)<11;t,s=t[ok],s[ok]
        if len(s)<12:return None
        s=np.array([np.median(s[max(0,i-2):i+3]) for i in range(len(s))]);T=t[-1];z=(t<T-.12)&(t>T-.45);last=np.median(s[-6:])
        return float(last-(np.median(s[z]) if z.any() else s[0])),float(last-med)
    info=dict(gaps=[],comma=[],stop=[],pause=[]);t0=0;n=len(ws)
    for i,w in enumerate(ws):
        pc=re.sub(r'["\']','',w)[-1:];lw=i==n-1;g=None if lw else gap(i)
        if not lw:
            info['gaps'].append((pc,)+tuple(g or (0,0,0)))
            if g is None: out.append(('swallowed',w,3,i));continue
            if pc==',':
                info['comma'].append(round(g[0],2))
                if g[0]<.15:out.append(('comma',w,4,i))
            elif pc in '।?!':
                if g[0]<.25:out.append(('stop_pause',w,4,i))
            elif pc not in ':;-' and g[0]>=.35:
                info['pause'].append((w,round(g[0],2)))
                if g[0]>=.45:out.append(('split',w,1.5,i))
        if pc in '।!' or (lw and pc not in '?,'):
            te=(np.where(db>th)[0][-1]+1)*.005 if lw else g[1];q=tail(te,t0)
            if q:
                info['stop'].append((round(q[0],1),round(q[1],1)))
                if q[0]>1.5 and q[1]>-1:out.append(('rise',w,4,i))
                elif q[1]>1.5:out.append(('high_end',w,2,i))
        if g and pc in '।?!':t0=g[2]
    raw=[];pv=-1
    for q in lb.argmax(1):
        if q!=pv and q!=PB:raw.append(q)
        pv=q
    f=lambda t:re.sub('[^\u0980-\u09ff]','',t).replace('\u09bc','')
    dec=f(norm(''.join(iv.get(int(q),'') for q in raw)));wl=[f(norm(w)) for w in ws];want=''.join(wl);ow=[i for i,w in enumerate(wl) for _ in w]
    # arijitx writes ড়, ঢ়, য় with a separate dot; norm joins them, so both sides are compared joined
    for o,i1,i2,j1,j2 in difflib.SequenceMatcher(None,want,dec,False).get_opcodes():
        if o!='equal':
            at=ow[min(i1,len(ow)-1)]
            if (j2-j1)-(i2-i1)>=4:out.append(('extra_sound','',4,at))
            if (i2-i1)-(j2-j1)>=5:out.append(('missing_sound','',4,at))
    if db[-8:].max()>p90-14:out.append(('cut',ws[-1],4,n-1))
    E={k:lse(lx[:,ix]) for k,ix in IDX.items()};E['_']=lx[:,PX];gx=lx.max(1)-1;dx=dur/len(lx);gb=lb.max(1)-1
    fo=None;VW=VOW.get(text,{})
    for i,w in enumerate(clean):
        A,B=W[i]
        if A is None or not w:continue
        s0=max(0,int((A-.08)/dx));s1=min(len(lx),int((B+.12)/dx)+1);nxt=clean[i+1][:1] if i+1<n else ''
        nv=nxt not in tuple('অআওউঊঔএইঈ') if nxt else True
        if s1-s0>=4 and '-' not in ws[i]:
            e={k:x[s0:s1] for k,x in E.items()};g=gx[s0:s1];sc=lambda s:ctc(e,s,g)
            seq,tests=g2p(w);cl=[x[0] for x in seq];kd=[x[2] for x in seq];conj=len(w)>2 and w[-2]=='্'
            if kd and kd[-1]=='inhend':
                keep=conj or w in lex.KEEP_END
                if nv and (keep or w in lex.DROP_END) and len(cl)>2:
                    d=sc(cl)-sc(cl[:-1])
                    if keep and d<-1:out.append(('end_o_dropped',w,3,i))
                    if not keep and d>1:out.append(('end_o_added',w,2.5,i))
                if not keep:cl=cl[:-1];kd=kd[:-1]
            ok=sc(cl)
            for k,x in enumerate(kd):
                if x=='inh' and 0<k<len(cl)-1 and any(y in('v','inh') for y in kd[:k]) and cl[k+1]!='O' and (w in lex.KEEP_MID or w in lex.DROP_MID):
                    d=ok-sc(cl[:k]+cl[k+1:]);nk=lex.KEEP_AT.get(w)
                    if w in lex.KEEP_MID and d<-1.5 and (nk is None or k in nk):out.append(('mid_o_dropped',w,3,i));miss.append((w,sum(y=='inh' for y in kd[:k])))
                    if w in lex.DROP_MID and d>1.5:out.append(('mid_o_added',w,2,i))
            for nm,k,c in tests:
                if k<=len(cl) and not(nm=='ya' and 'হ্য' in w) and not(nm=='ma' and ('ভীষ্ম' in w or 'স্মৃ' in w or 'বিস্ম' in w)):
                    s2=cl[:k]+['J','N']+cl[k+1:] if nm=='jna' else cl[:k]+[c]+cl[k:]
                    if ok-sc(s2)<-1:out.append(('conjunct',w,2,i))
            if not re.search('[স্ষশ]্[তথপকফরমটঠ]|সৃ|স্ন|স্র|শ্র|শৃ',w):
                for k,x in enumerate(cl):
                    if x=='S' and sc(cl[:k]+['X']+cl[k+1:])-sc(cl[:k]+['Z']+cl[k+1:])<-2 and w not in('আসতে','আস্তে'):out.append(('s',w,2,i))
        s0=max(0,int((A-.06)/dt));s1=min(len(lb),int((B+.08)/dt)+1)
        if s1-s0>=4:
            ls=[c for c in DEC(w) if c in vb];e={c:lb[s0:s1,vb[c]] for c in set(ls)|set(SW.values())|{'র'}};e['_']=lb[s0:s1,PB];g=gb[s0:s1];ok=ctc(e,ls,g)
            if ok-g.sum()<-2*len(ls):out.append(('unclear',w,4,i))
            for k,c in enumerate(ls):
                if ls[k+1:k+2]==['\u09bc']:
                    if c!='\u09af' and ok-ctc(e,ls[:k]+['র']+ls[k+2:],g)<-2:out.append(('rr',w,1.5,i))
                elif c in SW and ok-ctc(e,ls[:k]+[SW[c]]+ls[k+1:],g)<-2:out.append(('aspirate',w,2,i))
        kind=VW.get(str(i))
        t=LT[i]
        if kind and t:
            LL=[x[0] for x in t]
            if LL[0] in 'অআইঈউঊঋএঐওঔ':s=t[0][1]-.03;j=1
            else:
                j=1
                while j<len(LL) and LL[j]=='্':j+=2
                if j-1>=len(t):continue
                s=t[j-1][1]
            while j<len(LL) and not re.match(C,LL[j]):j+=1
            ee=t[j][1] if j<len(LL) else t[-1][1]+.08
            if .04<=ee-s<=.45:
                fo=fo or snd.to_formant_burg(time_step=.005,max_number_of_formants=5,maximum_formant=5000,window_length=.025)
                F=[fo.get_value_at_time(1,x) for x in np.arange(s+(ee-s)*.3,s+(ee-s)*.75,.005) if f0[min(len(f0)-1,int(x/.01))]>0];F=[x for x in F if x==x and x<950]
                if kind in('E','AE') and len(F)>=3 and clean[i][0] in 'চছজঝশসষ':F=F[len(F)//3:]
                if len(F)>=3:
                    v=float(np.median(F))
                    if kind=='AE' and v<460 or kind=='E' and v>510:out.append(('e_ae',w,1.5,i))
                    if kind=='OO' and v<425 or kind=='O' and v>500:out.append(('open_o',w,1.5,i))
    info['words']=W;info['miss']=miss;info['pace']=dur/max(1,sum(len(re.findall('[ঀ-৿]',w)) for w in ws))
    return (out,info) if detail else out
