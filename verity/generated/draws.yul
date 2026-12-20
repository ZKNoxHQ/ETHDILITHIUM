cNtt := add(slot, 2016)
let p := sub(cNtt, 168)
ok := staticcall(gas(), helper, add(challenge, 32), 48, p, 136)
ok := and(ok, eq(returndatasize(), 136))
function filterDraws(start, bounds) -> cursor, window {
    cursor := start
    window := mload(start)
    for {
    } 1 {
    } {
        let rejected := and(0x8080808080808080808080808080808080808080808080800000000000000000, and(window, not(add(bounds, window))))
        if iszero(rejected) {
            leave
        }
        mstore(cursor, window)
        let mask := xor(rejected, sub(rejected, 1))
        cursor := add(cursor, 1)
        window := xor(window, and(xor(window, mload(cursor)), mask))
    }
}
if ok {
    let cb := add(cNtt, 32)
    /* Keep a zero guard at the end of the first SHAKE rate block. */
    calldatacopy(add(p, 136), calldatasize(), 64)
    let pos := add(p, 8)
    let signWord := mload(p)
    {
        let carry := 0x302f2e2d2c2b2a292827262524232221201f1e1d1c1b1a190000000000000000
        let next, samples := filterDraws(pos, carry)
        pos := next
        let signs := and(or(or(mul(byte(0, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(1, signWord), 0x080402010080402010000000000000000000000000000000)), mul(byte(2, signWord), 0x08040201008040201000000000000000)), 0x0808080808080808080808080808080808080808080808080000000000000000)
        samples := xor(samples, 0x0303030303030303030303030303030303030303030303030000000000000000)
        mstore(cb, add(samples, 0x0404040404040404040404040404040404040404040404040000000000000000))
        mstore(add(cb, 32), signs)
        pos := add(pos, 24)
    }
    {
        let carry := 0x1817161514131211100f0e0d0c0b0a0908070605040302010000000000000000
        let next, samples := filterDraws(pos, carry)
        pos := next
        let signs := and(or(or(mul(byte(3, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(4, signWord), 0x080402010080402010000000000000000000000000000000)), mul(byte(5, signWord), 0x08040201008040201000000000000000)), 0x0808080808080808080808080808080808080808080808080000000000000000)
        samples := xor(samples, 0x0303030303030303030303030303030303030303030303030300000000000000)
        mstore(add(cb, 64), add(samples, 0x0404040404040404040404040404040404040404040000000000000000000000))
        mstore(add(cb, 96), or(signs, and(shr(141, signWord), 0x0800000000000000)))
    }
    refill := gt(pos, add(p, 111))
}
mstore(cNtt, 64)
