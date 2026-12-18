"""Independent integer check of the first packed NTT pass. Run under Python 3."""
import re
from itertools import product
from pathlib import Path
from random import Random

q = 8380417
B = 1 << 64
R = 1 << 32
mask = (1 << 256) - 1
rep = sum(B**i for i in range(4))
m32 = rep * (R - 1)
src = Path(__file__).resolve().parents[2] / "src"
scalar = (src / "ZKNOX_NTT_dilithium.sol").read_text()
first = int(re.search(r"memory psirev = \[\s*uint256\((0x[0-9a-fA-F]+)", scalar)[1], 16)
roots = [first >> (32*i) & (R-1) for i in range(8)]
a,b,c,*z = roots[1:]
assert [r*r % q for r in z] == [b,q-b,c,q-c]
assert b*b % q == a and c*c % q == q-a and a*a % q == q-1
# For a multi-term sum the first argument is lifted by 2048q.
# All arguments combined are <2056q, so both the rounding error and the
# incoming carry are each at most 2056q. A single term instead adds 2R
# directly. Either total bias exceeds the discarded low word and remains
# below the spacing B/q. Thus floor(q * truncated_phase / B) is exact.
assert 2*2056*q + 2*R < B//q
assert 4*(2*q-1)*(B-1) + 2*R + 8*q < 8*q*B


def recover(t):
    # This identity applies to any 256-bit word, independent of phase error.
    # The high and low halves of h_i*q for the four lanes occupy disjoint
    # intervals after cyclic rotation. No end-around carry is possible.
    expected = ((((t >> 32) & m32)*q) >> 32) & m32
    actual = ((t & (mask ^ m32)) * (q << 192) % mask) & m32
    assert actual == expected
    return actual


assert (R-1)*q < 2**64-1
for highs in product((0, 1, (R-1)//q, R//2, R-1), repeat=4):
    recover(sum(x << (32+64*i) for i,x in enumerate(highs)) | m32)
for i in range(256):
    recover(1 << i)
    recover(mask ^ (1 << i))


def dot(xs, weights):
    multipliers = [((w % q)*B + q-1)//q for w in weights]
    t = sum(x*y for x,y in zip(xs, multipliers))
    if len(xs) == 1:
        t += 2*R*rep
    else:
        assert 2048 * ((q*multipliers[0]) % B) >= R
        t += 2048*q*rep*multipliers[0]
    t &= mask
    return recover(t)


def packed(x):
    y = dot([x[4]], [a])
    x0 = x[0]+7*q*rep
    s = [x0+y, x0-y]
    even = []
    for i,r in enumerate((b,c)):
        v = dot([x[2],x[6]], [r,r**3])
        even += [s[i]+v, s[i]-v]
    out = []
    for i,r in enumerate(z):
        t = dot(x[1::2], [r**n for n in (1,3,5,7)])
        out += [even[i]+t, even[i]-t]
    return out

def reference(x):
    x = x.copy()
    k = 1
    for step in (4,2,1):
        for start in range(0,8,2*step):
            for j in range(start,start+step):
                y = x[j+step]*roots[k]
                x[j],x[j+step] = (x[j]+y)%q,(x[j]-y)%q
            k += 1
    return x

def check(rows):
    x = [sum(rows[i][j] << (64*i) for i in range(4)) for j in range(8)]
    y = packed(x)
    assert all(0 <= word <= mask for word in y)
    for i,row in enumerate(rows):
        values = [(v >> (64*i)) & (B-1) for v in y]
        assert 4*q < min(values) and max(values) < 12*q
        assert [v%q for v in values] == reference(row)

rng = Random(650204)
for bits in product((0,2*q-1), repeat=8):
    check([list(bits),[2*q-1]*8,[0]*8,list(reversed(bits))])
for _ in range(20000):
    check([[rng.randrange(2*q) for _ in range(8)] for _ in range(4)])
print("OK: 256 endpoint patterns and 20000 random packed octets, four lanes each")

# Compare the two reflected-row factorizations to the original Q0.64
# products, before truncation. Coefficients come from the emitted Solidity.
# All of these maps are linear over Z/(2^256), so the four basis vectors
# suffice to establish equality for every packed input word.
dot_text = (src / "ZKNOX_NTT_dilithium_dot.sol").read_text()
inverse = re.findall(r"uint256\[32\] memory psirev = \[(.*?)\];", scalar, re.S)[1]
head = int(re.search(r"0x[0-9a-fA-F]+", inverse).group(), 16)
_, root, ia, ib, *tw = [head >> (32*j) & (R-1) for j in range(8)]
norm = pow(256, -1, q)
scaled = norm * root
weights = [[norm]*4, [scaled, scaled, -scaled, -scaled],
           [norm*ia, -norm*ia, norm*ib, -norm*ib],
           [scaled*ia, -scaled*ia, -scaled*ib, scaled*ib]]
forward_rows = [[r**n for n in (1, 3, 5, 7)] for r in z]
inverse_rows = [[x*y for x,y in zip(row, tw)] for row in weights]
for direction, rows in enumerate([forward_rows, inverse_rows]):
    body = dot_text.split('function nttInvPhaseTailTb(')[direction]
    lines = re.findall(r"let [yz][01] := (.*)", body)
    assert len(lines) == 4
    if direction == 0:
        (u,v), (h,k), (v2,w), (k2,h2) = [
            [int(n,16) for n in re.findall(r"0x[0-9a-f]+", line)] for line in lines]
        assert (h,k,v) == (h2,k2,v2)
    else:
        v, vu, k, hk, wv, hp = [int(n,16) for n in re.findall(
            r"let (?:pq|dc|[yz][01]) := .*?(0x[0-9a-f]+)", body)]
    direct = [[((x % q)*B + q-1)//q for x in row] for row in rows]
    for j in range(4):
        x0,x1,x2,x3 = [int(i == j) for i in range(4)]
        pp, pm = x0+x3, x0-x3
        qp, qm = x1+x2, x1-x2
        if direction == 0:
            y0, z0 = pp*u+qp*v, pp*v+qp*w
            y1, z1 = pm*h+qm*k, pm*k-qm*h
            got = [y0-y1, z0+z1, z0-z1, y0+y1]
        else:
            pq, dc = (pp+qp)*v, (pm-qm)*k
            y0, z0 = pq-pp*vu, pq+qp*wv
            y1, z1 = dc+pm*hk, dc+qm*hp
            got = [y0+y1, z0-z1, z0+z1, y0-y1]
        assert got == [row[j] for row in direct]
print("OK: all 32 rounded coefficients recovered exactly from the two factorizations")
