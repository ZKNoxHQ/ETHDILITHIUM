let dst := add(image, 32)
let src := add(seed, 32)
let directory := sub(add(src, mload(seed)), 48)
for {
    let low := 24
} lt(low, 256) {
    low := add(low, 32)
    directory := add(directory, 6)
} {
    {
        let ptr := add(src, shr(240, mload(directory)))
        mstore8(add(ptr, 2), low)
        mstore8(add(ptr, 6), low)
        mstore8(add(ptr, 10), low)
    }
    {
        let ptr := add(src, shr(240, mload(add(directory, 2))))
        mstore8(ptr, low)
        mstore8(add(ptr, 4), low)
        mstore8(add(ptr, 13), low)
        mstore8(add(ptr, 57), low)
        mstore8(add(ptr, 72), low)
        mstore8(add(ptr, 132), low)
        mstore8(add(ptr, 148), low)
    }
    {
        let ptr := add(src, shr(240, mload(add(directory, 4))))
        mstore8(sub(ptr, 30), low)
        mstore8(sub(ptr, 25), low)
        mstore8(sub(ptr, 7), low)
        mstore8(sub(ptr, 2), low)
    }
}
mcopy(dst, src, 111)
dst := add(dst, 111)
let templatePtr := add(src, 111)
let recordPtr := add(src, 362)
for {
    let i := 0
} lt(i, 62) {
    i := add(i, 2)
    dst := add(dst, 502)
    recordPtr := add(recordPtr, 37)
} {
    {
        let w := add(sub(mload(templatePtr), mul(0x1000000000003000000000000010000000000030000000000010000000, i)), mul(0, and(i, 1)))
        mstore(dst, w)
        mstore(add(dst, 251), add(w, 0x0fffffffffffd00000000000000fffffffffffd0000000000010000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 31)), mul(0x3000000000001000000000003000000000001000000000003000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 31), w)
        mstore(add(dst, 282), sub(w, 0x2ffffffffffff000000000002ffffffffffff000000000003000000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 62)), mul(0x100000000000300000000000000010000000000030000000000000100000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 62), w)
        mstore(add(dst, 313), add(w, 0x0fffffffffffd0000000000000000fffffffffffd0000000000000100000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 94)), mul(0x3000000000001000000000003000000000001000000000003000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 94), w)
        mstore(add(dst, 345), sub(w, 0x2ffffffffffff000000000002ffffffffffff000000000003000000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 126)), mul(0x10000000000030000000000010000000000030000000000000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 126), w)
        mstore(add(dst, 377), add(w, 0x0fffffffffffd000000000000fffffffffffd0000000000000000000000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 158)), mul(0x20000000000000000000000000000000000000000000000000002000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 158), or(w, and(mload(sub(recordPtr, 7)), 0xffffff00000000000000000000000000ffffff000000000000)))
        mstore(add(dst, 409), or(sub(w, 0x20000000000000000000000000000000000000000000000000002000), and(mload(add(recordPtr, 2)), 0xffffff00000000000000000000000000ffffff000000000000)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 189)), mul(0x00, i)), mul(0, and(i, 1)))
        mstore(add(dst, 189), or(w, and(mload(sub(recordPtr, 4)), 0xffffff00000000000000000000000000ffffff000000000000)))
        mstore(add(dst, 440), or(add(w, 0x00), and(mload(add(recordPtr, 5)), 0xffffff00000000000000000000000000ffffff000000000000)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 219)), mul(0x200000000000000000000000000000000000000000000000000000002000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 219), or(w, and(mload(add(recordPtr, 1)), 0xffffff00000000000000000000000000ffffff0000000000000000)))
        mstore(add(dst, 470), or(or(sub(w, 0x200000000000000000000000000000000000000000000000000000002000), and(mload(add(recordPtr, 26)), 0xffffff000000000000000000000000000000000000000000000000)), and(mload(add(recordPtr, 13)), 0xffffff0000000000000000)))
    }
}
let prefix := shr(240, mload(recordPtr))
recordPtr := add(recordPtr, 2)
mcopy(dst, recordPtr, prefix)
dst := add(dst, prefix)
recordPtr := add(recordPtr, prefix)
for {
    let lane := 6
} gt(lane, 0) {
    lane := sub(lane, 1)
    dst := add(dst, 327)
    recordPtr := add(recordPtr, 104)
} {
    mcopy(dst, sub(dst, 327), 327)
    mstore8(add(dst, 11), lane)
    mstore8(add(dst, 17), lane)
    mstore8(add(dst, 21), lane)
    mstore8(add(dst, 27), lane)
    mstore8(add(dst, 31), lane)
    mstore8(add(dst, 35), lane)
    mstore8(add(dst, 45), lane)
    mstore8(add(dst, 113), lane)
    mstore8(add(dst, 200), lane)
    mstore8(add(dst, 205), lane)
    mstore8(add(dst, 223), lane)
    mstore8(add(dst, 228), lane)
    mstore8(add(dst, 270), lane)
    mstore8(add(dst, 302), lane)
    mstore8(add(dst, 312), lane)
    mstore8(add(dst, 324), lane)
    mcopy(add(dst, 2), recordPtr, 8)
    mcopy(add(dst, 56), add(recordPtr, 8), 8)
    mcopy(add(dst, 67), add(recordPtr, 16), 8)
    mcopy(add(dst, 85), add(recordPtr, 24), 8)
    mcopy(add(dst, 96), add(recordPtr, 32), 8)
    mcopy(add(dst, 128), add(recordPtr, 40), 8)
    mcopy(add(dst, 139), add(recordPtr, 48), 8)
    mcopy(add(dst, 157), add(recordPtr, 56), 8)
    mcopy(add(dst, 168), add(recordPtr, 64), 8)
    mcopy(add(dst, 242), add(recordPtr, 72), 8)
    mcopy(add(dst, 253), add(recordPtr, 80), 8)
    mcopy(add(dst, 274), add(recordPtr, 88), 8)
    mcopy(add(dst, 285), add(recordPtr, 96), 8)
}
dst := sub(dst, 26)
mcopy(dst, recordPtr, sub(add(add(image, 32), mload(image)), dst))
