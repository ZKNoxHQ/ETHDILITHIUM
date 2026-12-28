// SPDX-License-Identifier: MIT
// Copyright (C) 2026 - ZKNOX
pragma solidity ^0.8.25;

import {Test, console} from "forge-std/Test.sol";
import {F1600Helper} from "./F1600Helper.sol";
import {ZKNOX_dilithium} from "../src/ZKNOX_dilithium.sol";
import {ZKNOX_dilithium65} from "../src/ZKNOX_dilithium65.sol";
import {ZKNOX_dilithium87} from "../src/ZKNOX_dilithium87.sol";

interface IMLDSAVerifier {
    function setKey(bytes calldata pubkey) external pure returns (bytes memory);

    function verify(bytes calldata pk, bytes calldata m, bytes calldata sig, bytes calldata ctx)
        external
        view
        returns (bool);

    function verify(bytes calldata pk, bytes32 m, bytes calldata sig) external view returns (bytes4);
}

/// The three NIST verifiers end to end, both entries, against noble
/// post-quantum on genuine and mutated signatures (one bit of c~, z or h, the
/// hint encoding, the message, the context). Messages and contexts cover the
/// SHAKE256 rate and the 800-byte transcript. Vectors by js/gen_oracle_e2e.js;
/// pythonref/oracle/check_e2e.py checks the same verdicts and the expanded key
/// against the independent model.
abstract contract E2EOracle is Test {
    bytes4 internal constant SELECTOR = bytes4(keccak256("verify(bytes,bytes32,bytes)"));
    uint256 internal immutable LEVEL;
    IMLDSAVerifier internal verifier;
    uint256 internal total;
    uint256 internal accepted;
    uint256 internal bad;

    constructor(uint256 level) {
        LEVEL = level;
    }

    function setUp() public {
        address helper = F1600Helper.deploy(vm);
        if (LEVEL == 44) verifier = IMLDSAVerifier(address(new ZKNOX_dilithium(helper)));
        else if (LEVEL == 65) verifier = IMLDSAVerifier(address(new ZKNOX_dilithium65(helper)));
        else verifier = IMLDSAVerifier(address(new ZKNOX_dilithium87(helper)));
    }

    function _field(uint256 v, uint256 lo, uint256 bits) internal pure returns (uint256) {
        return (v >> lo) & ((1 << bits) - 1);
    }

    function _run(bytes memory pk, bytes memory sig, bytes memory m, bytes memory ctx, uint256 v) internal {
        bool expect = _field(v, 96, 8) == 1;
        bool got = verifier.verify(pk, m, sig, ctx);
        total++;
        if (got) accepted++;
        if (got != expect) {
            bad++;
            console.log("context entry disagrees on variant", total);
        }
        if (_field(v, 104, 8) == 1) {
            bytes4 r = verifier.verify(pk, bytes32(m), sig);
            total++;
            if ((r == SELECTOR) != expect || (r != SELECTOR && r != 0xFFFFFFFF)) {
                bad++;
                console.log("bytes32 entry disagrees on variant", total);
            }
        }
    }

    function test_againstNoble() public {
        vm.pauseGasMetering();
        string memory js = vm.readFile(string.concat("test/KAT/oracle/e2e", vm.toString(LEVEL), ".json"));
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
            _run(pk, sig, m, ctx, v);
        }
        console.log("verifications", total, "accepted (context entry)", accepted);
        console.log("disagreements with noble", bad);
        assertEq(bad, 0);
    }
}

contract OracleE2E44Test is E2EOracle(44) {}

contract OracleE2E65Test is E2EOracle(65) {}

contract OracleE2E87Test is E2EOracle(87) {}
