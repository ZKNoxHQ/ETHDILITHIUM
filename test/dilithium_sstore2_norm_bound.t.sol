// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {ZKNOX_dilithium_sstore2} from "../src/legacy/ZKNOX_dilithium_sstore2.sol";
import {ZKNOX_ethdilithium} from "../src/ZKNOX_ethdilithium.sol";
import {ISigVerifier} from "InterfaceVerifier/IVerifier.sol";
import {CtxShake, shakeUpdate, shakeDigest} from "../src/ZKNOX_shake.sol";
import {KeccakPrng, initPrng, refill} from "../src/ZKNOX_keccak_prng.sol";
import {GAMMA_1, GAMMA_1_MINUS_BETA} from "../src/ZKNOX_dilithium_utils.sol";

contract DilithiumNormBoundTest is Test {
    ZKNOX_dilithium_sstore2 dilithium;
    ZKNOX_ethdilithium ethdilithium;
    bytes pkNist;
    bytes pkEth;

    function setUp() public {
        dilithium = new ZKNOX_dilithium_sstore2();
        ethdilithium = new ZKNOX_ethdilithium();

        uint256[][][] memory aHat = new uint256[][][](4);
        for (uint256 i = 0; i < 4; i++) {
            aHat[i] = new uint256[][](4);
            for (uint256 j = 0; j < 4; j++) {
                aHat[i][j] = new uint256[](32);
            }
        }
        uint256[][] memory t1 = new uint256[][](4);
        for (uint256 i = 0; i < 4; i++) {
            t1[i] = new uint256[](32);
        }
        bytes memory tr = new bytes(32);

        bytes memory serializedPk = abi.encode(abi.encode(aHat), tr, abi.encode(t1));
        pkNist = dilithium.setKey(serializedPk);
        // ZKNOX_ethdilithium checks the shape of the stored key: tr has 64 bytes
        pkEth = ethdilithium.setKey(abi.encode(abi.encode(aHat), new bytes(64), abi.encode(t1)));
    }

    function _packZWithFirstCoeff(uint256 alteredCoeff0) internal pure returns (bytes memory z) {
        z = new bytes(2304);
        // Pack alteredCoeff0 into the first 18 bits (little-endian), remaining coeffs = 0 (z = GAMMA_1, norm = GAMMA_1)
        // Wait: to keep all other coeffs = 0 mod q, set all alteredCoeffs = GAMMA_1 (1 << 17)
        // Each 18-bit coeff = 0x20000:
        // 4 coeffs = 72 bits = 9 bytes:
        // coeff0 = 0x20000 -> bits [0..17]
        // coeff1 = 0x20000 -> bits [18..35]
        // coeff2 = 0x20000 -> bits [36..53]
        // coeff3 = 0x20000 -> bits [54..71]
        for (uint256 blk = 0; blk < 256; blk++) {
            uint256 base = blk * 9;
            // For 4 coeffs all equal to 0x20000:
            // c0: bits 0..17   => byte0=0x00, byte1=0x00, byte2[1:0]=0x02
            // c1: bits 18..35  => byte2[7:2]=0x00, byte3=0x00, byte4[3:0]=0x08
            // c2: bits 36..53  => byte4[7:4]=0x00, byte5=0x00, byte6[5:0]=0x20
            // c3: bits 54..71  => byte6[7:6]=0x00, byte7=0x00, byte8=0x80
            z[base + 2] = bytes1(0x02);
            z[base + 4] = bytes1(0x08);
            z[base + 6] = bytes1(0x20);
            z[base + 8] = bytes1(0x80);
        }
        // Overwrite first 18 bits with alteredCoeff0 (preserving bits 18..23 in byte 2)
        z[0] = bytes1(uint8(alteredCoeff0 & 0xff));
        z[1] = bytes1(uint8((alteredCoeff0 >> 8) & 0xff));
        z[2] = bytes1(uint8((uint8(z[2]) & 0xfc) | ((alteredCoeff0 >> 16) & 0x03)));
    }

    function _buildNistSignature(uint256 alteredCoeff0) internal pure returns (bytes memory sig) {
        bytes memory tr = new bytes(32);
        bytes32 m = bytes32(0);
        bytes memory mPrime = abi.encodePacked(bytes1(0), bytes1(0), m);
        bytes memory wPrimeBytes = new bytes(768);

        CtxShake memory sctx;
        sctx = shakeUpdate(sctx, tr);
        sctx = shakeUpdate(sctx, mPrime);
        bytes memory mu = shakeDigest(sctx, 64);

        CtxShake memory sctx2;
        sctx2 = shakeUpdate(sctx2, mu);
        sctx2 = shakeUpdate(sctx2, wPrimeBytes);
        bytes32 cTilde = bytes32(shakeDigest(sctx2, 32));

        bytes memory z = _packZWithFirstCoeff(alteredCoeff0);
        bytes memory h = new bytes(84);
        sig = abi.encodePacked(cTilde, z, h);
    }

    function _buildEthSignature(uint256 alteredCoeff0) internal pure returns (bytes memory sig) {
        bytes memory tr = new bytes(64);
        bytes32 m = bytes32(0);
        bytes memory mPrime = abi.encodePacked(bytes1(0), bytes1(0), m);
        bytes memory wPrimeBytes = new bytes(768);

        KeccakPrng memory prng = initPrng(abi.encodePacked(tr, mPrime));
        bytes32 out1 = prng.pool;
        refill(prng);
        bytes32 out2 = prng.pool;
        prng = initPrng(abi.encodePacked(out1, out2, wPrimeBytes));
        bytes32 cTilde = prng.pool;

        bytes memory z = _packZWithFirstCoeff(alteredCoeff0);
        bytes memory h = new bytes(84);
        sig = abi.encodePacked(cTilde, z, h);
    }

    function testDilithiumAcceptsBelowNormBound() public view {
        // z[0][0] = GAMMA_1_MINUS_BETA - 1 = 130993 => valid
        bytes memory sig = _buildNistSignature(GAMMA_1 - (GAMMA_1_MINUS_BETA - 1));
        assertEq(dilithium.verify(pkNist, bytes32(0), sig), ISigVerifier.verify.selector);
    }

    function testDilithiumRejectsPositiveNormAtBound() public view {
        // z[0][0] = GAMMA_1_MINUS_BETA = 130994 => invalid (FIPS 204 requires ||z||_inf < gamma1 - beta)
        bytes memory sig = _buildNistSignature(GAMMA_1 - GAMMA_1_MINUS_BETA);
        assertEq(dilithium.verify(pkNist, bytes32(0), sig), bytes4(0xFFFFFFFF));
    }

    function testDilithiumRejectsNegativeNormAtBound() public view {
        // z[0][0] = q - GAMMA_1_MINUS_BETA => invalid (FIPS 204 requires ||z||_inf < gamma1 - beta)
        bytes memory sig = _buildNistSignature(GAMMA_1 + GAMMA_1_MINUS_BETA);
        assertEq(dilithium.verify(pkNist, bytes32(0), sig), bytes4(0xFFFFFFFF));
    }

    function testEthDilithiumAcceptsBelowNormBound() public view {
        bytes memory sig = _buildEthSignature(GAMMA_1 - (GAMMA_1_MINUS_BETA - 1));
        assertEq(ethdilithium.verify(pkEth, bytes32(0), sig), ISigVerifier.verify.selector);
    }

    function testEthDilithiumRejectsPositiveNormAtBound() public view {
        bytes memory sig = _buildEthSignature(GAMMA_1 - GAMMA_1_MINUS_BETA);
        assertEq(ethdilithium.verify(pkEth, bytes32(0), sig), bytes4(0xFFFFFFFF));
    }

    function testEthDilithiumRejectsNegativeNormAtBound() public view {
        bytes memory sig = _buildEthSignature(GAMMA_1 + GAMMA_1_MINUS_BETA);
        assertEq(ethdilithium.verify(pkEth, bytes32(0), sig), bytes4(0xFFFFFFFF));
    }
}
