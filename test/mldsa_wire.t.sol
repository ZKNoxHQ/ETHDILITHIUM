// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {ZKNOX_dilithium} from "../src/ZKNOX_dilithium.sol";
import {ZKNOX_dilithium65} from "../src/ZKNOX_dilithium65.sol";
import {ZKNOX_dilithium87} from "../src/ZKNOX_dilithium87.sol";
import {ZKNOX_mldsa_wire} from "../src/ZKNOX_mldsa_wire.sol";
import {_TW_WIRE, _TW_WIRE_BYTES} from "../src/ZKNOX_mldsa_wire_ntt.sol";
import {_tablesDot} from "../src/ZKNOX_NTT_dilithium_dot.sol";

interface IWalletVerifier {
    function verify(bytes calldata pk, bytes32 m, bytes calldata sig) external view returns (bytes4);
}

/// The wire front end (src/ZKNOX_mldsa_wire.sol, DECISIONS.md ADR-019) against
///   - the expanded key of the JS tooling, for the noble key of test/KAT/oracle/e2e*.json
///     carried by ten transports of the format,
///   - an independent model (bench/mldsa/tx/wire.py: hashlib SHAKE128, schoolbook NTT)
///     on random keys,
///   - the verifier called directly with the expanded key, on genuine and damaged signatures.
/// Vectors by bench/mldsa/tx/gen_wire_vectors.py.
abstract contract WireFixture is Test {
    bytes4 internal constant SELECTOR = bytes4(keccak256("verify(bytes,bytes32,bytes)"));
    bytes4 internal constant BAD_KEY = bytes4(keccak256("BadWireKey()"));

    function _helper(string memory file) internal returns (address helper) {
        string[] memory cmds = new string[](2);
        cmds[0] = "cat";
        cmds[1] = file;
        bytes memory runtime = vm.ffi(cmds);
        bytes memory initCode = abi.encodePacked(hex"61", uint16(runtime.length), hex"8061000b5f395ff3", runtime);
        assembly {
            helper := create(0, add(initCode, 32), mload(initCode))
        }
        require(helper != address(0), "helper: CREATE failed");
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

abstract contract WireLevel is WireFixture {
    uint256 internal immutable LEVEL;
    string internal helperFile;
    ZKNOX_mldsa_wire internal wire;
    IWalletVerifier internal verifier;
    bytes32 internal blobHash;

    constructor(uint256 level, string memory helperFile_) {
        LEVEL = level;
        helperFile = helperFile_;
    }

    function setUp() public {
        address v = _verifier(LEVEL, _helper(helperFile));
        verifier = IWalletVerifier(v);
        wire = new ZKNOX_mldsa_wire(
            LEVEL == 44 ? v : address(0), LEVEL == 65 ? v : address(0), LEVEL == 87 ? v : address(0)
        );
        blobHash = vm.parseJsonBytes32(_js(), ".blobHash");
    }

    /// the vectors of this level (kept out of storage: they are megabytes)
    function _js() internal view returns (string memory) {
        return vm.readFile(string.concat("test/KAT/wire/wire", vm.toString(LEVEL), ".json"));
    }

    /// the noble vectors of this level
    function _oracle() internal view returns (string memory) {
        return vm.readFile(string.concat("test/KAT/oracle/e2e", vm.toString(LEVEL), ".json"));
    }

    /// index of the genuine 32-byte signature among the variants
    function _genuine(uint256[] memory variants) internal pure returns (uint256 first) {
        while (_field(variants[first], 104, 8) != 1 || _field(variants[first], 96, 8) != 1) ++first;
    }

    /// signature and message of variant `v` of the noble vectors
    function _variant(string memory oracle, uint256 v) internal pure returns (bytes memory sig, bytes32 m) {
        uint256 n = vm.parseJsonUint(oracle, ".sigLen");
        bytes memory sigs = vm.parseJsonBytes(oracle, ".sigs");
        bytes[] memory msgs = vm.parseJsonBytesArray(oracle, ".msgs");
        uint256 s = _field(v, 0, 16);
        sig = new bytes(n);
        for (uint256 b; b < n; ++b) {
            sig[b] = sigs[n * s + b];
        }
        if (_field(v, 16, 16) != 0xffff) sig[_field(v, 16, 16)] = bytes1(uint8(_field(v, 32, 8)));
        if (_field(v, 40, 16) != 0xffff) sig[_field(v, 40, 16)] = bytes1(uint8(_field(v, 56, 8)));
        bytes memory message = bytes.concat(msgs[s]);
        if (_field(v, 64, 16) != 0xffff) {
            message[_field(v, 64, 16)] = bytes1(uint8(message[_field(v, 64, 16)]) ^ uint8(_field(v, 80, 8)));
        }
        m = bytes32(message);
    }

    /// every transport rebuilds the expanded key of the JS tooling
    function test_transports_expand() public {
        vm.pauseGasMetering();
        string memory js = _js();
        string memory oracle = _oracle();
        bytes[] memory wires = vm.parseJsonBytesArray(js, ".wires");
        bytes memory blob = vm.parseJsonBytes(oracle, ".blob");
        assertEq(keccak256(blob), blobHash, "fixture and oracle disagree on the key");
        assertEq(wires.length, 10);
        for (uint256 i; i < wires.length; ++i) {
            bytes memory pk = wire.expandKey(wires[i]);
            assertEq(pk.length, blob.length);
            assertEq(keccak256(pk), blobHash, vm.parseJsonString(js, string.concat(".names[", vm.toString(i), "]")));
            if (i == 0) assertEq(pk, blob);
        }
    }

    /// the 32-byte variants of the noble vectors, through every transport
    function test_transports_verify() public {
        vm.pauseGasMetering();
        string memory js = _js();
        string memory oracle = _oracle();
        bytes[] memory wires = vm.parseJsonBytesArray(js, ".wires");
        uint256[] memory variants = vm.parseJsonUintArray(oracle, ".variants");
        uint256 ran;
        uint256 accepted;
        for (uint256 i; i < variants.length; ++i) {
            if (_field(variants[i], 104, 8) != 1) continue;
            (bytes memory sig, bytes32 m) = _variant(oracle, variants[i]);
            bool expect = _field(variants[i], 96, 8) == 1;
            for (uint256 t; t < wires.length; ++t) {
                (bytes4 magic, bytes32 keyHash) = wire.verify(wires[t], m, sig);
                assertEq(keyHash, blobHash);
                assertEq(magic, expect ? SELECTOR : bytes4(0xffffffff));
                ++ran;
                if (expect) ++accepted;
            }
        }
        console.log("verifications", ran, "accepted", accepted);
        assertEq(ran, 6 * wires.length);
        assertEq(accepted, wires.length);
    }

    /// what the verifier answers to the expanded key, the front end answers to the wire key
    function test_same_verdict_as_verifier() public {
        vm.pauseGasMetering();
        string memory js = _js();
        string memory oracle = _oracle();
        bytes memory key = vm.parseJsonBytes(js, ".wires[0]");
        bytes memory blob = vm.parseJsonBytes(oracle, ".blob");
        uint256[] memory variants = vm.parseJsonUintArray(oracle, ".variants");
        uint256 first = _genuine(variants);
        (bytes memory good, bytes32 m) = _variant(oracle, variants[first]);
        uint256 agreed;
        for (uint256 i; i < 48; ++i) {
            bytes memory sig = bytes.concat(good);
            uint256 r = uint256(keccak256(abi.encode("wire", LEVEL, i)));
            if (i < 40) {
                // one bit of c~, z or h
                sig[r % sig.length] ^= bytes1(uint8(1 << ((r >> 32) % 8)));
            } else if (i < 44) {
                // lengths around the valid one, and the empty signature
                uint256 length = i == 40 ? sig.length - 1 : i == 41 ? sig.length + 1 : i == 42 ? 0 : sig.length + 33;
                bytes memory other = new bytes(length);
                for (uint256 b; b < length && b < sig.length; ++b) {
                    other[b] = sig[b];
                }
                sig = other;
            }
            bytes32 message = i >= 44 && i < 46 ? bytes32(uint256(m) ^ (1 << (r % 256))) : m;
            (bool ok1, bytes memory out1) =
                address(verifier).staticcall(abi.encodeCall(IWalletVerifier.verify, (blob, message, sig)));
            (bool ok2, bytes memory out2) =
                address(wire).staticcall(abi.encodeCall(ZKNOX_mldsa_wire.verify, (key, message, sig)));
            assertEq(ok1, ok2, "one reverts, the other does not");
            if (ok1) {
                assertEq(out2.length, 64);
                (bytes4 magic, bytes32 keyHash) = abi.decode(out2, (bytes4, bytes32));
                assertEq(magic, abi.decode(out1, (bytes4)));
                assertEq(keyHash, blobHash);
                if (i >= 46) assertEq(magic, SELECTOR);
            } else {
                assertEq(out1, out2, "revert data differs");
            }
            ++agreed;
        }
        assertEq(agreed, 48);
    }

    /// called as an ISigVerifier: a caller that decodes one word reads the verdict
    function test_as_sig_verifier() public {
        vm.pauseGasMetering();
        string memory oracle = _oracle();
        bytes memory key = vm.parseJsonBytes(_js(), ".wires[1]");
        uint256[] memory variants = vm.parseJsonUintArray(oracle, ".variants");
        (bytes memory sig, bytes32 m) = _variant(oracle, variants[_genuine(variants)]);
        IWalletVerifier front = IWalletVerifier(address(wire));
        assertEq(front.verify(key, m, sig), SELECTOR);
        assertEq(front.verify(key, bytes32(uint256(m) ^ 1), sig), bytes4(0xffffffff));
    }

    /// random keys against the independent model
    function test_random_keys() public {
        vm.pauseGasMetering();
        string memory js = _js();
        bytes[] memory wires = vm.parseJsonBytesArray(js, ".randomWires");
        bytes32[] memory hashes = vm.parseJsonBytes32Array(js, ".randomHashes");
        assertEq(wires.length, 15);
        for (uint256 i; i < wires.length; ++i) {
            assertEq(keccak256(wire.expandKey(wires[i])), hashes[i]);
        }
    }

    /// extreme fields against the same model: t1 at 1023 everywhere (q - 1 once shifted, the
    /// largest input of the transform), at zero, alternating, one field per group of four;
    /// 23-bit fields with every bit set
    function test_edge_keys() public {
        vm.pauseGasMetering();
        string memory js = _js();
        bytes[] memory wires = vm.parseJsonBytesArray(js, ".edgeWires");
        bytes32[] memory hashes = vm.parseJsonBytes32Array(js, ".edgeHashes");
        assertEq(wires.length, 6);
        for (uint256 i; i < wires.length; ++i) {
            assertEq(
                keccak256(wire.expandKey(wires[i])),
                hashes[i],
                vm.parseJsonString(js, string.concat(".edgeNames[", vm.toString(i), "]"))
            );
        }
    }

    function _expectBad(bytes memory key) internal {
        vm.expectRevert(BAD_KEY);
        wire.expandKey(key);
        vm.expectRevert(BAD_KEY);
        wire.setKey(key);
        vm.expectRevert(BAD_KEY);
        wire.verify(key, bytes32(0), new bytes(0));
    }

    function _cut(bytes memory key, uint256 length) internal pure returns (bytes memory k) {
        k = new bytes(length);
        for (uint256 b; b < length; ++b) {
            k[b] = key[b];
        }
    }

    /// k, k*l and the bytes of the mask
    function _shape() internal view returns (uint256 rows, uint256 nA, uint256 maskBytes) {
        (rows, nA) = LEVEL == 44
            ? (uint256(4), uint256(16))
            : LEVEL == 65 ? (uint256(6), uint256(30)) : (uint256(8), uint256(56));
        maskBytes = (nA + 7) / 8;
    }

    /// shapes the format does not define
    function test_malformed() public {
        vm.pauseGasMetering();
        string memory js = _js();
        bytes[] memory wires = vm.parseJsonBytesArray(js, ".wires");
        bytes memory key = wires[0];
        (uint256 rows, uint256 nA, uint256 maskBytes) = _shape();

        // One byte more or less, whatever ends the key: an explicit word (0, 1), the
        // explicit words left by the blocks (2, 4, 8) or a count of blocks (6).
        uint8[6] memory ends = [0, 1, 2, 4, 6, 8];
        for (uint256 i; i < ends.length; ++i) {
            bytes memory w = wires[ends[i]];
            assertEq(wire.setKey(w), w);
            _expectBad(bytes.concat(w, hex"00"));
            _expectBad(bytes.concat(w, hex"01"));
            _expectBad(_cut(w, w.length - 1));
        }
        _expectBad(new bytes(0));
        _expectBad(hex"40");
        // twenty bytes are not a key: no address is read (the pointer of the first version)
        _expectBad(abi.encodePacked(address(0xdead0001)));
        _expectBad(abi.encodePacked(key[0], bytes19(0)));

        // reserved mode bits, no level, a level without verifier
        uint8 lead = uint8(key[0]);
        uint8[7] memory modes =
            [lead | 0x02, lead | 0x04, lead | 0x08, lead | 0x10, lead | 0x20, lead & 0x3f, lead ^ 0xc0];
        bytes memory k;
        for (uint256 i; i < modes.length; ++i) {
            k = bytes.concat(key);
            k[0] = bytes1(modes[i]);
            _expectBad(k);
            k = bytes.concat(wires[2]);
            k[0] = bytes1(modes[i] | 0x01);
            _expectBad(k);
        }
        // a mask bit beyond k*l (ML-DSA-65: 30 polynomials in four bytes), with the length
        // of the key as it is and with the lengths such a mask could announce: one more
        // polynomial, and rho in front since the mask no longer reads as "all explicit"
        if (LEVEL == 65) {
            k = bytes.concat(key);
            k[1] = bytes1(uint8(k[1]) | 0x40);
            _expectBad(k);
            _expectBad(bytes.concat(k, new bytes(32)));
            _expectBad(bytes.concat(k, new bytes(736)));
            _expectBad(bytes.concat(k, new bytes(768)));
            k[1] = bytes1(uint8(k[1]) ^ 0xc0);
            _expectBad(k);
            _expectBad(bytes.concat(k, new bytes(32)));
        }
        // each form of t1 with the length of the other
        {
            bytes memory head = _cut(key, 1 + maskBytes + 64);
            head[0] = bytes1(lead | 0x01);
            _expectBad(bytes.concat(head, new bytes(rows * 736 + nA * 736)));
            bytes memory fips = bytes.concat(head, new bytes(rows * 320 + nA * 736));
            assertEq(wire.setKey(fips), fips);
            head[0] = bytes1(lead);
            _expectBad(bytes.concat(head, new bytes(rows * 320 + nA * 736)));
            bytes memory fields = bytes.concat(head, new bytes(rows * 736 + nA * 736));
            assertEq(wire.setKey(fields), fields);
        }
        // a derived polynomial announced without rho in the wire
        k = bytes.concat(key);
        k[maskBytes] = bytes1(uint8(k[maskBytes]) & 0xfe);
        _expectBad(k);
        // a count of zero blocks, in front of the 32 explicit words it would leave
        _expectBad(vm.parseJsonBytes(js, ".zeroBlocks"));
        // Transport 8 derives four blocks of every polynomial. Three blocks leave seven
        // more words than the key carries, five leave none (or one), 255 as well.
        uint256 first = 1 + maskBytes + 32 + 64 + rows * 320;
        {
            k = bytes.concat(wires[8]);
            assertEq(uint8(k[first]), 4);
            uint8[5] memory counts = [0, 3, 5, 6, 255];
            for (uint256 i; i < counts.length; ++i) {
                k[first] = bytes1(counts[i]);
                _expectBad(k);
            }
        }
        // Transport 6 derives every polynomial completely: no word follows a count. A
        // count of zero is not a way to say so.
        k = bytes.concat(wires[6]);
        assertEq(uint8(k[first]), 255);
        k[first] = bytes1(0);
        _expectBad(k);
        k[first] = bytes1(uint8(6));
        assertEq(keccak256(wire.expandKey(k)), blobHash);
    }

    /// another key is another hash: the caller's commitment is what binds
    function test_other_key_other_hash() public {
        vm.pauseGasMetering();
        string memory js = _js();
        bytes[] memory wires = vm.parseJsonBytesArray(js, ".wires");
        (uint256 rows,, uint256 maskBytes) = _shape();
        for (uint256 t; t < wires.length; ++t) {
            // transports 0 and 1 are explicit; the others carry rho behind the mask
            uint256 tr = 1 + maskBytes + (t < 2 ? 0 : 32);
            bytes memory k = bytes.concat(wires[t]);
            k[tr + 63] ^= 0x01;
            assertTrue(keccak256(wire.expandKey(k)) != blobHash, "tr");
            // the first and the last coefficients of t1, in either form
            uint256 t1Bytes = rows * (uint8(k[0]) & 1 == 1 ? 320 : 736);
            k = bytes.concat(wires[t]);
            k[tr + 64] ^= 0x80;
            assertTrue(keccak256(wire.expandKey(k)) != blobHash, "t1, first");
            k = bytes.concat(wires[t]);
            k[tr + 64 + t1Bytes - 1] ^= 0x01;
            assertTrue(keccak256(wire.expandKey(k)) != blobHash, "t1, last");
            if (t >= 2) {
                // Another rho is another matrix. Its blocks may also fill another number
                // of words than the wire leaves room for: then the key does not decode.
                k = bytes.concat(wires[t]);
                k[tr - 32 + 5] ^= 0x80;
                (bool ok, bytes memory out) = address(wire).staticcall(abi.encodeCall(ZKNOX_mldsa_wire.expandKey, (k)));
                if (ok) {
                    assertTrue(keccak256(abi.decode(out, (bytes))) != blobHash, "rho");
                } else {
                    assertEq(bytes4(out), BAD_KEY);
                    assertEq(out.length, 4);
                }
            }
            if (t < 2 || t == 8) {
                // the last byte is an explicit field of the last polynomial (after four
                // blocks, at least four of its words are explicit)
                k = bytes.concat(wires[t]);
                k[k.length - 1] ^= 0x01;
                assertTrue(keccak256(wire.expandKey(k)) != blobHash, "last field");
            }
        }
    }
}

contract Wire44Test is WireLevel(44, "test/f1600_170.hex") {}

contract Wire65Test is WireLevel(65, "test/f1600_170.hex") {}

contract Wire87Test is WireLevel(87, "test/f1600_170.hex") {}

/// the same suites on the latest Keccak-f[1600] helper: its raw entry feeds RejNTTPoly
contract Wire44LatestHelperTest is WireLevel(44, "test/f1600_65.hex") {}

contract Wire65LatestHelperTest is WireLevel(65, "test/f1600_65.hex") {}

contract Wire87LatestHelperTest is WireLevel(87, "test/f1600_65.hex") {}

/// one deployment for the three levels
contract WireThreeLevelsTest is WireFixture {
    ZKNOX_mldsa_wire internal wire;
    address[3] internal verifiers;

    function setUp() public {
        address helper = _helper("test/f1600_65.hex");
        verifiers = [_verifier(44, helper), _verifier(65, helper), _verifier(87, helper)];
        wire = new ZKNOX_mldsa_wire(verifiers[0], verifiers[1], verifiers[2]);
    }

    function test_levels() public {
        vm.pauseGasMetering();
        assertEq(wire.verifier44(), verifiers[0]);
        assertEq(wire.verifier65(), verifiers[1]);
        assertEq(wire.verifier87(), verifiers[2]);
        uint8[3] memory levels = [44, 65, 87];
        for (uint256 i; i < 3; ++i) {
            string memory js = vm.readFile(string.concat("test/KAT/wire/wire", vm.toString(levels[i]), ".json"));
            bytes32 blobHash = vm.parseJsonBytes32(js, ".blobHash");
            bytes[] memory wires = vm.parseJsonBytesArray(js, ".wires");
            for (uint256 t; t < wires.length; t += 3) {
                bytes memory pk = wire.expandKey(wires[t]);
                assertEq(pk.length, vm.parseJsonUint(js, ".keyBytes"));
                assertEq(keccak256(pk), blobHash);
            }
            // the body of one level under the code of another does not decode
            bytes memory k = bytes.concat(wires[0]);
            k[0] = bytes1((uint8(k[0]) & 0x3f) | (i == 0 ? 0x80 : 0x40));
            vm.expectRevert(bytes4(keccak256("BadWireKey()")));
            wire.expandKey(k);
        }
    }

    /// the forward half carried by the front end is the head of the dot table
    function test_table() public pure {
        (uint256 tb,) = _tablesDot();
        bytes memory head = new bytes(_TW_WIRE_BYTES);
        assembly ("memory-safe") {
            mcopy(add(head, 32), tb, mload(head))
        }
        assertEq(_TW_WIRE.length, _TW_WIRE_BYTES);
        assertEq(keccak256(head), keccak256(_TW_WIRE));
    }

    /// the three selectors and the two custom errors the assembly spells out
    function test_constants() public pure {
        assertEq(ZKNOX_mldsa_wire.verify.selector, bytes4(0x024ad318));
        assertEq(ZKNOX_mldsa_wire.BadWireKey.selector, bytes4(0xf2208b09));
        assertEq(ZKNOX_mldsa_wire.HelperCallFailed.selector, bytes4(0x914d75c0));
    }
}

/// Stands in for a verifier and answers as `mode` tells.
contract VerifierStub {
    address public f1600Helper = address(1);
    uint256 internal immutable mode;

    error Refused(uint256 code);

    constructor(uint256 mode_) {
        mode = mode_;
    }

    fallback(bytes calldata) external returns (bytes memory) {
        if (mode == 0) revert Refused(0x1234);
        if (mode == 1) return new bytes(31);
        if (mode == 2) return new bytes(33);
        if (mode == 3) return "";
        bytes32 magic = bytes4(0x024ad318);
        if (mode == 4) return abi.encode(magic);
        // a revert whose data is the word a valid signature returns
        assembly ("memory-safe") {
            mstore(0, magic)
            revert(0, 32)
        }
    }
}

/// What the front end makes of the answer of a verifier: a revert comes back with its
/// data and is never read as a verdict, and a verdict is exactly one word.
contract WireVerifierAnswersTest is WireFixture {
    function _front(uint256 mode) internal returns (ZKNOX_mldsa_wire) {
        return new ZKNOX_mldsa_wire(address(new VerifierStub(mode)), address(0), address(0));
    }

    function test_verifier_answers() public {
        // an explicit ML-DSA-44 key of zeros: the stub does not look at it
        bytes memory key = abi.encodePacked(bytes1(0x40), bytes2(0xffff), new bytes(64), new bytes(20 * 736));
        ZKNOX_mldsa_wire wire = _front(0);
        vm.expectRevert(abi.encodeWithSelector(VerifierStub.Refused.selector, 0x1234));
        wire.verify(key, bytes32(0), "");

        wire = _front(5);
        vm.expectRevert(abi.encode(bytes32(bytes4(0x024ad318))));
        wire.verify(key, bytes32(0), "");

        for (uint256 mode = 1; mode < 4; ++mode) {
            wire = _front(mode);
            vm.expectRevert(ZKNOX_mldsa_wire.VerifierCallFailed.selector);
            wire.verify(key, bytes32(0), "");
        }

        wire = _front(4);
        (bytes4 magic, bytes32 keyHash) = wire.verify(key, bytes32(0), "");
        assertEq(magic, bytes4(0x024ad318));
        assertEq(keyHash, keccak256(wire.expandKey(key)));
    }
}

/// Stands in for the Keccak-f[1600] helper and answers as `mode` tells.
contract HelperStub {
    uint256 internal immutable mode;

    constructor(uint256 mode_) {
        mode = mode_;
    }

    fallback(bytes calldata) external returns (bytes memory) {
        if (mode == 0) revert("no");
        if (mode == 1) return "";
        if (mode == 2) return new bytes(768);
        if (mode == 3) return new bytes(832);
        return new bytes(800);
    }
}

/// What the front end makes of the answer of the helper: a block is 800 bytes, and
/// nothing is derived from a call that failed or returned another length. An address
/// without code answers a call with success and no data.
contract WireHelperAnswersTest is WireFixture {
    function test_helper_answers() public {
        // ML-DSA-44, polynomial 0 derived from one block, t1 as (zero) 23-bit fields
        bytes memory head = abi.encodePacked(bytes1(0x40), bytes2(0xfffe), keccak256("rho"), new bytes(64));
        bytes memory derived = abi.encodePacked(head, new bytes(4 * 736), bytes1(0x01), new bytes(25 * 23 + 15 * 736));
        bytes memory explicitKey = abi.encodePacked(bytes1(0x40), bytes2(0xffff), new bytes(64), new bytes(20 * 736));
        address[5] memory helpers = [
            address(new HelperStub(0)),
            address(new HelperStub(1)),
            address(new HelperStub(2)),
            address(new HelperStub(3)),
            address(0xc0de1e55)
        ];
        for (uint256 i; i < helpers.length; ++i) {
            ZKNOX_mldsa_wire wire = new ZKNOX_mldsa_wire(address(new StreamHost(helpers[i])), address(0), address(0));
            vm.expectRevert(ZKNOX_mldsa_wire.HelperCallFailed.selector);
            wire.expandKey(derived);
            vm.expectRevert(ZKNOX_mldsa_wire.HelperCallFailed.selector);
            wire.setKey(derived);
            // an explicit key does not call the helper
            assertEq(wire.expandKey(explicitKey).length, 21216);
        }
        // 800 zero bytes are a block of 56 zero candidates: seven words of the polynomial
        ZKNOX_mldsa_wire zeros =
            new ZKNOX_mldsa_wire(address(new StreamHost(address(new HelperStub(4)))), address(0), address(0));
        assertEq(keccak256(zeros.expandKey(derived)), keccak256(zeros.expandKey(explicitKey)));
    }
}

/// Stands in for the Keccak-f[1600] helper: each call returns the next block of a
/// crafted SHAKE128 stream. The stream is chosen by the seed bytes of the first call
/// (lane 4: column, row) and kept, with the block counter, in lanes 23 and 24.
contract StreamHelper {
    address internal immutable table;
    uint256 internal immutable blocks;
    uint256 internal immutable columns;

    constructor(address table_, uint256 blocks_, uint256 columns_) {
        table = table_;
        blocks = blocks_;
        columns = columns_;
    }

    fallback(bytes calldata st) external returns (bytes memory out) {
        require(st.length == 800);
        uint256 counter = uint256(bytes32(st[768:800]));
        uint256 lane4 = uint256(bytes32(st[128:160]));
        uint256 id = counter == 0 ? (lane4 & 0xff) + columns * ((lane4 >> 8) & 0xff) : uint256(bytes32(st[736:768]));
        if (counter == 0) require(lane4 >> 16 == 0x1f && uint256(bytes32(st[640:672])) == 1 << 63);
        // a block past the table would be a block the polynomial does not need
        require(counter < blocks, "stream: block past the table");
        out = new bytes(800);
        address t = table;
        uint256 offset = (id * blocks + counter) * 672;
        assembly ("memory-safe") {
            extcodecopy(t, add(out, 32), offset, 672)
            mstore(add(out, 768), id)
            mstore(add(out, 800), add(counter, 1))
        }
    }
}

contract StreamHost {
    address public f1600Helper;

    constructor(address helper) {
        f1600Helper = helper;
    }
}

/// RejNTTPoly on streams SHAKE128 would practically never produce: candidates equal
/// to q, q - 1 and 2^23 - 1, bit 23 set, rejections around word and block boundaries
/// and in each group of a block, a whole block rejected, 25 words after four blocks, a
/// sixth block for the last coefficient. The thirty streams are the polynomials of an
/// ML-DSA-65 matrix; each round derives them from a given number of blocks and carries
/// the other words in the wire.
contract WireStreamTest is WireFixture {
    function test_crafted_streams() public {
        vm.pauseGasMetering();
        string memory js = vm.readFile("test/KAT/wire/streams.json");
        address data = address(0x57ab1e);
        vm.etch(data, vm.parseJsonBytes(js, ".table"));
        address helper = address(new StreamHelper(data, vm.parseJsonUint(js, ".blocks"), 5));
        ZKNOX_mldsa_wire wire = new ZKNOX_mldsa_wire(address(0), address(new StreamHost(helper)), address(0));
        bytes[] memory keys = vm.parseJsonBytesArray(js, ".keys");
        bytes32[] memory hashes = vm.parseJsonBytes32Array(js, ".hashes");
        assertEq(keys.length, 11);
        for (uint256 i; i < keys.length; ++i) {
            bytes memory pk = wire.expandKey(keys[i]);
            assertEq(pk.length, 38112);
            assertEq(keccak256(pk), hashes[i], vm.parseJsonString(js, string.concat(".names[", vm.toString(i), "]")));
        }
    }
}
