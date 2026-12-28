#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L6b: the pieces of `verify(bytes,bytes32,bytes)`, of `setKey(bytes)` and of the reject paths of the wire
front end, on the pinned bytecode, in the style of tools/wire_gen.py (whose machinery this script loads:
the part of wire_gen.py before its scenarios).

Run from the root of the Lake project. Writes

MLDSA/KS/Wire/VCode.lean: the straight-line segments of these paths that Wire/Code.lean does not hold
  (same names `s<pc>`, `k<pc>`, `r<pc>`; a segment is determined by its pc).
MLDSA/KS/Wire/VPaths.lean: one theorem per piece.

New instructions handled here (they end a piece or are one step of it):
  KECCAK256 (0x20) and STATICCALL (0xfa) end a piece (the composition in Lean applies `run5_keccak` of
  Wire/Evm5.lean and `run_call` of Evm4); RETURNDATASIZE (0x3d) is `run_rdsize`; RETURNDATACOPY (0x3e) is
  `run_rdcopy`, with its bound on the return data as a hypothesis.

With --check, compare instead of writing.
"""
import copy
import re
import sys
from pathlib import Path

ROOT = Path.cwd()
_src = (ROOT / "tools/wire_gen.py").read_text()
_head = _src.split("# ------------------------------------------------------------------ scenarios")[0]
_g = {"__name__": "wire_gen_head"}
exec(compile(_head, "tools/wire_gen.py", "exec"), _g)
globals().update({k: v for k, v in _g.items() if not k.startswith("__")})

_closed0 = _g["closed"]


def closed(t):
    """wire_gen's `closed`, where the return data size and buffer of the frame are variables too."""
    return _closed0(t) and not re.search(r"\b(rds|buf)\b", t)


_g["closed"] = closed

OLD_SEGS = set(int(m) for m in re.findall(r"^def s(\d+) ", (ROOT / "MLDSA/KS/Wire/Code.lean").read_text(), re.M))


class VPiece(Piece):
    """A piece that also runs RETURNDATASIZE and RETURNDATACOPY, and stops at KECCAK256 and STATICCALL.
    In a scout (`self.scout`), KECCAK256 and STATICCALL run on concrete values."""
    scout = False

    def advance(self, stop, maxsteps=100000):
        first = True
        for _ in range(maxsteps):
            if self.pc == stop and not first:
                return
            first = False
            pc = self.pc
            o = run[pc]
            if pc not in IMM and o in (0x20, 0xFA):
                if not self.scout:
                    raise SystemExit(f"{self.name}: {o:#x} at {pc} is not the stop {stop}")
                if o == 0x20:
                    a, n_ = self.st.pop(0), self.st.pop(0)
                    self.st.insert(0, ("kh", 0x1234))
                else:
                    g, a, ao, an, ro, rn = [self.st.pop(0) for _ in range(6)]
                    out = self.conc.reply
                    self.conc.mem[ro[1]:ro[1] + min(rn[1], len(out))] = out[:rn[1]]
                    self.conc.rds = len(out) if self.conc.ok else 0
                    self.st.insert(0, ("ok", 1 if self.conc.ok else 0))
                self.pc += 1
                continue
            if pc not in IMM and o == 0x3D:
                self.steps.append(f"run_trans s (run_rdsize E {pc} {pc + 1} rfl _ _ _ _ {byte_fact(pc, o)})")
                self.st.insert(0, (self.rds, self.conc.rds))
                self.pc += 1
                continue
            if pc not in IMM and o == 0x3E:
                d, off, n_ = self.st.pop(0), self.st.pop(0), self.st.pop(0)
                h = f"hrd{pc}"
                self.hyps.append((h, f"{off[0]} + {n_[0]} ≤ {self.buf}.length"))
                self.steps.append(f"run_trans s (run_rdcopy E {pc} {pc + 1} rfl _ _ _ _ _ _ _ {byte_fact(pc, o)} {h})")
                self.mem = f"(writeMem {self.mem} {d[0]} (({self.buf}.drop {off[0]}).take {n_[0]}))"
                self.ctx.memlog.append(("wm", d[0], d[1], n_[1], False))
                self.pc += 1
                continue
            self._one(pc)
            if self.end:
                return
        raise SystemExit(f"{self.name}: no stop")

    def _one(self, pc):
        """One step of Piece.advance (the code of wire_gen.py, unchanged in substance)."""
        if pc in IMM:
            nm = IMM[pc]
            self.steps.append(f"run_trans s (run_imm E {pc} {pc + 33} rfl {nm} {IMMLT[nm]} _ _ _ _ C.i{pc})")
            self.st.insert(0, (nm, self.conc.imms[nm]))
            self.pc += 33
            return
        o = run[pc]
        if o not in SINGLE:
            size, nvar, ins = segment(pc)
            k0 = len(self.ctx.subs)
            rst, rmem = execute(ins, self.st, self.mem)
            self.st, self.mem = execute(ins, self.st, self.mem, conc=self.conc, ctx=self.ctx)
            holes = " ".join(["_"] * (nvar + 2))
            self.steps.append(f"run_trans s (run_segW C {pc} s{pc} {size} k{pc} {pc + size} rfl _ _ _ _ _ _ "
                              f"(r{pc} E {holes}))")
            text = " ".join(t for t, _ in rst) + " " + rmem
            for lhs, rhs, proof in self.ctx.subs[k0:]:
                if lhs in text:
                    if proof.startswith("by "):
                        self.nsub += 1
                        self.steps.append(f"RAW have e{self.nsub} : {lhs} = {rhs} := {proof}")
                        self.steps.append(f"RAW rw [e{self.nsub}] at s")
                    else:
                        self.steps.append(f"RAW rw [{proof}] at s")
                    text = text.replace(lhs, rhs)
            assert text == " ".join(t for t, _ in self.st) + " " + self.mem, (self.name, pc)
            self.pc += size
            return
        if o == 0x5B:
            self.steps.append(f"run_trans s (run_jumpdest E {pc} {pc + 1} rfl _ _ _ _ {byte_fact(pc, o)})")
            self.pc += 1
        elif o == 0x56:
            d = self.st.pop(0)
            if d[0] != lit(d[1]) and d[0].startswith("y") and d[0][1:].isdigit():
                raise JumpVar(d[0])
            assert d[0] == lit(d[1]), (self.name, pc, d)
            self.steps.append(f"run_trans s (run_jump E {pc} {d[1]} _ _ _ _ {byte_fact(pc, o)} {jd_fact(d[1])})")
            self.pc = d[1]
        elif o == 0x57:
            d, c = self.st.pop(0), self.st.pop(0)
            assert d[0] == lit(d[1]), (self.name, pc, d)
            take = c[1] != 0
            if closed(c[0]):
                proof = "(by decide +kernel)"
            else:
                h = f"hb{pc}"
                k = sum(1 for x in self.hyps if x[0] == h or x[0].startswith(h + "_"))
                h = h if k == 0 else f"{h}_{k}"
                self.hyps.append((h, f"{c[0]} {'≠' if take else '='} 0"))
                proof = h
            if take:
                self.steps.append(f"run_trans s (run_jumpi_yes E {pc} {d[1]} _ _ _ _ _ {byte_fact(pc, o)} {proof} "
                                  f"{jd_fact(d[1])})")
                self.pc = d[1]
            else:
                self.steps.append(f"run_trans s (run_jumpi_no E {pc} {pc + 1} rfl _ _ _ _ _ _ {byte_fact(pc, o)} "
                                  f"{proof})")
                self.pc += 1
        elif o == 0xF3 or o == 0xFD:
            a, n_ = self.st[0], self.st[1]
            k = "ret" if o == 0xF3 else "rev"
            e = "end_return" if o == 0xF3 else "end_revert"
            self.end = (f"(.{k} (readMem {self.mem} {a[0]} {n_[0]}))",
                        f"run_end s ({e} E {pc} _ _ _ _ _ _ {byte_fact(pc, o)})")
        else:
            raise SystemExit(f"{self.name}: opcode {o:#x} at {pc}")


class VConc(Conc):
    def __init__(self, cd, imms, reply=b"", ok=True):
        super().__init__(cd, imms)
        self.reply, self.ok, self.rds = reply, ok, 0


def vfollow(name, cd, cuts, doc, final=None, reply=b"", ok=True):
    """As wire_gen.follow, with VPiece. A cut (pc, opts) may give `memfacts`, `tf` and `keep`."""
    conc = VConc(cd, IMMS, reply, ok)
    p = VPiece(f"{name}0", 0, [], doc, conc)
    pieces = []
    for k, c in enumerate(cuts + [None]):
        if c is None and final:
            break
        opts = {}
        if isinstance(c, tuple):
            c, opts = c
        p.advance(c if c is not None else -1)
        pieces.append(p)
        if p.end:
            break
        keep = opts.get("keep", ())
        stk = [(t, v, (v is not None and t == lit(v)) or i in keep) for i, (t, v) in enumerate(p.st)]
        nxt = VPiece(f"{name}{k + 1}", p.pc, stk, doc, conc, opts.get("memfacts"), opts.get("tf"))
        nxt.st0 = list(nxt.st)
        p = nxt
    return pieces


def vabstract(name, cd, start, occ, stop, doc, keep=(), reply=b"", ok=True, memdef=True, tf=None, memfacts=None):
    """As wire_gen.abstract: the piece from the `occ`-th visit of `start` to `stop`, on a stack of variables."""
    conc = VConc(cd, IMMS, reply, ok)
    p = VPiece("scout", 0, [], "", conc)
    p.scout = True
    for _ in range(occ):
        p.advance(start)
    base_st, base_conc = list(p.st), conc
    keep = set(keep)
    while True:
        c2 = copy.deepcopy(base_conc)
        stk = [(t, v, i in keep) for i, (t, v) in enumerate(base_st)]
        q = VPiece(name, start, stk, doc, c2, memfacts, tf)
        try:
            q.advance(stop)
            q.memdef = memdef
            return q
        except JumpVar as e:
            idx = int(e.var[1:])
            pos = [i for i, (t, v, k) in enumerate(stk) if not k]
            keep.add(pos[idx])


# ------------------------------------------------------------------ scenarios
IMMS = {"v44": 0x4444, "v65": 0x6565, "v87": 0x8787, "h44": 0x1444, "h65": 0x1565, "h87": 0x1787}


def abi_bytes_call(sel, key):
    return sel.to_bytes(4, "big") + (32).to_bytes(32, "big") + len(key).to_bytes(32, "big") + pad32(key)


EXPAND, SETKEY, VERIFY = 0xf7c01dce, 0x218ebfa3, 0x024ad318
LEVELS = {44: (4, 4, 0x40), 65: (6, 5, 0x80), 87: (8, 7, 0xC0)}
import random as _random
_r = _random.Random(7)


def explicit_key(lv):
    k, l, b0 = LEVELS[lv]
    nA = k * l
    m = (nA + 7) // 8
    return bytes([b0]) + ((1 << nA) - 1).to_bytes(m, "big") + bytes(_r.randrange(256) for _ in range(64 + (k + nA) * 736))


def pad32(b):
    return b + b"\0" * ((-len(b)) % 32)


def verify_cd(key, h, sig):
    """verify(bytes key, bytes32 hash, bytes sig), canonical ABI encoding."""
    head = VERIFY.to_bytes(4, "big")
    off_sig = 96 + 32 + len(pad32(key))
    body = (96).to_bytes(32, "big") + h + off_sig.to_bytes(32, "big")
    body += len(key).to_bytes(32, "big") + pad32(key) + len(sig).to_bytes(32, "big") + pad32(sig)
    return head + body


def setkey_cd(key):
    return SETKEY.to_bytes(4, "big") + (32).to_bytes(32, "big") + len(key).to_bytes(32, "big") + pad32(key)


BYTE0 = "(if 0 < 32 then (cdword E.toEnv.cd y0) / 256 ^ (31 - 0) % 256 else 0)"
SIGLEN = 2420
HASH = bytes(range(32))
REPLY_OK = (VERIFY << 224).to_bytes(32, "big")

PIECES = []
CDV = {}
for lv, (k, l, b0) in LEVELS.items():
    nA = k * l
    m = (nA + 7) // 8
    key = explicit_key(lv)
    cd = verify_cd(key, HASH, bytes(_r.randrange(256) for _ in range(SIGLEN)))
    CDV[lv] = cd
    tf = [(lambda t: t.startswith(f"(wmul (wshr 6 {BYTE0})"), str({44: 1, 65: 2, 87: 3}[lv]), "hlev"),
          (lambda t: t == f"(wand {BYTE0} 63)", "0", "hmode"),
          (lambda t, sh=256 - 8 * m: t == f"(wshr {sh} (wshl 8 (cdword E.toEnv.cd y0)))",
           lit((1 << nA) - 1), "hmask")]
    PIECES += vfollow(f"wVer{lv}_", cd, [(4625, {"memfacts": {64: (128, "hm64")}, "tf": tf, "keep": (1,)}), 6868],
                      f"verify(bytes,bytes32,bytes), ML-DSA-{lv}, mode 0 (t1 in 23-bit fields), all polynomials "
                      f"of A explicit.", True)
    if lv == 44:
        PIECES.append(vabstract("wSetExit", setkey_cd(key), 5511, 1 + nA, -1,
                                "The end of the loop over A in setKey(bytes): the key ends with its last polynomial; "
                                "setKey returns the key."))
        PIECES += vfollow(f"wSet{lv}_", setkey_cd(key), [(4625, {"memfacts": {64: (128, "hm64")}, "tf": tf,
                                                                   "keep": (1, 3)}), 6868],
                          f"setKey(bytes), ML-DSA-{lv}, mode 0, all polynomials of A explicit.", True)

cd44 = CDV[44]
PIECES.append(vabstract("wVExit", cd44, 5511, 17, 1340,
                        "The end of the loop over A in verify: the key ends with its last polynomial; verify writes "
                        "the call frame of the verifier and the signature, up to KECCAK256 of the expanded key."))
PIECES.append(vabstract("wVHash", cd44, 1341, 1, 1348,
                        "verify after KECCAK256: up to the STATICCALL of the verifier.", memdef=False))
PIECES.append(vabstract("wVRet", cd44, 1349, 1, -1,
                        "verify after the call: the call succeeded with 32 bytes; return the first word of the reply "
                        "and the hash of the expanded key.", reply=REPLY_OK, memdef=False))
PIECES.append(vabstract("wVLen", cd44, 1349, 1, -1,
                        "verify after the call: the call succeeded with a reply of another size than 32 bytes; "
                        "revert with VerifierCallFailed().", reply=REPLY_OK + b"\0", memdef=False))
PIECES.append(vabstract("wVFail", cd44, 1349, 1, -1,
                        "verify after the call: the call failed; revert with its return data.", ok=False,
                        memdef=False))

# reject paths of _expand, from 4625 (any entry point)
KEY44 = explicit_key(44)
CDE = abi_bytes_call(EXPAND, KEY44)
HDRB = {44: bytes([0x40, 0xff, 0xff]), 65: bytes([0x80, 0x3f, 0xff, 0xff, 0xff]), 87: bytes([0xC0]) + b"\xff" * 7}


def lev_tf(lv, mode=True, mask=True):
    k, l, _ = LEVELS[lv]
    nA = k * l
    m = (nA + 7) // 8
    tf = [(lambda t: t.startswith(f"(wmul (wshr 6 {BYTE0})"), str({44: 1, 65: 2, 87: 3}[lv]), "hlev")]
    if mode:
        tf.append((lambda t: t == f"(wand {BYTE0} 63)", "0", "hmode"))
    if mask:
        tf.append((lambda t, sh=256 - 8 * m: t == f"(wshr {sh} (wshl 8 (cdword E.toEnv.cd y0)))",
                   lit((1 << nA) - 1), "hmask"))
    return tf


PIECES.append(vabstract("wRejLevel", abi_bytes_call(EXPAND, bytes([0x00]) + KEY44[1:]), 4625, 1, -1,
                        "_expand with a level (bits 6 and 7 of the mode; 0 for an empty key) other than 1, 2, 3: "
                        "revert with BadWireKey().", memdef=False, memfacts={64: (128, "hm64")}))
for lv in LEVELS:
    hb = HDRB[lv]
    PIECES.append(vabstract(f"wRejMode{lv}", abi_bytes_call(EXPAND, bytes([hb[0] | 2]) + hb[1:] + b"\x11" * 100),
                            4625, 1, -1, f"_expand, level of ML-DSA-{lv}, with a zero verifier or a mode above 1: "
                            "revert with BadWireKey().", memdef=False, memfacts={64: (128, "hm64")},
                            tf=lev_tf(lv, mode=False, mask=False)))
    PIECES.append(vabstract(f"wRejLen{lv}", abi_bytes_call(EXPAND, hb + b"\x11" * 100), 4625, 1, -1,
                            f"_expand, ML-DSA-{lv}, mode 0, mask full: t1 ends past the key; revert with "
                            "BadWireKey().", memdef=False, memfacts={64: (128, "hm64")}, tf=lev_tf(lv)))
    k, l, _ = LEVELS[lv]
    PIECES.append(vabstract(f"wExpS{lv}", abi_bytes_call(EXPAND, explicit_key(lv) + b"\x01"), 4625, 1, 6868,
                            f"_expand, ML-DSA-{lv}, mode 0, mask full, a key of any length that holds t1: "
                            "up to the loop over t1.", memdef=False, memfacts={64: (128, "hm64")}, tf=lev_tf(lv)))
PIECES.append(vabstract("wRejMask65", abi_bytes_call(EXPAND, bytes([0x80, 0x7f, 0xff, 0xff, 0xff]) + b"\x11" * 6000),
                        4625, 1, -1, "_expand, ML-DSA-65, mode 0, mask above 2^30 - 1: revert with BadWireKey().",
                        memdef=False, memfacts={64: (128, "hm64")}, tf=lev_tf(65, mask=False)))
# the end check after the loop over A
PIECES.append(vabstract("wRejEnd", abi_bytes_call(EXPAND, KEY44 + b"\x01"), 5511, 17, -1,
                        "The end of the loop over A when the key does not end with its last polynomial: revert "
                        "with BadWireKey().", memdef=False))

# ------------------------------------------------------------------ output
HDR = "attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword " \
      "writeMem readMem grow"
code = ["/- SPDX-License-Identifier: MIT",
        "   Generated by tools/wire_vgen.py from tests/wire/ZKNOX_mldsa_wire.bin-runtime. Do not edit.",
        "   The straight-line segments of verify, setKey and the reject paths that Wire/Code.lean does not hold. -/",
        "import MLDSA.KS.Wire.Code", "", "namespace MLDSA.KS.Wire",
        "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3", "", HDR, ""]
for pc in sorted(SEG):
    if pc not in OLD_SEGS:
        code += [""] + seg_lean(pc)
code += ["end MLDSA.KS.Wire", ""]
paths = ["/- SPDX-License-Identifier: MIT",
         "   Generated by tools/wire_vgen.py from tests/wire/ZKNOX_mldsa_wire.bin-runtime. Do not edit.",
         "   Pieces of verify(bytes,bytes32,bytes), setKey(bytes) and of the reject paths of the wire front end. -/",
         "import MLDSA.KS.Wire.VCode", "", "namespace MLDSA.KS.Wire",
         "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4", "", HDR, ""]
for p in PIECES:
    paths += p.emit()
paths += ["end MLDSA.KS.Wire", ""]

OUT = {"MLDSA/KS/Wire/VCode.lean": swo_expand("\n".join(code)), "MLDSA/KS/Wire/VPaths.lean": "\n".join(paths)}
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
    print("wire_vgen: " + ("DIFFERENT" if bad else "all files match"))
    sys.exit(bad)
print(f"wrote {len(OUT)} files: {len([p for p in SEG if p not in OLD_SEGS])} new segments, {len(PIECES)} pieces")
