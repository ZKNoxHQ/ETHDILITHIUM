let m0 := 0xf800000000000000f800000000000000f800000000000000f8000000000000
let m1 := 0xf800000000000000f800000000000000f800000000000000f800000000
let m2 := 0xf800000000000000f800000000000000f800000000000000f80000
let m3 := 0xf800000000000000f800000000000000f800000000000000f8
let pack := 0x10000000000000010000000000000000001000000000000001
let keep := 0xf000f000f000f000f000f000f000f000f000f000f000f000f000f000f000f0
let flags := 0x08000800080008000800080008000800080008000800080008000800080008
let bits := calldataload(18480)
bits := xor(bits, mul(and(xor(bits, shr(126, bits)), 0xcccccccccccccccccccccccccccccccc), 0x40000000000000000000000000000001))
bits := xor(bits, mul(and(xor(bits, shr(63, bits)), 0xaaaaaaaaaaaaaaaa0000000000000000aaaaaaaaaaaaaaaa), 0x8000000000000001))
bits := xor(bits, mul(and(xor(bits, shr(40, bits)), 0xff00ff0000000000ff00ff0000000000ff00ff0000000000ff00ff), 0x010000000001))
bits := xor(bits, mul(and(xor(bits, shr(20, bits)), 0x0f0f00000f0f00000f0f00000f0f00000f0f00000f0f00000f0f00000f0f), 0x100001))
mstore(0, mul(and(add(xor(add(add(and(mload(23), m0), and(mload(53), m1)), add(and(mload(83), m2), and(mload(113), m3))), and(shr(9, bits), flags)), flags), keep), pack))
mstore(8, mul(and(add(xor(add(add(and(mload(151), m0), and(mload(181), m1)), add(and(mload(211), m2), and(mload(241), m3))), and(shr(5, bits), flags)), flags), keep), pack))
mstore(16, mul(and(add(xor(add(add(and(mload(279), m0), and(mload(309), m1)), add(and(mload(339), m2), and(mload(369), m3))), and(shr(1, bits), flags)), flags), keep), pack))
mstore(24, mul(and(add(xor(add(add(and(mload(407), m0), and(mload(437), m1)), add(and(mload(467), m2), and(mload(497), m3))), and(shl(3, bits), flags)), flags), keep), pack))
mstore(32, mul(and(add(xor(add(add(and(mload(535), m0), and(mload(565), m1)), add(and(mload(595), m2), and(mload(625), m3))), and(shr(10, bits), flags)), flags), keep), pack))
mstore(40, mul(and(add(xor(add(add(and(mload(663), m0), and(mload(693), m1)), add(and(mload(723), m2), and(mload(753), m3))), and(shr(6, bits), flags)), flags), keep), pack))
mstore(48, mul(and(add(xor(add(add(and(mload(791), m0), and(mload(821), m1)), add(and(mload(851), m2), and(mload(881), m3))), and(shr(2, bits), flags)), flags), keep), pack))
mstore(56, mul(and(add(xor(add(add(and(mload(919), m0), and(mload(949), m1)), add(and(mload(979), m2), and(mload(1009), m3))), and(shl(2, bits), flags)), flags), keep), pack))
mstore(64, mul(and(add(xor(add(add(and(mload(1047), m0), and(mload(1077), m1)), add(and(mload(1107), m2), and(mload(1137), m3))), and(shr(11, bits), flags)), flags), keep), pack))
mstore(72, mul(and(add(xor(add(add(and(mload(1175), m0), and(mload(1205), m1)), add(and(mload(1235), m2), and(mload(1265), m3))), and(shr(7, bits), flags)), flags), keep), pack))
mstore(80, mul(and(add(xor(add(add(and(mload(1303), m0), and(mload(1333), m1)), add(and(mload(1363), m2), and(mload(1393), m3))), and(shr(3, bits), flags)), flags), keep), pack))
mstore(88, mul(and(add(xor(add(add(and(mload(1431), m0), and(mload(1461), m1)), add(and(mload(1491), m2), and(mload(1521), m3))), and(shl(1, bits), flags)), flags), keep), pack))
mstore(96, mul(and(add(xor(add(add(and(mload(1559), m0), and(mload(1589), m1)), add(and(mload(1619), m2), and(mload(1649), m3))), and(shr(12, bits), flags)), flags), keep), pack))
mstore(104, mul(and(add(xor(add(add(and(mload(1687), m0), and(mload(1717), m1)), add(and(mload(1747), m2), and(mload(1777), m3))), and(shr(8, bits), flags)), flags), keep), pack))
mstore(112, mul(and(add(xor(add(add(and(mload(1815), m0), and(mload(1845), m1)), add(and(mload(1875), m2), and(mload(1905), m3))), and(shr(4, bits), flags)), flags), keep), pack))
mstore(120, mul(and(add(xor(add(add(and(mload(1943), m0), and(mload(1973), m1)), add(and(mload(2003), m2), and(mload(2033), m3))), and(bits, flags)), flags), keep), pack))
return(0, 128)
