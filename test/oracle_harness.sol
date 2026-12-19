// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {F1600Helper} from "./F1600Helper.sol";
import {FUSED44_SEED_HASH, FUSED44_PACKED, FUSED44_SIZE, FUSED44_HASH} from "../src/ZKNOX_fused44.sol";
import {MATRIX44_PACKED, MATRIX44_SIZE, MATRIX44_HASH} from "../src/ZKNOX_matrix44.sol";
import {FUSED87_SEED_HASH, FUSED87_PACKED, FUSED87_SIZE, FUSED87_HASH} from "../src/ZKNOX_fused87.sol";
import {MATRIX87_PACKED, MATRIX87_SIZE, MATRIX87_HASH} from "../src/ZKNOX_matrix87.sol";
import {_kernelImage} from "../src/ZKNOX_kernels.sol";
import {
    _deployKernel65,
    _forwardFused,
    _forwardImage65,
    _matrixImage65,
    _matrixCore65,
    _sampleChallengeInPlace65
} from "../src/ZKNOX_dilithium65.sol";
import {_matrixCore44} from "../src/ZKNOX_dilithium.sol";
import {_matrixCore87} from "../src/ZKNOX_dilithium87.sol";
import {_sampleChallengeInPlace44, _sampleChallengeInPlace87} from "../src/ZKNOX_sample4487.sol";
import {_unpackZRotCalldata44} from "../src/ZKNOX_dilithium_core_dot.sol";
import {_unpackZRotCalldata65, _parseHintCalldata65} from "../src/ZKNOX_dilithium65_core_dot.sol";
import {_unpackZRotCalldata87} from "../src/ZKNOX_dilithium87_core_dot.sol";
import {_parseHintCalldata44, _parseHintCalldata87} from "../src/ZKNOX_hint_calldata.sol";
import {_sampleInBallCompactInto} from "../src/ZKNOX_shake_compact.sol";

/// Entry points of the verifiers' internal stages, in the order and with the
/// memory layout of `_verifyTranscript`, for the oracle tests of test/oracle_*.t.sol.
/// Every input is a signature-shaped buffer: the stages read their slice out of
/// foreign bytes, as in a real signature.
interface IOracleHarness {
    /// w1 = w1Encode(UseHint(h, A z - c t1)) for an expanded key and a signature buffer
    function w1(bytes calldata key, bytes calldata sig, uint256[] calldata masks) external view returns (bytes memory);

    /// keccak256 of the decoded z rows (64 words per row) and the norm verdict
    function zDecode(bytes calldata sig) external pure returns (bytes32 lanes, bool normOk);

    /// hint parser on blob[32 : 32 + omega + k]
    function hints(bytes calldata blob) external pure returns (bool ok, uint256[] memory masks);

    /// SampleInBall in the production split slot, also checked against the compact sampler
    function sib(bytes calldata ct) external view returns (uint256[] memory c);
}

function _rowsHash(uint256[][] memory z) pure returns (bytes32 h) {
    uint256 rows = z.length;
    bytes memory buf = new bytes(rows * 2048);
    for (uint256 j; j < rows; ++j) {
        uint256[] memory row = z[j];
        assembly ("memory-safe") {
            mcopy(add(add(buf, 32), mul(j, 2048)), add(row, 32), 2048)
        }
    }
    h = keccak256(buf);
}

function _toDynamic(uint256[4] memory m) pure returns (uint256[] memory d) {
    d = new uint256[](4);
    for (uint256 i; i < 4; ++i) {
        d[i] = m[i];
    }
}

function _toDynamic(uint256[6] memory m) pure returns (uint256[] memory d) {
    d = new uint256[](6);
    for (uint256 i; i < 6; ++i) {
        d[i] = m[i];
    }
}

function _toDynamic(uint256[8] memory m) pure returns (uint256[] memory d) {
    d = new uint256[](8);
    for (uint256 i; i < 8; ++i) {
        d[i] = m[i];
    }
}

contract OracleHarness44 is IOracleHarness {
    address internal immutable helper;
    address internal immutable matrix;
    address internal immutable forward;

    constructor(address h) {
        helper = h;
        matrix = _deployKernel65(_kernelImage(MATRIX44_PACKED, MATRIX44_SIZE, MATRIX44_HASH));
        forward = _deployKernel65(_forwardFused(FUSED44_PACKED, FUSED44_SEED_HASH, FUSED44_SIZE, FUSED44_HASH));
    }

    function w1(bytes calldata key, bytes calldata sig, uint256[] calldata masks)
        external
        view
        returns (bytes memory out)
    {
        (uint256[][] memory z, bool normOk) = _unpackZRotCalldata44(sig[32:2336]);
        require(normOk, "norm");
        bytes memory challenge;
        assembly ("memory-safe") {
            challenge := add(z, 0x40a0)
            mstore(challenge, 32)
            calldatacopy(add(challenge, 32), sig.offset, 32)
        }
        _sampleChallengeInPlace44(z, challenge, helper);
        uint256[4] memory m = [masks[0], masks[1], masks[2], masks[3]];
        bytes memory w = _matrixCore44(key, z, m, matrix, forward);
        out = new bytes(768);
        assembly ("memory-safe") {
            mcopy(add(out, 32), add(w, 32), 768)
        }
    }

    function zDecode(bytes calldata sig) external pure returns (bytes32, bool) {
        (uint256[][] memory z, bool normOk) = _unpackZRotCalldata44(sig[32:2336]);
        return (_rowsHash(z), normOk);
    }

    function hints(bytes calldata blob) external pure returns (bool ok, uint256[] memory masks) {
        uint256[4] memory m;
        (ok, m) = _parseHintCalldata44(blob[32:116]);
        masks = _toDynamic(m);
    }

    function sib(bytes calldata ct) external view returns (uint256[] memory c) {
        require(ct.length == 32);
        // Reserve the split slots up to and including the last 4096-byte slot.
        // As in w1(), the challenge and its output share that slot.
        uint256[][] memory z;
        bytes memory challenge;
        assembly ("memory-safe") {
            z := mload(0x40)
            mstore(0x40, add(z, 0x50a0))
            challenge := add(z, 0x40a0)
            mstore(challenge, 32)
            calldatacopy(add(challenge, 32), ct.offset, 32)
        }
        c = _sampleChallengeInPlace44(z, challenge, helper);
        uint256[] memory ref = new uint256[](64);
        _sampleInBallCompactInto(ct, 39, helper, ref);
        require(c.length == 64 && keccak256(abi.encodePacked(c)) == keccak256(abi.encodePacked(ref)), "sampler");
    }
}

contract OracleHarness65 is IOracleHarness {
    address internal immutable helper;
    address internal immutable matrix;
    address internal immutable forward;

    constructor(address h) {
        helper = h;
        matrix = _deployKernel65(_matrixImage65());
        forward = _deployKernel65(_forwardImage65());
    }

    function w1(bytes calldata key, bytes calldata sig, uint256[] calldata masks)
        external
        view
        returns (bytes memory out)
    {
        (uint256[][] memory z, bool normOk) = _unpackZRotCalldata65(sig[48:3248]);
        require(normOk, "norm");
        bytes memory challenge;
        assembly ("memory-safe") {
            challenge := add(z, 0x50c0)
            mstore(challenge, 48)
            calldatacopy(add(challenge, 32), sig.offset, 48)
        }
        _sampleChallengeInPlace65(z, challenge, helper);
        uint256[6] memory m = [masks[0], masks[1], masks[2], masks[3], masks[4], masks[5]];
        bytes memory w = _matrixCore65(key, z, m, matrix, forward);
        out = new bytes(768);
        assembly ("memory-safe") {
            mcopy(add(out, 32), add(w, 32), 768)
        }
    }

    function zDecode(bytes calldata sig) external pure returns (bytes32, bool) {
        (uint256[][] memory z, bool normOk) = _unpackZRotCalldata65(sig[48:3248]);
        return (_rowsHash(z), normOk);
    }

    function hints(bytes calldata blob) external pure returns (bool ok, uint256[] memory masks) {
        uint256[6] memory m;
        (ok, m) = _parseHintCalldata65(blob[32:93]);
        masks = _toDynamic(m);
    }

    function sib(bytes calldata ct) external view returns (uint256[] memory c) {
        require(ct.length == 48);
        // Reserve the split slots up to and including the last 4096-byte slot.
        // As in w1(), the challenge and its output share that slot.
        uint256[][] memory z;
        bytes memory challenge;
        assembly ("memory-safe") {
            z := mload(0x40)
            mstore(0x40, add(z, 0x60c0))
            challenge := add(z, 0x50c0)
            mstore(challenge, 48)
            calldatacopy(add(challenge, 32), ct.offset, 48)
        }
        c = _sampleChallengeInPlace65(z, challenge, helper);
        uint256[] memory ref = new uint256[](64);
        _sampleInBallCompactInto(ct, 49, helper, ref);
        require(c.length == 64 && keccak256(abi.encodePacked(c)) == keccak256(abi.encodePacked(ref)), "sampler");
    }
}

contract OracleHarness87 is IOracleHarness {
    address internal immutable helper;
    address internal immutable matrix;
    address internal immutable forward;

    constructor(address h) {
        helper = h;
        matrix = _deployKernel65(_kernelImage(MATRIX87_PACKED, MATRIX87_SIZE, MATRIX87_HASH));
        forward = _deployKernel65(_forwardFused(FUSED87_PACKED, FUSED87_SEED_HASH, FUSED87_SIZE, FUSED87_HASH));
    }

    function w1(bytes calldata key, bytes calldata sig, uint256[] calldata masks)
        external
        view
        returns (bytes memory out)
    {
        (uint256[][] memory z, bool normOk) = _unpackZRotCalldata87(sig[64:4544]);
        require(normOk, "norm");
        bytes memory challenge;
        assembly ("memory-safe") {
            challenge := add(z, 0x7100)
            mstore(challenge, 64)
            calldatacopy(add(challenge, 32), sig.offset, 64)
        }
        _sampleChallengeInPlace87(z, challenge, helper);
        uint256[8] memory m = [masks[0], masks[1], masks[2], masks[3], masks[4], masks[5], masks[6], masks[7]];
        bytes memory w = _matrixCore87(key, z, m, matrix, forward);
        out = new bytes(1024);
        assembly ("memory-safe") {
            mcopy(add(out, 32), add(w, 32), 1024)
        }
    }

    function zDecode(bytes calldata sig) external pure returns (bytes32, bool) {
        (uint256[][] memory z, bool normOk) = _unpackZRotCalldata87(sig[64:4544]);
        return (_rowsHash(z), normOk);
    }

    function hints(bytes calldata blob) external pure returns (bool ok, uint256[] memory masks) {
        uint256[8] memory m;
        (ok, m) = _parseHintCalldata87(blob[32:115]);
        masks = _toDynamic(m);
    }

    function sib(bytes calldata ct) external view returns (uint256[] memory c) {
        require(ct.length == 64);
        // Reserve the split slots up to and including the last 4096-byte slot.
        // As in w1(), the challenge and its output share that slot.
        uint256[][] memory z;
        bytes memory challenge;
        assembly ("memory-safe") {
            z := mload(0x40)
            mstore(0x40, add(z, 0x8100))
            challenge := add(z, 0x7100)
            mstore(challenge, 64)
            calldatacopy(add(challenge, 32), ct.offset, 64)
        }
        c = _sampleChallengeInPlace87(z, challenge, helper);
        uint256[] memory ref = new uint256[](64);
        _sampleInBallCompactInto(ct, 60, helper, ref);
        require(c.length == 64 && keccak256(abi.encodePacked(c)) == keccak256(abi.encodePacked(ref)), "sampler");
    }
}

/// Parameters of one FIPS 204 level and its harness.
abstract contract OracleLevel is Test {
    uint256 internal constant Q = 8380417;

    uint256 internal immutable LEVEL;
    uint256 internal immutable K; // rows of A
    uint256 internal immutable L; // columns of A, polynomials of z
    uint256 internal immutable CT; // bytes of c~
    uint256 internal immutable ZBITS;
    uint256 internal immutable G1;
    uint256 internal immutable BETA;
    uint256 internal immutable OMEGA;
    uint256 internal immutable SIG; // signature bytes
    uint256 internal immutable W1; // w1 bytes

    IOracleHarness internal harness;

    constructor(uint256 level) {
        LEVEL = level;
        if (level == 44) {
            (K, L, CT, ZBITS, G1, BETA, OMEGA) = (4, 4, 32, 18, 1 << 17, 78, 80);
        } else if (level == 65) {
            (K, L, CT, ZBITS, G1, BETA, OMEGA) = (6, 5, 48, 20, 1 << 19, 196, 55);
        } else {
            (K, L, CT, ZBITS, G1, BETA, OMEGA) = (8, 7, 64, 20, 1 << 19, 120, 75);
        }
        SIG = CT + L * 32 * ZBITS + OMEGA + K;
        W1 = K * (level == 44 ? 192 : 128);
    }

    function setUp() public virtual {
        address helper = F1600Helper.deploy(vm);
        if (LEVEL == 44) harness = new OracleHarness44(helper);
        else if (LEVEL == 65) harness = new OracleHarness65(helper);
        else harness = new OracleHarness87(helper);
    }

    function _path(string memory name) internal view returns (string memory) {
        return string.concat("test/KAT/oracle/", name, vm.toString(LEVEL), ".json");
    }
}
