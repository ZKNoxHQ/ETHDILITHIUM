// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {_sampleChallengeInPlace65} from "../src/ZKNOX_dilithium65.sol";
import {Test} from "forge-std/Test.sol";
import {
    _unpackZRotCalldata65,
    _core2InPlace65,
    dilithiumCore2DotCalldata65
} from "../src/ZKNOX_dilithium65_core_dot.sol";
import {sampleInBallCompactTau} from "../src/ZKNOX_shake_compact.sol";
import {sampleInBallFastTau} from "../src/ZKNOX_shake_fast.sol";
import {F1600Helper} from "./F1600Helper.sol";

contract InPlace65Test is Test {
    address helper;

    function setUp() public {
        helper = F1600Helper.deploy(vm);
    }

    // Exercise both allocation paths on the same input. Checking the 768
    // output bytes directly also detects errors on non-verifying inputs.
    function compare(bytes calldata key, bytes calldata raw, bytes32 seed, uint256[6] memory masks) external view {
        require(key.length == 38112 && raw.length == 3200);
        bytes memory challenge = abi.encodePacked(seed, bytes16(seed));
        uint256[] memory c = sampleInBallCompactTau(challenge, 49, helper);
        uint256[] memory other = sampleInBallFastTau(challenge, 49, helper);
        assertEq(c, other);
        (uint256[][] memory z,) = _unpackZRotCalldata65(raw);
        (uint256[][] memory separate,) = _unpackZRotCalldata65(raw);
        bytes32 guard = keccak256(abi.encode(separate, other, masks, challenge));
        bytes memory compact = _core2InPlace65(key, z, c, masks);
        assertEq(guard, keccak256(abi.encode(separate, other, masks, challenge)));
        assertEq(compact, dilithiumCore2DotCalldata65(key, separate, other, masks));
        (uint256[][] memory allInPlace,) = _unpackZRotCalldata65(raw);
        uint256[] memory last = _sampleChallengeInPlace65(allInPlace, challenge, helper);
        assertEq(compact, _core2InPlace65(key, allInPlace, last, masks));
    }

    function testFuzz_inPlaceMatchesSeparate(bytes32 seed, uint256[6] memory masks) public view {
        bytes memory key = new bytes(38112);
        bytes memory raw = new bytes(3200);
        // Keep the 37 length words intact. Include arbitrary uint32 key
        // coefficients, including values above q.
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

    // Poison the whole sixth slot and place a canary directly above it.
    function testFuzz_dirtyChallengeSlot(bytes32 seed) public view {
        this.dirtyChallenge(new bytes(3200), seed);
    }

    function dirtyChallenge(bytes calldata raw, bytes32 seed) external view {
        bytes memory challenge = abi.encodePacked(seed, bytes16(seed));
        uint256[] memory expected = sampleInBallFastTau(challenge, 49, helper);
        (uint256[][] memory z,) = _unpackZRotCalldata65(raw);
        uint256 end;
        assembly ("memory-safe") {
            end := add(z, 0x60c0)
            if lt(mload(0x40), add(end, 32)) { mstore(0x40, add(end, 32)) }
            mstore(end, seed)
            for { let p := sub(end, 4096) } lt(p, end) { p := add(p, 32) } { mstore(p, not(0)) }
        }
        bytes32 guard = keccak256(abi.encode(z, challenge));
        uint256[] memory actual = _sampleChallengeInPlace65(z, challenge, helper);
        bytes32 canary;
        uint256 ptr;
        assembly ("memory-safe") {
            canary := mload(end)
            ptr := actual
        }
        assertEq(ptr + 2080, end);
        assertEq(canary, seed);
        assertEq(guard, keccak256(abi.encode(z, challenge)));
        assertEq(actual, expected);
    }
}
