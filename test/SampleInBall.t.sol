// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;
//  Code obtained from `generate_sample_in_ball_test_vectors.py` python file

import {Test} from "forge-std/Test.sol";
import {TAU, q} from "../src/ZKNOX_dilithium_utils.sol";
import {sampleInBallKeccakPrng, sampleInBallKeccakPacked, sampleInBallNist} from "../src/ZKNOX_SampleInBall.sol";

contract SampleInBallTest is Test {
    function testSampleInBallNIST() public pure {
        bytes memory cTilde = hex"cc501e9f471a004d2d3f60894d12aad3114e8abf62e413a800b7e7987ec5100b"; // forgefmt: disable-next-line
uint256[256] memory expectedC = [uint256(0),8380416,0,1,0,0,0,0,0,0,0,0,0,1,8380416,0,0,8380416,0,0,0,0,0,0,8380416,0,0,0,8380416,0,1,0,0,0,8380416,8380416,0,0,0,0,8380416,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,8380416,8380416,0,0,0,0,1,1,0,0,0,8380416,0,0,0,0,0,1,0,0,0,1,0,0,0,8380416,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,8380416,0,0,0,0,0,0,1,8380416,0,0,0,0,0,0,0,0,0,0,8380416,0,0,0,0,0,0,0,0,0,0,1,0,0,8380416,0,0,0,0,0,8380416,8380416,0,0,0,0,0,0,0,0,0,0,8380416,8380416,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8380416,0,0,0,0,1,0,0,0,0,0,1,0,0,0,1,0,0,0,0,0,8380416,0,0,0,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0];

        uint256[] memory c = sampleInBallNist(cTilde, TAU, q);
        for (uint256 i = 0; i < 256; i++) {
            assertEq(c[i], expectedC[i]);
        }
    }

    function testSampleInBallKeccakPrng() public pure {
        bytes memory cTilde = hex"cc501e9f471a004d2d3f60894d12aad3114e8abf62e413a800b7e7987ec5100b"; // forgefmt: disable-next-line
uint256[256] memory expectedC = [uint256(0),0,0,0,0,0,1,0,0,8380416,0,1,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,0,1,0,0,0,0,0,0,0,1,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,8380416,0,0,0,0,0,0,8380416,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8380416,0,8380416,0,8380416,8380416,0,0,0,0,8380416,8380416,8380416,0,0,0,0,0,0,8380416,0,0,0,0,1,0,8380416,8380416,0,0,0,0,0,0,0,8380416,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8380416,0,0,0,0,0,0,0,0,0,1,1,0,0,0,0,0,8380416,0,0,0,8380416,0,0,1,0,0,0,1,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,1,8380416,8380416,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,8380416,0,0,8380416,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,0,0,0,0,0,0,0,1,0,0,0,0,0,1,0,0,0,1,0,0,0,0,0,0,1,0,0,0];

        uint256[] memory c = sampleInBallKeccakPrng(cTilde, TAU, q);
        for (uint256 i = 0; i < 256; i++) {
            assertEq(c[i], expectedC[i]);
        }
    }

    /// the packed sampler ZKNOX_ethdilithium calls against the PRNG-struct reference
    function _checkPacked(bytes memory cTilde, uint256 tau) internal pure {
        uint256[] memory ref = sampleInBallKeccakPrng(cTilde, tau, q);
        uint256[] memory packed = sampleInBallKeccakPacked(cTilde, tau);
        assertEq(packed.length, 64);
        uint256 nz;
        for (uint256 i = 0; i < 256; i++) {
            uint256 lane = (packed[i >> 2] >> (64 * (i & 3))) & 0xffffffffffffffff;
            assertEq(lane, ref[i]);
            if (lane != 0) nz++;
        }
        assertEq(nz, tau);
    }

    function test_sampleInBallKeccakPacked() public pure {
        _checkPacked(hex"cc501e9f471a004d2d3f60894d12aad3114e8abf62e413a800b7e7987ec5100b", TAU);
        _checkPacked(hex"", TAU);
        _checkPacked(hex"00", 64);
        _checkPacked(
            hex"ffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff", 49
        );
    }

    function testFuzz_sampleInBallKeccakPacked(bytes memory cTilde, uint8 t) public pure {
        _checkPacked(cTilde, 1 + (uint256(t) % 64));
    }
}
