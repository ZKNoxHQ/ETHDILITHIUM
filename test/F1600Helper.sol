// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {Vm} from "forge-std/Vm.sol";

/// Deploys the Keccak-f[1600] helper (test/f1600_170.hex, raw runtime) for the tests.
/// The runtime is read as a file (fs_permissions in foundry.toml), not through
/// vm.ffi: the default profile runs no host command (audit F-09).
library F1600Helper {
    uint256 internal constant RUNTIME_BYTES = 21622;

    function deploy(Vm vm) internal returns (address helper) {
        bytes memory runtime = vm.parseBytes(vm.trim(vm.readFile("test/f1600_170.hex")));
        require(runtime.length == RUNTIME_BYTES, "f1600-170: unexpected runtime size");
        bytes memory initCode = abi.encodePacked(hex"61", uint16(runtime.length), hex"8061000b5f395ff3", runtime);
        assembly {
            helper := create(0, add(initCode, 32), mload(initCode))
        }
        require(helper != address(0), "f1600-170: CREATE failed");
    }
}
