// SPDX-License-Identifier: MIT
// Test-only access to the actual pass-16 signature decoders and comparison.
pragma solidity ^0.8.25;

import {_parseHintCalldata44, _parseHintCalldata87} from "../../../src/ZKNOX_hint_calldata.sol";
import {dilithiumCore1DotCalldata44} from "../../../src/ZKNOX_dilithium_core_dot.sol";
import {_parseHintCalldata65, dilithiumCore1DotCalldata65} from "../../../src/ZKNOX_dilithium65_core_dot.sol";
import {dilithiumCore1DotCalldata87} from "../../../src/ZKNOX_dilithium87_core_dot.sol";
import {_equalLongChallenge} from "../../../src/ZKNOX_kernels.sol";

contract Components44 {
    function hints(bytes calldata data) external pure returns (bool, uint256[4] memory) {
        require(data.length == 84);
        return _parseHintCalldata44(data);
    }

    function first(bytes calldata sig) external pure returns (bool ok) {
        require(sig.length == 2420);
        (ok,,) = dilithiumCore1DotCalldata44(sig);
    }
}

contract Components65 {
    function hints(bytes calldata data) external pure returns (bool, uint256[6] memory) {
        require(data.length == 61);
        return _parseHintCalldata65(data);
    }

    function first(bytes calldata sig) external pure returns (bool ok) {
        require(sig.length == 3309);
        (ok,,) = dilithiumCore1DotCalldata65(sig);
    }
}

contract Components87 {
    function hints(bytes calldata data) external pure returns (bool, uint256[8] memory) {
        require(data.length == 83);
        return _parseHintCalldata87(data);
    }

    function first(bytes calldata sig) external pure returns (bool ok) {
        require(sig.length == 4627);
        (ok,,) = dilithiumCore1DotCalldata87(sig);
    }
}

contract CompareChallenge {
    function compare(bytes memory a, bytes memory b) external pure returns (bool) {
        if (b.length == 48) {
            // Poison all 16 unused low bytes of b's final word.
            assembly ("memory-safe") {
                mstore(add(b, 64), or(mload(add(b, 64)), sub(shl(128, 1), 1)))
            }
        }
        return _equalLongChallenge(a, b);
    }
}
