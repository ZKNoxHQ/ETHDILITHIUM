/- SPDX-License-Identifier: MIT
   L5j: the kernel checks on the bytes of the runtime image of DFQ44X2 (split from L5j/Rt.lean so that they are
   not re-checked when the lemmas change): `rtK` (byte p of the runtime, read from the init code), `regOK`
   (a region away from the nine PUSH32 immutables), `rtPush` and the nine PUSH32 immutables, `chainR` and the
   154 JUMPDESTs of the runtime in five chunks (`rt_chain1..5`). -/
import L5j.Deploy
import MLDSA.KS.Deploy.Rt

set_option autoImplicit false
set_option linter.deprecated false

namespace L5j
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (E walk isJD opLen JdOK walk_le walk_mono walk_trans walk_fuel opLen_pos be_getD)

/-- Byte p of the runtime image (bytes 6338.. of the init code), 0 past its end. -/
def rtK (p : Nat) : Nat := if p < 24155 then initByte (6338 + p) else 0

/-! Regions. -/

/-- The bytes L lie at base in the runtime image, on no immutable. -/
def regOK : Nat → List Nat → Bool
  | _, [] => true
  | p, b :: t => (patchAt p).isNone && rtK p == b && regOK (p + 1) t

/-- The PUSH32 at p whose operand is the immutable e. -/
def rtPush (p : Nat) (e : E) : Bool :=
  decide (p + 33 ≤ 24155) && regOK p [0x7f] && (List.range 32).all fun k => patchAt (p + 1 + k) == some (p + 1, e)

theorem rt_push0 : rtPush 0 .self = true := by decide +kernel
theorem rt_push152 : rtPush 152 .arg = true := by decide +kernel
theorem rt_push448 : rtPush 448 (.xh .arg) = true := by decide +kernel
theorem rt_push481 : rtPush 481 .arg = true := by decide +kernel
theorem rt_push766 : rtPush 766 (.xh .arg) = true := by decide +kernel
theorem rt_push799 : rtPush 799 .arg = true := by decide +kernel
theorem rt_push21751 : rtPush 21751 .self = true := by decide +kernel
theorem rt_push21785 : rtPush 21785 .arg = true := by decide +kernel
theorem rt_push22146 : rtPush 22146 (.var 0) = true := by decide +kernel

/-! Jump destinations. -/

/-- The walk over the runtime image, refusing to visit an immutable byte. -/
def rwalk : Nat → Nat → Nat → Bool
  | 0, _, _ => false
  | f + 1, pc, t => if pc = t then true else if t < pc then false
    else (patchAt pc).isNone && rwalk f (pc + opLen (rtK pc)) t

/-- Walking the image from pc reaches each of ds in order, each a JUMPDEST off the immutables. -/
def chainR : Nat → List Nat → Bool
  | _, [] => true
  | pc, d :: ds => rwalk (d - pc + 1) pc d && (patchAt d).isNone && rtK d == 0x5b && chainR d ds

/-- JUMPDESTs of the runtime image, part 1. -/
def rtJ1h : List Nat := [39, 57, 109, 189, 193, 242, 283, 332, 366, 400, 439, 584, 593, 606, 646, 659, 672, 721, 758, 953, 972, 989, 1009, 5226, 11399, 11408, 11437, 12191, 12531, 12670]

/-- JUMPDESTs of the runtime image, part 2. -/
def rtJ2h : List Nat := [12758, 12802, 12809, 12832, 12850, 12868, 12886, 12893, 12925, 12933, 12941, 12949, 12957, 12965, 12973, 12981, 12989, 12997, 13005, 13013, 13021, 13029, 13037, 13045, 13053, 13061, 13069, 13077, 13085, 13093]

/-- JUMPDESTs of the runtime image, part 3. -/
def rtJ3h : List Nat := [13109, 13117, 13125, 13133, 13141, 13149, 13157, 13165, 13173, 13176, 13187, 13202, 13239, 13248, 13258, 13267, 13399, 13452, 13505, 13558, 13612, 13623, 13636, 21381, 21392, 21438, 21446, 21459, 21474, 21476]

/-- JUMPDESTs of the runtime image, part 4. -/
def rtJ4h : List Nat := [21738, 21750, 21827, 21896, 21906, 21916, 21927, 21937, 21956, 21966, 22010, 22034, 22040, 22072, 22087, 22197, 22218, 22223, 22388, 22534, 22632, 22668, 22706, 22715, 22754, 22799, 22803, 23000, 23006, 23010]

/-- JUMPDESTs of the runtime image, part 5 (from 23207). -/
def rtJ5t : List Nat := [23231, 23241, 23251, 23262, 23272, 23291, 23432, 23438, 23473, 23501, 23504, 23548, 23574, 23581, 23590, 23608, 23622, 23676, 23682, 23689, 23725, 23765, 23769, 23781, 23871, 23895, 23923, 23934, 23955, 24096]

def rtJDs : List Nat :=
  rtJ1h ++ 12714 :: (rtJ2h ++ 13101 :: (rtJ3h ++ 21728 :: (rtJ4h ++ 23207 :: rtJ5t)))

theorem rt_chain1 : chainR 0 (rtJ1h ++ [12714]) = true := by decide +kernel

theorem rt_chain2 : chainR 12714 (rtJ2h ++ [13101]) = true := by decide +kernel

theorem rt_chain3 : chainR 13101 (rtJ3h ++ [21728]) = true := by decide +kernel

theorem rt_chain4 : chainR 21728 (rtJ4h ++ [23207]) = true := by decide +kernel

theorem rt_chain5 : chainR 23207 rtJ5t = true := by decide +kernel

end L5j
