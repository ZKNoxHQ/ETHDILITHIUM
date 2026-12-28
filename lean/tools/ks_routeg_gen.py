#!/usr/bin/env python3
# SPDX-License-Identifier: MIT
"""L4d: the kernel routes of DFQ65G2 and DFQ65G3 that L4d/TermG.lean and L4d/ShakeG.lean assume.

Run from bench/key-specific (KSROOT), like the other ks_*_gen.py scripts; --check is the only mode
(nothing is generated: the Lean side states the bytes as instruction lists).

Checks, for artifacts/DFQ65G2.bin and artifacts/DFQ65G3.bin (runtime = bin[45:]):
  * the terminal route (TermRouteG): routeA at 819, JUMPI at 829, routeB at 830, JUMPI at 838,
    JUMPDEST at 844, routeC at 845, JUMPI at 855, JUMPDEST at 18307, and the 21,853 bytes from 18308 on
    are slab/generated/terminal.hex (= QTerm.termImage, checked against Lean by ks_qterm_gen.py);
  * the SHAKE256 route (ShakeRouteG): JUMPI at 829 to 1129, JUMPDEST at 1129, and the bytes from 1130
    on are shake/gen_f1600_65.py build(32) (the marker variant of the f1600_65 helper) with each of its
    label fixups moved by +1130 (relocation) and no other difference;
  * the raw route: CALLDATASIZE = 800 jumps to 870 (JUMPDEST), whose code is the register prefix of the
    helper (build(32) bytes [0, INIT_END=254), which end with the sentinel MSTORE8) and PUSH2 (1130 + RAW) JUMP.
"""
import sys
from pathlib import Path

ROOT = Path.cwd()
sys.path.insert(0, str(ROOT / "pythonref"))
sys.path.insert(0, str(ROOT / "shake"))
import gen_f1600_65 as g  # noqa: E402

ROUTE_A = bytes.fromhex("8063face65041461046957")      # 819..829 (JUMPI included)
ROUTE_B = bytes.fromhex("806101001161034c57")           # 830..838
ROUTE_C = bytes.fromhex("5b50368061300014614783 57".replace(" ", ""))  # 844..855
BASE = 1130


def check(name):
    run = bytes.fromhex((ROOT / f"artifacts/{name}.bin").read_text().strip())[45:]
    errs = []
    if run[819:830] != ROUTE_A:
        errs.append("routeA")
    if run[830:839] != ROUTE_B:
        errs.append("routeB")
    if run[844:856] != ROUTE_C:
        errs.append("routeC")
    if run[18307] != 0x5B:
        errs.append("jumpdest 18307")
    term = bytes.fromhex((ROOT / "slab/generated/terminal.hex").read_text().strip())
    if len(term) != 21853 or run[18308:18308 + len(term)] != term:
        errs.append("terminal")
    img, labels = g.build(32)
    fix = list(g.FIXUPS)
    rel = bytearray(img)
    for pos, lab in fix:
        assert img[pos - 1] == 0x61, (pos, lab)
        v = int.from_bytes(img[pos:pos + 2], "big")
        # TAIL16 carries an addend (TAIL16 - 864, a computed jump on CALLDATASIZE)
        rel[pos:pos + 2] = (v + BASE).to_bytes(2, "big")
    if run[1129] != 0x5B or run[BASE:BASE + len(rel)] != bytes(rel):
        errs.append("shake image")
    if BASE + len(rel) != 18307:
        errs.append("shake image end")
    raw = run[856:870]
    if raw != bytes.fromhex("8061032014610366575061") + run[867:870] or run[870] != 0x5B:
        errs.append("raw route")
    pre = img[:labels["INIT_END"]]
    tail = bytes.fromhex("61") + (BASE + labels["RAW"]).to_bytes(2, "big") + b"\x56"
    if run[871:871 + len(pre)] != pre or run[871 + len(pre):871 + len(pre) + len(tail)] != tail:
        errs.append("raw prefix")
    return errs, len(fix), len(img)


def main():
    if sys.argv[1:] != ["--check"]:
        raise SystemExit("usage: ks_routeg_gen.py --check")
    bad = False
    for name in ("DFQ65G2", "DFQ65G3"):
        errs, nfix, n = check(name)
        if errs:
            bad = True
            print(f"ks_routeg_gen: {name}: MISMATCH {errs}")
        else:
            print(f"ks_routeg_gen: {name}: match (terminal at 18308, helper build(32) at 1130, {n} bytes, "
                  f"{nfix} fixups +1130)")
    sys.exit(1 if bad else 0)


if __name__ == "__main__":
    main()
