/- SPDX-License-Identifier: MIT
   L22c: one iteration of `writePhaseHint44` (pc 21686 -> 21686), all four branches (no hint bit, hint bits in
   the low / high / both words): `wp_iter` -- the six bytes stored at y0 are those of `packN 6` of the eight
   UseHint values `hintNoble .l44 r (bit)` of the iteration (`hw8`). -/
import L22c.Iter
import L22c.PWp
set_option autoImplicit false

namespace L22c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f L21d

theorem cell_mod128 (r : Nat) : cellOf r % 128 = cellOf r := Nat.mod_eq_of_lt (Nat.lt_trans (cellOf_lt r) (by decide))

theorem codeW_cell (X : Nat) (hX : X < 2 ^ 256) (i : Nat) (hi : i < 4) (r : Nat) (hr : r < q)
    (hP : L21c.PhaseLane (ln X i) r) : ln (codeW X) i % 128 = cellOf r := by
  obtain ⟨c, hc, e⟩ := codeW_ln X hX i hi
  rw [← Nat.mod_mod_of_dvd _ (show 128 ∣ 2 ^ 32 by decide), e, code_cell r _ c hr hP hc, cell_mod128]

/-- Raw word: lanes give UseHint with hint bit false. -/
theorem raw_gam (X : Nat) (hX : X < 2 ^ 256) (i : Nat) (hi : i < 4) (r : Nat) (hr : r < q)
    (hP : L21c.PhaseLane (ln X i) r) : ln (codeW X) i % 128 / 2 = hintNoble .l44 r false := by
  rw [codeW_cell X hX i hi r hr hP, ← adj_hint r false hr]; rfl

theorem lt64 (t k : Nat) (h : t < 512) : t - k < 2 ^ 64 := by omega

theorem adjW_ln (V n : Nat) (hV : V < 2 ^ 256) (hn : n < 16) (hf : ∀ i, i < 4 → ln V i % 128 < 88) (i : Nat)
    (hi : i < 4) : ln (adjW V n) i = adjL (ln V i % 128) (n / 2 ^ i % 2 == 1) := by
  have hl : ∀ j, ln V j < 2 ^ 64 := fun j => Nat.mod_lt _ (by decide)
  have eV := L4_ln V hV
  have o0 := lane_ok (ln V 0) (n % 2) (hf 0 (by decide)) (Nat.mod_lt _ (by decide))
  have o1 := lane_ok (ln V 1) (n / 2 % 2) (hf 1 (by decide)) (Nat.mod_lt _ (by decide))
  have o2 := lane_ok (ln V 2) (n / 4 % 2) (hf 2 (by decide)) (Nat.mod_lt _ (by decide))
  have o3 := lane_ok (ln V 3) (n / 8 % 2) (hf 3 (by decide)) (Nat.mod_lt _ (by decide))
  have e := adjW_L4 _ _ _ _ n (hl 0) (hl 1) (hl 2) (hl 3) hn (hf 0 (by decide)) (hf 1 (by decide))
    (hf 2 (by decide)) (hf 3 (by decide))
  rw [← eV] at e
  rw [e]
  have L := ln_L4 _ _ _ _ (lt64 _ (88 * kL (tL (ln V 0) (n % 2))) o0.2.1) (lt64 _ (88 * kL (tL (ln V 1) (n / 2 % 2))) o1.2.1) (lt64 _ (88 * kL (tL (ln V 2) (n / 4 % 2))) o2.2.1) (lt64 _ (88 * kL (tL (ln V 3) (n / 8 % 2))) o3.2.1)
  rcases i with _ | _ | _ | _ | i
  · rw [L.1, o0.2.2.2, Nat.pow_zero, Nat.div_one]
  · rw [L.2.1, o1.2.2.2]
  · rw [L.2.2.1, o2.2.2.2]
  · rw [L.2.2.2, o3.2.2.2]
  · omega

/-- Adjusted word: lanes give UseHint with the hint bits of n. -/
theorem adj_gam (X n : Nat) (hX : X < 2 ^ 256) (hn : n < 16) (r : Nat → Nat)
    (hP : ∀ i, i < 4 → r i < q ∧ L21c.PhaseLane (ln X i) (r i)) (i : Nat) (hi : i < 4) :
    ln (adjW (codeW X) n) i % 128 / 2 = hintNoble .l44 (r i) (n.testBit i) := by
  have hf : ∀ i, i < 4 → ln (codeW X) i % 128 < 88 := fun i hi => by
    rw [codeW_cell X hX i hi (r i) (hP i hi).1 (hP i hi).2]; exact cellOf_lt _
  rw [adjW_ln _ n (codeW_lt X) hn hf i hi, codeW_cell X hX i hi (r i) (hP i hi).1 (hP i hi).2,
    Nat.mod_eq_of_lt (Nat.lt_trans (adjL_lt _ (cellOf_lt _) _) (by decide)), adj_hint _ _ (hP i hi).1]
  congr 1
  rw [Nat.testBit_eq_decide_div_mod_eq]
  cases h : n / 2 ^ i % 2 == 1 <;> simp_all


theorem codeW_comm (X : Nat) : wshr 32 (wmul 88 (wand M32 (wshr 32 (wadd B4 X)))) = codeW X := by
  have h1 : wadd B4 X = wadd X B4 := by unfold wadd; rewrite [Nat.add_comm]; rfl
  have h2 : ∀ Y, wand M32 Y = wand Y M32 := fun Y => Nat.and_comm _ _
  have h3 : ∀ Y, wmul 88 Y = wmul Y 88 := fun Y => by unfold wmul; rewrite [Nat.mul_comm]; rfl
  unfold codeW; rewrite [h1, h2, h3]; rfl

theorem codeW_mod (X : Nat) : codeW (X % 2 ^ 256) = codeW X := by
  have h : wadd (X % 2 ^ 256) B4 = wadd X B4 := Nat.mod_add_mod X _ _
  unfold codeW; rewrite [h]; rfl

theorem ln_mod (X i : Nat) (hi : i < 4) : ln (X % 2 ^ 256) i = ln X i := by
  unfold ln
  have e : 2 ^ 256 = 2 ^ (64 * i) * 2 ^ (256 - 64 * i) := by rw [← Nat.pow_add]; congr 1; omega
  have d : 2 ^ 64 ∣ 2 ^ (256 - 64 * i) := Nat.pow_dvd_pow 2 (by omega)
  rewrite [e, Nat.mod_mul_right_div_self]
  exact Nat.mod_mod_of_dvd _ d

attribute [local irreducible] wadd wmul wsub wand wor wshr wshl mstore wordAt

theorem packW_lit (A B : Nat) : packW A B =
    wand (wor (wor (wmul (wand A 0x7e000000000000001e0000000000000006000000000000007e) 0x80000000000000200000000000000000080000000000000000020000000000) (wmul (wand A 0x6000000000000000780000000000000000) 0x20000000000000000008000000000000000000000000)) (wor (wmul (wand B 0x7e000000000000001e0000000000000006000000000000007e) 0x80000000000000200000000000000000080000000000000000020000) (wmul (wand B 0x6000000000000000780000000000000000) 0x20000000000000000008000000000000000000))) 0xffffffffffff0000000000000000000000000000000000000000000000000000 := by
  unfold packW; rw [kA_eq, kB_eq, kA2_eq, kB2_eq]; rfl

theorem mem_B0 (E : Env3) (y0 y1 y2 y3 y4 : Nat) (mem : Nat → Nat) :
    wpB0_mem E y0 y1 y2 y3 y4 mem = mstore mem y0 (packW (codeW (wordAt mem y2)) (codeW (wordAt mem (wadd 32 y2)))) := by
  rw [packW_lit, ← codeW_comm (wordAt mem (wadd 32 y2))]; rfl

theorem mem_B1 (E : Env3) (y0 y1 y2 y3 y4 : Nat) (mem : Nat → Nat) :
    wpB1_mem E y0 y1 y2 y3 y4 mem = mstore mem y0 (packW (adjW (codeW (wordAt mem y2)) (wand y1 15))
      (adjW (codeW (wordAt mem (wadd 32 y2))) (wand (wshr 4 y1) 15))) := by
  rw [packW_lit, ← codeW_comm (wordAt mem (wadd 32 y2))]; rfl

theorem mem_B2 (E : Env3) (y0 y1 y2 y3 y4 : Nat) (mem : Nat → Nat) :
    wpB2_mem E y0 y1 y2 y3 y4 mem = mstore mem y0 (packW (adjW (codeW (wordAt mem y2)) (wand y1 15))
      (codeW (wordAt mem (wadd 32 y2)))) := by
  rw [packW_lit, ← codeW_comm (wordAt mem (wadd 32 y2))]; rfl

theorem mem_B3 (E : Env3) (y0 y1 y2 y3 y4 : Nat) (mem : Nat → Nat) :
    wpB3_mem E y0 y1 y2 y3 y4 mem = mstore mem y0 (packW (codeW (wordAt mem y2))
      (adjW (codeW (wordAt mem (wadd 32 y2))) (wand (wshr 4 y1) 15))) := by
  rw [packW_lit, ← codeW_comm (wordAt mem (wadd 32 y2))]; rfl


/-- The eight hint values of one iteration (coefficients base .. base + 7, hint bits 0..7 of y1). -/
def hw8 (r : Nat → Nat) (base y1 : Nat) : List Nat :=
  (List.range 8).map fun m => hintNoble .l44 (r (base + m)) (y1.testBit m)

theorem gam_eq (A B : Nat) (r : Nat → Nat) (base y1 : Nat)
    (hA : ∀ i, i < 4 → ln A i % 128 / 2 = hintNoble .l44 (r (base + i)) (y1.testBit i))
    (hB : ∀ i, i < 4 → ln B i % 128 / 2 = hintNoble .l44 (r (base + 4 + i)) (y1.testBit (4 + i))) :
    gam A B = hw8 r base y1 := by
  have e : hw8 r base y1 = [hintNoble .l44 (r (base + 0)) (y1.testBit 0), hintNoble .l44 (r (base + 1)) (y1.testBit 1),
      hintNoble .l44 (r (base + 2)) (y1.testBit 2), hintNoble .l44 (r (base + 3)) (y1.testBit 3),
      hintNoble .l44 (r (base + 4)) (y1.testBit 4), hintNoble .l44 (r (base + 5)) (y1.testBit 5),
      hintNoble .l44 (r (base + 6)) (y1.testBit 6), hintNoble .l44 (r (base + 7)) (y1.testBit 7)] := rfl
  rw [e]; unfold gam
  simp only [List.cons.injEq, and_true]
  exact ⟨hA 0 (by decide), hA 1 (by decide), hA 2 (by decide), hA 3 (by decide), hB 0 (by decide),
    hB 1 (by decide), hB 2 (by decide), hB 3 (by decide)⟩

theorem nib_lo (y1 : Nat) : wand y1 15 = y1 % 16 := by unfold wand; exact Nat.and_two_pow_sub_one_eq_mod y1 4
theorem nib_hi (y1 : Nat) : wand (wshr 4 y1) 15 = y1 / 16 % 16 := by
  unfold wshr wand; rw [if_pos (by decide)]; exact Nat.and_two_pow_sub_one_eq_mod (y1 / 2 ^ 4) 4
theorem nib_lo_bit (y1 i : Nat) (hi : i < 4) : (y1 % 16).testBit i = y1.testBit i := by
  rw [show (16 : Nat) = 2 ^ 4 from rfl, Nat.testBit_mod_two_pow, decide_eq_true hi]; rfl
theorem nib_hi_bit (y1 i : Nat) (hi : i < 4) : (y1 / 16 % 16).testBit i = y1.testBit (4 + i) := by
  rw [show (16 : Nat) = 2 ^ 4 from rfl, Nat.testBit_mod_two_pow, decide_eq_true hi, Nat.testBit_div_two_pow,
    Nat.add_comm]; rfl

theorem bits_zero (y1 k m : Nat) (h : y1 % 2 ^ k = 0) (hm : m < k) : y1.testBit m = false := by
  have := Nat.testBit_mod_two_pow y1 k m
  rw [h, decide_eq_true hm, Bool.true_and, Nat.zero_testBit] at this
  exact this.symm

theorem bits_hi_zero (y1 m : Nat) (h : wand y1 240 = 0) (hm1 : 4 ≤ m) (hm2 : m < 8) : y1.testBit m = false := by
  have h1 := Nat.testBit_and y1 240 m
  unfold wand at h; rw [h, Nat.zero_testBit] at h1
  have h2 : (240 : Nat).testBit m = true := by
    rcases (show m = 4 ∨ m = 5 ∨ m = 6 ∨ m = 7 by omega) with h | h | h | h <;> subst h <;> decide
  rw [h2, Bool.and_true] at h1; exact h1.symm

theorem raw_gam' (X : Nat) (r : Nat → Nat) (base : Nat) (bit : Nat → Bool) (hz : ∀ i, i < 4 → bit i = false)
    (hP : ∀ i, i < 4 → r (base + i) < q ∧ L21c.PhaseLane (ln X i) (r (base + i))) :
    ∀ i, i < 4 → ln (codeW X) i % 128 / 2 = hintNoble .l44 (r (base + i)) (bit i) := by
  intro i hi
  rw [← codeW_mod, hz i hi]
  exact raw_gam _ (Nat.mod_lt _ (by decide)) i hi _ (hP i hi).1 (by rw [ln_mod X i hi]; exact (hP i hi).2)

theorem adj_gam' (X n : Nat) (r : Nat → Nat) (base : Nat) (hn : n < 16) (bit : Nat → Bool)
    (hb : ∀ i, i < 4 → n.testBit i = bit i)
    (hP : ∀ i, i < 4 → r (base + i) < q ∧ L21c.PhaseLane (ln X i) (r (base + i))) :
    ∀ i, i < 4 → ln (adjW (codeW X) n) i % 128 / 2 = hintNoble .l44 (r (base + i)) (bit i) := by
  intro i hi
  rw [← codeW_mod, ← hb i hi]
  exact adj_gam _ n (Nat.mod_lt _ (by decide)) hn (fun j => r (base + j))
    (fun j hj => ⟨(hP j hj).1, by rw [ln_mod X j hj]; exact (hP j hj).2⟩) i hi


theorem store_bytes (mem : Nat → Nat) (y0 A B : Nat) (j : Nat) (hj : j < 6) :
    mstore mem y0 (packW A B) (y0 + j) = packN 6 (gam A B) / 2 ^ (8 * j) % 256 := by
  unfold mstore
  rw [if_pos (by omega), show y0 + 31 - (y0 + j) = 31 - j by omega]
  exact packW_byte A B j hj

/-- **One iteration of `writePhaseHint44`**: the two words at y2, y2 + 32 (phase lanes of r base .. base + 7)
    give six bytes at y0, the bytes of `packN 6 (hw8 r base y1)`; memory outside [y0, y0 + 32) is unchanged. -/
theorem wp_iter (E : Env3) (C : ECode E) (y0 y1 y2 y3 y4 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (r : Nat → Nat) (base : Nat) (hlt : y2 < y3) (hy2 : y2 + 32 < 2 ^ 256)
    (hin : ∀ i, i < 4 → r (base + i) < q ∧ L21c.PhaseLane (ln (wordAt mem y2) i) (r (base + i)) ∧
      r (base + 4 + i) < q ∧ L21c.PhaseLane (ln (wordAt mem (y2 + 32)) i) (r (base + 4 + i))) :
    ∃ mem', Run E ⟨21686, y0 :: y1 :: y2 :: y3 :: y4 :: S, mem, rds⟩ buf
        ⟨21686, wadd y0 6 :: wshr 8 y1 :: wadd y2 64 :: y3 :: y4 :: S, mem', rds⟩ buf ∧
      (∀ a, (a < y0 ∨ y0 + 32 ≤ a) → mem' a = mem a) ∧
      ∀ j, j < 6 → mem' (y0 + j) = packN 6 (hw8 r base y1) / 2 ^ (8 * j) % 256 := by
  have hw32 : wadd 32 y2 = y2 + 32 := by unfold wadd W; rw [Nat.mod_eq_of_lt (by omega), Nat.add_comm]
  have hb0 : (if y2 < y3 then 1 else 0) ≠ 0 := by rw [if_pos hlt]; decide
  have h0 : ∀ i, i < 4 → r (base + i) < q ∧ L21c.PhaseLane (ln (wordAt mem y2) i) (r (base + i)) :=
    fun i hi => ⟨(hin i hi).1, (hin i hi).2.1⟩
  have h1 : ∀ i, i < 4 → r (base + 4 + i) < q ∧ L21c.PhaseLane (ln (wordAt mem (wadd 32 y2)) i) (r (base + 4 + i)) :=
    fun i hi => ⟨(hin i hi).2.2.1, by rw [hw32]; exact (hin i hi).2.2.2⟩
  have fin : ∀ A B, gam A B = hw8 r base y1 →
      (∀ a, (a < y0 ∨ y0 + 32 ≤ a) → mstore mem y0 (packW A B) a = mem a) ∧
      ∀ j, j < 6 → mstore mem y0 (packW A B) (y0 + j) = packN 6 (hw8 r base y1) / 2 ^ (8 * j) % 256 :=
    fun A B hg => ⟨fun a ha => by unfold mstore; rw [if_neg (by omega)],
      fun j hj => by rw [store_bytes mem y0 A B j hj, hg]⟩
  have hlo : ∀ i, i < 4 → (wand y1 15).testBit i = y1.testBit i := fun i hi => by rw [nib_lo, nib_lo_bit y1 i hi]
  have hhi : ∀ i, i < 4 → (wand (wshr 4 y1) 15).testBit i = y1.testBit (4 + i) := fun i hi => by
    rw [nib_hi, nib_hi_bit y1 i hi]
  have l16 : wand y1 15 < 16 := by rw [nib_lo]; exact Nat.mod_lt _ (by decide)
  have h16 : wand (wshr 4 y1) 15 < 16 := by rw [nib_hi]; exact Nat.mod_lt _ (by decide)
  by_cases c0 : wand y1 255 = 0
  · have z : ∀ m, m < 8 → y1.testBit m = false := fun m hm =>
      bits_zero y1 8 m (by unfold wand at c0; rw [show (255 : Nat) = 2 ^ 8 - 1 from rfl,
        Nat.and_two_pow_sub_one_eq_mod] at c0; exact c0) hm
    refine ⟨_, wpB0 E C y0 y1 y2 y3 y4 S mem rds buf hb0 c0, ?_⟩
    rw [mem_B0]
    exact fin _ _ (gam_eq _ _ r base y1 (raw_gam' _ r base (fun i => y1.testBit i) (fun i hi => z i (by omega)) h0)
      (raw_gam' _ r (base + 4) (fun i => y1.testBit (4 + i)) (fun i hi => z (4 + i) (by omega)) h1))
  · by_cases c1 : wand y1 15 = 0
    · have z : ∀ m, m < 4 → y1.testBit m = false := fun m hm =>
        bits_zero y1 4 m (by rw [nib_lo] at c1; exact c1) hm
      have c2 : wand y1 240 ≠ 0 := by
        intro h; apply c0; unfold wand at *
        rw [show (255 : Nat) = 15 ||| 240 from rfl, Nat.and_or_distrib_left, c1, h]; rfl
      have hb2 : (if (wand y1 240) = 0 then 1 else 0) = 0 := by rw [if_neg c2]
      refine ⟨_, wpB3 E C y0 y1 y2 y3 y4 S mem rds buf hb0 c0 c1 hb2, ?_⟩
      rw [mem_B3]
      exact fin _ _ (gam_eq _ _ r base y1 (raw_gam' _ r base (fun i => y1.testBit i) z h0)
        (adj_gam' _ _ r (base + 4) h16 (fun i => y1.testBit (4 + i)) hhi h1))
    · by_cases c2 : wand y1 240 = 0
      · have z : ∀ m, 4 ≤ m → m < 8 → y1.testBit m = false := fun m h1 h2 => bits_hi_zero y1 m c2 h1 h2
        have hb2 : (if (wand y1 240) = 0 then 1 else 0) ≠ 0 := by rw [if_pos c2]; decide
        refine ⟨_, wpB2 E C y0 y1 y2 y3 y4 S mem rds buf hb0 c0 c1 hb2, ?_⟩
        rw [mem_B2]
        exact fin _ _ (gam_eq _ _ r base y1 (adj_gam' _ _ r base l16 (fun i => y1.testBit i) hlo h0)
          (raw_gam' _ r (base + 4) (fun i => y1.testBit (4 + i)) (fun i hi => z (4 + i) (by omega) (by omega)) h1))
      · have hb2 : (if (wand y1 240) = 0 then 1 else 0) = 0 := by rw [if_neg c2]
        refine ⟨_, wpB1 E C y0 y1 y2 y3 y4 S mem rds buf hb0 c0 c1 hb2, ?_⟩
        rw [mem_B1]
        exact fin _ _ (gam_eq _ _ r base y1 (adj_gam' _ _ r base l16 (fun i => y1.testBit i) hlo h0)
          (adj_gam' _ _ r (base + 4) h16 (fun i => y1.testBit (4 + i)) hhi h1))

end L22c
