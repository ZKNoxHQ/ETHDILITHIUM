// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {console} from "forge-std/Test.sol";
import {OracleLevel} from "./oracle_harness.sol";

/// w1 of the kernel path (decoder, SampleInBall, forward kernel, matrix kernel,
/// hint writer) on keys built so that w' = A z - c t1 sits on the FIPS 204
/// Decompose / UseHint boundaries: r0 = gamma2, r0 = 1 - gamma2, r0 in {0, 1}
/// and the wrap of the last interval. Expected w1 from the independent model
/// pythonref/oracle/fips204.py (vectors by pythonref/oracle/gen_vectors.py).
/// The key is SHA-256 derived as in gen_vectors.key_word; each case only
/// carries its solved column A[i][0].
abstract contract W1BoundaryOracle is OracleLevel {
    constructor(uint256 level) OracleLevel(level) {}

    function _sharedKey() internal view returns (bytes memory key) {
        uint256 polys = K * L + K;
        key = new bytes(polys * 1056 + 96);
        for (uint256 p; p < polys; ++p) {
            uint256 base = p * 1056;
            assembly ("memory-safe") {
                mstore(add(add(key, 32), base), 32)
            }
            for (uint256 m; m < 32; ++m) {
                uint256 d = uint256(sha256(abi.encodePacked("ZKNOX oracle key", uint8(LEVEL), uint8(p), uint8(m))));
                uint256 w;
                for (uint256 f; f < 8; ++f) {
                    w |= (((d >> (224 - 32 * f)) & 0xffffffff) % Q) << (32 * f);
                }
                assembly ("memory-safe") {
                    mstore(add(add(key, 64), add(base, mul(m, 32))), w)
                }
            }
        }
        uint256 tail = polys * 1056;
        assembly ("memory-safe") {
            mstore(add(add(key, 32), tail), 64)
        }
    }

    function test_w1OnDecomposeBoundaries() public {
        vm.pauseGasMetering();
        string memory js = vm.readFile(_path("w1_boundary"));
        uint256 n = vm.parseJsonUint(js, ".cases");
        bytes[] memory col0 = vm.parseJsonBytesArray(js, ".col0");
        bytes[] memory sigs = vm.parseJsonBytesArray(js, ".sig");
        bytes[] memory w1s = vm.parseJsonBytesArray(js, ".w1");
        uint256[] memory masks = vm.parseJsonUintArray(js, ".masks");
        assertEq(col0.length, n);
        assertEq(masks.length, n * K);
        bytes memory key = _sharedKey();
        uint256 bad;
        for (uint256 c; c < n; ++c) {
            bytes memory col = col0[c];
            assertEq(col.length, K * 1056);
            for (uint256 i; i < K; ++i) {
                uint256 dst = i * L * 1056;
                uint256 src = i * 1056;
                assembly ("memory-safe") {
                    mcopy(add(add(key, 32), dst), add(add(col, 32), src), 1056)
                }
            }
            uint256[] memory m = new uint256[](K);
            for (uint256 i; i < K; ++i) {
                m[i] = masks[c * K + i];
            }
            assertEq(sigs[c].length, SIG);
            bytes memory got = harness.w1(key, sigs[c], m);
            assertEq(w1s[c].length, W1);
            if (keccak256(got) != keccak256(w1s[c])) {
                bad++;
                for (uint256 b; b < W1; ++b) {
                    if (got[b] != w1s[c][b]) {
                        console.log("case", c, "first differing byte", b);
                        break;
                    }
                }
            }
        }
        console.log("cases", n, "w1 mismatches", bad);
        assertEq(bad, 0);
    }
}

contract OracleW1Boundary44Test is W1BoundaryOracle(44) {}

contract OracleW1Boundary65Test is W1BoundaryOracle(65) {}

contract OracleW1Boundary87Test is W1BoundaryOracle(87) {}
