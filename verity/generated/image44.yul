let dst := add(image, 32)
let src := add(seed, 32)
mcopy(dst, src, 109)
dst := add(dst, 109)
let templatePtr := add(src, 109)
let recordPtr := add(src, 339)
for {
    let i := 0
} lt(i, 56) {
    i := add(i, 1)
    dst := add(dst, 230)
    recordPtr := add(recordPtr, 18)
} {
    mstore(dst, add(sub(mload(templatePtr), mul(0x1000000000003000000000000010000000000030000000000010000000, i)), mul(0x2000000000000000000000000020000000000000000000000020000000, and(i, 1))))
    mstore(add(dst, 32), add(sub(mload(add(templatePtr, 32)), mul(0x300000000000100000000000300000000000100000000000300000000000, i)), mul(0x200000000000000000000000200000000000000000000000, and(i, 1))))
    mstore(add(dst, 64), add(sub(mload(add(templatePtr, 64)), mul(0x1000000000003000000000000010000000000030000000000010000000, i)), mul(0x2000000000000000000000000020000000000000000000000020000000, and(i, 1))))
    mstore(add(dst, 96), add(sub(mload(add(templatePtr, 96)), mul(0x300000000000100000000000300000000000100000000000300000000000, i)), mul(0x200000000000000000000000200000000000000000000000, and(i, 1))))
    mstore(add(dst, 128), or(add(sub(mload(add(templatePtr, 128)), mul(0x200000000000000000000000000000000000, i)), mul(0x00, and(i, 1))), and(mload(sub(recordPtr, 19)), 0xffffff00000000000000000000)))
    mstore(add(dst, 160), or(or(add(sub(mload(add(templatePtr, 160)), mul(0x20000000000000000000000000000000000000, i)), mul(0x00, and(i, 1))), and(mload(recordPtr), 0xffffff0000000000000000000000000000000000000000000000000000)), and(mload(sub(recordPtr, 10)), 0xffffff00000000000000000000000000)))
    mstore(add(dst, 192), or(or(or(add(sub(mload(add(templatePtr, 192)), mul(0x20000000000000000000000000000000000000000000000000, i)), mul(0x00, and(i, 1))), and(mload(add(recordPtr, 9)), 0xffffff0000000000000000000000000000000000000000000000000000000000)), and(mload(add(recordPtr, 2)), 0xffffff00000000000000000000000000000000000000)), and(mload(sub(recordPtr, 11)), 0xffffff000000)))
    mstore(add(dst, 198), or(or(add(sub(mload(add(templatePtr, 198)), mul(0x20000000000000000000000000000000000000000000000000000000002000, i)), mul(0x00, and(i, 1))), and(mload(add(recordPtr, 8)), 0xffffff00000000000000000000000000000000000000000000000000)), and(mload(sub(recordPtr, 5)), 0xffffff000000000000000000)))
}
mcopy(dst, recordPtr, sub(mload(image), 12989))
