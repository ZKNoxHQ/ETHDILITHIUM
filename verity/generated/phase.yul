let m0 := 0xf800000000000000f800000000000000f800000000000000f800000000000000
let m1 := 0xf800000000000000f800000000000000f800000000000000f8000000000000
let m2 := 0xf800000000000000f800000000000000f800000000000000f80000000000
let m3 := 0xf800000000000000f800000000000000f800000000000000f800000000
let m4 := 0xf800000000000000f800000000000000f800000000000000f8000000
let m5 := 0xf800000000000000f800000000000000f800000000000000f80000
let m6 := 0xf800000000000000f800000000000000f800000000000000f800
let m7 := 0xf800000000000000f800000000000000f800000000000000f8
let pack := 0x10000000000000000010000000000001000000000000000001
let keep := 0xf000f000f000f000f000f000f000f000f000f000f000f000f000f000f000f0
let h := 0x0808080808080808080808080808080808080808080808080808080808080808
let bits := calldataload(18480)
bits := xor(bits, mul(and(xor(bits, shr(127, bits)), 0xaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaaa), 0x80000000000000000000000000000001))
bits := xor(bits, mul(and(xor(bits, shr(62, bits)), 0xcccccccccccccccc0000000000000000cccccccccccccccc), 0x4000000000000001))
bits := xor(bits, mul(and(xor(bits, shr(40, bits)), 0xff00ff0000000000ff00ff0000000000ff00ff0000000000ff00ff), 0x010000000001))
bits := xor(bits, mul(and(xor(bits, shr(20, bits)), 0x0f0f00000f0f00000f0f00000f0f00000f0f00000f0f00000f0f00000f0f), 0x100001))
let pair1 := add(xor(add(add(add(and(mload(152), m0), and(mload(182), m2)), add(and(mload(212), m4), and(mload(242), m6))), add(add(and(mload(407), m1), and(mload(437), m3)), add(and(mload(467), m5), and(mload(497), m7)))), and(shl(3, bits), h)), h)
let pair0 := add(xor(add(add(add(and(mload(24), m0), and(mload(54), m2)), add(and(mload(84), m4), and(mload(114), m6))), add(add(and(mload(279), m1), and(mload(309), m3)), add(and(mload(339), m5), and(mload(369), m7)))), and(shr(1, bits), h)), h)
mstore(0, mul(and(shr(8, pair0), keep), pack))
mstore(8, mul(and(shr(8, pair1), keep), pack))
mstore(16, mul(and(pair0, keep), pack))
mstore(24, mul(and(pair1, keep), pack))
let pair3 := add(xor(add(add(add(and(mload(664), m0), and(mload(694), m2)), add(and(mload(724), m4), and(mload(754), m6))), add(add(and(mload(919), m1), and(mload(949), m3)), add(and(mload(979), m5), and(mload(1009), m7)))), and(add(bits, bits), h)), h)
let pair2 := add(xor(add(add(add(and(mload(536), m0), and(mload(566), m2)), add(and(mload(596), m4), and(mload(626), m6))), add(add(and(mload(791), m1), and(mload(821), m3)), add(and(mload(851), m5), and(mload(881), m7)))), and(shr(3, bits), h)), h)
mstore(32, mul(and(shr(8, pair2), keep), pack))
mstore(40, mul(and(shr(8, pair3), keep), pack))
mstore(48, mul(and(pair2, keep), pack))
mstore(56, mul(and(pair3, keep), pack))
let pair5 := add(xor(add(add(add(and(mload(1176), m0), and(mload(1206), m2)), add(and(mload(1236), m4), and(mload(1266), m6))), add(add(and(mload(1431), m1), and(mload(1461), m3)), add(and(mload(1491), m5), and(mload(1521), m7)))), and(shl(2, bits), h)), h)
let pair4 := add(xor(add(add(add(and(mload(1048), m0), and(mload(1078), m2)), add(and(mload(1108), m4), and(mload(1138), m6))), add(add(and(mload(1303), m1), and(mload(1333), m3)), add(and(mload(1363), m5), and(mload(1393), m7)))), and(shr(2, bits), h)), h)
mstore(64, mul(and(shr(8, pair4), keep), pack))
mstore(72, mul(and(shr(8, pair5), keep), pack))
mstore(80, mul(and(pair4, keep), pack))
mstore(88, mul(and(pair5, keep), pack))
let pair7 := add(xor(add(add(add(and(mload(1688), m0), and(mload(1718), m2)), add(and(mload(1748), m4), and(mload(1778), m6))), add(add(and(mload(1943), m1), and(mload(1973), m3)), add(and(mload(2003), m5), and(mload(2033), m7)))), and(bits, h)), h)
let pair6 := add(xor(add(add(add(and(mload(1560), m0), and(mload(1590), m2)), add(and(mload(1620), m4), and(mload(1650), m6))), add(add(and(mload(1815), m1), and(mload(1845), m3)), add(and(mload(1875), m5), and(mload(1905), m7)))), and(shr(4, bits), h)), h)
mstore(96, mul(and(shr(8, pair6), keep), pack))
mstore(104, mul(and(shr(8, pair7), keep), pack))
mstore(112, mul(and(pair6, keep), pack))
mstore(120, mul(and(pair7, keep), pack))
return(0, 128)
