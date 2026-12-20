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
mcopy(dst, src, 109)
dst := add(dst, 109)
let templatePtr := add(src, 109)
let recordPtr := add(src, 363)
for {
    let i := 0
} lt(i, 62) {
    i := add(i, 2)
    dst := add(dst, 508)
    recordPtr := add(recordPtr, 37)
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
        mstore(add(dst, 158), or(w, and(mload(sub(recordPtr, 13)), 0xffffff00000000000000000000000000ffffff)))
        mstore(add(dst, 412), or(sub(w, 0x200000000000000000000000000000000000000000000000), and(mload(sub(recordPtr, 4)), 0xffffff00000000000000000000000000ffffff)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 190)), mul(0x20000000000000000000000000000000000000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 190), or(w, and(mload(sub(recordPtr, 7)), 0xffffff00000000000000000000000000ffffff000000)))
        mstore(add(dst, 444), or(sub(w, 0x20000000000000000000000000000000000000000000000000), and(mload(add(recordPtr, 2)), 0xffffff00000000000000000000000000ffffff000000)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 222)), mul(0x20000000000000000000000000000000000000000000000000000000002000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 222), or(w, and(mload(add(recordPtr, 2)), 0xffffff00000000000000000000000000ffffff000000000000000000)))
        mstore(add(dst, 476), or(or(sub(w, 0x20000000000000000000000000000000000000000000000000000000002000), and(mload(add(recordPtr, 27)), 0xffffff00000000000000000000000000000000000000000000000000)), and(mload(add(recordPtr, 14)), 0xffffff000000000000000000)))
    }
}
let prefix := shr(240, mload(recordPtr))
recordPtr := add(recordPtr, 2)
mcopy(dst, recordPtr, prefix)
dst := add(dst, prefix)
recordPtr := add(recordPtr, prefix)
for {
    let lane := 6
} gt(lane, 1) {
    lane := sub(lane, 1)
    dst := add(dst, 314)
    recordPtr := add(recordPtr, 56)
} {
    mcopy(dst, sub(dst, 314), 314)
    mstore8(add(dst, 11), lane)
    mstore8(add(dst, 17), lane)
    mstore8(add(dst, 45), lane)
    mstore8(add(dst, 49), lane)
    mstore8(add(dst, 55), lane)
    mstore8(add(dst, 81), lane)
    mstore8(add(dst, 87), lane)
    mstore8(add(dst, 93), lane)
    mstore8(add(dst, 195), lane)
    mstore8(add(dst, 200), lane)
    mstore8(add(dst, 219), lane)
    mstore8(add(dst, 279), lane)
    mstore8(add(dst, 284), lane)
    mstore8(add(dst, 291), lane)
    mstore8(add(dst, 299), lane)
    mstore8(add(dst, 311), lane)
    mcopy(add(dst, 2), recordPtr, 8)
    mcopy(add(dst, 25), add(recordPtr, 8), 8)
    mcopy(add(dst, 63), add(recordPtr, 16), 8)
    mcopy(add(dst, 101), add(recordPtr, 24), 8)
    mcopy(add(dst, 121), add(recordPtr, 32), 8)
    mcopy(add(dst, 143), add(recordPtr, 40), 8)
    mcopy(add(dst, 165), add(recordPtr, 48), 8)
    mcopy(add(dst, 229), add(recordPtr, 48), 8)
    mcopy(add(dst, 249), add(recordPtr, 32), 8)
}
let limit := sub(add(add(image, 32), mload(image)), 43)
let rows := sub(limit, 516)
mcopy(dst, recordPtr, sub(rows, dst))
recordPtr := add(recordPtr, sub(rows, dst))
let word := mload(sub(rows, 43))
let fixedPart := shr(16, shl(16, mload(sub(rows, 11))))
let shifts := shl(64, 0x031b0a1c061c021c021b0b1c071c031c011b0c1c081c041c)
for {
} lt(rows, limit) {
    rows := add(rows, 43)
} {
    word := add(word, 0x08000000800000000000800000000000008000000000008000000000000000)
    mstore(rows, word)
    mstore(add(rows, 32), or(shl(240, shr(240, shifts)), fixedPart))
    shifts := shl(16, shifts)
}
mcopy(limit, recordPtr, 43)
