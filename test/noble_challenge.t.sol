// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {F1600Helper} from "./F1600Helper.sol";
import {ZKNOX_dilithium} from "../src/ZKNOX_dilithium.sol";
import {ZKNOX_dilithium65} from "../src/ZKNOX_dilithium65.sol";
import {ZKNOX_dilithium87} from "../src/ZKNOX_dilithium87.sol";
import {HelperCallFailed} from "../src/ZKNOX_shake_fast.sol";

interface IPureVerify {
    function verify(bytes calldata pk, bytes calldata msg_, bytes calldata sig, bytes calldata ctx)
        external
        view
        returns (bool);
}

/// Only the final SHAKE call is mocked, selected by its full Noble preimage.
/// Signatures and intermediate computations are unchanged for every bit.
abstract contract NobleChallenge is Test {
    address helper;
    IPureVerify verifier;
    bytes blob;
    bytes message;
    bytes sig;
    bytes preimage;
    bytes expected;

    function load(string memory path, address target) internal {
        verifier = IPureVerify(target);
        string memory j = vm.readFile(path);
        blob = vm.parseJsonBytes(j, ".blob");
        message = vm.parseJsonBytes(j, ".msg");
        sig = vm.parseJsonBytes(j, ".sig");
        expected = vm.parseJsonBytes(j, ".c2");
        preimage = bytes.concat(vm.parseJsonBytes(j, ".mu"), vm.parseJsonBytes(j, ".w1"));
        assertTrue(verifier.verify(blob, message, sig, ""));
    }

    function test_challengeEveryBit() external {
        bytes memory key = blob;
        bytes memory m = message;
        bytes memory s = sig;
        bytes memory data = preimage;
        uint256 n = expected.length;
        bytes memory out = bytes.concat(expected, new bytes(136 - n));
        for (uint256 i = n; i < 136; ++i) {
            out[i] = 0xff;
        }
        vm.mockCall(helper, data, out);
        assertTrue(verifier.verify(key, m, s, ""));
        for (uint256 i; i < n * 8; ++i) {
            bytes1 flip = bytes1(uint8(1 << (i & 7)));
            out[i >> 3] ^= flip;
            vm.mockCall(helper, data, out);
            assertFalse(verifier.verify(key, m, s, ""));
            out[i >> 3] ^= flip;
        }
        vm.clearMockedCalls();
        assertTrue(verifier.verify(key, m, s, ""));
    }

    function test_challengeReturnLengths() external {
        uint256[5] memory sizes = [uint256(0), expected.length - 1, expected.length, 135, 137];
        for (uint256 i; i < sizes.length; ++i) {
            vm.mockCall(helper, preimage, new bytes(sizes[i]));
            vm.expectRevert(HelperCallFailed.selector);
            verifier.verify(blob, message, sig, "");
        }
        vm.mockCallRevert(helper, preimage, hex"1234");
        vm.expectRevert(HelperCallFailed.selector);
        verifier.verify(blob, message, sig, "");
    }
}

contract NobleChallenge44Test is NobleChallenge {
    function setUp() external {
        helper = F1600Helper.deploy(vm);
        load("test/KAT/noble44.json", address(new ZKNOX_dilithium(helper)));
    }
}

contract NobleChallenge65Test is NobleChallenge {
    function setUp() external {
        helper = F1600Helper.deploy(vm);
        load("test/KAT/noble65.json", address(new ZKNOX_dilithium65(helper)));
    }
}

contract NobleChallenge87Test is NobleChallenge {
    function setUp() external {
        helper = F1600Helper.deploy(vm);
        load("test/KAT/noble87.json", address(new ZKNOX_dilithium87(helper)));
    }
}
