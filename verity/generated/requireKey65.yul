let p := pk.offset
let last := add(p, 19008)
let bad := xor(calldataload(add(p, 38016)), 64)
for {
} 1 {
    p := last
} {
    bad := or(bad, or(or(or(or(xor(calldataload(p), 32), xor(calldataload(add(p, 1056)), 32)), or(xor(calldataload(add(p, 2112)), 32), xor(calldataload(add(p, 3168)), 32))), or(or(xor(calldataload(add(p, 4224)), 32), xor(calldataload(add(p, 5280)), 32)), or(xor(calldataload(add(p, 6336)), 32), or(xor(calldataload(add(p, 7392)), 32), xor(calldataload(add(p, 8448)), 32))))), or(or(or(xor(calldataload(add(p, 9504)), 32), xor(calldataload(add(p, 10560)), 32)), or(xor(calldataload(add(p, 11616)), 32), xor(calldataload(add(p, 12672)), 32))), or(or(xor(calldataload(add(p, 13728)), 32), xor(calldataload(add(p, 14784)), 32)), or(xor(calldataload(add(p, 15840)), 32), or(xor(calldataload(add(p, 16896)), 32), xor(calldataload(add(p, 17952)), 32)))))))
    if eq(p, last) {
        break
    }
}
if bad {
    mstore(0, errBadPubKeyBlob)
    revert(28, 4)
}
