#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""The simulation certificates of the hinted verifiers: H4/V*.lean.

python3 -I tools/h4_sim_gen.py [--check]      (from lean/)

A hinted verifier is the proved verifier with the last hash replaced and the rest moved. For each contract the two
runtimes are written as numbers (H4/V44X2.lean, ...). A lockstep symbolic execution of the two codes finds the pairs of
matching states (cuts) of each part that did not change, with the rules of H4/Sim.lean. The kernel checks every segment
between two cuts (`segOK`), so nothing here is trusted. `Nb*`: one code alone, no return to its first position.
`Sh`, `Rw`, `Tm`: the calls of a Bogota contract to itself. `VL65`: the code of fast/f1600_65.hex inside helper65x.hex.
"""
from collections import Counter
from pathlib import Path
import re, sys

LEAN = Path(__file__).resolve().parent.parent
KS = LEAN.parent / 'bench/key-specific'
NEW = {}
# first byte of the runtime in the creation code
RT={'DFQ44X2':6338,'DFQ65X2':6548,'DFQ87X2':6145,'DFS44G3':68,'DFQ65G3':45,'DFQ87G3':71,'DFQ44X2H':5713,'DFQ65X2H':5858,'DFQ87X2H':5520,'DFS44G3H':235,'DFQ65G3H':211,'DFQ87G3H':238}
# the bytes after the runtime of these creation codes (a list of helper hashes) are not in the deployed contract
END={'DFQ65X2':24438,'DFQ65X2H':24246}
def code(n):
  b=hexf('artifacts/%s.bin'%n); r=b[RT[n]:][:END.get(n)]
  # CODECOPY of the constructor: PUSH2 size, SWAP1, DUP2, PUSH2 offset, DUP3, CODECOPY
  assert n[-1]!='H' or b'\x61%s\x90\x81\x61%s\x82\x39'%(len(r).to_bytes(2,'big'),RT[n].to_bytes(2,'big')) in b[:RT[n]],n
  return r
def hexf(p): return bytes.fromhex((KS/p).read_text().strip().removeprefix('0x'))

def dis(c,start=0,end=None):
    end=end or len(c);i=start;out=[]
    while i<end:
        o=c[i]
        if 0x60<=o<=0x7f:
            n=o-0x5f; out.append((i,o,c[i+1:i+1+n])); i+=1+n
        elif o in(0xe6,0xe7,0xe8): out.append((i,o,c[i+1:i+2])); i+=2
        else: out.append((i,o,b'')); i+=1
    return out

AR={0x01:2,0x02:2,0x03:2,0x04:2,0x06:2,0x0a:2,0x08:3,0x09:3,0x10:2,0x11:2,0x12:2,0x13:2,0x14:2,0x15:1,0x16:2,0x17:2,0x18:2,0x19:1,0x1a:2,0x1b:2,0x1c:2,0x1d:2,0x1e:1,0x0b:2,0x05:2,0x07:2,
 0x30:0,0x33:0,0x35:1,0x36:0,0x3b:1,0x3d:0,0x3f:1,0x51:1,0x54:1,0x5a:0,0x5c:1,0x20:2}
ME={0x37:3,0x3c:4,0x3e:3,0x52:2,0x53:2,0x5e:3}
# not in the rules of H4/Sim.lean
for z in (0x3b,0x0a,0x08,0x33,0x13,0x1d,0x1e,0x0b,0x05,0x07,0x5c,0x20): AR.pop(z,None)
v=lambda i:('v',i); c=lambda a:('c',a); M=2**256
f=lambda i:('f',i)
LM=1000
class Bad(Exception): pass
class Sim2:
  def __init__(s,c0,c1,stops,D=0,W=0,sk=((),()),prot=(),L=None,im=({},{}),nf=0):
    s.im=im; s.nf=nf
    s.c=[c0,c1]; s.stops=dict(stops); s.D=D; s.W=W; s.sk=sk; s.prot=list(prot); s.L=L
    s.J=[{p for p,o,_ in dis(x) if o==0x5b} for x in (c0,c1)]; s.cuts={}; s.ex={}; s.bad=[]; s.calls={}
  def rd(s,a,n):
    if s.x is None: return True
    return a[0]=='c' and n[0]=='c' and (a[1]+n[1]<=s.D or s.D+s.W<=a[1])
  def inA(s,a): return a[0]=='c' and s.D<=a[1] and a[1]+32<=s.D+s.W
  def silent(s,k,pc,st,t=None,first=False):
    c=s.c[k]
    while True:
      if t is not None and pc==t: return pc,'exit'
      if k==0 and t is None and pc in s.stops and not first: return pc,'exit'
      first=False
      o=c[pc] if pc<len(c) else 0
      def nd(n):
        if len(st)<n: raise Bad('underflow side %d pc %d need %d'%(k,pc,n))
      if pc in s.im[k]: assert o==0x7f; st.append(('f',s.im[k][pc])); pc+=33
      elif 0x5f<=o<=0x7f: w=o-0x5f; st.append(('c',int.from_bytes(c[pc+1:pc+1+w],'big'))); pc+=1+w
      elif 0x80<=o<=0x8f: nd(o-0x7f); st.append(st[-(o-0x7f)]); pc+=1
      elif 0x90<=o<=0x9f: nd(o-0x8f+1); i=-(o-0x8f+1); st[-1],st[i]=st[i],st[-1]; pc+=1
      elif o==0xe6: d=(c[pc+1]+145)%256; nd(d); st.append(st[-d]); pc+=2
      elif o==0xe7: d=(c[pc+1]+145)%256; nd(d+1); st[-1],st[-d-1]=st[-d-1],st[-1]; pc+=2
      elif o==0xe8:
        x=c[pc+1]^143; q,r=x//16,x%16; a,b=(q+1,r+1) if q<r else (r+1,29-q)
        nd(b+1); st[-a-1],st[-b-1]=st[-b-1],st[-a-1]; pc+=2
      elif o==0x50: nd(1); st.pop(); pc+=1
      elif o==0x5b: pc+=1
      elif o==0x56:
        nd(1); d=st.pop()
        if d[0]!='c' or d[1] not in s.J[k]: raise Bad('jump to %s side %d pc %d'%(d,k,pc))
        pc=d[1]
      elif o==0x57 and len(st)>1 and st[-2][0]=='c' and st[-1][0]=='c':
        d=st.pop(); w=st.pop()
        if w[1]==0: pc+=1
        else:
          if d[1] not in s.J[k]: raise Bad('jumpi dest')
          pc=d[1]
      elif o==0x52 and pc in s.sk[k]:
        nd(2); a=st.pop(); w=st.pop(); pc+=1
        if not s.inA(a): raise Bad('skip at %s pc %d'%(a,pc-1))
        old={x:('c',y) for x,y in s.ce.items() if y<M} if s.x is None else s.x
        if k==0:
          for lo,hi in s.prot:
            if not(a[1]+32<=lo or hi<=a[1]): raise Bad('skip in prot')
          s.x=old; s.ce={x:y for x,y in s.ce.items() if x+32<=a[1] or a[1]+32<=x}
          if w[0]=='c': s.ce[a[1]]=w[1]
          s.qa=[e for e in s.qa if e[0][0]!=0x51]; s.q=[]
        else: s.x={**{x:y for x,y in old.items() if x+32<=a[1] or a[1]+32<=x},a[1]:w}
      elif o in AR:
        n=AR[o]; nd(n); a=tuple(st[len(st)-n:][::-1])
        if n: del st[-n:]
        st.append(s.pure(k,o,a,pc)); pc+=1
      else: return pc,o
  def pure(s,k,o,a,pc):
    if o==0x3d and not s.rq: raise Bad('returndatasize pc %d'%pc)
    if o==0x51 and not s.rd(a[0],('c',32)):
      if a[0][0]=='c':
        if k==0 and a[0][1] in s.ce: return ('c',s.ce[a[0][1]])
        if k==1 and s.x.get(a[0][1],('v',))[0]=='c': return s.x[a[0][1]]
      raise Bad('mload %s side %d pc %d x %s'%(a,k,pc,s.x))
    if o==0x51 and a[0][0]=='c' and a[0][1] in s.ce: return ('c',s.ce[a[0][1]])
    if all(x[0]=='c' for x in a):
      if o==1: return ('c',(a[0][1]+a[1][1])%M)
      if o==3: return ('c',(a[0][1]-a[1][1])%M)
      if o==0x1b: return ('c',(a[1][1]<<a[0][1])%M if a[0][1]<256 else 0)
      if o==0x15: return ('c',int(a[0][1]==0))
      if o==0x19: return ('c',M-1-a[0][1])
    key=(o,a); s.nv+=1; n=('v',s.nv)
    if k==0: s.qa.append((key,n)); return n
    if s.q and s.q[0][0]==key: s.nv-=1; return s.q.pop(0)[1]
    for kk,w in reversed(s.qa):
      if kk==key: s.nv-=1; return w
    return n
  # states: (A,B,X,ce,rq): stacks bottom first; X None or dict
  def canon(s,A,B,X,ce,rq):
    from collections import Counter
    vals=[x for x in A]+[x for x in B]+(list(X.values()) if X else [])
    inter=(set(A)&set(B))|((set(A)|set(B))&set(X.values()) if X else set())
    m={}
    def g(x):
      if x[0] in 'cf': return x
      if x not in inter: return ('d',)
      return m.setdefault(x,('v',len(m)))
    A=tuple(map(g,A));B=tuple(map(g,B)); X=None if X is None else {k:g(w) for k,w in sorted(X.items())}
    return A,B,None if X is None else {k:w for k,w in X.items() if w[0]!='d'},dict(ce),rq
  def join(s,p,q):
    if len(p[0])!=len(q[0]) or len(p[1])!=len(q[1]): raise Bad('stack height at cut')
    P={}
    def g(x,y):
      if x==y and x[0] in 'cf': return x
      if x[0]=='d' or y[0]=='d': return ('d',)
      return ('v',P.setdefault((x,y),len(P)))
    A=[g(x,y) for x,y in zip(p[0],q[0])]; B=[g(x,y) for x,y in zip(p[1],q[1])]
    if p[2] is None and q[2] is None: X=None
    elif p[2] is None or q[2] is None:
      z=q if p[2] is None else p; o=p if p[2] is None else q
      X={k:('c',w) for k,w in o[3].items() if (z[2].get(k)==('c',w))} if 0 else {}
    else: X={k:g(w,q[2][k]) for k,w in p[2].items() if k in q[2]}
    return s.canon(A,B,X,{k:w for k,w in p[3].items() if q[3].get(k)==w},p[4] and q[4])
  def cut(s,p0,p1,A,B):
    n=s.canon(A,B,s.x,s.ce,s.rq)
    if p0 in s.stops:
      L=s.ex.setdefault((p0,p1),[])
      if n not in L: L.append(n)
      return
    lab=lambda S,J: tuple((i,x[1]) for i,x in enumerate(S) if x[0]=='c' and x[1]>LM and x[1] in J)
    key=(p0,p1,len(A),len(B),lab(A,s.J[0]))
    if key in s.cuts:
      j=s.join(s.cuts[key],n)
      if j==s.cuts[key]: return
      s.cuts[key]=j
    else: s.cuts[key]=n
    if key not in s.wl: s.wl.append(key)
  def run(s,p0,p1,A,B,ce={},x=None,rq=True):
    s.wl=[]; s.x=x; s.ce=ce; s.rq=rq; s.cut(p0,p1,A,B)
    while s.wl: s.block(s.wl.pop())
    return s
  def wr(s,a,n):
    if a[0]=='c' and n[0]=='c':
      for lo,hi in s.prot:
        if not(a[1]+n[1]<=lo or hi<=a[1]): raise Bad('protected write %s %s'%(a,n))
      f=lambda d:{k:w for k,w in d.items() if k+32<=a[1] or a[1]+n[1]<=k}
      s.ce=f(s.ce); s.x=s.x if s.x is None else f(s.x)
    else:
      if s.x is not None or s.prot: raise Bad('var write %s %s'%(a,n))
      s.ce={}
  def block(s,key):
    A,B,X,ce,rq=s.cuts[key]; cn=[0]
    def u(x):
      if x[0]!='d': return x
      cn[0]+=1; return ('v','d%d'%cn[0])
    st=[list(map(u,A)),list(map(u,B))]; s.x=None if X is None else dict(X); s.ce=dict(ce); s.rq=rq; s.nv=10000; s.qa=[]; pc=list(key[:2]); first=True
    try:
      while True:
        s.q=None; pc[0],o0=s.silent(0,pc[0],st[0],first=first); first=False; s.q=list(s.qa)
        if o0=='exit':
          pc[1],_=s.silent(1,pc[1],st[1],t=s.stops[pc[0]]); 
          if _!='exit': raise Bad('missed exit %s'%pc)
          s.cut(pc[0],pc[1],*st); return
        if o0 in (0xfe,0x3b,0): return
        pc[1],o=s.silent(1,pc[1],st[1])
        if o0!=o: raise Bad('op mismatch %x %x at %s'%(o0,o,pc))
        def tk(n):
          x=[tuple(z[len(z)-n:][::-1]) for z in st]
          if min(map(len,st))<n: raise Bad('underflow at %s'%pc)
          if x[0]!=x[1]: raise Bad('args op %x %s %s at %s x %s'%(o,x[0],x[1],pc,s.x))
          for z in st: del z[-n:]
          return x[0]
        if o==0x57:
          x=[z[-2:][::-1] for z in st]
          if x[0][1]!=x[1][1]: raise Bad('cond %s at %s'%(x,pc))
          for z in st: del z[-2:]
          s.cut(pc[0]+1,pc[1]+1,*st); s.cut(x[0][0][1],x[1][0][1],*st); return
        if o==0xfa:
          a=tk(6)
          if not s.rd(a[2],a[3]): raise Bad('call reads D %s at %s'%(a[2:4],pc))
          if s.L is not None and (a[3][0]!='c' or a[3][1]==s.L): raise Bad('call length')
          s.calls[pc[0]]=a[3]; s.wr(a[4],a[5]); s.nv+=1; s.rq=True
          for z in st: z.append(('v',s.nv))
        elif o in (0xf3,0xfd):
          a=tk(2)
          if not s.rd(*a): raise Bad('ret')
          return
        elif o in ME:
          a=tk(ME[o])
          if o==0x5e and not s.rd(a[1],a[2]): raise Bad('mcopy reads D at %s %s'%(pc,a))
          if o==0x3e and not s.rq: raise Bad('returndatacopy at %s'%pc)
          d,n={0x52:(a[0],('c',32)),0x53:(a[0],('c',1))}.get(o) or ((a[1],a[3]) if o==0x3c else (a[0],a[2]))
          s.wr(d,n)
        else: raise Bad('op %x at %s'%(o,pc))
        s.qa=[]; pc=[pc[0]+1,pc[1]+1]
    except Bad as e: s.bad.append((key,pc,str(e)[:400]))
  def lean(s,key,q,ex=False):
    A,B,X,ce,rq=q; ren={('f',i):i for i in range(s.nf)}; n=[s.nf]
    def g(z):
      if z[0]=='c': return '.c %d'%z[1]
      if z[0]=='d' or z not in ren: ren[z]=n[0]; n[0]+=1; return '.v %d'%(n[0]-1)
      return '.v %d'%ren[z]
    a=[g(z) for z in reversed(A)]; b=[g(z) for z in reversed(B)]
    xs='none' if X is None else 'some [%s]'%', '.join('(%d, %s)'%(k,g(w)) for k,w in X.items())
    return '⟨%d, %d, [%s], [%s], %s, [%s], %d, %s, %s⟩'%(key[0],key[1],', '.join(a),', '.join(b),xs,', '.join('(%d, %d)'%kv for kv in ce.items()),n[0],'true' if rq else 'false','true' if ex else 'false')
  def cutsL(s):
    return [s.lean(k,q) for k,q in s.cuts.items()]+[s.lean(k,q,True) for k,w in s.ex.items() for q in w]
  def rep(s,name):
    print(name,'cuts',len(s.cuts),'bad',s.bad[:2],'exits',{k:[(len(z[0]),len(z[1]),z[0][-5:],z[1][-5:],z[2],z[4]) for z in w] for k,w in s.ex.items()},'calls',len(s.calls))
def mk(n,stops,**k): return Sim2(code(n),code(n+'H'),stops,**k)

IM={'DFQ44X2':{0:0,152:1,448:2,481:1,766:2,799:1,21751:3,21785:1,22146:4},'DFQ44X2H':{0:0,152:1,448:2,481:1,766:2,799:1,21778:1,21812:3,22005:4},
 'DFQ65X2':{0:0,152:1,448:1,482:2,793:1,827:2,21963:1,21996:3,22351:4},'DFQ65X2H':{0:0,152:1,448:1,482:2,793:1,827:2,21989:1,22023:3,22209:4},
 'DFQ87X2':{0:0,152:1,448:2,481:1,766:2,799:1,22021:1,22054:3,22420:4},'DFQ87X2H':{0:0,152:1,448:2,481:1,766:2,799:1,22087:1,22121:3,22808:4},
 'DFQ87G3':{0:0,57337:2,57370:3,57772:4},'DFQ87G3H':{0:0,217:1,57457:3,57544:1,58177:4,58255:2}}
def img(n,name,anyjd,c=None):
  c=c or code(n); im=IM[n]; w=[];p=0
  for a in sorted(im): 
    if a>p: w.append((p,a))
    p=a+33
  w.append((p,len(c)))
  J=[] if anyjd else [p for p,o,_ in dis(c) if o==0x5b]
  return "def %s : Img := {\n  N := 0x%s,\n  n := %d, win := %s,\n  J := %s, any := %s,\n  im := %s, nf := 5 }\n"%(name,c.hex(),len(c),[list(x) for x in w] and str(w),J,'true' if anyjd else 'false',str(sorted(im.items())))
IM['DFQ65G3']={0:0,61606:2}; IM['DFQ65G3H']={0:0,217:1,61686:2,61913:1}
IM['DFS44G3']={0:0,48626:2,48663:3}; IM['DFS44G3H']={0:0,217:1,48707:2,48744:3,48919:1}
PT={'65G3':52846,'44G3':19049,'87X2':15507,'87G3':50815}
def pimg(n):
  p=PT[n[3:]]; c=code(n); g=globals()['code']; globals()['code']=lambda x:c[:p]+bytes.fromhex('5b5f5ffd')+c[p+4:]
  r=img(n,'I0s',True); globals()['code']=g
  return "\n/-- The runtime of %s where the tail, from %d, is replaced by REVERT. -/\n"%(n,p)+r

def runtimes(n):
  m=n[3:]; p=''
  if m in PT:
    c=code(n); q=PT[m]
    p="\n/-- The runtime of %s where the tail, from %d, is replaced by REVERT. -/\n"%(n,q)+img(n,'I0s',True,patch(c,q))
  NEW['V'+m]="""/- SPDX-License-Identifier: MIT
   Generated by tools/h4_sim_gen.py. The runtime of %s (I0) and of its hinted version (I1), with the places
   where the deployment writes a value. -/
import H4.SimM

namespace MLDSA.KS.H4.V%s
open MLDSA.KS.H4.Sim

%s
%s%s
end MLDSA.KS.H4.V%s
"""%(n,m,img(n,'I0',True),img(n+'H','I1',False),p,m)

def patch(c,p): return c[:p]+b'\x5b\x5f\x5f\xfd'+c[p+4:]

# files whose checks are cut in several files, for the memory: the numbers of the checks of each one
SPLIT={k:[[0,1],[2],[4,5],[6,7],[3]] for k in ('44G3Sh','65G3Sh','87G3Sh')}
SPLIT.update({m+'Rv':[[0],[1],[2]] for m in ('44X2','65X2','87X2','44G3','65G3','87G3')})
SPLIT['L65S']=[[0,1],[2],[4,5],[6],[3]]
def out(nm,t,sp):
  f='V'+nm
  if not sp: NEW[f]=t; return
  i=t.index('theorem ok0'); j=t.index('theorem okst'); lic=t[:t.index('import')]
  ns=re.search(r'^namespace (\S+)',t,re.M)[1]
  NEW[f+'D']=t[:i]+'end %s\n'%ns
  for a,q in enumerate(sp):
    th=''.join(re.findall(r'^theorem ok%d .*\n\n'%c,t,re.M)[0] for c in q)
    NEW[f+str(a)]=lic+'import H4.%sD\n\nnamespace %s\nopen MLDSA.KS.H4.Sim\n\n%send %s\n'%(f,ns,th,ns)
  NEW[f]=lic+''.join('import H4.%s%d\n'%(f,a) for a in range(len(sp)))+'\nnamespace %s\nopen MLDSA.KS.H4.Sim\n\n'%ns+t[j:]

def fnd(c,a,b,o,k=0): return [p for p,q,_ in dis(c,a,b) if q==o][k]
def skD(c,a,b,D):
  d=dis(c,a,b); return tuple(p[0] for q,p in zip(d,d[1:]) if p[1]==0x52 and int.from_bytes(q[2],'big')==D and q[1]==0x61)
def go(n,ex,p0,p1,A,B,ce={},X=None,**k):
  s=mk(n,ex,im=(IM[n],IM[n+'H']),nf=6,**k); return s.run(p0,p1,A,B,ce,x=X)
def rgo(n,ex,p0,p1,A,B,ce={},X=None,**k):
  s=Sim2(code(n+'H'),code(n),ex,im=(IM[n+'H'],IM[n]),nf=6,**k); s.rv=1; s.start=(p0,p1); return _run(s,p0,p1,A,B,ce,x=X)
def emit(m,R,parts):
  for k,s in R.items():
    assert not s.bad,(k,s.bad[:2])
    k0=next(iter(s.cuts)); st=s.lean(k0,s.cuts[k0])
    if hasattr(s,'nb') or hasattr(s,'dl'): del s.cuts[k0]
    L=s.cutsL(); L=[c.replace(', true⟩',', false⟩') for c in L] if hasattr(s,'nb') else L; n=parts.get(k,1); q=max(1,(len(L)+n-1)//n); ch=[L[i:i+q] for i in range(0,len(L),q)] or [[]]
    t="""/- SPDX-License-Identifier: MIT
   Generated by tools/h4_sim_gen.py. Certificate of the simulation, %s: the pairs of states (`Cs`) between
   the old code from %d and the new code from %d; the kernel checks every segment (`ok`). -/
import H4.Sim
import H4.V%s

namespace MLDSA.KS.H4.V%s.%s
open MLDSA.KS.H4.Sim

"""%(k,s.start[0],s.start[1],m,m,k)
    for i,c in enumerate(ch): t+="def c%d : List Cut := [\n  %s]\n\n"%(i,',\n  '.join(c))
    I=s.II if hasattr(s,'II') else (('I1','I1') if s.nb==2 else ('I0','I0')) if hasattr(s,'nb') else ('I1','I0') if hasattr(s,'rv') else ('I0','I1')
    t+="def st : Cut := %s\n\n"%st
    t+="def G : Gl := {\n  I0 := %s, I1 := %s, stops := [%s], D := %d, W := %d, sk0 := %s, sk1 := %s,\n  prot := %s, L := %s, nf := 6, noRet := %s,\n  Cs := %s }\n\n"%(I[0],I[1],', '.join('(%d, %d)'%e for e in list(s.stops.items())+getattr(s,'xst',[])),s.D,s.W,list(s.sk[0]),list(s.sk[1]),[(a,b-a) for a,b in s.prot],'none' if s.L is None else 'some %d'%s.L,'true' if k=='Tl' else 'false',' ++ '.join('c%d'%i for i in range(len(ch))))
    for i in range(len(ch)): t+="theorem ok%d : c%d.all (segOK G 100000) = true := by decide +kernel\n\n"%(i,i)
    t+="theorem okst : segOK G 100000 st = true := by decide +kernel\n\n"
    t+="theorem ok : G.Cs.all (segOK G 100000) = true := by\n  simp only [G, List.all_append, Bool.and_eq_true]\n  exact %s\n\nend MLDSA.KS.H4.V%s.%s\n"%(('⟨'*(len(ch)-1)+'ok0'+''.join(', ok%d⟩'%i for i in range(1,len(ch)))) ,m,k)
    exs=[] if hasattr(s,'nb') else [s.lean(a,q,True) for a,w in s.ex.items() for q in w]
    t=t.replace('\nend MLDSA','\n/-- The exits. -/\ndef ex : List Cut := [%s]\n\ntheorem ex_ok : G.Cs.filter Cut.ex = ex := by rfl\n\nend MLDSA'%',\n  '.join(exs))
    if len(ch)==1: t=t.replace("  simp only [G, List.all_append, Bool.and_eq_true]\n","")
    out(m+k,t,SPLIT.get(m+k))
_run=Sim2.run
def run(s,p0,p1,*a,**k): s.start=(p0,p1); return _run(s,p0,p1,*a,**k)
Sim2.run=run
def x3b(n):
  # the places where the code may hold the byte 0x3b: known bytes, and the values written at deployment
  c=code(n); h={a+1+i for a in IM[n] for i in range(32)}
  return [(p,p) for p in range(len(c)) if p in h or c[p]==0x3b]
def c44():
  n='DFQ44X2'; c0,c1=code(n),code(n+'H'); R={}; sg,fw,he,sel=v(0),v(1),v(2),v(3)
  fp0=fnd(c0,21690,21727,0x52)
  R['Dec']=go(n,{21835:21863},21476,21508,[sel,c(953),fw,sg,he,c(0x5543),fw,sg],[sel,sg,he,fw,c(953),c(0x555f),fw,sg],{},X={64:f(5)},D=64,W=32,sk=((fp0,),()))
  x=[p for p,o,_ in dis(c1,21855,21931) if o==0x5e][-1]+1; PR=[(2272,2336),(2432,2464),(0x3d20,0x3d40+130)]; OL=[sel,c(953),fw,sg,he]
  sk1=skD(c1,21946,22061,0x980)
  so=f(5); A=[so,he,fw,c(11520)]; CE={11520:32}; a4=dict(D=2432,W=32)
  R['St']=go(n,{13267:13267},22040,x,A,A,CE,sk=((),sk1),**a4)
  R['Tl']=go(n,{13566:13566},13267,13267,[],[],X={2432:so},prot=[(2176,2240),(2272,2336),(0x3d20,2**64)],L=832,**a4)
  R['Rv']=rgo(n,{13566:13566},x,22040,A,A,CE,sk=(sk1,()),**a4)
  R['Rv'].xst=x3b(n+'H')
  R['NbD']=nb(n,21835,[v(0),c(11520),v(1),v(2),v(3),c(953)])
  R['DcK']=nb(n+'H',21863,[sel,sg,he,fw,c(953),c(0x555f),fw,sg],21508,prot=[(64,96)])
  R['NbS']=nb(n,13267,[])
  return R
def c65():
  n='DFQ65X2'; c0,c1=code(n),code(n+'H'); R={}; sg,fw,he,sel=v(0),v(1),v(2),v(3); W=v(4)
  fp0=[p[0] for q,p in zip(dis(c0,21652,22047),dis(c0,21652,22047)[1:]) if p[1]==0x52 and q[2]==b'\x40']
  R['Dec']=go(n,{22047:22074},21652,21684,[sel,c(980),f(3),f(1),sg,c(0x5617),f(3),sg],[sel,f(1),sg,f(3),c(980),c(0x5632),f(3),sg],{},X={64:f(5)},D=64,W=32,sk=(tuple(fp0),()),prot=[(0x3da0,0x3dc0)],L=0)
  x=22100; so=f(5); A=[he,so,fw,c(13600)]; CE={13600:48}; a4=dict(D=0x9a0,W=32); sk1=skD(c1,22100,22272,0x9a0)
  R['St']=go(n,{13182:13182},22241,x,A,A,CE,sk=((),sk1),**a4)
  R['Tl']=go(n,{13666:13666},13182,13182,[],[],X={2464:so},prot=[(2176,2336),(0x4540,2**64)],L=832,**a4)
  R['Rv']=rgo(n,{13666:13666},x,22241,A,A,CE,sk=(sk1,()),**a4)
  R['Rv'].xst=x3b(n+'H')
  R['NbD']=nb(n,22047,[v(0),c(13600),f(3),f(1),v(3),c(980)])
  s=Sim2(c1,c1,{22074:22074},im=(IM[n+'H'],IM[n+'H']),nf=6,prot=[(64,96)]); A=[sel,he,sg,fw,c(980),c(0x5632),fw,sg]; s.II=('I1','I1')
  R['DcK']=s.run(21684,21684,A,A,{})
  R['NbK']=nb(n+'H',22074,[v(0),v(1),v(2),v(3),c(13600),c(980)])
  R['NbS']=nb(n,13182,[])
  return R
def c1stack(s):
  return [('v',1000+i) for i in range(64)]
def nb(n,pc,st,p0=None,ce={},**k):
  # one code against itself: no return to pc, or (from p0) the memory in prot is kept
  p0=p0 or pc
  s=Sim2(code(n),code(n),{pc:pc},im=(IM[n],IM[n]),nf=6,**k); s.start=(p0,p0); s.nb=2 if n[-1]=='H' else 1
  s.x=None; s.ce=ce; s.rq=True; key=(p0,p0,-1); s.cuts[key]=s.canon(st,st,None,ce,True); s.wl=[key]
  while s.wl: s.block(s.wl.pop())
  return s
_r=_run
def sm(a,b,ims,II,p0,p1,A,B,ex,ce={},x=None,rq=True,xst=(),**k):
  s=Sim2(a,b,ex,im=ims,nf=6,**k); s.start=(p0,p1); s.II=II; s.xst=list(xst); return _r(s,p0,p1,A,B,ce,x=x,rq=rq)
def nbk(c,im,II,pc,st,x=None):
  s=Sim2(c,c,{x or pc:x or pc},im=(im,im),nf=6); s.start=(pc,pc); s.nb=1; s.II=II
  s.x=None; s.ce={}; s.rq=True; key=(pc,pc,-1); s.cuts[key]=s.canon(st,st,None,{},True); s.wl=[key]
  while s.wl: s.block(s.wl.pop())
  return s

# DFQ87X2
def c87x():
  n='DFQ87X2'; c0,c1=code(n),code(n+'H')
  R={}; sg,sel=v(0),c(953); he,fw=f(1),f(3); S=0x4660; T=15507; c0s=patch(c0,T); I=IM[n]; J=IM[n+'H']
  O=((I,J),('I0s','I1')); 
  R['Dec']=sm(c0s,c1,*O,21637,21703,[sel,fw,he,sg,c(22097),fw,sg],[he,sg,fw,sel,c(22164),fw,sg],{22097:22164})
  so=f(5); a4=dict(D=0x9e0,W=32); sk1=skD(c1,22315,22871,0x9e0)
  A=[he,so,c(0),c(S),fw,c(128),c(1),c(S+0x738)]; B=[he,so,c(2048),c(S),fw,c(S+0x738)]; CE={S:64}
  R['St']=sm(c0s,c1,*O,22504,22315,A,B,{22461:22849},CE,rq=False); R['St'].xst=[(T,T)]
  lab=lambda c:skD(c,T,17000,0x838)
  R['Tl']=go(n,{16033:16033},T,T,[],[],X={},prot=[(0x860,0xa60),(0x5da0,2**64)],L=1088,D=0x838,W=32,sk=(lab(c0),lab(c1)))
  s=Sim2(c1,c0s,{T:T},im=(J,I),nf=6,sk=(sk1,()),**a4); s.rv=1; s.II=('I1','I0s'); s.start=(22315,22504); R['Rv']=_r(s,22315,22504,B,A,CE,rq=False)
  s.xst=x3b(n+'H')
  def nbk(c,im,II,pc,st,x=None):
    s=Sim2(c,c,{x or pc:x or pc},im=(im,im),nf=6); s.start=(pc,pc); s.nb=1; s.II=II
    s.x=None; s.ce={}; s.rq=True; key=(pc,pc,-1); s.cuts[key]=s.canon(st,st,None,{},True); s.wl=[key]
    while s.wl: s.block(s.wl.pop())
    return s
  R['NbD']=nbk(c0s,I,('I0s','I0s'),22097,[sel,fw,he,sg,c(S)])
  R['NbZ']=nbk(c0s,I,('I0s','I0s'),22097,[v(7),sel,fw,he,sg,c(0)])
  R['NbS']=nbk(c0s,I,('I0s','I0s'),T,[])
  R['NbT']=nbk(c0s,I,('I0s','I0s'),T,[],22504)
  return R

def c87g():
  n='DFQ87G3'; c0,c1=code(n),code(n+'H'); T=50815; T1=50906
  I=IM[n]; J=IM[n+'H']; c0s=patch(c0,T); O=((I,J),('I0s','I1')); S=0x4600
  def go1(k):
    ho,he,fw,sg,so=f(2),f(1),f(3),v(0),f(5)
    if k=='Kr': return sm(c0,c1,(I,J),('I0','I1'),35778,35869,[v(0)],[v(0)],{})
    if k=='Dec': return sm(c0s,c1,*O,56953,57073,[c(766),ho,sg,fw,c(57413),fw,sg],[c(857),sg,fw,c(57499),fw,sg],{57413:57499})
    A=[ho,so,c(0),c(S),fw,c(128),c(1),c(S+0x738)]; B=[he,so,c(2048),c(S),fw,c(S+0x738)]
    if k=='St': return sm(c0s,c1,*O,57856,57684,A,B,{57772:58177},{S:64},rq=False,xst=[(T,T)])
    if k=='Rv':
      s=Sim2(c1,c0s,{58177:57772},im=(J,I),nf=6); s.rv=1; s.II=('I1','I0s'); s.start=(57684,57856); s=_r(s,57684,57856,B,A,{S:64},rq=False); s.xst=x3b(n+'H'); return s
    if k=='Tl': return sm(c0,c1,(I,J),('I0','I1'),T,T1,[],[],{51387:51478},x={},prot=[(0x860,0x9a0),(0x64c0,2**64)],L=1120,D=0x838,W=32,sk=(skD(c0,T,T+1500,0x838),skD(c1,T1,T1+1500,0x838)))
  R={k:go1(k) for k in ('Dec','St','Rv','Tl')}
  ho,he,fw,sg=f(2),f(1),f(3),v(0)
  R['NbD']=nbk(c0s,I,('I0s','I0s'),57413,[c(766),ho,sg,fw,c(S)])
  R['NbZ']=nbk(c0s,I,('I0s','I0s'),57413,[v(9),v(8),v(7),c(766),ho,sg,fw,c(0)])
  R['NbS']=nbk(c0s,I,('I0s','I0s'),T,[])
  R['NbT']=nbk(c0s,I,('I0s','I0s'),T,[],57856)
  return R

def c65g():
  n='DFQ65G3'; c0,c1=code(n),code(n+'H'); T=52846; T1=52937
  I=IM[n]; J=IM[n+'H']; c0s=patch(c0,T); O=((I,J),('I0s','I1')); S=13536
  def nbh(pc0,st):
    s=Sim2(c1,c1,{61729:61729},im=(J,J),nf=6,prot=[(64,96)]); s.II=('I1','I1'); s.start=(pc0,pc0); return s
  def go1(k):
    s2,he,sg,so=f(2),f(1),v(0),f(5)
    fp=tuple(p[0] for q,p in zip(dis(c0,61295,61648),dis(c0,61295,61648)[1:]) if p[1]==0x52 and q[2]==b'\x40')
    H=[s2,sg,c(857),c(61729),s2,sg]
    if k=='Dec': return sm(c0s,c1,*O,61295,61381,[c(766),sg,s2,c(61648),s2,sg],H,{61648:61729},x={64:f(5)},D=64,W=32,sk=(fp,()),prot=[(0x3d60,0x3d80)],L=32)
    if k=='DcK': s=nbh(61381,H); return _r(s,61381,61381,H,H,{})
    if k=='NbK' or k=='NbY':
      s=nbh(61729,H); s.prot=[]; s.start=(61729,61729); s.nb=2; s.x=None; s.ce={}; s.rq=True; key=(61729,61729,-1); st=[v(8),s2,v(0),c(857),c(S if k=='NbK' else 0)]
      s.cuts[key]=s.canon(st,st,None,{},True); s.wl=[key]
      while s.wl: s.block(s.wl.pop())
      return s
    A=[s2,so,c(S)]
    if k=='St': return sm(c0s,c1,*O,61846,61763,A,A,{61990:61906},{S:48},xst=[(T,T)])
    if k=='Rv':
      s=Sim2(c1,c0s,{61906:61990},im=(J,I),nf=6); s.rv=1; s.II=('I1','I0s'); s.start=(61763,61846); s=_r(s,61763,61846,A,A,{S:48}); s.xst=x3b(n+'H'); return s
    if k=='Tl': return sm(c0,c1,(I,J),('I0','I1'),T,T1,[],[],{53272:53363},prot=[(0x860,0x9a0),(0x4500,2**64)],L=864)
    if k=='NbD': return nbk(c0s,I,('I0s','I0s'),61648,[v(9),v(8),v(7),c(766),v(0),s2,c(S)])
    if k=='NbZ': return nbk(c0s,I,('I0s','I0s'),61648,[v(9),v(8),v(7),c(766),v(0),s2,c(0)])
    if k=='NbS': return nbk(c0s,I,('I0s','I0s'),T,[])
    if k=='NbT': return nbk(c0s,I,('I0s','I0s'),T,[],61846)
  return {k:go1(k) for k in ['Dec','DcK','St','Rv','Tl','NbD','NbZ','NbK','NbY','NbS','NbT']}

def c44g():
  n='DFS44G3'; c0,c1=code(n),code(n+'H'); T=19049; T1=19140
  I=IM[n]; J=IM[n+'H']; c0s=patch(c0,T); O=((I,J),('I0s','I1')); S=0x2cc0
  def go1(k):
    so,he=f(5),f(2)
    A=[so,he,c(S)]; B=[so,he,c(S)]
    if k=='St': return sm(c0s,c1,*O,48910,48827,A,B,{48996:48912},{},xst=[(T,T)])
    if k=='Rv':
      s=Sim2(c1,c0s,{48912:48996},im=(J,I),nf=6); s.rv=1; s.II=('I1','I0s'); s.start=(48827,48910); s=_r(s,48827,48910,B,A,{}); s.xst=x3b(n+'H'); return s
    P=[19049,19727,20065,20403,20741,21062,22660,23021,23050,23079,23108]
    Q=['A0','A1','A2','A3','A4','B0','B1','B2','B3','B4']
    if k in Q:
      i=Q.index(k); p,q=P[i],P[i+1]
      if i==0: X=([],[])
      else:
        e=SV[Q[i-1]].ex[(p,p+91)]; assert len(e)==1; X=(list(e[0][0]),list(e[0][1]))
        if i>=5: assert e[0][0]==e[0][1]
      return sm(c0,c1,(I,J),('I0','I1'),p,p+91,X[0],X[1],{a:a+91 for a in {q,21062,23108}-{p}},rq=(X[0]==[] or e[0][4]),xst=[(a,a+91) for a in (21062,) if a==p])
    if k=='Kr': return sm(c0,c1,(I,J),('I0','I1'),18313,18404,[v(0)],[v(0)],{})
    if k=='NbF':
      st=[('d',)]*28; st=[v(i) for i in range(28)]; s=nbk(c0,I,('I0','I0'),23108,st); s.xst=[(21062,21062)]; return s
    if k=='NbS': return nbk(c0s,I,('I0s','I0s'),T,[])
  SV={}
  for k in ['St','Rv','A0','A1','A2','A3','A4','B0','B1','B2','B3','B4','NbF','NbS']:
    SV[k]=go1(k)
    if k=='B0': SV[k].dl=1
  return SV

def selfcalls(l):
  global LM
  LM=700
  n={'44':'DFS44G3','65':'DFQ65G3','87':'DFQ87G3'}[l]; c0,c1=code(n),code(n+'H'); O=((IM[n],IM[n+'H']),('I0','I1')); R={}
  def go2(p,A): s=sm(c0,c1,*O,p,p+91,list(A),list(A),{}); s.xst=[]; return s
  p,q,r=(1135,1441,861) if l=='44' else (1130,1436,870)
  s=go2(p,[f(0),c(0xface6504)])
  R['Sh']=go2(q,s.cuts[[k for k in s.cuts if k[0]==q][0]][0])
  R['Rw']=go2(r,[f(0),c(800)])
  if l!='44': R['Tm']=go2(18308,[f(0),v(1)])
  emit(l+'G3',R,{'Sh':8}); LM=1000

def legacy():
  global LM
  LM=700
  c0,c1=hexf('fast/f1600_65.hex'),hexf('hinted/generated/helper65x.hex'); O=(({},{}),('I0','I1'))
  s=sm(c0,c1,*O,0,4861,[],[],{}); K=[('c',x[1]) for x in s.cuts[(306,5167,9,9,())][0]]
  r=sm(c0,c1,*O,306,5167,K,K,{})
  IM['f']=IM['h']={}
  NEW['VL65']="""/- SPDX-License-Identifier: MIT
   Generated by tools/h4_sim_gen.py. The runtime of fast/f1600_65.hex (I0) and that of helper65x.hex (I1), which holds
   the first one from its byte 4861. -/
import H4.SimM

namespace MLDSA.KS.H4.VL65
open MLDSA.KS.H4.Sim

%s
%s
end MLDSA.KS.H4.VL65
"""%(img('f','I0',True,c0),img('h','I1',False,c1)); emit('L65',{'S':r},{'S':8}); LM=1000

if __name__=='__main__':
  for n in RT:
    if n[-1]!='H': runtimes(n)
  P={'St':2,'Rv':3}
  emit('44X2',c44(),P); emit('65X2',c65(),P); emit('87X2',c87x(),P)
  emit('87G3',c87g(),P); emit('65G3',c65g(),P); emit('44G3',c44g(),{'St':2,'Rv':3})
  for l in ('44','65','87'): selfcalls(l)
  legacy()
  for k,t in NEW.items():
    L=t.split('\n'); i=max(j for j,l in enumerate(L) if l.startswith('import '))
    L.insert(i+1,'set_option autoImplicit false'); NEW[k]='\n'.join(L)
  bad=0
  for k,t in NEW.items():
    p=LEAN/'H4'/(k+'.lean')
    if '--check' in sys.argv:
      if not p.exists() or p.read_text()!=t: bad+=1; print('differs:',p.name)
    else: p.write_text(t)
  if '--check' in sys.argv:
    print('h4_sim_gen: %d files, %d differ'%(len(NEW),bad)); sys.exit(bad>0)
