/- SPDX-License-Identifier: MIT
   L19c: the EVM's JUMPDEST analysis of a long image in segments.

   L3c's `chainG` walks from one listed JUMPDEST to the next; between two jump targets of a constructor's run
   there can be 12 KB of instructions without a JUMPDEST. `segOK TOP N ps a b ds`: the walk from the instruction
   start a reaches b (L3c's `rwalkG`, refusing the windows ps) and the chain from a meets ds. `seg_step`: if a is
   an instruction start of a code that agrees with the image outside the windows, so is b, and every element of
   ds is a jump destination (`isJD`). Each segment is one `decide +kernel` of its own module.

   `gcode_off`: the code of a constructor's frame (init code, then the 32-byte argument) agrees with the image
   of the init code outside the window [L, L + 32). -/
import L3c.Gen
import L19c.Sym
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19c
open MLDSA.KS.Deploy (isJD walk getB)

def segOK (TOP N : Nat) (ps : List Nat) (a b : Nat) (ds : List Nat) : Bool :=
  L3c.rwalkG TOP N ps (b - a + 1) a b && L3c.chainG TOP N ps a ds

theorem seg_step (TOP N : Nat) (ps : List Nat) (code : Nat → Nat)
    (hc : ∀ p, L3c.inP ps p = false → code p = L3c.imgB TOP N p) (a b : Nat) (ds : List Nat)
    (ha : walk code (a + 1) 0 a = true) (h : segOK TOP N ps a b ds = true) :
    walk code (b + 1) 0 b = true ∧ ∀ d ∈ ds, isJD code d = true := by
  simp only [segOK, Bool.and_eq_true] at h
  refine ⟨?_, L3c.chainG_sound TOP N ps code hc ds a ha h.2⟩
  have w1 := L3c.walk_of_rwalkG TOP N ps code hc _ _ _ h.1
  have w := MLDSA.KS.Deploy.walk_fuel code _ _ _ (MLDSA.KS.Deploy.walk_trans code _ _ 0 a b ha w1)
  rw [Nat.sub_zero] at w
  exact w

theorem gcode_off (L K h : Nat) : ∀ p, L3c.inP [L] p = false → gcode L K h p = L3c.imgB L K p := by
  intro p hp
  simp only [L3c.inP, L3c.inW, List.any_cons, List.any_nil, Bool.or_false, Bool.and_eq_false_iff,
    decide_eq_false_iff_not, Nat.not_le, Nat.not_lt] at hp
  unfold gcode L3c.imgB
  by_cases h1 : p < L
  · rw [if_pos h1, if_pos h1]
  · rw [if_neg h1, if_neg h1, if_neg (by omega)]

end L19c
