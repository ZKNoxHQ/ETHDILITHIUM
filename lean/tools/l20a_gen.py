#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L20a: generate L20a/Data.lean, the tail glue of DFQ44G3 and DFQ44G2 (the slab key layout of ML-DSA-44 in the
Bogota profile, one key contract), from tail/tailgen.py, tail/layout.py and tail/kernels.py, and check it against
artifacts/DFQ44G3.bin and artifacts/DFQ44G2.bin.

Run from bench/key-specific (KSROOT). With --check, compare with the committed file instead of writing.

Data.lean:
  glue44G3   runtime bytes [50156, 50444) of DFQ44G3: the glue of tailgen.tail(layout(44, 'G', 'slabs', 3))
  glue44G2   runtime bytes [49603, 49891) of DFQ44G2: the same glue, linked at 49603 (gen 2)
Checked here (Lean re-checks every byte it uses on the runtime images of L19e, by decide):
  * both tails are tailgen's tail linked at T0 (G3: 50156, G2: 49603 = 50156 - 553): the glue (288 bytes), then the
    inlined inverse at T0 + 288, which is 0x5b ++ kernels.inverse_inline(44, ZS + row0, pack=True) (it ends with
    SWAP16 JUMP), the same bytes in G2 and G3; the tail ends at T0 + 8033 (58189 in G3);
  * the glue is the block structure that L20a/Glue.lean decides (glueOK44): the terminal call (10240 bytes at
    ZS = 3264 to 8704 bytes at ZS), the key contract call (8704 bytes at ZS, 8288 bytes at ZS + 32), row 0 (mask
    3136 to 2072, return label on the stack, jump to the inverse), three row blocks of 33 bytes (w1 row r to
    2496 + 192 r, mask r + 1, one MCOPY of row r + 1 over row 0, return label), the final block (w1 row 3 to 3072,
    marker word FACE6504 at 2400, helper on [2400, 3264) answering 136 bytes, 32 of them to 0, compare with c~ at
    2208, replies 2272 / 2304), and the revert block;
  * the memory map: P = 2432, MASKS = 3136, ZS = 3264, one key contract at slot 2336, row r of the key contract at
    ZS + 32 + 2080 r, the row-0 word of quartet n at ZS + 32 + 32 n.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
sys.path.insert(0, str(ROOT / "tail"))
import layout, tailgen, kernels  # noqa: E402

FORMAL = Path(__file__).resolve().parents[1]
T0 = {"DFQ44G3": (50156, 3), "DFQ44G2": (49603, 2)}
CTOR = 71


def lean_bytes(name, data, size=1024):
    chunks = [data[i:i + size] for i in range(0, len(data), size)]
    out = [f"def {name}c{k} : List Nat := [" + ", ".join(map(str, ch)) + "]" for k, ch in enumerate(chunks)]
    out.append(f"def {name} : List Nat := " + " ++ ".join(f"{name}c{k}" for k in range(len(chunks))))
    return out


def p2(v):
    return bytes([0x61]) + v.to_bytes(2, "big")


def call(rn, ro, an, ao, slot, ex, fail):
    b = p2(rn) + p2(ro) + p2(an) + p2(ao) + p2(slot) + bytes([0x51, 0x5A, 0xFA, 0x15, 0x3D])
    b += (bytes([0x60, ex]) if ex < 256 else p2(ex)) + bytes([0x18, 0x17]) + p2(fail) + bytes([0x57])
    return b


def expected_glue(t0):
    """The glue from its block description (what Lean decides), independently of tailgen."""
    fail, inv, differs = t0 + 275, t0 + 288, t0 + 264
    ret = lambda r: t0 + 74 + 33 * r
    g = bytes([0x5B])
    g += call(8704, 3264, 10240, 3264, 2144, 8704, fail)
    g += call(8288, 3296, 8704, 3264, 2336, 8288, fail)
    g += p2(3136) + bytes([0x51]) + p2(2072) + bytes([0x52]) + p2(ret(0)) + p2(inv) + bytes([0x56])
    for r in range(3):
        g += bytes([0x5B, 0x60, 192, 0x5F]) + p2(2496 + 192 * r) + bytes([0x5E])
        g += p2(3168 + 32 * r) + bytes([0x51]) + p2(2072) + bytes([0x52])
        g += p2(2048) + p2(3296 + 2080 * (r + 1)) + p2(3296) + bytes([0x5E])
        g += p2(ret(r + 1)) + p2(inv) + bytes([0x56])
    g += bytes([0x5B, 0x60, 192, 0x5F]) + p2(3072) + bytes([0x5E])
    g += bytes([0x7F]) + (0xFACE6504 << 224).to_bytes(32, "big") + p2(2400) + bytes([0x52])
    g += bytes([0x60, 32, 0x5F]) + p2(864) + p2(2400) + p2(2176) + bytes([0x51, 0x5A, 0xFA, 0x15, 0x3D])
    g += bytes([0x60, 136, 0x18, 0x17]) + p2(fail) + bytes([0x57])
    g += p2(2208) + bytes([0x51, 0x5F, 0x51, 0x18]) + p2(differs) + bytes([0x57])
    g += p2(2272) + bytes([0x51, 0x5F, 0x52, 0x60, 32, 0x5F, 0xF3])
    g += bytes([0x5B]) + p2(2304) + bytes([0x51, 0x5F, 0x52, 0x60, 32, 0x5F, 0xF3])
    g += bytes([0x5B, 0x63]) + (0x914D75C0).to_bytes(4, "big") + bytes([0x5F, 0x52, 0x60, 4, 0x60, 28, 0xFD])
    return g


def parts(name):
    t0, gen = T0[name]
    l = layout.layout(44, "G", key="slabs", gen=gen)
    assert (l["P"], l["MASKS"], l["ZS"], l["A_ROOT"], l["A_TERM"], l["A_HELPER"]) == (2432, 3136, 3264, 2336, 2144, 2176)
    assert (l["CT0"], l["RET_OK"], l["RET_FAIL"], l["ct"], l["w1"], l["K"]) == (2208, 2272, 2304, 32, 192, 4)
    s = l["slabs"]
    assert s["calls"] == [(0, 0, 8704, 32, 8288)], s["calls"]
    assert s["copies"] == [(32, 2080, 2048)] and not s["shared"]
    assert s["size"] == 51834 and s["term"] == [(0, 10240, 0, 8704)]
    assert s["row0"] == [32 + 32 * n for n in range(64)]
    zs = l["ZS"]
    a = tailgen.tail(l)
    labs = a.labels(0)
    assert labs == {"tail": 0, **{f"r{i}": 74 + 33 * i for i in range(4)}, "differs": 264, "fail": 275,
                    "inverse": 288}, labs
    rt = bytes.fromhex((ROOT / f"artifacts/{name}.bin").read_text().strip())[CTOR:]
    full = a.bytes(t0)
    assert rt[t0:t0 + len(full)] == full, name
    assert len(full) == 8033
    glue = full[:288]
    assert glue == expected_glue(t0), name
    inv = kernels.inverse_inline(44, lambda n: zs + s["row0"][n], True)
    assert inv.endswith(bytes([0x9F, 0x56])) and full[288:] == bytes([0x5B]) + inv, name
    return t0, list(glue), list(full[288:]), rt


def main():
    t3, g3, i3, rt3 = parts("DFQ44G3")
    t2, g2, i2, rt2 = parts("DFQ44G2")
    assert i3 == i2 and t3 - t2 == 553
    assert len(rt3) == 61082 and len(rt2) == 60529
    assert t3 + 288 + len(i3) == 58189
    d = ["/- SPDX-License-Identifier: MIT",
         "   Generated by tools/l20a_gen.py from tail/tailgen.py (layout(44, 'G', 'slabs')) and checked against",
         "   artifacts/DFQ44G3.bin and artifacts/DFQ44G2.bin. Do not edit. -/",
         "", "set_option autoImplicit false", "",
         "namespace L20a", ""]
    d.append(f"/-- The tail glue of DFQ44G3, runtime bytes [{t3}, {t3 + 288}). -/")
    d += lean_bytes("glue44G3", g3)
    d.append("")
    d.append(f"/-- The tail glue of DFQ44G2, runtime bytes [{t2}, {t2 + 288}) (the same glue linked at {t2}). -/")
    d += lean_bytes("glue44G2", g2)
    d += ["", "end L20a", ""]
    out = {FORMAL / "L20a/Data.lean": "\n".join(d)}
    if "--check" in sys.argv:
        ok = True
        for p, t in out.items():
            same = p.exists() and p.read_text() == t
            ok = ok and same
            print(p.name, "match" if same else "DIFFERS")
        print("glue and inverse of DFQ44G3 at %d and DFQ44G2 at %d: match" % (t3, t2))
        sys.exit(0 if ok else 1)
    for p, t in out.items():
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(t)
        print("wrote", p)


if __name__ == "__main__":
    main()
