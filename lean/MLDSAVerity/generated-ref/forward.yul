mstore(0, 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000)
mstore(32, 0x01000000000000000000000000010000000000)
let table := add(packed, 32)
mcopy(table, add(seed, 32), 3248)
let src := add(seed, 3504)
let fields := add(seed, 3282)
for {
    let lane := 6
} gt(lane, 2) {
    lane := sub(lane, 1)
    fields := add(fields, 54)
} {
    let row := add(src, shr(240, mload(sub(fields, 2))))
    mstore8(add(row, 6), lane)
    mstore8(add(row, 43), lane)
    mstore8(add(row, 69), lane)
    mstore8(add(row, 106), lane)
    mstore8(add(row, 196), lane)
    mstore8(add(row, 233), lane)
    mstore8(add(row, 259), lane)
    mstore8(add(row, 296), add(lane, 1))
    mcopy(add(row, 47), fields, 8)
    mcopy(add(row, 112), add(fields, 8), 8)
    mcopy(add(row, 123), add(fields, 16), 8)
    mcopy(add(row, 154), add(fields, 24), 8)
    mcopy(add(row, 165), add(fields, 32), 8)
    mcopy(add(row, 237), fields, 8)
    mcopy(add(row, 302), add(fields, 32), 8)
    mcopy(add(row, 313), add(fields, 24), 8)
    mcopy(add(row, 371), add(fields, 16), 8)
    mcopy(add(row, 382), add(fields, 8), 8)
    mcopy(add(row, 143), add(fields, 40), 2)
    mcopy(add(row, 149), add(fields, 42), 2)
    mcopy(add(row, 185), add(fields, 44), 2)
    mcopy(add(row, 191), add(fields, 46), 2)
    mcopy(add(row, 360), add(fields, 48), 2)
    mcopy(add(row, 366), add(fields, 50), 2)
}
for {
    let descriptor := add(seed, 3496)
} lt(descriptor, src) {
    descriptor := add(descriptor, 4)
} {
    let cursor := add(src, shr(240, mload(descriptor)))
    let limit := add(src, shr(240, mload(add(descriptor, 2))))
    let saved := mload(limit)
    let w := mload(cursor)
    for {
        cursor := add(cursor, 18)
    } lt(cursor, limit) {
        cursor := add(cursor, 18)
    } {
        let wrap := shl(134, iszero(and(w, 0x1f00000000000000000000000000000000)))
        w := add(add(w, 0x0100000000fffffffffffffff800000000000000000000000000000000), wrap)
        mstore(cursor, w)
    }
    mstore(limit, saved)
}
let selection := mload(0)
let factor := mload(32)
let dst := add(image, 32)
for {
    let base := 0x0206610bd0
} gt(base, 0x02066100f0) {
    base := sub(base, 48)
} {
    let n := shr(240, mload(src))
    src := add(src, 2)
    mcopy(dst, src, n)
    dst := add(dst, n)
    src := add(src, n)
    let link := mload(src)
    mstore(dst, or(and(mul(shr(144, mload(table)), factor), selection), add(base, 32)))
    mstore(add(dst, 32), link)
    mstore(add(dst, 36), or(and(mul(shr(144, mload(add(table, 14))), factor), selection), add(base, 24)))
    mstore(add(dst, 68), link)
    mstore(add(dst, 74), 0x527a)
    mstore(add(dst, 72), or(and(mul(shr(144, mload(add(table, 28))), factor), selection), add(base, 8)))
    mstore(add(dst, 106), or(and(mul(shr(144, mload(add(table, 42))), factor), selection), base))
    table := add(table, 56)
    src := add(src, 4)
    dst := add(dst, 138)
}
