# SPDX-License-Identifier: MIT
"""Regenerate ML-DSA-44/65/87 row calls and key shape checks, then run forge fmt.

Only the bodies inside the marked regions are replaced. Run from the repo root.
"""
from pathlib import Path
from subprocess import run

POLY = 1056  # header followed by 32 packed words
SPLIT = 3080


def check_headers(polys, suffix):
    # Share the same tree between two consecutive groups of polynomials.
    body = Path(f"verity/generated/headers{suffix or '44'}.yul").read_text().rstrip()
    return f"// Validate all {polys} polynomial lengths and the tr header.\n" + body


def decoder(level):
    # The first response and every following frame share the same copy.
    # See Frames.noClobber for the bound on each preceding output.
    body = Path(f"verity/generated/frames{level}.yul").read_text().rstrip()
    return "// Place the last input at its output. Earlier writes leave unread frames intact.\n" + body


def frame(rows, slots, width):
    """Emit straight-line calls for the hot path and the raw oracle adapter."""
    level = str(rows * 10 + slots - 1)
    prefix, row_bytes = (6, 576) if level == "44" else (4, 640)
    step = (slots - 1) * POLY
    decode = decoder(level)
    text = f"""/// @dev The response starts after c-tilde. Its first {prefix} ignored input
/// bytes are taken from the end of c-tilde. A norm failure returns a
/// single word equal to one. Any other unexpected return is a helper error.
function _responses{level}(bytes calldata response, uint256 zs, address forward) view returns (bool ok) {{
    if (response.length != {row_bytes*(slots-1)}) revert BadLength();
    assembly ("memory-safe") {{
        function verifyMarker(success, p) {{
            if iszero(and(success, and(eq(returndatasize(), 32), eq(mload(p), 1)))) {{
                mstore(0, 0x914d75c0) // HelperCallFailed()
                revert(28, 4)
            }}
        }}
        {decode}
        ok := decode(zs, sub(response.offset, {prefix}), forward)
    }}
}}

/// @dev The oracle supplies 4 KiB scratch slots with untransformed rows
/// in their upper halves. Compact outputs only overwrite consumed inputs.
function _matrixCore{level}(
    bytes calldata key, uint256[][] memory zp, uint256[{rows}] memory hintMasks, address matrix, address forward
) view returns (bytes memory wPrimeBytes) {{
    uint256 zs;
    uint256 masks;
    bool ok;
    assembly ("memory-safe") {{
        masks := hintMasks
        zs := add(zp, {slots*32})
        ok := 1
        let dst := zs
        for {{ let p := add(zs, 2048) }} lt(p, add(zs, {slots*4096})) {{ p := add(p, 4096) }} {{
            ok := and(ok, staticcall(gas(), forward, p, 2048, dst, {SPLIT}))
            ok := and(ok, eq(returndatasize(), {SPLIT}))
            dst := add(dst, {SPLIT})
        }}
        wPrimeBytes := add(mload(0x40), 32)
        mstore(wPrimeBytes, {width * rows})
        mstore(0x40, add(wPrimeBytes, {width * rows + 32}))
    }}
    if (!ok) revert HelperCallFailed();
    uint256 out;
    assembly ("memory-safe") {{ out := sub(wPrimeBytes, 32) }}
    _matrixRowsAt{level}(key, zs, masks, matrix, out);
}}

/// @dev The first header in the copied key row is available for UseHint.
/// Read mask i before writing row i. Later masks are outside this write.
/// The t1 header is outside the coefficient lanes used by the matrix.
function _matrixRowsAt{level}(
    bytes calldata key, uint256 zs, uint256 hintMasks, address matrix, uint256 preimage
) view {{
    bool ok;
    assembly ("memory-safe") {{
        let k := key.offset
        let base := add(zs, {slots*SPLIT})
"""
    if level == "87":
        text += f"        let t1 := add(base, {step+32})\n"
    for i in range(rows):
        call = f"staticcall(gas(), matrix, zs, {slots*(SPLIT+POLY)}, add(preimage, {64+width*i}), {width})"
        if i:
            call = f"and(ok, {call})"
        # On 44 the first word of the copied row is immediately
        # overwritten by the mask. The 87 host is cheaper skipping it.
        if level == "44":
            text += f"""        calldatacopy(base, add(k, {step*i}), {step})
        mstore(base, mload(add(hintMasks, {32*i})))
"""
        else:
            text += f"""        mstore(base, mload(add(hintMasks, {32*i})))
        calldatacopy(add(base, 32), add(k, {step*i+32}), {step-32})
"""
        t1 = "t1" if level == "87" else f"add(base, {step+32})"
        text += f"""        calldatacopy({t1}, add(k, {step*rows+POLY*i+32}), {POLY-32})
        ok := {call}
        ok := and(ok, eq(returndatasize(), {width}))
"""
    return text + """    }
    uint32 err = uint32(HelperCallFailed.selector);
    assembly ("memory-safe") {
        if iszero(ok) {
            mstore(0, err)
            revert(28, 4)
        }
    }
}"""


def update(path, body):
    source = path.read_text()
    left, right = "// BEGIN gen_frames4487", "// END gen_frames4487"
    assert source.count(left) == source.count(right) == 1
    path.write_text(source.split(left)[0] + left + "\n" + body + "\n" + right + source.split(right)[1])


if __name__ == "__main__":
    verifier65 = Path("src/ZKNOX_dilithium65.sol")
    host = verifier65.read_text()
    start = host.index("function _responses65(")
    left = host.index("        function decode(", start)
    if "// Place the last input" in host[start:left]:
        left = host.index("        // Place the last input", start)
    right = host.index("        ok := decode", left)
    verifier65.write_text(host[:left] + "        " + decoder("65") + "\n" + host[right:])
    packed65 = Path("src/ZKNOX_dilithium65_core_packed.sol")
    update(packed65, check_headers(36, "65"))
    files = [verifier65, packed65]
    for suffix, rows, slots, width in [("", 4, 5, 192), ("87", 8, 8, 128)]:
        verifier = Path(f"src/ZKNOX_dilithium{suffix}.sol")
        packed = verifier.with_name(verifier.stem + "_core_packed.sol")
        update(verifier, frame(rows, slots, width))
        update(packed, check_headers(rows * slots, suffix))
        files.extend([verifier, packed])
    for suffix in ("", "65", "87"):
        level = suffix or "44"
        p = Path(f"src/ZKNOX_dilithium{suffix}.sol")
        src = p.read_text()
        for key in ("requireKey", "walletReply", "fipsReply"):
            start = "// BEGIN VERITY " + key.upper()
            stop = "// END VERITY " + key.upper()
            assert src.count(start) == src.count(stop) == 1
            name = key + level if key == "requireKey" else key
            snippet = Path(f"verity/generated/{name}.yul").read_text().rstrip()
            src = src[:src.index(start)+len(start)] + "\n" + snippet + "\n            " + src[src.index(stop):]
        block = src.index("// BEGIN VERITY SIGNATURE" + level)
        left = src.index("function verifyMarker(", block)
        right = src.index("// END VERITY SIGNATURE" + level, left)
        body = Path(f"verity/generated/signature{level}.yul").read_text().rstrip()
        p.write_text(src[:left] + body + "\n            " + src[right:])
    run(["forge", "fmt", *files], check=True)
