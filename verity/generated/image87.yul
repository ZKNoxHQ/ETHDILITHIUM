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
        mstore8(add(ptr, 15), low)
        mstore8(add(ptr, 19), low)
        mstore8(add(ptr, 28), low)
    }
    {
        let ptr := add(src, shr(240, mload(add(directory, 2))))
        mstore8(ptr, low)
        mstore8(add(ptr, 7), low)
    }
    {
        let ptr := add(src, shr(240, mload(add(directory, 4))))
        mstore8(sub(ptr, 69), low)
        mstore8(sub(ptr, 61), low)
        mstore8(sub(ptr, 22), low)
        mstore8(sub(ptr, 17), low)
        mstore8(sub(ptr, 7), low)
        mstore8(sub(ptr, 2), low)
    }
}
mcopy(dst, src, 111)
dst := add(dst, 111)
let templatePtr := add(src, 111)
let recordPtr := add(src, 411)
for {
    let i := 0
} lt(i, 62) {
    i := add(i, 2)
    dst := add(dst, 600)
    recordPtr := add(recordPtr, 37)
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
        mstore(add(dst, 191), w)
        mstore(add(dst, 491), sub(w, 0x3000000000000000000000000000000000000000200000000000000000))
    }
    {
        let w := add(sub(mload(add(templatePtr, 219)), mul(0x20000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 219), or(w, and(mload(recordPtr), 0xffffff00000000000000000000000000ffffff00000000000000000000000000)))
        mstore(add(dst, 519), or(sub(w, 0x20000000000000), and(mload(add(recordPtr, 9)), 0xffffff00000000000000000000000000ffffff00000000000000000000000000)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 247)), mul(0x200000000000000000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 247), or(w, and(mload(add(recordPtr, 3)), 0xffffff00000000000000000000000000ffffff00000000000000000000000000)))
        mstore(add(dst, 547), or(sub(w, 0x200000000000000000), and(mload(add(recordPtr, 12)), 0xffffff00000000000000000000000000ffffff00000000000000000000000000)))
    }
    {
        let w := add(sub(mload(add(templatePtr, 268)), mul(0x200000000000000000000000000000000000000000000000000000002000, i)), mul(0, and(i, 1)))
        mstore(add(dst, 268), or(w, and(mload(add(recordPtr, 1)), 0xffffff00000000000000000000000000ffffff0000000000000000)))
        mstore(add(dst, 568), or(or(sub(w, 0x200000000000000000000000000000000000000000000000000000002000), and(mload(add(recordPtr, 26)), 0xffffff000000000000000000000000000000000000000000000000)), and(mload(add(recordPtr, 13)), 0xffffff0000000000000000)))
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
    dst := add(dst, 334)
    recordPtr := add(recordPtr, 104)
} {
    mcopy(dst, sub(dst, 334), 334)
    mstore8(add(dst, 11), lane)
    mstore8(add(dst, 17), lane)
    mstore8(add(dst, 23), lane)
    mstore8(add(dst, 33), lane)
    mstore8(add(dst, 103), lane)
    mstore8(add(dst, 109), lane)
    mstore8(add(dst, 115), lane)
    mstore8(add(dst, 125), lane)
    mstore8(add(dst, 209), lane)
    mstore8(add(dst, 214), lane)
    mstore8(add(dst, 231), lane)
    mstore8(add(dst, 236), lane)
    mstore8(add(dst, 277), lane)
    mstore8(add(dst, 309), lane)
    mstore8(add(dst, 319), lane)
    mstore8(add(dst, 331), lane)
    mcopy(add(dst, 2), recordPtr, 8)
    mcopy(add(dst, 44), add(recordPtr, 8), 8)
    mcopy(add(dst, 55), add(recordPtr, 16), 8)
    mcopy(add(dst, 73), add(recordPtr, 24), 8)
    mcopy(add(dst, 84), add(recordPtr, 32), 8)
    mcopy(add(dst, 136), add(recordPtr, 40), 8)
    mcopy(add(dst, 147), add(recordPtr, 48), 8)
    mcopy(add(dst, 165), add(recordPtr, 56), 8)
    mcopy(add(dst, 176), add(recordPtr, 64), 8)
    mcopy(add(dst, 249), add(recordPtr, 72), 8)
    mcopy(add(dst, 260), add(recordPtr, 80), 8)
    mcopy(add(dst, 281), add(recordPtr, 88), 8)
    mcopy(add(dst, 292), add(recordPtr, 96), 8)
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
