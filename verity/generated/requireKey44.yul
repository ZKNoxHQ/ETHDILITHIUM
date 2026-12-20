let p := pk.offset
let last := add(p, 10560)
let bad := xor(calldataload(add(p, 21120)), 64)
for {
} 1 {
    p := last
} {
    bad := or(bad, or(or(or(xor(calldataload(p), 32), xor(calldataload(add(p, 1056)), 32)), or(xor(calldataload(add(p, 2112)), 32), or(xor(calldataload(add(p, 3168)), 32), xor(calldataload(add(p, 4224)), 32)))), or(or(xor(calldataload(add(p, 5280)), 32), xor(calldataload(add(p, 6336)), 32)), or(xor(calldataload(add(p, 7392)), 32), or(xor(calldataload(add(p, 8448)), 32), xor(calldataload(add(p, 9504)), 32))))))
    if eq(p, last) {
        break
    }
}
if bad {
    mstore(0, errBadPubKeyBlob)
    revert(28, 4)
}
