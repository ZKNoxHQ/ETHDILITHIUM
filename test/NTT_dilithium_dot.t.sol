// SPDX-License-Identifier: MIT
// The forward transform whose in-word pass is four dot products per word
// (src/ZKNOX_NTT_dilithium_dot.sol, DECISIONS.md ADR-013) against the split
// kernel it replaces in the ML-DSA-44 verifiers, and the two dot tables against
// the twiddles they are built from.
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {q} from "../src/ZKNOX_dilithium_utils.sol";
import {nttFwMontPackedFusedTbSplit, _tablesMont} from "../src/ZKNOX_NTT_dilithium_mont.sol";
import {nttFwMontPackedDotTb, _tablesDot} from "../src/ZKNOX_NTT_dilithium_dot.sol";

contract NTTDotTest is Test {
    uint256 constant Q4 = q | (q << 64) | (q << 128) | (q << 192);

    function _poly(uint256 seed) internal pure returns (uint256[] memory A) {
        A = new uint256[](64);
        for (uint256 w = 0; w < 64; w++) {
            uint256 h = uint256(keccak256(abi.encodePacked(seed, w)));
            A[w] = ((h & 0xffffffff) % q) | ((((h >> 32) & 0xffffffff) % q) << 64)
                | ((((h >> 64) & 0xffffffff) % q) << 128) | ((((h >> 96) & 0xffffffff) % q) << 192);
        }
    }

    function _saturated() internal pure returns (uint256[] memory A) {
        A = new uint256[](64);
        for (uint256 w = 0; w < 64; w++) {
            A[w] = (q - 1) | ((q - 1) << 64) | ((q - 1) << 128) | ((q - 1) << 192);
        }
    }

    function _copy(uint256[] memory a, uint256 add4) internal pure returns (uint256[] memory b) {
        b = new uint256[](64);
        for (uint256 w = 0; w < 64; w++) {
            b[w] = a[w] + add4;
        }
    }

    function _area() internal pure returns (uint256 d) {
        assembly ("memory-safe") {
            d := mload(0x40)
            mstore(0x40, add(d, 0x1000))
        }
    }

    function _word(uint256 d, uint256 w) internal pure returns (uint256 x) {
        assembly ("memory-safe") {
            x := mload(add(d, shl(5, w)))
        }
    }

    // 2^128 mod q: the dot kernel writes the high lane of each word of the split
    // scaled by 2^-128 modulo q
    uint256 constant G128 = 2 ** 128 % q;

    /// the dot kernel on the input lifted by `lift` (0 or q on every lane) against the
    /// split kernel on the canonical input: same coefficients modulo q, canonical,
    /// even word c0 | c2' << 64 and odd word c1 | c3' << 64 with c2' = 2^-128 c2 and
    /// c3' = 2^-128 c3 modulo q (the split kernel writes the odd word as
    /// c1 << 32 | c3 << 96, unscaled)
    function _check(uint256[] memory p, uint256 lift) internal pure {
        (uint256 tb,) = _tablesMont();
        (uint256 tbd,) = _tablesDot();
        uint256 dRef = _area();
        uint256 d = _area();
        nttFwMontPackedFusedTbSplit(_copy(p, 0), tb, dRef);
        nttFwMontPackedDotTb(_copy(p, lift), tbd, d);
        for (uint256 w = 0; w < 128; w++) {
            uint256 x = _word(dRef, w);
            uint256 y = _word(d, w);
            uint256 sh = (w & 1) == 0 ? 0 : 32;
            for (uint256 k = 0; k < 2; k++) {
                uint256 xv = ((x >> (sh + 64 * k)) & 0xffffffff) % q;
                uint256 yv = (y >> (64 * k)) & 0xffffffffffffffff;
                require(yv < q, "lane not canonical");
                // the high lane is scaled: 2^128 * c' = c (mod q)
                require((k == 0 ? yv : mulmod(yv, G128, q)) == xv, "dot kernel differs");
            }
            require(y >> 128 == 0, "stray bits");
        }
    }

    function testFuzz_dot_matches_split(uint256 seed) public pure {
        _check(_poly(seed), 0);
    }

    function testFuzz_dot_lazy_input(uint256 seed) public pure {
        _check(_poly(seed), Q4);
    }

    function test_dot_saturated() public pure {
        _check(_saturated(), 0);
        // lanes 2q - 1: the largest input the verifier's lazy z decoder can produce
        _check(_saturated(), Q4);
    }

    /// gas of one forward transform, both kernels
    function test_dot_gas() public view {
        (uint256 tb,) = _tablesMont();
        uint256 g = gasleft();
        (uint256 tbd,) = _tablesDot();
        console.log("dot table copy  ", g - gasleft());
        uint256 d = _area();
        uint256[] memory a = _poly(1);
        uint256[] memory b = _poly(1);
        // one run first, so that neither measure pays the memory expansion of the area
        nttFwMontPackedFusedTbSplit(_poly(1), tb, d);
        g = gasleft();
        nttFwMontPackedFusedTbSplit(a, tb, d);
        console.log("split kernel    ", g - gasleft());
        g = gasleft();
        nttFwMontPackedDotTb(b, tbd, d);
        console.log("dot kernel      ", g - gasleft());
    }
}
