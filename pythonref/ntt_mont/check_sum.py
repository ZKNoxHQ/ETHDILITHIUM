#!/usr/bin/env python3
"""Check both folded reductions at all lane endpoints and on mixed inputs."""
from random import Random
from gen_core_dot import K65_SUM, B, q
def check(s0,s1,p2):
    s = s0 + B*s1
    assert (s*K65_SUM % (B*B)) % q == (s0 + s1) % q
    x = s * p2 % (B*B)
    assert (x % (B*q)) & (B*((1<<23)-1)) == ((x//B)%q)*B
bounds = [0,1,q-1,q,q+1,2**49-1,2**64-1,2**65-2]
for a in bounds:
    for b in bounds:
        for p in (0,1,B-1,B,B+1,B*B-1):
            check(a,b,p)
rng = Random(65)
for _ in range(100000):
    check(rng.getrandbits(65),rng.getrandbits(65),rng.getrandbits(256))
print('OK 384 endpoint combinations, 100000 random comparisons')
