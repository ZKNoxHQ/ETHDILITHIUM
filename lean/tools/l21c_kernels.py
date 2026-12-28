#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L21c: the kernel interface `KernelSpecs` (L21c/Kernels.lean) and the stage facts `Core2In` (pc 3984) and
`FinState` (pc 2887) of L21c/Accept.lean, checked on real runs of the pinned runtime of ZKNOX_ethdilithium
(tools/l21c_trace.py) for keys and signatures of the Python reference (pythonref, ETH variant: Keccak PRNG).

For every call of `_tablesDot` (7366), `nttFwMontPackedDotTb` (12759), `_matvecRowDotMem` (16678) and
`nttInvPhaseTailTb` (21641): the stack at the entry and at the return pc, the preconditions on memory (Packed,
KeyRow, KeyPoly, lengths, lanes < 2q), the frame (the bytes that change lie in the regions of the spec), and for
the inverse transform the post-condition: every lane is the phase of the coefficient of NTT⁻¹(Â·ẑ − ĉ·t̂) of the
reference, ⌊r·2^64/q⌋ + e with −2^30 ≤ e ≤ 2^30 + 1. The intermediate forms (tables, lane split, accumulator)
are existential in `KernelSpecs` and not checked. At pc 3984 the facts of `Core2In` and at pc 2887 those of
`FinState`, with w1 = the reference's w1Encode(UseHint(h, w')).
Usage: l21c_kernels.py PYTHONREF DEPS   (run from the root of the Lake project, a Python with pycryptodome)"""
import sys
from pathlib import Path

ref, deps = Path(sys.argv[1]).resolve(), Path(sys.argv[2]).resolve()
sys.path.insert(0, str(ref))
sys.path.insert(1, str(deps))
sys.path.insert(0, str(Path.cwd() / "tools"))
from l21c_trace import run  # noqa: E402
from dilithium_py.dilithium.default_parameters import Dilithium2 as D  # noqa: E402
from dilithium_py.keccak_prng.keccak_prng_wrapper import Keccak256PRNG as XP  # noqa: E402
from eth_abi import encode  # noqa: E402
from eth_utils import function_signature_to_4byte_selector as sel  # noqa: E402

q, M64 = 8380417, (1 << 64) - 1
xs = dict(_xof=XP, _xof2=XP)
PTR = 0x1234567890ABCDEF1234567890ABCDEF12345678


def compact(coeffs):
    return [sum((int(coeffs[8 * w + j]) % q) << (32 * j) for j in range(8)) for w in range(32)]


class Fail(Exception):
    pass


def need(c, msg):
    if not c:
        raise Fail(msg)


def one(seed, msg, ctx, flip):
    D.set_drbg_seed(seed)
    pk, sk = D.keygen(**xs)
    A, tr, t1 = D.pk_for_eth(pk)
    blob = encode(["bytes", "bytes", "bytes"],
                  [encode(["uint256[][][]"], [A.compact_256(32)]), tr,
                   encode(["uint256[][]"], [[r[0] for r in t1.compact_256(32)]])])
    sig = bytearray(D.sign(sk, msg, ctx, **xs))
    if flip:
        sig[0] ^= 1
    sig = bytes(sig)
    want = D.verify(pk, msg, sig, ctx, **xs)
    cd = sel("verify(bytes,bytes,bytes,bytes)") + encode(["bytes"] * 4, [PTR.to_bytes(20, "big"), msg, sig, ctx])
    # reference values
    rho, t1r = D._unpack_pk(pk)
    ct, z, h = D._unpack_sig(sig)
    Ahat = D._expand_matrix_from_seed(rho, _xof=XP)
    c = D.R.sample_in_ball(ct, D.tau, _xof=XP)
    Wp = ((Ahat @ z.to_ntt()) - t1r.scale(1 << D.d).to_ntt().scale(c.to_ntt())).from_ntt()
    rows = [[int(v) % q for v in Wp[i, 0].coeffs] for i in range(4)]
    w1 = h.use_hint(Wp, 2 * D.gamma_2).bit_pack_w(D.gamma_2)
    Ac = [[compact(Ahat[i, j].coeffs) for j in range(4)] for i in range(4)]
    tc = [compact(t1[i, 0].coeffs) for i in range(4)]
    zf = int.from_bytes(sig[32:2336], "little")
    fld = [(zf >> (18 * i)) & ((1 << 18) - 1) for i in range(1024)]
    hrows = [[int(h[i, 0].coeffs[k]) for k in range(256)] for i in range(4)]
    so = 4 + int.from_bytes(cd[68:100], "big") + 32
    stats = {"tables": 0, "ntt": 0, "matvec": 0, "invTail": 0, "core2": 0, "fin": 0}
    open_ = []
    ENTRY = {7366: ("tables", 0), 12759: ("ntt", 3), 16678: ("matvec", 5), 21641: ("invTail", 2)}
    row_i = [0]

    def W(mem, a):
        return int.from_bytes(mem.r(a, 32), "big")

    def packed(mem, p, f):
        need(W(mem, p) == 64, "packed length")
        for k in range(256):
            need((W(mem, p + 32 + 32 * (k // 4)) >> (64 * (k % 4))) & M64 == f(k), f"packed lane {k}")

    def keypoly(mem, p, words):
        need(W(mem, p) == 32, "keypoly length")
        for w_ in range(32):
            need(W(mem, p + 32 + 32 * w_) == words[w_], "keypoly word")

    def hook(pc, o, st, mem):
        top = st[::-1]
        if pc in ENTRY:
            name, n = ENTRY[pc]
            args, ret = top[:n], top[n]
            F = W(mem, 64)
            if name == "tables":
                need(ret == 3996, "tables ret")
            elif name == "ntt":
                a, tb, dst = args
                need(ret in (4407, 4058), "ntt ret")
                need(tb == open_tab[0] + 32, "ntt tb")
                lanes = [(W(mem, a + 32 + 32 * (k // 4)) >> (64 * (k % 4))) & M64 for k in range(256)]
                need(W(mem, a) == 64 and all(x < 2 * q for x in lanes), "ntt input packed, lanes < 2q")
            elif name == "matvec":
                aRow, zs, t1p, acc, td = args
                i = row_i[0]
                need(ret == 4215 and td == open_tab[0] + 0xb20 + 256, "matvec ret/td")
                need(W(mem, aRow) == 4, "KeyRow length")
                for j in range(4):
                    keypoly(mem, W(mem, aRow + 32 + 32 * j), Ac[i][j])
                keypoly(mem, t1p, tc[i])
                need(W(mem, acc) == 64, "acc length")
            else:
                row, ti = args
                need(ret == 4225 and ti == open_tab[0] + 0xb20, "invTail ret/ti")
            open_.append((name, args, ret, bytes(mem.b), len(st) - n - 1, F))
        elif open_ and pc == open_[-1][2] and len(st) == open_[-1][4] + (2 if open_[-1][0] == "tables" else 0):
            name, args, ret, before, depth, F = open_.pop()
            after = bytes(mem.b)
            n_ = max(len(before), len(after))
            b, a = before.ljust(n_, b"\0"), after.ljust(n_, b"\0")
            ch = [x for x in range(n_) if a[x] != b[x]]
            if name == "tables":
                open_tab[0] = F
                need(top[0] == F + 0xb20 and top[1] == F + 32 and W(mem, 64) == F + 0x1220, "tables results")
                regs = [(0, 96), (F, F + 0x1220)]
            elif name == "ntt":
                a_, tb, dst = args
                regs = [(0, 64), (a_ + 32, a_ + 2080), (dst, dst + 4096)]
            elif name == "matvec":
                regs = [(0, 64), (args[3] + 32, args[3] + 2080)]
            else:
                row = args[0]
                regs = [(0, 64), (row + 32, row + 2080)]
                i = row_i[0]
                for k in range(256):
                    lane = (W(mem, row + 32 + 32 * (k // 4)) >> (64 * (k % 4))) & M64
                    e = (lane - (rows[i][k] << 64) // q) % (1 << 64)
                    e = e - (1 << 64) if e >= (1 << 63) else e
                    need(-(1 << 30) <= e <= (1 << 30) + 1, f"phase error {e}")
                row_i[0] += 1
            need(all(any(lo <= x < hi for lo, hi in regs) for x in ch), f"{name}: frame")
            stats[name] += 1
        if pc == 3984:
            pkS, zp, cp, hm = top[:4]
            need(top[4:14] == [2887, 32, 2917, 948, top[8], pkS, 3019, 2420, 3025, 3031] and top[14] == so, "core2 stack")
            mP, F = top[8], W(mem, 64)
            aP, trp, tP = W(mem, pkS), W(mem, pkS + 32), W(mem, pkS + 64)
            need(W(mem, aP) == 4 and aP + 160 <= mP, "aHat")
            for i in range(4):
                r = W(mem, aP + 32 + 32 * i)
                need(W(mem, r) == 4 and r + 160 <= mP, "KeyRow")
                for j in range(4):
                    keypoly(mem, W(mem, r + 32 + 32 * j), Ac[i][j])
                    need(W(mem, r + 32 + 32 * j) + 1056 <= mP, "key poly below mPrime")
                keypoly(mem, W(mem, tP + 32 + 32 * i), tc[i])
                need(W(mem, tP + 32 + 32 * i) + 1056 <= mP, "t1 below mPrime")
            need(W(mem, tP) == 4 and tP + 160 <= mP, "t1 array")
            need(W(mem, trp) == 64 and mem.r(trp + 32, 64) == tr and 96 <= trp and trp + 96 <= mP, "tr")
            need(96 <= pkS and pkS + 96 <= mP, "pk struct")
            L = W(mem, mP)
            need(mem.r(mP + 32, L) == bytes([0, len(ctx)]) + ctx + msg and mP + 32 + L <= hm, "mPrime")
            for i in range(4):
                mk = W(mem, hm + 32 * i)
                need(all(((mk >> k) & 1) == hrows[i][k] for k in range(256)), "hint mask")
            need(hm + 128 <= zp and W(mem, zp) == 4, "zp")
            for j in range(4):
                need(W(mem, zp + 32 + 32 * j) == zp + 2176 + 4096 * j, "z row pointer")
                packed(mem, zp + 2176 + 4096 * j, lambda k: q + 131072 - fld[256 * j + k])
            need(zp + 0x6540 <= cp, "c after z")
            packed(mem, cp, lambda k: int(c.coeffs[k]) % q)
            need(cp + 2080 <= F and F + 0x20000 + L < 2 ** 32, "bounds")
            stats["core2"] += 1
        if pc == 2887:
            wP, F = top[0], W(mem, 64)
            need(top[1:15] == [32, 2917, 948, top[4], top[5], 3019, 2420, 3025, 3031, so, 1697, 486, 504, top[14]], "fin stack")
            mP, pkS = top[4], top[5]
            trp, L = W(mem, pkS + 32), W(mem, top[4])
            need(W(mem, trp) == 64 and mem.r(trp + 32, 64) == tr, "fin tr")
            need(mem.r(mP + 32, L) == bytes([0, len(ctx)]) + ctx + msg, "fin mPrime")
            need(W(mem, wP) == 768 and mem.r(wP + 32, 768) == w1, "fin w1 = w1Encode(UseHint(h, w'))")
            need(96 <= trp and trp + 96 <= F and 96 <= mP and mP + 32 + L <= F and 96 <= wP and wP + 800 <= F
                 and F + 4096 + L < 2 ** 64, "fin bounds")
            stats["fin"] += 1

    open_tab = [None]
    res = run(cd, {PTR: b"\x00" + blob}, hook)
    need(res[0] == "ret" and res[1] == (int(want)).to_bytes(32, "big"), "answer")
    need(stats == {"tables": 1, "ntt": 5, "matvec": 4, "invTail": 4, "core2": 1, "fin": 1}, f"calls {stats}")
    return want


n = 0
for seed in range(3):
    for msg, ctx in ((b"We are ZKNox.", b""), (b"x" * 77, b"ctx"), (b"", bytes(range(255)))):
        for flip in (False, True):
            try:
                one(bytes([seed] * 48), msg, ctx, flip)
            except Fail as e:
                raise SystemExit(f"l21c_kernels: FAIL (seed {seed}, |m| {len(msg)}, |ctx| {len(ctx)}, flip {flip}): {e}")
            n += 1
print(f"l21c_kernels: {n} runs, KernelSpecs pre/post (4 kernels, 14 calls per run), Core2In at 3984 and FinState "
      f"at 2887 hold")
