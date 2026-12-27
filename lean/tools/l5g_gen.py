#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Generate L5g/Fwd87Data.lean and L5g/Dec87Data.lean: the bytes of the
runtime of DFQ87X2 that the L5g proofs of the forward kernel read, and the
data of its response decoder.

Run from bench/key-specific (KSROOT). The runtime is located in
artifacts/DFQ87X2.bin by its first bytes (PUSH32 of the zero immutable,
ADDRESS, EQ) and cross-checked against the tail glue that tools/l5d_gen.py
locates (glueB87 at G0_87 = 15507). Fwd87Data holds:
  head87   runtime [33, 39): ADDRESS EQ PUSH2 989 JUMPI;
  sel87    runtime [989, 1009): the test of the selector 0xface6501;
  kern87A  runtime [1009, 4831): JUMPDEST, the entry test (644 bytes), the
           response decoder and the JUMPDEST of the NTT body;
  kern87B  runtime [11002, 15507): the RETURN of the body, the rejection,
           the route, the draw, the lift and the hint decoder.
Between them, runtime [4831, 11002) is the NTT body bodyB of DFQ65X2
(Fwd/BodyData.lean), checked here against fast/forward.hex, and the lift at
12175 is liftB.

The response decoder of DFQ87X2 (runtime [1019, 4826)) is the one of the
65 kernel (fast/forward.hex [9, 3816), Dec/Data.lean) with four constants
changed: the second and third constants (the range check of the 21 blocks)
and AL, BL in the last block (beta = 120 instead of 196). The script checks
that every other instruction is equal, simulates the decoder on random
calldata (flags zero iff every field lies in [121, 2^20 - 121]) and writes
dec87B, the constants and the instructions dec87C and dec87P21. Nothing
here is trusted: Lean checks the instructions against the bytes (decide)
and every lemma. With --check, compare instead of writing.
"""
import importlib.util, random, sys
from pathlib import Path

ROOT = Path.cwd()
FORMAL = Path(__file__).resolve().parents[1]
KB, BODY, BEND, TAIL = 1009, 4831, 11002, 15507
Q = 8380417
W = 2**256


def load(name):
    spec = importlib.util.spec_from_file_location(name, FORMAL / f"tools/{name}.py")
    m = importlib.util.module_from_spec(spec)
    spec.loader.exec_module(m)
    return m


def runtime():
    cr = bytes.fromhex((ROOT / "artifacts/DFQ87X2.bin").read_text().strip())
    pat = bytes([0x7F]) + bytes(32) + bytes([0x30, 0x14])
    pos = cr.find(pat)
    assert pos > 0 and cr.find(pat, pos + 1) < 0
    rt = cr[pos:]
    assert rt[33:39] == bytes([0x30, 0x14, 0x61, 989 >> 8, 989 & 255, 0x57])
    _, glue, G0, INV, _ = load("l5d_gen").runtime_parts()
    assert G0 == TAIL and rt[G0:INV] == bytes(glue), "tail glue of L5d"
    fw = bytes.fromhex((ROOT / "fast/forward.hex").read_text().strip())
    assert rt[BODY:BEND] == fw[3821:9992], "NTT body"
    assert rt[12175:12510] == fw[10966:11301], "lift"
    return rt, fw


def ops(b, a, z):
    i, out = a, []
    while i < z:
        o = b[i]
        n = o - 0x5F if 0x5F <= o <= 0x7F else 0
        out.append((i, o, int.from_bytes(b[i + 1:i + 1 + n], "big"), n))
        i += 1 + n
    assert i == z
    return out


NAMES = {0x01: "add", 0x02: "mul", 0x03: "sub", 0x09: "mulmod", 0x16: "and", 0x17: "or", 0x18: "xor",
         0x1B: "shl", 0x1C: "shr", 0x35: "cdl", 0x52: "mstore"}


def lean(o, v, n):
    if 0x5F <= o <= 0x7F:
        return f".push {n} {v}"
    if 0x80 <= o <= 0x8F:
        return f".dup {o - 0x7F}"
    if 0x90 <= o <= 0x9F:
        return f".swap {o - 0x8F}"
    if o in (0x59, 0x36):
        return f".other {o}"
    return "." + NAMES[o]


def lean_bytes(name, data, size=1024):
    chunks = [data[i:i + size] for i in range(0, len(data), size)]
    out = [f"def {name}c{k} : List Nat := [" + ", ".join(map(str, ch)) + "]" for k, ch in enumerate(chunks)]
    out.append(f"def {name} : List Nat := " + " ++ ".join(f"{name}c{k}" for k in range(len(chunks))))
    return out


def cat(ws, g):
    x, sh = 0, 0
    for w, m in ws:
        x += g(w, m) << sh
        sh += w
    return x


def main():
    rt, fw = runtime()
    # kernel layout, offsets from kb = 1010 as in the 65 kernel (Dec/Call.lean)
    kb = KB + 1
    assert rt[KB] == 0x5B and rt[BODY - 1] == 0x5B and rt[BEND] == 0xF3
    assert rt[kb:kb + 9] == bytes([0x36, 0x61, 0x02, 0x84, 0x18, 0x61]) + (kb + 10002).to_bytes(2, "big") + bytes([0x57])
    assert rt[kb + 3816:kb + 3820] == bytes([0x61]) + (kb + 9993).to_bytes(2, "big") + bytes([0x57])
    assert rt[kb + 9993:kb + 10002] == bytes.fromhex("5b60015f5260205ff3")
    route = (bytes([0x5B, 0x36, 0x60, 115, 0x14, 0x61]) + (12514).to_bytes(2, "big") + bytes([0x57, 0x36, 0x60, 160, 0x14, 0x61])
             + (11041).to_bytes(2, "big") + bytes.fromhex("5761080060206020" + "3761") + (12174).to_bytes(2, "big") + bytes([0x56]))
    assert rt[11012:11041] == route
    assert rt[11041] == 0x5B and rt[12174] == 0x5B and rt[12514] == 0x5B
    assert rt[12510:12514] == bytes([0x61]) + (BODY - 1).to_bytes(2, "big") + bytes([0x56])

    # the response decoder against the 65 one
    A = ops(fw, 9, 3816)
    B = ops(rt, kb + 9, kb + 3816)
    assert len(A) == len(B)
    diff = [k for k in range(len(A)) if A[k][1:] != B[k][1:]]
    assert diff == [1, 2, len(A) - 9, len(A) - 6], diff
    for k in diff:
        assert A[k][1] == B[k][1] == 0x5F + A[k][3] or (A[k][1], A[k][3]) != (B[k][1], B[k][3])
    C = [v for _, _, v, _ in B[:15]]
    shStd = [(20, 2**19), (24, 2**19), (20, 2**19)] * 4
    M64 = 2**19 + 2**39 + 2**63
    shL = [(64, M64)] * 4
    A87 = cat(shStd, lambda w, m: 2**w - 122) + 1
    B87 = cat(shStd, lambda w, m: 2**20 - 242)
    AL87 = cat(shL, lambda w, m: 2**w - 122) + 1
    BL87 = cat(shL, lambda w, m: 2**20 - 242)
    assert C[1] == A87 and C[2] == B87
    assert B[-9][2] == AL87 and B[-6][2] == BL87, (hex(B[-9][2]), hex(B[-6][2]))
    lastA = [lean(o, v, n) for _, o, v, n in A]
    lastB = [lean(o, v, n) for _, o, v, n in B]
    # blocks: as ks_dec_gen.py
    tx = lastB[15:]
    starts = [k for k in range(len(tx) - 3) if tx[k + 2] == ".cdl" and tx[k + 3] == ".dup 1" and tx[k + 1].startswith(".push")]
    assert len(starts) == 22
    p21 = tx[starts[21] + 1:len(tx) - 2]
    assert p21.count(".other 89") == 1
    q21 = [".push 32 2048" if x == ".other 89" else x for x in p21]  # MSIZE is 2048 there (Evm3.resolve)

    # simulation
    def run(cd):
        st, mem, msize = [], {}, 0

        def cdl(o):
            return int.from_bytes(bytes(cd[o + k] if o + k < len(cd) else 0 for k in range(32)), "big")
        for _, o, v, n in B:
            if 0x5F <= o <= 0x7F:
                st.append(v)
            elif 0x80 <= o <= 0x8F:
                st.append(st[-(o - 0x7F)])
            elif 0x90 <= o <= 0x9F:
                k = o - 0x8F
                st[-1], st[-1 - k] = st[-1 - k], st[-1]
            elif o == 0x35:
                st.append(cdl(st.pop()))
            elif o == 0x59:
                st.append(msize)
            elif o == 0x52:
                a, x = st.pop(), st.pop()
                mem[a] = x
                msize = max(msize, (a + 63) // 32 * 32)
            else:
                a, b = st.pop(), st.pop()
                if o == 0x09:
                    m = st.pop()
                    st.append(a * b % m if m else 0)
                else:
                    st.append({0x01: (a + b) % W, 0x02: a * b % W, 0x03: (a - b) % W, 0x16: a & b, 0x17: a | b,
                               0x18: a ^ b, 0x1C: b >> a if a < 256 else 0, 0x1B: (b << a) % W if a < 256 else 0}[o])
        return st, mem
    rng = random.Random(87)
    for trial in range(200):
        lo = rng.choice([0, 110, 121, 2**20 - 130])
        hi = rng.choice([2**20, 2**20 - 120, 2**20 - 110, 200])
        f = [rng.randrange(min(lo, hi - 1), hi) for _ in range(256)]
        x = sum(v << (20 * k) for k, v in enumerate(f))
        cd = [0xFA, 0xCE, 0x65, 0x01] + list(x.to_bytes(640, "little"))
        st, mem = run(cd)
        ok = all(121 <= v <= 2**20 - 121 for v in f)
        assert ((st[-1] & 0x8000008000080000800000800008000080000080000800008000008000080000) == 0) == ok, trial

    # Lean
    L = ["/- SPDX-License-Identifier: MIT",
         "   Generated by tools/l5g_gen.py from artifacts/DFQ87X2.bin. Do not edit. -/",
         "", "set_option autoImplicit false", "", "namespace MLDSA.KS.L5g", ""]
    L.append("/-- Runtime bytes [33, 39) of DFQ87X2. -/")
    L += lean_bytes("head87", list(rt[33:39]))
    L += ["", "/-- Runtime bytes [989, 1009) of DFQ87X2. -/"]
    L += lean_bytes("sel87", list(rt[989:KB]))
    L += ["", f"/-- Runtime bytes [{KB}, {BODY}) of DFQ87X2. -/"]
    L += lean_bytes("kern87A", list(rt[KB:BODY]))
    L += ["", f"/-- Runtime bytes [{BEND}, {TAIL}) of DFQ87X2. -/"]
    L += lean_bytes("kern87B", list(rt[BEND:TAIL]))
    L += ["", "end MLDSA.KS.L5g", ""]
    t1 = "\n".join(L)

    D = ["/- SPDX-License-Identifier: MIT",
         "   Generated by tools/l5g_gen.py from artifacts/DFQ87X2.bin: the response decoder of the forward",
         "   kernel of DFQ87X2, runtime bytes [1019, 4826). It is the decoder of the 65 kernel (Dec/Data.lean)",
         "   with the constants of the range check for beta = 120: the second and third constants and the",
         "   constants AL87, BL87 of the last block. Do not edit. -/",
         "import MLDSA.KS.Dec.Data", "", "set_option autoImplicit false", "",
         "namespace MLDSA.KS.L5g", "open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3 MLDSA.KS.Dec", ""]
    D += lean_bytes("dec87B", list(rt[kb + 9:kb + 3816]))
    D += ["", f"def A87 : Nat := {A87}", f"def B87 : Nat := {B87}", f"def AL87 : Nat := {AL87}", f"def BL87 : Nat := {BL87}", "",
          "def dec87C : List Op := [" + ", ".join(lastB[:15]) + "]", "",
          "def dec87P21 : List Op := [" + ", ".join(p21) + "]",
          "def dec87Q21 : List Op := [" + ", ".join(q21) + "]", "",
          "def dec87Ops : List Op := dec87C ++ (" + " ++ (".join(f"decP{b}" for b in range(21)) + " ++ (dec87P21 ++ decZ" + ")" * 22,
          ""]
    t2 = "\n".join(D + ["end MLDSA.KS.L5g", ""])
    outs = [(FORMAL / "L5g/Fwd87Data.lean", t1), (FORMAL / "L5g/Dec87Data.lean", t2)]
    if "--check" in sys.argv:
        ok = True
        for p, t in outs:
            m = p.read_text() == t
            ok &= m
            print(p.relative_to(FORMAL), ":", "match" if m else "DIFFERS")
        sys.exit(0 if ok else 1)
    for p, t in outs:
        p.parent.mkdir(exist_ok=True)
        p.write_text(t)
        print("wrote", p)


if __name__ == "__main__":
    main()
