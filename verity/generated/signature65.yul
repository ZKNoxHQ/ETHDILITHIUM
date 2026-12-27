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
    calldatacopy(maskPtr, add(src, 3216), 93)
    {
        let p := maskPtr
        let success := staticcall(gas(), kernel, p, 93, p, 192)
        let status := mul(success, returndatasize())
        if xor(status, 192) {
            verifyMarker(status)
            leave
        }
    }
    calldatacopy(add(first, 15432), src, 3248)
    {
        let p := first
        let success := staticcall(gas(), kernel, add(first, 15476), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    {
        let p := add(first, 3080)
        let success := staticcall(gas(), kernel, add(first, 16116), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    {
        let p := add(first, 6160)
        let success := staticcall(gas(), kernel, add(first, 16756), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    {
        let p := add(first, 9240)
        let success := staticcall(gas(), kernel, add(first, 17396), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    {
        let p := add(first, 12320)
        let success := staticcall(gas(), kernel, add(first, 18036), 644, p, 3080)
        let status := mul(success, returndatasize())
        if xor(status, 3080) {
            verifyMarker(status)
            leave
        }
    }
    mstore(64, add(first, 24832))
    mstore(add(first, 15400), 48)
    ptr := add(first, 15400)
}
