// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test} from "forge-std/Test.sol";
import {F1600Helper} from "./F1600Helper.sol";
import {FUSED44_HASH} from "../src/ZKNOX_fused44.sol";
import {FUSED87_HASH} from "../src/ZKNOX_fused87.sol";
import {MATRIX44_HASH} from "../src/ZKNOX_matrix44.sol";
import {MATRIX87_HASH} from "../src/ZKNOX_matrix87.sol";
import {ZKNOX_dilithium, _matrixCore44, _sampleChallengeInPlace44} from "../src/ZKNOX_dilithium.sol";
import {ZKNOX_dilithium87, _matrixCore87, _sampleChallengeInPlace87} from "../src/ZKNOX_dilithium87.sol";
import {_unpackZRotCalldata44, dilithiumCore2DotCalldata} from "../src/ZKNOX_dilithium_core_dot.sol";
import {_unpackZRotCalldata87, dilithiumCore2DotCalldata87} from "../src/ZKNOX_dilithium87_core_dot.sol";
import {sampleInBallFastTau, HelperCallFailed} from "../src/ZKNOX_shake_fast.sol";

interface IKernelVerifier {
    function verify(bytes calldata pk, bytes calldata m, bytes calldata sig, bytes calldata ctx)
        external
        view
        returns (bool);
}

abstract contract ArithmeticFixture is Test {
    address internal helper;
    address internal forward;
    address internal matrix;
    address internal verifier;

    function _locate(address implementation) internal {
        verifier = implementation;
        matrix = vm.computeCreateAddress(implementation, 1);
        forward = vm.computeCreateAddress(implementation, 2);
    }

    function _checkDeployment(uint256 initLength, bytes32 matrixHash, bytes32 forwardHash) internal view {
        assertLe(initLength + 32, 49152); // Include the encoded helper address.
        assertLe(verifier.code.length, 24576);
        assertEq(matrix.codehash, matrixHash);
        assertEq(forward.codehash, forwardHash);
        assertLe(matrix.code.length, 24576);
        assertLe(forward.code.length, 24576);
    }

    // A zero response and all-zero hints pass the structural checks and
    // reach both kernels. The all-zero challenge fails the final hash.
    // Replace each kernel in turn in the local test VM, first with empty
    // code and then with a successful call returning the wrong length.
    function _checkKernelFailures(uint256 keySize, uint256 sigSize, uint256 prefix, uint256 zSize, bytes memory group)
        internal
    {
        (bytes memory key,) = _inputs(keySize, 0, 0);
        bytes memory sig = new bytes(sigSize);
        for (uint256 i; i < zSize; ++i) {
            sig[prefix + i] = group[i % group.length];
        }
        IKernelVerifier target = IKernelVerifier(verifier);
        assertFalse(target.verify(key, "", sig, ""));
        address[2] memory kernels = [forward, matrix];
        for (uint256 i; i < 2; ++i) {
            address kernel = kernels[i];
            bytes memory saved = kernel.code;
            vm.etch(kernel, "");
            vm.expectRevert(HelperCallFailed.selector);
            target.verify(key, "", sig, "");
            vm.etch(kernel, hex"610c005ff3"); // RETURN(0, 3072) instead of 3080 or 192/128
            vm.expectRevert(HelperCallFailed.selector);
            target.verify(key, "", sig, "");
            // Only the hint and response calls may return the invalid marker 1.
            vm.etch(kernel, hex"60205ff3");
            vm.expectRevert(HelperCallFailed.selector);
            target.verify(key, "", sig, "");
            vm.etch(kernel, hex"60025f5260205ff3");
            vm.expectRevert(HelperCallFailed.selector);
            target.verify(key, "", sig, "");
            vm.etch(kernel, hex"60015f5260205ff3");
            if (i == 0) {
                assertFalse(target.verify(key, "", sig, ""));
                // A failed call carrying the same marker must revert.
                vm.etch(kernel, hex"60015f5260205ffd");
                vm.expectRevert(HelperCallFailed.selector);
                target.verify(key, "", sig, "");
                // Return empty masks for hints, then reject the first response.
                // The two frame lengths are 116 (44) and 115 (87).
                bytes memory hint = sigSize == 2420 ? bytes(hex"74") : bytes(hex"73");
                bytes memory output = sigSize == 2420 ? bytes(hex"0080") : bytes(hex"0100");
                vm.etch(kernel, bytes.concat(hex"3660", hint, hex"14600f5760015f5260205ff35b61", output, hex"5ff3"));
                assertFalse(target.verify(key, "", sig, ""));
                // A 128-byte draw must reject that same marker. Simulate
                // valid mask and 3080-byte response outputs to reach it.
                vm.etch(
                    kernel,
                    bytes.concat(
                        hex"3660", hint, hex"1460135736608014601957610c085ff35b61", output, hex"5ff35b60015f5260205ff3"
                    )
                );
                vm.expectRevert(HelperCallFailed.selector);
                target.verify(key, "", sig, "");
            } else {
                vm.expectRevert(HelperCallFailed.selector);
                target.verify(key, "", sig, "");
            }
            vm.etch(kernel, saved);
        }
    }

    // Fill every coefficient, including high bits of noncanonical uint32
    // values. Keep all polynomial lengths and the last tr length intact.
    function _inputs(uint256 keySize, uint256 zSize, bytes32 seed)
        internal
        pure
        returns (bytes memory key, bytes memory raw)
    {
        key = new bytes(keySize);
        raw = new bytes(zSize);
        assembly ("memory-safe") {
            mstore(0, seed)
            let tr := sub(add(key, keySize), 64)
            for { let p := add(key, 32) } lt(p, tr) { p := add(p, 1056) } {
                mstore(p, 32)
                for { let j := 32 } lt(j, 1056) { j := add(j, 32) } {
                    mstore(32, add(p, j))
                    mstore(add(p, j), keccak256(0, 64))
                }
            }
            mstore(tr, 64)
            for { let j := 0 } lt(j, zSize) { j := add(j, 32) } {
                mstore(32, j)
                mstore(add(add(raw, 32), j), keccak256(0, 64))
            }
        }
    }

    // Confirm the frame allocated by the decoder, poison the slot receiving
    // the challenge and protect the word just beyond the row buffer.
    function _poison(uint256[][] memory z, uint256 slots, bytes32 seed) internal pure returns (uint256 end) {
        assembly ("memory-safe") {
            let splitEnd := add(z, mul(slots, 4128))
            end := add(splitEnd, mul(slots, 1056))
            if iszero(eq(mload(0x40), end)) { revert(0, 0) }
            mstore(end, seed)
            mstore(0x40, add(end, 32))
            for { let p := sub(splitEnd, 4096) } lt(p, splitEnd) { p := add(p, 32) } { mstore(p, not(0)) }
        }
    }

    function _assertOutput(bytes memory actual, bytes memory expected, uint256 end, bytes32 seed) internal pure {
        bytes32 guard;
        assembly ("memory-safe") { guard := mload(end) }
        assertEq(guard, seed);
        // Testing the w1 bytes directly catches errors even for responses
        // that fail the norm check and would never reach the final hash.
        assertEq(actual, expected);
    }
}

contract ArithmeticKernels44Test is ArithmeticFixture {
    function test_selectedHelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65.hex";
        address rotated = address(0x4407);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium latest = new ZKNOX_dilithium(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(2420);
        ZKNOX_dilithium legacy = ZKNOX_dilithium(verifier);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function test_v7HelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65_v7.hex";
        address rotated = address(0x4407);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium latest = new ZKNOX_dilithium(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(2420);
        ZKNOX_dilithium legacy = ZKNOX_dilithium(verifier);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function test_v8HelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65_v8.hex";
        address rotated = address(0x4407);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium latest = new ZKNOX_dilithium(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(2420);
        ZKNOX_dilithium legacy = ZKNOX_dilithium(verifier);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function test_v9HelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65_v9.hex";
        address rotated = address(0x4407);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium latest = new ZKNOX_dilithium(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(2420);
        ZKNOX_dilithium legacy = ZKNOX_dilithium(verifier);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function test_v10HelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65_v10.hex";
        address rotated = address(0x4407);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium latest = new ZKNOX_dilithium(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(2420);
        ZKNOX_dilithium legacy = ZKNOX_dilithium(verifier);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function test_v11HelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65_v11.hex";
        address rotated = address(0x4407);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium latest = new ZKNOX_dilithium(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(2420);
        ZKNOX_dilithium legacy = ZKNOX_dilithium(verifier);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function setUp() public {
        helper = F1600Helper.deploy(vm);
        _locate(address(new ZKNOX_dilithium(helper)));
    }

    function test_kernelDeployment() public view {
        _checkDeployment(type(ZKNOX_dilithium).creationCode.length, MATRIX44_HASH, FUSED44_HASH);
    }

    function compare(bytes calldata key, bytes calldata raw, bytes32 seed, uint256[4] memory masks) external view {
        require(key.length == 21216 && raw.length == 2304);
        bytes memory challenge = abi.encodePacked(seed);
        uint256[] memory c = sampleInBallFastTau(challenge, 39, helper);
        (uint256[][] memory other,) = _unpackZRotCalldata44(raw);
        (uint256[][] memory z,) = _unpackZRotCalldata44(raw);
        uint256 end = _poison(z, 5, seed);
        assertEq(_sampleChallengeInPlace44(z, challenge, helper), c);
        bytes memory expected = dilithiumCore2DotCalldata(key, other, c, masks);
        bytes memory actual = _matrixCore44(key, z, masks, matrix, forward);
        _assertOutput(actual, expected, end, seed);
    }

    function testFuzz_allRows(bytes32 seed, uint256[4] memory masks) public view {
        (bytes memory key, bytes memory raw) = _inputs(21216, 2304, seed);
        this.compare(key, raw, seed, masks);
    }

    function test_failClosedOnBadKernelOutput() public {
        _checkKernelFailures(21216, 2420, 32, 2304, hex"000002000800200080");
    }
}

contract ArithmeticKernels87Test is ArithmeticFixture {
    function test_selectedHelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65.hex";
        address rotated = address(0x8707);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium87 latest = new ZKNOX_dilithium87(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(4627);
        ZKNOX_dilithium87 legacy = ZKNOX_dilithium87(verifier);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function test_v7HelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65_v7.hex";
        address rotated = address(0x8707);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium87 latest = new ZKNOX_dilithium87(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(4627);
        ZKNOX_dilithium87 legacy = ZKNOX_dilithium87(verifier);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function test_v8HelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65_v8.hex";
        address rotated = address(0x8707);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium87 latest = new ZKNOX_dilithium87(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(4627);
        ZKNOX_dilithium87 legacy = ZKNOX_dilithium87(verifier);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function test_v9HelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65_v9.hex";
        address rotated = address(0x8707);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium87 latest = new ZKNOX_dilithium87(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(4627);
        ZKNOX_dilithium87 legacy = ZKNOX_dilithium87(verifier);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function test_v10HelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65_v10.hex";
        address rotated = address(0x8707);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium87 latest = new ZKNOX_dilithium87(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(4627);
        ZKNOX_dilithium87 legacy = ZKNOX_dilithium87(verifier);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function test_v11HelperPinned() public {
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = "test/f1600_65_v11.hex";
        address rotated = address(0x8707);
        vm.etch(rotated, vm.ffi(cmd));
        ZKNOX_dilithium87 latest = new ZKNOX_dilithium87(rotated);
        assertEq(latest.f1600Helper(), rotated);
        // Both SHAKE runtimes are supported at creation. Each verifier
        // rejects switching to the other runtime on either overload.
        bytes memory fastCode = rotated.code;
        vm.etch(rotated, helper.code);
        vm.etch(helper, fastCode);
        bytes memory sig = new bytes(4627);
        ZKNOX_dilithium87 legacy = ZKNOX_dilithium87(verifier);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        latest.verify("", "", sig, "");
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", bytes32(0), sig);
        vm.expectRevert(ZKNOX_dilithium87.BadHelper.selector);
        legacy.verify("", "", sig, "");
    }

    function setUp() public {
        helper = F1600Helper.deploy(vm);
        _locate(address(new ZKNOX_dilithium87(helper)));
    }

    function test_kernelDeployment() public view {
        _checkDeployment(type(ZKNOX_dilithium87).creationCode.length, MATRIX87_HASH, FUSED87_HASH);
    }

    function compare(bytes calldata key, bytes calldata raw, bytes32 seed, uint256[8] memory masks) external view {
        require(key.length == 67680 && raw.length == 4480);
        bytes memory challenge = abi.encodePacked(seed, keccak256(abi.encode(seed)));
        uint256[] memory c = sampleInBallFastTau(challenge, 60, helper);
        (uint256[][] memory other,) = _unpackZRotCalldata87(raw);
        (uint256[][] memory z,) = _unpackZRotCalldata87(raw);
        uint256 end = _poison(z, 8, seed);
        assertEq(_sampleChallengeInPlace87(z, challenge, helper), c);
        bytes memory expected = dilithiumCore2DotCalldata87(key, other, c, masks);
        bytes memory actual = _matrixCore87(key, z, masks, matrix, forward);
        _assertOutput(actual, expected, end, seed);
    }

    function testFuzz_allRows(bytes32 seed, uint256[8] memory masks) public view {
        (bytes memory key, bytes memory raw) = _inputs(67680, 4480, seed);
        this.compare(key, raw, seed, masks);
    }

    function test_failClosedOnBadKernelOutput() public {
        _checkKernelFailures(67680, 4627, 64, 4480, hex"0000080080");
    }
}
