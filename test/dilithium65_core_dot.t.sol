// SPDX-License-Identifier: MIT
// The ML-DSA-65 kernels of DECISIONS.md ADR-013 (src/ZKNOX_dilithium65_core_dot.sol)
// against the reference forms they replace in the verifier
// (src/ZKNOX_dilithium65_core_packed.sol):
//   - the z decoder without byte reversal, on random bytes, at the norm
//     boundaries, and with any bytes around the 3,200 it decodes (its reads
//     start one byte early);
//   - the first stage on the NIST KAT signature and on bit flips of it;
//   - the whole second stage (dot transforms, five-column dot matvec, inverse
//     tail, hints) on random keys, vectors and hints, and on the inputs that
//     saturate its bounds, in the coefficient domain and in the NTT domain.
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {q} from "../src/ZKNOX_dilithium_utils.sol";
import {
    _unpackZPackedLazyCalldata65,
    dilithiumCore1PackedCalldata65,
    dilithiumCore2Calldata65,
    KEY_BYTES65,
    KEY_POLYS65,
    POLY_BYTES65
} from "../src/ZKNOX_dilithium65_core_packed.sol";
import {
    _unpackZRotCalldata65,
    dilithiumCore1DotCalldata65,
    dilithiumCore2DotCalldata65
} from "../src/ZKNOX_dilithium65_core_dot.sol";

/// external entry points, so that the kernels see calldata
contract DotHarness65 {
    function unpackRot(bytes calldata zb) external pure returns (uint256[][] memory, bool) {
        return _unpackZRotCalldata65(zb);
    }

    function unpackRef(bytes calldata zb) external pure returns (uint256[][] memory, bool) {
        return _unpackZPackedLazyCalldata65(zb);
    }

    /// gas of the two decoders on the same bytes (allocation of the five polynomials included)
    function unpackGas(bytes calldata zb) external view returns (uint256 gasRot, uint256 gasRef) {
        uint256 g = gasleft();
        _unpackZRotCalldata65(zb);
        gasRot = g - gasleft();
        g = gasleft();
        _unpackZPackedLazyCalldata65(zb);
        gasRef = g - gasleft();
    }

    /// z as bytes 1 .. 3200 of a larger blob: one foreign byte before, the rest after
    function unpackRotWithin(bytes calldata blob) external pure returns (uint256[][] memory, bool) {
        return _unpackZRotCalldata65(blob[1:3201]);
    }

    function core1Dot(bytes calldata sig) external pure returns (bool ok, bytes32 zh, uint256[6] memory masks) {
        uint256[][] memory zp;
        (ok, zp, masks) = dilithiumCore1DotCalldata65(sig);
        zh = ok ? keccak256(abi.encode(zp)) : bytes32(0);
    }

    function core1Ref(bytes calldata sig) external pure returns (bool ok, bytes32 zh, uint256[6] memory masks) {
        uint256[][] memory zp;
        (ok, zp, masks) = dilithiumCore1PackedCalldata65(sig);
        zh = ok ? keccak256(abi.encode(zp)) : bytes32(0);
    }

    function core2Dot(bytes calldata key, uint256[][] memory z, uint256[] memory c, uint256[6] memory masks)
        external
        view
        returns (bytes memory w1, uint256 gasUsed)
    {
        uint256 g = gasleft();
        w1 = dilithiumCore2DotCalldata65(key, z, c, masks);
        gasUsed = g - gasleft();
    }

    function core2Ref(bytes calldata key, uint256[][] memory z, uint256[] memory c, uint256[6] memory masks)
        external
        view
        returns (bytes memory w1, uint256 gasUsed)
    {
        uint256 g = gasleft();
        w1 = dilithiumCore2Calldata65(key, z, c, masks);
        gasUsed = g - gasleft();
    }
}

contract Dilithium65CoreDotTest is Test {
    DotHarness65 h = new DotHarness65();

    uint256 constant Q4 = q | (q << 64) | (q << 128) | (q << 192);

    // ------------------------------------------------------------------ z decoder

    function _assertSame(uint256[][] memory a, bool oka, uint256[][] memory b, bool okb) internal pure {
        assertEq(oka, okb);
        assertEq(a.length, 5);
        for (uint256 i = 0; i < 5; i++) {
            assertEq(a[i].length, 64);
            for (uint256 w = 0; w < 64; w++) {
                assertEq(a[i][w], b[i][w]);
            }
        }
    }

    function _assertZ(bytes memory zb) internal view returns (bool) {
        (uint256[][] memory a, bool oka) = h.unpackRot(zb);
        (uint256[][] memory b, bool okb) = h.unpackRef(zb);
        _assertSame(a, oka, b, okb);
        return oka;
    }

    function _random(bytes32 seed, uint256 n) internal pure returns (bytes memory zb) {
        zb = new bytes(n);
        for (uint256 i = 0; i < n; i += 32) {
            bytes32 w = keccak256(abi.encodePacked(seed, i));
            for (uint256 k = 0; k < 32 && i + k < n; k++) {
                zb[i + k] = w[k];
            }
        }
    }

    /// random bytes: mostly out of norm, every field value and every byte pattern exercised
    function testFuzz_unpackZRot65(bytes32 seed) public view {
        _assertZ(_random(seed, 3200));
    }

    /// 1,280 fields equal to `fill` except the fields at position `pos` (0 .. 7)
    /// of every pair of groups, equal to `val`
    function _fields(uint256 fill, uint256 pos, uint256 val) internal pure returns (bytes memory zb) {
        zb = new bytes(3200);
        for (uint256 g = 0; g < 320; g++) {
            uint256 V;
            for (uint256 f = 0; f < 4; f++) {
                V |= (4 * (g & 1) + f == pos ? val : fill) << (20 * f);
            }
            for (uint256 b = 0; b < 10; b++) {
                // forge-lint: disable-next-line(unsafe-typecast)
                zb[10 * g + b] = bytes1(uint8(V >> (8 * b)));
            }
        }
    }

    /// fields at the norm boundary: 196 / 197 and 1048379 / 1048380, in every
    /// field position of both groups of a pair
    function test_unpackZRot65_boundaries() public view {
        uint256[4] memory vals = [uint256(196), 197, 1048379, 1048380];
        for (uint256 v = 0; v < 4; v++) {
            for (uint256 pos = 0; pos < 8; pos++) {
                // every other field = 2^19 (z = 0)
                assertEq(_assertZ(_fields(524288, pos, vals[v])), v == 1 || v == 2);
            }
        }
        // one field of all ones or all zeros among in-norm ones, all ones, all zeros
        for (uint256 pos = 0; pos < 8; pos++) {
            assertFalse(_assertZ(_fields(524288, pos, 0xfffff)));
            assertFalse(_assertZ(_fields(524288, pos, 0)));
        }
        bytes memory ff = new bytes(3200);
        for (uint256 i = 0; i < 3200; i++) {
            ff[i] = 0xff;
        }
        assertFalse(_assertZ(ff));
        assertFalse(_assertZ(new bytes(3200)));
    }

    /// Isolate one field in each position of the final 80-byte iteration.
    /// This covers all three windows and every check across their boundaries.
    function test_unpackZRot65_lastWindow() public view {
        bytes memory zb = _fields(524288, 0, 524288);
        uint256[4] memory vals = [uint256(196), 197, 1048379, 1048380];
        for (uint256 pos = 0; pos < 32; pos++) {
            uint256 start = 3120 + (pos / 2) * 5;
            for (uint256 v = 0; v <= 4; v++) {
                uint256 x = v == 4 ? 524288 : vals[v];
                uint256 pair = pos % 2 == 0 ? x | (524288 << 20) : 524288 | (x << 20);
                for (uint256 b = 0; b < 5; b++) {
                    // forge-lint: disable-next-line(unsafe-typecast)
                    zb[start + b] = bytes1(uint8(pair >> (8 * b)));
                }
                if (v != 4) assertEq(_assertZ(zb), v == 1 || v == 2);
            }
        }
    }

    /// The loads span adjacent bytes. Neither the byte immediately before z
    /// nor the bytes after it change the decoded values or the norm flag.
    function testFuzz_unpackZRot65_foreign_bytes(bytes32 seed, bytes1 before, bytes32 after_) public view {
        bytes memory zb = seed == bytes32(0) ? _fields(524288, 0, 524288) : _random(seed, 3200);
        (uint256[][] memory b, bool okb) = h.unpackRef(zb);
        (uint256[][] memory a, bool oka) = h.unpackRotWithin(abi.encodePacked(before, zb, after_));
        _assertSame(a, oka, b, okb);
    }

    /// in-norm z with the foreign byte at both extremes
    function test_unpackZRot65_foreign_bytes_in_norm() public view {
        bytes memory zb = _fields(524288, 3, 197);
        (uint256[][] memory b, bool okb) = h.unpackRef(zb);
        assertTrue(okb);
        (uint256[][] memory a, bool oka) =
            h.unpackRotWithin(abi.encodePacked(bytes1(0xff), zb, bytes32(type(uint256).max)));
        _assertSame(a, oka, b, okb);
        (a, oka) = h.unpackRotWithin(abi.encodePacked(bytes1(0x00), zb, bytes32(0)));
        _assertSame(a, oka, b, okb);
    }

    /// first stage on the NIST KAT signature, then with one bit of z or of h flipped
    function test_core1Dot65_real_signature() public view {
        bytes memory sig = vm.parseJsonBytes(vm.readFile("test/KAT/mldsa65_kat0.json"), ".sig");
        assertEq(sig.length, 3309);
        (bool ok, bytes32 zh, uint256[6] memory masks) = h.core1Dot(sig);
        (bool ok2, bytes32 zh2, uint256[6] memory masks2) = h.core1Ref(sig);
        assertTrue(ok);
        assertTrue(ok2);
        assertEq(zh, zh2);
        for (uint256 i = 0; i < 6; i++) {
            assertEq(masks[i], masks2[i]);
        }
        for (uint256 k = 0; k < 40; k++) {
            bytes memory bad = abi.encodePacked(sig);
            uint256 at = 48 + (uint256(keccak256(abi.encodePacked(k))) % 3261);
            bad[at] = bytes1(uint8(bad[at]) ^ (uint8(1) << uint8(k % 8)));
            (ok, zh,) = h.core1Dot(bad);
            (ok2, zh2,) = h.core1Ref(bad);
            assertEq(ok, ok2);
            assertEq(zh, zh2);
        }
    }

    // ------------------------------------------------------------------ second stage

    /// a key of the calldata layout. mode 0: fields drawn below q. mode 1: every
    /// field q - 1. mode 2: A at q - 1 on the odd fields and 0 on the even ones,
    /// t1 the other way round. mode 3: the mirror of mode 2.
    function _key(uint256 seed, uint256 mode) internal pure returns (bytes memory key) {
        key = new bytes(KEY_BYTES65);
        for (uint256 f = 0; f < KEY_POLYS65; f++) {
            uint256 base = f * POLY_BYTES65;
            assembly ("memory-safe") {
                mstore(add(add(key, 32), base), 32)
            }
            // the parity of the fields set to q - 1 in modes 2 and 3
            uint256 par = (mode == 2) == (f < KEY_POLYS65 - 6) ? 1 : 0;
            for (uint256 m = 0; m < 32; m++) {
                uint256 w;
                if (mode == 0) {
                    uint256 r = uint256(keccak256(abi.encodePacked(seed, f, m)));
                    for (uint256 k = 0; k < 8; k++) {
                        w |= (((r >> (32 * k)) & 0xffffffff) % q) << (32 * k);
                    }
                } else {
                    for (uint256 k = 0; k < 8; k++) {
                        if (mode == 1 || (k & 1) == par) w |= (q - 1) << (32 * k);
                    }
                }
                assembly ("memory-safe") {
                    mstore(add(add(key, 64), add(base, shl(5, m))), w)
                }
            }
        }
        uint256 t = KEY_POLYS65 * POLY_BYTES65;
        assembly ("memory-safe") {
            mstore(add(add(key, 32), t), 64)
        }
    }

    /// 64 packed words of lanes < q, plus `lift` (0 or q on every lane)
    function _packed(uint256 seed, uint256 lift) internal pure returns (uint256[] memory A) {
        A = new uint256[](64);
        for (uint256 w = 0; w < 64; w++) {
            uint256 r = uint256(keccak256(abi.encodePacked(seed, w)));
            A[w] = ((r & 0xffffffff) % q) | ((((r >> 32) & 0xffffffff) % q) << 64)
                | ((((r >> 64) & 0xffffffff) % q) << 128) | ((((r >> 96) & 0xffffffff) % q) << 192);
            A[w] += lift;
        }
    }

    /// saturating polynomials. kind 0: zero. kind 1: every lane 2q - 1 (lazy
    /// maximum of the forward kernel's input). kind 2: every lane q - 1.
    /// kind 3: (q - 1) at coefficient 0 only, whose transform is q - 1 at
    /// every position (the maximum of the matvec's operands).
    function _shape(uint256 kind) internal pure returns (uint256[] memory A) {
        A = new uint256[](64);
        if (kind == 3) {
            A[0] = q - 1;
        } else if (kind != 0) {
            uint256 v = kind == 1 ? 2 * q - 1 : q - 1;
            for (uint256 w = 0; w < 64; w++) {
                A[w] = v | (v << 64) | (v << 128) | (v << 192);
            }
        }
    }

    /// random inputs (pattern 0) or one of the saturating patterns:
    ///   1  z lanes 2q - 1, c lanes q - 1
    ///   2  zHat and cHat at q - 1 everywhere: every product at its maximum
    ///   3  zHat at q - 1, c = 0: the largest raw lanes of the matvec
    ///   4  z = 0, cHat at q - 1: the largest subtraction, the smallest raw lanes
    ///   5, 6  pattern 2 on the keys of modes 2 and 3: lanes 0 and 2 of every
    ///      word at their minimum and lanes 1 and 3 at their maximum, and the
    ///      reverse (the two extremes of the differences of the in-word pass)
    function _inputs(uint256 seed, uint256 pattern)
        internal
        pure
        returns (uint256[][] memory z, uint256[] memory c, uint256[6] memory masks)
    {
        z = new uint256[][](5);
        for (uint256 j = 0; j < 5; j++) {
            if (pattern == 0) z[j] = _packed(seed ^ (j + 1), (seed >> j) & 1 == 1 ? Q4 : 0);
            else z[j] = _shape(pattern == 1 ? 1 : (pattern == 4 ? 0 : 3));
        }
        if (pattern == 0) c = _packed(seed ^ 77, 0);
        else c = _shape(pattern == 1 ? 2 : (pattern == 3 ? 0 : 3));
        for (uint256 i = 0; i < 6; i++) {
            masks[i] = pattern != 0
                ? type(uint256).max
                : uint256(keccak256(abi.encodePacked(seed, "h", i)))
                    & uint256(keccak256(abi.encodePacked(seed, "g", i)));
        }
    }

    function _checkCore2(uint256 seed, uint256 pattern) internal view returns (uint256 gasDot, uint256 gasRef) {
        bytes memory key = _key(seed, pattern == 0 ? 0 : (pattern < 5 ? 1 : pattern - 3));
        bytes memory ref;
        bytes memory got;
        {
            (uint256[][] memory z, uint256[] memory c, uint256[6] memory masks) = _inputs(seed, pattern);
            (ref, gasRef) = h.core2Ref(key, z, c, masks);
        }
        {
            (uint256[][] memory z, uint256[] memory c, uint256[6] memory masks) = _inputs(seed, pattern);
            (got, gasDot) = h.core2Dot(key, z, c, masks);
        }
        assertEq(got.length, 768);
        assertEq(keccak256(got), keccak256(ref));
    }

    /// random key (fields < q), random lazy z, random c, random hint masks
    function testFuzz_core2Dot65_matches_reference(uint256 seed) public view {
        _checkCore2(seed, 0);
    }

    /// the inputs that reach the bounds of the dot products, of the
    /// accumulators and of the in-word pass
    function test_core2Dot65_saturated() public view {
        for (uint256 pattern = 1; pattern <= 6; pattern++) {
            _checkCore2(0, pattern);
        }
    }

    function test_dot65_gas() public view {
        (uint256 gasDot, uint256 gasRef) = _checkCore2(1, 0);
        console.log("second stage, reference kernels:", gasRef);
        console.log("second stage, dot kernels      :", gasDot);
        (gasDot, gasRef) = h.unpackGas(_fields(524288, 0, 524288));
        console.log("z decoder, byte reversal       :", gasRef);
        console.log("z decoder, rotations           :", gasDot);
    }
}
