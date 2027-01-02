import numpy as np,cv2,glob,os,sys,json
from multiprocessing import Pool
A='../../assets/'
def src(n):
    return A+('murals/' if n.startswith('m') else 'cards/')+n+'.webp'
W,H=704,352
def one(n):
    im=cv2.imread(src(n));d=np.load(f'd/{n}.npy');d=cv2.resize(d,(W,H))
    s=cv2.resize(im,(W,H),interpolation=cv2.INTER_AREA)
    # ground: a low level of each row, never falling towards the bottom
    g=np.percentile(d,30,axis=1);g=np.maximum.accumulate(cv2.GaussianBlur(g[:,None],(1,41),0)[:,0])
    hi=d-g[:,None]
    m=(hi>.13).astype('u1')
    k,l,st,c=cv2.connectedComponentsWithStats(m)
    best=None
    for i in range(1,k):
        x,y,w,h,a=st[i]
        if a<.012*W*H: continue
        if a>.38*W*H: continue
        e=(x<=1)+(x+w>=W-1)
        sc=a*(1-.45*e)*(1-abs((x+w/2)/W-.5))
        if best is None or sc>best[0]: best=(sc,i,e)
    r={'n':n,'fig':None}
    if best:
        m=(l==best[1]).astype('u1')
        # snap to the drawing's own edges
        kz=np.ones((5,5),'u1')
        gc=np.full((H,W),cv2.GC_BGD,'u1');gc[cv2.dilate(m,kz,iterations=3)>0]=cv2.GC_PR_BGD
        gc[m>0]=cv2.GC_PR_FGD;gc[cv2.erode(m,kz,iterations=2)>0]=cv2.GC_FGD
        cv2.grabCut(s,gc,None,np.zeros((1,65)),np.zeros((1,65)),3,cv2.GC_INIT_WITH_MASK)
        q=((gc==1)|(gc==3)).astype('u1');q=cv2.morphologyEx(q,cv2.MORPH_CLOSE,kz)
        k2,l2,s2,_=cv2.connectedComponentsWithStats(q)
        if k2>1:
            q=(l2==1+np.argmax(s2[1:,4])).astype('u1');m0=m
            inv=1-q;k3,l3,s3,_=cv2.connectedComponentsWithStats(inv)
            for i in range(1,k3):
                if s3[i,4]<150: q[l3==i]=1
            iou=(q&m0).sum()/max(1,(q|m0).sum())
            r.update(fig=True,iou=float(iou),area=float(q.mean()),edge=int(best[2]),top=int(q.any(1).argmax()))
            # how much the depth drops across the edge
            ring=cv2.dilate(q,kz,iterations=3)-q;inn=q-cv2.erode(q,kz,iterations=3)
            r['drop']=float(np.median(d[inn>0])-np.median(d[ring>0]))
            np.save(f'm/{n}.npy',q)
    return r
if __name__=='__main__':
    os.makedirs('m',exist_ok=True)
    ns=sys.argv[1:] or [os.path.basename(f)[:-4] for f in sorted(glob.glob('d/*.npy'))]
    with Pool(4) as p: R=p.map(one,ns)
    json.dump(R,open('seg.json','w'));print(len(R),sum(1 for r in R if r['fig']))
