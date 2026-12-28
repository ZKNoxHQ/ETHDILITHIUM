// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {nttInvMontPackedTailTb, _tablesMont} from "../src/ZKNOX_NTT_dilithium_mont.sol";
import {nttInvPhaseTailTb, _tablesDot} from "../src/ZKNOX_NTT_dilithium_dot.sol";
import {phaseHintBuffer, writePhaseHint44, writePhaseHint16} from "../src/ZKNOX_dilithium_phase_hint.sol";

contract PhaseHintTest is Test {
    uint256 constant Q = 8380417;
    uint256 constant B = 1 << 64;
    uint256 constant ERROR = 1 << 30;

    function testFuzz_inversePhaseDistance(uint256 seed) public pure {
        uint256[] memory exact = new uint256[](64);
        uint256[] memory phase = new uint256[](64);
        for (uint256 i; i < 64; ++i) {
            uint256 h = uint256(keccak256(abi.encode(seed, i)));
            for (uint256 k; k < 4; ++k) {
                exact[i] |= ((uint256(uint64(h >> (64 * k))) % Q) << (64 * k));
            }
            phase[i] = exact[i];
        }
        _assertPhaseDistance(exact, phase);
    }

    // Exercise all 256 endpoint combinations in the eight-word groups
    // consumed by the first loop. Four lanes and eight groups per call.
    function test_inversePhaseEndpoints() public pure {
        for (uint256 batch; batch < 8; ++batch) {
            uint256[] memory exact = new uint256[](64);
            uint256[] memory phase = new uint256[](64);
            for (uint256 i; i < 64; ++i) {
                for (uint256 k; k < 4; ++k) {
                    uint256 pattern = 32 * batch + 4 * (i / 8) + k;
                    if ((pattern >> (i % 8)) & 1 != 0) exact[i] |= (Q - 1) << (64 * k);
                }
                phase[i] = exact[i];
            }
            _assertPhaseDistance(exact, phase);
        }
    }

    function _assertPhaseDistance(uint256[] memory exact, uint256[] memory phase) private pure {
        (, uint256 tm) = _tablesMont();
        (, uint256 td) = _tablesDot();
        nttInvMontPackedTailTb(exact, tm);
        nttInvPhaseTailTb(phase, td);
        for (uint256 i; i < 64; ++i) {
            for (uint256 k; k < 4; ++k) {
                uint256 r = uint64(exact[i] >> (64 * k));
                uint256 actual = uint64(phase[i] >> (64 * k));
                assertLe((B + actual - (B * r / Q)) % B, ERROR + 1);
            }
        }
    }

    // Exercise every centre, midpoint and wrap with both signs of a deliberately
    // enlarged error. Random KATs rarely land within one field unit of a boundary.
    function test_phaseHintBoundaries() public pure {
        _boundaries(44);
        _boundaries(16);
    }

    function _boundaries(uint256 m) private pure {
        uint256[] memory row = new uint256[](64);
        uint256 gamma = (Q - 1) / (2 * m);
        uint256 width = m == 44 ? 6 : 4;
        bytes memory out = phaseHintBuffer(32 * width);
        for (uint256 group; group < 3; ++group) {
            for (uint256 h; h <= 1; ++h) {
                uint256[256] memory expected;
                for (uint256 j; j < 256; ++j) {
                    uint256 n = group * 256 + j;
                    uint256 boundary = (n / 6) % (2 * m + 1);
                    uint256 r = (Q + boundary * gamma + (n / 2) % 3 - 1) % Q;
                    uint256 approx = (B + B * r / Q + (n % 2 == 0 ? ERROR : 0) - (n % 2 == 1 ? ERROR : 0)) % B;
                    if (j % 4 == 0) row[j / 4] = 0;
                    row[j / 4] |= approx << (64 * (j % 4));
                    uint256 hi = ((r + gamma - 1) / (2 * gamma)) % m;
                    int256 lo = int256(r) - int256(hi * 2 * gamma);
                    if (lo > int256((Q - 1) / 2)) lo -= int256(Q);
                    expected[j] = h == 0 ? hi : (hi + (lo > 0 ? 1 : m - 1)) % m;
                }
                uint256 hm = h == 0 ? 0 : type(uint256).max;
                if (m == 44) writePhaseHint44(hm, row, out, 0);
                else writePhaseHint16(hm, row, out, 0);
                for (uint256 j; j < 256; ++j) {
                    uint256 bit = j * width;
                    uint256 loByte = uint8(out[bit / 8]);
                    uint256 hiByte = bit / 8 + 1 < out.length ? uint8(out[bit / 8 + 1]) : 0;
                    assertEq(((loByte | hiByte << 8) >> (bit % 8)) & ((1 << width) - 1), expected[j]);
                }
            }
        }
    }
}
