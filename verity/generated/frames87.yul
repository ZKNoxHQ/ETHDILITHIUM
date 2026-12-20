function decode(first, src, kernel) -> valid {
    calldatacopy(add(first, 14640), src, 4484)
    {
        let p := first
        let success := staticcall(gas(), kernel, add(first, 14640), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 3080)
        let success := staticcall(gas(), kernel, add(first, 15280), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 6160)
        let success := staticcall(gas(), kernel, add(first, 15920), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 9240)
        let success := staticcall(gas(), kernel, add(first, 16560), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 12320)
        let success := staticcall(gas(), kernel, add(first, 17200), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 15400)
        let success := staticcall(gas(), kernel, add(first, 17840), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    {
        let p := add(first, 18480)
        let success := staticcall(gas(), kernel, add(first, 18480), 644, p, 3080)
        if iszero(and(success, eq(returndatasize(), 3080))) {
            verifyMarker(success, p)
            leave
        }
    }
    valid := 1
}
