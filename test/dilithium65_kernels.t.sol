// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;
import {Test} from "forge-std/Test.sol";
import {FORWARD65_BOUNDED_CODE} from "../src/ZKNOX_forward65.sol";
import {MATRIX65_HASH} from "../src/ZKNOX_matrix65.sol";
import {_deployKernel65, _matrixCore65, _matrixImage65, _forwardImage65} from "../src/ZKNOX_dilithium65.sol";
import {_unpackZRotCalldata65, _core2InPlace65} from "../src/ZKNOX_dilithium65_core_dot.sol";
import {HelperCallFailed} from "../src/ZKNOX_shake_fast.sol";

contract ArithmeticKernels65Test is Test {
    address private forward;
    address private matrix;

    function setUp() public {
        matrix = _deployKernel65(_matrixImage65());
        forward = _deployKernel65(_forwardImage65());
    }

    function test_kernelDeployment() public view {
        assertEq(matrix.codehash, MATRIX65_HASH);
        assertEq(forward.codehash, keccak256(FORWARD65_BOUNDED_CODE));
        assertLe(matrix.code.length, 24576);
        assertLe(forward.code.length, 24576);
    }

    // Retain every bit of w1 even when z is outside the norm bound.
    // The full verifier rejects these responses before entering the kernels.
    function compare(bytes calldata key, bytes calldata raw, bytes32 seed, uint256[6] memory masks) external view {
        require(key.length == 38112 && raw.length == 3200);
        (uint256[][] memory z,) = _unpackZRotCalldata65(raw);
        uint256 end;
        assembly ("memory-safe") {
            end := add(z, 0x7980)
            if iszero(eq(mload(0x40), end)) { revert(0, 0) }
            mstore(end, seed)
            mstore(0x40, add(end, 32))
        }
        (uint256[][] memory other,) = _unpackZRotCalldata65(raw);
        uint256[] memory challenge = new uint256[](64);
        assembly ("memory-safe") {
            let dst := add(z, 0x58c0)
            mstore(0, seed)
            for { let j := 0 } lt(j, 2048) { j := add(j, 32) } {
                mstore(32, j)
                let w := and(keccak256(0, 64), 0x3fffff00000000003fffff00000000003fffff00000000003fffff)
                mstore(add(dst, j), w)
                mstore(add(add(challenge, 32), j), w)
            }
        }
        bytes memory expected = _core2InPlace65(key, other, challenge, masks);
        bytes memory actual = _matrixCore65(key, z, masks, matrix, forward);
        assertEq(actual, expected);
        bytes32 guard;
        assembly ("memory-safe") { guard := mload(end) }
        assertEq(guard, seed);
    }

    function testFuzz_allSixRows(bytes32 seed, uint256[6] memory masks) public view {
        bytes memory key = new bytes(38112);
        bytes memory raw = new bytes(3200);
        assembly ("memory-safe") {
            mstore(0, seed)
            for { let p := add(key, 32) } lt(p, add(key, 38048)) { p := add(p, 1056) } {
                mstore(p, 32)
                for { let j := 32 } lt(j, 1056) { j := add(j, 32) } {
                    mstore(32, add(p, j))
                    mstore(add(p, j), keccak256(0, 64))
                }
            }
            mstore(add(key, 38048), 64)
            for { let j := 32 } lt(j, 3232) { j := add(j, 32) } {
                mstore(32, j)
                mstore(add(raw, j), keccak256(0, 64))
            }
        }
        this.compare(key, raw, seed, masks);
    }

    function test_rejectWrongMatrixReturnSize() public {
        bytes memory key = new bytes(38112);
        bytes memory raw = new bytes(3200);
        uint256[6] memory masks;
        // A legacy matrix returns 2,048 phase bytes, not a 128-byte row.
        // STATICCALL can succeed while truncating that result to 128 bytes.
        vm.etch(matrix, hex"6108005ff3");
        vm.expectRevert(HelperCallFailed.selector);
        this.compare(key, raw, 0, masks);
        vm.etch(matrix, hex"607f5ff3");
        vm.expectRevert(HelperCallFailed.selector);
        this.compare(key, raw, 0, masks);
    }

    function test_failClosedOnMissingKernel() public {
        bytes memory key = new bytes(38112);
        bytes memory raw = new bytes(3200);
        uint256[6] memory masks;
        address valid = forward;
        forward = address(0);
        vm.expectRevert(HelperCallFailed.selector);
        this.compare(key, raw, 0, masks);
        forward = valid;
        matrix = address(0);
        vm.expectRevert(HelperCallFailed.selector);
        this.compare(key, raw, 0, masks);
    }
}
