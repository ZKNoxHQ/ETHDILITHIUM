# Copyright (C) 2026 - ZKNOX
# SPDX-License-Identifier: MIT
"""Mutation run of test/mldsa_wire.t.sol.

    python3 bench/mldsa/tx/mutate.py ROOT [PART PARTS] [NAME ...]

ROOT is a copy of the repository: the run rewrites ROOT/src/ZKNOX_mldsa_wire.sol
and ROOT/src/ZKNOX_mldsa_wire_ntt.sol, one edit at a time, and restores them at
the end. Each edit must make at least one Forge test of the front end fail. PART
and PARTS split the list between processes working on different copies. NAME
filters the edits by substring. The exit status is 1 if an edit goes undetected,
the equivalent ones apart.
"""
import os
import re
import subprocess
import sys

WIRE = "src/ZKNOX_mldsa_wire.sol"
NTT = "src/ZKNOX_mldsa_wire_ntt.sol"
OVER = "add(x, 0x1fff001fff001fff001fff001fff001fff001fff001fff)"
MASK23 = "0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff\n"
LAST23 = "0x3fffff80000000003fffff80000000003fffff80000000003fffff800000), 0x1ff)"
LAST24 = "0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000), 0xff)"

# (name, text, replacement[, occurrence of the text, counted from 0[, file]])
MUTANTS = [
    # RejNTTPoly
    ("slow path accepts q", "if lt(f, 8380417) {", "if lt(f, 8380418) {"),
    ("block test accepts q, first group", OVER, OVER.replace("1fff)", "1ffe)"), 0),
    ("block test accepts q, last group", OVER, OVER.replace("(x, 0x1fff", "(x, 0x1ffe"), 6),
    ("group test accepts q", OVER, OVER.replace("1fff)", "1ffe)"), 7),
    ("bit 23 not masked, block", MASK23, MASK23.replace("7fffff\n", "ffffff\n"), 3),
    ("bit 23 not masked, group", MASK23, MASK23.replace("7fffff\n", "ffffff\n"), 7),
    ("field mask drops a bit, block", MASK23, MASK23.replace("7fffff\n", "7ffffe\n"), 3),
    ("field mask drops a bit, group", MASK23, MASK23.replace("7fffff\n", "7ffffe\n"), 7),
    ("block accepted without its test",
     "if iszero(and(over, 0x800000800000800000800000800000800000800000800000)) {", "{"),
    ("block test reads seven groups",
     "if iszero(and(over, 0x800000800000800000800000800000800000800000800000)) {",
     "if iszero(and(over, 0x800000800000800000800000800000800000800000)) {"),
    ("fast path with seven words left", "gt(sub(end, dst), 224)", "gt(sub(end, dst), 192)"),
    ("fast path with pending fields", "if and(iszero(s), gt(sub(end, dst), 224)) {", "if gt(sub(end, dst), 224) {"),
    ("fast path never taken", "if and(iszero(s), gt(sub(end, dst), 224)) {", "if 0 {"),
    ("fast path keeps the block for the loop", "p := pe\n                            dst := add(dst, 224)",
     "dst := add(dst, 224)"),
    ("24-bit spread, block", LAST24, LAST24.replace("0xff)", "0xfe)"), 4),
    ("24-bit spread, group", LAST24, LAST24.replace("0xff)", "0xfe)"), 7),
    ("third lane of a group", "shl(128, mload(add(st, 352)))", "shl(128, mload(add(st, 320)))"),
    ("carry of pending fields", "acc := shr(sub(256, s), x)", "acc := shr(sub(255, s), x)"),
    ("pending fields on the slow path", "s := add(s, 32)\n", "s := add(s, 31)\n"),
    ("a block read short of a group", "let pe := add(st, 672)", "let pe := add(st, 576)"),
    ("one block too many", "blocks := sub(blocks, 1)\n                    if iszero(blocks) {",
     "if iszero(blocks) {"),
    ("polynomial not ended at 256", "                            dst := add(dst, 32)\n"
     "                            if eq(dst, end) {\n                                filled := dst\n"
     "                                leave\n                            }\n", "                            dst := add(dst, 32)\n"),
    # seed and state
    ("column and row swapped", "or(or(mod(f, l), shl(8, div(f, l))), 0x1f0000)",
     "or(or(div(f, l), shl(8, mod(f, l))), 0x1f0000)"),
    ("domain byte", "0x1f0000)", "0x060000)"),
    ("last rate byte", "mstore(add(tpl, 640), shl(63, 1))", "mstore(add(tpl, 640), shl(62, 1))"),
    ("rho lanes in reverse order", "mstore(tpl, shr(192, v))\n                mstore(add(tpl, 32), and(shr(128, v), 0xffffffffffffffff))",
     "mstore(add(tpl, 32), shr(192, v))\n                mstore(tpl, and(shr(128, v), 0xffffffffffffffff))"),
    ("template not copied", "mcopy(st, tpl, 800)", "mcopy(st, tpl, 640)"),
    ("helper answer of any length", "if iszero(and(ok, eq(returndatasize(), 800))) { fail(_ERR_HELPER) }",
     "if iszero(ok) { fail(_ERR_HELPER) }"),
    # format
    ("zero blocks accepted", "                if iszero(b) { fail(_ERR_KEY) }\n", ""),
    ("block count not skipped", "ptr := unpack23(add(ptr, 1), b, dst)", "ptr := unpack23(ptr, b, dst)"),
    ("end of the key not checked", "            if xor(ptr, add(key.offset, key.length)) { fail(_ERR_KEY) }\n", ""),
    ("stray mask bits accepted", "if or(gt(mask, full), gt(", "if or(0, gt("),
    ("reserved mode bits accepted", "if or(iszero(target), gt(mode, 1)) {", "if iszero(target) {"),
    ("level without verifier accepted", "if or(iszero(target), gt(mode, 1)) {", "if gt(mode, 1) {"),
    ("mask bit order", "if and(shr(f, mask), 1) {", "if and(shr(sub(sub(nA, 1), f), mask), 1) {"),
    ("level 3 shape", "                k := 8\n                l := 7\n", "                k := 8\n                l := 8\n"),
    ("explicit polynomial stride", "ptr := add(ptr, 736)", "ptr := add(ptr, 713)"),
    ("explicit word read one byte off", "x := shr(72, calldataload(add(ptr, 391)))",
     "x := shr(72, calldataload(add(ptr, 392)))"),
    ("explicit word stored twice", "add(dst, 608),", "add(dst, 576),"),
    ("23-bit spread, explicit word", LAST23, LAST23.replace("0x1ff)", "0x1fe)"), 30),
    ("23-bit spread, unrolled loop", LAST23, LAST23.replace("0x1ff)", "0x1fe)"), 5),
    ("23-bit spread, last words", LAST23, LAST23.replace("0x1ff)", "0x1fe)"), 8),
    ("23-bit loop one word long", "for { let e := sub(end, 224) } lt(dst, e) {", "for { let e := sub(end, 192) } lt(dst, e) {"),
    ("t1 bound dropped", "if or(gt(mask, full), gt(add(src, mul(k, add(320, mul(iszero(mode), 416)))), add(key.offset, key.length))) {",
     "if gt(mask, full) {"),
    ("t1 stride", "src := add(src, 320)", "src := add(src, 321)"),
    # call of the verifier
    ("hash word not forwarded", "mstore(add(buf, 64), hash)", "mstore(add(buf, 64), 0)"),
    ("key hash on a shorter range", "let keyHash := keccak256(pk, n)", "let keyHash := keccak256(pk, sub(n, 32))"),
    ("key hash not returned", "mstore(32, keyHash)", "mstore(32, 0)"),
    ("signature length word", "mstore(sig, signature.length)", "mstore(sig, sub(signature.length, 1))"),
    ("signature offset word", "mstore(add(buf, 96), add(128, n))", "mstore(add(buf, 96), add(96, n))"),
    ("tr length word", "mstore(tail, 64)", "mstore(tail, 32)"),
    ("verifier revert swallowed", "            if iszero(ok) {\n                returndatacopy(0, 0, returndatasize())\n"
     "                revert(0, returndatasize())\n            }\n", ""),
    ("verdict of any length", "            if xor(returndatasize(), 32) {\n                mstore(0, errVerifier)\n"
     "                revert(28, 4)\n            }\n", ""),
    # transform of the 10-bit t1 (generated file)
    ("t1 lane 0 times 2^14", "0x80000000000002000000000000080000000000002000", "0x80000000000002000000000000080000000000004000", 0, NTT),
    ("t1 lane 3 from another field", "0x80000000000002000000000000080000000000002000", "0x40000000000002000000000000080000000000002000", 0, NTT),
    ("t1 lane mask", "0x7fe00000000000007fe00000000000007fe00000000000007fe000", "0x7fe00000000000007fe00000000000007fe00000000000003fe000", 0, NTT),
    ("t1 group stride", "cp := add(cp, 5)", "cp := add(cp, 4)", 0, NTT),
    ("t1 word of a column", "t1w(add(cp, 120))", "t1w(add(cp, 80))", 0, NTT),
    ("halves of an expanded word swapped", "mstore(d, or(e, shl(128, f)))", "mstore(d, or(f, shl(128, e)))", 0, NTT),
    ("difference lanes of an expanded word", "e := or(e, shl(32, or(mod(mul(W, K), modulus), shl(64, mod(mul(W, U), modulus)))))",
     "e := or(e, shl(32, or(mod(mul(W, U), modulus), shl(64, mod(mul(W, K), modulus)))))", 0, NTT),
    ("expanded word stride", "d := add(d, 0x80)", "d := add(d, 0x60)", 0, NTT),
]

# Edits that change no behaviour, with the reason.
EQUIVALENT = {
    "fast path never taken": "the loop taken instead gives the same words, for more gas",
    "t1 bound dropped": "a key that ends inside t1 also fails the test of its end",
}


def nth(text, old, new, index):
    at = -1
    for _ in range(index + 1):
        at = text.index(old, at + 1)
    return text[:at] + new + text[at + len(old):]


def main():
    root = sys.argv[1]
    part, parts = (int(sys.argv[2]), int(sys.argv[3])) if len(sys.argv) > 3 else (0, 1)
    only = sys.argv[4:]
    originals = {}
    for name in (WIRE, NTT):
        with open(f"{root}/{name}") as f:
            originals[name] = f.read()
    undetected = []
    try:
        for index, (name, old, new, *where) in enumerate(MUTANTS):
            if index % parts != part or (only and not any(o in name for o in only)):
                continue
            occurrence = where[0] if where else None
            target = where[1] if len(where) > 1 else WIRE
            text = originals[target]
            if occurrence is None:
                assert text.count(old) == 1, (name, text.count(old))
                occurrence = 0
            else:
                assert text.count(old) > occurrence, (name, text.count(old))
            with open(f"{root}/{target}", "w") as f:
                f.write(nth(text, old, new, occurrence))
            run = subprocess.run(["forge", "test", "--match-path", "test/mldsa_wire.t.sol"], cwd=root,
                                 env=os.environ, capture_output=True, text=True)
            with open(f"{root}/{target}", "w") as f:
                f.write(text)
            out = run.stdout + run.stderr
            total = re.search(r"(\d+) tests passed, (\d+) failed", out)
            failed = int(total.group(2)) if total else -1
            names = sorted(set(re.findall(r"\[FAIL[^\]]*\] (\w+)\(", out)))
            if failed > 0:
                status = "detected"
            elif "Compiler run failed" in out or failed < 0:
                status = "NOT RUN"
            elif name in EQUIVALENT:
                status = "equivalent"
            else:
                status = "UNDETECTED"
            if status in ("NOT RUN", "UNDETECTED"):
                undetected.append(name)
            note = EQUIVALENT[name] if status == "equivalent" else ", ".join(names)
            print(f"{status:11} {name:40} {max(failed, 0):3} failing  {note}", flush=True)
    finally:
        for name, text in originals.items():
            with open(f"{root}/{name}", "w") as f:
                f.write(text)
    print("undetected:", undetected, flush=True)
    sys.exit(1 if undetected else 0)


if __name__ == "__main__":
    main()
