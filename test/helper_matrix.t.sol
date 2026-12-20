// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {CtxShake, shakeUpdate, shakeDigest} from "../src/ZKNOX_shake.sol";
import {ZKNOX_dilithium} from "../src/ZKNOX_dilithium.sol";
import {ZKNOX_dilithium65} from "../src/ZKNOX_dilithium65.sol";
import {ZKNOX_dilithium87} from "../src/ZKNOX_dilithium87.sol";

interface IMatrixVerifier {
    function setKey(bytes calldata pubkey) external pure returns (bytes memory);

    function verify(bytes calldata pk, bytes calldata m, bytes calldata sig, bytes calldata ctx)
        external
        view
        returns (bool);

    function verify(bytes calldata pk, bytes32 m, bytes calldata sig) external view returns (bytes4);
}

/// Every Keccak-f[1600] runtime accepted by the constructors: the original
/// helper, V6 (65 only), V7 through V12, V15 through V20.
/// The verifiers pin each image at deployment.
abstract contract HelperImages is Test {
    uint256 internal constant IMAGE_COUNT = 14;

    function _images() internal pure returns (string[IMAGE_COUNT] memory) {
        return [
            "test/f1600_170.hex",
            "test/f1600_65_v6.hex",
            "test/f1600_65_v7.hex",
            "test/f1600_65_v8.hex",
            "test/f1600_65_v9.hex",
            "test/f1600_65_v10.hex",
            "test/f1600_65_v11.hex",
            "test/f1600_65_v12.hex",
            "test/f1600_65_v15.hex",
            "test/f1600_65_v16.hex",
            "test/f1600_65_v17.hex",
            "test/f1600_65_v18.hex",
            "test/f1600_65_v19.hex",
            "test/f1600_65.hex"
        ];
    }

    function _etch(uint256 i) internal returns (address at) {
        at = address(uint160(0xF16000 + i));
        string[] memory cmd = new string[](2);
        cmd[0] = "cat";
        cmd[1] = _images()[i];
        vm.etch(at, vm.ffi(cmd));
    }
}

/// SHAKE256 of every input length up to 1100 bytes, every rate boundary up to
/// 64 blocks and pseudo-random longer inputs against the Solidity reference
/// sponge, and the 800-byte raw permutation against the original helper.
contract HelperMatrixShakeTest is HelperImages {
    function _ref(bytes memory input) internal pure returns (bytes memory) {
        CtxShake memory ctx;
        ctx = shakeUpdate(ctx, input);
        return shakeDigest(ctx, 136);
    }

    function _msg(uint256 len) internal pure returns (bytes memory m) {
        m = new bytes(len);
        for (uint256 i; i < len; i += 32) {
            bytes32 w = keccak256(abi.encode(len, i));
            for (uint256 j; j < 32 && i + j < len; ++j) {
                m[i + j] = w[j];
            }
        }
    }

    function _call(address h, bytes memory data, uint256 size) internal view returns (bytes memory out) {
        out = new bytes(size);
        assembly ("memory-safe") {
            let ok := staticcall(gas(), h, add(data, 32), mload(data), add(out, 32), size)
            if iszero(and(ok, eq(returndatasize(), size))) { revert(0, 0) }
        }
    }

    function test_everyAcceptedHelperIsShake256() public {
        vm.pauseGasMetering();
        address[IMAGE_COUNT] memory h;
        for (uint256 i; i < IMAGE_COUNT; ++i) {
            h[i] = _etch(i);
        }
        uint256[] memory lens = new uint256[](1100 + 56 * 5 + 24);
        uint256 n;
        for (uint256 len; len <= 1100; ++len) {
            if (len != 800) lens[n++] = len;
        }
        for (uint256 k = 9; k <= 64; ++k) {
            for (uint256 d; d < 5; ++d) {
                lens[n++] = 136 * k + d - 2;
            }
        }
        for (uint256 r; r < 24; ++r) {
            lens[n++] = 1101 + uint256(keccak256(abi.encode("len", r))) % 7500;
        }
        uint256 fmp;
        assembly ("memory-safe") {
            fmp := mload(0x40)
        }
        for (uint256 t; t < n; ++t) {
            bytes memory m = _msg(lens[t]);
            bytes32 expected = keccak256(_ref(m));
            for (uint256 i; i < IMAGE_COUNT; ++i) {
                assertEq(keccak256(_call(h[i], m, 136)), expected, _images()[i]);
            }
            // Every allocation of this iteration is dead: keep memory bounded.
            assembly ("memory-safe") {
                mstore(0x40, fmp)
            }
        }
        for (uint256 s; s < 64; ++s) {
            bytes memory state = new bytes(800);
            for (uint256 lane; lane < 25; ++lane) {
                uint256 v = s == 0 ? 0 : uint256(keccak256(abi.encode(s, lane))) >> 192;
                assembly ("memory-safe") {
                    mstore(add(add(state, 32), mul(lane, 32)), v)
                }
            }
            bytes32 expected = keccak256(_call(h[0], state, 800));
            for (uint256 i = 1; i < IMAGE_COUNT; ++i) {
                assertEq(keccak256(_call(h[i], state, 800)), expected, _images()[i]);
            }
        }
        console.log("SHAKE256 lengths", n, "x 14 helpers, raw states 64");
    }
}

/// The end-to-end oracle vectors (genuine and mutated signatures, both
/// entries, transcripts of 799, 800 and 801 bytes) under every helper image
/// the level accepts. V6 must be refused by 44 and 87.
abstract contract HelperMatrixE2E is HelperImages {
    bytes4 internal constant SELECTOR = bytes4(keccak256("verify(bytes,bytes32,bytes)"));
    uint256 internal immutable LEVEL;

    constructor(uint256 level) {
        LEVEL = level;
    }

    function _field(uint256 v, uint256 lo, uint256 bits) internal pure returns (uint256) {
        return (v >> lo) & ((1 << bits) - 1);
    }

    function _deploy(address helper) internal returns (IMatrixVerifier) {
        if (LEVEL == 44) return IMatrixVerifier(address(new ZKNOX_dilithium(helper)));
        if (LEVEL == 65) return IMatrixVerifier(address(new ZKNOX_dilithium65(helper)));
        return IMatrixVerifier(address(new ZKNOX_dilithium87(helper)));
    }

    function _bad(IMatrixVerifier verifier, string memory js) internal view returns (uint256 bad, uint256 total) {
        bytes memory pk = verifier.setKey(vm.parseJsonBytes(js, ".blob"));
        uint256 n = vm.parseJsonUint(js, ".sigLen");
        bytes memory sigs = vm.parseJsonBytes(js, ".sigs");
        bytes[] memory msgs = vm.parseJsonBytesArray(js, ".msgs");
        bytes[] memory ctxs = vm.parseJsonBytesArray(js, ".ctxs");
        uint256[] memory variants = vm.parseJsonUintArray(js, ".variants");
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
            total++;
            if (verifier.verify(pk, m, sig, ctx) != expect) bad++;
            if (_field(v, 104, 8) == 1) {
                bytes4 r = verifier.verify(pk, bytes32(m), sig);
                total++;
                if ((r == SELECTOR) != expect || (r != SELECTOR && r != 0xFFFFFFFF)) bad++;
            }
        }
    }

    function test_e2eUnderEveryAcceptedHelper() public {
        vm.pauseGasMetering();
        string memory js = vm.readFile(string.concat("test/KAT/oracle/e2e", vm.toString(LEVEL), ".json"));
        uint256 accepted;
        for (uint256 i; i < IMAGE_COUNT; ++i) {
            address h = _etch(i);
            if (i == 1 && LEVEL != 65) {
                vm.expectRevert();
                _deploy(h);
                continue;
            }
            (uint256 bad, uint256 total) = _bad(_deploy(h), js);
            console.log(_images()[i], total, bad);
            assertEq(bad, 0, _images()[i]);
            accepted++;
        }
        assertEq(accepted, LEVEL == 65 ? IMAGE_COUNT : IMAGE_COUNT - 1);
    }
}

contract HelperMatrixE2E44Test is HelperMatrixE2E(44) {}

contract HelperMatrixE2E65Test is HelperMatrixE2E(65) {}

contract HelperMatrixE2E87Test is HelperMatrixE2E(87) {}
