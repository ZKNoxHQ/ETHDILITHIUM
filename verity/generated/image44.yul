let dst := add(image, 32)
let src := add(seed, 32)
mcopy(dst, src, 109)
dst := add(dst, 109)
let templatePtr := add(src, 109)
let recordPtr := add(src, 339)
for {
    let i := 0
} lt(i, 56) {
    i := add(i, 2)
    dst := add(dst, 460)
    recordPtr := add(recordPtr, 36)
} {
    {
        let w := add(sub(mload(templatePtr), mul(0x1000000000003000000000000010000000000030000000000010000000, i)), mul(0, and(i, 1)))
        mstore(dst, w)
        mstore(add(dst, 230), add(w, 0x0fffffffffffd00000000000000fffffffffffd0000000000010000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 32)), mul(0x300000000000100000000000300000000000100000000000300000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 32), w)
        mstore(add(dst, 262), sub(w, 0x2ffffffffffff000000000002ffffffffffff00000000000300000000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 64)), mul(0x1000000000003000000000000010000000000030000000000010000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 64), w)
        mstore(add(dst, 294), add(w, 0x0fffffffffffd00000000000000fffffffffffd0000000000010000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 96)), mul(0x300000000000100000000000300000000000100000000000300000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 96), w)
        mstore(add(dst, 326), sub(w, 0x2ffffffffffff000000000002ffffffffffff00000000000300000000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 128)), mul(0x200000000000000000000000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 128), or(w, and(mload(sub(recordPtr, 19)), 0xffffff00000000000000000000)))
        mstore(add(dst, 358), or(sub(w, 0x200000000000000000000000000000000000), and(mload(sub(recordPtr, 1)), 0xffffff00000000000000000000)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 160)), mul(0x20000000000000000000000000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 160), or(or(w, and(mload(recordPtr), 0xffffff0000000000000000000000000000000000000000000000000000)), and(mload(sub(recordPtr, 10)), 0xffffff00000000000000000000000000)))
        mstore(add(dst, 390), or(or(sub(w, 0x20000000000000000000000000000000000000), and(mload(add(recordPtr, 18)), 0xffffff0000000000000000000000000000000000000000000000000000)), and(mload(add(recordPtr, 8)), 0xffffff00000000000000000000000000)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 192)), mul(0x20000000000000000000000000000000000000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 192), or(or(or(w, and(mload(add(recordPtr, 9)), 0xffffff0000000000000000000000000000000000000000000000000000000000)), and(mload(add(recordPtr, 2)), 0xffffff00000000000000000000000000000000000000)), and(mload(sub(recordPtr, 11)), 0xffffff000000)))
        mstore(add(dst, 422), or(or(or(sub(w, 0x20000000000000000000000000000000000000000000000000), and(mload(add(recordPtr, 27)), 0xffffff0000000000000000000000000000000000000000000000000000000000)), and(mload(add(recordPtr, 20)), 0xffffff00000000000000000000000000000000000000)), and(mload(add(recordPtr, 7)), 0xffffff000000)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 198)), mul(0x20000000000000000000000000000000000000000000000000000000002000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 198), or(or(w, and(mload(add(recordPtr, 8)), 0xffffff00000000000000000000000000000000000000000000000000)), and(mload(sub(recordPtr, 5)), 0xffffff000000000000000000)))
        mstore(add(dst, 428), or(or(sub(w, 0x20000000000000000000000000000000000000000000000000000000002000), and(mload(add(recordPtr, 26)), 0xffffff00000000000000000000000000000000000000000000000000)), and(mload(add(recordPtr, 13)), 0xffffff000000000000000000)))
    }
}
mcopy(dst, recordPtr, sub(mload(image), 12989))
