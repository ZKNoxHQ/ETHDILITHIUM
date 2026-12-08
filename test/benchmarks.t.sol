// SPDX-License-Identifier: UNLICENSED
pragma solidity ^0.8.13;
// Gas benchmarks (`make bench`): the three verifiers on their NIST KAT (count 0
// of PQCsignKAT_Dilithium{2,3,5}.rsp, 33-byte message, empty context, public
// key expanded to the calldata form by js/mldsa{44,65,87}.js) and the kernels.
// "Gas used" is the execution gas of the external verify call measured from
// the caller; the calldata a transaction pays on top of it is reported by
// test/dilithium*/dilithium*_key.t.sol (test_gasPerVerification).

import {Test, console} from "forge-std/Test.sol";
import {TAU, q} from "../src/ZKNOX_dilithium_utils.sol";
import {sampleInBallNist} from "../src/ZKNOX_SampleInBall.sol";
import {nttFw, nttInv} from "../src/ZKNOX_NTT_dilithium.sol";
import {nttFwMont, nttInvMont} from "../src/ZKNOX_NTT_dilithium_mont.sol";
import {ZKNOX_dilithium44} from "../src/dilithium44/ZKNOX_dilithium44.sol";
import {F1600Helper} from "./F1600Helper.sol";
import {ZKNOX_dilithium65} from "../src/dilithium65/ZKNOX_dilithium65.sol";
import {ZKNOX_dilithium87} from "../src/dilithium87/ZKNOX_dilithium87.sol";

contract BenchmarksTest is Test {
    ZKNOX_dilithium44 dilithium;
    ZKNOX_dilithium65 dilithium65;
    ZKNOX_dilithium87 dilithium87;

    function setUp() public {
        address helper = F1600Helper.deploy(vm);
        dilithium = new ZKNOX_dilithium44(helper);
        dilithium65 = new ZKNOX_dilithium65(helper);
        dilithium87 = new ZKNOX_dilithium87(helper);
    }

    /// Gas budgets of the three verifiers, checked in the shipped profile only
    /// (the lite profile of `make test` compiles without the optimizer).
    uint256 constant BUDGET_MLDSA44 = 1_000_000;
    uint256 constant BUDGET_MLDSA65 = 1_200_000;
    uint256 constant BUDGET_MLDSA87 = 1_600_000;

    function _checkBudget(uint256 gasUsed, uint256 budget, string memory what) internal view {
        if (keccak256(bytes(vm.envOr("FOUNDRY_PROFILE", string("default")))) != keccak256("default")) return;
        assertLt(gasUsed, budget, string.concat(what, " verification over its gas budget"));
    }

    function testSampleInBallNIST() public view {
        bytes memory cTilde = hex"cc501e9f471a004d2d3f60894d12aad3114e8abf62e413a800b7e7987ec5100b";
        uint256 gasStart = gasleft();
        uint256[] memory c = sampleInBallNist(cTilde, TAU, q);
        console.log("Gas used: ", gasStart - gasleft());
    }

    function _nttInput() internal pure returns (uint256[] memory p) {
        p = new uint256[](256);
        for (uint256 i = 0; i < 256; i++) {
            p[i] = uint256(keccak256(abi.encodePacked(i))) % q;
        }
    }

    // the four NTT kernels on the same input; measured inline, in the profile
    // the verifiers ship with (legacy codegen, solc 0.8.30)
    function testNTTFwScalar() public view {
        uint256[] memory p = _nttInput();
        uint256 gasStart = gasleft();
        nttFw(p);
        console.log("Gas used: ", gasStart - gasleft());
    }

    function testNTTFwMont() public view {
        uint256[] memory p = _nttInput();
        uint256 gasStart = gasleft();
        nttFwMont(p);
        console.log("Gas used: ", gasStart - gasleft());
    }

    function testNTTInvScalar() public view {
        uint256[] memory p = _nttInput();
        uint256 gasStart = gasleft();
        nttInv(p);
        console.log("Gas used: ", gasStart - gasleft());
    }

    function testNTTInvMont() public view {
        uint256[] memory p = _nttInput();
        uint256 gasStart = gasleft();
        nttInvMont(p);
        console.log("Gas used: ", gasStart - gasleft());
    }

    /// ML-DSA-44 on the NIST KAT (count 0 of test/KAT/PQCsignKAT_Dilithium2.rsp,
    /// 33-byte message, empty context; key blob expanded by js/mldsa44.js)
    function testMLDSA44() public {
        string memory kat = vm.readFile("test/KAT/mldsa44_kat0.json");
        bytes memory pk = dilithium.setKey(vm.parseJsonBytes(kat, ".blob"));
        bytes memory sig = vm.parseJsonBytes(kat, ".sig");
        bytes memory msgs = vm.parseJsonBytes(kat, ".msg");

        uint256 gasStart = gasleft();
        bool ver = dilithium.verify(pk, msgs, sig, "");
        uint256 gasUsed = gasStart - gasleft();
        console.log("Gas used:", gasUsed);
        assertTrue(ver);
        _checkBudget(gasUsed, BUDGET_MLDSA44, "ML-DSA-44");
    }

    /// ML-DSA-65 on the NIST KAT (count 0 of test/KAT/PQCsignKAT_Dilithium3.rsp,
    /// 33-byte message, empty context; key blob expanded by js/mldsa65.js)
    function testMLDSA65() public {
        string memory kat = vm.readFile("test/KAT/mldsa65_kat0.json");
        bytes memory pk = dilithium65.setKey(vm.parseJsonBytes(kat, ".blob"));
        bytes memory sig = vm.parseJsonBytes(kat, ".sig");
        bytes memory msgs = vm.parseJsonBytes(kat, ".msg");

        uint256 gasStart = gasleft();
        bool ver = dilithium65.verify(pk, msgs, sig, "");
        uint256 gasUsed = gasStart - gasleft();
        console.log("Gas used:", gasUsed);
        assertTrue(ver);
        _checkBudget(gasUsed, BUDGET_MLDSA65, "ML-DSA-65");
    }

    /// ML-DSA-87 on the NIST KAT (count 0 of test/KAT/PQCsignKAT_Dilithium5.rsp,
    /// 33-byte message, empty context; key blob expanded by js/mldsa87.js)
    function testMLDSA87() public {
        string memory kat = vm.readFile("test/KAT/mldsa87_kat0.json");
        bytes memory pk = dilithium87.setKey(vm.parseJsonBytes(kat, ".blob"));
        bytes memory sig = vm.parseJsonBytes(kat, ".sig");
        bytes memory msgs = vm.parseJsonBytes(kat, ".msg");

        uint256 gasStart = gasleft();
        bool ver = dilithium87.verify(pk, msgs, sig, "");
        uint256 gasUsed = gasStart - gasleft();
        console.log("Gas used:", gasUsed);
        assertTrue(ver);
        _checkBudget(gasUsed, BUDGET_MLDSA87, "ML-DSA-87");
    }
}
