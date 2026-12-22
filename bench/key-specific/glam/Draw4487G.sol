// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
// From reference/src/ZKNOX_draw4487.sol (verity/Draw4487.lean): SHAKE256 calls
// go through the trampoline of the single-contract layouts.
pragma solidity ^0.8.25;

import {_refillBallG} from "./ShakeG.sol";
import {HelperCallFailed} from "../src/ZKNOX_shake_fast.sol";

/// @dev Requires a 32-byte challenge and 4096 scratch bytes from slot.
/// Write two batches (24 and 15 draws) starting at slot + 2048.
/// On SHAKE refill, return the full 2048-byte packed polynomial there.
function _prepareChallenge44G(uint256 slot, bytes memory challenge, address helper) view returns (uint256 size) {
    size = 128;
    bool ok;
    bool refill;
    assembly ("memory-safe") {
        // BEGIN VERITY DRAWS44
        let p := add(slot, 1848)
        // Through the trampoline marker over the length word (glam/).
        mstore(challenge, shl(224, 0xface6503))
        ok := staticcall(gas(), helper, challenge, 64, p, 136)
        mstore(challenge, 32)
        ok := and(ok, eq(returndatasize(), 136))
        function filterDraws(start, bounds) -> window, cursor {
            cursor := start
            window := mload(start)
            for {} 1 {} {
                {
                    let rejected :=
                        and(
                            0x8080808080808080808080808080808080808080808080808080808080808080,
                            and(window, sub(bounds, window))
                        )
                    if iszero(rejected) {
                        leave
                    }
                    mstore(cursor, window)
                    let mask := xor(rejected, sub(rejected, 1))
                    cursor := add(1, cursor)
                    window := xor(window, and(xor(window, mload(cursor)), mask))
                }
                {
                    let rejected :=
                        and(
                            0x8080808080808080808080808080808080808080808080808080808080808080,
                            and(window, sub(bounds, window))
                        )
                    if iszero(rejected) {
                        leave
                    }
                    mstore(cursor, window)
                    let mask := xor(rejected, sub(rejected, 1))
                    cursor := add(1, cursor)
                    window := xor(window, and(xor(window, mload(cursor)), mask))
                }
            }
        }
        if ok {
            let cb := add(slot, 2048)
            /* Even 128 rejected candidates cannot advance a 32-byte load past this guard. */
            calldatacopy(add(p, 136), calldatasize(), 64)
            let pos := add(p, 8)
            let signWord := mload(p)
            {
                let samples, next :=
                    filterDraws(pos, 0xd9dadbdcdddedfe0e1e2e3e4e5e6e7e8e9eaebecedeeeff0ffffffffffffffff)
                pos := next
                mstore(
                    cb,
                    add(
                        xor(samples, 0x0303030303030303030303030303030303030303030303030303030303030303),
                        0x0404040404040404040404040404040404040404040404040000000000000000
                    )
                )
                mstore(
                    add(cb, 32),
                    and(
                        or(
                            or(
                                mul(
                                    byte(0, signWord),
                                    0x0804020100804020100000000000000000000000000000000000000000000000
                                ),
                                mul(byte(1, signWord), 0x080402010080402010000000000000000000000000000000)
                            ),
                            mul(byte(2, signWord), 0x08040201008040201000000000000000)
                        ),
                        0x0808080808080808080808080808080808080808080808080000000000000000
                    )
                )
                pos := add(pos, 24)
            }
            {
                let samples, next :=
                    filterDraws(pos, 0xf1f2f3f4f5f6f7f8f9fafbfcfdfeffffffffffffffffffffffffffffffffffff)
                pos := next
                mstore(
                    add(cb, 64),
                    add(
                        xor(samples, 0x0303030303030303030303030303030303030303030303030303030303030303),
                        0x0404040404040404040404000000000000000000000000000000000000000000
                    )
                )
                mstore(
                    add(cb, 96),
                    and(
                        or(
                            mul(byte(3, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000),
                            mul(byte(4, signWord), 0x080402010080402010000000000000000000000000000000)
                        ),
                        0x0808080808080808080808080808080800000000000000000000000000000000
                    )
                )
            }
            refill := gt(pos, add(p, 121))
        }
        // END VERITY DRAWS44
    }
    uint32 err = uint32(HelperCallFailed.selector);
    assembly ("memory-safe") {
        if iszero(ok) {
            mstore(0, err)
            revert(28, 4)
        }
    }
    if (refill) {
        size = 2048;
        uint256[] memory cNtt;
        assembly ("memory-safe") {
            cNtt := add(slot, 2016)
            mstore(cNtt, 64)
        }
        _refillBallG(challenge, 39, helper, cNtt);
    }
}

/// @dev Requires a 64-byte challenge and 4096 scratch bytes from slot.
/// Write two batches (32 and 28 draws) starting at slot + 2048.
/// On SHAKE refill, return the full 2048-byte packed polynomial there.
function _prepareChallenge87G(uint256 slot, bytes memory challenge, address helper) view returns (uint256 size) {
    size = 128;
    bool ok;
    bool refill;
    assembly ("memory-safe") {
        // BEGIN VERITY DRAWS87
        let p := add(slot, 1848)
        // Through the trampoline marker over the length word (glam/).
        mstore(challenge, shl(224, 0xface6503))
        ok := staticcall(gas(), helper, challenge, 96, p, 136)
        mstore(challenge, 64)
        ok := and(ok, eq(returndatasize(), 136))
        function filterDraws(start, bounds) -> window, cursor {
            cursor := start
            window := mload(start)
            for {} 1 {} {
                {
                    let rejected :=
                        and(
                            0x8080808080808080808080808080808080808080808080808080808080808080,
                            and(window, sub(bounds, window))
                        )
                    if iszero(rejected) {
                        leave
                    }
                    mstore(cursor, window)
                    let mask := xor(rejected, sub(rejected, 1))
                    cursor := add(1, cursor)
                    window := xor(window, and(xor(window, mload(cursor)), mask))
                }
                {
                    let rejected :=
                        and(
                            0x8080808080808080808080808080808080808080808080808080808080808080,
                            and(window, sub(bounds, window))
                        )
                    if iszero(rejected) {
                        leave
                    }
                    mstore(cursor, window)
                    let mask := xor(rejected, sub(rejected, 1))
                    cursor := add(1, cursor)
                    window := xor(window, and(xor(window, mload(cursor)), mask))
                }
            }
        }
        if ok {
            let cb := add(slot, 2048)
            /* Even 128 rejected candidates cannot advance a 32-byte load past this guard. */
            calldatacopy(add(p, 136), calldatasize(), 64)
            let pos := add(p, 8)
            let signWord := mload(p)
            {
                let samples, next :=
                    filterDraws(pos, 0xc4c5c6c7c8c9cacbcccdcecfd0d1d2d3d4d5d6d7d8d9dadbdcdddedfe0e1e2e3)
                pos := next
                mstore(
                    cb,
                    add(
                        xor(samples, 0x0303030303030303030303030303030303030303030303030303030303030303),
                        0x0404040404040404040404040404040404040404040404040404040404040404
                    )
                )
                mstore(
                    add(cb, 32),
                    and(
                        or(
                            or(
                                mul(
                                    byte(0, signWord),
                                    0x0804020100804020100000000000000000000000000000000000000000000000
                                ),
                                mul(byte(1, signWord), 0x080402010080402010000000000000000000000000000000)
                            ),
                            or(
                                mul(byte(2, signWord), 0x08040201008040201000000000000000),
                                shr(4, mul(byte(3, signWord), 0x8040201008040201))
                            )
                        ),
                        0x0808080808080808080808080808080808080808080808080808080808080808
                    )
                )
                pos := add(pos, 32)
            }
            {
                let samples, next :=
                    filterDraws(pos, 0xe4e5e6e7e8e9eaebecedeeeff0f1f2f3f4f5f6f7f8f9fafbfcfdfeffffffffff)
                pos := next
                mstore(
                    add(cb, 64),
                    add(
                        xor(samples, 0x0303030303030303030303030303030303030303030303030303030303030303),
                        0x0404040404040404040404040404040404040404040404040000000000000000
                    )
                )
                mstore(
                    add(cb, 96),
                    and(
                        or(
                            or(
                                mul(
                                    byte(4, signWord),
                                    0x0804020100804020100000000000000000000000000000000000000000000000
                                ),
                                mul(byte(5, signWord), 0x080402010080402010000000000000000000000000000000)
                            ),
                            or(
                                mul(byte(6, signWord), 0x08040201008040201000000000000000),
                                shr(4, mul(byte(7, signWord), 0x8040201008040201))
                            )
                        ),
                        0x0808080808080808080808080808080808080808080808080808080808080808
                    )
                )
            }
            refill := gt(pos, add(p, 108))
        }
        // END VERITY DRAWS87
    }
    uint32 err = uint32(HelperCallFailed.selector);
    assembly ("memory-safe") {
        if iszero(ok) {
            mstore(0, err)
            revert(28, 4)
        }
    }
    if (refill) {
        size = 2048;
        uint256[] memory cNtt;
        assembly ("memory-safe") {
            cNtt := add(slot, 2016)
            mstore(cNtt, 64)
        }
        _refillBallG(challenge, 60, helper, cNtt);
    }
}
