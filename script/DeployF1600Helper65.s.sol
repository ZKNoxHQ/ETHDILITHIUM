// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Script} from "../lib/forge-std/src/Script.sol";
import {console} from "forge-std/Test.sol";

/// Deploys the Keccak-f[1600] helper contract (raw runtime test/f1600_65.hex,
/// 17,864 bytes, 3,572,800 gas code deposit) once per chain. All three
/// V18 implementations bind it by code hash. Pass the printed address to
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
            helper.codehash == 0x30fabad0f5439e268ef2af338d92c011f1f06d8ee57fd3de9e61e4f937b75d54,
            "unexpected code hash"
        );
        console.log("F1600 helper deployed at:", helper);
    }
}
