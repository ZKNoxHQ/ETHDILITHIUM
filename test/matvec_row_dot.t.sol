// SPDX-License-Identifier: MIT
// The generated row kernels (_matvecRowDotCalldata, ...65, ...87: A.z - c.t1 on
// the lane split, then the in-word pass of the inverse transform as one mod
// and three positional mulmods per word) against the reference row kernels
// of the *_core_packed.sol files, fed directly at the level of the kernel:
// the lanes of the split are chosen by the test, not produced by a forward
// transform, so that every lane the kernel reads (the scaled high lanes
// included) can sit at q - 1 and the accumulators at the extremes their
// bounds are stated for (tools/gen/model_ntt_dot.py, step 3).
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {q} from "../src/ZKNOX_dilithium_utils.sol";
import {_tablesMont} from "../src/ZKNOX_NTT_dilithium_mont.sol";
import {_tablesDot} from "../src/ZKNOX_NTT_dilithium_dot.sol";
import {_splitLanes, _matvecRowInvCCalldata} from "../src/dilithium44/ZKNOX_dilithium44_core_packed.sol";
import {_matvecRowDotCalldata} from "../src/dilithium44/ZKNOX_dilithium44_core_dot.sol";
import {_splitLanes65, _matvecRowInvCCalldata65} from "../src/dilithium65/ZKNOX_dilithium65_core_packed.sol";
import {_matvecRowDotCalldata65} from "../src/dilithium65/ZKNOX_dilithium65_core_dot.sol";
import {_splitLanes87, _matvecRowInvCCalldata87} from "../src/dilithium87/ZKNOX_dilithium87_core_packed.sol";
import {_matvecRowDotCalldata87} from "../src/dilithium87/ZKNOX_dilithium87_core_dot.sol";

// 2^128 mod q: the scaled high lanes of the split are 2^-128 times the coefficients
uint256 constant G128 = 2 ** 128 % q;

/// The two kernels on a key row left in the calldata. `key` is L + 1
/// polynomials in the layout of the expanded key ([32][32 words] each: the L
/// columns of the row, then t1), `lanes` L + 1 arrays of 64 words whose four
/// 64-bit lanes are what the dot kernel reads for the coefficients
/// 4w .. 4w + 3 (the last array: cHat).
contract RowHarness {
    /// the lane split of the dot kernels: even word l0 | l2 << 64, odd word l1 | l3 << 64
    function _splitDot(uint256[][] memory lanes) internal pure returns (uint256 zs) {
        uint256 n = lanes.length;
        assembly ("memory-safe") {
            zs := mload(0x40)
            mstore(0x40, add(zs, shl(12, n)))
        }
        for (uint256 j = 0; j < n; j++) {
            for (uint256 w = 0; w < 64; w++) {
                uint256 x = lanes[j][w];
                uint256 ev = (x & 0xffffffffffffffff) | (((x >> 128) & 0xffffffffffffffff) << 64);
                uint256 od = ((x >> 64) & 0xffffffffffffffff) | ((x >> 192) << 64);
                assembly ("memory-safe") {
                    let d := add(zs, add(shl(12, j), shl(6, w)))
                    mstore(d, ev)
                    mstore(add(d, 32), od)
                }
            }
        }
    }

    /// the packed coefficients the lanes stand for: lanes 2 and 3 times 2^128 modulo q
    function _coefficients(uint256[][] memory lanes, uint256 first, uint256 count)
        internal
        pure
        returns (uint256[][] memory zHat)
    {
        zHat = new uint256[][](count);
        for (uint256 j = 0; j < count; j++) {
            zHat[j] = new uint256[](64);
            for (uint256 w = 0; w < 64; w++) {
                uint256 x = lanes[first + j][w];
                zHat[j][w] = (x & 0xffffffffffffffff) | (((x >> 64) & 0xffffffffffffffff) << 64)
                    | (mulmod((x >> 128) & 0xffffffffffffffff, G128, q) << 128) | (mulmod(x >> 192, G128, q) << 192);
            }
        }
    }

    function row44(bytes calldata key, uint256[][] memory lanes)
        external
        pure
        returns (uint256[] memory dot, uint256[] memory ref)
    {
        require(key.length == 5 * 1056 && lanes.length == 5, "shape");
        uint256 aRow;
        uint256 t1;
        assembly ("memory-safe") {
            aRow := add(key.offset, 32)
            t1 := add(aRow, mul(4, 1056))
        }
        (, uint256 tiMont) = _tablesMont();
        (, uint256 tiDot) = _tablesDot();
        dot = new uint256[](64);
        ref = new uint256[](64);
        _matvecRowDotCalldata(aRow, _splitDot(lanes), t1, dot, tiDot + 256);
        uint256 zsRef = _splitLanes(_coefficients(lanes, 0, 4), _coefficients(lanes, 4, 1)[0]);
        _matvecRowInvCCalldata(aRow, zsRef, t1, ref, tiMont);
    }

    function row65(bytes calldata key, uint256[][] memory lanes)
        external
        pure
        returns (uint256[] memory dot, uint256[] memory ref)
    {
        require(key.length == 6 * 1056 && lanes.length == 6, "shape");
        uint256 aRow;
        uint256 t1;
        assembly ("memory-safe") {
            aRow := add(key.offset, 32)
            t1 := add(aRow, mul(5, 1056))
        }
        (, uint256 tiMont) = _tablesMont();
        (, uint256 tiDot) = _tablesDot();
        dot = new uint256[](64);
        ref = new uint256[](64);
        _matvecRowDotCalldata65(aRow, _splitDot(lanes), t1, dot, tiDot + 256);
        uint256 zsRef = _splitLanes65(_coefficients(lanes, 0, 5), _coefficients(lanes, 5, 1)[0]);
        _matvecRowInvCCalldata65(aRow, zsRef, t1, ref, tiMont);
    }

    function row87(bytes calldata key, uint256[][] memory lanes)
        external
        pure
        returns (uint256[] memory dot, uint256[] memory ref)
    {
        require(key.length == 8 * 1056 && lanes.length == 8, "shape");
        uint256 aRow;
        uint256 t1;
        assembly ("memory-safe") {
            aRow := add(key.offset, 32)
            t1 := add(aRow, mul(7, 1056))
        }
        (, uint256 tiMont) = _tablesMont();
        (, uint256 tiDot) = _tablesDot();
        dot = new uint256[](64);
        ref = new uint256[](64);
        _matvecRowDotCalldata87(aRow, _splitDot(lanes), t1, dot, tiDot + 256);
        uint256 zsRef = _splitLanes87(_coefficients(lanes, 0, 7), _coefficients(lanes, 7, 1)[0]);
        _matvecRowInvCCalldata87(aRow, zsRef, t1, ref, tiMont);
    }
}

contract MatvecRowDotTest is Test {
    RowHarness h;

    function setUp() public {
        h = new RowHarness();
    }

    /// One polynomial of the key, 32 words of eight 32-bit fields. mode 0:
    /// fields drawn below q. mode 1: every field q - 1. mode 2: q - 1 on the
    /// even fields, 0 on the odd ones. mode 3: the reverse. mode 4: zero.
    function _keyPoly(bytes memory key, uint256 f, uint256 seed, uint256 mode) internal pure {
        uint256 base = f * 1056;
        assembly ("memory-safe") {
            mstore(add(add(key, 32), base), 32)
        }
        for (uint256 m = 0; m < 32; m++) {
            uint256 w;
            uint256 r = uint256(keccak256(abi.encodePacked(seed, f, m)));
            for (uint256 k = 0; k < 8; k++) {
                uint256 v;
                if (mode == 0) v = ((r >> (32 * k)) & 0xffffffff) % q;
                else if (mode == 1) v = q - 1;
                else if (mode == 2) v = (k & 1) == 0 ? q - 1 : 0;
                else if (mode == 3) v = (k & 1) == 1 ? q - 1 : 0;
                w |= v << (32 * k);
            }
            assembly ("memory-safe") {
                mstore(add(add(key, 64), add(base, shl(5, m))), w)
            }
        }
    }

    /// 64 words of four lanes. mode 0: lanes drawn below q. mode 1: every
    /// lane q - 1. mode 2: lanes 0 and 1 at q - 1, lanes 2 and 3 at 0.
    /// mode 3: the reverse. mode 4: zero.
    function _lanes(uint256 seed, uint256 mode) internal pure returns (uint256[] memory A) {
        A = new uint256[](64);
        for (uint256 w = 0; w < 64; w++) {
            uint256 r = uint256(keccak256(abi.encodePacked(seed, "z", w)));
            for (uint256 k = 0; k < 4; k++) {
                uint256 v;
                if (mode == 0) v = ((r >> (32 * k)) & 0xffffffff) % q;
                else if (mode == 1) v = q - 1;
                else if (mode == 2) v = k < 2 ? q - 1 : 0;
                else if (mode == 3) v = k < 2 ? 0 : q - 1;
                A[w] |= v << (64 * k);
            }
        }
    }

    /// Patterns (L columns, then the c.t1 term), on what the kernel reads:
    ///   0  random lanes, random fields
    ///   1  every lane and every field at q - 1: every product at its maximum
    ///   2  cHat = 0: the largest raw lanes, L (q - 1)^2 + q 2^23
    ///   3  zHat = 0: the largest subtraction, the smallest raw lanes
    ///   4  A at q - 1 on the even fields only, t1 on the odd ones: lanes x0, x2
    ///      of every word at their maximum, x1, x3 at their minimum (the
    ///      largest difference of the in-word pass, against its bias)
    ///   5  the reverse: the smallest difference
    ///   6  as 2 with the low lanes (0, 1) of every word at q - 1 and the high
    ///      ones at 0: the low 128-bit lane of s and dd largest, the high one
    ///      smallest
    ///   7  the reverse of 6
    function _case(uint256 L, uint256 seed, uint256 pattern)
        internal
        pure
        returns (bytes memory key, uint256[][] memory lanes)
    {
        key = new bytes((L + 1) * 1056);
        lanes = new uint256[][](L + 1);
        for (uint256 j = 0; j <= L; j++) {
            bool last = j == L;
            uint256 km;
            uint256 zm;
            if (pattern == 0) (km, zm) = (0, 0);
            else if (pattern == 1) (km, zm) = (1, 1);
            else if (pattern == 2) (km, zm) = (1, last ? 4 : 1);
            else if (pattern == 3) (km, zm) = (1, last ? 1 : 4);
            else if (pattern == 4) (km, zm) = (last ? 3 : 2, 1);
            else if (pattern == 5) (km, zm) = (last ? 2 : 3, 1);
            else if (pattern == 6) (km, zm) = (1, last ? 4 : 2);
            else (km, zm) = (1, last ? 4 : 3);
            _keyPoly(key, j, seed, km);
            lanes[j] = _lanes(seed ^ (j + 1), zm);
        }
    }

    function _check(uint256 L, uint256 seed, uint256 pattern) internal view {
        (bytes memory key, uint256[][] memory lanes) = _case(L, seed, pattern);
        uint256[] memory dot;
        uint256[] memory ref;
        if (L == 4) (dot, ref) = h.row44(key, lanes);
        else if (L == 5) (dot, ref) = h.row65(key, lanes);
        else (dot, ref) = h.row87(key, lanes);
        for (uint256 w = 0; w < 64; w++) {
            assertEq(dot[w], ref[w], "row kernel differs from the reference");
            // canonical lanes
            for (uint256 k = 0; k < 4; k++) {
                assertLt((dot[w] >> (64 * k)) & 0xffffffffffffffff, q);
            }
        }
    }

    function testFuzz_row44_matches_reference(uint256 seed) public view {
        _check(4, seed, 0);
    }

    function testFuzz_row65_matches_reference(uint256 seed) public view {
        _check(5, seed, 0);
    }

    function testFuzz_row87_matches_reference(uint256 seed) public view {
        _check(7, seed, 0);
    }

    /// the extremes of the accumulators and of the in-word pass, for 4, 5 and 7 columns
    function test_row_saturated() public view {
        for (uint256 pattern = 1; pattern <= 7; pattern++) {
            _check(4, 0, pattern);
            _check(5, 0, pattern);
            _check(7, 0, pattern);
        }
    }
}
