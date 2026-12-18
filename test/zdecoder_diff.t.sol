// SPDX-License-Identifier: MIT
// Differential test of the z decoders: the patched _unpackZRotCalldata{,65,87}
// against the versions of perf/dot-kernels 5490308 (copied below, renamed), on
// signatures built field by field with the values around the norm bounds.
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {BadLength, _ZLO, _ZHI, _B24, _ZQG1, _M18X4} from "../src/ZKNOX_dilithium_core_packed.sol";
import {_ZLO65, _ZHI65, _ZQG1_65} from "../src/ZKNOX_dilithium65_core_packed.sol";
import {_ZLO87, _ZHI87} from "../src/ZKNOX_dilithium87_core_packed.sol";
import {
    _unpackZRotCalldata,
    _ZR1A,
    _ZK1A,
    _ZR1B,
    _ZK1B,
    _ZR1C,
    _ZK1C,
    _ZR2A,
    _ZK2A,
    _ZT2A,
    _ZR2B,
    _ZK2B,
    _ZT2B
} from "../src/ZKNOX_dilithium_core_dot.sol";
import {
    _unpackZRotCalldata65,
    _Z65R1A,
    _Z65K1A,
    _Z65R1B,
    _Z65K1B,
    _Z65R2A,
    _Z65K2A,
    _Z65R2B,
    _Z65K2B,
    _Z65TE,
    _Z65TO
} from "../src/ZKNOX_dilithium65_core_dot.sol";
import {_unpackZRotCalldata87} from "../src/ZKNOX_dilithium87_core_dot.sol";

function oldUnpackZ44(bytes calldata zBytes) pure returns (uint256[][] memory zp, bool normOk) {
    if (zBytes.length != 2304) revert BadLength();
    zp = new uint256[][](4);
    for (uint256 i = 0; i < 4; i++) {
        zp[i] = new uint256[](64);
    }
    uint256 good;
    assembly ("memory-safe") {
        good := not(0)
        let src := zBytes.offset
        for { let i := 0 } lt(i, 4) { i := add(i, 1) } {
            let dst := add(mload(add(zp, add(32, shl(5, i)))), 32)
            // 32 pairs of groups per polynomial: 18 bytes read as one word (the
            // last read runs 14 bytes past the region, only the top 18 are used)
            for { let e := add(dst, 0x800) } lt(dst, e) { dst := add(dst, 64) } {
                let w := calldataload(src)
                src := add(src, 18)
                // bytes swapped in pairs; an add, not an or (the halves are disjoint):
                // the optimizer would distribute the five masks below over an or
                // and compute three operations per mask instead of one
                w := add(
                    shr(8, and(w, 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00)),
                    shl(8, and(w, 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff))
                )
                {
                    let V :=
                        and(
                            or(
                                or(mulmod(and(w, _ZR1A), _ZK1A, not(0)), mulmod(and(w, _ZR1B), _ZK1B, not(0))),
                                mulmod(and(w, _ZR1C), _ZK1C, not(0))
                            ),
                            _M18X4
                        )
                    // f >= 79 and f <= 262065: bit 24 of each lane of both (f + 2^24 - lo) and
                    // (2^24 + hi - f) stays set; the lanes' bits 24 are checked once at the end
                    good := and(good, and(add(V, _ZLO), sub(_ZHI, V)))
                    // z = q + gamma1 - f, lazy (in (0, 2q))
                    mstore(dst, sub(_ZQG1, V))
                }
                {
                    let V :=
                        or(
                            and(mulmod(and(w, _ZR2A), _ZK2A, not(0)), _ZT2A),
                            and(mulmod(and(w, _ZR2B), _ZK2B, not(0)), _ZT2B)
                        )
                    good := and(good, and(add(V, _ZLO), sub(_ZHI, V)))
                    mstore(add(dst, 32), sub(_ZQG1, V))
                }
            }
        }
    }
    normOk = (good & _B24) == _B24;
}

function oldUnpackZ65(bytes calldata zBytes) pure returns (uint256[][] memory zp, bool normOk) {
    if (zBytes.length != 3200) revert BadLength();
    zp = new uint256[][](5);
    for (uint256 i = 0; i < 5; i++) {
        zp[i] = new uint256[](64);
    }
    uint256 good;
    assembly ("memory-safe") {
        good := not(0)
        let src := sub(zBytes.offset, 1)
        for { let i := 0 } lt(i, 5) { i := add(i, 1) } {
            let dst := add(mload(add(zp, add(32, shl(5, i)))), 32)
            // 32 pairs of groups per polynomial
            for { let e := add(dst, 0x800) } lt(dst, e) { dst := add(dst, 64) } {
                let w := calldataload(src)
                src := add(src, 20)
                // bytes swapped in pairs; an add, not an or (the halves are disjoint):
                // the optimizer would distribute the masks below over an or
                w := add(
                    shr(8, and(w, 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00)),
                    shl(8, and(w, 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff))
                )
                {
                    let V :=
                        or(
                            and(mulmod(and(w, _Z65R1A), _Z65K1A, not(0)), _Z65TE),
                            and(mulmod(and(w, _Z65R1B), _Z65K1B, not(0)), _Z65TO)
                        )
                    // f >= 197 and f <= 1048379: bit 24 of each lane of both (f + 2^24 - lo) and
                    // (2^24 + hi - f) stays set; the lanes' bits 24 are checked once at the end
                    good := and(good, and(add(V, _ZLO65), sub(_ZHI65, V)))
                    // z = q + gamma1 - f, lazy (in (0, 2q))
                    mstore(dst, sub(_ZQG1_65, V))
                }
                {
                    let V :=
                        or(
                            and(mulmod(and(w, _Z65R2A), _Z65K2A, not(0)), _Z65TE),
                            and(mulmod(and(w, _Z65R2B), _Z65K2B, not(0)), _Z65TO)
                        )
                    good := and(good, and(add(V, _ZLO65), sub(_ZHI65, V)))
                    mstore(add(dst, 32), sub(_ZQG1_65, V))
                }
            }
        }
    }
    normOk = (good & _B24) == _B24;
}

function oldUnpackZ87(bytes calldata zBytes) pure returns (uint256[][] memory zp, bool normOk) {
    if (zBytes.length != 4480) revert BadLength();
    zp = new uint256[][](7);
    for (uint256 i = 0; i < 7; i++) {
        zp[i] = new uint256[](64);
    }
    uint256 good;
    assembly ("memory-safe") {
        good := not(0)
        let src := sub(zBytes.offset, 1)
        for { let i := 0 } lt(i, 7) { i := add(i, 1) } {
            let dst := add(mload(add(zp, add(32, shl(5, i)))), 32)
            // 32 pairs of groups per polynomial
            for { let e := add(dst, 0x800) } lt(dst, e) { dst := add(dst, 64) } {
                let w := calldataload(src)
                src := add(src, 20)
                // bytes swapped in pairs; an add, not an or (the halves are disjoint):
                // the optimizer would distribute the masks below over an or
                w := add(
                    shr(8, and(w, 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00)),
                    shl(8, and(w, 0x00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff))
                )
                {
                    let V :=
                        or(
                            and(mulmod(and(w, _Z65R1A), _Z65K1A, not(0)), _Z65TE),
                            and(mulmod(and(w, _Z65R1B), _Z65K1B, not(0)), _Z65TO)
                        )
                    // f >= 121 and f <= 1048455: bit 24 of each lane of both (f + 2^24 - lo) and
                    // (2^24 + hi - f) stays set; the lanes' bits 24 are checked once at the end
                    good := and(good, and(add(V, _ZLO87), sub(_ZHI87, V)))
                    // z = q + gamma1 - f, lazy (in (0, 2q))
                    mstore(dst, sub(_ZQG1_65, V))
                }
                {
                    let V :=
                        or(
                            and(mulmod(and(w, _Z65R2A), _Z65K2A, not(0)), _Z65TE),
                            and(mulmod(and(w, _Z65R2B), _Z65K2B, not(0)), _Z65TO)
                        )
                    good := and(good, and(add(V, _ZLO87), sub(_ZHI87, V)))
                    mstore(add(dst, 32), sub(_ZQG1_65, V))
                }
            }
        }
    }
    normOk = (good & _B24) == _B24;
}

contract ZDecoderDiffTest is Test {
    function new44(bytes calldata z) external pure returns (uint256[][] memory zp, bool ok) {
        return _unpackZRotCalldata(z);
    }

    function old44(bytes calldata z) external pure returns (uint256[][] memory zp, bool ok) {
        return oldUnpackZ44(z);
    }

    function new65(bytes calldata z) external pure returns (uint256[][] memory zp, bool ok) {
        return _unpackZRotCalldata65(z);
    }

    function old65(bytes calldata z) external pure returns (uint256[][] memory zp, bool ok) {
        return oldUnpackZ65(z);
    }

    function new87(bytes calldata z) external pure returns (uint256[][] memory zp, bool ok) {
        return _unpackZRotCalldata87(z);
    }

    function old87(bytes calldata z) external pure returns (uint256[][] memory zp, bool ok) {
        return oldUnpackZ87(z);
    }

    /// FIPS 204 BitPack of n fields of w bits, little-endian bit order
    function _pack(uint256[] memory f, uint256 w) internal pure returns (bytes memory out) {
        out = new bytes(f.length * w / 8);
        for (uint256 i = 0; i < f.length; i++) {
            uint256 o = i * w;
            uint256 v = f[i] << (o % 8);
            for (uint256 k = 0; k < 4 && (o / 8 + k) < out.length; k++) {
                out[o / 8 + k] = bytes1(uint8(out[o / 8 + k]) | uint8(v >> (8 * k)));
            }
        }
    }

    function _fields(uint256 seed, uint256 mode, uint256 n, uint256 w, uint256 lo, uint256 hi)
        internal
        pure
        returns (uint256[] memory f)
    {
        f = new uint256[](n);
        uint256[7] memory edge = [uint256(0), lo - 1, lo, hi, hi + 1, (1 << w) - 1, lo + 1];
        for (uint256 i = 0; i < n; i++) {
            uint256 r = uint256(keccak256(abi.encode(seed, i)));
            if (mode % 3 == 0) f[i] = r % (1 << w); // anything
            else if (mode % 3 == 1) f[i] = edge[r % 7]; // edges only
            else f[i] = lo + r % (hi - lo + 1); // all valid ...
        }
        if (mode % 3 == 2 && (mode / 3) % 2 == 1) {
            // ... but one edge, anywhere
            uint256 r = uint256(keccak256(abi.encode(seed, "one")));
            f[r % n] = edge[(r >> 128) % 7];
        }
    }

    function _same(uint256[][] memory a, uint256[][] memory b) internal pure {
        assertEq(a.length, b.length);
        for (uint256 i = 0; i < a.length; i++) {
            assertEq(a[i].length, 64);
            assertEq(keccak256(abi.encode(a[i])), keccak256(abi.encode(b[i])));
        }
    }

    function _check(bytes memory z, uint256 p) internal view {
        (uint256[][] memory a, bool oa) = p == 44 ? this.new44(z) : p == 65 ? this.new65(z) : this.new87(z);
        (uint256[][] memory b, bool ob) = p == 44 ? this.old44(z) : p == 65 ? this.old65(z) : this.old87(z);
        assertEq(oa, ob, "norm verdict");
        _same(a, b);
    }

    function testFuzz_z44(uint256 seed, uint8 mode) public view {
        _check(_pack(_fields(seed, mode, 1024, 18, 79, 262065), 18), 44);
    }

    function testFuzz_z65(uint256 seed, uint8 mode) public view {
        _check(_pack(_fields(seed, mode, 1280, 20, 197, 1048379), 20), 65);
    }

    function testFuzz_z87(uint256 seed, uint8 mode) public view {
        _check(_pack(_fields(seed, mode, 1792, 20, 121, 1048455), 20), 87);
    }

    /// raw random bytes too (fields above the bound included)
    function testFuzz_zRaw(uint256 seed) public view {
        bytes memory z44 = new bytes(2304);
        bytes memory z65 = new bytes(3200);
        bytes memory z87 = new bytes(4480);
        for (uint256 i = 0; i < 4480; i += 32) {
            bytes32 r = keccak256(abi.encode(seed, i));
            for (uint256 k = 0; k < 32 && i + k < 4480; k++) {
                if (i + k < 2304) z44[i + k] = r[k];
                if (i + k < 3200) z65[i + k] = r[k];
                z87[i + k] = r[k];
            }
        }
        _check(z44, 44);
        _check(z65, 65);
        _check(z87, 87);
    }

    /// each edge value at each of the 8 lanes of a decoding step, everything else valid
    function test_zEveryLaneEveryEdge44() public view {
        _edges(0);
    }

    function test_zEveryLaneEveryEdge65() public view {
        _edges(1);
    }

    function test_zEveryLaneEveryEdge87() public view {
        _edges(2);
    }

    function _edges(uint256 s) internal view {
        uint256[3] memory P = [uint256(44), 65, 87];
        uint256[3] memory W = [uint256(18), 20, 20];
        uint256[3] memory L = [uint256(79), 197, 121];
        uint256[3] memory H = [uint256(262065), 1048379, 1048455];
        uint256[3] memory N = [uint256(1024), 1280, 1792];
        uint256[7] memory edge = [uint256(0), L[s] - 1, L[s], H[s], H[s] + 1, (1 << W[s]) - 1, L[s] + 1];
        // one valid signature body, packed once; each case rewrites a single field
        uint256[] memory f = new uint256[](N[s]);
        for (uint256 i = 0; i < N[s]; i++) {
            f[i] = L[s] + (i * 7919) % (H[s] - L[s] + 1);
        }
        bytes memory base = _pack(f, W[s]);
        for (uint256 pos = 0; pos < 16; pos++) {
            // positions 0..7: first step of the first row, 8..15: last step of the last row
            uint256 idx = pos < 8 ? pos : N[s] - 16 + pos;
            for (uint256 e = 0; e < 7; e++) {
                bytes memory z = bytes.concat(base);
                _setField(z, idx, W[s], edge[e]);
                _check(z, P[s]);
            }
        }
    }

    /// field i of w bits (little-endian bit order) set to v
    function _setField(bytes memory z, uint256 i, uint256 w, uint256 v) internal pure {
        uint256 o = i * w;
        uint256 m = ((1 << w) - 1) << (o % 8);
        uint256 x = v << (o % 8);
        for (uint256 k = 0; k < 4 && (o / 8 + k) < z.length; k++) {
            uint8 keep = uint8(z[o / 8 + k]) & ~uint8(m >> (8 * k));
            z[o / 8 + k] = bytes1(keep | uint8(x >> (8 * k)));
        }
    }
}
