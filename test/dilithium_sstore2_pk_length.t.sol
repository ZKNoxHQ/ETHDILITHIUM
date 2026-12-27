// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {ZKNOX_dilithium_sstore2} from "../src/legacy/ZKNOX_dilithium_sstore2.sol";
import {ISigVerifier} from "InterfaceVerifier/IVerifier.sol";

/// The key argument is the 20-byte SSTORE2 pointer returned by setKey. Any other length must be rejected,
/// as ETHFALCON does since its 2026-11-16 audit fixes (L-2). Otherwise `pk || anything` verifies like `pk`,
/// so one key has many distinct key encodings (ERC-7913 identifies a signer by its key bytes).
/// The same check for ZKNOX_ethdilithium is in test/ethdilithium_pk_length.t.sol.
contract MLDSAPkLengthTest is Test {
    ZKNOX_dilithium_sstore2 dilithium = new ZKNOX_dilithium_sstore2();

    function testRejectsNonCanonicalKeyLength() public {
        string memory json = vm.readFile("test/KAT/mldsa44_sstore2_vectors.json");
        bytes memory sig = vm.parseJsonBytes(json, ".hash32.sig");
        bytes32 h = vm.parseJsonBytes32(json, ".hash32.hash");
        bytes memory pk = dilithium.setKey(vm.parseJsonBytes(json, ".hash32.blob"));
        assertEq(dilithium.verify(pk, h, sig), ISigVerifier.verify.selector); // control: canonical key
        assertEq(dilithium.verify(bytes.concat(pk, hex"00"), h, sig), bytes4(0xFFFFFFFF));
        assertEq(dilithium.verify(bytes.concat(pk, hex"ff"), h, sig), bytes4(0xFFFFFFFF));
        assertEq(dilithium.verify(bytes.concat(pk, hex"deadbeef"), h, sig), bytes4(0xFFFFFFFF));

        assertTrue(dilithium.verify(pk, abi.encodePacked(h), sig, "")); // control, context path
        vm.expectRevert("invalid public key length");
        dilithium.verify(bytes.concat(pk, hex"00"), abi.encodePacked(h), sig, "");
    }
}
