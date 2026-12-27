/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/UTails.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the 136 tail checks of the generic absorb loop of the inlined helper. -/
import L16i.HK.UChecksT0
import L16i.HK.UChecksT1
import L16i.HK.UChecksT2
import L16i.HK.UChecksT3
import L16i.HK.UChecksT4
import L16i.HK.UChecksT5
import L16i.HK.UChecksT6
import L16i.HK.UChecksT7

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS

theorem chkTail_all (r : Nat) (hr : r < 136) : chkTail r = true :=
  match r, hr with
  | 0, _ => chkTail0_ok
  | 1, _ => chkTail1_ok
  | 2, _ => chkTail2_ok
  | 3, _ => chkTail3_ok
  | 4, _ => chkTail4_ok
  | 5, _ => chkTail5_ok
  | 6, _ => chkTail6_ok
  | 7, _ => chkTail7_ok
  | 8, _ => chkTail8_ok
  | 9, _ => chkTail9_ok
  | 10, _ => chkTail10_ok
  | 11, _ => chkTail11_ok
  | 12, _ => chkTail12_ok
  | 13, _ => chkTail13_ok
  | 14, _ => chkTail14_ok
  | 15, _ => chkTail15_ok
  | 16, _ => chkTail16_ok
  | 17, _ => chkTail17_ok
  | 18, _ => chkTail18_ok
  | 19, _ => chkTail19_ok
  | 20, _ => chkTail20_ok
  | 21, _ => chkTail21_ok
  | 22, _ => chkTail22_ok
  | 23, _ => chkTail23_ok
  | 24, _ => chkTail24_ok
  | 25, _ => chkTail25_ok
  | 26, _ => chkTail26_ok
  | 27, _ => chkTail27_ok
  | 28, _ => chkTail28_ok
  | 29, _ => chkTail29_ok
  | 30, _ => chkTail30_ok
  | 31, _ => chkTail31_ok
  | 32, _ => chkTail32_ok
  | 33, _ => chkTail33_ok
  | 34, _ => chkTail34_ok
  | 35, _ => chkTail35_ok
  | 36, _ => chkTail36_ok
  | 37, _ => chkTail37_ok
  | 38, _ => chkTail38_ok
  | 39, _ => chkTail39_ok
  | 40, _ => chkTail40_ok
  | 41, _ => chkTail41_ok
  | 42, _ => chkTail42_ok
  | 43, _ => chkTail43_ok
  | 44, _ => chkTail44_ok
  | 45, _ => chkTail45_ok
  | 46, _ => chkTail46_ok
  | 47, _ => chkTail47_ok
  | 48, _ => chkTail48_ok
  | 49, _ => chkTail49_ok
  | 50, _ => chkTail50_ok
  | 51, _ => chkTail51_ok
  | 52, _ => chkTail52_ok
  | 53, _ => chkTail53_ok
  | 54, _ => chkTail54_ok
  | 55, _ => chkTail55_ok
  | 56, _ => chkTail56_ok
  | 57, _ => chkTail57_ok
  | 58, _ => chkTail58_ok
  | 59, _ => chkTail59_ok
  | 60, _ => chkTail60_ok
  | 61, _ => chkTail61_ok
  | 62, _ => chkTail62_ok
  | 63, _ => chkTail63_ok
  | 64, _ => chkTail64_ok
  | 65, _ => chkTail65_ok
  | 66, _ => chkTail66_ok
  | 67, _ => chkTail67_ok
  | 68, _ => chkTail68_ok
  | 69, _ => chkTail69_ok
  | 70, _ => chkTail70_ok
  | 71, _ => chkTail71_ok
  | 72, _ => chkTail72_ok
  | 73, _ => chkTail73_ok
  | 74, _ => chkTail74_ok
  | 75, _ => chkTail75_ok
  | 76, _ => chkTail76_ok
  | 77, _ => chkTail77_ok
  | 78, _ => chkTail78_ok
  | 79, _ => chkTail79_ok
  | 80, _ => chkTail80_ok
  | 81, _ => chkTail81_ok
  | 82, _ => chkTail82_ok
  | 83, _ => chkTail83_ok
  | 84, _ => chkTail84_ok
  | 85, _ => chkTail85_ok
  | 86, _ => chkTail86_ok
  | 87, _ => chkTail87_ok
  | 88, _ => chkTail88_ok
  | 89, _ => chkTail89_ok
  | 90, _ => chkTail90_ok
  | 91, _ => chkTail91_ok
  | 92, _ => chkTail92_ok
  | 93, _ => chkTail93_ok
  | 94, _ => chkTail94_ok
  | 95, _ => chkTail95_ok
  | 96, _ => chkTail96_ok
  | 97, _ => chkTail97_ok
  | 98, _ => chkTail98_ok
  | 99, _ => chkTail99_ok
  | 100, _ => chkTail100_ok
  | 101, _ => chkTail101_ok
  | 102, _ => chkTail102_ok
  | 103, _ => chkTail103_ok
  | 104, _ => chkTail104_ok
  | 105, _ => chkTail105_ok
  | 106, _ => chkTail106_ok
  | 107, _ => chkTail107_ok
  | 108, _ => chkTail108_ok
  | 109, _ => chkTail109_ok
  | 110, _ => chkTail110_ok
  | 111, _ => chkTail111_ok
  | 112, _ => chkTail112_ok
  | 113, _ => chkTail113_ok
  | 114, _ => chkTail114_ok
  | 115, _ => chkTail115_ok
  | 116, _ => chkTail116_ok
  | 117, _ => chkTail117_ok
  | 118, _ => chkTail118_ok
  | 119, _ => chkTail119_ok
  | 120, _ => chkTail120_ok
  | 121, _ => chkTail121_ok
  | 122, _ => chkTail122_ok
  | 123, _ => chkTail123_ok
  | 124, _ => chkTail124_ok
  | 125, _ => chkTail125_ok
  | 126, _ => chkTail126_ok
  | 127, _ => chkTail127_ok
  | 128, _ => chkTail128_ok
  | 129, _ => chkTail129_ok
  | 130, _ => chkTail130_ok
  | 131, _ => chkTail131_ok
  | 132, _ => chkTail132_ok
  | 133, _ => chkTail133_ok
  | 134, _ => chkTail134_ok
  | 135, _ => chkTail135_ok
  | _ + 136, h => absurd h (by omega)

end MLDSA.KS.Helper.GS
