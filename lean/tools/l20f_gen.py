#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L20f: further paths of ZKNOX_ethdilithium (pinned runtime tests/eth/ZKNOX_ethdilithium.bin-runtime, L19f).

Run from the root of the Lake project. Reuses the segment machinery of tools/wire_gen.py (L6) as tools/l19f_gen.py
does, with EXTCODECOPY in the segments and reads of the copied code turned into hypotheses on the code words
(`wordAt (fun j => E.extcode a j) o = v`, proved from the key blob in L20f/KeyRead.lean). The pieces are runs of
Evm4 (`Run`/`RunEnd`); EXTCODESIZE, KECCAK256 and CREATE cut them (L20f/Evm6.lean composes them).

Writes L20f/Code.lean (segments not already in L19f/Code.lean) and L20f/Paths.lean. With --check, compare."""
import sys
import random
from pathlib import Path

ROOT = Path.cwd()
RT = bytes.fromhex((ROOT / "tests/eth/ZKNOX_ethdilithium.bin-runtime").read_text().strip())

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
sub('wireSlice', 'ethSlice', 1)
sub('run_segW C', 'run_segE C', 1)
sub('''f"theorem {self.name} (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) "
                 f"(C : WireCode E v44 v65 v87 h44 h65 h87){vs}"''',
    '''f"theorem {self.name} (E : Env3) "
                 f"(C : ECode E){vs}"''')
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
g = {"__name__": "l20f_head", "RT0": RT}
exec(compile(src, "tools/wire_gen.py (L20f)", "exec"), g)
globals().update({k: v for k, v in g.items() if not k.startswith("__")})


def w(n):
    return (n % (1 << 256)).to_bytes(32, "big")


def pad(b):
    return b + bytes((-len(b)) % 32)


def abi(sel, args):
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


class Conc6(Conc):
    def __init__(self, cd):
        super().__init__(cd, {})
        self.ext = EXT


class Piece6(Piece):
    def __init__(self, *a, **k):
        super().__init__(*a, **k)
        self.ctx.xfacts = {}
        conc = self.conc

        def xval(at, o):
            ptr = [v for t, v in self.st if t == at]
            code = conc.ext.get(ptr[0] if ptr else PTR, b"")
            return int.from_bytes(bytes(code[o + i] if o + i < len(code) else 0 for i in range(32)), "big")
        self.ctx.xval = xval


def follow6(name, cd, stops, doc):
    """Pieces from pc 0 along the path of cd; a piece ends at each pc of `stops` (an instruction outside Evm4:
    EXTCODESIZE, KECCAK256, CREATE), which the generator runs concretely; the next piece starts after it."""
    conc = Conc6(cd)
    p = Piece6(f"{name}0", 0, [], doc, conc, None, tf)
    pieces = []
    for k, c in enumerate(stops + [None]):
        p.advance(c if c is not None else -1)
        pieces.append(p)
        if p.end:
            break
        st = list(p.st)
        o = run[p.pc]
        if o == 0x3B:
            a = st.pop(0)
            st.insert(0, ("xs", len(conc.ext.get(a[1], b""))))
            keep = {0}
        elif o == 0xF0:
            st = st[3:]
            st.insert(0, ("cr", CREATED))
            keep = set()
        else:
            raise SystemExit(f"stop at {p.pc}: opcode {o:#x}")
        stk = [(t, v, (v is not None and t == lit(v)) or i in keep) for i, (t, v) in enumerate(st)]
        nxt = Piece6(f"{name}{k + 1}", p.pc + 1, stk, doc, conc)
        nxt.st0 = list(nxt.st)
        p = nxt
    return pieces



class Piece6(Piece6):
    def emit(self):
        lines = super().emit()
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


CREATED = 0x7777777777777777777777777777777777777777


def follow6(name, cd, stops, doc, opts=None, tf=None):
    """Pieces from pc 0 along the path of cd; a piece ends at each pc of `stops` (an instruction outside Evm4:
    EXTCODESIZE, KECCAK256, CREATE), which the generator runs concretely; the next piece starts after it with the
    options `opts[k]` (`memfacts`: facts on its start memory)."""
    opts = opts or {}
    conc = Conc6(cd)
    p = Piece6(f"{name}0", 0, [], doc, conc, None, tf)
    pieces = []
    for k, c in enumerate(stops + [None]):
        p.advance(c if c is not None else -1)
        pieces.append(p)
        if p.end:
            break
        st = list(p.st)
        o = run[p.pc]
        if o == 0x3B:
            a = st.pop(0)
            st.insert(0, ("xs", len(conc.ext.get(a[1], b""))))
            keep = {0}
        elif o == 0xF0:
            st = st[3:]
            st.insert(0, ("cr", CREATED))
            keep = set()
        else:
            raise SystemExit(f"stop at {p.pc}: opcode {o:#x}")
        stk = [(t, v, (v is not None and t == lit(v)) or i in keep) for i, (t, v) in enumerate(st)]
        nxt = Piece6(f"{name}{k + 1}", p.pc + 1, stk, doc, conc, LazyFacts(conc.mem))
        nxt.st0 = list(nxt.st)
        p = nxt
    return pieces


PK = PTR.to_bytes(20, "big")
if "--explore" in sys.argv:
    cd = abi(V4, [("b", PK), ("b", b"m"), ("b", bytes(2420)), ("b", bytes(256))])
    ps = follow6("e4Ctx", cd, [2050], "")
    for p in ps:
        print(p.name, p.pc0, "->", "end" if p.end else p.pc, p.end[0][:200] if p.end else "", "steps", len(p.steps),
              "hyps", len(p.hyps), "xfacts", len(p.ctx.xfacts))
        for h, t in p.hyps:
            print("   ", h, t[:200])
        for h, f in sorted(p.ctx.xfacts.items()):
            print("   ", h, f[1], hex(f[2]))
    sys.exit(0)


def main():

    DOC = {
        "e4Ctx": "verify(bytes,bytes,bytes,bytes): a 2420-byte signature, a 20-byte key handle whose account holds a code of "
                 "22401 bytes with the key-blob layout (the code words read by `readPubKeyPacked`), a context longer than "
                 "255 bytes: revert (\"ctx bytes must have length at most 255\").",
    }
    CD4CTX = abi(V4, [("b", PK), ("b", b"m"), ("b", bytes(2420)), ("b", bytes(256))])
    PIECES = follow6("e4Ctx", CD4CTX, [2050], DOC["e4Ctx"])
    for q in PIECES:
        q.doc = DOC["e4Ctx"] + (" Up to EXTCODESIZE." if not q.end else " From EXTCODESIZE on.")
    KEYDATA = BLOB
    CDK = abi(SETKEY, [("b", KEYDATA)])
    TFK = [(lambda t: t == "(cdword E.toEnv.cd 4)", "32", "hoff"),
           (lambda t: t == "(cdword E.toEnv.cd 36)", str(len(KEYDATA)), "hlen")]
    KP = follow6("kSet", CDK, [1141], "", None, TFK)
    KP[0].doc = ("setKey(bytes) with the canonical head (offset 32) and a 22400-byte argument (a key blob), from pc 0 "
                 "to CREATE: the init code `Bytecode.creationCodeFor(0x00 ‖ data)` is in memory at 0xb000.")
    KP[1].doc = ("setKey(bytes), after CREATE: a nonzero address is returned as `abi.encode(abi.encodePacked(pointer))`.")
    for q in KP:
        q.memdef = True
    PIECES += KP

    HDR = ("attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword "
           "writeMem readMem grow")
    GEN = "   Generated by tools/l20f_gen.py from tests/eth/ZKNOX_ethdilithium.bin-runtime. Do not edit."
    OLD = set(int(x) for x in re.findall(r"^def s(\d+) : List Op", (ROOT / "L19f/Code.lean").read_text(), re.M))
    code = ["/- SPDX-License-Identifier: MIT", GEN,
            "   The straight-line segments of ZKNOX_ethdilithium on the paths of L20f/Paths.lean that L19f/Code.lean",
            "   does not have. -/",
            "import L19f.Code", "set_option autoImplicit false", "", "namespace L20f",
            "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L19f", "", HDR, ""]
    for pc in sorted(SEG):
        if pc not in OLD:
            code += seg_lean(pc)
    code += ["end L20f", ""]
    paths = ["/- SPDX-License-Identifier: MIT", GEN,
             "   Pieces of the paths of ZKNOX_ethdilithium through the key read (`readPubKeyPacked`), from pc 0 to the",
             "   EXTCODESIZE and from it on. -/",
             "import L20f.Code", "import L20f.Mem", "set_option autoImplicit false", "", "namespace L20f",
             "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f", "", HDR, ""]
    for p in PIECES:
        paths += p.emit()
    paths += ["end L20f", ""]
    # the code words read by readPubKeyPacked, from the layout of the key blob (L20f/Blob.lean)
    facts = {}
    for q in PIECES:
        for h, (at, o, v) in q.ctx.xfacts.items():
            facts[o] = v
    kw = ["/- SPDX-License-Identifier: MIT", GEN,
          "   The words of the code `0x00 ‖ keyBlob key` that the key read of L20f/Paths.lean uses (`kw<o>`: the word",
          "   at byte o), from the layout lemmas of L20f/Blob.lean. -/",
          "import L20f.Blob", "set_option autoImplicit false", "", "namespace L20f", "open MLDSA MLDSA.KS.Evm L19f.EthMLDSA",
          ""]
    for o in sorted(facts):
        qq, v = o - 1, facts[o]
        assert v == int.from_bytes(BLOB[qq:qq + 32], "big")
        if qq in (0, 32, 64):
            pf = f"blob_h{qq // 32} key htr"
        elif qq == 128:
            pf = "blob_a0 key htr"
        elif qq == 17856:
            pf = "blob_tr key htr"
        elif qq == 17984:
            pf = "blob_t0 key htr"
        else:
            def polys(r, nm):
                if r == 0:
                    return f"(by unfold {nm}; exact polys_w0 _)"
                if r < 160:
                    assert (r - 32) % 32 == 0
                    return f"(by unfold {nm}; exact polys_off _ {(r - 32) // 32} {r} (by decide) (by decide))"
                assert (r - 160) % 1056 == 0
                return f"(by unfold {nm}; exact polys_len_word _ {(r - 160) // 1056} {r} (by decide) (by decide))"
            if 160 <= qq < 160 + 17696:
                r = qq - 160
                if r == 0:
                    pf = f"(blob_a key htr {qq} {r} (by decide) (by decide)).trans (aE_w0 key)"
                elif r < 160:
                    pf = f"(blob_a key htr {qq} {r} (by decide) (by decide)).trans (aE_off key {(r - 32) // 32} {r} (by decide) (by decide))"
                else:
                    k, p_ = (r - 160) // 4384, (r - 160) % 4384
                    pf = (f"(blob_a key htr {qq} {r} (by decide) (by decide)).trans ((aE_in key {k} {p_} {r} (by decide) "
                          f"(by decide) (by decide)).trans {polys(p_, 'rowE')})")
            else:
                r = qq - 18016
                assert 0 <= r < 4384
                pf = f"(blob_t key htr {qq} {r} (by decide) (by decide)).trans {polys(r, 'tE')}"
        kw += [f"theorem kw{o} (g : Nat → Nat) (key : Key) (htr : key.tr.length = 64)",
               f"    (hg : ∀ j, g j = (0 :: keyBlob key).getD j 0) : wordAt g {o} = {lit(v)} :=",
               f"  (code_word g key hg {qq} {o} rfl).trans ({pf})", ""]
    kw += ["end L20f", ""]
    # the JUMPDEST analysis of the runtime in L15's world (isJD, through L3c's chainG), in four chunks
    cuts = [0, 5829, 11609, 17410, 23212]
    chunks = [[d for d in dests if cuts[k] <= d < cuts[k + 1]] for k in range(4)]
    jd = ["/- SPDX-License-Identifier: MIT", GEN,
          "   The jump destinations of the runtime as L15's world sees them (`isJD`, the EVM's JUMPDEST analysis of",
          "   a code with the bytes of the image): L3c's `chainG` over the JUMPDEST list `ethJD` of L19f/Image.lean,",
          "   in four chunks (`decide +kernel`). -/",
          "import L19f.Image", "import L3c.Gen", "set_option autoImplicit false", "", "namespace L20f",
          "open L3c L19f", ""]
    start = 0
    for k, ch in enumerate(chunks):
        jd += [f"def jdc{k} : List Nat := {ch}", "",
               f"theorem chain{k} : chainG ethLen ethN [] {start} jdc{k} = true := by decide +kernel", ""]
        start = ch[-1]
    jd += ["theorem ethJD_eq : ethJD = jdc0 ++ (jdc1 ++ (jdc2 ++ jdc3)) := by decide", "",
           "theorem chain_all : chainG ethLen ethN [] 0 ethJD = true := by",
           "  rw [ethJD_eq]",
           f"  exact chainG_join ethLen ethN [] {chunks[0][-1]} _ (chainG_join ethLen ethN [] {chunks[1][-1]} _ "
           f"(chainG_join ethLen ethN [] {chunks[2][-1]} _ chain3 jdc2 _ chain2 rfl) jdc1 _ chain1 rfl) jdc0 _ chain0 rfl",
           "", "end L20f", ""]
    OUT = {"L20f/Jd.lean": "\n".join(jd), "L20f/KeyWords.lean": "\n".join(kw), "L20f/Code.lean": swo_expand("\n".join(code)), "L20f/Paths.lean": "\n".join(paths)}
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
        print("l20f_gen: " + ("DIFFERENT" if bad else "all files match"))
        sys.exit(bad)
    print(f"wrote {len(OUT)} files: {len(SEG)} segments, {len(PIECES)} pieces")


if __name__ == "__main__":
    main()
