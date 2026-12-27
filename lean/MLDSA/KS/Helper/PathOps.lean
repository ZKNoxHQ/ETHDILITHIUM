/- SPDX-License-Identifier: MIT
   Generated from fast/f1600_65.hex: the pieces of the 800-byte path of the helper before the rounds
   ([0, 672): constants, sentinel, size dispatch, packing of the 25 lanes, jump to 1026) and after them
   ([12397, 12741): jump to 12399, unpacking of the lanes into memory [0, 800)). -/
import MLDSA.KS.Helper.Prog

namespace MLDSA.KS.Helper
open MLDSA.KS.Evm

def entryPieces : List Piece := [.seg [.push 9 73786976294838206468, .push 24 6277101735386680763495507056286727952638980837032266301440, .push 32 115341536360906404779899502576747487978354537254490211650198994186870666100480, .push 25 6277101735386680764176071790128604879584176795969512275969, .push 30 1766820105243087041267848467410591083712559083657179364930612997358944255, .push 32 115792089237316195417293883273301227089434195242432897623355228563449095127040, .push 32 115792089237316195417293883273301227089093912875511959159873407211943617363966, .push 32 115792089237316195411016781537914546324917841085383354280326123904121524191231, .push 24 6277101735386680763495507056286727952657427581105975853055, .push 1 128, .push 1 64],
  .mstore8,
  .seg [.push 1 98, .other 54, .other 20, .push 2 16898],
  .jumpiNo,
  .seg [.push 2 832, .other 54, .sub, .push 32 115792089237316195423570985008687907853269984665640564039457584007913129639679, .and, .other 21, .push 2 13723],
  .jumpiNo,
  .seg [.push 1 48, .other 54, .other 20, .push 2 16678],
  .jumpiNo,
  .seg [.push 1 64, .other 54, .other 20, .push 2 16519],
  .jumpiNo,
  .seg [.push 1 32, .other 54, .other 20, .push 2 15784],
  .jumpiNo,
  .seg [.push 1 104, .other 54, .other 16, .push 2 13193],
  .jumpiNo,
  .seg [.other 54, .push 2 800, .sub, .push 2 672],
  .jumpiNo,
  .seg [.push 2 12399, .push 28 26959946660873538060741835960174461801791452538186943042387869433855, .dup 1, .push 2 320, .mstore, .push 2 608, .cdl, .push 1 192, .shl, .push 2 352, .cdl, .push 1 128, .shl, .or, .push 2 736, .cdl, .push 1 64, .shl, .or, .push 0 0, .cdl, .or, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 3, .and, .push 5 4294967297, .mul, .xor, .push 2 480, .cdl, .push 1 192, .shl, .push 2 384, .cdl, .push 1 128, .shl, .or, .push 2 768, .cdl, .push 1 64, .shl, .or, .push 1 32, .cdl, .or, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 4, .and, .push 5 4294967297, .mul, .xor, .push 2 576, .cdl, .push 1 192, .shl, .push 2 320, .cdl, .push 1 128, .shl, .or, .push 2 704, .cdl, .push 1 64, .shl, .or, .push 1 128, .cdl, .or, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 5, .and, .push 5 4294967297, .mul, .xor, .push 2 544, .cdl, .push 1 192, .shl, .push 2 448, .cdl, .push 1 128, .shl, .or, .push 2 672, .cdl, .push 1 64, .shl, .or, .push 1 96, .cdl, .or, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 6, .and, .push 5 4294967297, .mul, .xor, .push 1 224, .cdl, .push 1 192, .shl, .push 2 288, .cdl, .push 1 128, .shl, .or, .push 1 192, .cdl, .push 1 64, .shl, .or, .push 2 256, .cdl, .or, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 7, .and, .push 5 4294967297, .mul, .xor, .push 2 512, .cdl, .push 1 192, .shl, .push 2 416, .cdl, .push 1 128, .shl, .or, .push 2 640, .cdl, .push 1 64, .shl, .or, .push 1 64, .cdl, .or, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 8, .and, .push 5 4294967297, .mul, .xor, .push 1 192, .cdl, .push 1 128, .shl, .push 1 160, .cdl, .or, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 9, .and, .push 5 4294967297, .mul, .xor, .swap 7, .pop, .push 2 1026],
  .jump]

def exitPieces : List Piece := [.seg [.swap 7],
  .jump,
  .jdest,
  .seg [.push 0 0, .swap 7, .push 2 320, .mload, .swap 7, .push 8 18446744073709551615, .swap 7, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 10, .and, .push 5 4294967297, .mul, .xor, .dup 1, .push 1 192, .shr, .push 2 544, .mstore, .dup 1, .push 1 128, .shr, .dup 9, .and, .push 2 448, .mstore, .dup 1, .push 1 64, .shr, .dup 9, .and, .push 2 672, .mstore, .dup 8, .and, .push 1 96, .mstore, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 9, .and, .push 5 4294967297, .mul, .xor, .dup 1, .push 1 128, .shr, .dup 8, .and, .push 1 192, .mstore, .dup 7, .and, .push 1 160, .mstore, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 8, .and, .push 5 4294967297, .mul, .xor, .dup 1, .push 1 192, .shr, .push 2 512, .mstore, .dup 1, .push 1 128, .shr, .dup 7, .and, .push 2 416, .mstore, .dup 1, .push 1 64, .shr, .dup 7, .and, .push 2 640, .mstore, .dup 6, .and, .push 1 64, .mstore, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 7, .and, .push 5 4294967297, .mul, .xor, .dup 1, .push 1 192, .shr, .push 1 224, .mstore, .dup 1, .push 1 128, .shr, .dup 6, .and, .push 2 288, .mstore, .dup 1, .push 1 64, .shr, .dup 6, .and, .push 1 192, .mstore, .dup 5, .and, .push 2 256, .mstore, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 6, .and, .push 5 4294967297, .mul, .xor, .dup 1, .push 1 192, .shr, .push 2 576, .mstore, .dup 1, .push 1 128, .shr, .dup 5, .and, .push 2 320, .mstore, .dup 1, .push 1 64, .shr, .dup 5, .and, .push 2 704, .mstore, .dup 4, .and, .push 1 128, .mstore, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 5, .and, .push 5 4294967297, .mul, .xor, .dup 1, .push 1 192, .shr, .push 2 480, .mstore, .dup 1, .push 1 128, .shr, .dup 4, .and, .push 2 384, .mstore, .dup 1, .push 1 64, .shr, .dup 4, .and, .push 2 768, .mstore, .dup 3, .and, .push 1 32, .mstore, .dup 1, .dup 1, .push 1 32, .shr, .xor, .dup 4, .and, .push 5 4294967297, .mul, .xor, .dup 1, .push 1 192, .shr, .push 2 608, .mstore, .dup 1, .push 1 128, .shr, .dup 3, .and, .push 2 352, .mstore, .dup 1, .push 1 64, .shr, .dup 3, .and, .push 2 736, .mstore, .dup 2, .and, .push 0 0, .mstore, .other 54, .push 0 0]]

end MLDSA.KS.Helper
