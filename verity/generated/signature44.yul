function verifyMarker(success) {
    if and(success, eq(returndatasize(), 32)) {
        returndatacopy(0, 0, 32)
        if eq(mload(0), 1) {
            leave
        }
    }
    mstore(0, 0x914d75c0)
    revert(28, 4)
}
function decode(first, src, kernel) -> ptr {
    calldatacopy(sub(first, 128), add(src, 2304), 116)
    {
        let p := sub(first, 128)
        let success := staticcall(gas(), kernel, p, 116, p, 128)
        if iszero(and(success, eq(returndatasize(), 128))) {
            verifyMarker(success)
            leave
        }
    }
    calldatacopy(add(first, 12352), src, 2336)
    {
        let p := first
        let success := staticcall(gas(), kernel, add(first, 12378), 582, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success)
            leave
        }
    }
    {
        let p := add(first, 3080)
        let success := staticcall(gas(), kernel, add(first, 12954), 582, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success)
            leave
        }
    }
    {
        let p := add(first, 6160)
        let success := staticcall(gas(), kernel, add(first, 13530), 582, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success)
            leave
        }
    }
    {
        let p := add(first, 9240)
        let success := staticcall(gas(), kernel, add(first, 14106), 582, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success)
            leave
        }
    }
    mstore(64, add(first, 20704))
    mstore(add(first, 12320), 32)
    ptr := add(first, 12320)
}
