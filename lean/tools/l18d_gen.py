#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L18d: generate L18d/Data.lean, the tail of DFQ87G3 and DFQ87G2 (the slab key layout of ML-DSA-87 in the
Bogota profile), from tail/tailgen.py, tail/layout.py and tail/kernels.py, and check it against
artifacts/DFQ87G3.bin and artifacts/DFQ87G2.bin.

Run from bench/key-specific (KSROOT). With --check, compare with the committed file instead of writing.

Data.lean:
  glueG3     runtime bytes [50815, 51503) of DFQ87G3: the glue of tailgen.tail(layout(87, 'G', 'slabs', 3))
  glueG2     runtime bytes [50276, 50964) of DFQ87G2: the same glue, linked at 50276 (gen 2)
  rowOffG    offsets from ZS of the 64 row-0 words (layout.slab_shape(87, 'G')['row0'])
Checked here (Lean re-checks every byte it uses on the runtime images of L18c, by decide):
  * both tails are tailgen's tail linked at T0 (G3: 50815, G2: 50276), glue then the inlined inverse at T0 + 688,
    which is kernels.inverse_inline(87, ZS + row0) followed by PUSH2 2104 MLOAD JUMP, the same bytes in G2 and G3;
  * the glue is the block structure that L18d/Glue.lean decides (glueOK): eight calls (two terminal calls on
    the groups at 11776 and 3584, key contracts 2, 1, 0 from slots 0x940 + 32 c), row 0, seven row blocks of
    57 bytes (w1 row r to 2560 + 128 r, mask r + 1, three inline MCOPYs of row r + 1 over row 0, return label),
    the final block (w1 row 7, marker word FACE6504 at 2464, helper on [2464, 3584), compare with c~, replies),
    and the revert block;
  * the memory map of the layout: P = 2496, MASKS = 3328, ZS = 3584, key contract slots 2336 + 32 c,
    contract c reads [ZS + 128 first c, + 8192 + 128 nq c) and returns its rows (stride 32 nq + 32) at
    ZS + (0, 11008, 16608).
"""
import json
import subprocess
import sys
from pathlib import Path

ROOT = Path.cwd()
sys.path.insert(0, str(ROOT / "tail"))
import layout, tailgen, kernels  # noqa: E402

FORMAL = Path(__file__).resolve().parents[1]
T0 = {"DFQ87G3": (50815, 3), "DFQ87G2": (50276, 2)}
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
    fail, inv, differs = t0 + 675, t0 + 688, t0 + 664
    first, nq = [0, 22, 43], [22, 21, 21]
    retA = [3584, 14592, 20192]
    g = bytes([0x5B])
    g += call(8192, 11776, 8192, 11776, 2144, 8192, fail)
    g += call(8192, 3584, 8192, 3584, 2144, 8192, fail)
    for c in (2, 1, 0):
        rn = 7 * (32 * nq[c] + 32) + 32 * nq[c]
        g += call(rn, retA[c], 8192 + 128 * nq[c], 3584 + 128 * first[c], 2336 + 32 * c, rn, fail)
    g += p2(3328) + bytes([0x51]) + p2(2072) + bytes([0x52]) + p2(t0 + 165) + p2(2104) + bytes([0x52]) + p2(inv)
    g += bytes([0x56])
    for r in range(7):
        g += bytes([0x5B, 0x60, 128, 0x5F]) + p2(2560 + 128 * r) + bytes([0x5E])
        g += p2(3360 + 32 * r) + bytes([0x51]) + p2(2072) + bytes([0x52])
        for c in range(3):
            st = 32 * nq[c] + 32
            g += p2(32 * nq[c]) + p2(retA[c] + st * (r + 1)) + p2(retA[c]) + bytes([0x5E])
        g += p2(t0 + 165 + 57 * (r + 1)) + p2(2104) + bytes([0x52]) + p2(inv) + bytes([0x56])
    g += bytes([0x5B, 0x60, 128, 0x5F]) + p2(3456) + bytes([0x5E])
    g += bytes([0x7F]) + (0xFACE6504 << 224).to_bytes(32, "big") + p2(2464) + bytes([0x52])
    g += bytes([0x60, 64, 0x5F]) + p2(1120) + p2(2464) + p2(2176) + bytes([0x51, 0x5A, 0xFA, 0x15, 0x3D])
    g += bytes([0x60, 136, 0x18, 0x17]) + p2(fail) + bytes([0x57])
    g += p2(2208) + bytes([0x51, 0x5F, 0x51, 0x18]) + p2(2240) + bytes([0x51, 0x60, 32, 0x51, 0x18, 0x17])
    g += p2(differs) + bytes([0x57])
    g += p2(2272) + bytes([0x51, 0x5F, 0x52, 0x60, 32, 0x5F, 0xF3])
    g += bytes([0x5B]) + p2(2304) + bytes([0x51, 0x5F, 0x52, 0x60, 32, 0x5F, 0xF3])
    g += bytes([0x5B, 0x63]) + (0x914D75C0).to_bytes(4, "big") + bytes([0x5F, 0x52, 0x60, 4, 0x60, 28, 0xFD])
    return g


def parts(name):
    t0, gen = T0[name]
    l = layout.layout(87, "G", key="slabs", gen=gen)
    assert (l["P"], l["MASKS"], l["ZS"], l["A_ROOT"], l["A_TERM"], l["A_HELPER"]) == (2496, 3328, 3584, 2336, 2144, 2176)
    assert (l["CT0"], l["CT1"], l["RET_OK"], l["RET_FAIL"], l["ct"], l["w1"], l["K"]) == (2208, 2240, 2272, 2304, 64, 128, 8)
    s = l["slabs"]
    assert s["calls"] == [(2, 5504, 10880, 16608, 5600), (1, 2816, 10880, 11008, 5600), (0, 0, 11008, 0, 5856)]
    assert s["copies"] == [(0, 736, 704), (11008, 704, 672), (16608, 704, 672)] and not s["shared"]
    assert s["size"] == 47114 and s["term"] == [(8192, 8192, 8192, 8192), (0, 8192, 0, 8192)]
    zs = l["ZS"]
    a = tailgen.tail(l)
    labs = a.labels(0)
    assert labs == {"tail": 0, **{f"r{i}": 165 + 57 * i for i in range(8)}, "differs": 664, "fail": 675, "inverse": 688}
    rt = bytes.fromhex((ROOT / f"artifacts/{name}.bin").read_text().strip())[CTOR:]
    full = a.bytes(t0)
    assert rt[t0:t0 + len(full)] == full, name
    glue = full[:688]
    assert glue == expected_glue(t0), name
    inv = kernels.inverse_inline(87, lambda n: zs + s["row0"][n])
    assert full[688:] == bytes([0x5B]) + inv and inv.endswith(p2(2104) + bytes([0x51, 0x56]))
    return t0, list(glue), list(full[688:]), s["row0"], rt


def acvp_key():
    """The key contracts of the G layout for the ACVP ML-DSA-87 sigVer key (tgId 5, tcId 63, L14b's pkLit), compiled
    by ZKNOX's slab/key4487.mjs (make('G')(87)) through tools/l18d_key.mjs."""
    d = json.loads((FORMAL / "tests/KAT/ACVP_ML-DSA-87_sigVer-FIPS204.json").read_text())
    g = [g for g in d["testGroups"] if g["tgId"] == 5][0]
    t = [t for t in g["tests"] if t["tcId"] == 63][0]
    assert t["testPassed"] and len(bytes.fromhex(t["pk"])) == 2592
    out = subprocess.run(["node", str(FORMAL / "tools/l18d_key.mjs"), str(ROOT), t["pk"]], check=True,
                         capture_output=True, text=True).stdout
    k = json.loads(out)
    progs = [bytes.fromhex(p[2:]) for p in k["programs"]]
    assert [len(p) for p in progs] == [47114, 44978, 44978]
    tr = bytes.fromhex(k["tr"][2:])
    assert len(tr) == 64
    return progs, tr


def main():
    t3, g3, i3, row0, rt3 = parts("DFQ87G3")
    t2, g2, i2, row0b, rt2 = parts("DFQ87G2")
    assert i3 == i2 and row0 == row0b
    assert len(rt3) == 59898 and len(rt2) == 59359
    d = ["/- SPDX-License-Identifier: MIT",
         "   Generated by tools/l18d_gen.py from tail/tailgen.py (layout(87, 'G', 'slabs')) and checked against",
         "   artifacts/DFQ87G3.bin and artifacts/DFQ87G2.bin. Do not edit. -/",
         "", "set_option autoImplicit false", "",
         "namespace L18d", ""]
    d.append(f"/-- The tail glue of DFQ87G3, runtime bytes [{t3}, {t3 + 688}). -/")
    d += lean_bytes("glueG3", g3)
    d.append("")
    d.append(f"/-- The tail glue of DFQ87G2, runtime bytes [{t2}, {t2 + 688}) (the same glue linked at {t2}). -/")
    d += lean_bytes("glueG2", g2)
    d.append("")
    d.append("/-- Offsets from ZS = 3584 of the 64 row-0 words of the G layout (layout.slab_shape(87, 'G')['row0']). -/")
    d.append("def rowOffG : List Nat := [" + ", ".join(map(str, row0)) + "]")
    d += ["", "end L18d", ""]
    progs, tr = acvp_key()
    a = ["/- SPDX-License-Identifier: MIT",
         "   Generated by tools/l18d_gen.py: the three key contracts of the G slab layout of ML-DSA-87 for the ACVP",
         "   ML-DSA-87 sigVer key (tgId 5, tcId 63; L14b.K.pkLit), compiled by ZKNOX's slab/key4487.mjs",
         "   (make('G')(87), via tools/l18d_key.mjs), cut in quartets (big-endian numbers), and tr. Do not edit. -/",
         "", "set_option autoImplicit false", "",
         "namespace L18d.Acvp", ""]
    nqs, firsts = [22, 21, 21], [0, 22, 43]
    for k, p in enumerate(progs):
        # quartet m: 2252 bytes for the first (it pushes the shared constants), 2136 for the others; then the
        # 6-byte footer (PUSH2 size, PUSH1 32, RETURN). Lean decides every chunk against its model.
        lens = [2252] + [2136] * (nqs[k] - 1) + [6]
        assert sum(lens) == len(p)
        offs = [sum(lens[:i]) for i in range(len(lens))]
        ch = [p[o:o + n] for o, n in zip(offs, lens)]
        assert b"".join(ch) == p
        a.append(f"/-- Key contract {k} for the ACVP key ({len(p)} bytes, as compiled by slab/key4487.mjs), cut in")
        a.append(f"    {nqs[k]} quartets and the footer; each chunk as a big-endian number. -/")
        a.append(f"def chunks{k} : List Nat := [" + ",\n  ".join("0x" + c.hex() for c in ch) + "]")
        a.append(f"def lens{k} : List Nat := [" + ", ".join(map(str, lens)) + "]")
        a.append("")
    a.append("/-- tr of the ACVP key, as appended to the root directory by slab/key4487.mjs. -/")
    a.append("def tr : List Nat := [" + ", ".join(map(str, tr)) + "]")
    a += ["", "end L18d.Acvp", ""]
    out = {FORMAL / "L18d/Data.lean": "\n".join(d), FORMAL / "L18d/AcvpData.lean": "\n".join(a)}
    for k in range(3):
        f, nq, st = firsts[k], nqs[k], 32 * nqs[k] + 32
        q = ["/- SPDX-License-Identifier: MIT",
             f"   Generated by tools/l18d_gen.py: key contract {k} of the ACVP key (first quartet {f}, {nq} quartets, rows",
             f"   {st} bytes apart): each quartet of L5's model `S87.slabCode L14b.K.keyLit {f} {nq} {st}` and its footer",
             "   equal the chunks of the compiler's output (one kernel evaluation per chunk). Do not edit. -/",
             "import L18d.AcvpDefs", "", "set_option autoImplicit false", "",
             "namespace L18d.Acvp", "open MLDSA MLDSA.KS MLDSA.KS.Evm", ""]
        for m in range(nq):
            q.append(f"theorem c{k}_q{m} : Deploy.ofBE (qBytes L14b.K.keyLit {f} {st} {m}) = chunks{k}.getD {m} 0 := by")
            q.append("  decide +kernel")
            q.append(f"theorem c{k}_l{m} : (qBytes L14b.K.keyLit {f} {st} {m}).length = lens{k}.getD {m} 0 := by")
            q.append("  decide +kernel")
        q.append(f"theorem c{k}_qf : Deploy.ofBE (fBytes {nq} {st}) = chunks{k}.getD {nq} 0 := by decide +kernel")
        q.append(f"theorem c{k}_lf : (fBytes {nq} {st}).length = lens{k}.getD {nq} 0 := by decide +kernel")
        q.append("")
        q.append(f"/-- Every chunk of key contract {k}. -/")
        q.append(f"theorem c{k}_all : ∀ m, m < {nq} → Deploy.ofBE (qBytes L14b.K.keyLit {f} {st} m) = chunks{k}.getD m 0 ∧")
        q.append(f"    (qBytes L14b.K.keyLit {f} {st} m).length = lens{k}.getD m 0 := by")
        q.append("  intro m hm")
        q.append("  match m, hm with")
        for m in range(nq):
            q.append(f"  | {m}, _ => exact ⟨c{k}_q{m}, c{k}_l{m}⟩")
        q.append(f"  | _ + {nq}, h => exact absurd h (by omega)")
        q += ["", "end L18d.Acvp", ""]
        out[FORMAL / f"L18d/AcvpQ{k}.lean"] = "\n".join(q)
    if "--check" in sys.argv:
        ok = True
        for p, t in out.items():
            same = p.exists() and p.read_text() == t
            ok = ok and same
            print(p.name, "match" if same else "DIFFERS")
        print("glue and inverse of DFQ87G3 at %d and DFQ87G2 at %d: match" % (t3, t2))
        sys.exit(0 if ok else 1)
    for p, t in out.items():
        p.parent.mkdir(parents=True, exist_ok=True)
        p.write_text(t)
        print("wrote", p)


if __name__ == "__main__":
    main()
