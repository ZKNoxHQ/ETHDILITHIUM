// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {FUSED44_CODE} from "../src/ZKNOX_fused44.sol";
import {FUSED65_CODE} from "../src/ZKNOX_fused65.sol";
import {FUSED87_CODE} from "../src/ZKNOX_fused87.sol";
import {_deployKernel65} from "../src/ZKNOX_dilithium65.sol";

/// The response check of _verifyTranscript*: each z row reaches the fused
/// forward kernel with its ignored prefix (6 bytes at 44, 4 at 65 and 87).
/// The kernel returns the word 1 when a coefficient leaves the bound and the
/// transformed row otherwise. Valid rows must equal the kernel's raw entry on
/// the lanes q + gamma1 - f, the representation of the former decoder.
abstract contract ResponseRowOracle is Test {
    uint256 internal constant Q = 8380417;
    uint256 internal immutable LEVEL;
    uint256 internal immutable L;
    uint256 internal immutable G1;
    uint256 internal immutable BETA;
    uint256 internal immutable ZBITS;
    uint256 internal immutable CT;
    uint256 internal immutable PREFIX;
    address internal kernel;
    uint256 internal seed;
    uint256 internal lo;
    uint256 internal hi;
    uint256[7] internal invalid;
    uint256[7] internal limits;

    constructor(uint256 level, uint256 l, uint256 g1, uint256 beta, uint256 zbits, uint256 ct, uint256 prefix) {
        LEVEL = level;
        L = l;
        G1 = g1;
        BETA = beta;
        ZBITS = zbits;
        CT = ct;
        PREFIX = prefix;
    }

    function setUp() public {
        kernel = _deployKernel65(LEVEL == 44 ? FUSED44_CODE : LEVEL == 65 ? FUSED65_CODE : FUSED87_CODE);
        lo = BETA + 1;
        hi = 2 * G1 - BETA - 1;
        invalid = [uint256(0), 1, BETA - 1, BETA, hi + 1, hi + 2, (1 << ZBITS) - 1];
        limits = [lo, lo + 1, G1 - 1, G1, G1 + 1, hi - 1, hi];
    }

    function _rnd() internal returns (uint256 r) {
        r = uint256(keccak256(abi.encode(LEVEL, "rows", seed++)));
    }

    function _setField(bytes memory sig, uint256 i, uint256 v) internal view {
        uint256 bit = ZBITS * i;
        uint256 at = CT + bit / 8;
        uint256 sh = bit % 8;
        uint256 mask = ((1 << ZBITS) - 1) << sh;
        uint256 x;
        for (uint256 b; b < 4; ++b) {
            x |= uint256(uint8(sig[at + b])) << (8 * b);
        }
        x = (x & ~mask) | (v << sh);
        for (uint256 b; b < 4; ++b) {
            sig[at + b] = bytes1(uint8(x >> (8 * b)));
        }
    }

    function _base() internal returns (uint256[] memory f, bytes memory sig) {
        f = new uint256[](256 * L);
        sig = new bytes(CT + 32 * ZBITS * L + 32);
        for (uint256 i; i < sig.length; i += 32) {
            uint256 r = _rnd();
            assembly ("memory-safe") {
                mstore(add(add(sig, 32), i), r)
            }
        }
        for (uint256 i; i < f.length; ++i) {
            f[i] = lo + _rnd() % (hi - lo + 1);
            _setField(sig, i, f[i]);
        }
    }

    /// Row r with its prefix, exactly as the decode block copies it.
    function _input(bytes memory sig, uint256 r) internal view returns (bytes memory input) {
        uint256 start = CT + 32 * ZBITS * r - PREFIX;
        input = new bytes(PREFIX + 32 * ZBITS);
        for (uint256 i; i < input.length; ++i) {
            input[i] = sig[start + i];
        }
    }

    function _raw(uint256[] memory f, uint256 r) internal view returns (bytes memory out) {
        bytes memory input = new bytes(2048);
        for (uint256 w; w < 64; ++w) {
            uint256 v;
            for (uint256 l; l < 4; ++l) {
                v |= (Q + G1 - f[256 * r + 4 * w + l]) << (64 * l);
            }
            assembly ("memory-safe") {
                mstore(add(add(input, 32), mul(w, 32)), v)
            }
        }
        (bool ok, bytes memory o) = kernel.staticcall(input);
        require(ok && o.length == 3080, "raw entry");
        out = o;
    }

    /// True when the kernel agrees: the marker for a rejected row, the raw
    /// transform of the model lanes for an accepted one.
    function _check(bytes memory sig, uint256[] memory f, uint256 r, bool expect) internal view returns (bool) {
        (bool ok, bytes memory o) = kernel.staticcall(_input(sig, r));
        if (!ok) return false;
        if (!expect) return o.length == 32 && uint256(bytes32(o)) == 1;
        return o.length == 3080 && keccak256(o) == keccak256(_raw(f, r));
    }

    function _stir(bytes memory sig, uint256 r) internal {
        uint256 x = _rnd();
        uint256 start = CT + 32 * ZBITS * r;
        // The ignored prefix bytes belong to c~ or to the previous row.
        for (uint256 b; b < PREFIX; ++b) {
            sig[start - 1 - b] = bytes1(uint8(x >> (8 * b)));
        }
    }

    function test_kernelEveryFieldEveryEdge() public {
        vm.pauseGasMetering();
        (uint256[] memory f, bytes memory sig) = _base();
        bytes memory pristine = bytes.concat(sig);
        uint256 bad;
        for (uint256 p; p < f.length; ++p) {
            uint256 old = f[p];
            uint256 r = p / 256;
            for (uint256 k; k < 7; ++k) {
                f[p] = invalid[k];
                _setField(sig, p, f[p]);
                _stir(sig, r);
                if (!_check(sig, f, r, false)) bad++;
                f[p] = limits[k];
                _setField(sig, p, f[p]);
                if (!_check(sig, f, r, true)) bad++;
            }
            f[p] = old;
            _setField(sig, p, old);
        }
        // the previous rows' prefixes were stirred: restore and recheck all rows
        sig = pristine;
        for (uint256 r; r < L; ++r) {
            if (!_check(sig, f, r, true)) bad++;
        }
        console.log("row decodes", f.length * 14 + L, "disagreements", bad);
        assertEq(bad, 0);
    }

    function test_kernelRowsAtLimits() public {
        vm.pauseGasMetering();
        (uint256[] memory f, bytes memory sig) = _base();
        uint256 bad;
        for (uint256 n; n < 32; ++n) {
            uint256 r = n % L;
            for (uint256 i = 256 * r; i < 256 * (r + 1); ++i) {
                f[i] = (_rnd() & 1) == 0 ? lo : hi;
                _setField(sig, i, f[i]);
            }
            bool expect = n % 2 == 0;
            if (!expect) {
                uint256 p = 256 * r + _rnd() % 256;
                f[p] = f[p] == lo ? lo - 1 : hi + 1;
                _setField(sig, p, f[p]);
            }
            if (!_check(sig, f, r, expect)) bad++;
            if (!expect) {
                for (uint256 i = 256 * r; i < 256 * (r + 1); ++i) {
                    f[i] = lo;
                    _setField(sig, i, lo);
                }
            }
        }
        console.log("rows at the limits", uint256(32), "disagreements", bad);
        assertEq(bad, 0);
    }
}

contract OracleResponseRows44Test is ResponseRowOracle(44, 4, 1 << 17, 78, 18, 32, 6) {}

contract OracleResponseRows65Test is ResponseRowOracle(65, 5, 1 << 19, 196, 20, 48, 4) {}

contract OracleResponseRows87Test is ResponseRowOracle(87, 7, 1 << 19, 120, 20, 64, 4) {}
