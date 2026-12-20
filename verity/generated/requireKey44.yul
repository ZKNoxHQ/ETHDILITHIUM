let p := pk.offset
switch p
case 0x00000084 {
    if or(or(or(or(xor(calldataload(132), 32), xor(calldataload(1188), 32)), or(xor(calldataload(2244), 32), or(xor(calldataload(3300), 32), xor(calldataload(4356), 32)))), or(or(xor(calldataload(5412), 32), xor(calldataload(6468), 32)), or(xor(calldataload(7524), 32), or(xor(calldataload(8580), 32), xor(calldataload(9636), 32))))), or(or(or(xor(calldataload(10692), 32), xor(calldataload(11748), 32)), or(xor(calldataload(12804), 32), or(xor(calldataload(13860), 32), xor(calldataload(14916), 32)))), or(or(xor(calldataload(15972), 32), or(xor(calldataload(17028), 32), xor(calldataload(18084), 32))), or(xor(calldataload(19140), 32), or(xor(calldataload(20196), 32), xor(calldataload(21252), 64)))))) {
        mstore(0, errBadPubKeyBlob)
        revert(28, 4)
    }
}
case 0x000000a4 {
    if or(or(or(or(xor(calldataload(164), 32), xor(calldataload(1220), 32)), or(xor(calldataload(2276), 32), or(xor(calldataload(3332), 32), xor(calldataload(4388), 32)))), or(or(xor(calldataload(5444), 32), xor(calldataload(6500), 32)), or(xor(calldataload(7556), 32), or(xor(calldataload(8612), 32), xor(calldataload(9668), 32))))), or(or(or(xor(calldataload(10724), 32), xor(calldataload(11780), 32)), or(xor(calldataload(12836), 32), or(xor(calldataload(13892), 32), xor(calldataload(14948), 32)))), or(or(xor(calldataload(16004), 32), or(xor(calldataload(17060), 32), xor(calldataload(18116), 32))), or(xor(calldataload(19172), 32), or(xor(calldataload(20228), 32), xor(calldataload(21284), 64)))))) {
        mstore(0, errBadPubKeyBlob)
        revert(28, 4)
    }
}
default {
    let bad := or(xor(calldataload(add(p, 21120)), 64), or(or(or(or(xor(calldataload(p), 32), xor(calldataload(add(p, 1056)), 32)), or(xor(calldataload(add(p, 2112)), 32), or(xor(calldataload(add(p, 3168)), 32), xor(calldataload(add(p, 4224)), 32)))), or(or(xor(calldataload(add(p, 5280)), 32), xor(calldataload(add(p, 6336)), 32)), or(xor(calldataload(add(p, 7392)), 32), or(xor(calldataload(add(p, 8448)), 32), xor(calldataload(add(p, 9504)), 32))))), or(or(or(xor(calldataload(add(p, 10560)), 32), xor(calldataload(add(p, 11616)), 32)), or(xor(calldataload(add(p, 12672)), 32), or(xor(calldataload(add(p, 13728)), 32), xor(calldataload(add(p, 14784)), 32)))), or(or(xor(calldataload(add(p, 15840)), 32), xor(calldataload(add(p, 16896)), 32)), or(xor(calldataload(add(p, 17952)), 32), or(xor(calldataload(add(p, 19008)), 32), xor(calldataload(add(p, 20064)), 32)))))))
    if bad {
        mstore(0, errBadPubKeyBlob)
        revert(28, 4)
    }
}
