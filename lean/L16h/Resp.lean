/- SPDX-License-Identifier: MIT
   L16h: the responses of the tail of DFS44G3 / DFS44G3C against the base model. The fields that L16b's decoder
   reads from the copy of response r at ZB (`zfM`) are the fields 256 r + F of `fields .l44 sig`; the lifted fields
   (`liftF`) give Noble's response polynomials (L16f `negPoly_lift`); the guard of the four accumulators is zero
   exactly when `goodN .l44` accepts the response. -/
import L16g.Tail
import L5e.Link44
import L16f.Row

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-- The fields of a response copied to ZB are the fields of the base model. -/
theorem zfM_field (mem : Nat → Nat) (bs : Bytes) (r : Nat)
    (h : ∀ i, i < 576 → mem (10912 + i) = (bs.getD (576 * r + i) 0).toNat) (F : Nat) (hF : F < 256) :
    L16b.zfM mem F = fieldN 18 (little bs) (256 * r + F) := by
  apply Nat.eq_of_testBit_eq
  intro i
  unfold L16b.zfM fieldN
  rw [Dec.bitsVal_testBit, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  by_cases hi : i < 18
  · simp only [hi, decide_true, Bool.true_and]
    rw [Dec.little_testBit, show L16b.ZB = 10912 from rfl, h _ (by omega),
      show (i + 18 * (256 * r + F)) / 8 = 576 * r + (18 * F + i) / 8 by omega,
      show (i + 18 * (256 * r + F)) % 8 = (18 * F + i) % 8 by omega]
  · simp [hi]

theorem liftF_field (mem : Nat → Nat) (bs : Bytes) (r : Nat)
    (h : ∀ i, i < 576 → mem (10912 + i) = (bs.getD (576 * r + i) 0).toNat) (F : Nat) (hF : F < 256) :
    L16b.liftF mem F = 8249345 + fieldN 18 (little bs) (256 * r + F) := by
  unfold L16b.liftF; rw [zfM_field mem bs r h F hF]; rfl

/-- In range (`InR`, the decoder's bound) is Noble's bound on a field of the response. -/
theorem inR_good (x : Nat) (i : Nat) :
    L5e.InR (fieldN 18 x i) ↔ zGoodNoble .l44 (fieldN Level.l44.zBits x i) = true := by
  have hf : fieldN 18 x i < 2 ^ 18 := by unfold fieldN; exact Nat.mod_lt _ (by decide)
  rw [show Level.l44.zBits = 18 from rfl, ← zGood_eq .l44 _ (by rw [show Level.l44.gamma1 = 131072 from rfl]; omega)]
  unfold zGoodEvm L5e.InR
  rw [decide_eq_true_eq, show Level.l44.gamma1 = 131072 from rfl, show Level.l44.beta = 78 from rfl]

/-- **The guard of the tail is the norm check of the base model.** -/
theorem guard_good (w : Nat → Nat → Nat) (D : Nat → Nat → Nat) (bs : Bytes)
    (hg : ∀ r, r < 4 → ((∀ j, j < 4 → w r j &&& L16b.guardWords.getD j 0 = 0) ↔
      ∀ F, F < 256 → L5e.InR (L16b.zfM (D r) F)))
    (hD : ∀ r, r < 4 → ∀ i, i < 576 → D r (10912 + i) = (bs.getD (576 * r + i) 0).toNat) :
    L16b.guardVal (L16b.accAfter w 0) (L16b.accAfter w 1) (L16b.accAfter w 2) (L16b.accAfter w 3) = 0 ↔
      goodN .l44 (little bs) = true := by
  rw [L16b.guard_iff_range w D (fun r hr => (hg r hr).trans
    ⟨fun h F hF => (L16b.not_oor_iff _ (L16b.zfM_lt _ _)).mpr (h F hF),
     fun h F hF => (L16b.not_oor_iff _ (L16b.zfM_lt _ _)).mp (h F hF)⟩)]
  unfold goodN
  rw [List.all_eq_true]
  constructor
  · intro h i hi
    have hi' : i < 4 * 256 := List.mem_range.mp hi
    have := h (i / 256) (by omega) (i % 256) (Nat.mod_lt _ (by decide))
    rw [zfM_field _ bs _ (hD _ (by omega)) _ (Nat.mod_lt _ (by decide)),
      show 256 * (i / 256) + i % 256 = i from Nat.div_add_mod i 256] at this
    exact (inR_good _ _).mp this
  · intro h r hr F hF
    rw [zfM_field _ bs _ (hD r hr) F hF]
    exact (inR_good _ _).mpr (h _ (List.mem_range.mpr (by show 256 * r + F < 4 * 256; omega)))

end L16h
