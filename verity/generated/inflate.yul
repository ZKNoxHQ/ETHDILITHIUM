let start := add(image, 32)
let dst := start
let src := add(packed, 32)
let end := add(src, mload(packed))
for {
} lt(src, end) {
} {
    {
        let frame := mload(src)
        let literal := shr(240, frame)
        let pos := and(shr(224, frame), 0xffff)
        let n := byte(4, frame)
        src := add(src, 5)
        mcopy(dst, src, literal)
        src := add(src, literal)
        dst := add(dst, literal)
        mcopy(dst, add(start, pos), n)
        dst := add(dst, n)
    }
    {
        let frame := mload(src)
        let literal := shr(240, frame)
        let pos := and(shr(224, frame), 0xffff)
        let n := byte(4, frame)
        src := add(src, 5)
        mcopy(dst, src, literal)
        src := add(src, literal)
        dst := add(dst, literal)
        mcopy(dst, add(start, pos), n)
        dst := add(dst, n)
    }
}
ok := and(eq(src, end), eq(sub(dst, start), mload(image)))
