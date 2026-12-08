// SPDX-License-Identifier: MIT
// Every bit of a valid signature matters: for each parameter set, the NIST KAT
// signature (count 0) with one bit flipped is rejected by the verifier, never
// accepted and never reverted (a flip can only change the hint encoding, the
// norm of z or the commitment, all of which return false). Audit F-10, gap 3.
//
// `make test` flips one bit per eight bytes, the bit index rotating with the
// position, so every bit position and the three fields (c~, z, h) are covered:
// 303 / 414 / 579 verifications. EXHAUSTIVE=1 (`make test_exhaustive`, kat100
// profile for its gas limit) flips all 19,360 / 26,472 / 37,016 bits.
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {ZKNOX_dilithium44} from "../src/dilithium44/ZKNOX_dilithium44.sol";
import {ZKNOX_dilithium65} from "../src/dilithium65/ZKNOX_dilithium65.sol";
import {ZKNOX_dilithium87} from "../src/dilithium87/ZKNOX_dilithium87.sol";
import {F1600Helper} from "./F1600Helper.sol";

interface IVerifyCtx {
    function verify(bytes calldata pk, bytes calldata m, bytes calldata signature, bytes calldata ctx)
        external
        view
        returns (bool);
}

contract SignatureBitsTest is Test {
    IVerifyCtx v44;
    IVerifyCtx v65;
    IVerifyCtx v87;

    function setUp() public {
        address helper = F1600Helper.deploy(vm);
        v44 = IVerifyCtx(address(new ZKNOX_dilithium44(helper)));
        v65 = IVerifyCtx(address(new ZKNOX_dilithium65(helper)));
        v87 = IVerifyCtx(address(new ZKNOX_dilithium87(helper)));
    }

    function _kat(string memory set) internal view returns (bytes memory key, bytes memory m, bytes memory sig) {
        string memory kat = vm.readFile(string.concat("test/KAT/mldsa", set, "_kat0.json"));
        key = vm.parseJsonBytes(kat, ".blob");
        m = vm.parseJsonBytes(kat, ".msg");
        sig = vm.parseJsonBytes(kat, ".sig");
    }

    /// flips are made in place (one allocation for the whole sweep)
    function _sweep(IVerifyCtx verifier, string memory set) internal {
        (bytes memory key, bytes memory m, bytes memory sig) = _kat(set);
        assertTrue(verifier.verify(key, m, sig, ""), "the KAT itself must verify");
        bool all = vm.envOr("EXHAUSTIVE", false);
        uint256 step = all ? 1 : 8;
        uint256 n;
        for (uint256 i = 0; i < sig.length; i += step) {
            for (uint256 b = 0; b < 8; b++) {
                if (!all && b != (i / 8) % 8) continue;
                bytes1 mask = bytes1(uint8(1 << b));
                sig[i] ^= mask;
                bool got = verifier.verify(key, m, sig, "");
                sig[i] ^= mask;
                if (got) {
                    console.log("ACCEPTED with bit", b, "of byte", i);
                }
                assertFalse(got, "a signature with one bit flipped was accepted");
                n++;
            }
        }
        console.log(string.concat("ML-DSA-", set, ": single-bit flips rejected:"), n);
    }

    function test_bits44() public {
        _sweep(v44, "44");
    }

    function test_bits65() public {
        _sweep(v65, "65");
    }

    function test_bits87() public {
        _sweep(v87, "87");
    }
}
