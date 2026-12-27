#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""Generate L5d/Inv87Data.lean and L5d/SymData.lean: the ML-DSA-87 inverse
kernel of DFQ87X2 (levels/generated/engine87.hex, inlined by
tail/kernels.py::inverse_inline(87, rows)) and the data of the symbolic
equivalence of its transform with the one of the 65 kernel (fast/inverse.hex).

Run from bench/key-specific. With --check, compare instead of writing.

Inv87Data:
  hdr87      the first 15 instructions (seven PUSH0, the constants, two NOT)
  trs87_k    the transform, cut in chunks (up to the PUSH32 that starts the tail)
  tail87     UseHint and the w1 packing, PUSH1 128 PUSH0 RETURN included
  inlB87     the inlined kernel in DFQ87X2, without PUSH2 2104 MLOAD JUMP
  glueB87    the tail glue of DFQ87X2, runtime bytes [G0, INV)
SymData:
  symT       the nodes of the 65 transform (preOps ++ colOpsAll), in order
  cert87     for each node of the 87 transform, its index in symT
  fin65, fin87  the final symbolic states
Nothing here is trusted: Lean checks the bytes (decide), the symbolic runs
(decide) and their soundness; this script checks the bytes against
artifacts/DFQ87X2.bin.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
sys.path.insert(0, str(ROOT / "tail"))
from asm import ops  # noqa: E402
import layout, tailgen, kernels  # noqa: E402

FORMAL = Path(__file__).resolve().parents[1]
CUT65, CUT87, HDR = 5507, 4223, 15
M = (1 << 256) - 1


def lop(op, v):
    if 0x5F <= op <= 0x7F:
        return f".push {op - 0x5F} {v}"
    if 0x80 <= op <= 0x8F:
        return f".dup {op - 0x7F}"
    if 0x90 <= op <= 0x9F:
        return f".swap {op - 0x8F}"
    if op == 0x19:
        return ".other 25"
    return {0x51: ".mload", 0x52: ".mstore", 0x16: ".and", 0x18: ".xor", 0x01: ".add", 0x02: ".mul",
            0x03: ".sub", 0x1C: ".shr", 0x1B: ".shl", 0x35: ".cdl", 0xF3: ".ret", 0x17: ".or", 0x09: ".mulmod",
            0x50: ".pop"}[op]


def oplist(L):
    items = [lop(op, v) for _, op, v, _ in L]
    lines, cur = [], []
    for it in items:
        cur.append(it)
        if len(cur) == 8:
            lines.append(", ".join(cur)); cur = []
    if cur:
        lines.append(", ".join(cur))
    return "[" + ",\n   ".join(lines) + "]"


# Symbolic execution, as L5d/Sym.lean (sstep).
ARITH = {0x01: 1, 0x02: 2, 0x03: 3, 0x09: 9, 0x16: 0x16, 0x17: 0x17, 0x18: 0x18, 0x1B: 0x1B, 0x1C: 0x1C}
COMM = {1, 2, 0x16, 0x17, 0x18, 9}


def opF(o, a, b, c):
    if o == 1: return (a + b) & M
    if o == 2: return (a * b) & M
    if o == 3: return (a - b) & M
    if o == 9: return 0 if c == 0 else a * b % c
    if o == 0x16: return a & b
    if o == 0x17: return a | b
    if o == 0x18: return a ^ b
    if o == 0x1B: return (b << a) & M if a < 256 else 0
    if o == 0x1C: return b >> a if a < 256 else 0
    return 0


CHUNK = 700


def srun(L, T, index, stk, snaps=None):
    """index: node -> position in T (None: append to T). Returns (stk, mem, cert).
    snaps: filled with (stk, mem, len(cert)) before every CHUNK-th instruction."""
    mem = []
    out = []
    for k, (pc, op, v, n) in enumerate(L):
        if snaps is not None and k % CHUNK == 0:
            snaps.append((stk, mem, len(out)))
        if 0x5F <= op <= 0x7F:
            stk = [("c", v)] + stk
        elif 0x80 <= op <= 0x8F:
            stk = [stk[op - 0x80]] + stk
        elif 0x90 <= op <= 0x9F:
            k = op - 0x8F
            stk = [stk[k]] + stk[1:k] + [stk[0]] + stk[k + 1:]
        elif op == 0x50:
            stk = stk[1:]
        elif op == 0x35:
            assert stk[0][0] == "c"
            stk = [("d", stk[0][1])] + stk[1:]
        elif op == 0x51:
            a = stk[0]; assert a[0] == "c" and a[1] % 32 == 24
            v2 = [e for e in mem if e[0] == a[1]][0][1]
            stk = [v2] + stk[1:]
        elif op == 0x52:
            a = stk[0]; assert a[0] == "c" and a[1] % 32 == 24
            mem = [(a[1], stk[1])] + [e for e in mem if e[0] != a[1]]
            stk = stk[2:]
        elif op in ARITH:
            o = ARITH[op]
            k = 3 if o == 9 else 2
            args = stk[:k] + ([("c", 0)] if k == 2 else [])
            stk = stk[k:]
            if all(x[0] == "c" for x in args):
                r = ("c", opF(o, *[x[1] for x in args]))
            else:
                nd = (o, args[0], args[1], args[2])
                if index is None:
                    T.append(nd); i = len(T) - 1
                else:
                    sw = (o, args[1], args[0], args[2])
                    i = index.get(nd, index.get(sw) if o in COMM else None)
                    assert i is not None, ("node not in the 65 table", nd)
                out.append(i)
                r = ("n", i)
            stk = [r] + stk
        else:
            raise ValueError(hex(op))
    if snaps is not None:
        snaps.append((stk, mem, len(out)))
    return stk, mem, out


def sv(x):
    return {"c": ".c", "n": ".n", "d": ".d"}[x[0]] + f" {x[1]}"


def svlist(L):
    return "[" + ", ".join(sv(x) for x in L) + "]"


def runtime_parts():
    l = layout.layout(87, "X", key="slabs")
    zs, row0 = l["ZS"], l["slabs"]["row0"]
    code = kernels.inverse_inline(87, lambda n: zs + row0[n])
    tailret = b"\x61" + (2104).to_bytes(2, "big") + bytes([0x51, 0x56])
    assert code.endswith(tailret)
    cr = bytes.fromhex((ROOT / "artifacts/DFQ87X2.bin").read_text().strip())
    pos = cr.find(bytes([0x5B]) + code)
    assert pos > 0 and cr.find(bytes([0x5B]) + code, pos + 1) < 0
    a = tailgen.tail(l)
    inv = a.labels(0)["inverse"]
    found = []
    for G0 in range(0, len(cr)):
        if a.bytes(G0) == cr[pos - inv: pos - inv + len(a.bytes(G0))]:
            found.append(G0)
    assert len(found) == 1, found
    G0 = found[0]
    glue = cr[pos - inv: pos]
    return list(code[:-len(tailret)]), list(glue), G0, G0 + inv, l


def lean_bytes(name, data, size=1024):
    chunks = [data[i:i + size] for i in range(0, len(data), size)]
    out = [f"def {name}c{k} : List Nat := [" + ", ".join(map(str, ch)) + "]" for k, ch in enumerate(chunks)]
    out.append(f"def {name} : List Nat := " + " ++ ".join(f"{name}c{k}" for k in range(len(chunks))))
    return out


def main():
    c65 = kernels.committed_inverse(65)
    c87 = kernels.committed_inverse(87)
    L65 = [x for x in ops(c65) if x[0] < CUT65]
    L87 = list(ops(c87))
    assert L65 and [x for x in ops(c65)][len(L65)][1] == 0x7F
    hdr = L87[:HDR]
    assert sum(1 for x in hdr if x[1] == 0x19) == 2 and all(x[1] != 0x19 for x in L87[HDR:])
    trs = [x for x in L87[HDR:] if x[0] < CUT87]
    tail = [x for x in L87 if x[0] >= CUT87]
    assert tail[0][1] == 0x7F and [x[1] for x in tail[-3:]] == [0x60, 0x5F, 0xF3]
    # header stack, top first
    hstk = []
    for pc, op, v, n in hdr:
        if 0x5F <= op <= 0x7F:
            hstk = [v] + hstk
        elif 0x80 <= op <= 0x8F:
            hstk = [hstk[op - 0x80]] + hstk
        elif op == 0x19:
            hstk = [M - hstk[0]] + hstk[1:]
        else:
            raise ValueError
    T = []
    snap65, snap87 = [], []
    s65, m65, cert65 = srun(L65, T, None, [], snap65)
    assert len(set(T)) == len(T)
    index = {nd: i for i, nd in enumerate(T)}
    s87, m87, cert87 = srun(trs, T, index, [("c", v) for v in hstk], snap87)
    # the 64 column words: same symbols in the 87 memory as in the 65 state
    for j in range(8):
        for c in range(8):
            a = 24 + 256 * j + 32 * c
            want = {(2, 3): s65[0], (2, 5): s65[1]}.get((c, j)) or [e for e in m65 if e[0] == a][0][1]
            got = [e for e in m87 if e[0] == a][0][1]
            assert want == got, (c, j)
    inl, glue, G0, INV, l = runtime_parts()

    d = ["/- SPDX-License-Identifier: MIT",
         "   Generated by tools/l5d_gen.py from levels/generated/engine87.hex and artifacts/DFQ87X2.bin.",
         "   Do not edit. -/",
         "import MLDSA.KS.Evm", "", "set_option autoImplicit false", "",
         "namespace MLDSA.KS.L5d", "open MLDSA.KS.Evm", ""]
    d.append(f"/-- The first {HDR} instructions of the 87 kernel: the register constants, two of them by NOT. -/")
    d.append(f"def hdr87 : List Op :=\n  {oplist(hdr)}")
    d.append("")
    names = []
    for k in range(0, len(trs), 400):
        nm = f"trs87_{k // 400}"
        names.append(nm)
        d.append(f"def {nm} : List Op :=\n  {oplist(trs[k:k + 400])}")
        d.append("")
    d.append("/-- The transform of the 87 kernel (after the header, up to the tail). -/")
    d.append("def trs87 : List Op := " + " ++ ".join(names))
    d.append("")
    d.append("/-- UseHint and the w1 packing of the 87 kernel, with its PUSH1 128 PUSH0 RETURN. -/")
    d.append(f"def tail87 : List Op :=\n  {oplist(tail)}")
    d.append("")
    d.append("/-- The bytes of tail/kernels.py::inverse_inline(87, rows) in DFQ87X2, without PUSH2 2104 MLOAD JUMP. -/")
    d += lean_bytes("inlB87", inl)
    d.append("")
    d.append(f"/-- The tail glue of DFQ87X2, runtime bytes [{G0}, {INV}). -/")
    d += lean_bytes("glueB87", glue)
    d.append("")
    d.append("/-- Offsets from ZS of the 64 row-0 words in DFQ87X2 (layout.slab_shape(87, 'X')['row0']). -/")
    d.append("def rowOff87 : List Nat := [" + ", ".join(map(str, l["slabs"]["row0"])) + "]")
    d.append(f"def ZS87 : Nat := {l['ZS']}")
    d.append(f"def G0_87 : Nat := {G0}")
    d.append(f"def INV87 : Nat := {INV}")
    d += ["", "end MLDSA.KS.L5d", ""]

    s = ["/- SPDX-License-Identifier: MIT",
         "   Generated by tools/l5d_gen.py: the nodes of the 65 transform, the certificate of the 87",
         "   transform and the final symbolic states. Do not edit. -/",
         "import L5d.Sym", "", "set_option autoImplicit false", "",
         "namespace MLDSA.KS.L5d", ""]
    chunks = []
    for k in range(0, len(T), 200):
        nm = f"symT_{k // 200}"
        chunks.append(nm)
        s.append(f"def {nm} : List Nd := [" + ",\n  ".join(
            f"⟨{o}, {sv(a)}, {sv(b)}, {sv(c)}⟩" for o, a, b, c in T[k:k + 200]) + "]")
        s.append("")
    s.append("def symT : List Nd := " + " ++ ".join(chunks))
    s.append("")
    def ss(st, m):
        return "⟨" + svlist(st) + ",\n  [" + ", ".join(f"({a}, {sv(v)})" for a, v in m) + "]⟩"
    s.append(f"def chunk : Nat := {CHUNK}")
    s.append("")
    for name, snaps, cert in (("65", snap65, cert65), ("87", snap87, cert87)):
        s.append(f"/-- Symbolic states of the {name} run before every {CHUNK}-th instruction, and at the end. -/")
        s.append(f"def snap{name} : List SS := [" + ",\n ".join(ss(st, m) for st, m, _ in snaps) + "]")
        s.append("")
        s.append(f"/-- Certificates of the {name} run, chunk by chunk. -/")
        s.append(f"def cert{name} : List (List Nat) := [" + ",\n ".join(
            "[" + ", ".join(map(str, cert[snaps[k][2]:snaps[k + 1][2]])) + "]" for k in range(len(snaps) - 1)) + "]")
        s.append("")
    s.append(f"def hdrStk87 : List Nat := [" + ", ".join(map(str, hstk)) + "]")
    s.append("")
    s.append("def fin65 : SS := " + ss(s65, m65))
    s.append("")
    s.append("def fin87 : SS := " + ss(s87, m87))
    s += ["", "end MLDSA.KS.L5d", ""]

    outs = {FORMAL / "L5d/Inv87Data.lean": "\n".join(d), FORMAL / "L5d/SymData.lean": "\n".join(s)}
    if "--check" in sys.argv:
        ok = all(p.read_text() == t for p, t in outs.items())
        for p, t in outs.items():
            print(p.name, "match" if p.read_text() == t else "DIFFERS")
        sys.exit(0 if ok else 1)
    for p, t in outs.items():
        p.write_text(t)
    print("wrote", len(T), "nodes,", len(cert87), "87 nodes,", len(inl), "kernel bytes,", len(glue), "glue bytes, G0", G0, "INV", INV,
          "stack87", len(s87))


if __name__ == "__main__":
    main()
