# SPDX-License-Identifier: MIT
from pathlib import Path as P
from eth_utils import keccak
import re,sys,subprocess as sp,json
sys.path[:0]=['fusion']
import generate as g
sys.path.insert(0,'fast/pythonref/ntt_mont')
from gen_fused65 import build,link
def read(name):return bytes.fromhex(P('fast/'+name+'.hex').read_text())
def ops(b):
 i=0
 while i<len(b):
  n=b[i]-95 if 95<=b[i]<=127 else 0
  yield i,b[i],int.from_bytes(b[i+1:i+1+n],'big')
  i+=1+n
 assert i==len(b)
def inverse():
 b=read('verity/generated/matrix65')
 # V25 stores a quartet at +24..+48 in the upper limb. DF has identical
 # normalized 64-bit lanes at +24..+48 but no writes after byte 2071.
 b=bytearray(b[b.index(b'\x7b'+(16*g.Q*sum(1<<(64*i) for i in range(4))).to_bytes(28,'big'),16000):])
 loads=[]
 for i,op,arg in ops(b):
  if op==81 and len(loads)<64:
   loads.append(prev);b[i]=53
  if op==53:
   assert prev==18480
   b[i-2:i]=(2072).to_bytes(2,'big')
  prev=arg
 assert sorted(loads)==list(range(24,2072,32))
 return b'\x5f'*7+bytes(b)
def forward():
 b=link(read('verity/generated/packed'),bytes.fromhex(build(3,lifted=True,defer_roots=True)))
 # A 32-byte private dispatch word precedes draws and raw refill.
 start=b.index(bytes.fromhex('3660801461'))
 assert b[start+8:start+14].hex()=='6108005f6020'
 b=bytearray(b); b[start+2]=160
 out=bytearray();fix=[];positions={}
 dest={i for i,o,v in ops(b) if o==91}
 for i,op,v in ops(b):
  positions[i]=len(out)
  if op==97 and v in dest:fix.append((len(out)+1,v))
  if i==start+11:out.extend(bytes.fromhex('6020'));continue
  if start<i<start+960 and op in (95,96) and b[i+1+op-95]==53:
   out.extend((96,v+32));continue
  out.extend(b[i:i+1+(op-95 if 95<=op<=127 else 0)])
 for p,v in fix:out[p:p+2]=positions[v].to_bytes(2,'big')
 return bytes(out),[p for p,v in fix]
inv=inverse()
fw,rels=forward()
print('sizes',len(inv),len(fw),len(rels))
P('fast/inverse.hex').write_text(inv.hex())
P('fast/forward.hex').write_text(fw.hex())
s=P('src/DF.sol').read_text().replace('contract DF ','contract DFX ')
s=s.replace('runtimeHash != V20_CODEHASH65','runtimeHash != V20_CODEHASH65 && runtimeHash != 0x'+keccak(read('f1600_65')).hex())
s=re.sub(r'matrix65 = _createKernel65K.*?;', 'matrix65 = address(this);',s)
s=re.sub(r'forward65 = _createKernel65K.*?;', 'forward65 = address(this);',s)
s=s.replace('let p := maskPtr','let p := maskPtr\n                    mstore(p,shl(224,0xface6501))')
for i in range(5):
 a=10316+640*i
 s=s.replace('let success := staticcall(gas(), kernel, add(first, '+str(a)+'),',f'mstore(add(first,{a-28}),0xface6501)\n                    let success := staticcall(gas(), kernel, add(first, {a}),')
s=s.replace('mstore(add(first, 10240), 48)','calldatacopy(add(first,10272),src,48)\n                mstore(add(first, 10240), 48)')
s=s.replace('ok := staticcall(gas(), fw, add(slot, 2048), size,','mstore(add(slot,2016),shl(224,0xface6501))\n            ok := staticcall(gas(), fw, add(slot, 2016), add(size,32),')
s=s.replace('success := staticcall(gas(), inverse,','mstore(zs,or(shl(224,0xface6502),and(mload(zs),0xffffffffffffffff)))\n            success := staticcall(gas(), inverse,')
a=s.index("        for { let i := 0 } lt(i, 6)")
b=s.index("\n        }",a)
body=s[s.index("\n",a):b]
s=s[:a]+"\n".join("        { let i := "+str(j)+body+"\n        }" for j in range(6))+s[b+10:]
s="// Build with fast/build.py only. The final Yul links two internal entry points.\n"+s
P('src/DFX.sol').write_text(s)
args=['solc','--optimize','--optimize-runs','3000','--evm-version','osaka']
maps=['InterfaceVerifier/=lib/InterfaceVerifier/src/','forge-std/=lib/forge-std/src/','sstore2/=lib/sstore2/contracts/']
ir=sp.check_output(args+['--via-ir','--ir-optimized',*maps,'src/DFX.sol'],text=True)
ir=ir[ir.index('object "DFX_'):]
assert 'let _2 := loadimmutable("88")' in ir and 'let _5 := loadimmutable("86")' in ir
entry=ir.index('code {',ir.index('_deployed" {'))+6
def compile(f):
 t=ir[:entry]+f'''
 if eq(shr(224,calldataload(0)),0xface6501) {{ if iszero(eq(address(),loadimmutable("88"))) {{ revert(0,0) }}  verbatim_0i_0o(hex"{f.hex()}") stop() }}
 if eq(shr(224,calldataload(0)),0xface6502) {{ if iszero(eq(address(),loadimmutable("86"))) {{ revert(0,0) }}  verbatim_0i_0o(hex"{inv.hex()}") stop() }}
 '''+ir[entry:]
 P('fast/DFX.yul').write_text("\n".join(line.rstrip() for line in t.rstrip().splitlines())+"\n")
 return bytes.fromhex(sp.check_output(args+['--strict-assembly','--bin','fast/DFX.yul'],text=True).strip().splitlines()[-1])
bin=compile(fw)
pos=bin.index(fw)


start=bin.index(bytes.fromhex('5f3560e01c63face6501'))
assert bin.count(fw)==1 and len(bin)-start<=24576
relocated=bytearray(fw)
for p in rels:
 old=int.from_bytes(fw[p:p+2],'big')
 assert fw[old]==91
 relocated[p:p+2]=(old+pos-start).to_bytes(2,'big')
final=compile(relocated)
assert final==bin.replace(fw,relocated)
print('runtime',len(final)-start,'upper bound')
P('artifacts/DFX.bin').write_text(final.hex())
