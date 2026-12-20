let p := pk.offset
let last := add(p, 33792)
let bad := xor(calldataload(add(p, 67584)), 64)
for {
} 1 {
    p := last
} {
    bad := or(bad, or(or(or(or(or(xor(calldataload(p), 32), xor(calldataload(add(p, 1056)), 32)), or(xor(calldataload(add(p, 2112)), 32), xor(calldataload(add(p, 3168)), 32))), or(or(xor(calldataload(add(p, 4224)), 32), xor(calldataload(add(p, 5280)), 32)), or(xor(calldataload(add(p, 6336)), 32), xor(calldataload(add(p, 7392)), 32)))), or(or(or(xor(calldataload(add(p, 8448)), 32), xor(calldataload(add(p, 9504)), 32)), or(xor(calldataload(add(p, 10560)), 32), xor(calldataload(add(p, 11616)), 32))), or(or(xor(calldataload(add(p, 12672)), 32), xor(calldataload(add(p, 13728)), 32)), or(xor(calldataload(add(p, 14784)), 32), xor(calldataload(add(p, 15840)), 32))))), or(or(or(or(xor(calldataload(add(p, 16896)), 32), xor(calldataload(add(p, 17952)), 32)), or(xor(calldataload(add(p, 19008)), 32), xor(calldataload(add(p, 20064)), 32))), or(or(xor(calldataload(add(p, 21120)), 32), xor(calldataload(add(p, 22176)), 32)), or(xor(calldataload(add(p, 23232)), 32), xor(calldataload(add(p, 24288)), 32)))), or(or(or(xor(calldataload(add(p, 25344)), 32), xor(calldataload(add(p, 26400)), 32)), or(xor(calldataload(add(p, 27456)), 32), xor(calldataload(add(p, 28512)), 32))), or(or(xor(calldataload(add(p, 29568)), 32), xor(calldataload(add(p, 30624)), 32)), or(xor(calldataload(add(p, 31680)), 32), xor(calldataload(add(p, 32736)), 32)))))))
    if eq(p, last) {
        break
    }
}
if bad {
    mstore(0, errBadPubKeyBlob)
    revert(28, 4)
}
