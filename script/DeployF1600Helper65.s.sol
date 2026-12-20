// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Script} from "../lib/forge-std/src/Script.sol";
import {console} from "forge-std/Test.sol";

/// Deploys the Keccak-f[1600] helper contract (raw runtime test/f1600_65.hex,
/// 15,199 bytes, 3,039,800 gas code deposit) once per chain. All three
/// V15 implementations bind it by code hash. Pass the printed address to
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
            helper.codehash == 0x03440886b64c40b07f7984f9a69ffefaf038104d2007f2480f372b38a58d9e3c,
            "unexpected code hash"
        );
        console.log("F1600 helper deployed at:", helper);
    }
}
