// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Script} from "../lib/forge-std/src/Script.sol";
import {console} from "forge-std/Test.sol";

/// Deploys the Keccak-f[1600] helper contract (raw runtime test/f1600_65.hex,
/// 16,953 bytes, 3,390,600 gas code deposit) once per chain. ZKNOX_dilithium65 binds it by code
/// hash at construction. Pass the printed address to the ML-DSA-65
/// constructor. Run with --ffi.
contract Script_Deploy_F1600_Helper65 is Script {
    function run() external returns (address helper) {
        string[] memory cmds = new string[](2);
        cmds[0] = "cat";
        cmds[1] = "test/f1600_65.hex";
        bytes memory runtime = vm.ffi(cmds);
        bytes memory initCode = abi.encodePacked(hex"61", uint16(runtime.length), hex"8061000b5f395ff3", runtime);
        vm.startBroadcast();
        assembly {
            helper := create(0, add(initCode, 32), mload(initCode))
        }
        vm.stopBroadcast();
        require(helper != address(0), "f1600-65: CREATE failed");
        require(
            helper.codehash == 0xd5ff9291ffbbe66c45ff6f7efc67c0f83a74a9f4d7d50c83d8b2583d7eda62c0,
            "unexpected code hash"
        );
        console.log("F1600 helper deployed at:", helper);
    }
}
