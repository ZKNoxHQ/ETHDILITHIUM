#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L22f: the legacy verifier ZKNOX_dilithium_sstore2 (ZKNoxHQ main c80754f, src/legacy/ZKNOX_dilithium_sstore2.sol)
on its pinned runtime tests/legacy/ZKNOX_dilithium_sstore2.bin-runtime (solc 0.8.30, foundry.toml settings,
tools/l22f_pin.sh).

Run from the root of the Lake project. Reuses the segment machinery of tools/wire_gen.py (L6) with the changes of
tools/l20f_gen.py (EXTCODESIZE / CREATE end the segments, EXTCODECOPY in the segments, term facts on CALLDATALOAD),
and one more: term facts also apply to MLOAD (`wordAt mem 64 = P`, the free pointer at the start of a piece).
Writes

L22f/Image.lean: the runtime as one number (`legByte pc` is byte pc; no immutables), its JUMPDEST instructions
  (`legJD`) with the proof that the decoding from pc 0 meets each of them (four chunks), the 26-byte constructor.
L22f/Jd.lean: the same JUMPDEST list through L3c's `chainG` (L15's world), four chunks.
L22f/Code.lean: the straight-line segments of the pieces below.
L22f/Paths.lean: the pieces:
  eShort, eSel: short calldata, unknown selector;
  e3Len, e3Pk: verify(bytes,bytes32,bytes) with |sig| != 2420, or |sig| = 2420 and |pk| != 20 (return 0xffffffff);
  e4A0..e4A3, e4Len, e4Pk: verify(bytes,bytes,bytes,bytes) (arguments copied to memory) between the four calls of
    the ABI decoder `abi_decode_bytes_memory` (pc 577), then from its last return (792) to the REVERT of the
    signature-length and key-length requires;
  dec: the decoder from 577 to its return JUMP at 606, for any memory whose free pointer is P;
  kSet0, kSet1: setKey(bytes) with the canonical head and a 22400-byte argument, up to CREATE and after it.

With --check, compare instead of writing.
"""
import sys
import random
from pathlib import Path

ROOT = Path.cwd()
RT = bytes.fromhex((ROOT / "tests/legacy/ZKNOX_dilithium_sstore2.bin-runtime").read_text().strip())

src = (ROOT / "tools/wire_gen.py").read_text().split("# ------------------------------------------------------------------ scenarios")[0]


def sub(old, new, count=1):
    global src
    assert src.count(old) == count, (old, src.count(old))
    src = src.replace(old, new)


sub('RUNTIME = bytes.fromhex((ROOT / "tests/wire/ZKNOX_mldsa_wire.bin-runtime").read_text().strip())', "RUNTIME = RT0")
sub('''IMM = {566: "v44", 4659: "v44", 456: "v65", 4716: "v65", 164: "v87", 4776: "v87",
       4845: "h44", 4902: "h65", 4962: "h87"}''', 'IMM = {}')
sub('''IMMLT = {"v44": "C.lt256.1", "v65": "C.lt256.2.1", "v87": "C.lt256.2.2.1", "h44": "C.lt256.2.2.2.1",
         "h65": "C.lt256.2.2.2.2.1", "h87": "C.lt256.2.2.2.2.2"}''', 'IMMLT = {}')
sub(r'''|\b[vh](44|65|87)\b|''', r'''|''')
sub('wireSlice', 'legSlice', 1)
sub('run_segW C', 'run_segL C', 1)
sub('''f"theorem {self.name} (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) "
                 f"(C : WireCode E v44 v65 v87 h44 h65 h87){vs}"''',
    '''f"theorem {self.name} (E : Env3) "
                 f"(C : LCode E){vs}"''')
# the free pointer P of a piece is a variable (also of the memory definitions)
sub('''used = sorted(set(re.findall(r"\\by\\d+\\b", self.mem)), key=lambda v: int(v[1:]))''',
    '''used = sorted(set(re.findall(r"\\by\\d+\\b|\\bP\\b", self.mem)), key=lambda v: (v == "P", int(v[1:] or 0)))''')
sub(r"|mem|S)\b|E\.", r"|mem|S|P)\b|E\.")
# EXTCODESIZE, CREATE end the segments (KECCAK256 already does)
sub("SINGLE = {0x5B, 0x56, 0x57, 0xFA, 0x3D, 0x3E, 0xFD, 0xFE, 0xF3, 0x53, 0x20, 0x00}",
    "SINGLE = {0x5B, 0x56, 0x57, 0xFA, 0x3D, 0x3E, 0xFD, 0xFE, 0xF3, 0x53, 0x20, 0x00, 0x3B, 0xF0}")
sub("OTHER = {0x04, 0x15, 0x19, 0x10, 0x11, 0x12, 0x14, 0x1A, 0x30, 0x34, 0x36, 0x5A, 0x37, 0x5E}",
    "OTHER = {0x04, 0x15, 0x19, 0x10, 0x11, 0x12, 0x14, 0x1A, 0x30, 0x34, 0x36, 0x5A, 0x37, 0x5E, 0x3C}")
# EXTCODECOPY in `execute`
sub('''        elif o == 0x5E:
            d, src, n_ = pop(), pop(), pop()''', '''        elif o == 0x3C:
            a, d, off, n_ = pop(), pop(), pop(), pop()
            mem = f"(writeMem {mem} {d[0]} ((List.range {n_[0]}).map fun i => E.extcode {a[0]} ({off[0]} + i)))"
            if ctx:
                ctx.memlog.append(("xc", d[0], d[1], n_[1], closed(d[0]) and closed(n_[0]), a[0], off[0], off[1]))
            if conc:
                code = conc.ext.get(a[1], b"")
                for i in range(n_[1]):
                    conc.mem[d[1] + i] = code[off[1] + i] if off[1] + i < len(code) else 0
        elif o == 0x5E:
            d, src, n_ = pop(), pop(), pop()''')
# CALLDATALOAD: term facts apply (a fixed calldata layout)
sub('''            st.insert(0, (f"(cdword E.toEnv.cd {a[0]})", conc.cdword(a[1]) if conc and a[1] is not None else None))''',
    '''            t = f"(cdword E.toEnv.cd {a[0]})"
            val = conc.cdword(a[1]) if conc and a[1] is not None else None
            st.insert(0, (ctx.fact(t, val) if ctx else t, val))''')
# reads of the copied code: a hypothesis on the code word
sub('''            else:
                _, dt, dv, nv, ok = e
                if not ok or dv is None or nv is None:
                    return lhs''', '''            elif e[0] == "xc":
                _, dt, dv, nv, ok, at, offt, offv = e
                if not ok or dv is None or nv is None:
                    return lhs
                if dv <= aval and aval + 32 <= dv + nv and offv is not None and closed(offt):
                    o = offv + aval - dv
                    h = f"hx{o}"
                    v = self.xfacts.setdefault(h, (at, o, self.xval(at, o)))[2]
                    steps.append(f"rd_xc _ E.extcode {at} {offt} {dt} {lit(nv)} {a} {o} (by decide +kernel)")
                    self.subs.append((lhs, lit(v), f"by rw [{', '.join(steps)}]; exact {h}"))
                    return lit(v)
                if dv + nv <= aval or aval + 32 <= dv:
                    steps.append(f"rd_wm _ {dt} _ {a} (by simp only [readMem, List.length_map, List.length_range]; "
                                 f"decide +kernel)")
                    continue
                return lhs
            else:
                _, dt, dv, nv, ok = e
                if not ok or dv is None or nv is None:
                    return lhs''')
g = {"__name__": "l22f_head", "RT0": RT}
exec(compile(src, "tools/wire_gen.py (L22f)", "exec"), g)
globals().update({k: v for k, v in g.items() if not k.startswith("__")})



# term facts on MLOAD as well (the free pointer of a piece that starts on an abstract memory)
_read0 = Ctx.read


def _read(self, mem, a, aval):
    r = _read0(self, mem, a, aval)
    return self.fact(r) if r.startswith("(wordAt") else r


Ctx.read = _read


def w(n):
    return (n % (1 << 256)).to_bytes(32, "big")


def pad(b):
    return b + bytes((-len(b)) % 32)


def abi(sel, args):
    """Canonical ABI calldata: args are ('b', bytes) or ('w', 32 bytes)."""
    head, tail = b"", b""
    n = 32 * len(args)
    for k, a in args:
        if k == "w":
            head += a
        else:
            head += w(n + len(tail))
            tail += w(len(a)) + pad(a)
    return sel.to_bytes(4, "big") + head + tail


def enc_words(ws):
    return w(len(ws)) + b"".join(w(x) for x in ws)


def enc_dyn(items):
    offs, acc = [], 0
    for it in items:
        offs.append(32 * len(items) + acc)
        acc += len(it)
    return w(len(items)) + b"".join(w(o) for o in offs) + b"".join(items)


def enc_bytes(b):
    return w(len(b)) + pad(b)


def key_blob(rng):
    """setKey's argument abi.encode(abi.encode(A_hat), tr, abi.encode(t1)) (as L20f: 22400 bytes)."""
    A = enc_dyn([enc_dyn([enc_words([rng.getrandbits(256) for _ in range(32)]) for _ in range(4)]) for _ in range(4)])
    T = enc_dyn([enc_words([rng.getrandbits(256) for _ in range(32)]) for _ in range(4)])
    a, t, tr = w(32) + A, w(32) + T, bytes(rng.randrange(256) for _ in range(64))
    ea, et = enc_bytes(a), enc_bytes(tr)
    return w(96) + w(96 + len(ea)) + w(96 + len(ea) + len(et)) + ea + et + enc_bytes(t)


V3, V4, SETKEY = 0x024AD318, 0x067874CF, 0x218EBFA3
PTR = 0x1234567890ABCDEF1234567890ABCDEF12345678
BLOB = key_blob(random.Random(7))
assert len(BLOB) == 22400, len(BLOB)
EXT = {PTR: b"\x00" + BLOB}
CREATED = 0x7777777777777777777777777777777777777777


class Conc6(Conc):
    def __init__(self, cd):
        super().__init__(cd, {})
        self.ext = EXT


class Piece6(Piece):
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.ctx.xfacts = {}
        self.extra_vars = []
        conc = self.conc

        def xval(at, o):
            ptr = [v for t, v in self.st if t == at]
            code = conc.ext.get(ptr[0] if ptr else PTR, b"")
            return int.from_bytes(bytes(code[o + i] if o + i < len(code) else 0 for i in range(32)), "big")
        self.ctx.xval = xval

    def emit(self):
        saved = self.vars
        self.vars = self.vars + self.extra_vars
        lines = super().emit()
        self.vars = saved
        k = next(i for i, l in enumerate(lines) if l.startswith("    (S : List Nat) (mem : Nat → Nat)"))
        xs = [f"    ({h} : wordAt (E.extcode {at}) {o} = {lit(v)})" for h, (at, o, v) in
              sorted(self.ctx.xfacts.items(), key=lambda x: x[1][1])]
        if xs and lines[k].endswith(" :"):
            lines[k] = lines[k][:-2]
            xs[-1] += " :"
        return lines[:k + 1] + xs + lines[k + 1:]


class LazyFacts(dict):
    """Facts on the start memory of a piece, created on demand from the concrete memory at its start."""

    def __init__(self, mem):
        super().__init__()
        self.snap = bytes(mem)

    def __contains__(self, a):
        return isinstance(a, int)

    def __bool__(self):
        return True

    def __missing__(self, a):
        v = int.from_bytes(self.snap[a:a + 32], "big")
        self[a] = (v, f"hm{a}")
        return self[a]


def follow(name, cd, cuts, doc, opts=None, tf0=None):
    """Pieces from pc 0 along the path of cd, cut at the pcs of `cuts` (in the order of the visits). At an
    EXTCODESIZE or CREATE cut the generator runs the instruction concretely and the next piece starts after it;
    at any other cut the next piece starts there. `opts[k]`: options of piece k (`tf`, `memfacts`)."""
    opts = opts or {}
    conc = Conc6(cd)
    p = Piece6(f"{name}0", 0, [], doc, conc, None, tf0)
    pieces = []
    for k, c in enumerate(cuts + [None]):
        p.advance(c if c is not None else -1)
        pieces.append(p)
        if p.end:
            break
        st = list(p.st)
        o = run[p.pc]
        keep = set()
        start = p.pc
        if o == 0x3B:
            a = st.pop(0)
            st.insert(0, ("xs", len(conc.ext.get(a[1], b""))))
            keep = {0}
            start = p.pc + 1
        elif o == 0xF0:
            st = st[3:]
            st.insert(0, ("cr", CREATED))
            start = p.pc + 1
        stk = [(t, v, (v is not None and t == lit(v)) or i in keep) for i, (t, v) in enumerate(st)]
        op = opts.get(k + 1, {})
        mf = op.get("memfacts", LazyFacts(conc.mem) if o in (0x3B, 0xF0) else None)
        nxt = Piece6(f"{name}{k + 1}", start, stk, doc, conc, mf, op.get("tf"))
        nxt.st0 = list(nxt.st)
        p = nxt
    return pieces


PK = PTR.to_bytes(20, "big")
DEC, DEC_END = 577, 606
RETS = [686, 718, 751, 792]
CUT4 = [x for r in RETS for x in (DEC, r)]


def v4_pieces(name, cd, doc):
    """The verify4 path with the four decoder runs taken out (they are `dec`)."""
    ps = follow(name, cd, CUT4, doc)
    out = [q for q in ps if q.pc0 != DEC]
    return out


def dec_piece(cd):
    conc = Conc6(cd)
    p = Piece6("scout", 0, [], "", conc)
    p.advance(DEC)
    stk = [(t, v, False) for t, v in p.st]
    q = Piece6("dec", DEC, stk, "", conc, None, [(lambda t: t == "(wordAt mem 64)", "P", "hP")])
    q.extra_vars = ["P"]
    q.advance(DEC_END)
    q.memdef = True
    return q


if "--explore" in sys.argv:
    full = "--full" in sys.argv
    CD = abi(V4, [("b", PK), ("b", b"msg"), ("b", bytes(100)), ("b", b"")])
    d = dec_piece(CD)
    print("dec", d.pc0, "->", d.pc, "vars", d.vars, "st0", [t for t, _ in d.st0], "st", [t[:80] for t, _ in d.st])
    print("  mem", d.mem[:3000])
    for h, t in d.hyps:
        print("   ", h, t if full else t[:300])
    print(d.ctx.tf_used)
    for nm, cd in (("v4len", CD), ("v4pk", abi(V4, [("b", PK + b"!"), ("b", b"msg"), ("b", bytes(2420)), ("b", b"")]))):
        for q in v4_pieces(nm, cd, ""):
            print(q.name, q.pc0, "->", "end" if q.end else q.pc, "st0", [t for t, _ in q.st0][:8], "hyps", len(q.hyps))
            for h, t in q.hyps:
                print("   ", h, t if full else t[:300])
            if q.end:
                print("   END", q.end[0][:300])
    sys.exit(0)

DOC = {
    "eShort": "Calldata shorter than 4 bytes: the dispatcher reverts with empty data.",
    "eSel": "A selector other than verify(bytes,bytes32,bytes), verify(bytes,bytes,bytes,bytes) and setKey(bytes): "
            "the dispatcher reverts with empty data.",
    "e3Len": "verify(bytes,bytes32,bytes), from pc 0: the selector, CALLVALUE and the ABI decoding of the three "
             "arguments (calldata; solc's checks as hypotheses); a signature whose length is not 2420: return the "
             "left-aligned word 0xffffffff.",
    "e3Pk": "verify(bytes,bytes32,bytes), from pc 0: a 2420-byte signature and a key handle whose length is not 20: "
            "return the left-aligned word 0xffffffff.",
    "e4A0": "verify(bytes,bytes,bytes,bytes), from pc 0: the selector, CALLVALUE, the head size and the first offset, "
            "up to the first call of the decoder `abi_decode_bytes_memory` (pc 577, return 686).",
    "e4A1": "verify(bytes,bytes,bytes,bytes), from the first return of the decoder (686) to its second call.",
    "e4A2": "verify(bytes,bytes,bytes,bytes), from the second return of the decoder (718) to its third call.",
    "e4A3": "verify(bytes,bytes,bytes,bytes), from the third return of the decoder (751) to its fourth call.",
    "e4Len": "verify(bytes,bytes,bytes,bytes), from the fourth return of the decoder (792): the signature in memory "
             "has a length word other than 2420: revert (require, \"invalid signature length\").",
    "e4Pk": "verify(bytes,bytes,bytes,bytes), from the fourth return of the decoder (792): a 2420-byte signature and "
            "a key whose length word is not 20: revert (require, \"invalid public key length\").",
    "dec": "The decoder `abi_decode_bytes_memory` (pc 577) on the stack `y0` = 4 + offset, `y1` = CALLDATASIZE, "
           "`y2` = its return address, on a memory whose free pointer is P: it allocates the 32-byte length word and "
           "the bytes rounded up to 32 at P, copies the argument from the calldata, clears the word after it, "
           "and reaches its return JUMP with P on the stack.",
}


def main():
    PIECES = []
    for name, cd in (("eShort", b"\x02\x4a"), ("eSel", bytes.fromhex("deadbeef") + bytes(64)),
                     ("e3Len", abi(V3, [("b", PK), ("w", bytes(32)), ("b", bytes(100))])),
                     ("e3Pk", abi(V3, [("b", PK + b"!"), ("w", bytes(32)), ("b", bytes(2420))]))):
        (q,) = follow(name, cd, [], DOC[name])
        q.name = name
        assert q.end
        PIECES.append(q)
    CDL = abi(V4, [("b", PK), ("b", b"msg"), ("b", bytes(100)), ("b", b"")])
    CDP = abi(V4, [("b", PK + b"!"), ("b", b"msg"), ("b", bytes(2420)), ("b", b"")])
    qa = v4_pieces("e4", CDL, "")
    qb = v4_pieces("e4", CDP, "")
    for k in range(4):
        assert qa[k].emit() == qb[k].emit()
        qa[k].name, qa[k].doc = f"e4A{k}", DOC[f"e4A{k}"]
        PIECES.append(qa[k])
    qa[4].name, qa[4].doc = "e4Len", DOC["e4Len"]
    qb[4].name, qb[4].doc = "e4Pk", DOC["e4Pk"]
    PIECES += [qa[4], qb[4]]
    d = dec_piece(CDL)
    d.doc = DOC["dec"]
    PIECES.append(d)
    CDK = abi(SETKEY, [("b", BLOB)])
    TFK = [(lambda t: t == "(cdword E.toEnv.cd 4)", "32", "hoff"),
           (lambda t: t == "(cdword E.toEnv.cd 36)", str(len(BLOB)), "hlen")]
    KP = follow("kSet", CDK, [1192], "", None, TFK)
    assert len(KP) == 2 and KP[1].end
    KP[0].doc = ("setKey(bytes) with the canonical head (offset 32) and a 22400-byte argument (a key blob), from pc 0 "
                 "to CREATE: the init code `Bytecode.creationCodeFor(0x00 ‖ data)` is in memory.")
    KP[1].doc = "setKey(bytes), after CREATE: a nonzero address is returned as `abi.encode(abi.encodePacked(pointer))`."
    for q in KP:
        q.memdef = True
    PIECES += KP

    HDR = ("attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword "
           "writeMem readMem grow")
    GEN = "   Generated by tools/l22f_gen.py from tests/legacy/ZKNOX_dilithium_sstore2.bin-runtime. Do not edit."
    INIT = bytes.fromhex((ROOT / "tests/legacy/ZKNOX_dilithium_sstore2.bin").read_text().strip())
    assert INIT[26:] == RT
    NCH = 4
    inst, pc = set(), 0
    while pc < CODE_END:
        inst.add(pc)
        o = run[pc]
        pc += 1 + (o - 0x5F if 0x60 <= o <= 0x7F else 0)
    bounds = [0]
    for k in range(1, NCH):
        t = k * CODE_END // NCH
        while t not in inst:
            t += 1
        bounds.append(t)
    bounds.append(CODE_END)
    img = ["/- SPDX-License-Identifier: MIT", GEN,
           "   The runtime of ZKNOX_dilithium_sstore2 as one big-endian number (`legByte pc` is byte pc), its JUMPDEST",
           "   instructions, and the 26-byte constructor of the creation code. -/",
           "set_option autoImplicit false", "", "namespace L22f", "",
           f"def legLen : Nat := {len(RT)}", "", f"def legN : Nat := 0x{RT.hex()}", "",
           "def legByte (pc : Nat) : Nat := legN / 256 ^ (legLen - 1 - pc) % 256", "",
           f"/-- The constructor (`PUSH1 0x80 DUP1 PUSH1 0x40 MSTORE CALLVALUE PUSH1 0x15 JUMPI PUSH2 {len(RT):#06x} SWAP1 DUP2",
           "    PUSH2 0x1a DUP3 CODECOPY RETURN JUMPDEST PUSH0 DUP1 REVERT INVALID`): no immutables, no arguments. -/",
           f"def legCtor : List Nat := {list(INIT[:26])}", "",
           "/-- The JUMPDEST instructions of the code part (before the metadata). -/",
           f"def legJD : List Nat := {dests}", "",
           "/-- One pass of decoding from `pc` that meets the elements of `ds`, in increasing order, each at an",
           "    instruction start whose byte is 0x5b. -/",
           "def jdScanL : Nat → Nat → List Nat → Bool",
           "  | _, _, [] => true",
           "  | 0, _, _ :: _ => false",
           "  | f + 1, pc, d :: ds =>",
           "    if d < pc then false",
           "    else",
           "      let o := legByte pc",
           "      let next := pc + (if 0x60 ≤ o ∧ o ≤ 0x7f then o - 0x5f + 1 else 1)",
           "      if pc = d then o == 0x5b && jdScanL f next ds else jdScanL f next (d :: ds)", "",
           "/-- The decoding from `pc` reaches `stop` exactly (an instruction start). -/",
           "def reachL : Nat → Nat → Nat → Bool",
           "  | 0, _, _ => false",
           "  | f + 1, pc, stop =>",
           "    if pc = stop then true",
           "    else if stop < pc then false",
           "    else",
           "      let o := legByte pc",
           "      reachL f (pc + (if 0x60 ≤ o ∧ o ≤ 0x7f then o - 0x5f + 1 else 1)) stop", "",
           "/-- The chunk boundaries of the JUMPDEST check: instruction starts. -/",
           f"def legCuts : List Nat := {bounds}", ""]
    for k in range(NCH):
        a, b = bounds[k], bounds[k + 1]
        ds = [x for x in dests if a <= x < b]
        img += [f"theorem legJD_reach{k} : reachL {b - a + 1} {a} {b} = true := by decide +kernel", "",
                f"theorem legJD_chunk{k} : jdScanL {b - a + 1} {a} {ds} = true := by decide +kernel", ""]
    img += ["end L22f", ""]
    # the JUMPDEST list through L3c's chainG (L15's world), in four chunks
    chunks = [[x for x in dests if bounds[k] <= x < bounds[k + 1]] for k in range(NCH)]
    assert all(chunks)
    jd = ["/- SPDX-License-Identifier: MIT", GEN,
          "   The jump destinations of the runtime as L15's world sees them (`isJD`, the EVM's JUMPDEST analysis of",
          "   a code with the bytes of the image): L3c's `chainG` over the JUMPDEST list `legJD` of L22f/Image.lean,",
          "   in four chunks (`decide +kernel`). -/",
          "import L22f.Image", "import L3c.Gen", "set_option autoImplicit false", "", "namespace L22f",
          "open L3c", ""]
    start = 0
    for k, ch in enumerate(chunks):
        jd += [f"def jdc{k} : List Nat := {ch}", "",
               f"theorem chain{k} : chainG legLen legN [] {start} jdc{k} = true := by decide +kernel", ""]
        start = ch[-1]
    jd += ["theorem legJD_eq : legJD = jdc0 ++ (jdc1 ++ (jdc2 ++ jdc3)) := by decide", "",
           "theorem chain_all : chainG legLen legN [] 0 legJD = true := by",
           "  rw [legJD_eq]",
           f"  exact chainG_join legLen legN [] {chunks[0][-1]} _ (chainG_join legLen legN [] {chunks[1][-1]} _ "
           f"(chainG_join legLen legN [] {chunks[2][-1]} _ chain3 jdc2 _ chain2 rfl) jdc1 _ chain1 rfl) jdc0 _ chain0 rfl",
           "", "end L22f", ""]
    code = ["/- SPDX-License-Identifier: MIT", GEN,
            "   The straight-line segments of ZKNOX_dilithium_sstore2 on the paths of L22f/Paths.lean. -/",
            "import L22f.Base", "set_option autoImplicit false", "", "namespace L22f",
            "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire", "", HDR, ""]
    for pc in sorted(SEG):
        code += seg_lean(pc)
    code += ["end L22f", ""]
    paths = ["/- SPDX-License-Identifier: MIT", GEN,
             "   Pieces of the paths of ZKNOX_dilithium_sstore2: reject paths of both verify entries (the context",
             "   entry between the four calls of its ABI decoder, and the decoder itself), and setKey up to CREATE and",
             "   after it. -/",
             "import L22f.Code", "import L20f.Mem", "set_option autoImplicit false", "", "namespace L22f",
             "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire", "", HDR, ""]
    for p in PIECES:
        paths += p.emit()
    paths += ["end L22f", ""]
    OUT = {"L22f/Image.lean": "\n".join(img), "L22f/Jd.lean": "\n".join(jd),
           "L22f/Code.lean": swo_expand("\n".join(code)), "L22f/Paths.lean": "\n".join(paths)}
    bad = 0
    for rel, text in OUT.items():
        dst = ROOT / rel
        if "--check" in sys.argv:
            if not dst.exists() or dst.read_text() != text:
                print(f"{rel}: differs")
                bad = 1
        else:
            dst.write_text(text)
    if "--check" in sys.argv:
        print("l22f_gen: " + ("DIFFERENT" if bad else "all files match"))
        sys.exit(bad)
    print(f"wrote {len(OUT)} files: {len(SEG)} segments, {len(PIECES)} pieces, {len(dests)} jump destinations")


if __name__ == "__main__":
    main()
