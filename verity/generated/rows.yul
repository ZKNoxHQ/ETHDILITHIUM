let m := 0
let n := sub(end, j)
switch lt(n, 7)
case 0x00000001 {
    switch n
    case 0x00000006 {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        let x2 := shl(byte(2, w), 1)
        let x3 := shl(byte(3, w), 1)
        let x4 := shl(byte(4, w), 1)
        let x5 := shl(byte(5, w), 1)
        let x := shr(208, w)
        let y := shr(8, x)
        curr := and(curr, eq(0x010101010100, and(0x010101010100, xor(x, xor(y, sub(sub(x, y), 0x010101010101))))))
        m := or(or(x0, or(x1, x2)), or(x3, or(x4, x5)))
    }
    case 0x00000005 {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        let x2 := shl(byte(2, w), 1)
        let x3 := shl(byte(3, w), 1)
        let x4 := shl(byte(4, w), 1)
        let x := shr(216, w)
        let y := shr(8, x)
        curr := and(curr, eq(0x0101010100, and(0x0101010100, xor(x, xor(y, sub(sub(x, y), 0x0101010101))))))
        m := or(or(x0, x1), or(x2, or(x3, x4)))
    }
    case 0x00000004 {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        let x2 := shl(byte(2, w), 1)
        let x3 := shl(byte(3, w), 1)
        curr := and(and(curr, gt(x1, x0)), and(gt(x2, x1), gt(x3, x2)))
        m := or(or(x0, x1), or(x2, x3))
    }
    case 0x00000003 {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        let x2 := shl(byte(2, w), 1)
        curr := and(curr, and(gt(x1, x0), gt(x2, x1)))
        m := or(x0, or(x1, x2))
    }
    case 0x00000002 {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        curr := and(curr, gt(x1, x0))
        m := or(x0, x1)
    }
    case 0x00000001 {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        curr := curr
        m := x0
    }
    default {
        let okSlow, maskSlow := slow(j, end, curr)
        curr := okSlow
        m := maskSlow
    }
}
default {
    switch n
    case 0x00000007 {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        let x2 := shl(byte(2, w), 1)
        let x3 := shl(byte(3, w), 1)
        let x4 := shl(byte(4, w), 1)
        let x5 := shl(byte(5, w), 1)
        let x6 := shl(byte(6, w), 1)
        let x := shr(200, w)
        let y := shr(8, x)
        curr := and(curr, eq(0x01010101010100, and(0x01010101010100, xor(x, xor(y, sub(sub(x, y), 0x01010101010101))))))
        m := or(or(x0, or(x1, x2)), or(or(x3, x4), or(x5, x6)))
    }
    case 0x00000008 {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        let x2 := shl(byte(2, w), 1)
        let x3 := shl(byte(3, w), 1)
        let x4 := shl(byte(4, w), 1)
        let x5 := shl(byte(5, w), 1)
        let x6 := shl(byte(6, w), 1)
        let x7 := shl(byte(7, w), 1)
        let x := shr(192, w)
        let y := shr(8, x)
        curr := and(curr, eq(0x0101010101010100, and(0x0101010101010100, xor(x, xor(y, sub(sub(x, y), 0x0101010101010101))))))
        m := or(or(or(x0, x1), or(x2, x3)), or(or(x4, x5), or(x6, x7)))
    }
    case 0x00000009 {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        let x2 := shl(byte(2, w), 1)
        let x3 := shl(byte(3, w), 1)
        let x4 := shl(byte(4, w), 1)
        let x5 := shl(byte(5, w), 1)
        let x6 := shl(byte(6, w), 1)
        let x7 := shl(byte(7, w), 1)
        let x8 := shl(byte(8, w), 1)
        let x := shr(184, w)
        let y := shr(8, x)
        curr := and(curr, eq(0x010101010101010100, and(0x010101010101010100, xor(x, xor(y, sub(sub(x, y), 0x010101010101010101))))))
        m := or(or(or(x0, x1), or(x2, x3)), or(or(x4, x5), or(x6, or(x7, x8))))
    }
    case 0x0000000a {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        let x2 := shl(byte(2, w), 1)
        let x3 := shl(byte(3, w), 1)
        let x4 := shl(byte(4, w), 1)
        let x5 := shl(byte(5, w), 1)
        let x6 := shl(byte(6, w), 1)
        let x7 := shl(byte(7, w), 1)
        let x8 := shl(byte(8, w), 1)
        let x9 := shl(byte(9, w), 1)
        let x := shr(176, w)
        let y := shr(8, x)
        curr := and(curr, eq(0x01010101010101010100, and(0x01010101010101010100, xor(x, xor(y, sub(sub(x, y), 0x01010101010101010101))))))
        m := or(or(or(x0, x1), or(x2, or(x3, x4))), or(or(x5, x6), or(x7, or(x8, x9))))
    }
    case 0x0000000b {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        let x2 := shl(byte(2, w), 1)
        let x3 := shl(byte(3, w), 1)
        let x4 := shl(byte(4, w), 1)
        let x5 := shl(byte(5, w), 1)
        let x6 := shl(byte(6, w), 1)
        let x7 := shl(byte(7, w), 1)
        let x8 := shl(byte(8, w), 1)
        let x9 := shl(byte(9, w), 1)
        let x10 := shl(byte(10, w), 1)
        let x := shr(168, w)
        let y := shr(8, x)
        curr := and(curr, eq(0x0101010101010101010100, and(0x0101010101010101010100, xor(x, xor(y, sub(sub(x, y), 0x0101010101010101010101))))))
        m := or(or(or(x0, x1), or(x2, or(x3, x4))), or(or(x5, or(x6, x7)), or(x8, or(x9, x10))))
    }
    case 0x0000000c {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        let x2 := shl(byte(2, w), 1)
        let x3 := shl(byte(3, w), 1)
        let x4 := shl(byte(4, w), 1)
        let x5 := shl(byte(5, w), 1)
        let x6 := shl(byte(6, w), 1)
        let x7 := shl(byte(7, w), 1)
        let x8 := shl(byte(8, w), 1)
        let x9 := shl(byte(9, w), 1)
        let x10 := shl(byte(10, w), 1)
        let x11 := shl(byte(11, w), 1)
        let x := shr(160, w)
        let y := shr(8, x)
        curr := and(curr, eq(0x010101010101010101010100, and(0x010101010101010101010100, xor(x, xor(y, sub(sub(x, y), 0x010101010101010101010101))))))
        m := or(or(or(x0, or(x1, x2)), or(x3, or(x4, x5))), or(or(x6, or(x7, x8)), or(x9, or(x10, x11))))
    }
    case 0x0000000d {
        let w := calldataload(j)
        let x0 := shl(byte(0, w), 1)
        let x1 := shl(byte(1, w), 1)
        let x2 := shl(byte(2, w), 1)
        let x3 := shl(byte(3, w), 1)
        let x4 := shl(byte(4, w), 1)
        let x5 := shl(byte(5, w), 1)
        let x6 := shl(byte(6, w), 1)
        let x7 := shl(byte(7, w), 1)
        let x8 := shl(byte(8, w), 1)
        let x9 := shl(byte(9, w), 1)
        let x10 := shl(byte(10, w), 1)
        let x11 := shl(byte(11, w), 1)
        let x12 := shl(byte(12, w), 1)
        let x := shr(152, w)
        let y := shr(8, x)
        curr := and(curr, eq(0x01010101010101010101010100, and(0x01010101010101010101010100, xor(x, xor(y, sub(sub(x, y), 0x01010101010101010101010101))))))
        m := or(or(or(x0, or(x1, x2)), or(x3, or(x4, x5))), or(or(x6, or(x7, x8)), or(or(x9, x10), or(x11, x12))))
    }
    default {
        let okSlow, maskSlow := slow(j, end, curr)
        curr := okSlow
        m := maskSlow
    }
}
