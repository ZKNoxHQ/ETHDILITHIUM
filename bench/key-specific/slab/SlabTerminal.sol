// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

/// @dev Rebuild a terminal of slab/gen4487.py from its seed: the moduli, then
/// 64 quartets from one template. Quartet n adds n times a table of 32-byte
/// words to the template (its load and store offsets) and takes its four
/// multipliers from 14-byte records, shifted right by `shift` bits. The
/// generator checks every reconstructed byte against the unrolled program,
/// and the caller checks the code hash of the contract it creates.
/// @param seed prefix, template, the six bytes of the RETURN, `count` table
/// entries of 34 bytes, 256 records, 18 zero bytes
function _slabTerminal(
    bytes memory seed,
    uint256 size,
    uint256 prefix,
    uint256 chunk,
    uint256 first,
    uint256 step,
    uint256 count,
    uint256 shift
) pure returns (bytes memory image) {
    assembly ("memory-safe") {
        function root(dst, rec, sh) {
            let k := mul(shr(144, mload(rec)), 0x01000000000000000000000000010000000000)
            k := and(k, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000)
            mstore(dst, or(mload(dst), shr(sh, k)))
        }
        image := mload(0x40)
        mstore(image, size)
        mstore(0x40, add(image, and(add(size, 63), not(31))))
        let dst := add(image, 32)
        let src := add(seed, 32)
        mcopy(dst, src, prefix)
        dst := add(dst, prefix)
        src := add(src, prefix)
        let table := add(src, add(chunk, 6))
        let rec := add(table, mul(count, 34))
        for { let n := 0 } lt(n, 64) { n := add(n, 1) } {
            mcopy(dst, src, chunk)
            for { let w := 0 } lt(w, count) { w := add(w, 1) } {
                let entry := add(table, mul(w, 34))
                let ptr := add(dst, shr(240, mload(entry)))
                mstore(ptr, add(mload(ptr), mul(n, mload(add(entry, 2)))))
            }
            root(add(dst, 1), rec, shift)
            let cursor := add(dst, first)
            for { let k := 1 } lt(k, 4) { k := add(k, 1) } {
                root(cursor, add(rec, mul(k, 14)), shift)
                cursor := add(cursor, step)
            }
            rec := add(rec, 56)
            dst := add(dst, chunk)
        }
        mcopy(dst, add(src, chunk), 6)
    }
}
