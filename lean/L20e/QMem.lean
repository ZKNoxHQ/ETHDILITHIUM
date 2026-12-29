/- SPDX-License-Identifier: MIT
   L20e: the memory of the context entry at pc 3458 (`memC4`: L19b's decode memory `memK4 … 7` with the free
   pointer P + 34176 at 64, the length 64 at the slot P + 22648 and the helper's answer on c~ at P + 24496) and its
   facts: `ChalMem` (for the challenge stage, L20e/QChal), `At3493P` and `TxMem` (for the tail, L20e/QFin) of
   any memory that agrees with it on [96, P + 22648). -/
import L20e.QChal
import L20e.QRow

set_option autoImplicit false

namespace L20e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L17b L17f
open L19b.C87 (memT4 memZ4 memK4 cdB)
open MLDSA.KS.Rec (wordAt_congr)
open L12i (wm_hi map_bytes mstore_lt_hi)
open L17g (mstore_byte87)

/-- The memory at pc 3458 of the context entry. -/
def memC4 (cd : Nat → UInt8) (dC dM cl ml sg P : Nat) (Bh : List Nat) (Z : Nat → List Nat) (T : List Nat) :
    Nat → Nat :=
  writeMem (mstore (mstore (memK4 cd dC dM cl ml sg P Bh Z 7) 64 (P + 34176)) (P + 22648) 64) (P + 24496) (T.take 136)

section
variable (cd : Nat → UInt8) (dC dM cl ml sg P : Nat) (Bh : List Nat) (Z : Nat → List Nat)

theorem memK4_mid : ∀ k a, a < P + 1088 → memK4 cd dC dM cl ml sg P Bh Z k a = memZ4 cd dC dM cl ml sg P Bh a
  | 0, _, _ => rfl
  | k + 1, a, ha => by
    show writeMem (memK4 cd dC dM cl ml sg P Bh Z k) (P + 1088 + 3080 * k) ((Z k).take 3080) a = _
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), memK4_mid k a ha]

theorem memK4_top : ∀ k, k ≤ 7 → ∀ a, P + 1088 + 3080 * k ≤ a →
    memK4 cd dC dM cl ml sg P Bh Z k a = memZ4 cd dC dM cl ml sg P Bh a
  | 0, _, _, _ => rfl
  | k + 1, hk, a, ha => by
    show writeMem (memK4 cd dC dM cl ml sg P Bh Z k) (P + 1088 + 3080 * k) ((Z k).take 3080) a = _
    have := List.length_take_le 3080 (Z k)
    rw [writeMem_out _ _ _ _ (Or.inr (by omega)), memK4_top k (by omega) a (by omega)]

theorem memK4_z (hZ : ∀ j, j < 7 → (Z j).length = 3080) :
    ∀ k, k ≤ 7 → ∀ j x, j < k → x < 3080 →
      memK4 cd dC dM cl ml sg P Bh Z k (P + 1088 + 3080 * j + x) = (Z j).getD x 0
  | 0, _, _, _, hj, _ => absurd hj (Nat.not_lt_zero _)
  | k + 1, hk, j, x, hj, hx => by
    show writeMem (memK4 cd dC dM cl ml sg P Bh Z k) (P + 1088 + 3080 * k) ((Z k).take 3080) _ = _
    have tl : ((Z k).take 3080).length = 3080 := by simp [hZ k (by omega)]
    by_cases h : j = k
    · subst h
      rw [writeMem_in _ _ _ _ (by rw [tl]; exact hx), MLDSA.KS.Host.getD_take' _ _ _ _ hx]
    · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), memK4_z hZ k (by omega) j x (by omega) hx]

theorem memK4_hi (hP : P = 226 + cl + ml) : ∀ k, k ≤ 7 → ∀ a, P + 22648 ≤ a → memK4 cd dC dM cl ml sg P Bh Z k a < 256 := by
  have h0 : ∀ x, P + 22648 ≤ x → (fun _ => 0 : Nat → Nat) x < 256 := fun _ _ => show (0 : Nat) < 256 by decide
  have hT : ∀ x, P + 22648 ≤ x → memT4 cd dC dM cl ml sg P x < 256 := by
    unfold memT4 L17f.hintIn87
    refine wm_hi _ _ _ _ ?_ (Or.inr (map_bytes _ _))
    refine mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ ?_)
    refine wm_hi _ _ _ _ (wm_hi _ _ _ _ ?_ (Or.inl (by simp [cdB]; omega))) (Or.inl (by simp [cdB]; omega))
    exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ h0)
  have hZ : ∀ x, P + 22648 ≤ x → memZ4 cd dC dM cl ml sg P Bh x < 256 := by
    unfold memZ4 cdB
    exact wm_hi _ _ _ _ (wm_hi _ _ _ _ hT (Or.inl (by have := List.length_take_le 256 Bh; omega))) (Or.inr (map_bytes _ _))
  intro k
  induction k with
  | zero => intro _; exact hZ
  | succ k ih =>
    intro hk
    show ∀ a, P + 22648 ≤ a → writeMem (memK4 cd dC dM cl ml sg P Bh Z k) (P + 1088 + 3080 * k) ((Z k).take 3080) a < 256
    have := List.length_take_le 3080 (Z k)
    exact wm_hi _ _ _ _ (ih (by omega)) (Or.inl (by omega))

theorem memT4_lo (a : Nat) (h : a < 96) : memT4 cd dC dM cl ml sg P a < 256 := by
  unfold memT4
  rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
  apply mstore_byte87; apply mstore_byte87
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega))]
  apply mstore_byte87; apply mstore_byte87
  show (0 : Nat) < 256
  decide

/-- **The facts of the memory at pc 3458 used by the challenge stage.** -/
theorem memC4_chal (hP : P = 226 + cl + ml) (hPb : P < 2^32) (T : List Nat) (hTl : T.length = 136)
    (hTb : ∀ v ∈ T, v < 256) (ct : List Nat) (hct : ct = cdB cd sg 64) (hT : T = MLDSA.KS.Host.shakeK ct) :
    ChalMem P ct (memC4 cd dC dM cl ml sg P Bh Z T) where
  lo a ha := by
    unfold memC4
    rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
    apply mstore_byte87; apply mstore_byte87
    rw [memK4_mid _ _ _ _ _ _ _ _ _ 7 a (by omega)]
    unfold memZ4
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega))]
    exact memT4_lo _ _ _ _ _ _ _ a ha
  hi a ha := by
    unfold memC4
    refine wm_hi _ _ _ _ ?_ (Or.inr (fun v hv => hTb v (List.mem_of_mem_take hv))) a ha
    exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (memK4_hi _ _ _ _ _ _ _ _ _ hP 7 (by decide)))
  fp := by
    rw [wordAt_congr _ (mstore (memK4 cd dC dM cl ml sg P Bh Z 7) 64 (P + 34176)) 64 (fun j hj => by
      unfold memC4
      rw [writeMem_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl (by omega))]),
      rd_same, Nat.mod_eq_of_lt (by omega)]
  len := by
    rw [wordAt_congr _ (mstore (mstore (memK4 cd dC dM cl ml sg P Bh Z 7) 64 (P + 34176)) (P + 22648) 64)
      (P + 22648) (fun j hj => by
      unfold memC4
      rw [writeMem_out _ _ _ _ (Or.inl (by omega))]), rd_same]
  rct := by
    rw [hct]
    apply (rm_eq_iff _ _ _ _ (by simp [cdB])).mpr
    intro j hj
    unfold memC4
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega)), memK4_top _ _ _ _ _ _ _ _ _ 7 (by decide) _ (by omega)]
    unfold memZ4 cdB
    rw [MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), MLDSA.KS.Host.getD_range_map _ _ _ hj,
      show P + 22680 + j - (P + 22680) = j by omega]
  str j hj := by
    unfold memC4
    rw [writeMem_in _ _ _ _ (by rw [List.length_take]; omega), MLDSA.KS.Host.getD_take' _ _ _ _ hj, hT]

/-- **The facts of the memory at pc 3493 used by the rows** (a memory agreeing with `memC4` on [96, P + 22648)
    and holding the challenge answer at P + 22648). -/
theorem at3493_ofP (T Bc : List Nat) (M' : Nat → Nat) (hBl : Bh.length = 256)
    (hZl : ∀ j, j < 7 → (Z j).length = 3080)
    (hag : ∀ a, 96 ≤ a → a < P + 22648 → M' a = memC4 cd dC dM cl ml sg P Bh Z T a)
    (hcs : ∀ x, x < 3080 → M' (P + 22648 + x) = Bc.getD x 0) : At3493P P Bh Z Bc M' := by
  have mid : ∀ a, 96 ≤ a → a < P + 22648 → M' a = memK4 cd dC dM cl ml sg P Bh Z 7 a := fun a h1 h2 => by
    rw [hag a h1 h2]
    unfold memC4
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl h2), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
  refine ⟨fun x hx => ?_, fun j x hj hx => ?_, hcs⟩
  · rw [mid _ (by omega) (by omega), memK4_mid _ _ _ _ _ _ _ _ _ 7 _ (by omega)]
    unfold memZ4
    rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_in _ _ _ _ (by rw [List.length_take]; omega),
      MLDSA.KS.Host.getD_take' _ _ _ _ hx]
  · rw [mid _ (by omega) (by omega), memK4_z _ _ _ _ _ _ _ _ _ hZl 7 (by decide) j x (by omega) hx]

/-- The transcript fields of `memT4`. -/
theorem memT4_len (hP : P = 226 + cl + ml) (hPb : P < 2^32) : wordAt (memT4 cd dC dM cl ml sg P) 128 = P - 160 := by
  unfold memT4
  rw [wordAt_congr _ (mstore (writeMem (writeMem (mstore L12g.M0 224 (wshl 240 cl)) 226 (cdB cd dC cl)) (226 + cl)
    (cdB cd dM ml)) 128 (66 + (cl + ml))) 128 (fun j hj => by
      rw [writeMem_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]), rd_same,
    Nat.mod_eq_of_lt (by omega)]
  omega

theorem memT4_tx (hP : P = 226 + cl + ml) (hc : cl ≤ 255) (i : Nat) (hi : i < P - 224) :
    memT4 cd dC dM cl ml sg P (224 + i) % 256 =
      ((0 :: cl :: (cdB cd dC cl ++ cdB cd dM ml)).getD i 0) := by
  unfold memT4
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
    MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
  by_cases h2 : 2 ≤ i
  · obtain ⟨t, rfl⟩ : ∃ t, i = t + 2 := ⟨i - 2, by omega⟩
    show _ = (cdB cd dC cl ++ cdB cd dM ml).getD t 0
    by_cases hcl : t < cl
    · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), show 224 + (t + 2) = 226 + t by omega,
        writeMem_in _ _ _ _ (by simp [cdB]; omega), List.getD_eq_getElem?_getD (l := cdB cd dC cl ++ _),
        List.getElem?_append_left (by simp [cdB]; omega), ← List.getD_eq_getElem?_getD]
      unfold cdB
      rw [MLDSA.KS.Host.getD_range_map _ _ _ hcl, Nat.mod_eq_of_lt (UInt8.toNat_lt _)]
    · rw [show 224 + (t + 2) = 226 + cl + (t - cl) by omega, writeMem_in _ _ _ _ (by simp [cdB]; omega),
        List.getD_eq_getElem?_getD (l := cdB cd dC cl ++ _),
        List.getElem?_append_right (by simp [cdB]; omega), ← List.getD_eq_getElem?_getD]
      have e : t - (cdB cd dC cl).length = t - cl := by simp [cdB]
      rw [e]
      unfold cdB
      rw [MLDSA.KS.Host.getD_range_map _ _ _ (by omega), Nat.mod_eq_of_lt (UInt8.toNat_lt _)]
  · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega))]
    have hv : wshl 240 cl = 2 ^ 240 * cl := by
      unfold wshl W
      rw [if_pos (by decide), Nat.mul_comm, Nat.mod_eq_of_lt]
      calc 2^240 * cl < 2^240 * 256 := Nat.mul_lt_mul_of_pos_left (by omega) (Nat.two_pow_pos _)
        _ = 2^248 := by rw [show (256:Nat) = 2^8 from rfl, ← Nat.pow_add]
        _ < 2^256 := Nat.pow_lt_pow_right (by decide) (by decide)
    have e30 : (256 : Nat) ^ 30 = 2 ^ 240 := by rw [show (256 : Nat) = 2 ^ 8 from rfl, ← Nat.pow_mul]
    have hpos : 0 < 2 ^ 240 := Nat.two_pow_pos _
    rcases (show i = 0 ∨ i = 1 by omega) with rfl | rfl
    · rw [MLDSA.KS.Rec.mstore_in _ _ _ _ (by decide), hv]
      unfold MLDSA.KS.Dec.bt
      rw [if_pos (by decide), show (256 : Nat) ^ (31 - 0) = 2 ^ 240 * 256 by
          rw [show 31 - 0 = 30 + 1 from rfl, Nat.pow_succ, e30], Nat.mul_div_mul_left _ _ hpos,
        Nat.div_eq_of_lt (by omega)]
      rfl
    · rw [MLDSA.KS.Rec.mstore_in _ _ _ _ (by decide), hv]
      unfold MLDSA.KS.Dec.bt
      rw [if_pos (by decide), show 31 - 1 = 30 from rfl, e30, Nat.mul_div_cancel_left _ hpos, Nat.mod_mod,
        Nat.mod_eq_of_lt (by omega)]
      rfl

end

end L20e
