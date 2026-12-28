let base := add(poly, 32)
let endRate := add(rate, 136)
mstore(0, 0x0100000000007fe00000000000000000000000000000000000)
for {
} lt(pos, endRate) {
    pos := add(pos, 1)
} {
    let j := byte(0, mload(pos))
    if iszero(gt(j, i)) {
        let pj := add(base, shl(3, xor(j, 3)))
        mcopy(add(base, shl(3, xor(i, 3))), pj, 8)
        mcopy(pj, and(signs, 8), 8)
        signs := shr(1, signs)
        i := add(i, 1)
        if eq(i, 256) {
            pos := endRate
        }
    }
}
