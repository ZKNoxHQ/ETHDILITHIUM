let dst := add(image, 32)
let src := add(seed, 32)
mcopy(dst, src, 109)
dst := add(dst, 109)
let templatePtr := add(src, 109)
let recordPtr := add(src, 363)
for {
    let i := 0
} lt(i, 56) {
    i := add(i, 2)
    dst := add(dst, 508)
    recordPtr := add(recordPtr, 36)
} {
    {
        let w := add(sub(mload(templatePtr), mul(0x1000000000003000000000000010000000000030000000000010000000, i)), mul(0, and(i, 1)))
        mstore(dst, w)
        mstore(add(dst, 254), add(w, 0x0fffffffffffd00000000000000fffffffffffd0000000000010000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 32)), mul(0x300000000000100000000000300000000000100000000000300000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 32), w)
        mstore(add(dst, 286), sub(w, 0x2ffffffffffff000000000002ffffffffffff00000000000300000000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 62)), mul(0x100000000000300000000000000000100000000000300000000000001000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 62), w)
        mstore(add(dst, 316), add(w, 0x0fffffffffffd000000000000000000fffffffffffd00000000000001000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 94)), mul(0x30000000000010000000000030000000000010000000000030000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 94), w)
        mstore(add(dst, 348), sub(w, 0x2ffffffffffff000000000002ffffffffffff0000000000030000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 126)), mul(0x100000000000300000000000100000000000300000000000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 126), w)
        mstore(add(dst, 380), add(w, 0x0fffffffffffd000000000000fffffffffffd00000000000000000000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 158)), mul(0x200000000000000000000000000000000000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 158), or(or(w, and(mload(sub(recordPtr, 13)), 0xffffff00000000000000000000000000000000)), and(mload(sub(recordPtr, 26)), 0xffffff)))
        mstore(add(dst, 412), or(or(sub(w, 0x200000000000000000000000000000000000000000000000), and(mload(add(recordPtr, 5)), 0xffffff00000000000000000000000000000000)), and(mload(sub(recordPtr, 8)), 0xffffff)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 190)), mul(0x20000000000000000000000000000000000000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 190), or(or(w, and(mload(sub(recordPtr, 4)), 0xffffff00000000000000000000000000000000000000)), and(mload(sub(recordPtr, 17)), 0xffffff000000)))
        mstore(add(dst, 444), or(or(sub(w, 0x20000000000000000000000000000000000000000000000000), and(mload(add(recordPtr, 14)), 0xffffff00000000000000000000000000000000000000)), and(mload(add(recordPtr, 1)), 0xffffff000000)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 222)), mul(0x20000000000000000000000000000000000000000000000000000000002000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 222), or(or(w, and(mload(add(recordPtr, 8)), 0xffffff00000000000000000000000000000000000000000000000000)), and(mload(sub(recordPtr, 5)), 0xffffff000000000000000000)))
        mstore(add(dst, 476), or(or(sub(w, 0x20000000000000000000000000000000000000000000000000000000002000), and(mload(add(recordPtr, 26)), 0xffffff00000000000000000000000000000000000000000000000000)), and(mload(add(recordPtr, 13)), 0xffffff000000000000000000)))
    }
}
mcopy(dst, recordPtr, sub(mload(image), 14333))
