// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {_parseHintCalldata44, _parseHintCalldata87} from "../src/ZKNOX_hint_calldata.sol";
import {_parseHintBytes} from "../src/ZKNOX_dilithium_core_packed.sol";
import {_parseHintBytes87} from "../src/ZKNOX_dilithium87_core_packed.sol";

abstract contract HintRowsTest {
    uint256 internal immutable rows;
    uint256 internal immutable omega;

    constructor(uint256 k, uint256 bound) {
        rows = k;
        omega = bound;
    }

    function compare(bytes calldata encoded) external pure virtual returns (bool);

    function test_badLength() public view {
        require(!this.compare(new bytes(omega + rows - 1)), "short hint accepted");
        require(!this.compare(new bytes(omega + rows + 1)), "long hint accepted");
    }

    function testFuzz_arbitraryHint(bytes32 a, bytes32 b, bytes32 c) public view {
        bytes memory h = abi.encodePacked(a, b, c);
        for (uint256 i = omega + rows; i < h.length; ++i) {
            h[i] = 0xff;
        }
        uint256 n = omega + rows;
        assembly ("memory-safe") { mstore(h, n) }
        this.compare(h);
    }

    function test_paddingAtEveryWeight() public view {
        for (uint256 n; n <= omega; ++n) {
            bytes memory h = new bytes((omega + rows));
            for (uint256 i; i < n; ++i) {
                h[i] = bytes1(uint8(i));
            }
            h[omega + rows - 1] = bytes1(uint8(n));
            require(this.compare(h), "weight rejected");
            for (uint256 j = n; j < omega; ++j) {
                h[j] = 0x80;
                require(!this.compare(h), "padding accepted");
                h[j] = 0;
            }
        }
    }

    function test_invalidOrderAcrossBlocks() public view {
        bytes memory h = new bytes((omega + rows));
        h[omega + rows - 1] = bytes1(uint8(omega));
        for (uint256 i; i < omega; ++i) {
            h[i] = bytes1(uint8(i * 3));
        }
        for (uint256 i = 1; i < omega; ++i) {
            h[i] = h[i - 1];
            require(!this.compare(h), "duplicate accepted");
            h[i - 1] = 0xff;
            require(!this.compare(h), "unordered pair accepted");
            h[i - 1] = bytes1(uint8((i - 1) * 3));
            h[i] = bytes1(uint8(i * 3));
        }
    }

    // Each row starts at zero and ends at 255. The first quadruple is
    // independent of the preceding row. An invalid pair must still be
    // rejected after the remaining rows have been processed.
    function test_hintFirstGroupAndTails() public view {
        for (uint256 count = 3; count <= omega / rows; ++count) {
            bytes memory h = new bytes((omega + rows));
            for (uint256 row; row < rows; ++row) {
                for (uint256 j; j < count; ++j) {
                    h[row * count + j] = bytes1(uint8(j * 255 / (count - 1)));
                }
                h[omega + row] = bytes1(uint8((row + 1) * count));
            }
            require(this.compare(h), "valid rows rejected");
            for (uint256 row; row < rows; ++row) {
                for (uint256 j = 1; j < count; ++j) {
                    uint256 pos = row * count + j;
                    bytes1 saved = h[pos];
                    h[pos] = h[pos - 1];
                    require(!this.compare(h), "duplicate accepted");
                    h[pos] = saved;
                }
            }
        }
    }

    function test_badCounts() public view {
        bytes memory h = new bytes((omega + rows));
        for (uint256 i; i < rows; ++i) {
            for (uint256 v = (omega + 1); v < 256; ++v) {
                h[omega + i] = bytes1(uint8(v));
                require(!this.compare(h), "count above omega");
            }
            h[omega + i] = 0;
        }
        for (uint256 i; i + 1 < rows; ++i) {
            h[omega + i] = 0x01;
            require(!this.compare(h), "decreasing count");
            h[omega + i] = 0;
        }
    }

    function testFuzz_hintRows(bytes8 seed, uint8 position, bytes1 replacement) public view {
        bytes memory h = new bytes((omega + rows));
        uint256 n;
        for (uint256 i; i < rows; ++i) {
            uint256 length = uint8(seed[i]) % ((omega + 1) - n);
            for (uint256 j; j < length; ++j) {
                h[n + j] = bytes1(uint8(256 - length + j));
            }
            n += length;
            h[omega + i] = bytes1(uint8(n));
        }
        require(this.compare(h), "well-formed input rejected");
        h[position % (omega + rows)] = replacement;
        this.compare(h);
    }
}

contract CalldataHint44Test is HintRowsTest {
    constructor() HintRowsTest(4, 80) {}

    function compare(bytes calldata encoded) external pure override returns (bool) {
        (bool valid, uint256[4] memory masks) = _parseHintCalldata44(encoded);
        (bool expected,, uint256[4] memory referenceMasks) = _parseHintBytes(encoded);
        require(valid == expected, "different validity");
        if (valid) {
            for (uint256 i; i < 4; ++i) {
                require(masks[i] == referenceMasks[i], "different mask");
            }
        }
        return valid;
    }
}

contract CalldataHint87Test is HintRowsTest {
    constructor() HintRowsTest(8, 75) {}

    function compare(bytes calldata encoded) external pure override returns (bool) {
        (bool valid, uint256[8] memory masks) = _parseHintCalldata87(encoded);
        (bool expected,, uint256[8] memory referenceMasks) = _parseHintBytes87(encoded);
        require(valid == expected, "different validity");
        if (valid) {
            for (uint256 i; i < 8; ++i) {
                require(masks[i] == referenceMasks[i], "different mask");
            }
        }
        return valid;
    }
}
