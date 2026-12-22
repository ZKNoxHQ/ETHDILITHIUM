# SPDX-License-Identifier: MIT
"""First two inverse layers in a per-pair diagonal basis, ML-DSA-65."""
import json,sys
from pathlib import Path
import generate as g
from generate import EVM,Q,TW,Z_OFFSET,ROW
B=1<<128
R=pow(B,-1,Q)
pivot=11788
suffix=g.matrix(31)[pivot:]
assert suffix[0]==0x7b
assert 6*(Q-1)**2<Q*(1<<26)
assert 2*(Q<<26)*Q*2<B

def factors(n):
    k=[0x44E62F00000000000000000000000000011F13]+[
       (TW[96+3*(n//4)+i]>>(32*(n%4)))&(0xffffffff*(1+B)) for i in range(3)]
    def weights(x,high):
        # Coefficients applied to lo and hi after 256-bit truncation.
        u,v=x%B,x//B
        return (v,u) if high else ((u+B*v)%Q,B*u%Q)
    old=[weights(x,i%2) for i,x in enumerate(k)]
    assert old[0]==(1,1)
    c,b=old[1]
    scale=(c,b*R%Q)
    new=[]
    for a,d in old:
        # (lo+B*hi)*(u+B*v) truncated to two limbs, then reduced.
        u=d*pow(scale[1],-1,Q)*R%Q
        v=(a*pow(scale[0],-1,Q)-u)*R%Q
        assert (scale[0]*(u+B*v)%Q,scale[1]*B*u%Q)==(a,d)
        new.append(u+B*v)
    assert new[1]==1
    return scale,new

scales=[x for n in range(64) for x in factors(n)[0] for _ in range(2)]
def transform(key):
    out=bytearray(8960)
    for i,f in enumerate(scales):
        x=int.from_bytes(key[31*i:31*i+31],'big')
        y=sum((((x>>(49*j))&0x7fffff)*f%Q)<<(49*j) for j in range(5))
        out[31*i:31*i+31]=y.to_bytes(31,'big')
        p=7936+32*(i//8)+4*(7-i%8)
        out[p:p+4]=(-int.from_bytes(key[p:p+4],'big')*f%Q).to_bytes(4,'big')
    return bytes(out)

def build(special, challenge_offset=15400, hint_offset=18480):
    e=EVM()
    patches=[]
    e.reg('shift',128)
    e.reg('bias',(Q<<26)*(1+B))
    e.reg('q',Q)
    e.reg('keep',((1<<64)-1)*(1+B))
    if not special:e.reg('pair',0xffffffff*(1+(1<<64)))
    e.reg('dot',207)
    def field(end,size):
        if special:
            patches.append([len(e.code)+1,end-size,size])
            e.push(0,size)
        else:
            e.load(ROW+end-32)
            if size==11:
                e.dup('pair');e.op(0x16)
    def dot(i):
        field(31*(i+1),28)
        e.load(Z_OFFSET+32*i)
        e.op(2);e.dup('dot');e.op(0x1c)
    for n in reversed(range(64)):
        e.dup('q')
        for odd in (1,0):
            field(7936+32*(n//2+1)-16*(n%2)-4*odd,11)
            e.push(challenge_offset+n*48+24*odd,2);e.op(0x35)
            # -t1 is already in the encoded key.
            e.op(2); e.dup('keep');e.op(0x16)
            dot(4*n+odd+2)
            e.dup('shift');e.op(0x1b,1)
            dot(4*n+odd);e.op(1)
        e.dup('q');e.dup(3);e.dup(3);e.op(1)
        _,k=factors(n)
        for i in [0,2,1,3]:
            if i==1:
                e.dup('bias');e.op(1,3)
            if i<2:
                e.dup('q');e.dup(2)
            if i!=1:
                e.push(k[i],19);e.op(2)
            e.op(6)
            e.store(32*n+24-8*(2*(i%2)+i//2))
        assert e.h==len(e.regs)
    if special:
        return bytes(e.code)+bytes.fromhex('6108185ff3'),patches
    marker=bytes.fromhex('61483035')
    assert suffix.count(marker)==1
    tail=suffix.replace(marker,b'\x61'+hint_offset.to_bytes(2,'big')+b'\x35')
    return bytes(e.code)+tail,patches

if __name__=='__main__':
    prefix,patches=build(True)
    combined,_=build(False)
    assert len(patches)==384 and len(prefix)+224<=24576 and len(combined)<=24576
    tpl=json.loads(Path('template.json').read_text())
    Path('pre.json').write_text(json.dumps(dict(prefix=prefix.hex(),patches=patches,scales=scales,inverse=tpl['inverse'])))
    print('D pre',len(prefix),'K pre',len(combined))
    src=Path('src/Specialized65.sol').read_text().replace('18961, 224',str(len(prefix))+', 224').replace('contract Specialized65','contract Pre65')
    assert str(len(prefix))+', 224' in src
    Path('src/Pre65.sol').write_text(src)
    if '--combined' in sys.argv:
        sys.argv=['generate.py','--width','31']
        g.matrix=lambda w:combined
        g.main()
