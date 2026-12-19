// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {_checkHintFrame65, _responses65, _deployKernel65} from "../src/ZKNOX_dilithium65.sol";
import {FUSED65_CODE, FUSED65_HASH} from "../src/ZKNOX_fused65.sol";
import {BadLength} from "../src/ZKNOX_dilithium_core_packed.sol";
import {HelperCallFailed} from "../src/ZKNOX_shake_fast.sol";

contract Fused65Test is Test {
    address private forward;

    function setUp() public {
        forward = _deployKernel65(FUSED65_CODE);
    }

    function decode(bytes calldata data, address kernel) external view returns (bool) {
        uint256 zs;
        assembly ("memory-safe") {
            zs := mload(0x40)
            // The sixth slot must still be free for the challenge.
            mstore(0x40, add(zs, 15456))
            mstore(add(zs, 15400), not(0))
        }
        bool accepted = _responses65(data, zs, kernel);
        assembly ("memory-safe") {
            if iszero(eq(mload(add(zs, 15400)), not(0))) { revert(0, 0) }
        }
        return accepted;
    }

    function parseFrame(bytes calldata data, address kernel) external view returns (bool) {
        uint256 dst;
        assembly ("memory-safe") {
            dst := mload(0x40)
            mstore(0x40, add(dst, 192))
        }
        return _checkHintFrame65(data, dst, kernel);
    }

    function test_hintFrameLengthsAndMarker() public {
        bytes memory data = new bytes(93);
        assertTrue(this.parseFrame(data, forward));
        data[92] = 0xff;
        assertFalse(this.parseFrame(data, forward));

        address target = address(0x1234);
        vm.expectRevert(HelperCallFailed.selector);
        this.parseFrame(data, target);
        vm.etch(target, hex"60015f5260205ffd");
        vm.expectRevert(HelperCallFailed.selector);
        this.parseFrame(data, target);
        vm.etch(target, hex"60025f5260205ff3");
        vm.expectRevert(HelperCallFailed.selector);
        this.parseFrame(data, target);
        vm.etch(target, hex"60bf5ff3");
        vm.expectRevert(HelperCallFailed.selector);
        this.parseFrame(data, target);
        vm.etch(target, hex"60c15ff3");
        vm.expectRevert(HelperCallFailed.selector);
        this.parseFrame(data, target);
        vm.etch(target, hex"60c05ffd");
        vm.expectRevert(HelperCallFailed.selector);
        this.parseFrame(data, target);
        vm.etch(target, hex"60015f5260205ff3");
        assertFalse(this.parseFrame(data, target));
    }

    function test_fusedRowsAndLastCoefficient() public view {
        assertEq(forward.codehash, FUSED65_HASH);
        assertLe(forward.code.length, 24576);
        bytes memory data = new bytes(3200);
        // All fields lie strictly inside the norm bound.
        for (uint256 i; i < data.length; ++i) {
            data[i] = 0x55;
        }
        assertTrue(this.decode(data, forward));
        for (uint256 j = 640; j <= data.length; j += 640) {
            data[j - 1] = 0x00;
            data[j - 2] = 0x00;
            data[j - 3] = 0x05;
            assertFalse(this.decode(data, forward));
            data[j - 1] = 0x55;
            data[j - 2] = 0x55;
            data[j - 3] = 0x55;
        }
    }

    function test_fusedRejectsIncorrectLength() public {
        vm.expectRevert(BadLength.selector);
        this.decode(new bytes(3199), forward);
    }

    function test_fusedHelperFailureAndMarker() public {
        bytes memory data = new bytes(3200);
        address target = address(0x1234);
        vm.expectRevert(HelperCallFailed.selector);
        this.decode(data, target);
        vm.etch(target, hex"60015f5260205ffd");
        vm.expectRevert(HelperCallFailed.selector);
        this.decode(data, target);
        vm.etch(target, hex"60025f5260205ff3");
        vm.expectRevert(HelperCallFailed.selector);
        this.decode(data, target);
        // Reject both an off-by-one result and the old 4096-byte format.
        vm.etch(target, hex"610c075ff3");
        vm.expectRevert(HelperCallFailed.selector);
        this.decode(data, target);
        vm.etch(target, hex"6110005ff3");
        vm.expectRevert(HelperCallFailed.selector);
        this.decode(data, target);
        vm.etch(target, hex"60015f5260205ff3");
        assertFalse(this.decode(data, target));
    }
}
