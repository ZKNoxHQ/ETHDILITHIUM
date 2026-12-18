// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {console} from "forge-std/Test.sol";
import {OracleLevel} from "./oracle_harness.sol";

/// Response decoders of the three levels against FIPS 204 BitUnpack and the
/// norm bound ||z||_inf < gamma1 - beta, i.e. every encoded field f = gamma1 - z
/// in [beta + 1, 2 gamma1 - beta - 1]. Fields of zbits bits are planted at
/// every position, alone or in groups, inside a signature whose c~ tail and
/// hint bytes are redrawn at each call. Each decoded lane must be
/// q + gamma1 - f (coefficient 4w + l in the 64-bit lane l of word w) and the
/// verdict must match the bound.
abstract contract ZDecoderOracle is OracleLevel {
    uint256 internal seed;
    uint256 internal nf; // number of fields
    uint256 internal lo; // smallest valid field
    uint256 internal hi; // largest valid field
    uint256[7] internal invalid;
    uint256[7] internal limits;

    constructor(uint256 level) OracleLevel(level) {}

    function setUp() public override {
        super.setUp();
        nf = 256 * L;
        lo = BETA + 1;
        hi = 2 * G1 - BETA - 1;
        invalid = [uint256(0), 1, BETA - 1, BETA, hi + 1, hi + 2, (1 << ZBITS) - 1];
        limits = [lo, lo + 1, G1 - 1, G1, G1 + 1, hi - 1, hi];
    }

    function _rnd() internal returns (uint256 r) {
        r = uint256(keccak256(abi.encode(LEVEL, seed++)));
    }

    function _valid(uint256 v) internal view returns (bool) {
        return v >= lo && v <= hi;
    }

    /// Random valid fields, the signature buffer and the expected lane words.
    function _base() internal returns (uint256[] memory f, bytes memory sig, uint256[] memory exp) {
        f = new uint256[](nf);
        for (uint256 i; i < nf; ++i) {
            f[i] = lo + _rnd() % (hi - lo + 1);
        }
        sig = new bytes(SIG);
        for (uint256 i; i < SIG; i += 32) {
            uint256 r = _rnd();
            assembly ("memory-safe") {
                mstore(add(add(sig, 32), i), r)
            }
        }
        for (uint256 i; i < nf; ++i) {
            _setField(sig, i, f[i]);
        }
        exp = new uint256[](nf / 4);
        for (uint256 w; w < nf / 4; ++w) {
            exp[w] = _word(f, w);
        }
    }

    function _word(uint256[] memory f, uint256 w) internal view returns (uint256 v) {
        for (uint256 l; l < 4; ++l) {
            v |= (Q + G1 - f[4 * w + l]) << (64 * l);
        }
    }

    /// Little-endian bit packing: field i occupies bits [zbits i, zbits i + zbits) of z.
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

    /// Set field p of the three views at once.
    function _plant(uint256[] memory f, bytes memory sig, uint256[] memory exp, uint256 p, uint256 v) internal view {
        f[p] = v;
        _setField(sig, p, v);
        exp[p / 4] = _word(f, p / 4);
    }

    /// New random bytes around z: the end of c~ and the start of the hint.
    function _stir(bytes memory sig) internal {
        uint256 r = _rnd();
        uint256 end = CT + L * 32 * ZBITS;
        sig[CT - 1] = bytes1(uint8(r));
        sig[CT - 2] = bytes1(uint8(r >> 8));
        for (uint256 b; b < 30; ++b) {
            sig[end + b] = bytes1(uint8(r >> (16 + 8 * b)));
        }
    }

    /// The call and the packed copy are released after the comparison, so that
    /// memory stays flat over thousands of decodes.
    function _agrees(bool expect, bytes memory sig, uint256[] memory exp) internal view returns (bool good) {
        uint256 fmp;
        assembly ("memory-safe") {
            fmp := mload(0x40)
        }
        (bytes32 lanes, bool ok) = harness.zDecode(sig);
        good = ok == expect && lanes == keccak256(abi.encodePacked(exp));
        assembly ("memory-safe") {
            mstore(0x40, fmp)
        }
    }

    /// Each of the seven invalid values alone at every position: rejected, lanes exact.
    function test_invalidValueAtEveryPosition() public {
        vm.pauseGasMetering();
        (uint256[] memory f, bytes memory sig, uint256[] memory exp) = _base();
        uint256 bad;
        for (uint256 p; p < nf; ++p) {
            uint256 old = f[p];
            for (uint256 k; k < 7; ++k) {
                _plant(f, sig, exp, p, invalid[k]);
                _stir(sig);
                if (!_agrees(false, sig, exp)) bad++;
            }
            _plant(f, sig, exp, p, old);
        }
        console.log("decodes", nf * 7, "mismatches", bad);
        assertEq(bad, 0);
    }

    /// Each of the seven valid limits alone at every position: accepted, lanes exact.
    function test_validLimitAtEveryPosition() public {
        vm.pauseGasMetering();
        (uint256[] memory f, bytes memory sig, uint256[] memory exp) = _base();
        uint256 bad;
        for (uint256 p; p < nf; ++p) {
            uint256 old = f[p];
            for (uint256 k; k < 7; ++k) {
                _plant(f, sig, exp, p, limits[k]);
                _stir(sig);
                if (!_agrees(true, sig, exp)) bad++;
            }
            _plant(f, sig, exp, p, old);
        }
        console.log("decodes", nf * 7, "mismatches", bad);
        assertEq(bad, 0);
    }

    /// Two to five critical values, valid or not, in a window of 16 fields.
    function test_plantedGroups() public {
        vm.pauseGasMetering();
        (uint256[] memory f, bytes memory sig, uint256[] memory exp) = _base();
        uint256 bad;
        uint256 rounds = 2000;
        for (uint256 n; n < rounds; ++n) {
            uint256 p = _rnd() % nf;
            uint256 cnt = 2 + _rnd() % 4;
            uint256[] memory pos = new uint256[](cnt);
            uint256[] memory old = new uint256[](cnt);
            for (uint256 c; c < cnt; ++c) {
                uint256 r = _rnd();
                pos[c] = (p + r % 16) % nf;
                old[c] = f[pos[c]];
                uint256 v = (r >> 8) % 3 == 0 ? invalid[(r >> 16) % 7] : limits[(r >> 16) % 7];
                _plant(f, sig, exp, pos[c], v);
            }
            bool expect = true;
            for (uint256 c; c < cnt; ++c) {
                expect = expect && _valid(f[pos[c]]);
            }
            _stir(sig);
            if (!_agrees(expect, sig, exp)) bad++;
            for (uint256 c = cnt; c > 0; --c) {
                _plant(f, sig, exp, pos[c - 1], old[c - 1]);
            }
        }
        console.log("decodes", rounds, "mismatches", bad);
        assertEq(bad, 0);
    }

    /// All fields at the two valid limits, then one field pushed just out of range.
    function test_allFieldsAtLimits() public {
        vm.pauseGasMetering();
        (uint256[] memory f, bytes memory sig, uint256[] memory exp) = _base();
        uint256 bad;
        for (uint256 n; n < 40; ++n) {
            for (uint256 i; i < nf; ++i) {
                uint256 v = (_rnd() & 1) == 0 ? lo : hi;
                f[i] = v;
                _setField(sig, i, v);
            }
            if (n % 2 == 1) {
                uint256 p = _rnd() % nf;
                f[p] = f[p] == lo ? lo - 1 : hi + 1;
                _setField(sig, p, f[p]);
            }
            for (uint256 w; w < nf / 4; ++w) {
                exp[w] = _word(f, w);
            }
            _stir(sig);
            if (!_agrees(n % 2 == 0, sig, exp)) bad++;
        }
        console.log("decodes", uint256(40), "mismatches", bad);
        assertEq(bad, 0);
    }
}

contract OracleZDecoder44Test is ZDecoderOracle(44) {}

contract OracleZDecoder65Test is ZDecoderOracle(65) {}

contract OracleZDecoder87Test is ZDecoderOracle(87) {}
