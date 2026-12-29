#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L19b: pieces of the context entry verify(bytes,bytes,bytes,bytes) (selector 0x067874cf) of the generic
ML-DSA verifiers ZKNOX_dilithium (44), ZKNOX_dilithium65, ZKNOX_dilithium87 (pinned in tests/generic).

Run from the root of the Lake project: `python3 tools/l19b_gen.py [--check]`.
Reuses the segment machinery of tools/l17a_gen.py (44), tools/l12_gen.py (65) and tools/l17b_gen.py (87) (all
of them tools/wire_gen.py of L6 configured for the runtime, immutables hp hh fw mx, EXTCODEHASH), loaded from
their text before their scenarios, and the call protocol of tools/l12g_gen.py (STATICCALL, RETURNDATASIZE,
RETURNDATACOPY). Writes for each level n:
  L19b/Code<n>.lean: the straight-line segments;
  L19b/Paths<n>.lean: the pieces of the context entry from pc 0: ABI decoding of the four arguments, the length
    test of the signature, `_validate` with the key at its canonical offset 0xa4, the test |ctx| <= 255, the
    transcript tr-scratch ‖ 0 ‖ |ctx| ‖ ctx ‖ m and the jump into `_verifyTranscript`, then `decode` (hint call,
    the forward calls on the response polynomials, the reject branches of the marker) up to the helper call
    on c~.
Each path is followed on a concrete calldata and concrete call answers only to choose the branches; the
statements are symbolic (in particular in the lengths of m and ctx, hence in the free pointer). With --check,
compare instead of writing.
"""
import re
import sys
from pathlib import Path

ROOT = Path.cwd()
BASES = {44: "tools/l17a_gen.py", 65: "tools/l12_gen.py", 87: "tools/l17b_gen.py"}
OUT = {}


def load(level):
    src = (ROOT / BASES[level]).read_text().split("\nDIG = ")[0]
    g = {"__name__": f"l19b_head{level}", "__file__": str(ROOT / BASES[level])}
    exec(compile(src, f"{BASES[level]} (L19b)", "exec"), g)
    return g


def closed(t):
    return not re.search(r"\b(y\d+|x\d+|out\d+|mem|S|rds|buf)\b|E\.|\b(hp|hh|fw|mx)\b|wordAt|cdword|List", t)


def build(level):
    G = load(level)
    G["g"]["closed"] = closed
    Piece, Conc2, lit, IMMS, IMM, run, SEG = (G[k] for k in ("Piece", "Conc2", "lit", "IMMS", "IMM", "run", "SEG"))
    byte_fact, seg_lean, swo_expand, wbytes = G["byte_fact"], G["seg_lean"], G["swo_expand"], G["wbytes"]

    class Conc3(Conc2):
        def __init__(self, cd, imms, calls):
            super().__init__(cd, imms)
            self.calls = list(calls)
            self.buf = b""

    class GPiece(Piece):
        def __init__(self, *a, **k):
            super().__init__(*a, **k)
            self.outs = []
            self.callhyps = []

        def advance(self, stop, maxsteps=100000):
            first = True
            for _ in range(maxsteps):
                if self.pc == stop and not first:
                    return
                first = False
                pc = self.pc
                o = run[pc] if pc not in IMM else None
                if o == 0xFA:
                    g_, a, ao, an, ro, rn = (self.st.pop(0) for _ in range(6))
                    name = f"out{len(self.outs) + 1}"
                    self.outs.append(name)
                    h = f"hc{pc}"
                    self.callhyps.append((h, f"E.toEnv.call {a[0]} (readMem {self.mem} {ao[0]} {an[0]}) = some {name}"))
                    self.steps.append(f"run_trans s (run_call E {pc} {pc + 1} rfl _ _ _ _ _ _ _ _ _ _ "
                                      f"{byte_fact(pc, o)} {name} {h})")
                    out = self.conc.calls.pop(0)
                    self.conc.mem[ro[1]:ro[1] + min(rn[1], len(out))] = out[:rn[1]]
                    self.conc.buf = out
                    self.st.insert(0, ("1", 1))
                    self.mem = f"(writeMem {self.mem} {ro[0]} ({name}.take {rn[0]}))"
                    self.ctx.memlog.append(("wm", ro[0], ro[1], None, False))
                    self.rds = f"{name}.length"
                    self.rdsv = len(out)
                    self.buf = name
                    self.pc += 1
                    continue
                if o == 0x3D:
                    self.steps.append(f"run_trans s (run_rdsize E {pc} {pc + 1} rfl _ _ _ _ {byte_fact(pc, o)})")
                    self.st.insert(0, (self.rds, getattr(self, "rdsv", None)))
                    self.pc += 1
                    continue
                if o == 0x3E:
                    d, off, n_ = (self.st.pop(0) for _ in range(3))
                    h = f"hr{pc}"
                    self.callhyps.append((h, f"{off[0]} + {n_[0]} ≤ {self.buf}.length"))
                    self.steps.append(f"run_trans s (run_rdcopy E {pc} {pc + 1} rfl _ _ _ _ _ _ _ {byte_fact(pc, o)} {h})")
                    self.conc.mem[d[1]:d[1] + n_[1]] = self.conc.buf[off[1]:off[1] + n_[1]]
                    self.mem = f"(writeMem {self.mem} {d[0]} (({self.buf}.drop {off[0]}).take {n_[0]}))"
                    self.ctx.memlog.append(("wm", d[0], d[1], None, False))
                    self.pc += 1
                    continue
                try:
                    Piece.advance(self, -3, maxsteps=1)
                except SystemExit as e:
                    if "no stop" not in str(e):
                        raise
                if self.end:
                    return
            raise SystemExit(f"{self.name}: no stop")

        def emit(self):
            lines = Piece.emit(self)
            for i, l in enumerate(lines):
                if l.startswith(f"theorem {self.name} "):
                    if self.outs:
                        lines[i] = l + f" ({' '.join(self.outs)} : List Nat)"
                    j = i + 1
                    while not lines[j].startswith("    (S : List Nat)"):
                        j += 1
                    k = j + 1
                    while lines[k].startswith("    (") and not lines[k].startswith("    (S :"):
                        k += 1
                    extra = [f"    ({h} : {t})" for h, t in self.callhyps]
                    if lines[k - 1].endswith(" :"):
                        lines[k - 1] = lines[k - 1][:-2]
                        extra[-1:] = [extra[-1] + " :"] if extra else []
                        if not extra:
                            lines[k - 1] += " :"
                    lines[k:k] = extra
                    break
            return lines

    def gfollow(name, cd, calls, cuts, final=False, trace=False):
        conc = Conc3(cd, IMMS, calls)
        p = GPiece(f"{name}0", 0, [], "", conc)
        pieces = []
        for k, c in enumerate(cuts + [None]):
            if c is None and final:
                break
            p.advance(c if c is not None else -1)
            if trace:
                print(name, k, "stop", c, "pc", p.pc, "end", p.end, [t for t, _ in p.st])
            pieces.append(p)
            if p.end:
                break
            stk = [(t, v, v is not None and t == lit(v)) for t, v in p.st]
            nxt = GPiece(f"{name}{k + 1}", p.pc, stk, "", conc)
            nxt.st0 = list(nxt.st)
            nxt.rdsv = getattr(p, "rdsv", None)
            p = nxt
        return pieces

    return dict(G=G, gfollow=gfollow, Conc3=Conc3, GPiece=GPiece)


def ceil32(n):
    return (n + 31) // 32 * 32


def ctx_input(blob, msg, sig, ctx, wbytes):
    """`verifyCtxInput` of L19b/Input.lean: canonical ABI encoding of (pk, m, signature, ctx)."""
    def enc(b):
        return wbytes(len(b)) + b + bytes(ceil32(len(b)) - len(b))
    oM = 128 + 32 + ceil32(len(blob))
    oS = oM + 32 + ceil32(len(msg))
    oC = oS + 32 + ceil32(len(sig))
    return (0x067874cf.to_bytes(4, "big") + wbytes(128) + wbytes(oM) + wbytes(oS) + wbytes(oC)
            + enc(blob) + enc(msg) + enc(sig) + enc(ctx))


CFG = {
    44: dict(rt="ZKNOX_dilithium", sig=2420, base="L17a.Base44", code="VCode44", slice="v44Slice", ns="L19b.C44",
             opens="L17a", hint=128),
    65: dict(rt="ZKNOX_dilithium65", sig=3309, base="L12.Base65", code="VCode65", slice="v65Slice", ns="L19b.C65",
             opens="L12", hint=192),
    87: dict(rt="ZKNOX_dilithium87", sig=4627, base="L17b.Base87", code="VCode87", slice="v87Slice", ns="L19b.C87",
             opens="L17b", hint=256),
}
HDR = ("attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword "
       "writeMem readMem grow")
DOC = {
    "cAbi": "verify(bytes,bytes,bytes,bytes) from pc 0: the selector, CALLVALUE and the ABI decoding of the key, the "
            "message, the signature and the context (solc's checks as hypotheses), up to the length test of the signature.",
    "cSig": "A signature of the wrong length: revert InvalidSignatureLength().",
    "cGo": "A signature of the right length: on to `_validate`.",
    "cLen": "`_validate`: the helper's code hash is the selected one, the key has the wrong length: revert BadPubKeyBlob().",
    "cVal": "`_validate`: the helper's code hash is the selected one, the key has the right length: on to the header check.",
    "cHdr": "The header check of a key at offset 0xa4 (VERITY REQUIREKEY): some length word is not 32 or the word of tr "
            "is not 64: revert BadPubKeyBlob().",
    "cHdrOk": "The header check of a key at offset 0xa4 passes: back to `verify`.",
    "cCtx": "A context of more than 255 bytes: revert ContextTooLong().",
    "cHint": "|ctx| <= 255: `verify` writes the transcript (tr scratch, 0, |ctx|, ctx, m) at the free pointer, moves "
             "the free pointer past it and enters `_verifyTranscript`; `decode` copies the hint section of the "
             "signature and calls the forward kernel on it (hint mode).",
    "cHintBad": "The answer of the hint call is the 32-byte word 1 (`verifyMarker`): `decode` returns 0, "
                "`_verifyTranscript` returns false and `verify` returns the word 0.",
    "cZBad": "The answer of the forward call on a response polynomial is the 32-byte word 1 (`verifyMarker`): "
             "`decode` returns 0 and `verify` returns the word 0.",
    "cZ1": "The hint call answered: `decode` copies c~ and z and calls the forward kernel on response polynomial 0.",
    "cKZ1": "The hint call answered and P = 258 (|ctx| + |m| = 32): `decode`'s clone for the constant layout copies "
            "c~ and z and calls the forward kernel on response polynomial 0.",
    "cKZ": "Constant layout: the previous forward call answered 3080 bytes: the forward call on the next response "
           "polynomial.",
    "cKZBad": "Constant layout: the answer of the forward call is the word 1 (`verifyMarker`): `verify` returns the word 0.",
    "cKDec": "Constant layout: the last forward call answered 3080 bytes; the helper call on c~.",
    "cZ": "The previous forward call answered 3080 bytes: the forward call on the next response polynomial.",
    "cDec": "The last forward call answered 3080 bytes: `decode` reserves the arena, writes the length of the "
            "challenge, returns its slot; `_prepareChallenge` calls the helper on c~.",
}


def gen(level):
    c = CFG[level]
    B = build(level)
    G = B["G"]
    SEG = G["SEG"]
    SEG.clear()
    gf = B["gfollow"]
    wb = G["wbytes"]
    blob = G["blob_ok"]()
    msg, ctx = bytes(range(40)), bytes(5)
    good = ctx_input(blob, msg, bytes(c["sig"]), ctx, wb)
    W1 = (1).to_bytes(32, "big")
    H = bytes(range(c["hint"]))
    Z = bytes(3080)
    nz = {44: 4, 65: 5, 87: 7}[level]
    # cut points: the jump destinations after each stage (found from the runtime)
    cuts = CUTS[level]
    pieces = []

    def keep(ps, names):
        for p, nm in zip(ps, names):
            if nm is None:
                continue
            p.name = nm
            base = nm.rstrip("0123456789")
            p.doc = DOC[nm] if nm in DOC else DOC[base]
            pieces.append(p)

    for vi, (suf, zc, m_, c_) in enumerate(VARIANTS.get(level, [("", cuts[5:], msg, ctx)])):
        cutsv = cuts[:5] + zc
        sc = ctx_input(blob, m_, bytes(c["sig"]), c_, wb)
        ps = gf("a", sc, [H] + [Z] * nz + [bytes(136)], cutsv, final=True)
        names = [f"c{suf}Z{k}" for k in range(1, nz + 1)] + [f"c{suf}Dec"]
        keep(ps, (["cAbi", "cGo", "cVal", "cHdrOk", "cHint"] if vi == 0 else [None] * 5) + names)
        if vi == 0:
            ps = gf("b", ctx_input(blob, msg, bytes(c["sig"] - 1), ctx, wb), [], cutsv[:1])
            keep(ps, [None, "cSig"])
            ps = gf("b", ctx_input(blob[:-32], msg, bytes(c["sig"]), ctx, wb), [], cutsv[:2])
            keep(ps, [None, None, "cLen"])
            bad = bytearray(blob); bad[1056 * 3 + 31] ^= 1
            ps = gf("b", ctx_input(bytes(bad), msg, bytes(c["sig"]), ctx, wb), [], cutsv[:3])
            keep(ps, [None, None, None, "cHdr"])
            ps = gf("b", ctx_input(blob, msg, bytes(c["sig"]), bytes(256), wb), [], cutsv[:4])
            keep(ps, [None, None, None, None, "cCtx"])
            ps = gf("b", sc, [W1], cutsv[:5])
            keep(ps, [None] * 5 + ["cHintBad"])
        for k in range(1, nz + 1):
            ps = gf("b", sc, [H] + [Z] * (k - 1) + [W1], cutsv[:5 + k])
            keep(ps, [None] * (5 + k) + [f"c{suf}ZBad{k}"])
    gen_ = f"   Generated by tools/l19b_gen.py from tests/generic/{c['rt']}.bin-runtime. Do not edit."
    opens = f"open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire {c['opens']}"
    opens4 = f"open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire {c['opens']}"
    code = ["/- SPDX-License-Identifier: MIT", gen_,
            f"   The straight-line segments of the context entry of the generic ML-DSA-{level} verifier "
            f"(L19b/Paths{level}.lean). -/",
            f"import {c['base']}", "set_option autoImplicit false", "", f"namespace {c['ns']}", opens, "", HDR, ""]
    for pc in sorted(SEG):
        code += [l.replace("wireSlice", c["slice"]) for l in G["seg_lean"](pc)]
    code += [f"end {c['ns']}", ""]
    paths = ["/- SPDX-License-Identifier: MIT", gen_,
             f"   Pieces of the context entry verify(bytes,bytes,bytes,bytes) of the generic ML-DSA-{level} verifier,",
             "   from pc 0 to the helper call on c~ and the reject branches, with the calls of the frame. -/",
             f"import L19b.Code{level}", "set_option autoImplicit false", "", f"namespace {c['ns']}", opens4, "", HDR, ""]
    for p in pieces:
        paths += p.emit()
    paths += [f"end {c['ns']}", ""]
    OUT[f"L19b/Code{level}.lean"] = G["swo_expand"]("\n".join(code))
    OUT[f"L19b/Paths{level}.lean"] = "\n".join(paths)


# 87: `decode` has a clone for the constant layout of the digest entry (first == 1346, i.e. P = 258, i.e.
# |ctx| + |m| = 32): the generic clone (calls returning at 2850 .. 3036) and the constant one ("K", 3117 .. 3279).
VARIANTS = {87: [("", [2850, 2879, 2910, 2941, 2972, 3003, 3036, 3458], bytes(range(40)), bytes(5)),
                 ("K", [3117, 3144, 3171, 3198, 3225, 3252, 3279, 3458], bytes(range(32)), bytes(0))]}
CUTS = {44: [497, 865, 947, 515, 1647, 1683, 1712, 1743, 1776, 1969],
        65: [497, 865, 947, 515, 2063, 2099, 2128, 2159, 2190, 2223, 2417],
        87: [500, 868, 950, 518, 2804, 3117, 3144, 3171, 3198, 3225, 3252, 3279, 3458]}

if __name__ == "__main__":
    levels = [int(a) for a in sys.argv[1:] if a.isdigit()] or sorted(CUTS)
    for lv in levels:
        gen(lv)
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
        print("l19b_gen: " + ("DIFFERENT" if bad else "all files match"))
        sys.exit(bad)
    print(f"wrote {len(OUT)} files")
