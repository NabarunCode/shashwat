"""Rough Bengali letters to sound classes, for check.py"""
import re
norm=lambda t:t.replace("\u09af\u09bc","\u09df").replace("\u09a1\u09bc","\u09dc").replace("\u09a2\u09bc","\u09dd")
C="[ক-হ\u09dc\u09dd\u09df]"
def base(t):
    t=re.sub(r'[ːʲ\u0303ʰ0-9.ɜ^"\[]','',t);return t
SETS=dict(A='a ɐ ɑ ä ʌ'.split(),E='e ɛ æ ɪ eɪ e̞'.split(),O='o ɔ ʊ u oʊ ɒ o̞ ə'.split(),I='i ɪ ᵻ ɨ y'.split(),K='k x q c'.split(),G='ɡ ɣ ɟ'.split(),C='tʃ ts tɕ tS'.split(),J='dʒ z ʒ dz dʑ ʑ ʐ j'.split(),T='t ʈ θ t̪'.split(),D='d ɖ ð d̪'.split(),N='n ɳ ɲ n̩ ŋ'.split(),P='p f ɸ pf'.split(),B='b v β ʋ w'.split(),M='m'.split(),R='ɾ r ɹ ɽ ɻ ʁ r̝'.split(),L='l ɭ ɫ əl'.split(),S='ʃ s ʂ ɕ ç S s̪'.split(),H='h ɦ ħ x'.split(),X='ʃ ʂ ɕ S'.split(),Z='s s̪'.split())
IDX_of=lambda voc:{k:[i for t,i in voc.items() if base(t) in s] for k,s in SETS.items()}
LET={}
for ls,k in [('কখ','K'),('গঘ','G'),('চছ','C'),('জঝয','J'),('টঠতথৎ','T'),('ডঢদধ','D'),('নণঞংঙ','N'),('পফ','P'),('বভ','B'),('ম','M'),('র\u09dc\u09dd','R'),('ল','L'),('শষস','S'),('হ','H')]:
    for l in ls:LET[l]=k
VS={'া':'A','ি':'I','ী':'I','ু':'O','ূ':'O','ৃ':'RI','ে':'E','ৈ':'OI','ো':'O','ৌ':'O'};IVS={'অ':'O','আ':'A','ই':'I','ঈ':'I','উ':'O','ঊ':'O','ঋ':'RI','এ':'E','ঐ':'OI','ও':'O','ঔ':'O'}
def g2p(w):
    """[(class,letter pos,kind)] kind: c,v,inh; phala consonants noted in tests"""
    out=[];tests=[];i=0;n=len(w)
    while i<n:
        ch=w[i]
        if ch in LET or ch=='\u09df':
            if ch in 'ংঙৎ': out.append((LET[ch],i,'c'));i+=1;continue
            prev=i>0 and w[i-1]=='্'
            j=i
            cl=LET.get(ch)
            if prev:
                p=w[i-2]
                if ch=='ষ' and p=='ক': cl=None;tests.append(('ksha',len(out),'S'))
                elif ch=='ঞ' and p=='জ': out[-1]=('G',i-2,'c');cl=None;tests.append(('jna',len(out)-1,'J'))
                elif ch=='য' and p not in 'র': cl=None;tests.append(('ya',len(out),'J'))
                elif ch=='ব' and p not in 'মরল' : cl=None;tests.append(('ba',len(out),'B'))
                elif ch=='ম' and p in 'তদশষস': cl=None;tests.append(('ma',len(out),'M'))
            if cl: 
                if not(out and out[-1][0]==cl and prev): out.append((cl,i,'c'))
            nx=w[i+1] if i+1<n else ''
            if nx=='্': i+=2;continue
            if nx in VS:
                for c in VS[nx]: out.append((c,i+1,'v'))
                i+=2;continue
            if nx=='ঁ' or nx=='ঃ': i+=0
            if ch=='\u09df': i+=1;continue   # glide, final य় silent-ish
            out.append(('O',i,'inhend' if i==n-1 else 'inh'));i+=1;continue
        if ch in IVS:
            for c in IVS[ch]: out.append((c,i,'v'))
        i+=1
    # initial C-ya + (a): vowel is E
    return out,tests
