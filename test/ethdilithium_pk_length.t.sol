// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {ZKNOX_ethdilithium} from "../src/ZKNOX_ethdilithium.sol";
import {BadPubKeyBlob} from "../src/ZKNOX_dilithium_core_packed.sol";
import {ISigVerifier} from "InterfaceVerifier/IVerifier.sol";
import {DeployPKContract} from "../script/Deploy_MLDSAETH_PK.s.sol";
import {Constants} from "./seed.sol";
import {PythonSigner} from "../src/ZKNOX_PythonSigner.sol";

/// The key argument of ZKNOX_ethdilithium is the 20-byte SSTORE2 pointer
/// returned by setKey. Any other length is rejected (BadPubKeyBlob on both
/// entries, as for a malformed key on the NIST verifiers of this branch);
/// otherwise pk || anything verifies like pk, so one key has many encodings
/// (ERC-7913 identifies a signer by its key bytes). Same fix as main #46.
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

        // control: the canonical key, both entries
        assertEq(dilithium.verify(pk, h, sig), ISigVerifier.verify.selector);
        assertTrue(dilithium.verify(pk, abi.encodePacked(h), sig, ""));

        bytes[4] memory bad = [
            bytes.concat(pk, hex"00"),
            bytes.concat(pk, hex"ff"),
            bytes.concat(pk, hex"deadbeef"),
            abi.encode(address(bytes20(pk)))
        ];
        for (uint256 i = 0; i < bad.length; i++) {
            vm.expectRevert(BadPubKeyBlob.selector);
            dilithium.verify(bad[i], h, sig);
            vm.expectRevert(BadPubKeyBlob.selector);
            dilithium.verify(bad[i], abi.encodePacked(h), sig, "");
        }
        // shorter than a pointer, as before
        bytes memory short = new bytes(19);
        vm.expectRevert(BadPubKeyBlob.selector);
        dilithium.verify(short, h, sig);
    }
}
