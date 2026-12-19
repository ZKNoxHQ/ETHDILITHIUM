cNtt := add(slot, 2016)
let p := sub(cNtt, 168)
ok := staticcall(gas(), helper, add(challenge, 32), 32, p, 136)
ok := and(ok, eq(returndatasize(), 136))
if ok {
    let cb := add(cNtt, 32)
    /* Even 128 rejected candidates cannot advance a 32-byte load past this guard. */
    calldatacopy(add(p, 136), calldatasize(), 64)
    let pos := add(p, 8)
    let signWord := mload(p)
    {
        let carry := 0x262524232221201f1e1d1c1b1a191817161514131211100f0000000000000000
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
        mstore(cb, add(xor(samples, 0x0303030303030303030303030303030303030303030303030303030303030303), 0x0202020202020202020202020202020202020202020202020000000000000000))
        mstore(add(cb, 32), and(or(or(mul(byte(0, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(1, signWord), 0x080402010080402010000000000000000000000000000000)), mul(byte(2, signWord), 0x08040201008040201000000000000000)), 0x0808080808080808080808080808080808080808080808080000000000000000))
        pos := add(pos, 24)
    }
    {
        let carry := 0x0e0d0c0b0a090807060504030201000000000000000000000000000000000000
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
        mstore(add(cb, 64), add(xor(samples, 0x0303030303030303030303030303030303030303030303030303030303030303), 0x0202020202020202020202000000000000000000000000000000000000000000))
        mstore(add(cb, 96), and(or(mul(byte(3, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(4, signWord), 0x080402010080402010000000000000000000000000000000)), 0x0808080808080808080808080808080800000000000000000000000000000000))
        pos := add(pos, 15)
    }
    refill := gt(pos, add(p, 136))
}
mstore(cNtt, 64)
