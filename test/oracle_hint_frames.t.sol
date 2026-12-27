// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {FUSED44_CODE, FUSED44_HASH} from "../src/ZKNOX_fused44.sol";
import {FUSED65_CODE, FUSED65_HASH} from "../src/ZKNOX_fused65.sol";
import {FUSED87_CODE, FUSED87_HASH} from "../src/ZKNOX_fused87.sol";
import {_deployKernel65} from "../src/ZKNOX_dilithium65.sol";

/// The hint check of _verifyTranscript*: the fused forward kernel receives the
/// last 32 bytes of z followed by the omega + k hint bytes and returns either
/// the k row masks or the single word 1. Verdicts and masks are compared with
/// the FIPS 204 Alg. 21 model on test/KAT/oracle/hints*.json.
abstract contract HintFrameOracle is Test {
    uint256 internal immutable LEVEL;
    uint256 internal immutable K;
    uint256 internal immutable OMEGA;

    constructor(uint256 level, uint256 k, uint256 omega) {
        LEVEL = level;
        K = k;
        OMEGA = omega;
    }

    function _frame(bytes memory y, uint256 salt) internal view returns (bytes memory frame) {
        frame = new bytes(32 + y.length);
        bytes32 r = keccak256(abi.encode(LEVEL, salt));
        assembly ("memory-safe") {
            mstore(add(frame, 32), r)
        }
        for (uint256 i; i < y.length; ++i) {
            frame[32 + i] = y[i];
        }
    }

    function test_kernelHintFramesAgainstModel() public {
        vm.pauseGasMetering();
        bytes memory code = LEVEL == 44 ? FUSED44_CODE : LEVEL == 65 ? FUSED65_CODE : FUSED87_CODE;
        address kernel = _deployKernel65(code);
        assertEq(kernel.codehash, LEVEL == 44 ? FUSED44_HASH : LEVEL == 65 ? FUSED65_HASH : FUSED87_HASH);
        string memory js = vm.readFile(string.concat("test/KAT/oracle/hints", vm.toString(LEVEL), ".json"));
        uint256 n = vm.parseJsonUint(js, ".cases");
        bytes memory hs = vm.parseJsonBytes(js, ".h");
        bytes memory oks = vm.parseJsonBytes(js, ".ok");
        bytes memory ds = vm.parseJsonBytes(js, ".digest");
        uint256 width = OMEGA + K;
        assertEq(hs.length, n * width);
        uint256 bad;
        uint256 accepted;
        for (uint256 c; c < n; ++c) {
            bytes memory y = new bytes(width);
            for (uint256 i; i < width; ++i) {
                y[i] = hs[c * width + i];
            }
            bytes memory frame = _frame(y, c);
            (bool success, bytes memory out) = kernel.staticcall(frame);
            assertTrue(success, "kernel reverted");
            bool expect = oks[c] != 0;
            if (!expect) {
                if (out.length != 32 || uint256(bytes32(out)) != 1) bad++;
                continue;
            }
            accepted++;
            bytes8 d;
            assembly ("memory-safe") {
                d := mload(add(add(ds, 32), mul(c, 8)))
            }
            if (out.length != 32 * K || bytes8(sha256(out)) != d) bad++;
        }
        console.log("hint frames", n, "accepted", accepted);
        console.log("disagreements", bad);
        assertEq(bad, 0);
    }
}

contract OracleHintFrame44Test is HintFrameOracle(44, 4, 80) {}

contract OracleHintFrame65Test is HintFrameOracle(65, 6, 55) {}

contract OracleHintFrame87Test is HintFrameOracle(87, 8, 75) {}
