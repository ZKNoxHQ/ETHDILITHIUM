// SPDX-License-Identifier: MIT
// The compact sponge of the ML-DSA-44 verifier (src/ZKNOX_shake_compact.sol)
// against the unrolled one it replaces on the rare paths (shake256Fast) and
// against the reference SHAKE256; SampleInBall on its second-block path, which
// no real c~ reaches in a test (probability 2^-40), through a helper that
// hands back a first block of rejected bytes.
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {F1600Helper} from "./F1600Helper.sol";
import {shake256Fast, shake256Any, sampleInBallFast, sampleInBallFastTau} from "../src/ZKNOX_shake_fast.sol";
import {
    _shake256Prefix64Compact,
    shake256Compact,
    shake256AnyCompact,
    sampleInBallCompact,
    sampleInBallCompactTau
} from "../src/ZKNOX_shake_compact.sol";
import {CtxShake, shakeUpdate, shakeDigest} from "../src/ZKNOX_shake.sol";
import {q} from "../src/ZKNOX_dilithium_utils.sol";

/// forwards the raw permutations (800 bytes) to the real helper and answers
/// every batched call with a fixed 136-byte block
contract StubbornHelper {
    address immutable real;
    bytes32 immutable head;

    constructor(address real_, bytes32 head_) {
        real = real_;
        head = head_;
    }

    fallback() external {
        if (msg.data.length == 800) {
            (bool ok, bytes memory ret) = real.staticcall(msg.data);
            require(ok);
            assembly {
                return(add(ret, 32), mload(ret))
            }
        }
        // the first 32 bytes as given (8 sign bytes, then draws), the rest 0xff: rejected for every i < 255
        bytes memory blk = new bytes(136);
        bytes32 h = head;
        assembly {
            mstore(add(blk, 32), h)
            mstore(add(blk, 64), not(0))
            mstore(add(blk, 96), not(0))
            mstore(add(blk, 128), not(0))
            mstore(add(blk, 136), not(0))
            return(add(blk, 32), 136)
        }
    }
}

contract ShakeCompactTest is Test {
    address helper;

    function setUp() public {
        helper = F1600Helper.deploy(vm);
    }

    function _ref(bytes memory input, uint256 outLen) internal pure returns (bytes memory) {
        CtxShake memory ctx;
        ctx = shakeUpdate(ctx, input);
        return shakeDigest(ctx, outLen);
    }

    function _msg(uint256 len) internal pure returns (bytes memory m) {
        m = new bytes(len);
        for (uint256 i = 0; i < len; i++) {
            m[i] = bytes1(uint8(i * 31 + len));
        }
    }

    /// every input length around the block boundaries, one-block and several-block outputs
    function test_shake256Compact_matches_fast_and_reference() public view {
        uint256[12] memory lens = [uint256(0), 1, 97, 135, 136, 137, 271, 272, 273, 800, 832, 1088];
        uint256[5] memory outs = [uint256(32), 64, 136, 137, 300];
        for (uint256 a = 0; a < lens.length; a++) {
            bytes memory m = _msg(lens[a]);
            for (uint256 b = 0; b < outs.length; b++) {
                bytes32 h = keccak256(shake256Compact(m, outs[b], helper));
                assertEq(h, keccak256(shake256Fast(m, outs[b], helper)));
                if (b < 2) assertEq(h, keccak256(_ref(m, outs[b])));
            }
        }
    }

    /// Short final blocks stop after the group containing 0x1f. Check each
    /// threshold with both zero and nonzero prior sponge state.
    function test_shake256Compact_groupBoundaries() public view {
        for (uint256 prior = 0; prior <= 136; prior += 136) {
            for (uint256 boundary = 32; boundary <= 128; boundary += 32) {
                for (uint256 len = prior + boundary - 1; len <= prior + boundary + 1; ++len) {
                    bytes memory m = _msg(len);
                    bytes32 original = keccak256(m);
                    assertEq(keccak256(shake256Compact(m, 136, helper)), keccak256(_ref(m, 136)));
                    assertEq(keccak256(m), original);
                }
            }
        }
    }

    /// the output buffer is exactly the squeezed blocks: nothing written past it
    function test_shake256Compact_no_overrun() public view {
        bytes memory m = _msg(98);
        bytes memory out = shake256Compact(m, 136, helper);
        bytes32 guard;
        assembly ("memory-safe") {
            // the word right after the 136 bytes of output, inside the padded allocation or the next one
            guard := mload(add(add(out, 32), 136))
        }
        bytes memory out2 = shake256Fast(m, 136, helper);
        bytes32 guard2;
        assembly ("memory-safe") {
            guard2 := mload(add(add(out2, 32), 136))
        }
        assertEq(keccak256(out), keccak256(out2));
        // both leave the same bytes after the block (the tail of the last lane is not spilled)
        assertEq(uint256(guard) >> 192, uint256(guard2) >> 192);
    }

    function testFuzz_shake256AnyCompact(bytes memory m, uint8 outSel) public view {
        uint256 outLen = outSel % 2 == 0 ? 32 : 64;
        assertEq(keccak256(shake256AnyCompact(m, outLen, helper)), keccak256(shake256Any(m, outLen, helper)));
    }

    /// the one length the batched entry point cannot take
    function test_shake256AnyCompact_800() public view {
        bytes memory m = _msg(800);
        assertEq(keccak256(shake256AnyCompact(m, 64, helper)), keccak256(_ref(m, 64)));
        assertEq(keccak256(shake256AnyCompact(m, 32, helper)), keccak256(shake256Any(m, 32, helper)));
    }

    /// Reused memory may be dirty, including after the last partial lane.
    function test_shake256CompactDirtyPadding() public view {
        for (uint256 len; len < 136; ++len) {
            bytes memory m = len % 2 == 0 ? new bytes(len) : _msg(len);
            bytes32 expected = keccak256(shake256Fast(m, 136, helper));
            assembly ("memory-safe") {
                let start := mload(0x40)
                for { let p := start } lt(p, add(start, 0x1000)) { p := add(p, 32) } { mstore(p, not(0)) }
            }
            assertEq(keccak256(shake256Compact(m, 136, helper)), expected);
        }
    }

    /// The special 800-byte transcript path must leave adjacent w1 bytes intact.
    function test_shake256Prefix64Compact_800() public view {
        bytes memory m = _msg(800);
        bytes32 original = keccak256(m);
        bytes32[4] memory words;
        words[0] = original;
        words[3] = ~original;
        uint256 dst;
        assembly ("memory-safe") { dst := add(words, 32) }
        _shake256Prefix64Compact(m, helper, dst);
        assertEq(words[0], original);
        assertEq(words[3], ~original);
        assertEq(keccak256(m), original);
        assertEq(abi.encodePacked(words[1], words[2]), _ref(m, 64));
    }

    function testFuzz_sampleInBallCompact(bytes32 seed) public view {
        bytes memory cTilde = abi.encodePacked(seed);
        uint256[] memory a = sampleInBallCompact(cTilde, helper);
        uint256[] memory b = sampleInBallFast(cTilde, helper);
        for (uint256 w = 0; w < 64; w++) {
            assertEq(a[w], b[w]);
        }
    }

    /// SampleInBall on a byte stream, expanded (one coefficient per word)
    function _sampleRef(bytes memory stream, uint256 tau) internal pure returns (uint256[] memory c) {
        c = new uint256[](256);
        uint256 signs;
        for (uint256 b = 0; b < 8; b++) {
            signs |= uint256(uint8(stream[b])) << (8 * b);
        }
        uint256 pos = 8;
        for (uint256 i = 256 - tau; i < 256; i++) {
            uint256 j;
            while (true) {
                j = uint256(uint8(stream[pos++]));
                if (j <= i) break;
            }
            c[i] = c[j];
            c[j] = (signs & 1) == 1 ? q - 1 : 1;
            signs >>= 1;
        }
    }

    /// second-block path: the helper answers the batched call with a block whose
    /// draws stop after `accepted` of them, the rest of the block being rejected
    /// bytes; the remaining draws come from the real second block of
    /// SHAKE256(c~). Both samplers (unrolled and compact sponge) must agree with
    /// SampleInBall run on that byte stream.
    function _secondBlock(bytes32 seed, bytes32 head, uint256 tau) internal {
        bytes memory cTilde = abi.encodePacked(seed);
        address stub = address(new StubbornHelper(helper, head));
        // the stream the samplers see: the stub's block, then the real squeeze from byte 136 on
        bytes memory realStream = shake256Fast(cTilde, 136 * 4, helper);
        bytes memory stream = new bytes(136 * 4);
        for (uint256 i = 0; i < 136 * 4; i++) {
            stream[i] = i < 32 ? head[i] : (i < 136 ? bytes1(0xff) : realStream[i]);
        }
        uint256[] memory expected = _sampleRef(stream, tau);
        uint256[] memory a = sampleInBallCompactTau(cTilde, tau, stub);
        uint256[] memory b = sampleInBallFastTau(cTilde, tau, stub);
        uint256 nz;
        for (uint256 i = 0; i < 256; i++) {
            uint256 lane = (a[i >> 2] >> (64 * (i & 3))) & 0xffffffffffffffff;
            assertEq(lane, expected[i]);
            assertEq(lane, (b[i >> 2] >> (64 * (i & 3))) & 0xffffffffffffffff);
            if (lane != 0) nz++;
        }
        assertEq(nz, tau);
    }

    function test_sampleInBallCompact_second_block() public {
        // 8 sign bytes, then 24 draws all accepted (j <= 217): 15 left for the next block
        _secondBlock(keccak256("a"), hex"a55a0ff0c33c96690102030405060708090a0b0c0d0e0f101112131415161718", 39);
        // nothing accepted in the first block at all
        _secondBlock(keccak256("b"), hex"0123456789abcdefffffffffffffffffffffffffffffffffffffffffffffffff", 39);
        // tau = 49 and 60, the other parameter sets
        _secondBlock(keccak256("c"), hex"a55a0ff0c33c9669ff01ff02ff03ff04ff05ff06ff07ff08ff09ff0aff0bff0c", 49);
        _secondBlock(keccak256("d"), hex"ffffffffffffffff000000000000000000000000000000000000000000000000", 60);
    }

    function testFuzz_sampleInBallCompact_second_block(bytes32 seed, bytes32 head) public {
        _secondBlock(seed, head, 39);
    }

    /// Repeating j = 208 for i = 209 .. 211 moves an existing sign to
    /// a lane covered by the unaligned source load. Check both signs and
    /// all positions of the first rejected byte within a batch of eight.
    function test_sampleInBallCompact_overlapAndReject() public {
        for (uint256 k = 0; k < 8; ++k) {
            bytes memory head = new bytes(32);
            head[0] = k % 2 == 0 ? bytes1(0xaa) : bytes1(0x55);
            uint256 accepted;
            for (uint256 j = 0; j < 24; ++j) {
                if (j == k) {
                    head[8 + j] = 0xff;
                } else {
                    head[8 + j] = accepted == 0 ? bytes1(0xcf) : bytes1(0xd0);
                    ++accepted;
                }
            }
            _secondBlock(keccak256(head), bytes32(head), 49);
        }
    }

    /// Repeatedly move signs in the final packed word, including its
    /// last physical lane. The sign order must survive each short tail.
    function test_sampleInBallCompact_finalLanes() public {
        for (uint256 tau = 1; tau <= 16; ++tau) {
            bytes memory head = new bytes(32);
            head[0] = 0xa5;
            head[1] = 0x5a;
            for (uint256 j; j < tau; ++j) {
                uint256 i = 256 - tau + j;
                head[8 + j] = bytes1(uint8(i & ~uint256(3)));
            }
            _secondBlock(keccak256(head), bytes32(head), tau);
        }
    }

    /// The fast reference enters its draw loop unconditionally. Check
    /// the compact sampler's zero-weight return directly against all zeroes.
    function test_sampleInBallCompact_zeroWeight() public view {
        uint256[] memory c = sampleInBallCompactTau(abi.encodePacked(keccak256("zero")), 0, helper);
        assertEq(c, new uint256[](64));
    }

    /// Cover every positive weight through 64, including short tails.
    function testFuzz_sampleInBallCompact_weights(bytes32 seed, bytes32 head, uint8 weight) public {
        _secondBlock(seed, head, 1 + uint256(weight) % 64);
    }

    function test_gas() public view {
        bytes memory m800 = new bytes(800);
        uint256 g = gasleft();
        shake256Fast(m800, 64, helper);
        console.log("shake256Fast    800 -> 64 (6 perm):", g - gasleft());
        g = gasleft();
        shake256Compact(m800, 64, helper);
        console.log("shake256Compact 800 -> 64 (6 perm):", g - gasleft());
    }
}
