"""Two independent paired outputs, excluding the common inverse. Static EVM kernels."""
from random import Random
import pyrevm
from statistics import mean
Q=8380417
def push(x):
 n=(x.bit_length()+7)//8
 return bytes([95+n])+x.to_bytes(n,'big')
def pack(v,d):return sum(x<<(d*i) for i,x in enumerate(v))
def run(k,z,pair):
 code=b'';data=b''
 def term(key,word):
  nonlocal data,code
  code+=push(key)+push(256+len(data))+b'\x35\x02'
  data+=word.to_bytes(32,'big')
 if pair:
  for i in [1,0]:
   for parity in [0,1]:
    # Equivalent to separating the alternate 25-bit fields at key registration.
    term(pack(k[i][parity::2],50),pack(z[i][parity::2][::-1],50)<<107)
   code+=b'\x01'+push(207)+b'\x1c'
   if i:code+=push(128)+b'\x1b'
  code+=b'\x01'
 else:
  term(k[0][5]+(k[1][5]<<64),z[0][5]+(z[1][5]<<64))
  code+=push(((1<<64)-1)*(1+(1<<128)))+b'\x16'
  for i in [1,0]:
   term(pack(k[i][:5],49),pack(z[i][:5][::-1],49)<<11)
   code+=push(207)+b'\x1c'
   if i:code+=push(128)+b'\x1b'
   code+=b'\x01'
 code+=bytes.fromhex('5f5260205ff3')
 data=bytes(256)+data
 vm=pyrevm.EVM(spec_id='CANCUN')
 a='0x'+'11'*20
 vm.insert_account_info(a,pyrevm.AccountInfo(code=code))
 out=vm.message_call('0x'+'22'*20,a,data,gas=1000000)
 assert int.from_bytes(out,'big')==sum(sum(x*y for x,y in zip(k[i],z[i]))<<(128*i) for i in (0,1))
 return vm.result.gas_used-21000-16*len(data)+12*data.count(0)-13 # identical output incl expansion
rng=Random(65)
for j in range(1024):
 k,z=[[[Q-1 if j==0 else rng.randrange(Q) for i in range(6)] for row in range(2)] for group in range(2)]
 # PUSH0 saves 1 gas on all-zero constants. The timed vectors use nonzero immediates.
 a,b=run(k,z,False),run(k,z,True)
 assert (a,b)==(72,83),(a,b)
print('1024 pairs verified. Gas per pair, DF',a,'Pair25 split',b,'delta over 768 pairs',(b-a)*768)
