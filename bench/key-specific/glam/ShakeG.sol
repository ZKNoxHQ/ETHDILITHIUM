// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {_absorbCompact, _reverseLaneCompact, _squeezeBlockCompact} from "../src/ZKNOX_shake_compact.sol";
import {HelperCallFailed, BatchUnsupported, f1600Fast170} from "../src/ZKNOX_shake_fast.sol";

// Trampoline marker of the single-contract layouts (glam/): a SHAKE256 input
// sent to the implementation is preceded by a word starting with this value.
uint256 constant TRAMPOLINE = 0xface6503;

/// @dev _refillBall of ZKNOX_shake_compact.sol with its first squeeze sent
/// through the trampoline of this runtime. The raw permutations start with
/// zero bytes and are routed directly.
function _refillBallG(bytes memory seed, uint256 weight, address helper, uint256[] memory poly) view {
    if (weight > 64 || seed.length == 800) revert BatchUnsupported();
    uint256[25] memory st;
    _absorbCompact(st, seed, helper);
    uint256 i;
    uint256 signs;
    uint256 pos;
    uint256 rate;
    bool ok;
    assembly ("memory-safe") {
        rate := sub(poly, 168)
        // Through the trampoline: the seed is random and carries no marker.
        let n := mload(seed)
        mstore(seed, shl(224, 0xface6503))
        ok := staticcall(gas(), helper, seed, add(n, 32), rate, 136)
        mstore(seed, n)
        ok := and(ok, eq(returndatasize(), 136))
        calldatacopy(add(poly, 32), calldatasize(), 2048)
        i := sub(256, weight)
        signs := mload(sub(rate, 24))
        pos := add(rate, 8)
    }
    uint32 err = uint32(HelperCallFailed.selector);
    assembly ("memory-safe") {
        if iszero(ok) {
            mstore(0, err)
            revert(28, 4)
        }
    }
    signs = _reverseLaneCompact(signs) << 3;
    while (true) {
        assembly ("memory-safe") {
            // BEGIN VERITY REFILL
            let base := add(poly, 32)
            let endRate := add(rate, 136)
            mstore(0, 0x0100000000007fe00000000000000000000000000000000000)
            for {} lt(pos, endRate) {
                pos := add(pos, 1)
            } {
                let j := byte(0, mload(pos))
                if iszero(gt(j, i)) {
                    let pj := add(base, shl(3, xor(j, 3)))
                    mcopy(add(base, shl(3, xor(i, 3))), pj, 8)
                    mcopy(pj, and(signs, 8), 8)
                    signs := shr(1, signs)
                    i := add(i, 1)
                    if eq(i, 256) {
                        pos := endRate
                    }
                }
            }
            // END VERITY REFILL
        }
        if (i == 256) return;
        f1600Fast170(st, helper);
        _squeezeBlockCompact(st, rate);
        pos = rate;
    }
}
