let dst := add(image, 32)
let src := add(seed, 32)
mcopy(dst, src, 111)
dst := add(dst, 111)
let templatePtr := add(src, 111)
let recordPtr := add(src, 411)
for {
    let i := 0
} lt(i, 56) {
    i := add(i, 2)
    dst := add(dst, 600)
    recordPtr := add(recordPtr, 36)
} {
    {
        let w := add(sub(mload(templatePtr), mul(0x1000000000003000000000000010000000000030000000000010000000, i)), mul(0, and(i, 1)))
        mstore(dst, w)
        mstore(add(dst, 300), add(w, 0x0fffffffffffd00000000000000fffffffffffd0000000000010000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 31)), mul(0x3000000000001000000000003000000000001000000000003000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 31), w)
        mstore(add(dst, 331), sub(w, 0x2ffffffffffff000000000002ffffffffffff000000000003000000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 63)), mul(0x10000000000030000000000010000000000030000000000010000000000030, i)), mul(0, and(i, 1)))
        mstore(add(dst, 63), w)
        mstore(add(dst, 363), add(w, 0x0fffffffffffd000000000000fffffffffffd000000000000fffffffffffd0))
    }
    {
        let w := add(sub(mload(add(templatePtr, 95)), mul(0x100000000000300000000000001000000000003000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 95), w)
        mstore(add(dst, 395), add(w, 0x0fffffffffffd00000000000000fffffffffffd000000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 127)), mul(0x10000000000030000000000010000000000030000000000010000000000030, i)), mul(0, and(i, 1)))
        mstore(add(dst, 127), w)
        mstore(add(dst, 427), add(w, 0x0fffffffffffd000000000000fffffffffffd000000000000fffffffffffd0))
    }
    {
        let w := add(sub(mload(add(templatePtr, 159)), mul(0x100000000000300000000000100000000000300000000000100000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 159), w)
        mstore(add(dst, 459), add(w, 0x0fffffffffffd000000000000fffffffffffd00000000000100000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 191)), mul(0x3000000000000000000000000000000000000000200000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 191), or(w, and(mload(sub(recordPtr, 28)), 0xffffff00)))
        mstore(add(dst, 491), or(sub(w, 0x3000000000000000000000000000000000000000200000000000000000), and(mload(sub(recordPtr, 10)), 0xffffff00)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 223)), mul(0x2000000000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 223), or(or(w, and(mload(sub(recordPtr, 9)), 0xffffff0000000000000000000000000000000000)), and(mload(sub(recordPtr, 18)), 0xffffff0000000000)))
        mstore(add(dst, 523), or(or(sub(w, 0x2000000000000000000000), and(mload(add(recordPtr, 9)), 0xffffff0000000000000000000000000000000000)), and(mload(recordPtr), 0xffffff0000000000)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 255)), mul(0x2000000000000000000000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 255), or(or(w, and(mload(add(recordPtr, 1)), 0xffffff000000000000000000000000000000000000000000)), and(mload(sub(recordPtr, 6)), 0xffffff0000000000000000000000)))
        mstore(add(dst, 555), or(or(sub(w, 0x2000000000000000000000000000000000), and(mload(add(recordPtr, 19)), 0xffffff000000000000000000000000000000000000000000)), and(mload(add(recordPtr, 12)), 0xffffff0000000000000000000000)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 268)), mul(0x200000000000000000000000000000000000000000000000000000002000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 268), or(or(w, and(mload(add(recordPtr, 7)), 0xffffff000000000000000000000000000000000000000000000000)), and(mload(sub(recordPtr, 6)), 0xffffff0000000000000000)))
        mstore(add(dst, 568), or(or(sub(w, 0x200000000000000000000000000000000000000000000000000000002000), and(mload(add(recordPtr, 25)), 0xffffff000000000000000000000000000000000000000000000000)), and(mload(add(recordPtr, 12)), 0xffffff0000000000000000)))
    }
}
mcopy(dst, recordPtr, sub(mload(image), 16911))
