"""Validate the SWAR constants used by writePhaseHint16."""
from random import Random
B = 1 << 256
MASK = B-1
S = sum(1 << (63*j + 48 - 20*k) for j in range(4) for k in range(2))
H = sum(1 << (64*j + 16*k) for j in range(4) for k in range(2))
K = sum(1 << (n-49) for n in (248, 188, 112, 52))
M = 30 * (H + (H << 32))
def slot(i):
    return (3 - i//4)*16 + (i%4)*64

def spread(hm):
    return (((hm & 255)*S) & (H << 32)) | (((((hm >> 8) & 255)*S) >> 32) & H)

# Each packed hint flag is recovered exactly, over all 16-bit masks.
for hm in range(65536):
    assert spread(hm) == sum(((hm >> i) & 1) << slot(i) for i in range(16))
# Each cell plus its correction is at most 64, far below 2^16.
for cell in range(32):
    for h in range(2):
        assert 32 + cell >= (cell ^ h)
        v = cell + (32 + cell - (cell ^ h))
        assert v <= 64 and ((v >> 1) & 15) == ((cell//2 + (1 if cell&1 else -1)*h) % 16)
# Only one of the four multiplier terms reaches the top 64 bits for each
# nibble. Other terms land wholly above bit 255 or below bit 192.
for i in range(16):
    source = slot(i)+1
    target = 248 - 8*(i//2) + 4*(i%2)
    positions = [source+n-49 for n in (248,188,112,52)]
    assert [n for n in positions if n+3>=192 and n<=255] == [target]
rng = Random(65)
for _ in range(10000):
    a = [rng.randrange(32) for i in range(16)]
    hm = rng.randrange(B)
    f = sum(v<<slot(i) for i,v in enumerate(a))
    h = spread(hm)
    v = f + (32*(H | H << 32) + f - (f ^ h)) if h else f
    assert 0 <= v < B
    got = (((v & M)*K) & MASK) >> 192
    expected = sum(((c//2 + (1 if c&1 else -1)*((hm>>i)&1)) % 16) << (56 - 8*(i//2) + 4*(i%2)) for i,c in enumerate(a))
    assert got == expected
print("OK: 65536 masks, 64 cell/hint combinations, 16 nibble positions, 10000 mixed blocks")

# Unaligned evaluation: words B and C begin four and two bytes before
# the saved phases. The low n bits of the bias are zero, so adding the
# shifted operands commutes with the right shift up to the kept bits.
# Cover the shared phase bias and the kernel bias used by ML-DSA-65 and ML-DSA-87.
for lane in (0x07fffffe00000000, 0xfffffffe00000000):
    bias = lane * sum(1 << (64*i) for i in range(4))
    for n in [16, 32]:
        assert bias % (1 << n) == 0
        for x in [0, MASK, MASK-bias, MASK-bias+1] + [rng.randrange(B) for _ in range(10000)]:
            previous = rng.getrandbits(n)
            load = (previous << (256-n)) | (x >> n)
            kept = (1 << (256-n)) - 1
            assert ((load + (bias >> n)) & kept) == (((x + bias) & MASK) >> n)
print("OK: 40016 shifted bias additions")
# Align the hint flags directly with bit 11 of each cell. Test all
# patterns in every group with unrelated bits set on both sides.
def evm_byte(i, x):
    return (x >> (8*(31-i))) & 255

flags = H | H << 32
assert S % (1 << 21) == 0
for hm in range(65536):
    expected = spread(hm) << 11
    for j in range(4):
        other = MASK ^ (65535 << (16*j))
        bits = other | (hm << (16*j))
        lo = (bits & 0xff00000000) if j == 2 else evm_byte(31 - 2*j, bits) << 32
        hi = evm_byte(30 - 2*j, bits)
        positioned = ((lo | hi) * (S >> 21)) & MASK
        assert positioned & (flags << 11) == expected
print("OK: 65536 patterns in all four groups aligned with bit 11")

# All operands have 11 trailing zeros. Addition, subtraction and XOR
# commute with this common left shift in EVM words. The four kept bits
# in the last slot reach bit 255 exactly, so wrap only drops guard bits.
assert M << 11 < B
for cell in range(32):
    for hint in (0, 1):
        f, h = flags * cell, flags * hint
        target = f + (flags*32 + f - (f ^ h))
        shifted = f << 11
        guard = (flags << 16) & MASK
        corrected = (shifted + (guard + shifted - (shifted ^ (h << 11)))) & MASK
        assert ((corrected >> 11) & M) == (target & M)
print("OK: shifted guard preserves all output nibbles, including the top cell")

# The ML-DSA-65 and ML-DSA-87 EVM kernels permute bytes within each 64-bit lane once.
# Verify the unaligned MLOADs including arbitrary preceding phase bytes.
def kernel_pairs(bits, before):
    deltas = ((bits >> 40) ^ bits) & (0xFF00FF * sum(1 << (64*i) for i in range(4)))
    shuffled = bits ^ (deltas * (1 + (1 << 40)))
    assert shuffled < B
    image = before + shuffled.to_bytes(32, "big")
    for i in range(16):
        start = 32 - 8*(i//4) - (1, 3, 0, 2)[i % 4]
        pair = int.from_bytes(image[start:start+32], "big") & 0xFF000000FF
        assert pair == (((bits >> (16*i)) & 255) << 32) | ((bits >> (16*i+8)) & 255)

for i in range(256):
    kernel_pairs(1 << i, bytes(32))
    kernel_pairs(MASK ^ (1 << i), bytes([255]) * 32)
print("OK: 512 one-bit and one-clear masks across all 16 unaligned hint windows")

# The 65 and 87 kernels read the previous phase cell modulo 32
# (model_ntt_dot.py §6), toggles the low bit wherever a hint is set,
# then adds one. A carry cannot reach bit 11 in the next 16-bit cell.
def check_correction(f, h):
    assert f & ~(31*flags) == h & ~flags == 0
    shifted = (f + 31*flags) & (31*flags)
    z = (((shifted ^ h) + flags) << 11) & MASK
    got = (z >> 11) & M
    want = (2*f + flags*32 - (f ^ h)) & M
    assert got == want

for cell in range(32):
    for hint in (0, 1):
        check_correction(cell*flags, hint*flags)
        assert (((((cell-1) % 32) ^ hint) + 1) >> 1) & 15 == (cell//2 + (1 if cell&1 else -1)*hint) % 16
for _ in range(10000):
    check_correction(rng.getrandbits(256) & (31*flags), rng.getrandbits(256) & flags)
print("OK: 64 phase/hint pairs and 10000 mixed words match the previous packed correction")
