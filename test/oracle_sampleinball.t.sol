// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {console} from "forge-std/Test.sol";
import {OracleLevel} from "./oracle_harness.sol";

/// SampleInBall as the verifiers call it (tau = 39, 49, 60 on a c~ of 32, 48,
/// 64 bytes) against FIPS 204 Alg. 29 in the independent model (hashlib
/// SHAKE256). Each output is compared through the first 8 bytes of the SHA-256
/// of its 64 words, coefficient 4w + l in the 64-bit lane l of word w.
abstract contract SampleInBallOracle is OracleLevel {
    constructor(uint256 level) OracleLevel(level) {}

    function test_sampleInBallAgainstModel() public {
        vm.pauseGasMetering();
        string memory js = vm.readFile(_path("sib"));
        uint256 n = vm.parseJsonUint(js, ".cases");
        bytes memory cts = vm.parseJsonBytes(js, ".ct");
        bytes memory ds = vm.parseJsonBytes(js, ".digest");
        assertEq(cts.length, n * CT);
        uint256 bad;
        for (uint256 c; c < n; ++c) {
            bytes memory ct = new bytes(CT);
            for (uint256 i; i < CT; ++i) {
                ct[i] = cts[c * CT + i];
            }
            uint256[] memory out = harness.sib(ct);
            bytes8 d;
            assembly ("memory-safe") {
                d := mload(add(add(ds, 32), mul(c, 8)))
            }
            if (bytes8(sha256(abi.encodePacked(out))) != d) bad++;
        }
        console.log("challenges", n, "mismatches", bad);
        assertEq(bad, 0);
    }
}

contract OracleSampleInBall44Test is SampleInBallOracle(44) {}

contract OracleSampleInBall65Test is SampleInBallOracle(65) {}

contract OracleSampleInBall87Test is SampleInBallOracle(87) {}
