let table := add(packed, 32)
mcopy(table, add(seed, 32), 3136)
let src := add(seed, 3392)
let fields := add(seed, 3170)
for {
    let lane := 6
} gt(lane, 2) {
    lane := sub(lane, 1)
    fields := add(fields, 54)
} {
    let row := add(src, shr(240, mload(sub(fields, 2))))
    mstore8(add(row, 2), lane)
    mstore8(add(row, 7), lane)
    mstore8(add(row, 33), lane)
    mstore8(add(row, 38), lane)
    mstore8(add(row, 128), lane)
    mstore8(add(row, 133), lane)
    mstore8(add(row, 159), lane)
    mstore8(add(row, 164), add(lane, 1))
    mcopy(add(row, 11), fields, 8)
    mcopy(add(row, 44), add(fields, 8), 8)
    mcopy(add(row, 55), add(fields, 16), 8)
    mcopy(add(row, 86), add(fields, 24), 8)
    mcopy(add(row, 97), add(fields, 32), 8)
    mcopy(add(row, 137), fields, 8)
    mcopy(add(row, 170), add(fields, 32), 8)
    mcopy(add(row, 181), add(fields, 24), 8)
    mcopy(add(row, 212), add(fields, 16), 8)
    mcopy(add(row, 223), add(fields, 8), 8)
    mcopy(add(row, 75), add(fields, 40), 2)
    mcopy(add(row, 81), add(fields, 42), 2)
    mcopy(add(row, 117), add(fields, 44), 2)
    mcopy(add(row, 123), add(fields, 46), 2)
    mcopy(add(row, 201), add(fields, 48), 2)
    mcopy(add(row, 207), add(fields, 50), 2)
}
for {
    let descriptor := add(seed, 3384)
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
let dst := add(image, 32)
for {
    let base := 0x0206610bd0
} gt(base, 0x0206610150) {
    base := sub(base, 48)
} {
    let n := shr(240, mload(src))
    src := add(src, 2)
    mcopy(dst, src, n)
    dst := add(dst, n)
    src := add(src, n)
    let link := or(shl(224, 0x5200817a), shl(240, byte(0, mload(src))))
    mstore(dst, or(and(mul(shr(144, mload(table)), 0x01000000000000000000000000010000000000), 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000), add(base, 32)))
    mstore(add(dst, 32), link)
    mstore(add(dst, 36), or(and(mul(shr(144, mload(add(table, 14))), 0x01000000000000000000000000010000000000), 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000), add(base, 24)))
    mstore(add(dst, 68), link)
    mstore(add(dst, 72), or(and(mul(shr(144, mload(add(table, 28))), 0x01000000000000000000000000010000000000), 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000), add(base, 8)))
    mstore(add(dst, 104), shl(240, 0x527a))
    mstore(add(dst, 106), or(and(mul(shr(144, mload(add(table, 42))), 0x01000000000000000000000000010000000000), 0xffffff0000000000ffffff0000000000ffffff0000000000ffffff0000000000), base))
    table := add(table, 56)
    src := add(src, 1)
    dst := add(dst, 138)
}
