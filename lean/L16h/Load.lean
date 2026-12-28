/- SPDX-License-Identifier: MIT
   L16h: the 64 challenge words that the tail loads from the slots (L16g `ldW`) are the forward kernel's input
   words (L16a `xword`) of minus the challenge. -/
import L16h.Rec
import L16g.Tail
import L16a.Spec

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (bt)

theorem j32 (j : Nat) (hj : j < 32) : j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 ∨ j = 7 ∨ j = 8 ∨ j = 9 ∨ j = 10 ∨ j = 11 ∨ j = 12 ∨ j = 13 ∨ j = 14 ∨ j = 15 ∨ j = 16 ∨ j = 17 ∨ j = 18 ∨ j = 19 ∨ j = 20 ∨ j = 21 ∨ j = 22 ∨ j = 23 ∨ j = 24 ∨ j = 25 ∨ j = 26 ∨ j = 27 ∨ j = 28 ∨ j = 29 ∨ j = 30 ∨ j = 31 := by omega

/-- The word read 4 bytes before the slots 4 v .. 4 v + 3. -/
abbrev Xv (f : Nat → Nat) (v : Nat) : Nat :=
  f v * 2 ^ 32 + f (v + 64) * 2 ^ 88 + f (v + 128) * 2 ^ 144 + f (v + 192) * 2 ^ 200

theorem slot_word (m : Nat → Nat) (p : Ball.Signed) (R : SlotRep m p) (h0 : ∀ i, i < 4 → m (252 + i) = 0)
    (v : Nat) (hv : v < 64) : wordAt m (252 + 28 * v) = Xv (fun k => negrep (p k)) v := by
  have hq : ∀ k, negrep (p k) < 2 ^ 23 := fun k => Nat.lt_of_lt_of_le (negrep_lt _) (by decide)
  have hpre : ∀ j, j < 4 → m (252 + 28 * v + j) = 0 := by
    intro j hj
    by_cases v0 : v = 0
    · subst v0; exact h0 j hj
    · have e := R (v - 1) (by omega) (3 + j) (by omega)
      have ea : 256 + 7 * sidx (v - 1) + (3 + j) = 252 + 28 * v + j := by unfold sidx; omega
      rw [ea] at e
      rw [e]; unfold encB; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  have hsl : ∀ j, 4 ≤ j → j < 32 → m (252 + 28 * v + j) = encB (negrep (p (v + 64 * (3 - (j - 4) / 7)))) ((j - 4) % 7) := by
    intro j h1 h2
    have e := R (v + 64 * (3 - (j - 4) / 7)) (by omega) ((j - 4) % 7) (Nat.mod_lt _ (by decide))
    have e1 : (v + 64 * (3 - (j - 4) / 7)) % 64 = v := by omega
    have e2 : (v + 64 * (3 - (j - 4) / 7)) / 64 = 3 - (j - 4) / 7 := by omega
    have ea : 256 + 7 * sidx (v + 64 * (3 - (j - 4) / 7)) + (j - 4) % 7 = 252 + 28 * v + j := by
      unfold sidx; rw [e1, e2]; omega
    rw [ea] at e; exact e
  apply MLDSA.KS.Rec.wordAt_bytes
  · have := hq v; have := hq (v + 64); have := hq (v + 128); have := hq (v + 192)
    unfold Xv; dsimp only; omega
  · intro j hj
    have a0 := hq v; have a1 := hq (v + 64); have a2 := hq (v + 128); have a3 := hq (v + 192)
    unfold Xv
    dsimp only
    rcases j32 j hj with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    first
    | (rw [hpre _ (by decide)]; simp only [bt, Nat.reduceLT, Nat.reduceSub, Nat.reducePow, ite_true]; omega)
    | (rw [hsl _ (by decide) (by decide)]
       simp only [encB, bt, Nat.reduceLT, Nat.reduceSub, Nat.reducePow, Nat.reduceDiv, Nat.reduceMod, Nat.reduceMul,
         Nat.reduceAdd, ite_true, ite_false, Nat.reduceEqDiff, Nat.add_zero]
       omega)

/-- **The loaded challenge words are the forward kernel's input words** of the polynomial in the slots. -/
theorem ldW_xword (m : Nat → Nat) (p : Ball.Signed) (R : SlotRep m p) (h0 : ∀ i, i < 4 → m (252 + i) = 0)
    (v : Nat) (hv : v < 64) : L16g.T.ldW m v = L16a.xword (fun k => negrep (p k)) v := by
  have hq : ∀ k, negrep (p k) < 2 ^ 23 := fun k => Nat.lt_of_lt_of_le (negrep_lt _) (by decide)
  have a0 := hq v; have a1 := hq (v + 64); have a2 := hq (v + 128); have a3 := hq (v + 192)
  unfold L16g.T.ldW L16a.xword
  rw [slot_word m p R h0 v hv]
  unfold Xv
  dsimp only
  generalize negrep (p v) = A at *
  generalize negrep (p (v + 64)) = B at *
  generalize negrep (p (v + 128)) = C at *
  generalize negrep (p (v + 192)) = D at *
  have hc : v % 8 < 8 := Nat.mod_lt _ (by decide)
  generalize v % 8 = c at *
  have : c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 ∨ c = 4 ∨ c = 5 ∨ c = 6 ∨ c = 7 := by omega
  rcases this with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    simp only [L16a.SHIFT, wshr, wshl, W, List.getD_cons_zero, List.getD_cons_succ, Nat.reduceLT, ite_true,
      Nat.reducePow, Nat.reduceAdd] <;> omega

end L16h
