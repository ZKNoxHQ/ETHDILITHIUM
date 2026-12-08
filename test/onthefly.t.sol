// SPDX-License-Identifier: MIT
// On-the-fly vectors: for each parameter set, fresh key pairs and hedged
// signatures made by @noble/post-quantum at test time (js/onthefly.js through
// vm.ffi), verified by the Solidity verifiers. Every run uses new keys, new
// messages and new signing randomness, so these tests add coverage the frozen
// NIST vectors do not have.
//
// They need node and the packages of js/ (`make install`), so they are opt-in:
// skipped unless ONTHEFLY=1 (`make test_onthefly`, part of `make test`).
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

contract OnTheFlyTest is Test {
    /// fresh vectors per parameter set and per run
    uint256 constant ROUNDS = 3;

    IVerifyCtx v44;
    IVerifyCtx v65;
    IVerifyCtx v87;

    function setUp() public {
        address helper = F1600Helper.deploy(vm);
        v44 = IVerifyCtx(address(new ZKNOX_dilithium44(helper)));
        v65 = IVerifyCtx(address(new ZKNOX_dilithium65(helper)));
        v87 = IVerifyCtx(address(new ZKNOX_dilithium87(helper)));
    }

    /// node js/onthefly.js <set> --ctx <ctx>: a random seed, a random message, the given context
    function _fresh(string memory set, bytes memory ctx)
        internal
        returns (bytes memory key, bytes memory m, bytes memory sig)
    {
        string[] memory cmds = new string[](5);
        cmds[0] = "node";
        cmds[1] = "js/onthefly.js";
        cmds[2] = set;
        cmds[3] = "--ctx";
        cmds[4] = vm.toString(ctx);
        bytes memory gotCtx;
        (key, m, gotCtx, sig) = abi.decode(vm.ffi(cmds), (bytes, bytes, bytes, bytes));
        assertEq(keccak256(gotCtx), keccak256(ctx));
    }

    function _run(IVerifyCtx verifier, string memory set, uint256 keyBytes, uint256 sigBytes) internal {
        if (!vm.envOr("ONTHEFLY", false)) {
            vm.skip(true);
            return;
        }
        for (uint256 r = 0; r < ROUNDS; r++) {
            // round 0: empty context; then contexts of 5 and 255 bytes
            bytes memory ctx = r == 0 ? bytes("") : (r == 1 ? bytes("ZKNOX") : new bytes(255));
            (bytes memory key, bytes memory m, bytes memory sig) = _fresh(set, ctx);
            assertEq(key.length, keyBytes);
            assertEq(sig.length, sigBytes);

            assertTrue(verifier.verify(key, m, sig, ctx), "fresh noble signature rejected");

            // the same signature on another message, with another context, and with one bit flipped
            bytes memory other = bytes.concat(m, hex"00");
            assertFalse(verifier.verify(key, other, sig, ctx));
            assertFalse(verifier.verify(key, m, sig, ctx.length == 255 ? bytes("") : bytes.concat(ctx, hex"01")));
            bytes memory bad = bytes.concat(sig);
            bad[sigBytes / 2] ^= 0x10;
            assertFalse(verifier.verify(key, m, bad, ctx));
        }
        console.log(string.concat("ML-DSA-", set, ": fresh noble keys and signatures verified:"), ROUNDS);
    }

    function test_onTheFly44() public {
        _run(v44, "44", 21216, 2420);
    }

    function test_onTheFly65() public {
        _run(v65, "65", 38112, 3309);
    }

    function test_onTheFly87() public {
        _run(v87, "87", 67680, 4627);
    }
}
