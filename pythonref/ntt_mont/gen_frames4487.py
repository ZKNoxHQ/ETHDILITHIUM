# SPDX-License-Identifier: MIT
"""Regenerate ML-DSA-44/87 row calls and key shape checks, then run forge fmt.

Only the bodies inside the marked regions are replaced. Run from the repo root.
"""
from pathlib import Path
from subprocess import run

POLY = 1056  # header followed by 32 packed words
SPLIT = 4096


def check_headers(polys, suffix):
    # A balanced OR tree tests the entire 256-bit header at each offset.
    def tree(words):
        if len(words) == 1:
            return words[0]
        n = len(words) // 2
        return f"or({tree(words[:n])}, {tree(words[n:])})"

    checks = [
        f"xor(calldataload(add(p, mul({i}, POLY_BYTES{suffix}))), 32)"
        for i in range(1, polys)
    ]
    checks.insert(0, "xor(calldataload(p), 32)")
    checks.append(f"xor(calldataload(add(p, mul(KEY_POLYS{suffix}, POLY_BYTES{suffix}))), 64)")
    return f"""// Validate all {polys} polynomial lengths and the tr header.
            let p := key.offset
            ok := iszero({tree(checks)})"""


def frame(rows, slots, width):
    def checked(i, target, ptr, length, out, size):
        call = f"staticcall(gas(), {target}, {ptr}, {length}, {out}, {size})"
        if i:
            call = f"and(ok, {call})"
        return f"""ok := {call}
        ok := and(ok, eq(returndatasize(), {size}))"""

    lines = [
        "// The response decoder and challenge sampler guarantee 64-bit lanes below 2q.",
        f"zs := add(zp, {slots * 32})",
    ]
    for i in range(slots):
        pos = SPLIT * i
        lines.append(checked(i, "forward", f"add(zs, {pos + 2048})", 2048, f"add(zs, {pos})", SPLIT))
    step = (slots - 1) * POLY
    # Allocate exactly the mu prefix, a length word and all packed rows.
    lines.append(f"""}}
    if (!ok) revert HelperCallFailed();

    // Replace the first unused polynomial header with this row's hint mask.
    // The packed result goes directly into w1. Reserve space for mu before it.
    assembly ("memory-safe") {{
        wPrimeBytes := add(mload(0x40), 32)
        mstore(wPrimeBytes, {width * rows})
        mstore(0x40, add(wPrimeBytes, {width * rows + 32}))
        let k := key.offset
        let base := add(zs, {slots * SPLIT:#x})""")
    for i in range(rows):
        lines.extend([
            f"mstore(base, mload(add(hintMasks, {32 * i})))",
            f"calldatacopy(add(base, 32), add(k, {step * i + 32}), {step - 32})",
            f"calldatacopy(add(base, {step}), add(k, {step * rows + POLY * i}), {POLY})",
            checked(i, "matrix", "zs", hex(slots * (SPLIT + POLY)), f"add(wPrimeBytes, {32 + width * i})", width),
        ])
    return "\n        ".join(lines)


def update(path, body):
    source = path.read_text()
    left, right = "// BEGIN gen_frames4487", "// END gen_frames4487"
    assert source.count(left) == source.count(right) == 1
    path.write_text(source.split(left)[0] + left + "\n" + body + "\n" + right + source.split(right)[1])


if __name__ == "__main__":
    files = []
    for suffix, rows, slots, width in [("", 4, 5, 192), ("87", 8, 8, 128)]:
        verifier = Path(f"src/ZKNOX_dilithium{suffix}.sol")
        packed = verifier.with_name(verifier.stem + "_core_packed.sol")
        update(verifier, frame(rows, slots, width))
        update(packed, check_headers(rows * slots, suffix))
        files.extend([verifier, packed])
    run(["forge", "fmt", *files], check=True)
