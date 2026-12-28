// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {ZKNOX_dilithium} from "../src/ZKNOX_dilithium.sol";
import {ZKNOX_dilithium65} from "../src/ZKNOX_dilithium65.sol";
import {ZKNOX_dilithium87} from "../src/ZKNOX_dilithium87.sol";
import {ZKNOX_mldsa_wire4x} from "../src/ZKNOX_mldsa_wire4x.sol";

/// The 4-way wire front end (src/ZKNOX_mldsa_wire4x.sol) against
///   - the expanded key of the JS tooling, for the noble key of test/KAT/oracle/e2e*.json
///     in eleven transports: groups of one to four derived polynomials, equal and
///     unequal block counts, polynomials derived completely,
///   - an independent model (bench/mldsa/tx/wire4x.py: hashlib SHAKE128, schoolbook NTT)
///     on random keys,
///   - the verifier called directly with the expanded key,
/// and the 4-way Keccak-f[1600] helper (test/f1600x4.hex) against the Python Keccak-f.
/// Vectors by bench/mldsa/tx/gen_wire4x_vectors.py. The EIP-8024 helper
/// (test/f1600x4_8024.hex) needs the Bogota rules: bench/mldsa/tx/fuzz_expand4x.py.
abstract contract Wire4xFixture is Test {
    bytes4 internal constant SELECTOR = bytes4(keccak256("verify(bytes,bytes32,bytes)"));
    bytes4 internal constant BAD_KEY = bytes4(keccak256("BadWireKey()"));

    function _deploy(string memory file) internal returns (address a) {
        string[] memory cmds = new string[](2);
        cmds[0] = "cat";
        cmds[1] = file;
        bytes memory runtime = vm.ffi(cmds);
        bytes memory initCode = abi.encodePacked(hex"61", uint16(runtime.length), hex"8061000b5f395ff3", runtime);
        assembly {
            a := create(0, add(initCode, 32), mload(initCode))
        }
        require(a != address(0), "CREATE failed");
    }

    function _verifier(uint256 level, address helper) internal returns (address) {
        if (level == 44) return address(new ZKNOX_dilithium(helper));
        if (level == 65) return address(new ZKNOX_dilithium65(helper));
        return address(new ZKNOX_dilithium87(helper));
    }

    function _field(uint256 v, uint256 lo, uint256 bits) internal pure returns (uint256) {
        return (v >> lo) & ((1 << bits) - 1);
    }
}

abstract contract Wire4xLevel is Wire4xFixture {
    uint256 internal immutable LEVEL;
    ZKNOX_mldsa_wire4x internal wire;
    ZKNOX_mldsa_wire4x internal single;
    address internal verifier;
    bytes32 internal blobHash;

    constructor(uint256 level) {
        LEVEL = level;
    }

    function setUp() public {
        verifier = _verifier(LEVEL, _deploy("test/f1600_65.hex"));
        address k4 = _deploy("test/f1600x4.hex");
        address[3] memory v;
        v[LEVEL == 44 ? 0 : LEVEL == 65 ? 1 : 2] = verifier;
        wire = new ZKNOX_mldsa_wire4x(v[0], v[1], v[2], k4);
        single = new ZKNOX_mldsa_wire4x(v[0], v[1], v[2], address(0));
        blobHash = vm.parseJsonBytes32(_js(), ".blobHash");
    }

    function _js() internal view returns (string memory) {
        return vm.readFile(string.concat("test/KAT/wire4x/wire4x", vm.toString(LEVEL), ".json"));
    }

    function _oracle() internal view returns (string memory) {
        return vm.readFile(string.concat("test/KAT/oracle/e2e", vm.toString(LEVEL), ".json"));
    }

    /// the genuine 32-byte signature of the noble vectors and its message
    function _genuine() internal view returns (bytes memory sig, bytes32 m) {
        string memory oracle = _oracle();
        uint256[] memory variants = vm.parseJsonUintArray(oracle, ".variants");
        uint256 first;
        while (_field(variants[first], 104, 8) != 1 || _field(variants[first], 96, 8) != 1) ++first;
        uint256 n = vm.parseJsonUint(oracle, ".sigLen");
        bytes memory sigs = vm.parseJsonBytes(oracle, ".sigs");
        bytes[] memory msgs = vm.parseJsonBytesArray(oracle, ".msgs");
        uint256 s = _field(variants[first], 0, 16);
        sig = new bytes(n);
        for (uint256 b; b < n; ++b) {
            sig[b] = sigs[n * s + b];
        }
        m = bytes32(bytes.concat(msgs[s]));
        // the genuine variant carries no change
        assertEq(_field(variants[first], 16, 16), 0xffff);
        assertEq(_field(variants[first], 40, 16), 0xffff);
        assertEq(_field(variants[first], 64, 16), 0xffff);
    }

    /// every transport rebuilds the expanded key of the JS tooling, with and without the 4-way helper
    function test_transports_expand() public {
        vm.pauseGasMetering();
        string memory js = _js();
        bytes[] memory wires = vm.parseJsonBytesArray(js, ".wires");
        bytes memory blob = vm.parseJsonBytes(_oracle(), ".blob");
        assertEq(keccak256(blob), blobHash);
        assertEq(wires.length, 11);
        for (uint256 i; i < wires.length; ++i) {
            string memory name = vm.parseJsonString(js, string.concat(".names[", vm.toString(i), "]"));
            bytes memory pk = wire.expandKey(wires[i]);
            assertEq(pk, blob, name);
            assertEq(keccak256(single.expandKey(wires[i])), blobHash, name);
            assertEq(wire.setKey(wires[i]), wires[i]);
        }
    }

    /// the verdict of the verifier on the expanded key, through every transport
    function test_transports_verify() public {
        vm.pauseGasMetering();
        bytes[] memory wires = vm.parseJsonBytesArray(_js(), ".wires");
        bytes memory blob = vm.parseJsonBytes(_oracle(), ".blob");
        (bytes memory sig, bytes32 m) = _genuine();
        bytes4 direct = ZKNOX_dilithium65(verifier).verify(blob, m, sig);
        assertEq(direct, SELECTOR);
        bytes memory bad = bytes.concat(sig);
        bad[17] = bytes1(uint8(bad[17]) ^ 1);
        assertEq(ZKNOX_dilithium65(verifier).verify(blob, m, bad), bytes4(0xffffffff));
        for (uint256 t; t < wires.length; ++t) {
            (bytes4 magic, bytes32 keyHash) = wire.verify(wires[t], m, sig);
            assertEq(magic, SELECTOR);
            assertEq(keyHash, blobHash);
            (magic, keyHash) = wire.verify(wires[t], m, bad);
            assertEq(magic, bytes4(0xffffffff));
            assertEq(keyHash, blobHash);
            (magic,) = wire.verify(wires[t], m ^ bytes32(uint256(1)), sig);
            assertEq(magic, bytes4(0xffffffff));
        }
    }

    /// random keys and block counts against the independent model
    function test_random_keys() public {
        vm.pauseGasMetering();
        string memory js = _js();
        bytes[] memory wires = vm.parseJsonBytesArray(js, ".randomWires");
        bytes32[] memory hashes = vm.parseJsonBytes32Array(js, ".randomHashes");
        assertEq(wires.length, 6);
        for (uint256 i; i < wires.length; ++i) {
            assertEq(keccak256(wire.expandKey(wires[i])), hashes[i]);
            assertEq(keccak256(single.expandKey(wires[i])), hashes[i]);
        }
    }

    /// a zero count, a missing count, a key one byte short or one byte too long
    function test_malformed() public {
        bytes[] memory wires = vm.parseJsonBytesArray(_js(), ".badWires");
        assertEq(wires.length, 4);
        for (uint256 i; i < wires.length; ++i) {
            vm.expectRevert(BAD_KEY);
            wire.expandKey(wires[i]);
            vm.expectRevert(BAD_KEY);
            wire.setKey(wires[i]);
            vm.expectRevert(BAD_KEY);
            wire.verify(wires[i], bytes32(0), new bytes(0));
        }
    }
}

contract Wire4x44Test is Wire4xLevel(44) {}

contract Wire4x65Test is Wire4xLevel(65) {}

contract Wire4x87Test is Wire4xLevel(87) {}

/// the 4-way helper of Osaka against the Python Keccak-f[1600]
contract Keccak4xHelperTest is Wire4xFixture {
    function test_helper_vectors() public {
        address k4 = _deploy("test/f1600x4.hex");
        string memory js = vm.readFile("test/KAT/wire4x/keccak4x.json");
        // case 1: the interleaved layout of the helper
        assertEq(vm.parseJsonString(js, ".cases[1].layout"), "bits");
        bytes memory input = vm.parseJsonBytes(js, ".cases[1].input");
        bytes memory output = vm.parseJsonBytes(js, ".cases[1].output");
        (bool ok, bytes memory ret) = k4.staticcall(input);
        assertTrue(ok);
        assertEq(ret.length, 1472);
        assertEq(ret, output);
    }
}
