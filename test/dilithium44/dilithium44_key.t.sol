// SPDX-License-Identifier: MIT
// ML-DSA-44 with the expanded public key in the calldata: the key bytes, what
// the verifier refuses, and what a verification transaction costs (the form
// of test/dilithium65/dilithium65_key.t.sol, DECISIONS.md ADR-010).
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {ZKNOX_dilithium44} from "../../src/dilithium44/ZKNOX_dilithium44.sol";
import {
    readPubKeyCalldata,
    checkPubKeyCalldata,
    checkKeyFieldsCalldata,
    encodePubKeyFlat,
    BadPubKeyBlob,
    BadKeyField,
    POLY_BYTES,
    KEY_POLYS,
    KEY_BYTES
} from "../../src/dilithium44/ZKNOX_dilithium44_core_packed.sol";
import {PubKey, q} from "../../src/ZKNOX_dilithium_utils.sol";
import {ISigVerifier} from "InterfaceVerifier/IVerifier.sol";
import {F1600Helper} from "../F1600Helper.sol";

/// same signature as the verifier, does nothing: subtracting a call to it
/// removes the caller-side cost of building the 21,216-byte argument, which a
/// transaction pays as calldata and not as execution
contract NullSink {
    function verify(bytes calldata, bytes calldata, bytes calldata, bytes calldata) external pure returns (bool) {
        return true;
    }
}

/// external wrappers so that the calldata readers see calldata and vm.expectRevert observes their reverts
contract PkReader {
    function read(bytes calldata key) external pure returns (PubKey memory) {
        return readPubKeyCalldata(key);
    }

    function check(bytes calldata key) external pure returns (bool) {
        return checkPubKeyCalldata(key);
    }

    function fields(bytes calldata key) external pure returns (bool) {
        return checkKeyFieldsCalldata(key, KEY_POLYS);
    }
}

contract Dilithium44KeyTest is Test {
    uint256 constant TX_BASE = 21000;
    uint256 constant CALLDATA_NONZERO = 16;
    uint256 constant CALLDATA_ZERO = 4;

    ZKNOX_dilithium44 verifier;

    function setUp() public {
        verifier = new ZKNOX_dilithium44(F1600Helper.deploy(vm));
    }

    /// count 0 of PQCsignKAT_Dilithium2.rsp (33-byte message, empty context),
    /// its public key expanded to the calldata form by js/mldsa44.js
    function _kat() internal view returns (bytes memory key, bytes memory m, bytes memory sig) {
        string memory kat = vm.readFile("test/KAT/mldsa44_kat0.json");
        key = vm.parseJsonBytes(kat, ".blob");
        m = vm.parseJsonBytes(kat, ".msg");
        sig = vm.parseJsonBytes(kat, ".sig");
    }

    /// the constants used as assembly literals agree, and the encoder's key matches them
    function test_keyShapeConstants() public view {
        assertEq(KEY_BYTES, KEY_POLYS * POLY_BYTES + 96);
        assertEq(KEY_POLYS, 16 + 4);
        (bytes memory key,,) = _kat();
        assertEq(key.length, KEY_BYTES);
    }

    /// the flat key decodes to its 16 + 4 polynomials and tr at their offsets,
    /// and the Solidity encoder is the inverse of the reader
    function test_flatKeyRoundTrip() public {
        (bytes memory key,,) = _kat();
        PkReader reader = new PkReader();
        PubKey memory a = reader.read(key);
        assertEq(a.aHat.length, 4);
        assertEq(a.t1.length, 4);
        assertEq(keccak256(a.tr), keccak256(vm.parseJsonBytes(vm.readFile("test/KAT/mldsa44_kat0.json"), ".tr")));
        for (uint256 f = 0; f < KEY_POLYS; f++) {
            uint256[] memory poly = f < 16 ? a.aHat[f / 4][f % 4] : a.t1[f - 16];
            assertEq(poly.length, 32);
            bytes32 expected;
            assembly ("memory-safe") {
                expected := keccak256(add(add(key, 64), mul(f, POLY_BYTES)), 1024)
            }
            assertEq(keccak256(abi.encodePacked(poly)), expected);
        }
        assertEq(keccak256(encodePubKeyFlat(a.aHat, a.tr, a.t1)), keccak256(key));
        assertTrue(reader.check(key));
    }

    /// setKey hands the key back unchanged and writes nothing
    function test_setKeyIsIdentity() public {
        (bytes memory key, bytes memory m, bytes memory sig) = _kat();
        uint256 g = gasleft();
        bytes memory pk = verifier.setKey(key);
        console.log("setKey gas (shape and field checks, caller side included)", g - gasleft());
        assertEq(keccak256(pk), keccak256(key));
        assertTrue(verifier.verify(pk, m, sig, ""));

        vm.expectRevert(ZKNOX_dilithium44.BadKeyLength.selector);
        verifier.setKey(new bytes(KEY_BYTES - 1));
        vm.expectRevert(ZKNOX_dilithium44.BadKeyLength.selector);
        verifier.setKey(new bytes(KEY_BYTES + 1));
    }

    /// field f of word w of polynomial p (bits [32f, 32f + 32) of the word)
    function _setField(bytes memory key, uint256 p, uint256 w, uint256 f, uint256 value) internal pure {
        uint256 at = p * POLY_BYTES + 32 + 32 * w;
        assembly ("memory-safe") {
            let ptr := add(add(key, 32), at)
            let shift := mul(32, f)
            mstore(ptr, or(and(mload(ptr), not(shl(shift, 0xffffffff))), shl(shift, value)))
        }
    }

    /// q added to all 256 coefficients of polynomial p (fields < q: no field carries)
    function _addQToPoly(bytes memory key, uint256 p) internal pure {
        uint256 q8 = 0x007fe001007fe001007fe001007fe001007fe001007fe001007fe001007fe001;
        uint256 at = p * POLY_BYTES + 32;
        assembly ("memory-safe") {
            let ptr := add(add(key, 32), at)
            for { let e := add(ptr, 1024) } lt(ptr, e) { ptr := add(ptr, 32) } { mstore(ptr, add(mload(ptr), q8)) }
        }
    }

    /// setKey refuses what verify refuses (the shape) and what verify does not
    /// check (a field >= q), so that what it returns has one encoding (audit
    /// F-02, F-03); the bytes32 entry answers 0xFFFFFFFF on a key of the wrong
    /// shape where the context entry reverts (F-05)
    function test_setKeyValidates() public {
        (bytes memory key, bytes memory m, bytes memory sig) = _kat();
        PkReader reader = new PkReader();
        // all-zero bytes of the right length: accepted before, refused now
        vm.expectRevert(BadPubKeyBlob.selector);
        verifier.setKey(new bytes(KEY_BYTES));
        // each of the 21 length words: setKey and both verify entries agree
        for (uint256 f = 0; f <= KEY_POLYS; f++) {
            bytes memory bad = bytes.concat(key);
            bad[f * POLY_BYTES + 31] ^= 0x01;
            vm.expectRevert(BadPubKeyBlob.selector);
            verifier.setKey(bad);
            vm.expectRevert(BadPubKeyBlob.selector);
            verifier.verify(bad, m, sig, "");
            assertEq(verifier.verify(bad, bytes32(0), sig), bytes4(0xFFFFFFFF));
        }
        assertEq(verifier.verify(new bytes(KEY_BYTES - 32), bytes32(0), sig), bytes4(0xFFFFFFFF));
        // fields: q - 1 passes, q and 2^32 - 1 do not, in the first and last
        // polynomials of A and of t1, an even and an odd field
        uint256[4] memory polys = [uint256(0), 15, 16, KEY_POLYS - 1];
        for (uint256 i = 0; i < 4; i++) {
            for (uint256 f = 0; f < 8; f += 7) {
                uint256 w = (7 * i + f) % 32;
                bytes memory k = bytes.concat(key);
                _setField(k, polys[i], w, f, q - 1);
                assertEq(keccak256(verifier.setKey(k)), keccak256(k));
                assertTrue(reader.fields(k));
                _setField(k, polys[i], w, f, q);
                assertFalse(reader.fields(k));
                vm.expectRevert(BadKeyField.selector);
                verifier.setKey(k);
                _setField(k, polys[i], w, f, 0xffffffff);
                vm.expectRevert(BadKeyField.selector);
                verifier.setKey(k);
            }
        }
    }

    /// the same key under another byte string (audit F-02): q added to every
    /// coefficient of the first column of A stays inside the lane bounds of the
    /// matvec, so verify gives the same verdicts as for the honest key while
    /// keccak256 differs; setKey refuses it, which is why a caller identifies a
    /// key by the keccak256 of what setKey returned
    function test_twinBlob() public {
        (bytes memory key, bytes memory m, bytes memory sig) = _kat();
        bytes memory twin = bytes.concat(key);
        for (uint256 i = 0; i < 4; i++) {
            _addQToPoly(twin, 4 * i); // A[i][0]
        }
        assertTrue(keccak256(twin) != keccak256(key));
        assertTrue(verifier.verify(twin, m, sig, ""));
        bytes memory bad = bytes.concat(sig);
        bad[1000] ^= 0x01;
        assertFalse(verifier.verify(twin, m, bad, ""));
        vm.expectRevert(BadKeyField.selector);
        verifier.setKey(twin);
    }

    /// the NIST KAT on the context entry, and the ISigVerifier entry on the
    /// hash32 vector (a signature of a 32-byte hash by the same key)
    function test_katAndInterface() public {
        (bytes memory key, bytes memory m, bytes memory sig) = _kat();
        assertTrue(verifier.verify(key, m, sig, ""));

        string memory v = vm.readFile("test/KAT/mldsa44_vectors.json");
        bytes32 h = vm.parseJsonBytes32(v, ".hash32.hash");
        bytes memory hashSig = vm.parseJsonBytes(v, ".hash32.sig");
        assertEq(verifier.verify(key, h, hashSig), ISigVerifier.verify.selector);
        assertEq(verifier.verify(key, ~h, hashSig), bytes4(0xFFFFFFFF));
        // a signature of the wrong length is refused by the interface entry, reverted by the other
        bytes memory short = new bytes(2419);
        assertEq(verifier.verify(key, h, short), bytes4(0xFFFFFFFF));
        vm.expectRevert(ZKNOX_dilithium44.InvalidSignatureLength.selector);
        verifier.verify(key, m, short, "");
    }

    /// corrupted signature, message and context rejected
    function test_rejects() public {
        (bytes memory key, bytes memory m, bytes memory sig) = _kat();
        uint256[3] memory positions = [uint256(5), 1000, 2400]; // c~, z, h
        for (uint256 i = 0; i < 3; i++) {
            bytes memory bad = bytes.concat(sig);
            bad[positions[i]] ^= 0x01;
            assertFalse(verifier.verify(key, m, bad, ""));
        }
        bytes memory badMsg = bytes.concat(m);
        badMsg[0] ^= 0x01;
        assertFalse(verifier.verify(key, badMsg, sig, ""));
        // the signature was made with an empty context
        assertFalse(verifier.verify(key, m, sig, hex"00"));
        vm.expectRevert(ZKNOX_dilithium44.ContextTooLong.selector);
        verifier.verify(key, m, sig, new bytes(256));
    }

    /// a key of the wrong shape reverts, a well-formed but corrupted one does not verify
    function test_badKeys() public {
        (bytes memory key, bytes memory m, bytes memory sig) = _kat();

        vm.expectRevert(BadPubKeyBlob.selector);
        verifier.verify(new bytes(KEY_BYTES - 32), m, sig, "");
        vm.expectRevert(BadPubKeyBlob.selector);
        verifier.verify("", m, sig, "");

        // a length word that is not 32 (polynomial 7) or not 64 (tr)
        PkReader reader = new PkReader();
        bytes memory bad = bytes.concat(key);
        bad[7 * POLY_BYTES + 31] = 0x21;
        vm.expectRevert(BadPubKeyBlob.selector);
        verifier.verify(bad, m, sig, "");
        assertFalse(reader.check(bad));
        vm.expectRevert(BadPubKeyBlob.selector);
        reader.read(bad);
        bad = bytes.concat(key);
        bad[KEY_POLYS * POLY_BYTES + 31] = 0x41;
        vm.expectRevert(BadPubKeyBlob.selector);
        verifier.verify(bad, m, sig, "");

        // a coefficient of A, of t1, a byte of tr
        uint256[3] memory positions = [uint256(5000), 16 * POLY_BYTES + 100, KEY_BYTES - 10];
        for (uint256 i = 0; i < 3; i++) {
            bad = bytes.concat(key);
            bad[positions[i]] ^= 0x01;
            assertFalse(verifier.verify(bad, m, sig, ""));
        }
    }

    /// what a verification transaction costs, and what the key weighs in it
    function test_gasPerVerification() public {
        (bytes memory key, bytes memory m, bytes memory sig) = _kat();
        NullSink sink = new NullSink();

        uint256 g = gasleft();
        verifier.verify(key, m, sig, "");
        uint256 raw = g - gasleft();
        g = gasleft();
        sink.verify(key, m, sig, "");
        uint256 execution = raw - (g - gasleft());

        bytes memory cd = abi.encode(key, m, sig, bytes(""));
        uint256 zeros;
        for (uint256 i = 0; i < cd.length; i++) {
            if (cd[i] == 0) zeros++;
        }
        uint256 nonZero = cd.length - zeros;
        uint256 calldataGas = 4 * CALLDATA_NONZERO + nonZero * CALLDATA_NONZERO + zeros * CALLDATA_ZERO;
        uint256 total = TX_BASE + calldataGas + execution;

        // EIP-7623: a token is a zero byte or a quarter of a non-zero one, floor 10 gas each
        uint256 tokens = zeros + 4 * nonZero;
        uint256 floorTotal = TX_BASE + 10 * tokens;

        console.log("calldata bytes", cd.length, "of which zero", zeros);
        console.log("calldata gas", calldataGas, "execution", execution);
        console.log("transaction total", total);
        console.log("EIP-7623 floor", floorTotal);

        assertGt(total, floorTotal, "the EIP-7623 floor must stay below the standard cost");
        assertLt(total, 2_000_000);
    }
}
