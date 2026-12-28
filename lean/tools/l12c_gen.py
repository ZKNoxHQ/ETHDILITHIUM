#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L12c: the tail of the generic ML-DSA-65 matrix kernel (tests/generic/matrix65.hex = the Verity image
MLDSAVerity/generated-ref/matrix65.hex) split into its parts, as Lean programs.

Run from the root of the Lake project. Writes L12c/Tail65.lean (with --check: compares instead):
  * `mregs`: the six registers of the inverse stage (bytes [16161, 16342)): lift16, max, lift6, lo, hi, Qshift;
  * `blkT base K`: the template of the inverse octets 7..2 (327 bytes each, from 16342 on): the program of octet b
    is `blkT (24 + 256 b) (octK b)`, where `base` enters only the PUSH2 addresses and the `OctK` record the
    thirteen PUSH8 factors (the layer-5 root `r` and the twelve fused factors);
  * `blk1P`, `blk0P`: octets 1 and 0 (bytes [18304, 18625) and [18625, 18926)), which keep some outputs on the stack;
  * `mcols`: the eight columns (bytes [18926, 21668)); `mphase`: the phase tail (Verity phase.hex, to the end);
  * `mtail_split : mtail = mregs ++ blkT .. ++ … ++ mphase` (by `decide +kernel`).
The boundaries are those of pythonref/ntt_mont/gen_matrix65.py (`inverse_start`, the blocks, the columns,
`phase_end` = matrix65.map); this script checks the template against each octet and the factor roles (each
fused factor is matched to its role in the octet's dataflow, octets 1 and 0 included)."""
import sys
from pathlib import Path

ROOT = Path.cwd()
CODE = bytes.fromhex((ROOT / "tests/generic/matrix65.hex").read_text().strip())
MAP = tuple(map(int, (ROOT / "MLDSAVerity/generated-ref/matrix65.map").read_text().split()))
assert MAP == (16342, 21668), MAP
REGS, INV, B1, B0, COLS, PHASE = 16161, 16342, 18304, 18625, 18926, 21668
STRIDE = 327
NAMES = {0x01: "add", 0x02: "mul", 0x03: "sub", 0x06: "mod", 0x09: "mulmod", 0x16: "and", 0x17: "or", 0x18: "xor",
         0x1B: "shl", 0x1C: "shr", 0x35: "cdl", 0x51: "mload", 0x52: "mstore", 0x50: "pop", 0xF3: "ret"}
ROLES = ["r", "p0x", "p0y", "q0x", "q0y", "p2x", "p2y", "q2x", "q2y", "o6x", "o6y", "o2y", "o2x"]


def decode(a, b):
    ops, pc = [], a
    while pc < b:
        o = CODE[pc]
        if 0x5F <= o <= 0x7F:
            n = o - 0x5F
            ops.append((pc, "push", n, int.from_bytes(CODE[pc + 1:pc + 1 + n], "big")))
            pc += 1 + n
        else:
            ops.append((pc, o, None, None))
            pc += 1
    assert pc == b, (a, b, pc)
    return ops


def lean_op(op, sub=None):
    _, o, n, v = op
    if o == "push":
        if sub is not None:
            return f".push {n} {sub}"
        return f".push {n} {hex(v) if v > 9 else v}"
    if 0x80 <= o <= 0x8F:
        return f".dup {o - 0x7F}"
    if 0x90 <= o <= 0x9F:
        return f".swap {o - 0x8F}"
    if o in NAMES:
        return "." + NAMES[o]
    return f".other {o}"


def lean_list(lines, indent="  "):
    out, cur = [], indent + "["
    for i, l in enumerate(lines):
        piece = l + (", " if i + 1 < len(lines) else "]")
        if len(cur) + len(piece) > 118:
            out.append(cur.rstrip())
            cur = indent + " "
        cur += piece
    out.append(cur)
    return "\n".join(out)


# ---- symbolic dataflow, to match the factor roles
def symrun(ops, nstack):
    st = [("reg", i) for i in range(nstack)]
    nodes, stores = [], []
    def mk(e):
        nodes.append(e)
        return ("n", len(nodes) - 1)
    for _, o, n, v in ops:
        if o == "push":
            st.append(("c", v)); continue
        if 0x80 <= o <= 0x8F:
            st.append(st[-(o - 0x7F)]); continue
        if 0x90 <= o <= 0x9F:
            k = o - 0x8F; st[-1], st[-1 - k] = st[-1 - k], st[-1]; continue
        if o == 0x50:
            st.pop(); continue
        if o == 0x51:
            a = st.pop(); st.append(mk(("mload", a))); continue
        if o == 0x52:
            a = st.pop(); x = st.pop(); stores.append((a, x)); continue
        if o == 0x09:
            a = st.pop(); b = st.pop(); c = st.pop(); st.append(mk(("mulmod", a, b, c))); continue
        if o in (0x01, 0x02, 0x03, 0x16):
            a = st.pop(); b = st.pop(); st.append(mk((NAMES[o], a, b))); continue
        raise ValueError(hex(o))
    return st, stores, nodes


def canon(e, nodes, base, coef):
    """A normal form (commutative ops sorted) with coefficients replaced through `coef` (value -> name)."""
    if e[0] == "n":
        n = nodes[e[1]]
        if n[0] == "mload":
            off = n[1][1] - base
            return ("x%d" % (off // 64)) if off % 64 == 0 else ("y%d" % (off // 64))
        args = [canon(a, nodes, base, coef) for a in n[1:]]
        if n[0] in ("add", "mul", "and"):
            args = sorted(args, key=repr)
        if n[0] == "mulmod":
            args = sorted(args[:2], key=repr) + args[2:]
        return (n[0],) + tuple(args)
    if e[0] == "c":
        return coef.get(e[1], hex(e[1]))
    return "reg"


def outputs(ops, nstack, base):
    st, stores, nodes = symrun(ops, nstack)
    return st, stores, nodes


def factors(ops):
    return [v for _, o, n, v in ops if o == "push" and n == 8]


def role_map(ops, base, nstack, ref):
    """Bind each PUSH8 value of an octet to a role by matching its dataflow against the reference octet."""
    st, stores, nodes = symrun(ops, nstack)
    vals = factors(ops)
    import itertools
    # Try the code order of the reference first, then match per output (roles are unique values per octet).
    outs = {}
    for a, x in stores:
        outs[a[1] - base] = canon(x, nodes, base, {})
    for i, e in enumerate(st):
        if e[0] == "n":
            outs[("stack", i)] = canon(e, nodes, base, {})
    return outs, vals


def lean_text():
    out = []
    w = out.append
    regs = decode(REGS, INV)
    blocks = {b: decode(INV + (7 - b) * STRIDE, INV + (8 - b) * STRIDE) for b in range(2, 8)}
    assert INV + 6 * STRIDE == B1
    b1, b0, cols, phase = decode(B1, B0), decode(B0, COLS), decode(COLS, PHASE), decode(PHASE, len(CODE))
    # template: octet 7, with base = 1816
    def tmpl_line(op, base, fields):
        _, o, n, v = op
        if o == "push" and n == 2 and base <= v < base + 256:
            return lean_op(op, "base" if v == base else f"(base + {v - base})")
        if o == "push" and n == 8:
            return lean_op(op, f"K.{fields.pop(0)}")
        return lean_op(op)
    def tmpl(ops, base):
        fields = list(ROLES)
        res = [tmpl_line(op, base, fields) for op in ops]
        assert not fields
        return res
    T = tmpl(blocks[7], 1816)
    Ks = {}
    for b in range(2, 8):
        base = 24 + 256 * b
        f = factors(blocks[b])
        assert len(f) == 13
        Ks[b] = dict(zip(ROLES, f))
        # the octet is the template at its base, with its factors in the code order of the roles
        assert tmpl(blocks[b], base) == T
    # the roles of the reference octet 7 by dataflow, and those of octets 1 and 0
    ref_coef = {v: k for k, v in Ks[7].items()}
    st7, so7, n7 = symrun(blocks[7], 13)
    ref = {a[1] - 1816: canon(x, n7, 1816, ref_coef) for a, x in so7}
    def match(ops, base, nst):
        st, so, nd = symrun(ops, nst)
        outs = [canon(x, nd, base, {}) for a, x in so] + [canon(e, nd, base, {}) for e in st if e[0] == "n"]
        vals = factors(ops)
        for perm_try in [ROLES]:
            pass
        # bind roles: search an assignment value->role making every output equal to a reference output
        import itertools
        refs = list(ref.values())
        best = None
        for perm in [vals]:
            pass
        # greedy: the code order of the factors is the same in all octets except possibly the root position
        for root_pos in range(len(vals)):
            rest = vals[:root_pos] + vals[root_pos + 1:]
            for order in (rest,):
                coef = {vals[root_pos]: "r"}
                coef.update({v: r for v, r in zip(order, ROLES[1:])})
                outs = [canon(x, nd, base, coef) for a, x in so] + [canon(e, nd, base, coef) for e in st if e[0] == "n"]
                if all(o in refs for o in outs) and len(set(map(repr, outs))) == len(outs):
                    return {r: v for v, r in coef.items()}, so, st, nd
        raise ValueError("no role assignment")
    K1, so1, st1, nd1 = match(b1, 280, 13)
    K0, so0, st0, nd0 = match(b0, 24, 13)
    Ks[1], Ks[0] = K1, K0
    for b in range(8):
        assert sorted(Ks[b]) == sorted(ROLES)
    w("/- SPDX-License-Identifier: MIT")
    w("   Generated by tools/l12c_gen.py from tests/generic/matrix65.hex (= MLDSAVerity/generated-ref/matrix65.hex). Do not edit.")
    w("   The tail of the matrix kernel (`L12.mtail`) split into the registers of the inverse stage, the eight inverse")
    w("   octets (7..2: one template `blkT`), the eight columns and the phase tail. -/")
    w("import L12.MatrixData65")
    w("set_option autoImplicit false")
    w("")
    w("namespace L12c")
    w("open MLDSA.KS.Evm L12")
    w("")
    w("/-- The thirteen 64-bit factors of an inverse octet: the root `r` of its last layer and the fused factors of the")
    w("    pairs (p0, q0: d0 and d1; p2, q2: d2 and d3; o6, o2: e0 and e1; x: first operand, y: second). -/")
    w("structure OctK where")
    w("  (" + " ".join(ROLES) + " : Nat)")
    w("")
    w("/-- The registers of the inverse stage: lift16, max, lift6, lo, hi, Qshift (bytes [16161, 16342)). -/")
    w("def mregs : List Op :=")
    w(lean_list([lean_op(op) for op in regs]))
    w("")
    w("/-- **The template of the inverse octets 7..2** (327 bytes): octet b is `blkT (24 + 256 * b) (octK b)`. -/")
    w("def blkT (base : Nat) (K : OctK) : List Op :=")
    w(lean_list(T))
    w("")
    for b in range(7, -1, -1):
        k = Ks[b]
        w(f"def octK{b} : OctK := ⟨" + ", ".join(hex(k[r]) for r in ROLES) + "⟩")
    w("")
    w("/-- Octet 1 (bytes [18304, 18625)): outputs 0, 2 and 4 stay on the stack. -/")
    w("def blk1P : List Op :=")
    w(lean_list([lean_op(op) for op in b1]))
    w("")
    w("/-- Octet 0 (bytes [18625, 18926)): all eight outputs stay on the stack. -/")
    w("def blk0P : List Op :=")
    w(lean_list([lean_op(op) for op in b0]))
    w("")
    w("/-- The eight columns (bytes [18926, 21668)). -/")
    w("def mcols : List Op :=")
    w(lean_list([lean_op(op) for op in cols]))
    w("")
    w("/-- The phase tail (Verity phase.hex, bytes [21668, 21796)). -/")
    w("def mphase : List Op :=")
    w(lean_list([lean_op(op) for op in phase]))
    w("")
    w("theorem mtail_split : mtail = mregs ++ blkT 1816 octK7 ++ blkT 1560 octK6 ++ blkT 1304 octK5 ++ blkT 1048 octK4 ++")
    w("    blkT 792 octK3 ++ blkT 536 octK2 ++ blk1P ++ blk0P ++ mcols ++ mphase := by decide +kernel")
    w("")
    w("end L12c")
    return "\n".join(out) + "\n", Ks


if __name__ == "__main__":
    text, Ks = lean_text()
    dst = ROOT / "L12c/Tail65.lean"
    if "--check" in sys.argv:
        assert dst.read_text() == text, "L12c/Tail65.lean differs from the generator"
        print("l12c_gen: L12c/Tail65.lean up to date")
    else:
        dst.write_text(text)
        print("l12c_gen: wrote", dst, len(text))
