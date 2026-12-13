// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {ZKNOX_dilithium} from "../src/ZKNOX_dilithium.sol";
import {ZKNOX_ethdilithium} from "../src/ZKNOX_ethdilithium.sol";
import {ISigVerifier} from "InterfaceVerifier/IVerifier.sol";
import {DeployPKContract} from "../script/Deploy_MLDSAETH_PK.s.sol";
import {Constants} from "./seed.sol";
import {PythonSigner} from "../src/ZKNOX_PythonSigner.sol";

/// The key argument is the 20-byte SSTORE2 pointer returned by setKey. Any other length must be rejected,
/// as ETHFALCON does since its 2026-11-16 audit fixes (L-2). Otherwise `pk || anything` verifies like `pk`,
/// so one key has many distinct key encodings (ERC-7913 identifies a signer by its key bytes).
contract MLDSAPkLengthTest is Test {
    ZKNOX_dilithium dilithium = new ZKNOX_dilithium();

    function testRejectsNonCanonicalKeyLength() public {
        string memory json = vm.readFile("test/KAT/mldsa44_vectors.json");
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

contract ETHDilithiumPkLengthTest is Test {
    ZKNOX_ethdilithium dilithium = new ZKNOX_ethdilithium();
    PythonSigner pythonSigner = new PythonSigner();

    function testRejectsNonCanonicalKeyLength() public {
        DeployPKContract deployPkContract = new DeployPKContract();
        bytes memory pk = abi.encodePacked(deployPkContract.run());
        bytes32 h = 0x1111222233334444111122223333444411112222333344441111222233334444;
        (bytes memory cTilde, bytes memory z, bytes memory hint) =
            pythonSigner.sign("pythonref", vm.toString(h), "ETH", Constants.SEED_POSTQUANTUM_STR);
        bytes memory sig = abi.encodePacked(cTilde, z, hint);

        assertEq(dilithium.verify(pk, h, sig), ISigVerifier.verify.selector); // control: canonical key
        assertEq(dilithium.verify(bytes.concat(pk, hex"00"), h, sig), bytes4(0xFFFFFFFF));
        assertEq(dilithium.verify(bytes.concat(pk, hex"ff"), h, sig), bytes4(0xFFFFFFFF));

        assertTrue(dilithium.verify(pk, abi.encodePacked(h), sig, "")); // control, context path
        vm.expectRevert("invalid public key length");
        dilithium.verify(bytes.concat(pk, hex"00"), abi.encodePacked(h), sig, "");
    }
}
