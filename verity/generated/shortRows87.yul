function checkRow0(counts, distances, mask) -> x, distance, bad {
    x := calldataload(byte(24, counts))
    distance := byte(24, distances)
    let y := shr(8, x)
    bad := shl(sub(256, distance), and(xor(xor(x, y), add(sub(y, x), mask)), mask))
}
function checkRow1(counts, distances, mask) -> x, distance, bad {
    x := calldataload(byte(25, counts))
    distance := byte(25, distances)
    let y := shr(8, x)
    bad := shl(sub(256, distance), and(xor(xor(x, y), add(sub(y, x), mask)), mask))
}
function checkRow2(counts, distances, mask) -> x, distance, bad {
    x := calldataload(byte(26, counts))
    distance := byte(26, distances)
    let y := shr(8, x)
    bad := shl(sub(256, distance), and(xor(xor(x, y), add(sub(y, x), mask)), mask))
}
function checkRow3(counts, distances, mask) -> x, distance, bad {
    x := calldataload(byte(27, counts))
    distance := byte(27, distances)
    let y := shr(8, x)
    bad := shl(sub(256, distance), and(xor(xor(x, y), add(sub(y, x), mask)), mask))
}
function checkRow4(counts, distances, mask) -> x, distance, bad {
    x := calldataload(byte(28, counts))
    distance := byte(28, distances)
    let y := shr(8, x)
    bad := shl(sub(256, distance), and(xor(xor(x, y), add(sub(y, x), mask)), mask))
}
function checkRow5(counts, distances, mask) -> x, distance, bad {
    x := calldataload(byte(29, counts))
    distance := byte(29, distances)
    let y := shr(8, x)
    bad := shl(sub(256, distance), and(xor(xor(x, y), add(sub(y, x), mask)), mask))
}
function checkRow6(counts, distances, mask) -> x, distance, bad {
    x := calldataload(byte(30, counts))
    distance := byte(30, distances)
    let y := shr(8, x)
    bad := shl(sub(256, distance), and(xor(xor(x, y), add(sub(y, x), mask)), mask))
}
function checkRow7(counts, distances, mask) -> x, distance, bad {
    x := calldataload(byte(31, counts))
    distance := byte(31, distances)
    let y := shr(8, x)
    bad := shl(sub(256, distance), and(xor(xor(x, y), add(sub(y, x), mask)), mask))
}
