function decode(first, src, kernel) -> valid {
    calldatacopy(add(first, 9760), src, 3204)
    {
        let p := first
        let success := staticcall(gas(), kernel, add(first, 9760), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 3080)
        let success := staticcall(gas(), kernel, add(first, 10400), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 6160)
        let success := staticcall(gas(), kernel, add(first, 11040), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 9240)
        let success := staticcall(gas(), kernel, add(first, 11680), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 12320)
        let success := staticcall(gas(), kernel, add(first, 12320), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    valid := 1
}
