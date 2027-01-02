"""Living Listen's depth for every picture: a coarse depth grid, and for clear
subjects a cut-out with the ground behind it filled in."""
import numpy as np,cv2,json,os,sys,re
from multiprocessing import Pool
from seg import src
R={r['n']:r for r in json.load(open('seg.json'))}
crops=dict((a,float(b)) for a,b in re.findall(r"'([^']+)': (-?[\d.]+)",open('../../lib/data/picture_crops.dart').read()))
NC,NR=24,16            # cells of the grid
cfg=json.load(open('cfg.json')) if os.path.exists('cfg.json') else {}
def auto(r): return bool(r['fig']) and r['drop']>=.28 and r['iou']>=.87 and r['edge']<2
def prep(n):
    r=R[n];c=cfg.get(n,{});cut=c.get('cut',auto(r))
    im=cv2.imread(src(n));H,W=im.shape[:2];d=cv2.resize(np.load(f'd/{n}.npy'),(W,H))
    out={'n':n,'cut':cut};bg=im;fig=None;dd=d
    if cut:
        q=cv2.resize(np.load(f'm/{n}.npy'),(W,H),interpolation=cv2.INTER_LINEAR if 0 else cv2.INTER_NEAREST)
        for g in c.get('add',[]): cv2.fillPoly(q,[np.array(g,'i4')],1)   # a part the cut missed
        a=cv2.GaussianBlur((q*255).astype('f4'),(0,0),2.2);a=np.clip((a-96)*255/80,0,255)   # soft, a touch tight
        hole=cv2.dilate(q,np.ones((9,9),'u1'),iterations=2)
        # fill the ground from around it, coarse to fine
        k=4;s=cv2.resize(im,(W//k,H//k),interpolation=cv2.INTER_AREA);h=cv2.resize(hole,(W//k,H//k),interpolation=cv2.INTER_NEAREST)
        f=cv2.inpaint(s,h,5,cv2.INPAINT_TELEA);f=cv2.GaussianBlur(f,(0,0),1.2);f=cv2.resize(f,(W,H),interpolation=cv2.INTER_CUBIC)
        m=cv2.GaussianBlur(hole.astype('f4'),(0,0),4)[...,None];m=np.clip(m*1.6,0,1)
        bg=(im*(1-m)+f*m).clip(0,255).astype('u1')
        ds=cv2.resize(d,(W//k,H//k));dq=cv2.inpaint((ds*255).astype('u1'),cv2.dilate(h,np.ones((5,5),'u1')),5,cv2.INPAINT_TELEA)/255.;dd=cv2.resize(dq.astype('f4'),(W,H))
        ys,xs=np.where(hole>0);x0,x1,y0,y1=max(0,xs.min()-14),min(W,xs.max()+15),max(0,ys.min()-14),min(H,ys.max()+15)
        foot=np.where(q.any(1))[0].max()
        # where it stands: the ground's depth at its foot, so it does not slide
        fx=np.where(q[max(0,foot-12):foot+1].any(0))[0]
        gd=float(np.median(dd[max(0,foot-6):foot+1,fx.min():fx.max()+1]))
        fd=float(np.median(d[q>0]));on=foot<H-12
        out.update(box=[int(x0),int(y0),int(x1),int(y1)],fd=round(float(np.clip(gd if on else max(fd,gd),.05,1)) if c.get('fd') is None else c['fd'],3))
        fig=a;cx=(np.where(q.any(0))[0].min()+np.where(q.any(0))[0].max())/2/W
        out['u']=c.get('u',round(cx if abs(cx-.5)<.34 else .5+np.sign(cx-.5)*.3,3))
    else: out['u']=c.get('u',round(.5+crops.get(n,0)*.30,3))
    g=cv2.GaussianBlur(dd,(0,0),W/NC*.75);g=cv2.resize(g,(NC*8,NR*8),interpolation=cv2.INTER_AREA)
    ys=np.linspace(0,H-1,NR+1).astype(int);xs=np.linspace(0,W-1,NC+1).astype(int)
    G=cv2.GaussianBlur(dd,(0,0),W/NC*.75)[np.ix_(ys,xs)]
    out['g']=np.round(G*35).astype(int).clip(0,35)
    u=out['u'];x0,x1=int((u-.2)*W),int((u+.2)*W);out['light']=bool(cv2.cvtColor(im[:60,max(0,x0):x1],cv2.COLOR_BGR2GRAY).mean()>140)
    # the depth the picture turns about: its middle on screen
    out['p']=round(float(out.get('fd',G[int(NR*.55),int(round(u*NC))])),3)
    return out,bg,fig,im
def ease(x): x=max(0,min(1,x));return x*x*(3-2*x)
def view(o,bg,fig,im,t,w=180,h=390,phase=None):
    """What the phone draws, t seconds in (same sums as living_picture.dart)."""
    H,W=im.shape[:2]
    ph=min(.683*h,1.3*w);top=.027*h if 0 else 0
    cx=.03*np.sin(t*.42) if phase is None else .03*phase;cy=.008*np.cos(t*.34)
    z=.05+.10*ease((t-3)/18);p=o['p'];u0=o['u'];v0=.52
    half=w/(4*ph);u0=min(max(u0,half+.03),1-half-.03)
    def S(u,v,d):
        k=1/(1-z*(.25+d));return ((u-u0-cx*(d-p))*k*ph*2+w/2,((v-v0-cy*(d-p))*k+v0)*ph)
    G=o['g']/35.
    dst=np.zeros((h,w,3),'u1');mx=np.full((h,w),-1,'f4');my=mx.copy()
    P=np.zeros((NR+1,NC+1,2),'f4')
    for r in range(NR+1):
        for c in range(NC+1): P[r,c]=S(c/NC,r/NR,G[r,c])
    # inverse map by rasterising each cell
    for r in range(NR):
        for c in range(NC):
            q=P[[r,r,r+1,r+1],[c,c+1,c+1,c]]
            x0,y0=np.floor(q.min(0)).astype(int);x1,y1=np.ceil(q.max(0)).astype(int)
            x0,y0=max(x0,0),max(y0,0);x1,y1=min(x1,w-1),min(y1,h-1)
            if x1<x0 or y1<y0: continue
            M=cv2.getPerspectiveTransform(q,np.array([[c,r],[c+1,r],[c+1,r+1],[c,r+1]],'f4'))
            X,Y=np.meshgrid(np.arange(x0,x1+1),np.arange(y0,y1+1));pt=np.stack([X,Y],-1).reshape(1,-1,2).astype('f4')
            uv=cv2.perspectiveTransform(pt,M).reshape(Y.shape+(2,));ok=(uv[...,0]>=c-.02)&(uv[...,0]<=c+1.02)&(uv[...,1]>=r-.02)&(uv[...,1]<=r+1.02)
            sub=mx[y0:y1+1,x0:x1+1];sub[ok]=uv[...,0][ok]/NC*(W-1);sub=my[y0:y1+1,x0:x1+1];sub[ok]=uv[...,1][ok]/NR*(H-1)
    dst=cv2.remap(cv2.GaussianBlur(bg,(0,0),max(.1,W/(4*ph)*.5)),mx,my,cv2.INTER_LINEAR,borderMode=cv2.BORDER_CONSTANT,borderValue=(31,28,7))
    if fig is not None:
        x0,y0,x1,y1=o['box'];d=o['fd'];a=S(x0/W,y0/H,d);b=S(x1/W,y1/H,d)
        M=np.array([[(b[0]-a[0])/(x1-x0),0,a[0]-x0*(b[0]-a[0])/(x1-x0)],[0,(b[1]-a[1])/(y1-y0),a[1]-y0*(b[1]-a[1])/(y1-y0)]])
        s=max(.1,W/(4*ph)*.5);f=cv2.warpAffine(cv2.GaussianBlur(im,(0,0),s),M,(w,h));al=cv2.warpAffine(cv2.GaussianBlur(fig,(0,0),s),M,(w,h))[...,None]/255
        dst=dst*(1-al)+f*al
    e=ph;sh=np.interp(np.arange(h),[.67*e,.85*e,e*.99],[0,.55,1])[:,None,None]
    return (dst*(1-sh)+np.array([31,28,7])*sh).astype('u1')
def both(n):
    o,bg,fig,im=prep(n);a=view(o,bg,fig,im,21,150,210,-1);b=view(o,bg,fig,im,21,150,210,1)
    x=np.hstack([a,b]);cv2.putText(x,f"{n}{' C' if o['cut'] else ''}",(3,12),0,.42,(0,0,0),3);cv2.putText(x,f"{n}{' C' if o['cut'] else ''}",(3,12),0,.42,(255,255,255),1);return x
if __name__=='__main__':
    ns=sorted(R);per=42
    with Pool(4) as p: T=p.map(both,ns)
    for i in range(0,len(T),per):
        t=T[i:i+per]
        while len(t)%6: t.append(np.zeros_like(t[0]))
        cv2.imwrite(f'v{i//per}.jpg',np.vstack([np.hstack(t[j:j+6]) for j in range(0,len(t),6)]),[1,88])
