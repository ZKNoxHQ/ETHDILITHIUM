/- SPDX-License-Identifier: MIT
   W4: the template that the header writes at t (the work area plus 0xdc0): 800 bytes copied from past the end of the
   calldata (zero), lanes 0..3 from rho and lane 20 = 2^63, as in L6c/TplMem.lean, at any address. -/
import L6c.TplMem
import W4.ModelCd

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host
open MLDSA.KS.Dec (bt)

/-- The template, written over Mpre. -/
def tplAt (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a t : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore (writeMem Mpre t ((List.range 800).map fun i => (cd (cdsize + i)).toNat))
    t (le64 (cdf cd a) 0)) (t + 32) (le64 (cdf cd a) 8)) (t + 64) (le64 (cdf cd a) 16)) (t + 96) (le64 (cdf cd a) 24))
    (t + 640) 0x8000000000000000

theorem tplAt_st (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a t : Nat) (hz : ∀ i, cd (cdsize + i) = 0) :
    StAt (tplAt Mpre cd cdsize a t) t (tplLanes (Wire.cdBytes cd a 32)) := by
  have hf : ∀ x, cdf cd a x < 256 := fun x => UInt8.toNat_lt _
  have hl : ∀ o, le64 (cdf cd a) o % 2^256 = le64 (cdf cd a) o := fun o =>
    Nat.mod_eq_of_lt (Nat.lt_trans (le64_lt _ _ hf) (by decide))
  intro i hi
  unfold tplAt
  by_cases h0 : i = 0
  · subst h0
    rw [show t + 32 * 0 = t from rfl, rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega),
      rd_ne _ _ _ _ (by omega), rd_same, hl, ← tpl_lane cd a 0 (by decide)]
  by_cases h1 : i = 1
  · subst h1
    rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega),
      rd_same, hl, ← tpl_lane cd a 1 (by decide)]
  by_cases h2 : i = 2
  · subst h2
    rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_same, hl, ← tpl_lane cd a 2 (by decide)]
  by_cases h3 : i = 3
  · subst h3
    rw [rd_ne _ _ _ _ (by omega), rd_same, hl, ← tpl_lane cd a 3 (by decide)]
  by_cases h20 : i = 20
  · subst h20
    rw [rd_same]
    unfold tplLanes
    rw [if_neg (by decide), if_pos rfl]
  rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega),
    rd_ne _ _ _ _ (by omega)]
  have e : tplLanes (Wire.cdBytes cd a 32) i = 0 := by
    unfold tplLanes; rw [if_neg (by omega), if_neg h20]
  rw [e]
  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  rw [wm_in_map _ _ _ _ _ (by omega) (by omega), hz _]
  unfold bt
  rw [if_pos hj, Nat.zero_div, Nat.zero_mod]
  rfl

theorem tplAt_lt (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a t : Nat) (h : ∀ x, Mpre x < 256) :
    ∀ x, tplAt Mpre cd cdsize a t x < 256 := by
  unfold tplAt
  refine Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ ?_))))
  intro x
  by_cases hx : t ≤ x ∧ x < t + 800
  · rw [wm_in_map _ _ _ _ _ hx.1 hx.2]; exact UInt8.toNat_lt _
  · rw [Q.wm_out _ _ _ _ (by rw [List.length_map, List.length_range]; omega)]; exact h x

theorem tplAt_out (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a t x : Nat) (hx : x < t ∨ t + 800 ≤ x) :
    tplAt Mpre cd cdsize a t x = Mpre x := by
  unfold tplAt
  rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Q.wm_out _ _ _ _ (by rw [List.length_map, List.length_range]; omega)]

/-! ### The mask -/

theorem level_cases (p : Level) : (p.k = 4 ∧ p.l = 4) ∨ (p.k = 6 ∧ p.l = 5) ∨ (p.k = 8 ∧ p.l = 7) := by
  cases p <;> decide

/-- The mask word of the code is the mask of the model. -/
theorem maskW_big (cd : Nat → UInt8) (p : Level) (w : Nat) :
    maskW cd (p.k * p.l + 7) w = MLDSA.big (Wire.cdBytes cd (w + 1) ((p.k * p.l + 7) / 8)) := by
  rw [big_cdBytes]
  have hc := (cd w).toNat_lt
  have gen : ∀ (n7 M s : Nat), M ≤ 31 → n7 / 8 = M →
      wsub 256 (wand n7 0xfffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff8) = s → s = 256 - 8 * M → 0 < M →
      maskW cd n7 w = wordN M (fun x => (cd x).toNat) (w + 1) := by
    intro n7 M s hM hn hs hs' hM0
    obtain ⟨R, hR, h⟩ := cdword_split cd w M hM
    have hY : wordN M (fun x => (cd x).toNat) (w + 1) < 256 ^ M := wordN_lt _ _ _ (fun i _ => UInt8.toNat_lt _)
    unfold maskW
    rw [hs, h]
    generalize wordN M (fun x => (cd x).toNat) (w + 1) = Y at hY
    unfold wshr wshl W
    rw [if_pos (show s < 256 by omega), if_pos (show 8 < 256 by decide)]
    have e1 : (256:Nat)^(31 - M) * 2^8 = 2^s := by
      rw [show (256:Nat) = 2^8 from rfl, ← Nat.pow_mul, ← Nat.pow_add]; congr 1; omega
    have e2 : 2^s * 256^M = 2^256 := by
      rw [show (256:Nat)^M = 2^(8 * M) by rw [show (256:Nat) = 2^8 from rfl, ← Nat.pow_mul], ← Nat.pow_add]; congr 1; omega
    have e3 : ((cd w).toNat * 256 ^ 31 + Y * 256 ^ (31 - M) + R) * 2 ^ 8 =
        (Y * 2^s + R * 2^8) + (cd w).toNat * 2^256 := by
      rw [Nat.add_mul, Nat.add_mul, Nat.mul_assoc, Nat.mul_assoc, e1, show (256:Nat)^31 * 2^8 = 2^256 by decide +kernel]
      omega
    have h4 : R * 2^8 < 2^s := by rw [← e1]; exact Nat.mul_lt_mul_of_pos_right hR (by decide)
    have h5 : Y * 2^s + R * 2^8 < 2^256 := by
      rw [← e2]
      calc Y * 2^s + R * 2^8 < Y * 2^s + 2^s := by omega
        _ = 2^s * (Y + 1) := by rw [Nat.mul_add, Nat.mul_comm, Nat.mul_one]
        _ ≤ 2^s * 256^M := Nat.mul_le_mul_left _ hY
    rw [e3, Nat.add_mul_mod_self_right, Nat.mod_eq_of_lt h5, Nat.add_comm, Nat.add_mul_div_right _ _ (Nat.pow_pos (by decide)),
      Nat.div_eq_of_lt h4, Nat.zero_add]
  rcases level_cases p with ⟨hk, hl⟩ | ⟨hk, hl⟩ | ⟨hk, hl⟩ <;> rw [hk, hl]
  · exact gen 23 2 240 (by decide) (by decide) (by decide +kernel) (by decide) (by decide)
  · exact gen 37 4 224 (by decide) (by decide) (by decide +kernel) (by decide) (by decide)
  · exact gen 63 7 200 (by decide) (by decide) (by decide +kernel) (by decide) (by decide)

/-- `ParOK` for the parameters of a key. -/
theorem parOK (cd : Nat → UInt8) (p : Level) (w mask : Nat) (f : Bool) (B : Nat) (hB0 : 352 ≤ B) (hB1 : B < 2^64)
    (hw : w < 2^63) (hm : mask < 2 ^ (p.k * p.l)) (hmk : mask = MLDSA.big (Wire.cdBytes cd (w + 1) ((p.k * p.l + 7) / 8)))
    (hc : ∀ j, j < p.k * p.l → mbit mask j = false → (parOf cd p w mask f B).cnt cd j ≠ 0) :
    ParOK (parOf cd p w mask f B) cd := by
  have hs : t1Sz f ≤ 736 := by cases f <;> decide
  have hkl : 0 < p.l ∧ p.l < 256 ∧ p.k < 256 ∧ p.k ≤ 8 ∧ p.k * p.l ≤ 56 := by cases p <;> decide
  refine ⟨hkl.1, hkl.2.1, hkl.2.2.1, hkl.2.2.2.2, hB0, hB1, ?_, fun i => tplLanes_lt _ i, ?_, ?_, hc⟩
  · show csAt p w mask f < 2^64
    unfold csAt trAt rhoAt
    have : t1Sz f * p.k ≤ 736 * 8 := Nat.mul_le_mul hs hkl.2.2.2.1
    split <;> omega
  · intro i hi
    show tplLanes _ i = _
    unfold tplLanes; rw [if_neg (by omega)]
  · intro g hg
    show wand (wshr g (maskW cd (p.k * p.l + 7) w)) 1 = if mbit mask g then 1 else 0
    rw [maskW_big, ← hmk]
    have hg' : g < 256 := by have : g < p.k * p.l := hg; omega
    unfold wand wshr mbit
    rw [if_pos hg', Nat.and_one_is_mod]
    by_cases h : mask / 2 ^ g % 2 = 1
    · rw [decide_eq_true h, h]; rfl
    · rw [decide_eq_false h]
      show _ = 0
      omega

end W4
