function verifyMarker(status) {
    if eq(status, 32) {
        returndatacopy(0, 0, 32)
        if eq(mload(0), 1) {
            leave
        }
    }
    mstore(0, 0x914d75c0)
    revert(28, 4)
}
function decode(first, maskPtr, src, kernel) -> ptr {
    calldatacopy(maskPtr, add(src, 4512), 115)
    {
        let p := maskPtr
        let success := staticcall(gas(), kernel, p, 115, p, 256)
        let status := mul(success, returndatasize())
        if xor(status, 256) {
            verifyMarker(status)
            leave
        }
    }
    calldatacopy(add(first, 21592), src, 4544)
    {
        let p := first
        let success := staticcall(gas(), kernel, add(first, 21652), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    {
        let p := add(first, 3080)
        let success := staticcall(gas(), kernel, add(first, 22292), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    {
        let p := add(first, 6160)
        let success := staticcall(gas(), kernel, add(first, 22932), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    {
        let p := add(first, 9240)
        let success := staticcall(gas(), kernel, add(first, 23572), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    {
        let p := add(first, 12320)
        let success := staticcall(gas(), kernel, add(first, 24212), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    {
        let p := add(first, 15400)
        let success := staticcall(gas(), kernel, add(first, 24852), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    {
        let p := add(first, 18480)
        let success := staticcall(gas(), kernel, add(first, 25492), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    mstore(64, add(first, 33088))
    mstore(add(first, 21560), 64)
    ptr := add(first, 21560)
}
