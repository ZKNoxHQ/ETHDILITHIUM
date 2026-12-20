let p := add(slot, 1848)
ok := staticcall(gas(), helper, add(challenge, 32), 32, p, 136)
ok := and(ok, eq(returndatasize(), 136))
function filterDraws(start, bounds) -> window, cursor {
    cursor := start
    window := mload(start)
    for {
    } 1 {
    } {
        {
            let rejected := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(window, sub(bounds, window)))
            if iszero(rejected) {
                leave
            }
            mstore(cursor, window)
            let mask := xor(rejected, sub(rejected, 1))
            cursor := add(1, cursor)
            window := xor(window, and(xor(window, mload(cursor)), mask))
        }
        {
            let rejected := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(window, sub(bounds, window)))
            if iszero(rejected) {
                leave
            }
            mstore(cursor, window)
            let mask := xor(rejected, sub(rejected, 1))
            cursor := add(1, cursor)
            window := xor(window, and(xor(window, mload(cursor)), mask))
        }
    }
}
if ok {
    let cb := add(slot, 2048)
    /* Even 128 rejected candidates cannot advance a 32-byte load past this guard. */
    calldatacopy(add(p, 136), calldatasize(), 64)
    let pos := add(p, 8)
    let signWord := mload(p)
    {
        let samples, next := filterDraws(pos, 0xd9dadbdcdddedfe0e1e2e3e4e5e6e7e8e9eaebecedeeeff0ffffffffffffffff)
        pos := next
        mstore(cb, add(xor(samples, 0x0303030303030303030303030303030303030303030303030303030303030303), 0x0404040404040404040404040404040404040404040404040000000000000000))
        mstore(add(cb, 32), and(or(or(mul(byte(0, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(1, signWord), 0x080402010080402010000000000000000000000000000000)), mul(byte(2, signWord), 0x08040201008040201000000000000000)), 0x0808080808080808080808080808080808080808080808080000000000000000))
        pos := add(pos, 24)
    }
    {
        let samples, next := filterDraws(pos, 0xf1f2f3f4f5f6f7f8f9fafbfcfdfeffffffffffffffffffffffffffffffffffff)
        pos := next
        mstore(add(cb, 64), add(xor(samples, 0x0303030303030303030303030303030303030303030303030303030303030303), 0x0404040404040404040404000000000000000000000000000000000000000000))
        mstore(add(cb, 96), and(or(mul(byte(3, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(4, signWord), 0x080402010080402010000000000000000000000000000000)), 0x0808080808080808080808080808080800000000000000000000000000000000))
    }
    refill := gt(pos, add(p, 121))
}
