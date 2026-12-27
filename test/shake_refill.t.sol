// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {_sampleChallengeInPlace65} from "../src/ZKNOX_dilithium65.sol";
import {Test} from "forge-std/Test.sol";
import {sampleInBallCompactTau} from "../src/ZKNOX_shake_compact.sol";

/// Synthetic SHAKE stream. The signs are all negative. The first 264
/// candidate bytes are 0xff and the third block consists of zeroes.
/// Raw permutations count blocks using lane 24 outside the rate. The
/// 48-byte all-zero seed leaves that lane clear before the first call.
contract RefillHelper65 {
    fallback() external {
        assembly ("memory-safe") {
            let p := mload(0x40)
            switch calldatasize()
            case 48 {
                for { let j := 0 } lt(j, 136) { j := add(j, 32) } { mstore(add(p, j), not(0)) }
                return(p, 136)
            }
            case 800 {
                let blockIndex := add(calldataload(768), 1)
                if gt(blockIndex, 3) { revert(0, 0) }
                calldatacopy(p, 800, 800)
                if lt(blockIndex, 3) {
                    for { let j := 0 } lt(j, 544) { j := add(j, 32) } {
                        mstore(add(p, j), 0xffffffffffffffff)
                    }
                }
                mstore(add(p, 768), blockIndex)
                return(p, 800)
            }
            default { revert(0, 0) }
        }
    }
}

// Throw away the first n draws. Bytes 8+n through 135 contain
// distinct, always accepted positions. A refill supplies only zeros.
contract TailHelper65 {
    fallback() external {
        assembly ("memory-safe") {
            let p := mload(0x40)
            switch calldatasize()
            case 48 {
                let n := byte(0, calldataload(0))
                for { let j := 0 } lt(j, 136) { j := add(j, 32) } { mstore(add(p, j), not(0)) }
                for { let j := add(n, 8) } lt(j, 136) { j := add(j, 1) } { mstore8(add(p, j), j) }
                return(p, 136)
            }
            case 800 {
                calldatacopy(p, 800, 800)
                return(p, 800)
            }
            default { revert(0, 0) }
        }
    }
}

contract RefillTest65 is Test {
    function test_sampleInPlace65_refill() public {
        address tail = address(new TailHelper65());
        bytes memory seed = new bytes(48);
        uint256[][] memory z;
        assembly ("memory-safe") {
            z := mload(0x40)
            mstore(0x40, add(z, 0x60c0))
        }
        // Exactly 79 rejections leaves 49 bytes. One more needs a refill.
        // Compare with the generic scalar sampler in either case.
        for (uint256 i = 0; i <= 128; ++i) {
            seed[0] = bytes1(uint8(i));
            uint256[] memory expected = sampleInBallCompactTau(seed, 49, tail);
            assertEq(_sampleChallengeInPlace65(z, seed, tail), expected);
        }
        seed[0] = 0;
        address helper = address(new RefillHelper65());
        uint256[] memory third = sampleInBallCompactTau(seed, 49, helper);
        assertEq(_sampleChallengeInPlace65(z, seed, helper), third);
    }

    function test_sampleInBallCompact_thirdBlock() public {
        address helper = address(new RefillHelper65());
        bytes memory seed = new bytes(48);
        uint256[5] memory weights = [uint256(2), 39, 49, 60, 64];
        for (uint256 k; k < weights.length; ++k) {
            uint256 tau = weights[k];
            uint256[] memory c = sampleInBallCompactTau(seed, tau, helper);
            assertEq(c.length, 64);
            // Repeated draws at j=0 put -1 in lane 0 and copy it to
            // every subsequent lane after the first accepted draw.
            for (uint256 i; i < 256; ++i) {
                uint256 lane = (c[i >> 2] >> ((i & 3) * 64)) & 0xffffffffffffffff;
                assertEq(lane, (i == 0 || i > 256 - tau) ? 8380416 : 0);
            }
        }
    }
}
