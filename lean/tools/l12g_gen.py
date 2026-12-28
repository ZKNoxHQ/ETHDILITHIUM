#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L12g: pieces of the accept path of verify(bytes,bytes32,bytes) of the generic ML-DSA-65 verifier.

Run from the root of the Lake project. Reuses the machinery of tools/l12_gen.py (itself tools/wire_gen.py of L6,
configured for tests/generic/ZKNOX_dilithium65.bin-runtime: immutables hp hh fw mx, EXTCODEHASH) and adds the three
instructions of the call protocol to the piece runner:

* STATICCALL: the answer of the call is a variable `outK` of the piece, with the hypothesis
  `hcPC : E.toEnv.call a (readMem mem ao an) = some outK` (Evm4 `run_call`): the stack gets 1, the memory
  `writeMem mem ro (outK.take rn)`, the return data `outK`;
* RETURNDATASIZE (`run_rdsize`); RETURNDATACOPY with the hypothesis `hrPC : off + n ≤ buf.length` (`run_rdcopy`).

Writes L12g/Code.lean (segments: `k<pc>` by `decide +kernel`, `r<pc>` by `rfl`) and L12g/Paths.lean (pieces, the
JUMPI conditions and the call answers as hypotheses). Each path is followed on a concrete calldata and concrete
call answers only to choose the branches; the statements are symbolic. With --check, compare instead of writing.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
_src = (ROOT / "tools/l12_gen.py").read_text().split("\nDIG = ")[0]
_g = {"__name__": "l12g_head", "__file__": str(ROOT / "tools/l12_gen.py")}
exec(compile(_src, "tools/l12_gen.py (L12g)", "exec"), _g)
globals().update({k: v for k, v in _g.items() if not k.startswith("__")})

import re as _re


def closed(t):
    """A term without variables (the base test, plus the return data `rds`/`buf` and the call answers)."""
    return not _re.search(r"\b(y\d+|x\d+|out\d+|mem|S|rds|buf)\b|E\.|\b(hp|hh|fw|mx)\b|wordAt|cdword|List", t)


_g["g"]["closed"] = closed  # the machinery of wire_gen lives in the inner namespace of l12_gen


class Conc3(Conc2):
    """Concrete state with the answers of the calls, in order."""

    def __init__(self, cd, imms, calls):
        super().__init__(cd, imms)
        self.calls = list(calls)
        self.buf = b""


class GPiece(Piece):
    """A piece that also runs STATICCALL, RETURNDATASIZE and RETURNDATACOPY."""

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
                g, a, ao, an, ro, rn = (self.st.pop(0) for _ in range(6))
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
            # one instruction of the base runner
            self._one()
            if self.end:
                return
        raise SystemExit(f"{self.name}: no stop")

    def _one(self):
        """One step (instruction or straight-line segment) of the base runner."""
        try:
            Piece.advance(self, -3, maxsteps=1)
        except SystemExit as e:
            if "no stop" not in str(e):
                raise

    def emit(self):
        lines = Piece.emit(self)
        # binders for the answers of the calls, hypotheses of the calls and copies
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
                # put them before the last hypothesis line (which carries the colon)
                if lines[k - 1].endswith(" :"):
                    lines[k - 1] = lines[k - 1][:-2]
                    extra[-1:] = [extra[-1] + " :"] if extra else []
                    if not extra:
                        lines[k - 1] += " :"
                lines[k:k] = extra
                break
        return lines




def gfollow(name, cd, calls, cuts, keep_from, final=False):
    conc = Conc3(cd, IMMS, calls)
    p = GPiece(f"{name}0", 0, [], "", conc)
    pieces = []
    for k, c in enumerate(cuts + [None]):
        if c is None and final:
            break
        p.advance(c if c is not None else -1)
        pieces.append(p)
        if p.end:
            break
        stk = [(t, v, v is not None and t == lit(v)) for t, v in p.st]
        nxt = GPiece(f"{name}{k + 1}", p.pc, stk, "", conc)
        nxt.st0 = list(nxt.st)
        nxt.rdsv = getattr(p, "rdsv", None)
        p = nxt
    return pieces[keep_from:]


DIG = bytes(range(32))
CD = verify_input(blob_ok(), DIG, bytes(3309))
W1 = (1).to_bytes(32, "big")
H192 = bytes(range(192))
Z3080 = bytes(3080)
CUTS = [722, 865, 947, 749, 2063, 2099, 2128, 2159, 2190, 2223]
DOC = {
    "gHdrOk": "The header check passes (all 36 length words are 32, the word of tr is 64): back to `verify` at 749.",
    "gHint": "`verify` builds the transcript (98 bytes: tr scratch, 0, 0, the digest) and enters `_verifyTranscript65`; "
             "`decode` copies the 93 bytes of the signature from 3216 on (the last 32 bytes of z and the hints) above the "
             "free pointer and calls the forward kernel on them (hint mode).",
    "gHintBad": "The answer of the hint call is not 192 bytes: it is the 32-byte word 1 (`verifyMarker`), so `decode` "
                "returns 0 and `verify` returns the failure word 0xffffffff‖0^28.",
    "gZBad": "The answer of the forward call on a response polynomial is not 3080 bytes: it is the 32-byte word 1 "
             "(`verifyMarker`), so `decode` returns 0 and `verify` returns the failure word 0xffffffff‖0^28.",
    "gZ1": "The hint call answered 192 bytes: `decode` copies c~ and z (3248 bytes) and calls the forward kernel on "
           "the 644 bytes of response polynomial 0.",
    "gZ": "The previous forward call answered 3080 bytes: the forward call on the next response polynomial.",
    "gDec": "The fifth forward call answered 3080 bytes: `decode` reserves the arena, writes the length 48 of the "
            "challenge, returns its slot; `_prepareChallenge65` calls the helper on c~ (48 bytes).",
}
PIECES = []


def keep(ps, names):
    for p, nm in zip(ps, names):
        if nm is None:
            continue
        p.name = nm
        p.doc = DOC[nm.rstrip("0123456789")] if nm.rstrip("0123456789") in DOC else DOC[nm]
        PIECES.append(p)


ps = gfollow("a", CD, [W1], CUTS[:5], 0)
keep(ps, [None, None, None, "gHdrOk", "gHint", "gHintBad"])
for k in range(1, 6):
    ps = gfollow("b", CD, [H192] + [Z3080] * (k - 1) + [W1], CUTS[:5 + k], 0)
    names = [None] * (5 + k) + [f"gZBad{k}"]
    names[4 + k] = f"gZ{k}"
    keep(ps, names)
ps = gfollow("c", CD, [H192] + [Z3080] * 5 + [bytes(136)], CUTS + [2417], 0, final=True)
keep(ps, [None] * 10 + ["gDec"])

HDR = ("attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword "
       "writeMem readMem grow")
GEN = "   Generated by tools/l12g_gen.py from tests/generic/ZKNOX_dilithium65.bin-runtime. Do not edit."
code = ["/- SPDX-License-Identifier: MIT", GEN,
        "   The straight-line segments of the generic ML-DSA-65 verifier on the paths of L12g/Paths.lean. -/",
        "import L12.Base65", "set_option autoImplicit false", "", "namespace L12g",
        "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L12", "", HDR, ""]
for pc in sorted(SEG):
    code += [l.replace("wireSlice", "v65Slice") for l in seg_lean(pc)]
code += ["end L12g", ""]
paths = ["/- SPDX-License-Identifier: MIT", GEN,
         "   Pieces of the accept path of verify(bytes,bytes32,bytes) of the generic ML-DSA-65 verifier, with the calls",
         "   of the frame (STATICCALL, RETURNDATASIZE, RETURNDATACOPY). -/",
         "import L12g.Code", "set_option autoImplicit false", "", "namespace L12g",
         "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L12", "", HDR, ""]
for p in PIECES:
    paths += p.emit()
paths += ["end L12g", ""]
OUT = {"L12g/Code.lean": swo_expand("\n".join(code)), "L12g/Paths.lean": "\n".join(paths)}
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
    print("l12g_gen: " + ("DIFFERENT" if bad else "all files match"))
    sys.exit(bad)
print(f"wrote {len(OUT)} files: {len(SEG)} segments, {len(PIECES)} pieces")
