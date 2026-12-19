if and(n, 1) {
    if eq(n, 5) {
        let w := calldataload(j)
        let x0 := shl(byte(27, w), 1)
        let x1 := shl(byte(28, w), 1)
        let x2 := shl(byte(29, w), 1)
        let x3 := shl(byte(30, w), 1)
        let x4 := shl(byte(31, w), 1)
        let y := shr(8, w)
        curr := and(curr, eq(0x0101010100, and(0x0101010100, xor(w, xor(y, sub(sub(w, y), 0x0101010101))))))
        m := or(or(x0, x1), or(x2, or(x3, x4)))
        valid := curr
        leave
    }
    if eq(n, 7) {
        let w := calldataload(j)
        let x0 := shl(byte(25, w), 1)
        let x1 := shl(byte(26, w), 1)
        let x2 := shl(byte(27, w), 1)
        let x3 := shl(byte(28, w), 1)
        let x4 := shl(byte(29, w), 1)
        let x5 := shl(byte(30, w), 1)
        let x6 := shl(byte(31, w), 1)
        let y := shr(8, w)
        curr := and(curr, eq(0x01010101010100, and(0x01010101010100, xor(w, xor(y, sub(sub(w, y), 0x01010101010101))))))
        m := or(or(x0, or(x1, x2)), or(or(x3, x4), or(x5, x6)))
        valid := curr
        leave
    }
    if eq(n, 9) {
        let w := calldataload(j)
        let x0 := shl(byte(23, w), 1)
        let x1 := shl(byte(24, w), 1)
        let x2 := shl(byte(25, w), 1)
        let x3 := shl(byte(26, w), 1)
        let x4 := shl(byte(27, w), 1)
        let x5 := shl(byte(28, w), 1)
        let x6 := shl(byte(29, w), 1)
        let x7 := shl(byte(30, w), 1)
        let x8 := shl(byte(31, w), 1)
        let y := shr(8, w)
        curr := and(curr, eq(0x010101010101010100, and(0x010101010101010100, xor(w, xor(y, sub(sub(w, y), 0x010101010101010101))))))
        m := or(or(or(x0, x1), or(x2, x3)), or(or(x4, x5), or(x6, or(x7, x8))))
        valid := curr
        leave
    }
    if eq(n, 3) {
        let w := calldataload(j)
        let x0 := shl(byte(29, w), 1)
        let x1 := shl(byte(30, w), 1)
        let x2 := shl(byte(31, w), 1)
        curr := and(curr, and(gt(x1, x0), gt(x2, x1)))
        m := or(x0, or(x1, x2))
        valid := curr
        leave
    }
    if eq(n, 11) {
        let w := calldataload(j)
        let x0 := shl(byte(21, w), 1)
        let x1 := shl(byte(22, w), 1)
        let x2 := shl(byte(23, w), 1)
        let x3 := shl(byte(24, w), 1)
        let x4 := shl(byte(25, w), 1)
        let x5 := shl(byte(26, w), 1)
        let x6 := shl(byte(27, w), 1)
        let x7 := shl(byte(28, w), 1)
        let x8 := shl(byte(29, w), 1)
        let x9 := shl(byte(30, w), 1)
        let x10 := shl(byte(31, w), 1)
        let y := shr(8, w)
        curr := and(curr, eq(0x0101010101010101010100, and(0x0101010101010101010100, xor(w, xor(y, sub(sub(w, y), 0x0101010101010101010101))))))
        m := or(or(or(x0, x1), or(x2, or(x3, x4))), or(or(x5, or(x6, x7)), or(x8, or(x9, x10))))
        valid := curr
        leave
    }
    if eq(n, 1) {
        let w := calldataload(j)
        let x0 := shl(byte(31, w), 1)
        curr := curr
        m := x0
        valid := curr
        leave
    }
    if eq(n, 13) {
        let w := calldataload(j)
        let x0 := shl(byte(19, w), 1)
        let x1 := shl(byte(20, w), 1)
        let x2 := shl(byte(21, w), 1)
        let x3 := shl(byte(22, w), 1)
        let x4 := shl(byte(23, w), 1)
        let x5 := shl(byte(24, w), 1)
        let x6 := shl(byte(25, w), 1)
        let x7 := shl(byte(26, w), 1)
        let x8 := shl(byte(27, w), 1)
        let x9 := shl(byte(28, w), 1)
        let x10 := shl(byte(29, w), 1)
        let x11 := shl(byte(30, w), 1)
        let x12 := shl(byte(31, w), 1)
        let y := shr(8, w)
        curr := and(curr, eq(0x01010101010101010101010100, and(0x01010101010101010101010100, xor(w, xor(y, sub(sub(w, y), 0x01010101010101010101010101))))))
        m := or(or(or(x0, or(x1, x2)), or(x3, or(x4, x5))), or(or(x6, or(x7, x8)), or(or(x9, x10), or(x11, x12))))
        valid := curr
        leave
    }
    let okSlow, maskSlow := slow(sub(add(j, 32), n), add(j, 32), curr)
    curr := okSlow
    m := maskSlow
    valid := curr
    leave
}
if eq(n, 6) {
    let w := calldataload(j)
    let x0 := shl(byte(26, w), 1)
    let x1 := shl(byte(27, w), 1)
    let x2 := shl(byte(28, w), 1)
    let x3 := shl(byte(29, w), 1)
    let x4 := shl(byte(30, w), 1)
    let x5 := shl(byte(31, w), 1)
    let y := shr(8, w)
    curr := and(curr, eq(0x010101010100, and(0x010101010100, xor(w, xor(y, sub(sub(w, y), 0x010101010101))))))
    m := or(or(x0, or(x1, x2)), or(x3, or(x4, x5)))
    valid := curr
    leave
}
if eq(n, 4) {
    let w := calldataload(j)
    let x0 := shl(byte(28, w), 1)
    let x1 := shl(byte(29, w), 1)
    let x2 := shl(byte(30, w), 1)
    let x3 := shl(byte(31, w), 1)
    curr := and(and(curr, gt(x1, x0)), and(gt(x2, x1), gt(x3, x2)))
    m := or(or(x0, x1), or(x2, x3))
    valid := curr
    leave
}
if eq(n, 8) {
    let w := calldataload(j)
    let x0 := shl(byte(24, w), 1)
    let x1 := shl(byte(25, w), 1)
    let x2 := shl(byte(26, w), 1)
    let x3 := shl(byte(27, w), 1)
    let x4 := shl(byte(28, w), 1)
    let x5 := shl(byte(29, w), 1)
    let x6 := shl(byte(30, w), 1)
    let x7 := shl(byte(31, w), 1)
    let y := shr(8, w)
    curr := and(curr, eq(0x0101010101010100, and(0x0101010101010100, xor(w, xor(y, sub(sub(w, y), 0x0101010101010101))))))
    m := or(or(or(x0, x1), or(x2, x3)), or(or(x4, x5), or(x6, x7)))
    valid := curr
    leave
}
if eq(n, 10) {
    let w := calldataload(j)
    let x0 := shl(byte(22, w), 1)
    let x1 := shl(byte(23, w), 1)
    let x2 := shl(byte(24, w), 1)
    let x3 := shl(byte(25, w), 1)
    let x4 := shl(byte(26, w), 1)
    let x5 := shl(byte(27, w), 1)
    let x6 := shl(byte(28, w), 1)
    let x7 := shl(byte(29, w), 1)
    let x8 := shl(byte(30, w), 1)
    let x9 := shl(byte(31, w), 1)
    let y := shr(8, w)
    curr := and(curr, eq(0x01010101010101010100, and(0x01010101010101010100, xor(w, xor(y, sub(sub(w, y), 0x01010101010101010101))))))
    m := or(or(or(x0, x1), or(x2, or(x3, x4))), or(or(x5, x6), or(x7, or(x8, x9))))
    valid := curr
    leave
}
if eq(n, 2) {
    let w := calldataload(j)
    let x0 := shl(byte(30, w), 1)
    let x1 := shl(byte(31, w), 1)
    curr := and(curr, gt(x1, x0))
    m := or(x0, x1)
    valid := curr
    leave
}
if eq(n, 12) {
    let w := calldataload(j)
    let x0 := shl(byte(20, w), 1)
    let x1 := shl(byte(21, w), 1)
    let x2 := shl(byte(22, w), 1)
    let x3 := shl(byte(23, w), 1)
    let x4 := shl(byte(24, w), 1)
    let x5 := shl(byte(25, w), 1)
    let x6 := shl(byte(26, w), 1)
    let x7 := shl(byte(27, w), 1)
    let x8 := shl(byte(28, w), 1)
    let x9 := shl(byte(29, w), 1)
    let x10 := shl(byte(30, w), 1)
    let x11 := shl(byte(31, w), 1)
    let y := shr(8, w)
    curr := and(curr, eq(0x010101010101010101010100, and(0x010101010101010101010100, xor(w, xor(y, sub(sub(w, y), 0x010101010101010101010101))))))
    m := or(or(or(x0, or(x1, x2)), or(x3, or(x4, x5))), or(or(x6, or(x7, x8)), or(x9, or(x10, x11))))
    valid := curr
    leave
}
let okSlow, maskSlow := slow(sub(add(j, 32), n), add(j, 32), curr)
curr := okSlow
m := maskSlow
