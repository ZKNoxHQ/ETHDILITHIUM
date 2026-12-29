/- SPDX-License-Identifier: MIT
   The entry of `verify(bytes,bytes32,bytes)` in DFQ65X2H: from the first byte of the runtime to the
   decode stage. -/
import H4.Walk
import H4.V65X2
import MLDSA.KS.Host.Entry
set_option autoImplicit false

namespace MLDSA.KS.H4.V65X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim
open MLDSA.KS.Host (Abi3 OKW FAILW wslt_small)

set_option maxRecDepth 100000

def wA : List Ev := [.pu 48 [], .pu 20 [.v 5, .v 0], .jz (.v 6) true]

theorem wA_ok : walk I1 39 2000 0 [] 5 [true] =
    some (wA, 39, []) := by decide +kernel

def wB : List Ev := [.pu 48 [], .pu 20 [.v 5, .v 0], .jz (.v 6) false, .pu 53 [.c 0], .pu 28 [.c 224, .v 7], .pu 20 [.c 4207830273, .v 8], .jz (.v 9) true]

theorem wB_ok : walk I1 39 2000 0 [] 5 [false, true] =
    some (wB, 39, []) := by decide +kernel

def wC : List Ev := [.wr 82 [.c 64, .c 128], .pu 54 [], .pu 16 [.v 5, .c 4], .pu 21 [.v 6], .jz (.v 7) false, .pu 53 [.c 0], .pu 28 [.c 224, .v 8], .pu 20 [.c 38458136, .v 9], .jz (.v 10) false, .pu 52 [], .jz (.v 11) true, .pu 54 [], .pu 1 [.v 12, .c 115792089237316195423570985008687907853269984665640564039457584007913129639932], .pu 18 [.v 13, .c 96], .jz (.v 14) true, .pu 53 [.c 4], .pu 17 [.v 15, .c 18446744073709551615], .jz (.v 16) true, .pu 54 [], .pu 1 [.c 4, .v 15], .pu 1 [.v 18, .c 31], .pu 18 [.v 19, .v 17], .pu 21 [.v 20], .jz (.v 21) true, .pu 53 [.v 18], .pu 17 [.v 22, .c 18446744073709551615], .jz (.v 23) true, .pu 1 [.v 18, .c 32], .pu 1 [.v 18, .v 22], .pu 1 [.v 25, .c 32], .pu 17 [.v 26, .v 17], .jz (.v 27) true, .pu 53 [.c 68], .pu 17 [.v 28, .c 18446744073709551615], .jz (.v 29) true, .pu 54 [], .pu 1 [.c 4, .v 28], .pu 1 [.v 31, .c 31], .pu 18 [.v 32, .v 30], .pu 21 [.v 33], .jz (.v 34) true, .pu 53 [.v 31], .pu 17 [.v 35, .c 18446744073709551615], .jz (.v 36) true, .pu 1 [.v 31, .c 32], .pu 1 [.v 31, .v 35], .pu 1 [.v 38, .c 32], .pu 17 [.v 39, .v 30], .jz (.v 40) true]

theorem wC_ok : walk I1 785 2000 39 [] 5 [false, false, true, true, true, true, true, true, true, true, true, true] =
    some (wC, 785, [.v 35, .v 37, .v 22, .c 3909, .v 9]) := by decide +kernel

def wD : List Ev := [.pu 24 [.c 3909, .v 5], .jz (.v 9) true, .pu 63 [.v 1], .pu 3 [.v 2, .v 10], .jz (.v 11) true, .jz (.v 7) true, .wr 82 [.c 17728, .c 98], .wr 82 [.c 17824, .c 0], .pu 53 [.c 36], .wr 82 [.c 17826, .v 12], .wr 82 [.c 64, .c 17858], .wr 82 [.c 2272, .c 1036829295478026037710316140930652791116508914853706801996140073055342821376], .wr 82 [.c 2304, .c 115792089210356248756420345214020892766250353992003419616917011526809519390720]]

theorem wD_ok : walk I1 21684 2000 785 [.v 5, .v 6, .v 7, .c 3909, .v 8] 9 [true, true, true] =
    some (wD, 21684, [.v 6, .v 3, .c 22066, .c 980, .v 3, .v 6, .v 1, .c 4256509159, .v 8]) := by decide +kernel

def wL : List Ev := [.pu 24 [.c 3909, .v 5], .jz (.v 9) false]

theorem wL_ok : walk I1 999 2000 785 [.v 5, .v 6, .v 7, .c 3909, .v 8] 9 [false] =
    some (wL, 999, [.v 7, .v 6, .v 8]) := by decide +kernel

/-- The values written at deployment: this contract, the helper, its code hash, the kernels, the terminal kernel. -/
def Fv (impl helper hash fw T : Nat) : Nat → Nat
  | 0 => impl | 1 => helper | 2 => hash | 3 => fw | _ => T

theorem self39 {F : Nat → Nat} {E : Env3} (hI : I1.Ok F E) (hs : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨0, S, mem, rds⟩ buf ⟨39, S, mem, rds⟩ buf := by
  by_cases h : E.self = F 0
  · obtain ⟨ρ, m, r, b, ⟨rfl, rfl, rfl⟩, h⟩ := walk_run (T := S) (Q := fun _ m r b => m = mem ∧ r = rds ∧ b = buf) hI _ _ _ _ _ _ _ _ wB_ok
      (Nat.le_refl 5) nofun F mem rds buf (fun _ _ => rfl) (by
        play [wB, h, hs])
    exact h
  · obtain ⟨ρ, m, r, b, ⟨rfl, rfl, rfl⟩, h⟩ := walk_run (T := S) (Q := fun _ m r b => m = mem ∧ r = rds ∧ b = buf) hI _ _ _ _ _ _ _ _ wA_ok
      (Nat.le_refl 5) nofun F mem rds buf (fun _ _ => rfl) (by
        play [wA, h, hs])
    exact h

theorem run785 {F : Nat → Nat} {E : Env3} (hI : I1.Ok F E) {po so sl : Nat} (A : Abi3 E po so sl)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨39, S, mem, rds⟩ buf ⟨785, sl :: (4 + so + 32) :: 0 :: 3909 :: 0x24ad318 :: S, mstore mem 64 128, rds⟩ buf := by
  have hsel : wshr 224 (cdword E.toEnv.cd 0) = 0x24ad318 := A.sel
  have h1 := A.size
  have h2 := A.head
  have h3 := A.pob
  have h4 := A.sob
  have w1 : wadd 4 po = 4 + po := Rec.wadd_small 4 po (by omega)
  have w2 : wadd 4 so = 4 + so := Rec.wadd_small 4 so (by omega)
  have w3 : wadd (4 + po) 31 = 4 + po + 31 := Rec.wadd_small _ _ (by omega)
  have w4 : wadd (4 + so) 31 = 4 + so + 31 := Rec.wadd_small _ _ (by omega)
  have w5 : wadd (4 + po) 0 = 4 + po := Rec.wadd_small _ _ (by omega)
  have w6 : wadd (4 + po) 32 = 4 + po + 32 := Rec.wadd_small _ _ (by omega)
  have w7 : wadd (4 + so) sl = 4 + so + sl := Rec.wadd_small _ _ (by omega)
  have w8 : wadd (4 + so + sl) 32 = 4 + so + sl + 32 := Rec.wadd_small _ _ (by omega)
  have w9 : wadd (4 + so) 32 = 4 + so + 32 := Rec.wadd_small _ _ (by omega)
  have w0 : wadd E.cdsize 115792089237316195423570985008687907853269984665640564039457584007913129639932 = E.cdsize - 4 := by
    rw [show (115792089237316195423570985008687907853269984665640564039457584007913129639932 : Nat) = 2^256 - 1 - 3 by decide]
    show (E.cdsize + (2^256 - 1 - 3)) % 2^256 = E.cdsize - 4
    omega
  have c0 : ¬ E.cdsize < 4 := by omega
  have c1 : wslt (E.cdsize - 4) 96 = 0 := by rw [wslt_small _ _ (by omega) (by decide), if_neg (by omega)]
  have c2 : ¬ 18446744073709551615 < po := by omega
  have c3 : wslt (4 + po + 31) E.cdsize = 1 := by rw [wslt_small _ _ (by omega) (by omega), if_pos (by omega)]
  have c4 : ¬ E.cdsize < 4 + po + 32 := by omega
  have c5 : ¬ 18446744073709551615 < so := by omega
  have c6 : wslt (4 + so + 31) E.cdsize = 1 := by rw [wslt_small _ _ (by omega) (by omega), if_pos (by omega)]
  have c7 : ¬ 18446744073709551615 < sl := by omega
  have c8 : ¬ E.cdsize < 4 + so + sl + 32 := by omega
  obtain ⟨ρ, m, r, b, ⟨h5, rfl, rfl, rfl⟩, h⟩ := walk_run (T := S)
    (Q := fun ρ m r b => vals ρ [.v 35, .v 37, .v 22, .c 3909, .v 9] = [sl, 4 + so + 32, 0, 3909, 0x24ad318] ∧
      m = mstore mem 64 128 ∧ r = rds ∧ b = buf) hI _ _ _ _ _ _ _ _ wC_ok
      (Nat.le_refl 5) nofun F mem rds buf (fun _ _ => rfl) (by
        play [wC, hsel, A.value, A.hpo, A.hso, A.hpk, A.hsl, w1, w2, w3, w4, w5, w6, w7, w8, w9, w0, c0, c1, c2,
          c3, c4, c5, c6, c7, c8])
  rw [h5] at h
  exact h

/-- The memory at the decode stage. -/
abbrev e6 (E : Env3) (mem : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore (mstore mem 17728 98) 17824 0) 17826
    (cdword E.toEnv.cd 36)) 64 17858) 0x8e0 OKW) 0x900 FAILW

theorem run21684 {F : Nat → Nat} {E : Env3} (hI : I1.Ok F E) (hc : E.codehash (F 1) = F 2) (hc2 : F 2 < 2^256) (y : Nat)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    Run E ⟨785, 3909 :: y :: 0 :: 3909 :: 0x24ad318 :: S, mem, rds⟩ buf
      ⟨21684, y :: F 3 :: 0x5632 :: 980 :: F 3 :: y :: F 1 :: 0xfdb52ce7 :: 0x24ad318 :: S, e6 E mem, rds⟩ buf := by
  have x1 : wxor 3909 3909 = 0 := Nat.xor_self _
  have x2 : wsub (F 2) (F 2) = 0 := by show (F 2 + (2^256 - F 2 % 2^256)) % 2^256 = 0; omega
  let ρ0 : Nat → Nat := fun i => if i = 5 then 3909 else if i = 6 then y else if i = 7 then 0 else if i = 8 then 0x24ad318 else F i
  obtain ⟨ρ, m, r, b, ⟨h5, rfl, rfl, rfl⟩, h⟩ := walk_run (T := S)
    (Q := fun ρ m r b => vals ρ [.v 6, .v 3, .c 22066, .c 980, .v 3, .v 6, .v 1, .c 4256509159, .v 8] = [y, F 3, 0x5632, 980, F 3, y, F 1, 0xfdb52ce7, 0x24ad318] ∧
      m = e6 E mem ∧ r = rds ∧ b = buf) hI _ _ _ _ _ _ _ _ wD_ok (by decide) (bdB_iff (by decide)) ρ0 mem rds buf
      (fun i hi => by have : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]) (by
        play [wD, ρ0, hc, x1, x2])
  rw [h5] at h
  exact h

end MLDSA.KS.H4.V65X2
