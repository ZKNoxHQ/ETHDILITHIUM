let dst := add(image, 32)
let src := add(seed, 32)
mcopy(dst, src, 111)
dst := add(dst, 111)
let templatePtr := add(src, 111)
let recordPtr := add(src, 411)
for {
    let i := 0
} lt(i, 56) {
    i := add(i, 1)
    dst := add(dst, 300)
    recordPtr := add(recordPtr, 18)
} {
    mstore(dst, add(sub(mload(templatePtr), mul(0x1000000000003000000000000010000000000030000000000010000000, i)), mul(0x2000000000000000000000000020000000000000000000000020000000, and(i, 1))))
    mstore(add(dst, 31), add(sub(mload(add(templatePtr, 31)), mul(0x3000000000001000000000003000000000001000000000003000000000, i)), mul(0x2000000000000000000000002000000000000000000000, and(i, 1))))
    mstore(add(dst, 63), add(sub(mload(add(templatePtr, 63)), mul(0x10000000000030000000000010000000000030000000000010000000000030, i)), mul(0x20000000000000000000000020000000000000000000000020000000000000, and(i, 1))))
    mstore(add(dst, 95), add(sub(mload(add(templatePtr, 95)), mul(0x100000000000300000000000001000000000003000000000, i)), mul(0x200000000000000000000000002000000000000000000000, and(i, 1))))
    mstore(add(dst, 127), add(sub(mload(add(templatePtr, 127)), mul(0x10000000000030000000000010000000000030000000000010000000000030, i)), mul(0x20000000000000000000000020000000000000000000000020000000000000, and(i, 1))))
    mstore(add(dst, 159), add(sub(mload(add(templatePtr, 159)), mul(0x100000000000300000000000100000000000300000000000100000, i)), mul(0x200000000000000000000000200000000000000000000000200000, and(i, 1))))
    mstore(add(dst, 191), or(add(sub(mload(add(templatePtr, 191)), mul(0x3000000000000000000000000000000000000000200000000000000000, i)), mul(0x00, and(i, 1))), and(mload(sub(recordPtr, 28)), 0xffffff00)))
    mstore(add(dst, 223), or(or(add(sub(mload(add(templatePtr, 223)), mul(0x2000000000000000000000, i)), mul(0x00, and(i, 1))), and(mload(sub(recordPtr, 9)), 0xffffff0000000000000000000000000000000000)), and(mload(sub(recordPtr, 18)), 0xffffff0000000000)))
    mstore(add(dst, 255), or(or(add(sub(mload(add(templatePtr, 255)), mul(0x2000000000000000000000000000000000, i)), mul(0x00, and(i, 1))), and(mload(add(recordPtr, 1)), 0xffffff000000000000000000000000000000000000000000)), and(mload(sub(recordPtr, 6)), 0xffffff0000000000000000000000)))
    mstore(add(dst, 268), or(or(add(sub(mload(add(templatePtr, 268)), mul(0x200000000000000000000000000000000000000000000000000000002000, i)), mul(0x00, and(i, 1))), and(mload(add(recordPtr, 7)), 0xffffff000000000000000000000000000000000000000000000000)), and(mload(sub(recordPtr, 6)), 0xffffff0000000000000000)))
}
mcopy(dst, recordPtr, sub(mload(image), 16911))
