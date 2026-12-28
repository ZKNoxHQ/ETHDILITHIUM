function shortMask87(x, n) -> acc {
    acc := 0
    if gt(n, 30) {
        acc := or(acc, shl(byte(1, x), 1))
    }
    if gt(n, 29) {
        acc := or(acc, shl(byte(2, x), 1))
    }
    if gt(n, 28) {
        acc := or(acc, shl(byte(3, x), 1))
    }
    if gt(n, 27) {
        acc := or(acc, shl(byte(4, x), 1))
    }
    if gt(n, 26) {
        acc := or(acc, shl(byte(5, x), 1))
    }
    if gt(n, 25) {
        acc := or(acc, shl(byte(6, x), 1))
    }
    if gt(n, 24) {
        acc := or(acc, shl(byte(7, x), 1))
    }
    if gt(n, 23) {
        acc := or(acc, shl(byte(8, x), 1))
    }
    if gt(n, 22) {
        acc := or(acc, shl(byte(9, x), 1))
    }
    if gt(n, 21) {
        acc := or(acc, shl(byte(10, x), 1))
    }
    if gt(n, 20) {
        acc := or(acc, shl(byte(11, x), 1))
    }
    if gt(n, 19) {
        acc := or(acc, shl(byte(12, x), 1))
    }
    if gt(n, 18) {
        acc := or(acc, shl(byte(13, x), 1))
    }
    if gt(n, 17) {
        acc := or(acc, shl(byte(14, x), 1))
    }
    if gt(n, 16) {
        acc := or(acc, shl(byte(15, x), 1))
    }
    if gt(n, 15) {
        acc := or(acc, shl(byte(16, x), 1))
    }
    if gt(n, 14) {
        acc := or(acc, shl(byte(17, x), 1))
    }
    if gt(n, 13) {
        acc := or(acc, shl(byte(18, x), 1))
    }
    if gt(n, 12) {
        acc := or(acc, shl(byte(19, x), 1))
    }
    if gt(n, 11) {
        acc := or(acc, shl(byte(20, x), 1))
    }
    if gt(n, 10) {
        acc := or(acc, shl(byte(21, x), 1))
    }
    if gt(n, 9) {
        acc := or(acc, shl(byte(22, x), 1))
    }
    if gt(n, 8) {
        acc := or(acc, shl(byte(23, x), 1))
    }
    if gt(n, 7) {
        acc := or(acc, shl(byte(24, x), 1))
    }
    if gt(n, 6) {
        acc := or(acc, shl(byte(25, x), 1))
    }
    if gt(n, 5) {
        acc := or(acc, shl(byte(26, x), 1))
    }
    if gt(n, 4) {
        acc := or(acc, shl(byte(27, x), 1))
    }
    if gt(n, 3) {
        acc := or(acc, shl(byte(28, x), 1))
    }
    if gt(n, 2) {
        acc := or(acc, shl(byte(29, x), 1))
    }
    if gt(n, 1) {
        acc := or(acc, shl(byte(30, x), 1))
    }
    if gt(n, 0) {
        acc := or(acc, shl(byte(31, x), 1))
    }
}
