// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Script} from "../lib/forge-std/src/Script.sol";
import {console} from "forge-std/Test.sol";

/// Deploys the Keccak-f[1600] helper contract (raw runtime test/f1600_65.hex,
/// 17,964 bytes, 3,592,800 gas code deposit) once per chain. All three
/// V16 implementations bind it by code hash. Pass the printed address to
/// the ML-DSA-44, 65 or 87 constructor. Run with --ffi.
contract Script_Deploy_F1600_Helper65 is Script {
    function run() external returns (address helper) {
        string[] memory cmds = new string[](2);
        cmds[0] = "cat";
        cmds[1] = "test/f1600_65_init.hex";
        // Verity-generated initcode expands and checks the packed image.
        bytes memory initCode = vm.ffi(cmds);
        vm.startBroadcast();
        assembly {
            helper := create(0, add(initCode, 32), mload(initCode))
        }
        vm.stopBroadcast();
        require(helper != address(0), "f1600-65: CREATE failed");
        require(
            helper.codehash == 0x63eabb9d6c6b4fa3fc89423c512c0e856547e02b2837863e8dd81a6a84c88832,
            "unexpected code hash"
        );
        console.log("F1600 helper deployed at:", helper);
    }
}
