#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L20e: pieces of the accept path of the context entry verify(bytes,bytes,bytes,bytes) of the generic ML-DSA-87
verifier ZKNOX_dilithium87 after `decode` (pc 3458 on), with the free pointer P = 226 + |ctx| + |m| symbolic.

Run from the root of the Lake project: `python3 tools/l20e_gen.py [--check]`.
Reuses tools/l19b_gen.py (`build(87)`: the segment machinery of tools/l17b_gen.py / tools/wire_gen.py with the call
protocol of tools/l12g_gen.py), loaded from its text. New here: the stack entries that depend on the free pointer
are the affine terms `(P + n)` (and the signature offset `(sg + n)`), and every `wadd (P + n) c` with a literal c
is folded to `(P + m)` by the lemmas `L20e.fA*` (hypothesis `hP : P < 2^64`). Each path is followed on a concrete
calldata (|m| = 40, |ctx| = 5, P = 271; or |m| = 32, ctx = [], P = 258 for the clone of the constant layout) and
concrete call answers only to choose the branches. Segments already emitted by L17f (CodeC, CodeT) and L17g (CodeJ)
are reused; the new ones go to L20e/Code.lean. With --check, compare instead of writing.
"""
import re
import sys
from pathlib import Path

ROOT = Path.cwd()
_g = {"__name__": "l20e_l19b", "__file__": str(ROOT / "tools/l19b_gen.py")}
exec(compile((ROOT / "tools/l19b_gen.py").read_text(), "tools/l19b_gen.py (L20e)", "exec"), _g)
B = _g["build"](87)
G = B["G"]
GPiece, Conc3 = B["GPiece"], B["Conc3"]
lit, IMMS, SEG, run, SINGLE, segment = G["lit"], G["IMMS"], G["SEG"], G["run"], G["SINGLE"], G["segment"]
wb, blob_ok, ctx_input = G["wbytes"], G["blob_ok"], _g["ctx_input"]
M256 = 1 << 256

BASES = {}   # base name -> concrete value (set per scenario)


def closed(t):
    return not re.search(r"\b(y\d+|x\d+|out\d+|mem|S|rds|buf|P|sg)\b|E\.|\b(hp|hh|fw|mx)\b|wordAt|cdword|List", t)


G["g"]["closed"] = closed
AFF = re.compile(r"^(?:(P|sg)|\((P|sg) \+ (\d+|0x[0-9a-f]+)\))$")
NUM = re.compile(r"^(\d+|0x[0-9a-f]+)$")


def aff(t):
    m = AFF.match(t)
    if not m:
        return None
    if m.group(1):
        return m.group(1), 0
    return m.group(2), int(m.group(3), 0)


def aterm(b, n):
    return b if n == 0 else f"({b} + {lit(n)})"


Ctx = G["Ctx"]
_fact = Ctx.fact


def fact(self, t, v=None):
    sp = G["split_app"](t) if len(t) < 300 and t.startswith("(wadd ") else None
    if sp and sp[0] == "wadd" and len(sp[1]) == 2:
        x, y = sp[1]
        for (a, c, sw) in ((x, y, False), (y, x, True)):
            A = aff(a)
            if A and NUM.match(c):
                b, n = A
                cv = int(c, 0)
                if cv < 2**64 and AFF.match(a).group(1):
                    m = cv
                    lem = "fB'" if sw else "fB"
                    pf = f"by exact {lem} {b} {c} h{b} (by decide)"
                elif cv < 2**64:
                    m = n + cv
                    lem = "fA'" if sw else "fA"
                    pf = f"by exact {lem} {b} {lit(n)} {c} {lit(m)} h{b} (by decide) (by decide)"
                elif cv > M256 - 2**64 and n >= M256 - cv:
                    m = n - (M256 - cv)
                    lem = "fN'" if sw else "fN"
                    pf = f"by exact {lem} {b} {lit(n)} {c} {lit(m)} h{b} (by decide) (by decide) (by decide)"
                else:
                    continue
                assert m < 2**64
                if v is not None:
                    assert v == (BASES[b] + m) % M256, (t, v, BASES[b], m)
                rhs = aterm(b, m)
                self.subs.append((t, rhs, pf))
                self.used_bases = getattr(self, "used_bases", set()) | {b}
                return rhs
    return _fact(self, t, v)


Ctx.fact = fact

H256 = bytes(range(256))
Z3080 = bytes(3080)
CT_OK = bytes([0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77, 0x88]) + bytes(128)   # the first block suffices
CT_RF = bytes([0x11, 0x22, 0x33, 0x44, 0x55, 0x66, 0x77, 0x88]) + bytes([0xff]) * 128   # every candidate rejected
CUT0 = [500, 868, 950, 518, 2804]
ZG = [2850, 2879, 2910, 2941, 2972, 3003, 3036, 3458]
ZK = [3117, 3144, 3171, 3198, 3225, 3252, 3279, 3458]


def prefix(msg, ctx, calls):
    """Run the context entry concretely from pc 0 to 3458; the last piece (at 3458) and the input."""
    cd = ctx_input(blob_ok(), msg, bytes(4627), ctx, wb)
    conc = Conc3(cd, IMMS, calls)
    p = GPiece("pre", 0, [], "", conc)
    for c in CUT0 + (ZK if len(msg) + len(ctx) == 32 else ZG):
        p.advance(c)
        q = GPiece("pre", p.pc, [(t, v, True) for t, v in p.st], "", conc)
        q.rdsv = getattr(p, "rdsv", None)
        p = q
    return p, conc


def mkpiece(name, pc, conc, terms, rdsv, doc):
    """A piece at pc with the given stack terms [(term, value)] (`y`: a fresh variable)."""
    q = GPiece(name, pc, [(t, v, t != "y") for t, v in terms], doc, conc)
    st, k = [], 0
    for (t, v), (t0, _) in zip(terms, q.st):
        st.append((t0, v) if t == "y" else (t, v))
    q.st = st
    q.vars = [t for t, _ in st if re.fullmatch(r"y\d+", t)]
    q.st0 = list(q.st)
    q.rdsv = rdsv
    q.doc = doc
    return q


def symb(p, top, keep, Pv, sgv, extra=()):
    """The stack of p as terms: the first `top` entries and the values in `extra` are variables, fw/hp/mx by
    name, the P-affine values (|v - Pv| small, v not a small literal) as `(P + n)`; only the first `keep` entries."""
    out = []
    for i, (t, v) in enumerate(p.st[:keep]):
        if i < top or v in extra:
            out.append(("y", v))
        elif v == IMMS["fw"]:
            out.append(("fw", v))
        elif v == IMMS["hp"]:
            out.append(("hp", v))
        elif v == IMMS["mx"]:
            out.append(("mx", v))
        elif v is not None and v in PMAP:
            out.append((PMAP[v], v))
        else:
            out.append((lit(v), v))
    return out


PMAP = {}


def setP(Pv, sgv, offs):
    BASES.clear()
    BASES.update(P=Pv, sg=sgv)
    PMAP.clear()
    for n in offs:
        PMAP[Pv + n] = aterm("P", n)
    PMAP[sgv] = "sg"

OFFS = [0, 832, 1088, 22648, 24496, 24504, 24664, 24696, 24728, 24760, 24808, 24840]
PIECES = {}
TAIL = 5   # the entries below the frame of the challenge stage at 3458: P sg 576 128 sel


def skip(p, stop, keep):
    sk = GPiece("skip", p.pc, [(t, v, True) for t, v in p.st[:keep]], "", p.conc)
    sk.rdsv = getattr(p, "rdsv", None)
    first = True
    for _ in range(200000):
        if sk.pc == stop and not first:
            return sk
        first = False
        try:
            sk.advance(-5, maxsteps=1)
        except SystemExit as e:
            if "no stop" not in str(e):
                raise
        # concrete only: forget the terms
        sk.st = [(lit(v), v) if v is not None else (t, v) for t, v in sk.st]
        sk.mem, sk.steps, sk.ctx.subs, sk.ctx.memlog, sk.hyps = "mem", [], [], [], []
    raise SystemExit("skip: no stop")


QDOC = {
    "qA": "The helper answered 136 bytes on c~ (at Q + 1848, Q = P + 22648 the challenge slot): "
          "`_prepareChallenge87` reads the sign word, clears the 64 bytes after the stream and enters the first "
          "filter (32 draws from 196) on the stream at Q + 1856.",
    "qB": "The first filter returned (cursor, window): the first two words of the draw record (at Q + 2048, "
          "Q + 2080) and the second filter (28 draws from 228) on the stream 32 bytes after the cursor.",
    "qC": "The second filter returned: the last two words of the record (Q + 2112, Q + 2144), the refill test (not "
          "taken), and the forward call on the 128-byte draw record at Q + 2048 (answer at Q).",
    "qD": "The second filter returned and the cursor lies beyond Q + 1956: the last two words of the record, the "
          "refill test (taken), the refill branch: the length 64 at Q + 2016 and the jump into `_refillBall` (5742).",
    "qE": "`_refillBall` returned (4673): back to 3484 and the forward call on the 2048 bytes of the polynomial at "
          "Q + 2048 (raw mode), its answer at Q.",
}


def chal():
    Pv = 226 + 45
    calls = [H256] + [Z3080] * 7 + [CT_OK, Z3080]
    p, conc = prefix(bytes(range(40)), bytes(5), calls)
    setP(Pv, None, OFFS)
    sw = int.from_bytes(CT_OK[:32], "big")
    keep = len(p.st) - TAIL
    q = mkpiece("qA", 3458, conc, symb(p, 0, keep, Pv, None), p.rdsv, QDOC["qA"])
    q.advance(5128)
    PIECES["qA"] = q
    sk = skip(q, 4843, len(q.st))
    q = mkpiece("qB", 4843, conc, symb(sk, 2, len(sk.st), Pv, None, (sw,)), sk.rdsv, QDOC["qB"])
    q.advance(5397)
    PIECES["qB"] = q
    sk = skip(q, 4975, len(q.st))
    q = mkpiece("qC", 4975, conc, symb(sk, 2, len(sk.st), Pv, None, (sw,)), sk.rdsv, QDOC["qC"])
    q.advance(3493)
    PIECES["qC"] = q
    # the refill branch
    calls = [H256] + [Z3080] * 7 + [CT_RF]
    p, conc = prefix(bytes(range(40)), bytes(5), calls)
    sw = int.from_bytes(CT_RF[:32], "big")
    sk = skip(p, 4843, len(p.st) - TAIL)
    sk = skip(sk, 4975, len(sk.st))
    q = mkpiece("qD", 4975, conc, symb(sk, 2, len(sk.st), Pv, None, (sw,)), sk.rdsv, QDOC["qD"])
    q.advance(5742)
    PIECES["qD"] = q
    conc.calls = [Z3080]
    q = mkpiece("qE", 4673, conc, [("fw", IMMS["fw"]), ("2048", 2048), ("(P + 22648)", Pv + 22648), ("3080", 3080)],
                136, QDOC["qE"])
    q.advance(3493)
    PIECES["qE"] = q



TDOC = {
    "tG0": "Generic layout (P ≠ 258), after the forward call on the challenge (answer at Q = P + 22648): "
           "`_matrixRowsAt87` writes hint word 0 at Q + 3080, copies row 0 of the key (7360 bytes) after it and its "
           "t1 polynomial (1024 bytes), and calls the matrix kernel on the 33088 bytes at P + 1088 (answer at P + 64).",
    "tG": "Generic layout: the previous matrix call answered: the next hint word, row and t1 polynomial, the next "
          "matrix call (the answers' lengths are tested together at the end).",
    "tGMu": "Generic layout: the eight matrix calls answered 128 bytes: `_verifyTranscript` copies tr (the last 64 "
            "bytes of the key) into the transcript at 160; its length (word at 128) is not 800: the helper on the "
            "transcript (mu, 64 bytes at P).",
    "tK0": "Constant layout (P = 258), after the forward call on the challenge (answer at 22906): `_matrixRowsAt87` "
           "writes hint word 0 at 25986, copies row 0 of the key (7360 bytes) after it and its t1 polynomial (1024 "
           "bytes) at 33410, and calls the matrix kernel on the 33088 bytes at 1346 (answer at 322).",
    "tK": "Constant layout: the previous matrix call answered: the next hint word, row and t1 polynomial, the next "
          "matrix call.",
    "tKMu": "Constant layout: the eight matrix calls answered 128 bytes: `_verifyTranscript` copies tr into the "
            "transcript at 160; its length (word at 128) is not 800: the helper on the transcript (mu, 64 bytes at 258).",
    "tFin": "The helper answered mu (136 bytes): the helper on mu ‖ w1 (1088 bytes at P), its first 64 bytes at 0.",
    "tEnd": "The helper answered (136 bytes): compare its 64 bytes with c~ (calldata at sg) and return the ABI word "
            "of the verdict through the context entry's return address 576.",
}
GCUTS = [4272, 4321, 4373, 4425, 4481, 4533, 4580, 4626]
KCUTS = [3599, 3644, 3690, 3736, 3780, 3826, 3872, 3913]
TPIECES = []


def tail(msg, ctx, cuts, names, symP):
    Pv = 226 + len(msg) + len(ctx)
    calls = [H256] + [Z3080] * 7 + [CT_OK, Z3080] + [bytes(128)] * 8 + [bytes(136), bytes(136)]
    p, conc = prefix(msg, ctx, calls)
    sgv = p.st[11][1]
    setP(Pv, sgv, OFFS)
    sk = skip(p, 3493, len(p.st))
    if symP:
        terms = [("1", 1), ("(P + 1088)", Pv + 1088), ("(P + 832)", Pv + 832), ("164", 164), ("hp", IMMS["hp"]),
                 ("P", Pv), ("sg", sgv), ("576", 576), ("128", 128), ("0x67874cf", 0x67874cf)]
    else:
        terms = [("1", 1), ("1346", 1346), ("1090", 1090), ("164", 164), ("hp", IMMS["hp"]), ("258", 258),
                 ("sg", sgv), ("576", 576), ("128", 128), ("0x67874cf", 0x67874cf)]
    assert [v for _, v in terms] == [v for _, v in sk.st[:10]], (terms, sk.st[:10])
    q = mkpiece(names[0], 3493, conc, terms, sk.rdsv, TDOC[names[0]])
    allc = cuts + [4160]
    for k, c in enumerate(allc):
        q.advance(c)
        TPIECES.append(q)
        if k + 1 == len(allc):
            return q
        nm = names[k + 1]
        tt = []
        for i, (t, v) in enumerate(q.st):
            if t.startswith("(wand") or t.startswith("(if") or (i > 0 and t.startswith("(wadd")):
                tt.append(("y", v))
            elif t == "mx" or re.fullmatch(r"y\d+|out\d+", t):
                tt.append(("mx", v) if v == IMMS["mx"] else ("y", v))
            else:
                tt.append((t, v))
        q = mkpiece(nm, q.pc, conc, tt, q.rdsv, TDOC.get(nm, TDOC[nm.rstrip("0123456789")]))


def fin(q):
    q = mkpiece("tFin", 4160, q.conc, [(t if not re.fullmatch(r"y\d+|out\d+", t) else "y", v) for t, v in q.st],
                q.rdsv, TDOC["tFin"])
    q.advance(4118)
    TPIECES.append(q)
    q = mkpiece("tEnd", 4118, q.conc, [(t if not re.fullmatch(r"y\d+|out\d+", t) else "y", v) for t, v in q.st],
                q.rdsv, TDOC["tEnd"])
    q.advance(-1)
    TPIECES.append(q)


chal()
qg = tail(bytes(range(40)), bytes(5), GCUTS, [f"tG{k}" for k in range(8)] + ["tGMu"], True)
fin(qg)
qk = tail(bytes(range(32)), bytes(0), KCUTS, [f"tK{k}" for k in range(8)] + ["tKMu"], False)

# ---------------------------------------------------------------- emission
def defs(path):
    return set(int(m) for m in re.findall(r"^def s(\d+) ", (ROOT / path).read_text(), re.M))


OLD = [("L17f", defs("L17f/Code.lean") | defs("L17f/CodeT.lean") | defs("L17f/CodeC.lean")),
       ("L17g.J", defs("L17g/CodeJ.lean"))]
NEWSEG = set()
SEGRE = re.compile(r"run_segV C (\d+) s(\d+) (\d+) k(\d+) (\d+) rfl _ _ _ _ _ _ \(r(\d+) E")


def qualify(line):
    def rep(m):
        pc = int(m.group(1))
        ns = next((n for n, d in OLD if pc in d), None)
        if ns is None:
            NEWSEG.add(pc)
            ns = "L20e"
        return (f"run_segV C {pc} {ns}.s{pc} {m.group(3)} {ns}.k{pc} {m.group(5)} rfl _ _ _ _ _ _ ({ns}.r{pc} E")
    return SEGRE.sub(rep, line)


def emit(p):
    lines = p.emit()
    text = "\n".join(lines)
    bases = [b for b in ("P", "sg") if re.search(rf"\b{b}\b", text)]
    out = []
    for l in lines:
        if l.startswith(f"theorem {p.name} ") and bases:
            l = l.replace("(C : VCode87 E hp hh fw mx)",
                          "(C : VCode87 E hp hh fw mx) " + " ".join(f"({b} : Nat)" + (f" (h{b} : {b} < 2^64)" if
                                                                     f" h{b} " in text else "") for b in bases))
        out.append(qualify(l))
    return out


GEN = "   Generated by tools/l20e_gen.py from tests/generic/ZKNOX_dilithium87.bin-runtime. Do not edit."
OPENS = "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L17b"
HDR = ("attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword "
       "writeMem readMem grow")


def paths_file(imp, pieces, what):
    body = []
    for p in pieces:
        body += emit(p)
    return "\n".join(["/- SPDX-License-Identifier: MIT", GEN, f"   {what} -/", f"import {imp}",
                      "set_option autoImplicit false", "", "namespace L20e", OPENS, "", HDR, ""] + body + ["end L20e", ""])


OUT = {}
OUT["L20e/PathsQ.lean"] = paths_file("L20e.Code", [PIECES[k] for k in ("qA", "qB", "qC", "qD", "qE")],
    "Pieces of the challenge stage of the context entry of the generic ML-DSA-87 verifier, free pointer P symbolic.")
OUT["L20e/PathsT.lean"] = paths_file("L20e.Code", TPIECES,
    "Pieces of the context entry of the generic ML-DSA-87 verifier after the forward call on the challenge: the\n"
    "   matrix rows (generic layout tG*, constant layout P = 258 tK*), mu, the final hash and the compare.")
segs = sorted(NEWSEG)
code = ["/- SPDX-License-Identifier: MIT", GEN,
        "   The straight-line segments of the context entry's accept path not emitted by L17f / L17g. -/",
        "import L20e.Aff", "import L17f.CodeC", "import L17g.CodeJ", "set_option autoImplicit false", "",
        "namespace L20e", "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L17b", "", HDR, ""]
for pc in segs:
    code += [l.replace("wireSlice", "v87Slice") for l in G["seg_lean"](pc)]
code += ["end L20e", ""]
OUT["L20e/Code.lean"] = G["swo_expand"]("\n".join(code))
bad = 0
for rel, text in OUT.items():
    dst = ROOT / rel
    if "--check" in sys.argv:
        if not dst.exists() or dst.read_text() != text:
            print(f"{rel}: differs")
            bad = 1
    else:
        dst.parent.mkdir(exist_ok=True)
        dst.write_text(text)
if "--check" in sys.argv:
    print("l20e_gen: " + ("DIFFERENT" if bad else "all files match"))
    sys.exit(bad)
print(f"wrote {len(OUT)} files: {len(segs)} new segments {segs}")
