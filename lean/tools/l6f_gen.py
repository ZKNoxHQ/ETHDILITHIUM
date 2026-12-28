#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L6f: the pieces of `_expand` for wire keys of mode 1 (t1 in the 10-bit form of FIPS 204, transformed on chain
by the inlined `nttFwWire`), on the pinned runtime tests/wire/ZKNOX_mldsa_wire.bin-runtime, in the style of
tools/wire_dgen.py (whose machinery this script loads: the part before its scenarios).

Run from the root of the Lake project. Writes

L6f/MCode.lean: the straight-line segments of these pieces that Wire/Code.lean, Wire/VCode.lean and L6c/DCode.lean
  do not hold.
L6f/MP/<piece>.lean: one theorem per piece:
  * wM1D{44,65,87}: `_expand` from 4625, mode 1, a mask with a clear bit (rho in the state template), up to the first
    visit of the head of the loop over t1 at 6932 (the table _TW_WIRE written at 0x160 on the way);
  * wM1F{44,65,87}: the same with a full mask (no rho);
  * wM1Exit: the exit of the loop over t1 (6940) up to the head of the loop over A (5511).

With --check, compare instead of writing.
"""
import random
import re
import sys
from pathlib import Path

ROOT = Path.cwd()
_src = (ROOT / "tools/wire_dgen.py").read_text()
_mark = "# ------------------------------------------------------------------ scenarios"
_head = _mark.join(_src.split(_mark)[:-1])
# the concrete run of wire_dgen stops at the first MULMOD (nttFwWire): add it
_old = "        elif o == 0x15:\n            st.append(int(st.pop() == 0))\n"
assert _head.count(_old) == 1
_head = _head.replace(_old, "        elif o == 0x09:\n            a, b, n = st.pop(), st.pop(), st.pop()\n"
                      "            st.append((a * b) % n if n else 0)\n" + _old)
_G = {"__name__": "wire_dgen_head"}
exec(compile(_head, "tools/wire_dgen.py", "exec"), _G)
globals().update({k: v for k, v in _G.items() if not k.startswith("_")})

OLD_SEGS |= set(int(m) for m in re.findall(r"^def s(\d+) ", (ROOT / "L6c/DCode.lean").read_text(), re.M))

LEVELS = {44: (4, 4, 0x40), 65: (6, 5, 0x80), 87: (8, 7, 0xC0)}
EXPAND = 0xf7c01dce
IMMS = {"v44": 0x4444, "v65": 0x6565, "v87": 0x8787, "h44": 0x1444, "h65": 0x1565, "h87": 0x1787}
_G["IMMS"] = IMMS


def pad32(b):
    return b + b"\0" * ((-len(b)) % 32)


def abi_bytes_call(sel, key):
    return sel.to_bytes(4, "big") + (32).to_bytes(32, "big") + len(key).to_bytes(32, "big") + pad32(key)


def m1_key(lv, full, rnd):
    """A wire key of mode 1, all of A explicit (a clear bit of the mask with a count byte 1 for polynomial 0 when
    `full` is false)."""
    k, l, b0 = LEVELS[lv]
    nA = k * l
    m = (nA + 7) // 8
    mask = (1 << nA) - 1 - (0 if full else 1)
    out = bytes([b0 | 1]) + mask.to_bytes(m, "big") + (b"" if full else bytes(rnd.randrange(256) for _ in range(32)))
    out += bytes(rnd.randrange(256) for _ in range(64 + 320 * k))
    for f in range(nA):
        if f == 0 and not full:
            out += bytes([255]) + bytes(rnd.randrange(256) for _ in range(23 * 32))
        else:
            out += bytes(rnd.randrange(256) for _ in range(736))
    return out


BYTE0 = "(if 0 < 32 then (cdword E.toEnv.cd y0) / 256 ^ (31 - 0) % 256 else 0)"


def lev_tf(lv, full):
    k, l, _ = LEVELS[lv]
    nA = k * l
    m = (nA + 7) // 8
    tf = [(lambda t: t.startswith(f"(wmul (wshr 6 {BYTE0})"), str({44: 1, 65: 2, 87: 3}[lv]), "hlev"),
          (lambda t: t == f"(wand {BYTE0} 63)", "1", "hmode")]
    if full:
        tf.append((lambda t, sh=256 - 8 * m: t == f"(wshr {sh} (wshl 8 (cdword E.toEnv.cd y0)))",
                   lit((1 << nA) - 1), "hmask"))
    return tf


_r = random.Random(16)
PIECES = []
for lv in LEVELS:
    for full in (False, True):
        nm = f"wM1{'F' if full else 'D'}{lv}"
        key = m1_key(lv, full, _r)
        PIECES.append(dabstract(nm, abi_bytes_call(EXPAND, key), 4625, [6932],
                                f"_expand, ML-DSA-{lv}, mode 1, " + ("mask full" if full else
                                "a mask with a clear bit (rho in the state template)") +
                                ", a key of any length that holds t1: up to the head of the loop over t1 (6932), "
                                "with the table _TW_WIRE written at 0x160.", memdef=False,
                                memfacts={64: (128, "hm64")}, tf=lev_tf(lv, full), trim=False))
KEYX = m1_key(44, True, _r)
PIECES.append(dabstract("wM1Exit", abi_bytes_call(EXPAND, KEYX), 6940, [5511],
                        "The exit of the loop over t1 in mode 1 (i = k at 6940): up to the head of the loop over A.",
                        memdef=False))

if __name__ == "__main__" and "--explore" in sys.argv:
    for p in PIECES:
        print("\n".join(p.emit()))
    sys.exit(0)

# ------------------------------------------------------------------ the memory at 6932, restated
def parse_term(s, i=0):
    while s[i] == ' ':
        i += 1
    if s[i] == '(':
        i += 1
        items = []
        while True:
            while s[i] == ' ':
                i += 1
            if s[i] == ')':
                return items, i + 1
            n, i = parse_term(s, i)
            items.append(n)
    j = i
    while j < len(s) and s[j] not in ' )':
        j += 1
    return s[i:j], j


def show(n):
    if isinstance(n, str):
        return n
    out = ""
    for x in n:
        t = show(x)
        out += t if (not out or t.startswith(".")) else " " + t
    return "(" + out + ")"


def mem_chain(n):
    out = []
    while isinstance(n, list) and n and n[0] in ("mstore", "writeMem"):
        out.append((n[0], show(n[2]), show(n[3:]) [1:-1]))
        n = n[1]
    return show(n), list(reversed(out))


def build(base, ops):
    t = base
    for k, a, v in ops:
        t = f"({k} {t} {a} {v})"
    return t


def restate(p, lv, full):
    """The memory of the piece at 6932 as preM1 (the prefix, the table as `mstores _ twList`, the free memory
    pointer), the template (`tplMemRaw1`, mask with a clear bit) and the length word and the bytes of tr."""
    node, _ = parse_term(p.mem)
    base, ops = mem_chain(node)
    assert base == "mem"
    i0 = next(i for i, o in enumerate(ops) if o[:2] == ("mstore", "320"))
    assert ops[i0][2] == "0xa00"
    tw = ops[i0:i0 + 81]
    assert [int(a, 0) for _, a, _ in tw] == [0x140] + [0x160 + 32 * j for j in range(80)]
    assert int(tw[1][2], 0) == TWW[0] and all(int(v, 0) == TWW[j] for j, (_, _, v) in enumerate(tw[1:]))
    pre = f"(mstore (mstores {build('mem', ops[:i0])} twList) {ops[i0 + 81][1]} {ops[i0 + 81][2]})"
    assert ops[i0 + 81][1] == "64"
    rest = ops[i0 + 82:]
    if full:
        assert len(rest) == 2
        mem = pre
        rho = None
    else:
        assert len(rest) == 8 and rest[0][:2] == ("writeMem", "0xe80")
        assert [a for _, a, _ in rest[1:6]] == ["0xe80", "0xea0", "0xec0", "0xee0", "0x1100"]
        m = re.search(r"cdword E\.toEnv\.cd (\(wadd 1 \(wadd y0 \d+\)\))", rest[1][2])
        rho = m.group(1)
        mem = f"(tplMemRaw1 PRE E.toEnv.cd E.cdsize {rho})"
        rest = rest[6:]
    (k1, trw, v1), (k2, tra, trb) = rest
    assert (k1, v1, k2) == ("mstore", "64", "writeMem")
    return pre, mem, trw, tra, trb


TWW = [int(x, 16) for x in re.findall(r"0x[0-9a-f]+", (ROOT / "L6e/Code.lean").read_text().split(
    "def twWords : List Nat := [")[1].split("]")[0])]
assert len(TWW) == 80

HDR = "attribute [local irreducible] wadd wmul wsub wmod wmulmod wand wor wxor wshl wshr wslt mstore wordAt cdword " \
      "writeMem readMem grow"
code = ["/- SPDX-License-Identifier: MIT",
        "   Generated by tools/l6f_gen.py from tests/wire/ZKNOX_mldsa_wire.bin-runtime. Do not edit.",
        "   The straight-line segments of the mode-1 pieces of `_expand` that Wire/Code.lean, Wire/VCode.lean and",
        "   L6c/DCode.lean do not hold. -/",
        "import L6c.DCode", "", "set_option autoImplicit false", "", "namespace MLDSA.KS.Wire",
        "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3", "", HDR, ""]
for pc in sorted(SEG):
    if pc not in OLD_SEGS:
        code += [""] + seg_lean(pc)
code += ["end MLDSA.KS.Wire", ""]
OUT = {"L6f/MCode.lean": swo_expand("\n".join(code))}
for p in PIECES:
    lines = p.emit()
    extra = []
    if p.name != "wM1Exit":
        lv = int(p.name[-2:])
        full = p.name[3] == "F"
        pre, mem, trw, tra, trb = restate(p, lv, full)
        used = sorted(set(re.findall(r"\by\d+\b", pre)), key=lambda v: int(v[1:]))
        pname = f"preM1{'F' if full else 'D'}{lv}"
        pcall = f"({pname} E mem v44 v65 v87 h44 h65 h87{''.join(' ' + u for u in used)})"
        newmem = f"(writeMem (mstore {mem.replace('PRE', pcall) if not full else pcall} {trw} 64) {tra} {trb})"
        stmt = "\n".join(lines)
        i = stmt.index(f"theorem {p.name} ")
        j = stmt.index(":= by", i)
        head = stmt[i:j].replace(f"theorem {p.name} ", f"theorem {p.name}' ")
        assert head.count(p.mem) == 1
        head = head.replace(p.mem, newmem)
        hyps = [h for _, (_, h) in sorted(p.ctx.memfacts.items())] + list(p.ctx.tf_used) + [h for h, _ in p.hyps]
        extra = [f"/-- The memory before the table and the template (`{p.name}`). -/",
                 f"def {pname} (E : Env3) (mem : Nat → Nat) (v44 v65 v87 h44 h65 h87 : Nat)"
                 + (f" ({' '.join(used)} : Nat)" if used else "") + " : Nat → Nat :=", f"  {pre}", "",
                 f"/-- `{p.name}` with the memory restated: the table `twList`"
                 + ("" if full else ", the template `tplMemRaw1`") + ", tr. -/",
                 head + ":=", f"  {p.name} E v44 v65 v87 h44 h65 h87 C {' '.join(p.vars)} S mem rds buf {' '.join(hyps)}",
                 ""]
    OUT[f"L6f/MP/{p.name}.lean"] = "\n".join([
        "/- SPDX-License-Identifier: MIT",
        "   Generated by tools/l6f_gen.py from tests/wire/ZKNOX_mldsa_wire.bin-runtime. Do not edit.",
        f"   The piece `{p.name}` (see tools/l6f_gen.py). -/",
        "import L6f.MCode", "import L6f.Mem", "", "set_option autoImplicit false", "", "namespace MLDSA.KS.Wire",
        "open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L6f", "", HDR, ""] + lines +
        extra + ["end MLDSA.KS.Wire", ""])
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
    print("l6f_gen: " + ("DIFFERENT" if bad else "all files match"))
    sys.exit(bad)
print(f"wrote {len(OUT)} files: {len([p for p in SEG if p not in OLD_SEGS])} new segments, {len(PIECES)} pieces")
