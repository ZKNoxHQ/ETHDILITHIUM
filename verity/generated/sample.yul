cNtt := add(slot, 2016)
/* Cache the coefficient base across STATICCALL so each indexed draw needs only one addition. */
mstore(0, add(cNtt, 32))
let p := sub(cNtt, 168)
ok := staticcall(gas(), helper, add(challenge, 32), 48, p, 136)
ok := and(ok, eq(returndatasize(), 136))
if ok {
    let cb := mload(0)
    /* Clear the 64-byte guard and 52 coefficient words together. Draws overwrite i = 207..255 in order. */
    calldatacopy(add(p, 136), calldatasize(), 1728)
    mstore(0, 0x0100000000007fe00000000000000000000000000000000000)
    let pos := add(p, 8)
    let signWord := mload(p)
    {
        let carry := 0x302f2e2d2c2b2a292827262524232221201f1e1d1c1b1a190000000000000000
        let samples := mload(pos)
        for {
            let rejected := and(0x8080808080808080808080808080808080808080808080800000000000000000, and(samples, not(add(carry, samples))))
        } rejected {
        } {
            mstore(pos, samples)
            let mask := xor(rejected, sub(rejected, 1))
            pos := add(pos, 1)
            samples := xor(samples, and(xor(samples, mload(pos)), mask))
            rejected := and(0x8080808080808080808080808080808080808080808080800000000000000000, and(samples, not(add(carry, samples))))
        }
        let signs := and(or(or(mul(byte(0, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(1, signWord), 0x080402010080402010000000000000000000000000000000)), mul(byte(2, signWord), 0x08040201008040201000000000000000)), 0x0808080808080808080808080808080808080808080808080000000000000000)
        samples := xor(samples, 0x0303030303030303030303030303030303030303030303030000000000000000)
        {
            let j := byte(0, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1632), pj, 8)
            mcopy(pj, byte(0, signs), 8)
        }
        {
            let j := byte(1, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1688), pj, 8)
            mcopy(pj, byte(1, signs), 8)
        }
        {
            let j := byte(2, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1680), pj, 8)
            mcopy(pj, byte(2, signs), 8)
        }
        {
            let j := byte(3, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1672), pj, 8)
            mcopy(pj, byte(3, signs), 8)
        }
        {
            let j := byte(4, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1664), pj, 8)
            mcopy(pj, byte(4, signs), 8)
        }
        {
            let j := byte(5, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1720), pj, 8)
            mcopy(pj, byte(5, signs), 8)
        }
        {
            let j := byte(6, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1712), pj, 8)
            mcopy(pj, byte(6, signs), 8)
        }
        {
            let j := byte(7, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1704), pj, 8)
            mcopy(pj, byte(7, signs), 8)
        }
        {
            let j := byte(8, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1696), pj, 8)
            mcopy(pj, byte(8, signs), 8)
        }
        {
            let j := byte(9, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1752), pj, 8)
            mcopy(pj, byte(9, signs), 8)
        }
        {
            let j := byte(10, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1744), pj, 8)
            mcopy(pj, byte(10, signs), 8)
        }
        {
            let j := byte(11, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1736), pj, 8)
            mcopy(pj, byte(11, signs), 8)
        }
        {
            let j := byte(12, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1728), pj, 8)
            mcopy(pj, byte(12, signs), 8)
        }
        {
            let j := byte(13, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1784), pj, 8)
            mcopy(pj, byte(13, signs), 8)
        }
        {
            let j := byte(14, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1776), pj, 8)
            mcopy(pj, byte(14, signs), 8)
        }
        {
            let j := byte(15, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1768), pj, 8)
            mcopy(pj, byte(15, signs), 8)
        }
        {
            let j := byte(16, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1760), pj, 8)
            mcopy(pj, byte(16, signs), 8)
        }
        {
            let j := byte(17, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1816), pj, 8)
            mcopy(pj, byte(17, signs), 8)
        }
        {
            let j := byte(18, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1808), pj, 8)
            mcopy(pj, byte(18, signs), 8)
        }
        {
            let j := byte(19, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1800), pj, 8)
            mcopy(pj, byte(19, signs), 8)
        }
        {
            let j := byte(20, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1792), pj, 8)
            mcopy(pj, byte(20, signs), 8)
        }
        {
            let j := byte(21, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1848), pj, 8)
            mcopy(pj, byte(21, signs), 8)
        }
        {
            let j := byte(22, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1840), pj, 8)
            mcopy(pj, byte(22, signs), 8)
        }
        {
            let j := byte(23, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1832), pj, 8)
            mcopy(pj, byte(23, signs), 8)
        }
        pos := add(pos, 24)
    }
    {
        let carry := 0x1817161514131211100f0e0d0c0b0a0908070605040302010000000000000000
        let samples := mload(pos)
        for {
            let rejected := and(0x8080808080808080808080808080808080808080808080800000000000000000, and(samples, not(add(carry, samples))))
        } rejected {
        } {
            mstore(pos, samples)
            let mask := xor(rejected, sub(rejected, 1))
            pos := add(pos, 1)
            samples := xor(samples, and(xor(samples, mload(pos)), mask))
            rejected := and(0x8080808080808080808080808080808080808080808080800000000000000000, and(samples, not(add(carry, samples))))
        }
        let signs := and(or(or(mul(byte(3, signWord), 0x0804020100804020100000000000000000000000000000000000000000000000), mul(byte(4, signWord), 0x080402010080402010000000000000000000000000000000)), mul(byte(5, signWord), 0x08040201008040201000000000000000)), 0x0808080808080808080808080808080808080808080808080000000000000000)
        samples := xor(samples, 0x0303030303030303030303030303030303030303030303030000000000000000)
        {
            let j := byte(0, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1824), pj, 8)
            mcopy(pj, byte(0, signs), 8)
        }
        {
            let j := byte(1, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1880), pj, 8)
            mcopy(pj, byte(1, signs), 8)
        }
        {
            let j := byte(2, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1872), pj, 8)
            mcopy(pj, byte(2, signs), 8)
        }
        {
            let j := byte(3, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1864), pj, 8)
            mcopy(pj, byte(3, signs), 8)
        }
        {
            let j := byte(4, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1856), pj, 8)
            mcopy(pj, byte(4, signs), 8)
        }
        {
            let j := byte(5, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1912), pj, 8)
            mcopy(pj, byte(5, signs), 8)
        }
        {
            let j := byte(6, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1904), pj, 8)
            mcopy(pj, byte(6, signs), 8)
        }
        {
            let j := byte(7, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1896), pj, 8)
            mcopy(pj, byte(7, signs), 8)
        }
        {
            let j := byte(8, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1888), pj, 8)
            mcopy(pj, byte(8, signs), 8)
        }
        {
            let j := byte(9, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1944), pj, 8)
            mcopy(pj, byte(9, signs), 8)
        }
        {
            let j := byte(10, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1936), pj, 8)
            mcopy(pj, byte(10, signs), 8)
        }
        {
            let j := byte(11, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1928), pj, 8)
            mcopy(pj, byte(11, signs), 8)
        }
        {
            let j := byte(12, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1920), pj, 8)
            mcopy(pj, byte(12, signs), 8)
        }
        {
            let j := byte(13, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1976), pj, 8)
            mcopy(pj, byte(13, signs), 8)
        }
        {
            let j := byte(14, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1968), pj, 8)
            mcopy(pj, byte(14, signs), 8)
        }
        {
            let j := byte(15, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1960), pj, 8)
            mcopy(pj, byte(15, signs), 8)
        }
        {
            let j := byte(16, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1952), pj, 8)
            mcopy(pj, byte(16, signs), 8)
        }
        {
            let j := byte(17, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 2008), pj, 8)
            mcopy(pj, byte(17, signs), 8)
        }
        {
            let j := byte(18, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 2000), pj, 8)
            mcopy(pj, byte(18, signs), 8)
        }
        {
            let j := byte(19, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1992), pj, 8)
            mcopy(pj, byte(19, signs), 8)
        }
        {
            let j := byte(20, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 1984), pj, 8)
            mcopy(pj, byte(20, signs), 8)
        }
        {
            let j := byte(21, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 2040), pj, 8)
            mcopy(pj, byte(21, signs), 8)
        }
        {
            let j := byte(22, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 2032), pj, 8)
            mcopy(pj, byte(22, signs), 8)
        }
        {
            let j := byte(23, samples)
            let pj := add(cb, shl(3, j))
            mcopy(add(cb, 2024), pj, 8)
            mcopy(pj, byte(23, signs), 8)
        }
        pos := add(pos, 24)
    }
    refill := gt(pos, add(p, 135))
    let signsLast := signWord
    {
        let j := byte(0, mload(pos))
        let pj := add(cb, shl(3, xor(j, 3)))
        mcopy(add(cb, 2016), pj, 8)
        mcopy(pj, and(shr(197, signsLast), 8), 8)
    }
}
mstore(cNtt, 64)
