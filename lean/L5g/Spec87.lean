/- SPDX-License-Identifier: MIT
   The range check of the response decoder of DFQ87X2.

   flag_zero87: the masked flags `wand MASKF (accE87 cd)` are zero exactly when every field of the
   packed polynomial lies in [121, 2^20 - 121], which is the bound of ML-DSA-87 on the response
   (`ZRange87`: a coefficient 2^19 - field has absolute value below γ1 - β = 2^19 - 120).
   The words stored for the NTT body are those of the 65 decoder (Dec/Spec.lean: store_in,
   vOf_bounds, vOf_cong), which do not depend on the constants of the range check. -/
import L5g.Run87
import L5g.Window87
import MLDSA.KS.Dec.Spec

set_option autoImplicit false

namespace MLDSA.KS.L5g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Dec

def ZRange87 (cd : Nat → UInt8) : Prop := ∀ k, k < 256 → 121 ≤ zfld cd k ∧ zfld cd k ≤ 2^20 - 121

theorem chk_flags87 (A B M y : Nat) (L : List Win) (hy : y = cat dF L) (hA : cat W87.dA L + 1 = A)
    (hB : cat W87.dB L = B) (hM : cat dM L = M) (ht : tot L = 256) :
    wand M (wand (wsub B (wadd A y)) (wadd A y)) = W87.flags L := by
  have h1 : wadd A y = W87.Y1 L := by
    unfold wadd W W87.Y1
    rw [ht, hy, ← hA, show cat W87.dA L + 1 + cat dF L = cat dF L + cat W87.dA L + 1 by omega]
  have hlt : W87.Y1 L < 2^256 := by have := W87.Y1_lt L; rw [ht] at this; exact this
  have h2 : wsub B (W87.Y1 L) = W87.Y2 L := by
    unfold wsub W W87.Y2
    rw [ht, hB, Nat.mod_eq_of_lt hlt, show B + (2^256 - W87.Y1 L) = B + 2^256 - W87.Y1 L by omega]
  rw [h1, h2]
  unfold W87.flags wand
  rw [hM, Nat.and_comm, Nat.and_comm (W87.Y2 L)]

theorem consts_std87 : catS (fun s => 2^s.1 - 122) shStd + 1 = A87 ∧ catS (fun _ => 2^20 - 242) shStd = B87 := by
  decide +kernel

theorem consts_last87 : catS (fun s => 2^s.1 - 122) shL + 1 = AL87 ∧ catS (fun _ => 2^20 - 242) shL = BL87 := by
  decide +kernel

theorem blk_flags87 (cd : Nat → UInt8) (b : Nat) : wand MASKF (chk A87 B87 (Yw cd b)) = W87.flags (winsOf cd b) := by
  have hs : shOf (winsOf cd b) = shStd := rfl
  exact chk_flags87 A87 B87 MASKF _ _ (block_words cd b).1
    (by rw [cat_shape W87.dA (fun s => 2^s.1 - 122) (fun _ => rfl), hs]; exact consts_std87.1)
    (by rw [cat_shape W87.dB (fun _ => 2^20 - 242) (fun _ => rfl), hs]; exact consts_std87.2)
    (by rw [cat_shape dM (fun s => s.2) (fun _ => rfl), hs]; exact consts_std.2.2) rfl

theorem last_flags87 (cd : Nat → UInt8) (hz : ∀ i, 644 ≤ i → cd i = 0) :
    wand MASKF (chkL87 (yL cd)) = W87.flags (winsL cd) := by
  have hs : shOf (winsL cd) = shL := rfl
  refine chk_flags87 AL87 BL87 MASKF _ _ ?_
    (by rw [cat_shape W87.dA (fun s => 2^s.1 - 122) (fun _ => rfl), hs]; exact consts_last87.1)
    (by rw [cat_shape W87.dB (fun _ => 2^20 - 242) (fun _ => rfl), hs]; exact consts_last87.2)
    (by rw [cat_shape dM (fun s => s.2) (fun _ => rfl), hs]; exact consts_last.2.2) rfl
  rw [last_word cd hz]
  simp only [winsL, cat, dF]
  unfold Inv.pk; omega

theorem accF87_zero (cd : Nat → UInt8) (b : Nat) :
    wand MASKF (accF87 cd b) = 0 ↔ ∀ j, j ≤ b → W87.flags (winsOf cd j) = 0 := by
  induction b with
  | zero =>
    show wand MASKF (chk A87 B87 (Yw cd 0)) = 0 ↔ _
    rw [blk_flags87]
    constructor
    · intro h j hj
      rw [show j = 0 by omega]; exact h
    · intro h; exact h 0 (Nat.le_refl _)
  | succ b ih =>
    show wand MASKF (wor (chk A87 B87 (Yw cd (b + 1))) (accF87 cd b)) = 0 ↔ _
    rw [wand_wor, blk_flags87, ih]
    constructor
    · rintro ⟨h1, h2⟩ j hj
      by_cases e : j = b + 1
      · rw [e]; exact h1
      · exact h2 j (by omega)
    · intro h
      exact ⟨h (b + 1) (Nat.le_refl _), fun j hj => h j (by omega)⟩

theorem wins_range87 (cd : Nat → UInt8) (b : Nat) :
    (∀ p ∈ winsOf cd b, W87.InRange p) ↔
      ∀ k, k < 12 → 121 ≤ zfld cd (12 * b + k) ∧ zfld cd (12 * b + k) ≤ 2^20 - 121 := by
  constructor
  · intro h k hk
    have m (f : Nat) (w : Nat) (hm : (w, f, 2^19) ∈ winsOf cd b) : 121 ≤ f ∧ f ≤ 2^20 - 121 := h _ hm
    rcases (show k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 ∨ k = 6 ∨ k = 7 ∨ k = 8 ∨ k = 9 ∨ k = 10 ∨ k = 11
      by omega) with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
    · exact m _ 24 (by simp [winsOf])
    · exact m _ 24 (by simp [winsOf])
    · exact m _ 24 (by simp [winsOf])
    · exact m _ 24 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
    · exact m _ 20 (by simp [winsOf])
  · intro h p hp
    simp only [winsOf, List.mem_cons, List.mem_nil_iff, or_false] at hp
    rcases hp with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
      exact h _ (by decide)

theorem winsL_range87 (cd : Nat → UInt8) :
    (∀ p ∈ winsL cd, W87.InRange p) ↔ ∀ k, k < 4 → 121 ≤ zfld cd (252 + k) ∧ zfld cd (252 + k) ≤ 2^20 - 121 := by
  constructor
  · intro h k hk
    have m (f : Nat) (hm : (64, f, M64) ∈ winsL cd) : 121 ≤ f ∧ f ≤ 2^20 - 121 := h _ hm
    rcases (show k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 by omega) with rfl | rfl | rfl | rfl
    · exact m _ (by simp [winsL])
    · exact m _ (by simp [winsL])
    · exact m _ (by simp [winsL])
    · exact m _ (by simp [winsL])
  · intro h p hp
    simp only [winsL, List.mem_cons, List.mem_nil_iff, or_false] at hp
    rcases hp with rfl | rfl | rfl | rfl
    · exact h 0 (by decide)
    · exact h 1 (by decide)
    · exact h 2 (by decide)
    · exact h 3 (by decide)

/-- The 87 decoder rejects exactly the responses with a field outside [121, 2^20 - 121]. -/
theorem flag_zero87 (cd : Nat → UInt8) (hz : ∀ i, 644 ≤ i → cd i = 0) :
    wand MASKF (accE87 cd) = 0 ↔ ZRange87 cd := by
  unfold accE87
  rw [wand_wor, last_flags87 cd hz, accF87_zero, W87.window_flags _ (winsL_ok cd), winsL_range87]
  constructor
  · rintro ⟨hl, hb⟩ k hk
    by_cases h252 : k < 252
    · have := (wins_range87 cd (k / 12)).mp ((W87.window_flags _ (wins_ok cd (k / 12))).mp (hb (k / 12) (by omega)))
        (k % 12) (Nat.mod_lt _ (by decide))
      rwa [show 12 * (k / 12) + k % 12 = k by omega] at this
    · have := hl (k - 252) (by omega)
      rwa [show 252 + (k - 252) = k by omega] at this
  · intro h
    refine ⟨fun k hk => h _ (by omega), fun j hj => ?_⟩
    exact (W87.window_flags _ (wins_ok cd j)).mpr ((wins_range87 cd j).mpr (fun k hk => h _ (by omega)))

end MLDSA.KS.L5g
