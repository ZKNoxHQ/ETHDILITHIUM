// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {ZKNOX_dilithium} from "../src/ZKNOX_dilithium.sol";
import {F1600Helper} from "./F1600Helper.sol";
import {ISigVerifier} from "InterfaceVerifier/IVerifier.sol";

/// End-to-end check of the ML-DSA-44 JavaScript key helper (issue #41), from
/// test/KAT/mldsa44_vectors.json (written by js/gen_test_vectors44.js):
///   - keys generated and signatures made by noble (post-quantum package), keys
///     expanded to their on-chain blob by the path of js/execute.js
///     (utils_mldsa.js expandPublicKey: A_hat = ExpandA(rho),
///     t1 = NTT(t1 * 2^13), tr = SHAKE256(pk, 64)): deterministic and hedged
///     signatures, with and without context, accepted;
///   - the same keys stored with the raw t1 (as execute.js did before #41),
///     or with only the shift or only the NTT: every signature rejected.
contract Dilithium44VectorsTest is Test {
    ZKNOX_dilithium dilithium;

    function setUp() public {
        dilithium = new ZKNOX_dilithium(F1600Helper.deploy(vm));
    }

    function _json() internal view returns (string memory) {
        return vm.readFile("test/KAT/mldsa44_vectors.json");
    }

    function _field(uint256 i, string memory f) internal pure returns (string memory) {
        return string.concat(".vectors[", vm.toString(i), "].", f);
    }

    function testJsKeyHelperVectors() public {
        string memory json = _json();
        uint256 n = vm.parseJsonUint(json, ".count");
        uint256 valid;
        uint256 rejected;
        for (uint256 i = 0; i < n; i++) {
            string memory name = vm.parseJsonString(json, _field(i, "name"));
            bytes memory blob = vm.parseJsonBytes(json, _field(i, "blob"));
            bytes memory m = vm.parseJsonBytes(json, _field(i, "msg"));
            bytes memory ctx = vm.parseJsonBytes(json, _field(i, "ctx"));
            bytes memory sig = vm.parseJsonBytes(json, _field(i, "sig"));
            bool expected = vm.parseJsonBool(json, _field(i, "valid"));

            bytes memory pk = dilithium.setKey(blob);
            bool got = dilithium.verify(pk, m, sig, ctx);
            if (got != expected) {
                console.log("MISMATCH:", name);
            }
            assertEq(got, expected, name);
            if (expected) valid++;
            else rejected++;
        }
        console.log("vectors:", n, "valid:", valid);
        console.log("rejected as expected:", rejected);
        assertGt(valid, 0);
        assertGt(rejected, 0);
    }

    /// the 32-byte-message interface (ISigVerifier.verify(pk, hash, sig)) with
    /// the key of js/execute.js (seed deadbeef..): accepted with the key built by
    /// the fixed helper, 0xFFFFFFFF with the raw-t1 key it built before #41
    function testInterfaceSelector() public {
        string memory json = _json();
        bytes memory sig = vm.parseJsonBytes(json, ".hash32.sig");
        bytes32 h = vm.parseJsonBytes32(json, ".hash32.hash");

        bytes memory pk = dilithium.setKey(vm.parseJsonBytes(json, ".hash32.blob"));
        assertEq(dilithium.verify(pk, h, sig), ISigVerifier.verify.selector);
        assertEq(dilithium.verify(pk, ~h, sig), bytes4(0xFFFFFFFF));

        bytes memory wrongPk = dilithium.setKey(vm.parseJsonBytes(json, ".hash32.wrongBlob"));
        assertEq(dilithium.verify(wrongPk, h, sig), bytes4(0xFFFFFFFF));
    }
}
