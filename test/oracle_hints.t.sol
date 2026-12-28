// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {console} from "forge-std/Test.sol";
import {OracleLevel} from "./oracle_harness.sol";

/// Calldata hint parsers of the three levels against FIPS 204 HintBitUnpack
/// (Alg. 21): the verdict, and the k row masks when the encoding is valid.
/// The parsers read their omega + k bytes between foreign bytes.
abstract contract HintOracle is OracleLevel {
    constructor(uint256 level) OracleLevel(level) {}

    function _blob(bytes memory y, uint256 salt) internal view returns (bytes memory blob) {
        blob = new bytes(32 + y.length + 40);
        for (uint256 i; i < blob.length; i += 32) {
            bytes32 r = keccak256(abi.encode(LEVEL, salt, i));
            assembly ("memory-safe") {
                mstore(add(add(blob, 32), i), r)
            }
        }
        for (uint256 i; i < y.length; ++i) {
            blob[32 + i] = y[i];
        }
    }

    function _digest(uint256[] memory masks) internal pure returns (bytes8) {
        return bytes8(sha256(abi.encodePacked(masks)));
    }

    /// HintBitUnpack written from FIPS 204 Alg. 21.
    function _alg21(bytes memory y) internal view returns (bool, uint256[] memory h) {
        h = new uint256[](K);
        uint256 index;
        for (uint256 i; i < K; ++i) {
            uint256 count = uint8(y[OMEGA + i]);
            if (count < index || count > OMEGA) return (false, h);
            uint256 first = index;
            while (index < count) {
                if (index > first && uint8(y[index - 1]) >= uint8(y[index])) return (false, h);
                h[i] |= 1 << uint8(y[index]);
                index++;
            }
        }
        for (uint256 i = index; i < OMEGA; ++i) {
            if (y[i] != 0) return (false, h);
        }
        return (true, h);
    }

    /// Independent Python vectors (pythonref/oracle/gen_vectors.py).
    function test_hintsAgainstModel() public {
        vm.pauseGasMetering();
        string memory js = vm.readFile(_path("hints"));
        uint256 n = vm.parseJsonUint(js, ".cases");
        bytes memory hs = vm.parseJsonBytes(js, ".h");
        bytes memory oks = vm.parseJsonBytes(js, ".ok");
        bytes memory ds = vm.parseJsonBytes(js, ".digest");
        uint256 width = OMEGA + K;
        assertEq(hs.length, n * width);
        uint256 badVerdict;
        uint256 badMasks;
        uint256 accepted;
        for (uint256 c; c < n; ++c) {
            bytes memory y = new bytes(width);
            for (uint256 i; i < width; ++i) {
                y[i] = hs[c * width + i];
            }
            (bool ok, uint256[] memory masks) = harness.hints(_blob(y, c));
            bool expect = oks[c] != 0;
            (bool refOk, uint256[] memory refMasks) = _alg21(y);
            assertEq(refOk, expect, "Solidity transcription of Alg. 21 disagrees with the model");
            if (ok != expect) badVerdict++;
            if (ok && expect) {
                accepted++;
                bytes8 d;
                assembly ("memory-safe") {
                    d := mload(add(add(ds, 32), mul(c, 8)))
                }
                if (_digest(masks) != d) badMasks++;
                assertEq(_digest(refMasks), d, "Solidity transcription of Alg. 21 disagrees with the model");
            }
        }
        console.log("encodings", n, "accepted", accepted);
        console.log("wrong verdicts", badVerdict, "wrong masks", badMasks);
        assertEq(badVerdict + badMasks, 0);
    }

    /// Structured fuzzing against the transcription of Alg. 21: a valid encoding
    /// of random rows, then one of eight mutations or none.
    function testFuzz_hintsAgainstAlg21(uint256 seed) public view {
        uint256 width = OMEGA + K;
        bytes memory y = new bytes(width);
        uint256 r = uint256(keccak256(abi.encode(seed, 0)));
        uint256 idx;
        for (uint256 i; i < K; ++i) {
            uint256 want = (r >> (8 * i)) % 7;
            if ((r >> 200) % 5 == 0) want = OMEGA; // try to fill a single row
            uint256 t = (r >> (64 + 8 * i)) % 40;
            for (uint256 n; n < want && idx < OMEGA && t < 256; ++n) {
                y[idx++] = bytes1(uint8(t));
                t += 1 + (uint256(keccak256(abi.encode(seed, i, n))) % 9);
            }
            y[OMEGA + i] = bytes1(uint8(idx));
        }
        uint256 kind = (r >> 160) % 9;
        uint256 a = (r >> 168) % width;
        uint256 b = uint8(r >> 184);
        if (kind == 1) y[a] = bytes1(uint8(b)); // any byte, indices, padding or counts
        else if (kind == 2 && idx >= 2) y[a % idx] = y[(a % idx + 1) % idx]; // duplicate
        else if (kind == 3) y[OMEGA + a % K] = bytes1(uint8(b | 0x80)); // count with bit 7
        else if (kind == 4) y[OMEGA + K - 1] = bytes1(uint8(OMEGA + 1 + b % 8)); // weight above omega
        else if (kind == 5 && idx < OMEGA) y[idx + a % (OMEGA - idx)] = bytes1(uint8(1 + b % 255)); // padding
        else if (kind == 6) y[OMEGA + a % K] = bytes1(uint8(uint8(y[OMEGA + a % K]) ^ 1)); // shift a boundary
        else if (kind == 7 && idx >= 2) (y[0], y[1]) = (y[1], y[0]); // swap
        else if (kind == 8) y[OMEGA + a % K] = bytes1(uint8(b % (OMEGA + 1))); // arbitrary count
        (bool ok, uint256[] memory masks) = harness.hints(_blob(y, seed));
        (bool refOk, uint256[] memory refMasks) = _alg21(y);
        assertEq(ok, refOk);
        if (ok) assertEq(masks, refMasks);
    }
}

contract OracleHints44Test is HintOracle(44) {}

contract OracleHints65Test is HintOracle(65) {}

contract OracleHints87Test is HintOracle(87) {}
