// SPDX-License-Identifier: MIT
// The ML-DSA-44 kernels of DECISIONS.md ADR-013 (src/ZKNOX_dilithium_core_dot.sol)
// against the reference forms they replace in the verifiers
// (src/ZKNOX_dilithium_core_packed.sol) and against the scalar code:
//   - the z decoder without byte reversal, on random bytes and at the norm
//     boundaries;
//   - UseHint read off a fixed-point fraction, on random lanes and at the
//     boundaries of Decompose;
//   - the whole second stage (dot transforms, dot matvec, inverse tail,
//     hints) on random keys, vectors and hints, on the lanes that saturate
//     its bounds, from a calldata key and from a memory key.
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {q, PubKey} from "../src/ZKNOX_dilithium_utils.sol";
import {
    _unpackZPackedLazyCalldata,
    dilithiumCore1PackedCalldata,
    dilithiumCore2Calldata,
    readPubKeyCalldata,
    useHintPacked,
    _hintMasks,
    KEY_BYTES,
    KEY_POLYS,
    POLY_BYTES
} from "../src/ZKNOX_dilithium_core_packed.sol";
import {
    _unpackZRotCalldata,
    dilithiumCore1DotCalldata,
    dilithiumCore2DotCalldata,
    dilithiumCore2DotPacked,
    useHintFrac
} from "../src/ZKNOX_dilithium_core_dot.sol";
import {useHintDilithium} from "../src/ZKNOX_hint.sol";
import {Constants} from "./seed.sol";
import {PythonSigner} from "../src/ZKNOX_PythonSigner.sol";

/// external entry points, so that the kernels see calldata
contract DotHarness {
    function unpackRot(bytes calldata zb) external pure returns (uint256[][] memory, bool) {
        return _unpackZRotCalldata(zb);
    }

    function unpackRef(bytes calldata zb) external pure returns (uint256[][] memory, bool) {
        return _unpackZPackedLazyCalldata(zb);
    }

    function core1Dot(bytes calldata sig) external pure returns (bool ok, bytes32 zh, uint256[4] memory masks) {
        uint256[][] memory zp;
        (ok, zp, masks) = dilithiumCore1DotCalldata(sig);
        zh = ok ? keccak256(abi.encode(zp)) : bytes32(0);
    }

    function core1Ref(bytes calldata sig) external pure returns (bool ok, bytes32 zh, uint256[4] memory masks) {
        uint256[][] memory zp;
        (ok, zp, masks) = dilithiumCore1PackedCalldata(sig);
        zh = ok ? keccak256(abi.encode(zp)) : bytes32(0);
    }

    function core2Dot(bytes calldata key, uint256[][] memory z, uint256[] memory c, uint256[4] memory masks)
        external
        view
        returns (bytes memory w1, uint256 gasUsed)
    {
        uint256 g = gasleft();
        w1 = dilithiumCore2DotCalldata(key, z, c, masks);
        gasUsed = g - gasleft();
    }

    function core2Ref(bytes calldata key, uint256[][] memory z, uint256[] memory c, uint256[4] memory masks)
        external
        view
        returns (bytes memory w1, uint256 gasUsed)
    {
        uint256 g = gasleft();
        w1 = dilithiumCore2Calldata(key, z, c, masks);
        gasUsed = g - gasleft();
    }

    /// the memory-key forms on the same key bytes (read in place from one copy)
    function core2DotMem(bytes calldata key, uint256[][] memory z, uint256[] memory c, uint256[4] memory masks)
        external
        pure
        returns (bytes memory)
    {
        return dilithiumCore2DotPacked(readPubKeyCalldata(key), z, c, masks);
    }

    /// same, on rows that are not laid out as the key blob (each polynomial its own array)
    function core2DotMemScattered(bytes calldata key, uint256[][] memory z, uint256[] memory c, uint256[4] memory masks)
        external
        pure
        returns (bytes memory)
    {
        PubKey memory pk = readPubKeyCalldata(key);
        for (uint256 i = 0; i < 4; i++) {
            for (uint256 j = 0; j < 4; j++) {
                uint256[] memory src = pk.aHat[i][j];
                uint256[] memory cp = new uint256[](32);
                for (uint256 m = 0; m < 32; m++) {
                    cp[m] = src[m];
                }
                // a gap between the copies, so that no two are 1056 bytes apart
                new uint256[](1 + j);
                pk.aHat[i][j] = cp;
            }
        }
        return dilithiumCore2DotPacked(pk, z, c, masks);
    }
}

contract DilithiumCoreDotTest is Test {
    DotHarness h = new DotHarness();
    PythonSigner pythonSigner = new PythonSigner();

    uint256 constant Q4 = q | (q << 64) | (q << 128) | (q << 192);

    // ------------------------------------------------------------------ z decoder

    function _assertZ(bytes memory zb) internal view returns (bool) {
        (uint256[][] memory a, bool oka) = h.unpackRot(zb);
        (uint256[][] memory b, bool okb) = h.unpackRef(zb);
        assertEq(oka, okb);
        for (uint256 i = 0; i < 4; i++) {
            assertEq(a[i].length, 64);
            for (uint256 w = 0; w < 64; w++) {
                assertEq(a[i][w], b[i][w]);
            }
        }
        return oka;
    }

    /// random bytes: mostly out of norm, every field value and every byte pattern exercised
    function testFuzz_unpackZRot(bytes32 seed) public view {
        bytes memory zb = new bytes(2304);
        for (uint256 i = 0; i < 2304; i += 32) {
            bytes32 w = keccak256(abi.encodePacked(seed, i));
            for (uint256 k = 0; k < 32 && i + k < 2304; k++) {
                zb[i + k] = w[k];
            }
        }
        _assertZ(zb);
    }

    /// fields at the norm boundary: 78 / 79 and 262065 / 262066, in every field
    /// position of both groups of a pair
    function test_unpackZRot_boundaries() public view {
        uint256[4] memory vals = [uint256(78), 79, 262065, 262066];
        for (uint256 v = 0; v < 4; v++) {
            for (uint256 pos = 0; pos < 8; pos++) {
                bytes memory zb = new bytes(2304);
                // all fields = 131072 (z = 0) except one field per pair of groups at `pos`
                for (uint256 g = 0; g < 256; g++) {
                    uint256 V;
                    for (uint256 f = 0; f < 4; f++) {
                        V |= (4 * (g & 1) + f == pos ? vals[v] : 131072) << (18 * f);
                    }
                    for (uint256 b = 0; b < 9; b++) {
                        zb[9 * g + b] = bytes1(uint8(V >> (8 * b)));
                    }
                }
                assertEq(_assertZ(zb), v == 1 || v == 2);
            }
        }
        // all ones, all zeros
        bytes memory ff = new bytes(2304);
        for (uint256 i = 0; i < 2304; i++) {
            ff[i] = 0xff;
        }
        assertFalse(_assertZ(ff));
        assertFalse(_assertZ(new bytes(2304)));
    }

    function _sign(string memory mode) internal returns (bytes memory sig) {
        (bytes memory cTilde, bytes memory zb, bytes memory hb) = pythonSigner.sign(
            "pythonref",
            "0x1111222233334444111122223333444411112222333344441111222233334444",
            mode,
            Constants.SEED_POSTQUANTUM_STR
        );
        sig = abi.encodePacked(cTilde, zb, hb);
    }

    /// first stage on a real signature, then with one bit of z or of h flipped
    function test_core1Dot_real_signature() public {
        bytes memory sig = _sign("NIST");
        (bool ok, bytes32 zh, uint256[4] memory masks) = h.core1Dot(sig);
        (bool ok2, bytes32 zh2, uint256[4] memory masks2) = h.core1Ref(sig);
        assertTrue(ok);
        assertTrue(ok2);
        assertEq(zh, zh2);
        for (uint256 i = 0; i < 4; i++) {
            assertEq(masks[i], masks2[i]);
        }
        for (uint256 k = 0; k < 40; k++) {
            bytes memory bad = abi.encodePacked(sig);
            uint256 at = 32 + (uint256(keccak256(abi.encodePacked(k))) % 2388);
            bad[at] = bytes1(uint8(bad[at]) ^ uint8(1 << (k % 8)));
            (ok, zh,) = h.core1Dot(bad);
            (ok2, zh2,) = h.core1Ref(bad);
            assertEq(ok, ok2);
            assertEq(zh, zh2);
        }
    }

    // ------------------------------------------------------------------ UseHint

    function _poly(uint256 seed) internal pure returns (uint256[] memory p) {
        p = new uint256[](256);
        for (uint256 i = 0; i < 256; i++) {
            p[i] = uint256(keccak256(abi.encodePacked(seed, i))) % q;
        }
    }

    /// random canonical lanes, random hints of any density: fraction form vs packed form vs scalar
    function testFuzz_useHintFrac(uint256 seed, uint256 density) public pure {
        uint256[][] memory hh = new uint256[][](4);
        uint256[][] memory rE = new uint256[][](4);
        uint256[][] memory rP = new uint256[][](4);
        uint256 dens = 1 + density % 8;
        for (uint256 i = 0; i < 4; i++) {
            hh[i] = new uint256[](256);
            rE[i] = _poly(seed ^ (100 + i));
            rP[i] = new uint256[](64);
            for (uint256 j = 0; j < 256; j++) {
                hh[i][j] = uint256(keccak256(abi.encodePacked(seed, i, j))) % dens == 0 ? 1 : 0;
                rP[i][j >> 2] |= rE[i][j] << (64 * (j & 3));
            }
        }
        bytes32 got = keccak256(useHintFrac(_hintMasks(hh), rP));
        assertEq(got, keccak256(useHintPacked(_hintMasks(hh), rP)));
        assertEq(got, keccak256(useHintDilithium(hh, rE)));
    }

    /// the boundary values of Decompose (multiples of gamma2 and of 2 gamma2, the
    /// wrap of the last half-interval), every lane position, no hint / hints
    function test_useHintFrac_boundaries() public pure {
        uint256[24] memory vals = [
            uint256(0),
            1,
            95231,
            95232,
            95233,
            190463,
            190464,
            190465,
            285695,
            285696,
            285697,
            4190208,
            4190209,
            q - 285697,
            q - 285696,
            q - 190465,
            q - 190464,
            q - 190463,
            q - 95234,
            q - 95233,
            q - 95232,
            q - 95231,
            q - 2,
            q - 1
        ];
        for (uint256 hv = 0; hv < 3; hv++) {
            for (uint256 rot = 0; rot < 4; rot++) {
                uint256[][] memory hh = new uint256[][](4);
                uint256[][] memory rE = new uint256[][](4);
                uint256[][] memory rP = new uint256[][](4);
                for (uint256 i = 0; i < 4; i++) {
                    hh[i] = new uint256[](256);
                    rE[i] = new uint256[](256);
                    rP[i] = new uint256[](64);
                    for (uint256 j = 0; j < 256; j++) {
                        uint256 v = vals[(j + rot + 7 * i) % 24];
                        rE[i][j] = v;
                        rP[i][j >> 2] |= v << (64 * (j & 3));
                        hh[i][j] = hv == 0 ? 0 : (hv == 1 ? 1 : ((j + i) % 3 != 0 ? 1 : 0));
                    }
                }
                assertEq(keccak256(useHintFrac(_hintMasks(hh), rP)), keccak256(useHintDilithium(hh, rE)));
            }
        }
    }

    // ------------------------------------------------------------------ second stage

    /// a key of the calldata layout. mode 0: fields drawn below q. mode 1: every
    /// field q - 1. mode 2: A at q - 1 on the odd fields and 0 on the even ones,
    /// t1 the other way round. mode 3: the mirror of mode 2.
    function _key(uint256 seed, uint256 mode) internal pure returns (bytes memory key) {
        key = new bytes(KEY_BYTES);
        for (uint256 f = 0; f < KEY_POLYS; f++) {
            uint256 base = f * POLY_BYTES;
            assembly ("memory-safe") {
                mstore(add(add(key, 32), base), 32)
            }
            // the parity of the fields set to q - 1 in modes 2 and 3
            uint256 par = (mode == 2) == (f < KEY_POLYS - 4) ? 1 : 0;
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
        uint256 t = KEY_POLYS * POLY_BYTES;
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
        returns (uint256[][] memory z, uint256[] memory c, uint256[4] memory masks)
    {
        z = new uint256[][](4);
        for (uint256 j = 0; j < 4; j++) {
            if (pattern == 0) z[j] = _packed(seed ^ (j + 1), (seed >> j) & 1 == 1 ? Q4 : 0);
            else z[j] = _shape(pattern == 1 ? 1 : (pattern == 4 ? 0 : 3));
        }
        if (pattern == 0) c = _packed(seed ^ 77, 0);
        else c = _shape(pattern == 1 ? 2 : (pattern == 3 ? 0 : 3));
        for (uint256 i = 0; i < 4; i++) {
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
            (uint256[][] memory z, uint256[] memory c, uint256[4] memory masks) = _inputs(seed, pattern);
            (ref, gasRef) = h.core2Ref(key, z, c, masks);
        }
        {
            (uint256[][] memory z, uint256[] memory c, uint256[4] memory masks) = _inputs(seed, pattern);
            (got, gasDot) = h.core2Dot(key, z, c, masks);
        }
        assertEq(got.length, 768);
        assertEq(keccak256(got), keccak256(ref));
        {
            (uint256[][] memory z, uint256[] memory c, uint256[4] memory masks) = _inputs(seed, pattern);
            assertEq(keccak256(h.core2DotMem(key, z, c, masks)), keccak256(ref));
        }
    }

    /// random key (fields < q), random lazy z, random c, random hint masks
    function testFuzz_core2Dot_matches_reference(uint256 seed) public view {
        _checkCore2(seed, 0);
    }

    /// the inputs that reach the bounds of the dot products, of the
    /// accumulators and of the in-word pass, in the coefficient domain and in
    /// the NTT domain
    function test_core2Dot_saturated() public view {
        for (uint256 pattern = 1; pattern <= 6; pattern++) {
            _checkCore2(0, pattern);
        }
    }

    /// memory key whose rows are not laid out as the blob: the copy path of _matvecRowDotMem
    function test_core2Dot_mem_scattered() public view {
        bytes memory key = _key(42, 0);
        (uint256[][] memory z, uint256[] memory c, uint256[4] memory masks) = _inputs(42, 0);
        (bytes memory ref,) = h.core2Ref(key, z, c, masks);
        (z, c, masks) = _inputs(42, 0);
        assertEq(keccak256(h.core2DotMemScattered(key, z, c, masks)), keccak256(ref));
    }

    function test_core2Dot_gas() public view {
        (uint256 gasDot, uint256 gasRef) = _checkCore2(1, 0);
        console.log("second stage, reference kernels:", gasRef);
        console.log("second stage, dot kernels      :", gasDot);
    }
}
