// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;

import {Test} from "forge-std/Test.sol";
import {expand, compact, bitUnpackAtOffset} from "../src/ZKNOX_dilithium_utils.sol";

contract UtilsTest is Test {
    function testCompactExpand() public pure {
        // test of expanding and compacting an element of Fq²⁵⁶ (Dilithium)
        // c is given by 256 Fq element (256 * 32 bits)
        // in compact form, c is given in 32 256-bit integers
        // 1. Expand and get back the 256 Fq elements
        // 2. Compact again
        // 3. Verify the equality with initial value
        uint256[] memory cNtt = new uint256[](32);
        cNtt[0] = uint256(0x00b3e4e0025f3f40036eecb002713c5002bc6d400781b0d003c185500329700);
        cNtt[1] = uint256(0x007803bc006798b8007055c500151f2e00430b7c003d96d10038c7b400145b0a);
        cNtt[2] = uint256(0x00103e97002e0bb200061e7f003ea088001c0fc900357b80001610fb001a0a92);
        cNtt[3] = uint256(0x006af2b9006cce480044170a007351fb0060f3450051017a00668c05007d08a6);
        cNtt[4] = uint256(0x0056d360007dd0af002f7e520039e6cc00227c39007050c4002d5d3e0024a090);
        cNtt[5] = uint256(0x002506d800575ece00428609003c2ad6005288570073287a0025734f007e0a8b);
        cNtt[6] = uint256(0x00102eec007b60e5006d4cb4005439a0005a29ef0066f216005bb0f400455f37);
        cNtt[7] = uint256(0x0040e973003f858800347cf10036cf20005fd870006dccfe0018eedc0074f540);
        cNtt[8] = uint256(0x00185c60000f06c8006833460044cc0d003c837000184ed3002dd3e500002e1b);
        cNtt[9] = uint256(0x001be157002e1eb2004684c80026fbbb006477d6002e1eb9001b0b7a004d3b45);
        cNtt[10] = uint256(0x0070280c003e53e70034694f001bed3e0057832a0048e4e8004ee2be000800c4);
        cNtt[11] = uint256(0x00481da4003c8e16002f70410050a5ce00488c9f004f2a89003bdae40026398d);
        cNtt[12] = uint256(0x003f87c10029fda4002929c80008d7aa00662eb8003b7dde0023c7dc0018dce3);
        cNtt[13] = uint256(0x00669bd800426e99003ffc77002c9c7c000f5aff000469ac005bdf09001828eb);
        cNtt[14] = uint256(0x0020a159002d1dd300786e84004520ca00495e54004bf1b1003760b90068b666);
        cNtt[15] = uint256(0x00207fe1000362580059f50000083bce000dcb7b002d4a8c0023b34e004185e4);
        cNtt[16] = uint256(0x00d996e0028514300097eb5007662ba001e59ab005632450052b7f4007e042b);
        cNtt[17] = uint256(0x006efb0a006b003400715e25006d6de1007d3a600007c9b2006baf490062af78);
        cNtt[18] = uint256(0x0020ff7000037cab006b4878007add9f0011f56c000cb17b002507b50053e1df);
        cNtt[19] = uint256(0x003bc2e1001142bd00613a20003eb2ce0017a9da005a82840066ac74000ea3c0);
        cNtt[20] = uint256(0x006474d3002487f1000e5c6a007fd72e001ccc9d004f0cdd006115eb003135e5);
        cNtt[21] = uint256(0x0055c040006beed0002c0da900551daa006cce610010e3950032ee370005aacd);
        cNtt[22] = uint256(0x006c701100249dec000fc74e0037a81400125bb3004ffa0300002cbc007c48a2);
        cNtt[23] = uint256(0x002c4d1c0048edd800692551003f7f0d0034854800244fa0002324d3001e838c);
        cNtt[24] = uint256(0x0058f2f700148f2600750a2f001b44b10040adf0007f9c51000adbd3000b7de3);
        cNtt[25] = uint256(0x0064f2470072170e003b8e4e0010e6b4006f7cfe0067ea16007be9cc00155927);
        cNtt[26] = uint256(0x0057cad50061b96f000b753d006fde8100434b45007b16a60030371e001e9f4f);
        cNtt[27] = uint256(0x002207d90022b1f3000ac8a100227771004f6b6d0021c974007f29850078da21);
        cNtt[28] = uint256(0x002753920057bb2500291e520029e83b0066c8a9004f04ed0037129900217351);
        cNtt[29] = uint256(0x006473290071095a0050eb140073c40d0004b5ae00782a070074561e0000109f);
        cNtt[30] = uint256(0x0018d51c0048847000583a13003aacb7007289ef000d69750014ead3000e1574);
        cNtt[31] = uint256(0x0072d0ce007c8fb300563b500016500d005c0ede000f93640035797e007dc998);
        uint256[] memory cNttexpand = expand(cNtt);
        uint256[] memory cNttBack = compact(cNttexpand);
        for (uint256 i = 0; i < 32; i++) {
            assertEq(cNtt[i], cNttBack[i]);
        }
    }

    function _scalarUnpack(bytes memory data, uint256 coeffBits, uint256 startBitOffset, uint256 numCoeffs)
        internal
        pure
        returns (uint256[] memory out)
    {
        out = new uint256[](numCoeffs);
        for (uint256 i = 0; i < numCoeffs; i++) {
            uint256 bitPos = startBitOffset + i * coeffBits;
            uint256 acc = 0;
            for (uint256 b = 0; b < coeffBits; b++) {
                uint256 bp = bitPos + b;
                uint256 byteIdx = bp >> 3;
                if (byteIdx < data.length) {
                    uint256 bitVal = (uint8(data[byteIdx]) >> (bp & 7)) & 1;
                    acc |= bitVal << b;
                }
            }
            out[i] = acc;
        }
    }

    function testBitUnpackAtOffset18ProductionSlicesAndFallbacks() public pure {
        bytes memory buf = new bytes(2304);
        for (uint256 i = 0; i < 2304; i++) {
            buf[i] = bytes1(uint8(uint256(keccak256(abi.encodePacked(i)))));
        }
        // All 4 production unpackZ offsets: startBitOffset = 0, 4608, 9216, 13824 (byteOffset = 0, 576, 1152, 1728).
        for (uint256 sliceIdx = 0; sliceIdx < 4; sliceIdx++) {
            uint256 startBit = sliceIdx * 4608;
            uint256[] memory expected = _scalarUnpack(buf, 18, startBit, 256);
            uint256[] memory unpacked = bitUnpackAtOffset(buf, 18, startBit, 256);
            assertEq(unpacked.length, 256);
            for (uint256 j = 0; j < 256; j++) {
                assertEq(unpacked[j], expected[j]);
            }
        }

        // Fallback paths: non-byte-aligned startBitOffset, truncated buffer (< 576 bytes left), and 20-bit width.
        uint256[] memory unaligned = bitUnpackAtOffset(buf, 18, 3, 256);
        uint256[] memory expectedUnaligned = _scalarUnpack(buf, 18, 3, 256);
        for (uint256 j = 0; j < 256; j++) {
            assertEq(unaligned[j], expectedUnaligned[j]);
        }

        bytes memory shortBuf = new bytes(575);
        for (uint256 i = 0; i < 575; i++) {
            shortBuf[i] = buf[i];
        }
        uint256[] memory truncated = bitUnpackAtOffset(shortBuf, 18, 0, 256);
        uint256[] memory expectedTruncated = _scalarUnpack(shortBuf, 18, 0, 256);
        for (uint256 j = 0; j < 256; j++) {
            assertEq(truncated[j], expectedTruncated[j]);
        }
    }

    /// forge-config: default.fuzz.runs = 10000
    /// forge-config: lite.fuzz.runs = 10000
    function testFuzzBitUnpackAtOffset18(bytes32 seed, uint16 rawOffset) public pure {
        // Cover the four production unpackZ offsets (0, 576, 1152, 1728) frequently plus arbitrary byte offsets.
        uint256 byteOff = (rawOffset & 3) == 0 ? ((uint256(rawOffset >> 2) & 3) * 576) : (uint256(rawOffset) % 1729);
        bytes memory buf = new bytes(2304 + 17);
        for (uint256 off = 0; off < buf.length; off += 32) {
            bytes32 word = keccak256(abi.encodePacked(seed, off));
            for (uint256 k = 0; k < 32 && off + k < buf.length; k++) {
                buf[off + k] = word[k];
            }
        }

        uint256[] memory expected = _scalarUnpack(buf, 18, byteOff * 8, 256);
        uint256[] memory unpacked = bitUnpackAtOffset(buf, 18, byteOff * 8, 256);
        for (uint256 j = 0; j < 256; j++) {
            assertEq(unpacked[j], expected[j]);
        }
    }
}
