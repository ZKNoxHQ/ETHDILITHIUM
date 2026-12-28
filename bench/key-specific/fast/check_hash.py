from pathlib import Path
from hashlib import shake_256
from random import Random
import pyrevm
from eth_utils import keccak
def read(p):return bytes.fromhex(Path(p).read_text().strip().removeprefix('0x'))
vm=pyrevm.EVM(spec_id='CANCUN')
a,b,c=['0x'+x*20 for x in ('11','22','33')]
for dest,path in ((a,'fast/V20.hex'),(b,'fast/f1600_65.hex')):
    image=read(path)
    print(path,len(image),keccak(image).hex(),flush=True)
    vm.insert_account_info(dest,pyrevm.AccountInfo(code=image))
rng=Random(40965)
def run(t,m):
    r=vm.message_call(c,t,m,gas=5000000,is_static=True)
    return r
sizes=list(range(0,1100))+[136*k+t for k in range(9,32) for t in (-1,0,1)]+[48,98,832,1088,800]*128
for i,n in enumerate(sizes):
    data=rng.randbytes(n) if n!=800 else b''.join(rng.getrandbits(64).to_bytes(32,'big') for _ in range(25))
    result=run(b,data)
    if n!=800: assert result==shake_256(data).digest(136),(i,n,result.hex()[:24])
    assert result==run(a,data),(i,n)
print(len(sizes),'complete outputs checked, raw 800-byte adapter compared to V20')
