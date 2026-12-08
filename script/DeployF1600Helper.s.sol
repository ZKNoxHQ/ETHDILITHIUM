// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Script} from "../lib/forge-std/src/Script.sol";
import {console} from "forge-std/Test.sol";

/// Deploys the Keccak-f[1600] helper contract (raw runtime test/f1600_170.hex,
/// 21,554 bytes, ~4.31M gas) once per chain. ZKNOX_dilithium binds it by code
/// hash at construction: pass the printed address as F1600_HELPER to
/// DeployDilithiumInternal.s.sol. Run with --ffi.
contract Script_Deploy_F1600_Helper is Script {
    function run() external returns (address helper) {
        string[] memory cmds = new string[](2);
        cmds[0] = "cat";
        cmds[1] = "test/f1600_170.hex";
        bytes memory runtime = vm.ffi(cmds);
        bytes memory initCode = abi.encodePacked(hex"61", uint16(runtime.length), hex"8061000b5f395ff3", runtime);
        vm.startBroadcast();
        assembly {
            helper := create(0, add(initCode, 32), mload(initCode))
        }
        vm.stopBroadcast();
        require(helper != address(0), "f1600-170: CREATE failed");
        require(
            helper.codehash == 0x0560cdd50e108b71a0eb262254fd48007465aac71d1f1b4c66e0145fed0170d8,
            "unexpected code hash"
        );
        console.log("F1600 helper deployed at:", helper);
    }
}
