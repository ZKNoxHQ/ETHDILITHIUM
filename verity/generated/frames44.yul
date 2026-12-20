function decode(first, src, kernel) -> valid {
    calldatacopy(add(first, 7512), src, 2310)
    {
        let p := first
        let success := staticcall(gas(), kernel, add(first, 7512), 582, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 3080)
        let success := staticcall(gas(), kernel, add(first, 8088), 582, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 6160)
        let success := staticcall(gas(), kernel, add(first, 8664), 582, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 9240)
        let success := staticcall(gas(), kernel, add(first, 9240), 582, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    valid := 1
}
