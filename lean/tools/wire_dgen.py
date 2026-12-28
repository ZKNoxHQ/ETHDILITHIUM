#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L6c: the pieces of the derived polynomials of A (`derive` of `_expand`: SHAKE128 through the Keccak-f helper
and rejection sampling) and of the unpack23 call that completes them, and the prologue of `_expand` for a mask
with a clear bit (rho in the state template), on the pinned bytecode of the wire front end, in the style of
tools/wire_gen.py and tools/wire_vgen.py (whose machinery this script loads: the parts before their scenarios).

Run from the root of the Lake project. Writes

L6c/DCode.lean: the straight-line segments of these paths that Wire/Code.lean and Wire/VCode.lean do not hold.
L6c/DPaths.lean: one theorem per piece.

A piece runs from a pc to the first of a set of pcs (`stops`), on a stack of variables, the branches of its JUMPI
taken as on a concrete run of the bytecode (the helper is Keccak-f[1600] on the 800 bytes of a state, computed
here); the conditions are hypotheses of the piece. STATICCALL ends a piece (the composition applies `run_call`).

With --check, compare instead of writing.
"""
import copy
import hashlib
import random
import re
import sys
from pathlib import Path

ROOT = Path.cwd()
_src = (ROOT / "tools/wire_vgen.py").read_text()
_mark = "# ------------------------------------------------------------------ scenarios"
_head = _mark.join(_src.split(_mark)[:-1])
_g = {"__name__": "wire_vgen_head"}
exec(compile(_head, "tools/wire_vgen.py", "exec"), _g)
globals().update({k: v for k, v in _g.items() if not k.startswith("__")})

OLD_SEGS = set(int(m) for f in ("MLDSA/KS/Wire/Code.lean", "MLDSA/KS/Wire/VCode.lean")
               for m in re.findall(r"^def s(\d+) ", (ROOT / f).read_text(), re.M))

# ------------------------------------------------------------------ Keccak-f[1600] and SHAKE128
RC = [0x0000000000000001, 0x0000000000008082, 0x800000000000808A, 0x8000000080008000, 0x000000000000808B,
      0x0000000080000001, 0x8000000080008081, 0x8000000000008009, 0x000000000000008A, 0x0000000000000088,
      0x0000000080008009, 0x000000008000000A, 0x000000008000808B, 0x800000000000008B, 0x8000000000008089,
      0x8000000000008003, 0x8000000000008002, 0x8000000000000080, 0x000000000000800A, 0x800000008000000A,
      0x8000000080008081, 0x8000000000008080, 0x0000000080000001, 0x8000000080008008]
ROT = [[0, 36, 3, 41, 18], [1, 44, 10, 45, 2], [62, 6, 43, 15, 61], [28, 55, 25, 21, 56], [27, 20, 39, 8, 14]]
U64 = (1 << 64) - 1


def rol(x, n):
    return ((x << n) | (x >> (64 - n))) & U64 if n else x


def keccakf(A):
    A = list(A)
    for rc in RC:
        C = [A[x] ^ A[x + 5] ^ A[x + 10] ^ A[x + 15] ^ A[x + 20] for x in range(5)]
        D = [C[(x - 1) % 5] ^ rol(C[(x + 1) % 5], 1) for x in range(5)]
        A = [A[i] ^ D[i % 5] for i in range(25)]
        B = [0] * 25
        for x in range(5):
            for y in range(5):
                B[y + 5 * ((2 * x + 3 * y) % 5)] = rol(A[x + 5 * y], ROT[x][y])
        A = [B[i] ^ ((~B[(i % 5 + 1) % 5 + 5 * (i // 5)]) & B[(i % 5 + 2) % 5 + 5 * (i // 5)]) for i in range(25)]
        A[0] ^= rc
    return A


def _shake_check():
    seed = bytes(range(34))
    st = [0] * 25
    blk = bytearray(168)
    blk[:34] = seed
    blk[34] ^= 0x1F
    blk[167] ^= 0x80
    for i in range(21):
        st[i] ^= int.from_bytes(blk[8 * i:8 * i + 8], "little")
    out = b""
    for _ in range(2):
        st = keccakf(st)
        out += b"".join(st[i].to_bytes(8, "little") for i in range(21))
    assert out == hashlib.shake_128(seed).digest(336)


_shake_check()


class DConc(VConc):
    pass


class Stops:
    """A set of pcs at which a piece ends (compared with `==` by Piece.advance)."""

    def __init__(self, *pcs):
        self.pcs = set(pcs)

    def __eq__(self, pc):
        return pc in self.pcs

    def __hash__(self):
        return 0


class DCtx(Ctx):
    """wire_gen's Ctx, where a read of memory past stores at symbolic addresses that are disjoint from it on the
    concrete run reads through them, by hypotheses of the piece on the addresses (`hd<k>`)."""

    def read(self, mem, a, aval):
        t = Ctx.read(self, mem, a, aval)
        lhs = f"(wordAt {mem} {a})"
        if t != lhs or mem == "mem" or aval is None:
            return t
        steps = []
        for e in reversed(self.memlog):
            if e[0] != "st" or e[2] is None:
                return t
            _, at, av, _, _ = e
            if av + 32 <= aval:
                side, stmt = "inl", f"{at} + 32 ≤ {a}"
            elif aval + 32 <= av:
                side, stmt = "inr", f"{a} + 32 ≤ {at}"
            else:
                return t
            if closed(at) and closed(a):
                steps.append(f"rd_ne _ {at} _ {a} (by decide +kernel)")
                continue
            h = next((k for k, v in self.tf_used.items() if v == stmt), None)
            if h is None:
                h = f"hd{len(self.tf_used)}"
                self.tf_used[h] = stmt
            steps.append(f"rd_ne _ {at} _ {a} (Or.{side} {h})")
        rhs = f"(wordAt mem {a})"
        self.subs.append((lhs, rhs, f"by rw [{', '.join(steps)}]"))
        return rhs


class DPiece(VPiece):
    """A VPiece whose scout runs STATICCALL as the Keccak-f helper on the 800 bytes of the state."""

    def __init__(self, *args, **kw):
        VPiece.__init__(self, *args, **kw)
        self.ctx = DCtx(self.ctx.memfacts, self.ctx.tf)

    def emit(self):
        lines = [swo_expand(x) if x.startswith("  have e") else x for x in VPiece.emit(self)]
        if not self.end and "(swo " in self.stack_term(self.st):
            k = max(i for i, x in enumerate(lines) if x.startswith("  exact "))
            lines.insert(k, "  simp only [swo, ↓reduceIte, Bool.false_eq_true]")
        return lines

    def advance(self, stop, maxsteps=1000000):
        if not self.scout:
            return VPiece.advance(self, stop, maxsteps)
        first = True
        for _ in range(maxsteps):
            if self.pc == stop and not first:
                return
            first = False
            pc = self.pc
            if pc not in IMM and run[pc] == 0xFA:
                g, a, ao, an, ro, rn = [self.st.pop(0) for _ in range(6)]
                assert an[1] == 800 and rn[1] == 800
                lanes = [self.conc.mload(ao[1] + 32 * i) for i in range(25)]
                assert all(x < 1 << 64 for x in lanes)
                out = b"".join(x.to_bytes(32, "big") for x in keccakf(lanes))
                self.conc.mem[ro[1]:ro[1] + 800] = out
                self.conc.rds = 800
                self.st.insert(0, ("ok", 1))
                self.pc += 1
                continue
            VPiece.advance(self, _Any(pc))
            if self.end:
                return
        raise SystemExit(f"{self.name}: no stop")


def concrete(cd, capture=None):
    """A concrete run of the runtime on cd (the helper is Keccak-f): the list of pcs, and with `capture` = k the
    state (stack top first, memory, return data size) before the k-th instruction."""
    pc, st, mem, rds = 0, [], bytearray(1 << 18), 0
    M = 1 << 256

    def cdw(a):
        return int.from_bytes(bytes(cd[a + i] if a + i < len(cd) else 0 for i in range(32)), "big")

    def ml(a):
        return int.from_bytes(mem[a:a + 32], "big")
    trace, state = [], None
    while True:
        if capture is not None and len(trace) == capture:
            state = (list(reversed(st)), bytearray(mem), rds)
            return trace, state
        trace.append(pc)
        if pc in IMM:
            st.append(IMMS[IMM[pc]])
            pc += 33
            continue
        o = run[pc]
        if 0x60 <= o <= 0x7F:
            n = o - 0x5F
            st.append(int.from_bytes(run[pc + 1:pc + 1 + n], "big"))
            pc += 1 + n
            continue
        if o == 0x5F:
            st.append(0)
        elif 0x80 <= o <= 0x8F:
            st.append(st[-(o - 0x7F)])
        elif 0x90 <= o <= 0x9F:
            k = o - 0x8F
            st[-1], st[-1 - k] = st[-1 - k], st[-1]
        elif o in VAL:
            a, b = st.pop(), st.pop()
            st.append(VAL[o](a, b))
        elif o == 0x15:
            st.append(int(st.pop() == 0))
        elif o == 0x19:
            st.append(M - 1 - st.pop())
        elif o == 0x1A:
            i, x = st.pop(), st.pop()
            st.append((x >> (8 * (31 - i))) & 255 if i < 32 else 0)
        elif o == 0x34:
            st.append(0)
        elif o == 0x35:
            st.append(cdw(st.pop()))
        elif o == 0x36:
            st.append(len(cd))
        elif o == 0x37:
            d, off, n = st.pop(), st.pop(), st.pop()
            for i in range(n):
                mem[d + i] = cd[off + i] if off + i < len(cd) else 0
        elif o == 0x3D:
            st.append(rds)
        elif o == 0x50:
            st.pop()
        elif o == 0x51:
            st.append(ml(st.pop()))
        elif o == 0x52:
            a, v = st.pop(), st.pop()
            mem[a:a + 32] = v.to_bytes(32, "big")
        elif o == 0x5A:
            st.append(1 << 40)
        elif o == 0x5B:
            pass
        elif o == 0x56:
            pc = st.pop()
            continue
        elif o == 0x57:
            d, c = st.pop(), st.pop()
            if c:
                pc = d
                continue
        elif o == 0x5E:
            d, s_, n = st.pop(), st.pop(), st.pop()
            mem[d:d + n] = bytes(mem[s_:s_ + n])
        elif o == 0x20:
            st.pop(); st.pop()
            st.append(0x1234)
        elif o == 0xFA:
            g, a, ao, an, ro, rn = [st.pop() for _ in range(6)]
            lanes = [ml(ao + 32 * i) for i in range(25)]
            out = b"".join(x.to_bytes(32, "big") for x in keccakf(lanes))
            mem[ro:ro + 800] = out
            rds = 800
            st.append(1)
        elif o in (0xF3, 0xFD, 0x00):
            return trace, ("end", o)
        else:
            raise SystemExit(f"opcode {o:#x} at {pc}")
        pc += 1


TRACES = {}


def dabstract(name, cd, start, stops, doc, pred=None, keep=(), memdef=True, tf=None, memfacts=None, trim=True):
    """The piece from a visit of `start` to the first stop, on a stack of variables, at the first visit whose path
    (the pcs from `start` to the stop, the stop included) satisfies `pred`."""
    if cd not in TRACES:
        TRACES[cd] = concrete(cd)[0]
    tr = TRACES[cd]
    stops = set(stops)
    for t, pc in enumerate(tr):
        if pc != start:
            continue
        u = t + 1
        while u < len(tr) and tr[u] not in stops:
            u += 1
        path = tr[t:u + 1]
        if pred is None or pred(path, tr[u + 1:u + 2000]):
            break
    else:
        raise SystemExit(f"{name}: no visit of {start} with the path asked")
    _, (st, mem, rds) = concrete(cd, t)
    conc = DConc(cd, IMMS)
    conc.mem, conc.rds = mem, rds
    base_st = [(lit(v), v) for v in st]
    keep = set(keep)
    depth = 1 if trim else len(base_st)
    while True:
        c2 = copy.deepcopy(conc)
        stk = [(t_, v, i in keep) for i, (t_, v) in enumerate(base_st[:depth])]
        r = DPiece(name, start, stk, doc, c2, memfacts, tf)
        try:
            r.advance(Stops(*stops))
            r.memdef = memdef
            return r
        except JumpVar as e:
            idx = int(e.var[1:])
            pos = [i for i, (t_, v, k) in enumerate(stk) if not k]
            keep.add(pos[idx])
        except (TypeError, IndexError):
            # the piece reads below the `depth` entries of the stack
            assert depth < len(base_st), name
            depth += 1


class _Any:
    def __init__(self, pc):
        self.pc = pc

    def __eq__(self, x):
        return x != self.pc

    def __hash__(self):
        return 0


# ------------------------------------------------------------------ scenarios
LEVELS = {44: (4, 4, 0x40), 65: (6, 5, 0x80), 87: (8, 7, 0xC0)}
Q = 8380417


def rej_prefix(rho, col, row, blocks):
    stream = hashlib.shake_128(rho + bytes([col, row])).digest(168 * blocks)
    out = []
    for t in range(0, len(stream), 3):
        z = stream[t] | (stream[t + 1] << 8) | ((stream[t + 2] & 0x7F) << 16)
        if z < Q:
            out.append(z)
            if len(out) == 256:
                break
    return out


def pack23(cs):
    out = b""
    for g in range(0, len(cs), 8):
        out += sum(c << (23 * i) for i, c in enumerate(cs[g:g + 8])).to_bytes(23, "big")
    return out


def wire_key(lv, blocks, rnd, rho=None):
    """A wire key of mode 0: rho, tr and t1 random, polynomial f derived from blocks[f] blocks, or explicit."""
    k, l, b0 = LEVELS[lv]
    nA = k * l
    m = (nA + 7) // 8
    mask = sum(1 << f for f in range(nA) if f not in blocks)
    rho = rho or bytes(rnd.randrange(256) for _ in range(32))
    out = bytes([b0]) + mask.to_bytes(m, "big") + (rho if blocks else b"")
    out += bytes(rnd.randrange(256) for _ in range(64 + 736 * k))
    for f in range(nA):
        if f in blocks:
            pre = rej_prefix(rho, f % l, f // l, blocks[f])
            w = len(pre) // 8
            out += bytes([blocks[f]]) + bytes(rnd.randrange(256) for _ in range(23 * (32 - w)))
        else:
            out += bytes(rnd.randrange(256) for _ in range(736))
    return out


EXPAND, SETKEY, VERIFY = 0xf7c01dce, 0x218ebfa3, 0x024ad318
IMMS = {"v44": 0x4444, "v65": 0x6565, "v87": 0x8787, "h44": 0x1444, "h65": 0x1565, "h87": 0x1787}


def pad32(b):
    return b + b"\0" * ((-len(b)) % 32)


def abi_bytes_call(sel, key):
    return sel.to_bytes(4, "big") + (32).to_bytes(32, "big") + len(key).to_bytes(32, "big") + pad32(key)


_r = random.Random(11)
KEYD = wire_key(44, {f: b for f, b in zip(range(16), [5, 1, 2, 3, 4, 6, 7, 255, 5, 5, 5, 5, 5, 5, 5, 5])}, _r)
CDD = abi_bytes_call(EXPAND, KEYD)

RHO_END = bytes.fromhex("9afbe91d8989fa9c18042d776560fb8868507664a95fcfed0cb35a3e53b5ca53")
KEYD = wire_key(44, {f: b for f, b in zip(range(16), [5, 1, 2, 3, 255, 6, 7, 255, 5, 5, 5, 5, 5, 5, 5, 5])}, _r,
                rho=RHO_END)
CDD = abi_bytes_call(EXPAND, KEYD)


def jds(path):
    return [x for x in path if run[x] == 0x5B]


def nxt(after):
    """The next JUMPDEST after the stop."""
    return jds(after)[0]


DERIVE = [
    ("dEntry", 2714, [2742], None, "derive: the copy of the state template, lane 4 (column, row, domain), end, acc, s."),
    ("dCall", 2742, [2751], None, "derive: the top of the loop over the blocks, up to the call of the helper."),
    ("dPostFast", 2752, [3233, 2786], lambda p, a: p[-1] == 3233,
     "derive after the call of the helper (success, 800 bytes): no pending field and more than seven words free."),
    ("dPostSlow", 2752, [3233, 2786], lambda p, a: p[-1] == 2786,
     "derive after the call of the helper (success, 800 bytes): a pending field or at most seven words free."),
    ("dFastOk", 3233, [2786], lambda p, a: nxt(a) != 2853,
     "derive, the fast path: seven words, no field of the block above q; the block is done."),
    ("dFastRej", 3233, [2786], lambda p, a: nxt(a) == 2853,
     "derive, the fast path: seven words, some field of the block above q; the block is taken again by groups."),
    ("dNextBlock", 2786, [2742, 5676, 2853], lambda p, a: p[-1] == 2742,
     "derive: the end of a block, more blocks to take."),
    ("dLastBlock", 2786, [2742, 5676, 2853], lambda p, a: p[-1] == 5676,
     "derive: the end of the last block asked; return the end of the words filled."),
    ("dGroupOk", 2786, [2786, 2962, 5676], lambda p, a: 3076 in p and p[-1] == 2786,
     "derive: a group of eight fields below q, written with the pending fields; the polynomial is not complete."),
    ("dGroupOkEnd", 2786, [2786, 2962, 5676], lambda p, a: 3076 in p and p[-1] == 5676,
     "derive: a group of eight fields below q that completes the polynomial; return."),
    ("dGroupRej", 2786, [2786, 2962, 5676], lambda p, a: p[-1] == 2962,
     "derive: a group with a field above q: the loop over its fields."),
    ("dFieldRej", 2962, [2962, 2786, 5676], lambda p, a: 3010 not in p and p[-1] == 2962,
     "derive: a field above q is rejected."),
    ("dFieldAcc", 2962, [2962, 2786, 5676], lambda p, a: 3010 in p and 3038 not in p and p[-1] == 2962,
     "derive: a field below q is accepted into the pending word."),
    ("dFieldWord", 2962, [2962, 2786, 5676], lambda p, a: 3038 in p and p[-1] == 2962,
     "derive: a field below q completes the pending word, which is written; the polynomial is not complete."),
    ("dFieldEnd", 2962, [2962, 2786, 5676], lambda p, a: 3038 in p and p[-1] == 5676,
     "derive: a field below q completes the pending word and the polynomial; return."),
    ("dFieldExit", 2962, [2962, 2786, 5676], lambda p, a: p[-1] == 2786,
     "derive: the end of the loop over the fields of a group: the next group."),
]

ALOOP = [
    ("wADerive", 5511, [2714, 5511], lambda p, a: p[-1] == 2714,
     "The loop over A, a polynomial whose bit of the mask is clear: the length word, the count of blocks (nonzero), "
     "the call of derive with the seed bytes of the polynomial (column, row, SHAKE128 domain)."),
    ("wAUnpack", 5676, [1573], None,
     "The loop over A after derive: the call of unpack23 from the end of the words filled to the end of the "
     "polynomial, at the byte after the count."),
    ("wU8Exit", 1573, [1573, 1582], lambda p, a: p[-1] == 1582 and 6868 not in a[:a.index(5511)] if 5511 in a else False,
     "unpack23: the end of the loop of eight words (dst >= end - 224)."),
    ("wU1", 1582, [1582, 5511, 6868], lambda p, a: p[-1] == 1582,
     "unpack23: one turn of the loop of single words (dst < end)."),
    ("wU1Exit", 1582, [1582, 5511, 6868], lambda p, a: p[-1] == 5511,
     "unpack23: the end of the loop of single words (dst >= end), the return to the loop over A, the next f."),
]


def lev_tf(lv):
    k, l, _ = LEVELS[lv]
    BYTE0 = "(if 0 < 32 then (cdword E.toEnv.cd y0) / 256 ^ (31 - 0) % 256 else 0)"
    return [(lambda t, BYTE0=BYTE0: t.startswith(f"(wmul (wshr 6 {BYTE0})"), str({44: 1, 65: 2, 87: 3}[lv]), "hlev"),
            (lambda t, BYTE0=BYTE0: t == f"(wand {BYTE0} 63)", "0", "hmode")]


PIECES = []
for name, start, stops, pred, doc in DERIVE + ALOOP:
    PIECES.append(dabstract(name, CDD, start, stops, doc, pred))
for lv in LEVELS:
    k, l, _ = LEVELS[lv]
    key = wire_key(lv, {0: 5}, _r)
    PIECES.append(dabstract(f"wDerS{lv}", abi_bytes_call(EXPAND, key), 4625, [6868], f"_expand, ML-DSA-{lv}, mode 0, "
                            "a mask with a clear bit (rho in the state template), a key of any length that holds t1: "
                            "up to the loop over t1.", memdef=False, memfacts={64: (128, "hm64")}, tf=lev_tf(lv),
                            trim=False))

if __name__ == "__main__" and "--explore" in sys.argv:
    for p in PIECES[len(DERIVE):]:
        print("\n".join(p.emit()))
    sys.exit(0)

# ------------------------------------------------------------------ output
HDR = "attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword " \
      "writeMem readMem grow"
code = ["/- SPDX-License-Identifier: MIT",
        "   Generated by tools/wire_dgen.py from tests/wire/ZKNOX_mldsa_wire.bin-runtime. Do not edit.",
        "   The straight-line segments of derive, of the unpack23 call after it and of the prologue with rho that",
        "   Wire/Code.lean and Wire/VCode.lean do not hold. -/",
        "import MLDSA.KS.Wire.VCode", "", "set_option autoImplicit false", "", "namespace MLDSA.KS.Wire",
        "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3", "", HDR, ""]
for pc in sorted(SEG):
    if pc not in OLD_SEGS:
        code += [""] + seg_lean(pc)
code += ["end MLDSA.KS.Wire", ""]
OUT = {"L6c/DCode.lean": swo_expand("\n".join(code))}
for p in PIECES:
    OUT[f"L6c/DP/{p.name}.lean"] = "\n".join([
        "/- SPDX-License-Identifier: MIT",
        "   Generated by tools/wire_dgen.py from tests/wire/ZKNOX_mldsa_wire.bin-runtime. Do not edit.",
        f"   The piece `{p.name}` (see tools/wire_dgen.py). -/",
        "import L6c.DCode", "", "set_option autoImplicit false", "", "namespace MLDSA.KS.Wire",
        "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "", HDR, ""] + p.emit() +
        ["end MLDSA.KS.Wire", ""])
OUT["L6c/DPaths.lean"] = "\n".join(["/- SPDX-License-Identifier: MIT",
                                    "   Generated by tools/wire_dgen.py. Do not edit. The pieces of L6c/DP. -/"] +
                                   [f"import L6c.DP.{p.name}" for p in PIECES] + [""])
bad = 0
for rel, text in OUT.items():
    dst = ROOT / rel
    if "--check" in sys.argv:
        if not dst.exists() or dst.read_text() != text:
            print(f"{rel}: differs")
            bad = 1
    else:
        dst.parent.mkdir(parents=True, exist_ok=True)
        dst.write_text(text)
if "--check" in sys.argv:
    print("wire_dgen: " + ("DIFFERENT" if bad else "all files match"))
    sys.exit(bad)
print(f"wrote {len(OUT)} files: {len([p for p in SEG if p not in OLD_SEGS])} new segments, {len(PIECES)} pieces")
