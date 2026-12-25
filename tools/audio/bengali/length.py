"""Finds first vowels that are held too long, and shortens them without recording again (D108).

Nabarun, 25 Dec 2026: "kawre" must be short, not "kaaawre"; "jolchho", not "jwooolchho".
Whole pitch periods are taken out of the vowel, so pitch and voice stay the same.

  python3 length.py AUDIO_DIR            lists the long ones
  python3 length.py AUDIO_DIR OUT_DIR    also writes the shortened files, and report.json with their word times moved
AUDIO_DIR holds CC/C.V.opus and report.json from full.py. Needs texts.json and loudness.py beside this file."""
import sys,json,os,re,shutil
os.environ.setdefault('OUT','x')
import numpy as np,subprocess as sp
import check,full,loudness as L
from g2p import norm,C
SR=48000
# "does" verbs before র/ড় and before ল/স: (longest allowed, length aimed at) in ms. The other verses of the same words are 70 and 125.
R_=set(norm('করে ধরে পড়ে মরে ভরে নড়ে').split());L_=set(norm('বলে চলে বসে').split());J_=norm('জ্বল')
path=lambda b,v:f"{b}/{int(v.split('.')[0]):02d}/{v}.opus"
clean=lambda w:re.sub('[^\u0980-\u09ff]','',norm(w))

def letters(a,text,lb):
    """[(letter, time)] for each word."""
    ws=text.split();l=[[c for c in norm(w) if c in check.vb] for w in ws];own=[i for i,x in enumerate(l) for _ in x];ch=[c for x in l for c in x]
    p=check.vit(lb,[check.vb[c] for c in ch]);dt=len(a)/16000/len(lb);T=[{} for _ in ws]
    for q,m in enumerate(p):
        if m%2:T[own[m//2]].setdefault(m//2,q*dt+dt/2)
    return [[(ch[m],x) for m,x in d.items()] for d in T]
def bands(a,H=80):
    n=(len(a)-320)//H;F=np.abs(np.fft.rfft(np.lib.stride_tricks.sliding_window_view(a,320)[::H][:n]*np.hanning(320),512,axis=1))**2;f=np.fft.rfftfreq(512,1/16000)
    return 10*np.log10(F[:,(f>200)&(f<1300)].sum(1)+1e-9),10*np.log10(F[:,(f>2500)&(f<7500)].sum(1)+1e-9)
def vowels(a,text):
    """[(word number, word, ms, start, end)]: the loud low stretch between the first consonant and the next one."""
    lo,hi=bands(a);o=[]
    for i,x in enumerate(letters(a,text,check.em(check.MB,a))):
        c=[y[0] for y in x];w=clean(text.split()[i])
        if not c or not w:continue
        if c[0] in 'অআইঈউঊঋএঐওঔ':s=x[0][1]-.03;j=1
        else:
            j=1
            while j<len(c) and c[j]=='্':j+=2
            if j-1>=len(x):continue
            s=x[j-1][1]-(.06 if w.startswith(J_) else 0)
        while j<len(c) and not re.match(C,c[j]):j+=1
        if j>=len(c):continue
        e=x[j][1];p=max(0,int((s-.03)/.005));q=min(len(lo)-1,int((e+.02)/.005))
        if q-p<4:continue
        y=lo[p:q];k=int(y.argmax());ok=(y>np.percentile(y,90)-9)&(hi[p:q]<y+2);m=n=k
        while m>0 and ok[m-1]:m-=1
        while n<len(y)-1 and ok[n+1]:n+=1
        ms=(n-m+1)*5;g=(e-s)*1000;A,B=(p+m)*.005+.01,(p+n+1)*.005+.01
        # a weak র can hide the end of the vowel: then the time between the consonants, less the first one, says more
        if w in R_ and g<450 and g-(100 if w[0]=='ধ' else 75)>ms:ms=g-(100 if w[0]=='ধ' else 75);B=max(B,e-.015)
        o.append((i,w,round(ms),A,B))
    return o
def too_long(a,text):
    """[(word number, word, ms, aim, start, end)] of the vowels held too long."""
    o=[];V=check.VOW.get(text,{})
    for i,w,ms,s,e in vowels(a,text):
        mx,aim=(105,82) if w in R_ else (155,118) if w in L_ else (140,105) if w.startswith(J_) else (None,None)
        if mx and (w.startswith(J_) or V.get(str(i))=='OO') and ms>=mx:o.append((i,w,ms,aim,s,e))
    return o
def cut(x,s,e,total):
    """x without about `total` seconds of the vowel [s,e], and where it was taken out."""
    s=int((s+.012)*SR);e=int((e-.012)*SR);W=int(.008*SR);left=int(total*SR);log=[]
    for k in range(1,15):
        want=min(left,int(.022*SR));best=None
        if left<=int(.005*SR) or e-s-want-W<=0:break
        lo=max(int(.0045*SR),want-int(.004*SR));hi=want+int(.004*SR);mid=s+(e-s-want-W)*(((k*.382)%1)*.6+.2)
        for p in range(s,e-hi-W,36):
            a=x[p:p+W];c=np.correlate(x[p+lo:p+hi+W],a,'valid');q=np.cumsum(np.r_[0,x[p+lo:p+hi+W]**2]);r=c/np.sqrt((a@a)*(q[W:]-q[:-W])+1e-12);j=int(r.argmax());z=float(r[j])-.06*abs(p-mid)/(e-s)
            if best is None or z>best[0]:best=(z,p,lo+j,float(r[j]))
        if best is None or best[3]<.7:break
        _,p,l,_=best;f=.5-.5*np.cos(np.linspace(0,np.pi,W))
        x=np.concatenate([x[:p],x[p:p+W]*(1-f)+x[p+l:p+l+W]*f,x[p+l+W:]]);e-=l;left-=l;log.append((p/SR,l/SR))
    return x,log
def shorten(src,out,text,times,todo):
    """Writes the shortened verse at the first setting that brings no new fault. Returns (times, new faults)."""
    import soundfile as sf
    raw=np.frombuffer(sp.run(['ffmpeg','-v','error','-i',src,'-ac','1','-ar',str(SR),'-f','f32le','-'],capture_output=True,check=True).stdout,np.float32).astype(float)
    was={tuple(z[:2]) for z in check.faults(full.dec(src).astype(np.float32),text)};best=None
    for rate in('32k','40k','48k'):
        for part in(1,.85,.7):
            x=raw;t=list(times)
            for i,w,ms,aim,s,e in sorted(todo,key=lambda q:-q[4]):
                x,lg=cut(x,s,e,(ms-aim)*part/1000)
                for p,l in lg:t=[q-l*100 if q/100>=p+l else min(q,p*100) for q in t]
            wav=out[:-5]+'.wav';sf.write(wav,x.astype(np.float32),SR);L.normalise_to_opus(wav,out,rate);os.remove(wav)
            new=[z[:2] for z in check.faults(full.dec(out).astype(np.float32),text) if tuple(z[:2]) not in was]
            if best is None or len(new)<len(best[1]):best=([round(q) for q in t],new);shutil.copy(out,out+'.best')
            if not best[1]:break
        if not best[1]:break
    os.replace(out+'.best',out);return best
if __name__=='__main__':
    S=sys.argv[1];D=sys.argv[2] if len(sys.argv)>2 else None;H=os.path.dirname(os.path.abspath(__file__))
    G=json.load(open(H+'/texts.json'));r=json.load(open(S+'/report.json'));n=0
    if D:shutil.copytree(S,D)
    for v in r:
        z=too_long(full.dec(path(S,v)).astype(np.float32),G[v])
        if not z:continue
        n+=1;print(v,[(w,ms) for _,w,ms,*_ in z],end=' ')
        if D:
            b=r[v]['best'];t,new=shorten(path(S,v),path(D,v),G[v],b['times'][0],z);b['times'][0]=t;b['bytes']=os.path.getsize(path(D,v));print('new faults' if new else 'shortened',new or '',end='')
        print(flush=True)
    if D:json.dump(r,open(D+'/report.json','w'),ensure_ascii=False)
    print(n,'verses of',len(r))
