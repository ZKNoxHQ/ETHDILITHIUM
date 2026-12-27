// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {_sampleChallengeInPlace65} from "../src/ZKNOX_dilithium65.sol";
import {_sampleChallengeInPlace44, _sampleChallengeInPlace87} from "../src/ZKNOX_sample4487.sol";

/// Stub Keccak helper for crafted SampleInBall streams: any input other than
/// 800 bytes returns the 136 bytes held in slots 0 to 4; the 800-byte
/// permutation entry returns 0x01 bytes. A sampler that needs more than the
/// first block therefore reads block || 01*, which differs from zero guards.
contract OracleStreamHelper {
    fallback() external {
        assembly {
            if eq(calldatasize(), 800) {
                for { let k := 0 } lt(k, 800) { k := add(k, 32) } {
                    mstore(add(0x400, k), 0x0101010101010101010101010101010101010101010101010101010101010101)
                }
                return(0x400, 800)
            }
            mstore(0, sload(0))
            mstore(32, sload(1))
            mstore(64, sload(2))
            mstore(96, sload(3))
            mstore(128, sload(4))
            return(0, 136)
        }
    }
}

/// The verifiers' in-place samplers with a chosen helper, in the split-slot
/// layout used by test/oracle_harness.sol.
contract OracleStreamSampler {
    function sib(uint256 level, bytes calldata ct, address h) external view returns (uint256[] memory) {
        uint256[][] memory z;
        bytes memory challenge;
        if (level == 44) {
            assembly ("memory-safe") {
                z := mload(0x40)
                mstore(0x40, add(z, 0x50a0))
                challenge := add(z, 0x40a0)
                mstore(challenge, 32)
                calldatacopy(add(challenge, 32), ct.offset, 32)
            }
            return _sampleChallengeInPlace44(z, challenge, h);
        }
        if (level == 65) {
            assembly ("memory-safe") {
                z := mload(0x40)
                mstore(0x40, add(z, 0x60c0))
                challenge := add(z, 0x50c0)
                mstore(challenge, 48)
                calldatacopy(add(challenge, 32), ct.offset, 48)
            }
            return _sampleChallengeInPlace65(z, challenge, h);
        }
        assembly ("memory-safe") {
            z := mload(0x40)
            mstore(0x40, add(z, 0x8100))
            challenge := add(z, 0x7100)
            mstore(challenge, 64)
            calldatacopy(add(challenge, 32), ct.offset, 64)
        }
        return _sampleChallengeInPlace87(z, challenge, h);
    }
}

/// SampleInBall of the three verifiers on crafted first blocks against FIPS 204
/// Alg. 29 on block || 01* in the independent model (vectors from
/// pythonref/oracle/gen_vectors.py). The rejection counts surround the point
/// where 128 index bytes no longer suffice, so the one-block samplers must
/// detect the exhaustion and restart with the streaming sampler. Each output
/// is compared through the first 8 bytes of the SHA-256 of its 64 words.
abstract contract SampleInBallStreamOracle is Test {
    uint256 internal immutable LEVEL;
    uint256 internal immutable CT;

    constructor(uint256 level, uint256 ct) {
        LEVEL = level;
        CT = ct;
    }

    function test_sampleInBallCraftedStreams() public {
        vm.pauseGasMetering();
        string memory js = vm.readFile(string.concat("test/KAT/oracle/sib_stream", vm.toString(LEVEL), ".json"));
        uint256 n = vm.parseJsonUint(js, ".cases");
        bytes memory blocks = vm.parseJsonBytes(js, ".block");
        bytes memory ds = vm.parseJsonBytes(js, ".digest");
        assertEq(blocks.length, n * 136);
        address stub = address(new OracleStreamHelper());
        OracleStreamSampler sampler = new OracleStreamSampler();
        bytes memory ct = new bytes(CT);
        uint256 bad;
        for (uint256 c; c < n; ++c) {
            for (uint256 k; k < 5; ++k) {
                bytes32 w;
                uint256 off = c * 136 + 32 * k;
                assembly ("memory-safe") {
                    w := mload(add(add(blocks, 32), off))
                }
                if (k == 4) w &= bytes32(uint256(type(uint64).max) << 192);
                vm.store(stub, bytes32(k), w);
            }
            uint256[] memory out = sampler.sib(LEVEL, ct, stub);
            bytes8 d;
            assembly ("memory-safe") {
                d := mload(add(add(ds, 32), mul(c, 8)))
            }
            if (bytes8(sha256(abi.encodePacked(out))) != d) bad++;
        }
        console.log("crafted streams", n, "mismatches", bad);
        assertEq(bad, 0);
    }
}

contract OracleSampleInBallStream44Test is SampleInBallStreamOracle(44, 32) {}

contract OracleSampleInBallStream65Test is SampleInBallStreamOracle(65, 48) {}

contract OracleSampleInBallStream87Test is SampleInBallStreamOracle(87, 64) {}
