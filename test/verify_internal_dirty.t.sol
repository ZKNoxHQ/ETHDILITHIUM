// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {F1600Helper} from "./F1600Helper.sol";
import {ZKNOX_dilithium} from "../src/ZKNOX_dilithium.sol";
import {ZKNOX_dilithium65} from "../src/ZKNOX_dilithium65.sol";
import {ZKNOX_dilithium87} from "../src/ZKNOX_dilithium87.sol";

interface IDirty {
    function setKey(bytes calldata pubkey) external pure returns (bytes memory);

    function verify(bytes calldata pk, bytes calldata m, bytes calldata sig, bytes calldata ctx)
        external
        view
        returns (bool);

    function dirtyVerify(bytes calldata pk, bytes calldata mPrime, bytes calldata sig, bytes32 junk)
        external
        view
        returns (bool first, bool second);
}

/// Fill the memory above the free pointer, then run verifyInternal twice in
/// the same frame: the verifier stages through unallocated memory and must
/// not rely on it being zero, nor on the state left by a first verification.
function _dirty(bytes32 junk) pure {
    assembly ("memory-safe") {
        let p := mload(0x40)
        for { let e := add(p, 0x20000) } lt(p, e) { p := add(p, 32) } { mstore(p, junk) }
    }
}

contract Internal44 is ZKNOX_dilithium {
    constructor(address h) ZKNOX_dilithium(h) {}

    function dirtyVerify(bytes calldata pk, bytes calldata mPrime, bytes calldata sig, bytes32 junk)
        external
        view
        returns (bool first, bool second)
    {
        _dirty(junk);
        first = verifyInternal(pk, mPrime, sig);
        second = verifyInternal(pk, mPrime, sig);
    }
}

contract Internal65 is ZKNOX_dilithium65 {
    constructor(address h) ZKNOX_dilithium65(h) {}

    function dirtyVerify(bytes calldata pk, bytes calldata mPrime, bytes calldata sig, bytes32 junk)
        external
        view
        returns (bool first, bool second)
    {
        _dirty(junk);
        first = verifyInternal(pk, mPrime, sig);
        second = verifyInternal(pk, mPrime, sig);
    }
}

contract Internal87 is ZKNOX_dilithium87 {
    constructor(address h) ZKNOX_dilithium87(h) {}

    function dirtyVerify(bytes calldata pk, bytes calldata mPrime, bytes calldata sig, bytes32 junk)
        external
        view
        returns (bool first, bool second)
    {
        _dirty(junk);
        first = verifyInternal(pk, mPrime, sig);
        second = verifyInternal(pk, mPrime, sig);
    }
}

/// The end-to-end oracle vectors through verifyInternal, the entry point kept
/// for inheriting contracts, in dirty memory with two junk patterns.
abstract contract VerifyInternalDirty is Test {
    uint256 internal immutable LEVEL;
    IDirty internal verifier;

    constructor(uint256 level) {
        LEVEL = level;
    }

    function setUp() public {
        address h = F1600Helper.deploy(vm);
        if (LEVEL == 44) verifier = IDirty(address(new Internal44(h)));
        else if (LEVEL == 65) verifier = IDirty(address(new Internal65(h)));
        else verifier = IDirty(address(new Internal87(h)));
    }

    function _field(uint256 v, uint256 lo, uint256 bits) internal pure returns (uint256) {
        return (v >> lo) & ((1 << bits) - 1);
    }

    function test_verifyInternalInDirtyMemory() public {
        vm.pauseGasMetering();
        string memory js = vm.readFile(string.concat("test/KAT/oracle/e2e", vm.toString(LEVEL), ".json"));
        bytes memory pk = verifier.setKey(vm.parseJsonBytes(js, ".blob"));
        uint256 n = vm.parseJsonUint(js, ".sigLen");
        bytes memory sigs = vm.parseJsonBytes(js, ".sigs");
        bytes[] memory msgs = vm.parseJsonBytesArray(js, ".msgs");
        bytes[] memory ctxs = vm.parseJsonBytesArray(js, ".ctxs");
        uint256[] memory variants = vm.parseJsonUintArray(js, ".variants");
        uint256 bad;
        uint256 accepted;
        for (uint256 i; i < variants.length; ++i) {
            uint256 v = variants[i];
            uint256 s = _field(v, 0, 16);
            bytes memory sig = new bytes(n);
            for (uint256 b; b < n; ++b) {
                sig[b] = sigs[n * s + b];
            }
            if (_field(v, 16, 16) != 0xffff) sig[_field(v, 16, 16)] = bytes1(uint8(_field(v, 32, 8)));
            if (_field(v, 40, 16) != 0xffff) sig[_field(v, 40, 16)] = bytes1(uint8(_field(v, 56, 8)));
            bytes memory m = bytes.concat(msgs[s]);
            if (_field(v, 64, 16) != 0xffff) {
                m[_field(v, 64, 16)] = bytes1(uint8(m[_field(v, 64, 16)]) ^ uint8(_field(v, 80, 8)));
            }
            bytes memory ctx = ctxs[s];
            if (_field(v, 88, 8) == 1 && ctx.length < 255) ctx = bytes.concat(ctx, bytes1(0));
            bool expect = _field(v, 96, 8) == 1;
            // A rejected header makes the external entry revert before any check.
            bool external_ = verifier.verify(pk, m, sig, ctx);
            bytes memory mPrime = bytes.concat(bytes1(0), bytes1(uint8(ctx.length)), ctx, m);
            for (uint256 j; j < 2; ++j) {
                bytes32 junk = j == 0 ? bytes32(type(uint256).max) : keccak256(abi.encode(LEVEL, i));
                (bool first, bool second) = verifier.dirtyVerify(pk, mPrime, sig, junk);
                if (first != expect || second != expect || external_ != expect) bad++;
            }
            if (expect) accepted++;
        }
        console.log("variants", variants.length, "accepted", accepted);
        console.log("disagreements", bad);
        assertEq(bad, 0);
    }
}

contract VerifyInternalDirty44Test is VerifyInternalDirty(44) {}

contract VerifyInternalDirty65Test is VerifyInternalDirty(65) {}

contract VerifyInternalDirty87Test is VerifyInternalDirty(87) {}
