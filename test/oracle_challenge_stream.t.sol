// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {OracleStreamHelper} from "./oracle_sampleinball_stream.t.sol";
import {FUSED44_CODE, FUSED44_HASH} from "../src/ZKNOX_fused44.sol";
import {FUSED65_CODE, FUSED65_HASH} from "../src/ZKNOX_fused65.sol";
import {FUSED87_CODE, FUSED87_HASH} from "../src/ZKNOX_fused87.sol";
import {_deployKernel65, _prepareChallenge65} from "../src/ZKNOX_dilithium65.sol";
import {_prepareChallenge44, _prepareChallenge87} from "../src/ZKNOX_draw4487.sol";
import {_sampleInBallCompactInto} from "../src/ZKNOX_shake_compact.sol";

/// The challenge path of _verifyTranscript*: _prepareChallenge* writes a
/// 128-byte draw record, or the 2048-byte polynomial after a refill, at
/// slot + 2048 and the fused forward kernel transforms it. The reference is
/// the same kernel on the raw polynomial of the compact sampler.
contract ChallengeStreamHarness {
    address public immutable forward;
    uint256 internal immutable LEVEL;

    constructor(uint256 level) {
        LEVEL = level;
        bytes memory code = level == 44 ? FUSED44_CODE : level == 65 ? FUSED65_CODE : FUSED87_CODE;
        forward = _deployKernel65(code);
    }

    function _transform(uint256 src, uint256 size) internal view returns (bytes memory out) {
        out = new bytes(3080);
        address fw = forward;
        assembly ("memory-safe") {
            let ok := staticcall(gas(), fw, src, size, add(out, 32), 3080)
            if iszero(and(ok, eq(returndatasize(), 3080))) { revert(0, 0) }
        }
    }

    /// Production layout: the challenge occupies the start of the slot and the
    /// slot holds signature bytes in production, so the scratch is poisoned.
    function viaDraws(bytes calldata ct, address h) external view returns (bytes memory out, uint256 size) {
        uint256 slot;
        bytes memory challenge;
        assembly ("memory-safe") {
            slot := mload(0x40)
            mstore(0x40, add(slot, 4096))
            for { let p := slot } lt(p, add(slot, 4096)) { p := add(p, 32) } { mstore(p, not(0)) }
            challenge := slot
            mstore(challenge, ct.length)
            calldatacopy(add(challenge, 32), ct.offset, ct.length)
        }
        if (LEVEL == 44) size = _prepareChallenge44(slot, challenge, h);
        else if (LEVEL == 65) size = _prepareChallenge65(slot, challenge, h);
        else size = _prepareChallenge87(slot, challenge, h);
        out = _transform(slot + 2048, size);
    }

    function viaRaw(bytes calldata ct, uint256 tau, address h) external view returns (bytes memory out, bytes32 d) {
        uint256[] memory c = new uint256[](64);
        _sampleInBallCompactInto(ct, tau, h, c);
        d = sha256(abi.encodePacked(c));
        uint256 src;
        assembly ("memory-safe") { src := add(c, 32) }
        out = _transform(src, 2048);
    }
}

/// Crafted first SHAKE blocks of test/KAT/oracle/sib_stream*.json through the
/// production challenge path. The compact sampler is anchored to the FIPS 204
/// model digests, then both kernel outputs must be identical. The vectors place
/// the exhaustion of the 128 index bytes on either side of the refill test.
abstract contract ChallengeStreamOracle is Test {
    uint256 internal immutable LEVEL;
    uint256 internal immutable CT;
    uint256 internal immutable TAU;

    constructor(uint256 level, uint256 ct, uint256 tau) {
        LEVEL = level;
        CT = ct;
        TAU = tau;
    }

    function test_productionChallengeCraftedStreams() public {
        vm.pauseGasMetering();
        string memory js = vm.readFile(string.concat("test/KAT/oracle/sib_stream", vm.toString(LEVEL), ".json"));
        uint256 n = vm.parseJsonUint(js, ".cases");
        bytes memory blocks = vm.parseJsonBytes(js, ".block");
        bytes memory ds = vm.parseJsonBytes(js, ".digest");
        assertEq(blocks.length, n * 136);
        address stub = address(new OracleStreamHelper());
        ChallengeStreamHarness harness = new ChallengeStreamHarness(LEVEL);
        bytes32 expectedHash = LEVEL == 44 ? FUSED44_HASH : LEVEL == 65 ? FUSED65_HASH : FUSED87_HASH;
        assertEq(harness.forward().codehash, expectedHash);
        bytes memory ct = new bytes(CT);
        uint256 bad;
        uint256 refills;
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
            (bytes memory raw, bytes32 d) = harness.viaRaw(ct, TAU, stub);
            bytes8 expected;
            assembly ("memory-safe") {
                expected := mload(add(add(ds, 32), mul(c, 8)))
            }
            assertEq(bytes8(d), expected, "reference sampler");
            (bytes memory drawn, uint256 size) = harness.viaDraws(ct, stub);
            if (size == 2048) refills++;
            if (keccak256(drawn) != keccak256(raw)) bad++;
        }
        console.log("crafted streams", n, "refills", refills);
        console.log("mismatches", bad);
        assertGt(refills, 0);
        assertLt(refills, n);
        assertEq(bad, 0);
    }
}

contract OracleChallengeStream44Test is ChallengeStreamOracle(44, 32, 39) {}

contract OracleChallengeStream65Test is ChallengeStreamOracle(65, 48, 49) {}

contract OracleChallengeStream87Test is ChallengeStreamOracle(87, 64, 60) {}
