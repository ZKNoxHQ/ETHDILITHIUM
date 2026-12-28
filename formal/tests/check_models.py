"""Cross-check actual Noble outputs against both Lean models, without using the JS verifier in Lean."""
import json
from pathlib import Path
import subprocess
import sys
from concurrent.futures import ThreadPoolExecutor
import os

def hexd(s):
    return s.removeprefix('0x').lower()

def corpus(level, count):
    p = Path('../test/KAT', f'noble{level}.json')
    detail = json.loads(p.read_text())
    c = b''.join(x.to_bytes(4, 'little') for x in detail['challenge']).hex()
    col = ['blob', 'mu', 'w1', 'c2']
    blob, mu, w, c2 = (hexd(detail[k]) for k in col)
    yield [1, *[hexd(detail[k]) for k in ('pk','msg','sig','ctx')],blob,c,mu,w,c2]
    if not count:
        return
    root = Path('../out/inputs') / str(level)
    kats = json.loads((root/f'mldsa{level}_vectors.json').read_text())['vectors']
    wallet = json.loads((root/f'wallet{level}.json').read_text())
    assert len(kats)==len(wallet)==100
    for i, (kat, signed) in enumerate(zip(kats[:count],wallet[:count], strict=True)):
        pk,m,sig = (hexd(kat[k]) for k in ('pk','msg','sig'))
        if i: yield [1,pk,m,sig,'']
        yield [1,pk,hexd(signed['hash']),hexd(signed['sig']),'']
        # These are the exact corruptions in bench/mldsa/trace/noble.mjs.
        alt = bytearray.fromhex(m)
        alt[0] ^= 1
        yield [0,pk,alt.hex(),sig,'']
        alt = bytearray.fromhex(sig)
        alt[i % {44:32, 65:48, 87:64}[level]] ^= 1 << (i % 8)
        yield [0,pk,m,alt.hex(),'']
    for v in json.loads((root/'boundaries.json').read_text()):
        assert hexd(v['blob']) == blob
        yield [int(v['valid']),hexd(detail['pk']),hexd(v['msg']),hexd(v['sig']),hexd(v['ctx'])]

if __name__ == '__main__':
    count = int(sys.argv[1]) if len(sys.argv)>1 else 100
    assert 0<=count<=100
    jobs = max(1,min(6,os.cpu_count() or 1))
    def run(group):
        level, block = group
        text = ''.join(str(level)+':'+':'.join(map(str,row))+'\n' for row in block)
        cmd = ['.lake/build/bin/replay'] if len(sys.argv)<3 else ['lean','-s','131072','--run','Replay.lean']
        out = subprocess.run(cmd,input=text,text=True,stdout=subprocess.PIPE,check=True)
        assert out.stdout.strip() == f'{len(block)} checks passed in both executable Lean models'
        return len(block)
    batches = []
    for level in [44,65,87]:
        v = list(corpus(level,count))
        print(f'ML-DSA-{level} expected {sum(r[0] for r in v)} valid and {sum(1-r[0] for r in v)} invalid',flush=True)
        batches.extend((level, v[i:i+12]) for i in range(0,len(v),12))
    with ThreadPoolExecutor(max_workers=jobs) as pool:
        n = 0
        for checks in pool.map(run,batches):
            n += checks
            if n % 120 < 12:
                print(f'{n} checks complete',flush=True)
        assert n == (3*(4*count+30) if count else 3)
        print(f'OK: {n} decisions checked separately with both executable Lean models. No XOF exhaustion.')
        print('OK: 3 detailed traces, serialized keys, signed sample, mu, w1, both phase endpoints, c2.')
