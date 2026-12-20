let table := add(packed, 32)
mcopy(table, add(seed, 32), 3136)
let src := add(seed, 3168)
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
