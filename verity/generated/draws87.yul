cNtt := add(slot, 2016)
let p := sub(cNtt, 168)
ok := staticcall(gas(), helper, add(challenge, 32), 64, p, 136)
ok := and(ok, eq(returndatasize(), 136))
if ok {
    let cb := add(cNtt, 32)
    /* Even 128 rejected candidates cannot advance a 32-byte load past this guard. */
    calldatacopy(add(p, 136), calldatasize(), 64)
    let pos := add(p, 8)
    let signWord := mload(p)
    {
        let carry := 0x3b3a393837363534333231302f2e2d2c2b2a292827262524232221201f1e1d1c
        let samples := mload(pos)
        for {
            let rejected := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(samples, not(add(carry, samples))))
        } rejected {
        } {
            mstore(pos, samples)
            let mask := xor(rejected, sub(rejected, 1))
            pos := add(pos, 1)
            samples := xor(samples, and(xor(samples, mload(pos)), mask))
            rejected := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(samples, not(add(carry, samples))))
        }
        mstore(cb, add(xor(samples, 0x0303030303030303030303030303030303030303030303030303030303030303), 0x0202020202020202020202020202020202020202020202020202020202020202))
        mstore(add(cb, 32), and(or(or(mul(byte(0, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(1, signWord), 0x080402010080402010000000000000000000000000000000)), or(mul(byte(2, signWord), 0x08040201008040201000000000000000), shr(4, mul(byte(3, signWord), 0x8040201008040201)))), 0x0808080808080808080808080808080808080808080808080808080808080808))
        pos := add(pos, 32)
    }
    {
        let carry := 0x1b1a191817161514131211100f0e0d0c0b0a0908070605040302010000000000
        let samples := mload(pos)
        for {
            let rejected := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(samples, not(add(carry, samples))))
        } rejected {
        } {
            mstore(pos, samples)
            let mask := xor(rejected, sub(rejected, 1))
            pos := add(pos, 1)
            samples := xor(samples, and(xor(samples, mload(pos)), mask))
            rejected := and(0x8080808080808080808080808080808080808080808080808080808080808080, and(samples, not(add(carry, samples))))
        }
        mstore(add(cb, 64), add(xor(samples, 0x0303030303030303030303030303030303030303030303030303030303030303), 0x0202020202020202020202020202020202020202020202020000000000000000))
        mstore(add(cb, 96), and(or(or(mul(byte(4, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(5, signWord), 0x080402010080402010000000000000000000000000000000)), or(mul(byte(6, signWord), 0x08040201008040201000000000000000), shr(4, mul(byte(7, signWord), 0x8040201008040201)))), 0x0808080808080808080808080808080808080808080808080808080808080808))
        pos := add(pos, 28)
    }
    refill := gt(pos, add(p, 136))
}
mstore(cNtt, 64)
