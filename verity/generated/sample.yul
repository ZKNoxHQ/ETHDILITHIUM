cNtt := add(z, 0x58a0)
mstore(cNtt, 64)
/* i = 207..255 is overwritten in order. With j = i the old coefficient is immediately replaced. */
calldatacopy(add(cNtt, 32), calldatasize(), 1664)
let p := sub(cNtt, 256)
ok := staticcall(gas(), helper, add(challenge, 32), 48, p, 136)
ok := and(ok, eq(returndatasize(), 136))
if ok {
    let cb := add(cNtt, 32)
    mstore(0, 0x0100000000007fe00000000000000000000000000000000000)
    /* Zero guard terminates both batches even if the 128 available stream bytes are rejected. */
    calldatacopy(add(p, 136), calldatasize(), 64)
    let pos := add(p, 8)
    let carry := 0x302f2e2d2c2b2a292827262524232221201f1e1d1c1b1a190000000000000000
    let signPtr := p
    let dst := add(cb, 1632)
    for {
    } lt(dst, add(cb, 2016)) {
        dst := add(dst, 192)
    } {
        let signWord := mload(signPtr)
        signPtr := add(signPtr, 3)
        let samples := mload(pos)
        for {
        } 1 {
        } {
            let rejected := and(and(samples, 0x8080808080808080808080808080808080808080808080800000000000000000), not(add(samples, carry)))
            if iszero(rejected) {
                break
            }
            let mask := xor(rejected, sub(rejected, 1))
            pos := add(pos, 1)
            samples := xor(samples, and(xor(samples, or(shl(8, samples), byte(31, mload(pos)))), mask))
        }
        let signs := and(or(or(mul(byte(0, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(1, signWord), 0x080402010080402010000000000000000000000000000000)), mul(byte(2, signWord), 0x08040201008040201000000000000000)), 0x0808080808080808080808080808080808080808080808080000000000000000)
        carry := sub(carry, 0x1818181818181818181818181818181818181818181818180000000000000000)
        samples := xor(samples, 0x0303030303030303030303030303030303030303030303030000000000000000)
        {
            let j := byte(0, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 0), pj, 8)
            mcopy(pj, byte(0, signs), 8)
        }
        {
            let j := byte(1, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 56), pj, 8)
            mcopy(pj, byte(1, signs), 8)
        }
        {
            let j := byte(2, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 48), pj, 8)
            mcopy(pj, byte(2, signs), 8)
        }
        {
            let j := byte(3, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 40), pj, 8)
            mcopy(pj, byte(3, signs), 8)
        }
        {
            let j := byte(4, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 32), pj, 8)
            mcopy(pj, byte(4, signs), 8)
        }
        {
            let j := byte(5, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 88), pj, 8)
            mcopy(pj, byte(5, signs), 8)
        }
        {
            let j := byte(6, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 80), pj, 8)
            mcopy(pj, byte(6, signs), 8)
        }
        {
            let j := byte(7, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 72), pj, 8)
            mcopy(pj, byte(7, signs), 8)
        }
        {
            let j := byte(8, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 64), pj, 8)
            mcopy(pj, byte(8, signs), 8)
        }
        {
            let j := byte(9, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 120), pj, 8)
            mcopy(pj, byte(9, signs), 8)
        }
        {
            let j := byte(10, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 112), pj, 8)
            mcopy(pj, byte(10, signs), 8)
        }
        {
            let j := byte(11, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 104), pj, 8)
            mcopy(pj, byte(11, signs), 8)
        }
        {
            let j := byte(12, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 96), pj, 8)
            mcopy(pj, byte(12, signs), 8)
        }
        {
            let j := byte(13, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 152), pj, 8)
            mcopy(pj, byte(13, signs), 8)
        }
        {
            let j := byte(14, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 144), pj, 8)
            mcopy(pj, byte(14, signs), 8)
        }
        {
            let j := byte(15, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 136), pj, 8)
            mcopy(pj, byte(15, signs), 8)
        }
        {
            let j := byte(16, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 128), pj, 8)
            mcopy(pj, byte(16, signs), 8)
        }
        {
            let j := byte(17, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 184), pj, 8)
            mcopy(pj, byte(17, signs), 8)
        }
        {
            let j := byte(18, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 176), pj, 8)
            mcopy(pj, byte(18, signs), 8)
        }
        {
            let j := byte(19, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 168), pj, 8)
            mcopy(pj, byte(19, signs), 8)
        }
        {
            let j := byte(20, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 160), pj, 8)
            mcopy(pj, byte(20, signs), 8)
        }
        {
            let j := byte(21, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 216), pj, 8)
            mcopy(pj, byte(21, signs), 8)
        }
        {
            let j := byte(22, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 208), pj, 8)
            mcopy(pj, byte(22, signs), 8)
        }
        {
            let j := byte(23, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(dst, 200), pj, 8)
            mcopy(pj, byte(23, signs), 8)
        }
        pos := add(pos, 24)
    }
    refill := gt(pos, add(p, 135))
    let signsLast := mload(p)
    {
        let j := byte(0, mload(pos))
        let pj := add(cb, shl(3, xor(j, 3)))
        mcopy(add(cb, 2016), pj, 8)
        mcopy(pj, and(shr(197, signsLast), 8), 8)
    }
}
