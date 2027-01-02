"""Writes assets/living/: living.json for every picture, and for the cut-out
ones <name>.bg.webp (the ground behind the subject) and <name>.fg.webp."""
from prep import *
from PIL import Image
D='../../assets/living/'
B='0123456789abcdefghijklmnopqrstuvwxyz'
def go(n):
    o,bg,f,im=prep(n)
    j={'g':''.join(B[v] for v in o['g'].ravel()),'u':float(o['u']),'p':o['p'],'l':int(o['light'])}
    if f is not None:
        x0,y0,x1,y1=o['box'];j.update(b=o['box'],d=o['fd'])
        Image.fromarray(bg[y0:y1,x0:x1,::-1]).save(D+n+'.bg.webp',quality=62,method=6)
        Image.fromarray(np.dstack([im[y0:y1,x0:x1,::-1],f[y0:y1,x0:x1].astype('u1')])).save(D+n+'.fg.webp',quality=80,method=6)
    return n,j
if __name__=='__main__':
    os.makedirs(D,exist_ok=True)
    for x in os.listdir(D): os.remove(D+x)
    with Pool(4) as p: J=dict(p.map(go,sorted(R)))
    json.dump(J,open(D+'living.json','w'),separators=(',',':'),sort_keys=True);print(len(J),sum('b' in v for v in J.values()),sum(v['l'] for v in J.values()))
