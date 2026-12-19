let b8 := 0xfffffffe00000000fffffffe00000000fffffffe00000000fffffffe000000
let b24 := 0xfffffffe00000000fffffffe00000000fffffffe00000000fffffffe00
let hi := 0xf800000000000000f800000000000000f800000000000000f8000000000000
let lo := 0xf800000000000000f800000000000000f800000000000000f800000000
let pack := 0x10000000000000010000000000000000001000000000000001
let keep := 0xf000f000f000f000f000f000f000f000f000f000f000f000f000f000f000f0
let flags := 0x08000800080008000800080008000800080008000800080008000800080008
let bits := calldataload(24576)
bits := xor(bits, mul(and(xor(bits, shr(126, bits)), 0xcccccccccccccccccccccccccccccccc), 0x40000000000000000000000000000001))
bits := xor(bits, mul(and(xor(bits, shr(63, bits)), 0xaaaaaaaaaaaaaaaa0000000000000000aaaaaaaaaaaaaaaa), 0x8000000000000001))
bits := xor(bits, mul(and(xor(bits, shr(40, bits)), 0xff00ff0000000000ff00ff0000000000ff00ff0000000000ff00ff), 0x010000000001))
bits := xor(bits, mul(and(xor(bits, shr(20, bits)), 0x0f0f00000f0f00000f0f00000f0f00000f0f00000f0f00000f0f00000f0f), 0x100001))
mstore(0, mul(and(add(xor(add(add(and(add(mload(23), b8), hi), and(add(mload(53), b24), lo)), shr(32, add(and(add(mload(87), b8), hi), and(add(mload(117), b24), lo)))), and(shr(9, bits), flags)), flags), keep), pack))
mstore(8, mul(and(add(xor(add(add(and(add(mload(151), b8), hi), and(add(mload(181), b24), lo)), shr(32, add(and(add(mload(215), b8), hi), and(add(mload(245), b24), lo)))), and(shr(5, bits), flags)), flags), keep), pack))
mstore(16, mul(and(add(xor(add(add(and(add(mload(279), b8), hi), and(add(mload(309), b24), lo)), shr(32, add(and(add(mload(343), b8), hi), and(add(mload(373), b24), lo)))), and(shr(1, bits), flags)), flags), keep), pack))
mstore(24, mul(and(add(xor(add(add(and(add(mload(407), b8), hi), and(add(mload(437), b24), lo)), shr(32, add(and(add(mload(471), b8), hi), and(add(mload(501), b24), lo)))), and(shl(3, bits), flags)), flags), keep), pack))
mstore(32, mul(and(add(xor(add(add(and(add(mload(535), b8), hi), and(add(mload(565), b24), lo)), shr(32, add(and(add(mload(599), b8), hi), and(add(mload(629), b24), lo)))), and(shr(10, bits), flags)), flags), keep), pack))
mstore(40, mul(and(add(xor(add(add(and(add(mload(663), b8), hi), and(add(mload(693), b24), lo)), shr(32, add(and(add(mload(727), b8), hi), and(add(mload(757), b24), lo)))), and(shr(6, bits), flags)), flags), keep), pack))
mstore(48, mul(and(add(xor(add(add(and(add(mload(791), b8), hi), and(add(mload(821), b24), lo)), shr(32, add(and(add(mload(855), b8), hi), and(add(mload(885), b24), lo)))), and(shr(2, bits), flags)), flags), keep), pack))
mstore(56, mul(and(add(xor(add(add(and(add(mload(919), b8), hi), and(add(mload(949), b24), lo)), shr(32, add(and(add(mload(983), b8), hi), and(add(mload(1013), b24), lo)))), and(shl(2, bits), flags)), flags), keep), pack))
mstore(64, mul(and(add(xor(add(add(and(add(mload(1047), b8), hi), and(add(mload(1077), b24), lo)), shr(32, add(and(add(mload(1111), b8), hi), and(add(mload(1141), b24), lo)))), and(shr(11, bits), flags)), flags), keep), pack))
mstore(72, mul(and(add(xor(add(add(and(add(mload(1175), b8), hi), and(add(mload(1205), b24), lo)), shr(32, add(and(add(mload(1239), b8), hi), and(add(mload(1269), b24), lo)))), and(shr(7, bits), flags)), flags), keep), pack))
mstore(80, mul(and(add(xor(add(add(and(add(mload(1303), b8), hi), and(add(mload(1333), b24), lo)), shr(32, add(and(add(mload(1367), b8), hi), and(add(mload(1397), b24), lo)))), and(shr(3, bits), flags)), flags), keep), pack))
mstore(88, mul(and(add(xor(add(add(and(add(mload(1431), b8), hi), and(add(mload(1461), b24), lo)), shr(32, add(and(add(mload(1495), b8), hi), and(add(mload(1525), b24), lo)))), and(shl(1, bits), flags)), flags), keep), pack))
mstore(96, mul(and(add(xor(add(add(and(add(mload(1559), b8), hi), and(add(mload(1589), b24), lo)), shr(32, add(and(add(mload(1623), b8), hi), and(add(mload(1653), b24), lo)))), and(shr(12, bits), flags)), flags), keep), pack))
mstore(104, mul(and(add(xor(add(add(and(add(mload(1687), b8), hi), and(add(mload(1717), b24), lo)), shr(32, add(and(add(mload(1751), b8), hi), and(add(mload(1781), b24), lo)))), and(shr(8, bits), flags)), flags), keep), pack))
mstore(112, mul(and(add(xor(add(add(and(add(mload(1815), b8), hi), and(add(mload(1845), b24), lo)), shr(32, add(and(add(mload(1879), b8), hi), and(add(mload(1909), b24), lo)))), and(shr(4, bits), flags)), flags), keep), pack))
mstore(120, mul(and(add(xor(add(add(and(add(mload(1943), b8), hi), and(add(mload(1973), b24), lo)), shr(32, add(and(add(mload(2007), b8), hi), and(add(mload(2037), b24), lo)))), and(bits, flags)), flags), keep), pack))
return(0, 128)
