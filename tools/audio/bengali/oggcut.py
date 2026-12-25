"""Cuts silence from the head of an Opus file without encoding it again: whole 20 ms packets are left out."""
import struct
T=[]
for i in range(256):
    r=i<<24
    for _ in range(8):r=((r<<1)^0x04c11db7 if r&0x80000000 else r<<1)&0xffffffff
    T.append(r)
def crc(b):
    c=0
    for x in b:c=((c<<8)&0xffffffff)^T[((c>>24)^x)&255]
    return c
def read(b):
    """(serial, packets, granule of the last page)"""
    at=0;P=[];cur=b'';g=0;s=0
    while at<len(b):
        assert b[at:at+4]==b'OggS';g,s=struct.unpack('<qI',b[at+6:at+18]);n=b[at+26];L=b[at+27:at+27+n];at+=27+n
        for x in L:
            cur+=b[at:at+x];at+=x
            if x<255:P.append(cur);cur=b''
    return s,P,g
def page(s,no,g,flag,pk):
    L=b''.join(b'\xff'*(len(p)//255)+bytes([len(p)%255]) for p in pk);assert len(L)<256
    h=b'OggS\0'+bytes([flag])+struct.pack('<qIII',g,s,no,0)+bytes([len(L)])+L;d=b''.join(pk);c=crc(h+d)
    return h[:22]+struct.pack('<I',c)+h[26:]+d
def cut(src,out,n):
    """Leaves out the first n packets (20 ms each)."""
    s,P,g=read(open(src,'rb').read());head,tags,A=P[0],P[1],P[2:]
    assert head[:8]==b'OpusHead' and all((p[0]>>3) in(1,5,9,13,15,19,23,27,31) and p[0]&3==0 for p in A)
    A=A[n:];end=g-n*960;o=page(s,0,0,2,[head])+page(s,1,0,0,[tags]);k=2
    for i in range(0,len(A),50):
        q=A[i:i+50];last=i+50>=len(A);o+=page(s,k,end if last else (i+len(q))*960,4 if last else 0,q);k+=1
    open(out,'wb').write(o)
