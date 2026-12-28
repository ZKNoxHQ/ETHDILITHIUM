// SPDX-License-Identifier: MIT
pragma solidity ^0.8.25;

import {_parseHintCalldata65} from "../src/ZKNOX_dilithium65_core_dot.sol";
import {_parseHintBytes65} from "../src/ZKNOX_dilithium65_core_packed.sol";

contract CalldataHint65Test {
    function compare(bytes calldata encoded) external pure returns (bool) {
        require(encoded.length == 61);
        (bool valid, uint256[6] memory masks) = _parseHintCalldata65(encoded);
        (bool expected,, uint256[6] memory referenceMasks) = _parseHintBytes65(encoded);
        require(valid == expected, "different validity");
        if (valid) {
            for (uint256 i; i < 6; ++i) {
                require(masks[i] == referenceMasks[i], "different mask");
            }
        }
        return valid;
    }

    function test_paddingAtEveryWeight() public view {
        for (uint256 n; n <= 55; ++n) {
            bytes memory h = new bytes(61);
            for (uint256 i; i < n; ++i) {
                h[i] = bytes1(uint8(i));
            }
            h[60] = bytes1(uint8(n));
            require(this.compare(h), "weight rejected");
            for (uint256 j = n; j < 55; ++j) {
                h[j] = 0x80;
                require(!this.compare(h), "padding accepted");
                h[j] = 0;
            }
        }
    }

    function test_invalidOrderAcrossBlocks() public view {
        bytes memory h = new bytes(61);
        h[60] = 0x37;
        for (uint256 i; i < 55; ++i) {
            h[i] = bytes1(uint8(i * 4));
        }
        for (uint256 i = 1; i < 55; ++i) {
            h[i] = h[i - 1];
            require(!this.compare(h), "duplicate accepted");
            h[i - 1] = 0xff;
            require(!this.compare(h), "unordered pair accepted");
            h[i - 1] = bytes1(uint8((i - 1) * 4));
            h[i] = bytes1(uint8(i * 4));
        }
    }

    // Each row starts at zero and ends at 255. The first quadruple is
    // independent of the preceding row. An invalid pair must still be
    // rejected after the remaining rows have been processed.
    function test_hintFirstGroupAndTails() public view {
        for (uint256 count = 3; count <= 9; ++count) {
            bytes memory h = new bytes(61);
            for (uint256 row; row < 6; ++row) {
                for (uint256 j; j < count; ++j) {
                    h[row * count + j] = bytes1(uint8(j * 255 / (count - 1)));
                }
                h[55 + row] = bytes1(uint8((row + 1) * count));
            }
            require(this.compare(h), "valid rows rejected");
            for (uint256 row; row < 6; ++row) {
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
        bytes memory h = new bytes(61);
        for (uint256 i; i < 6; ++i) {
            for (uint256 v = 56; v < 256; ++v) {
                h[55 + i] = bytes1(uint8(v));
                require(!this.compare(h), "count above omega");
            }
            h[55 + i] = 0;
        }
        for (uint256 i; i < 5; ++i) {
            h[55 + i] = 0x01;
            require(!this.compare(h), "decreasing count");
            h[55 + i] = 0;
        }
    }

    function testFuzz_hintRows(bytes6 seed, uint8 position, bytes1 replacement) public view {
        bytes memory h = new bytes(61);
        uint256 n;
        for (uint256 i; i < 6; ++i) {
            uint256 length = uint8(seed[i]) % (56 - n);
            for (uint256 j; j < length; ++j) {
                h[n + j] = bytes1(uint8(256 - length + j));
            }
            n += length;
            h[55 + i] = bytes1(uint8(n));
        }
        require(this.compare(h), "well-formed input rejected");
        h[position % 61] = replacement;
        this.compare(h);
    }
}
