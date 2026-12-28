/- SPDX-License-Identifier: MIT
   The hint decoder of the forward kernel against the base model.

   `hintsNoble` of the base model decodes the hint section of a signature:
   55 index bytes and six running counts. The kernel receives them at 32
   and at 87 of its calldata (`idxOf`, `cntOf`).

   hints_noble: the kernel accepts (`HintAcc`) exactly when `hintsNoble`
   returns rows, and row i is then the bits of the mask `rowMask cd i`
   that the kernel returns. -/
import MLDSA.KS.Hint.Kernel
import MLDSA.HintRows

namespace MLDSA.KS.Hint
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.HintRows

/-- The calldata bytes a, ..., a + n - 1. -/
def slice (cd : Nat → UInt8) : Nat → Nat → List UInt8
  | _, 0 => []
  | a, n + 1 => cd a :: slice cd (a + 1) n

theorem slice_length (cd : Nat → UInt8) : ∀ (n a : Nat), (slice cd a n).length = n := by
  intro n
  induction n with
  | zero => intro a; rfl
  | succ n ih => intro a; show (slice cd (a + 1) n).length + 1 = n + 1; rw [ih]

theorem slice_drop (cd : Nat → UInt8) : ∀ (n a k : Nat), (slice cd a n).drop k = slice cd (a + k) (n - k) := by
  intro n
  induction n with
  | zero => intro a k; simp [slice]
  | succ n ih =>
    intro a k
    cases k with
    | zero => rfl
    | succ k =>
      show (slice cd (a + 1) n).drop k = _
      rw [ih, show a + 1 + k = a + (k + 1) by omega, show n + 1 - (k + 1) = n - k by omega]

theorem slice_take (cd : Nat → UInt8) : ∀ (n a m : Nat), m ≤ n → (slice cd a n).take m = slice cd a m := by
  intro n
  induction n with
  | zero => intro a m hm; have : m = 0 := by omega
            subst this; rfl
  | succ n ih =>
    intro a m hm
    cases m with
    | zero => rfl
    | succ m =>
      show cd a :: (slice cd (a + 1) n).take m = cd a :: slice cd (a + 1) m
      rw [ih _ _ (by omega)]

theorem u8_zero (x : UInt8) : (x == 0) = true ↔ x.toNat = 0 := by
  rw [beq_iff_eq]
  constructor
  · intro h; rw [h]; rfl
  · intro h; exact UInt8.toNat_inj.mp h

theorem slice_all (cd : Nat → UInt8) : ∀ (n a : Nat),
    ((slice cd a n).all (· == 0) = true ↔ ∀ t, a ≤ t → t < a + n → (cd t).toNat = 0) := by
  intro n
  induction n with
  | zero => intro a; exact ⟨fun _ t h1 h2 => absurd h2 (by omega), fun _ => rfl⟩
  | succ n ih =>
    intro a
    show ((cd a == 0) && (slice cd (a + 1) n).all (· == 0)) = true ↔ _
    rw [Bool.and_eq_true, u8_zero, ih]
    constructor
    · rintro ⟨h0, h⟩ t h1 h2
      by_cases e : t = a
      · subst e; exact h0
      · exact h t (by omega) (by omega)
    · intro h
      exact ⟨h a (Nat.le_refl _) (by omega), fun t h1 h2 => h t (by omega) (by omega)⟩

/-- Noble's row decoder on a slice of the calldata. -/
theorem dense_slice (cd : Nat → UInt8) : ∀ (n a lower : Nat) (bits : Row),
    ((n = 0 ∨ lower ≤ (cd a).toNat) → RowInc cd a (a + n) →
      dense lower bits (slice cd a n) = some (fun j => (orRange cd a n).testBit j || bits j)) ∧
    (¬ ((n = 0 ∨ lower ≤ (cd a).toNat) ∧ RowInc cd a (a + n)) → dense lower bits (slice cd a n) = none) := by
  intro n
  induction n with
  | zero =>
    intro a lower bits
    refine ⟨fun _ _ => ?_, fun h => absurd ⟨Or.inl rfl, fun t h1 h2 => absurd h2 (by omega)⟩ h⟩
    show some bits = _
    congr 1
    funext j
    show bits j = ((0 : Nat).testBit j || bits j)
    rw [Nat.zero_testBit, Bool.false_or]
  | succ n ih =>
    intro a lower bits
    obtain ⟨ihA, ihB⟩ := ih (a + 1) ((cd a).toNat + 1) (fun j => if (cd a).toNat = j then true else bits j)
    have unf : dense lower bits (slice cd a (n + 1)) =
        if lower ≤ (cd a).toNat then
          dense ((cd a).toNat + 1) (fun j => if (cd a).toNat = j then true else bits j) (slice cd (a + 1) n)
        else none := rfl
    have rinc : RowInc cd a (a + (n + 1)) ↔
        (n = 0 ∨ (cd a).toNat + 1 ≤ (cd (a + 1)).toNat) ∧ RowInc cd (a + 1) (a + 1 + n) := by
      constructor
      · intro h
        refine ⟨?_, fun t h1 h2 => h t (by omega) (by omega)⟩
        by_cases e : n = 0
        · exact Or.inl e
        · exact Or.inr (h a (Nat.le_refl _) (by omega))
      · rintro ⟨h1, h2⟩ t ht1 ht2
        by_cases e : t = a
        · subst e
          rcases h1 with h1 | h1
          · omega
          · exact h1
        · exact h2 t (by omega) (by omega)
    constructor
    · intro hl hr
      have hl' : lower ≤ (cd a).toNat := by
        rcases hl with hl | hl
        · omega
        · exact hl
      obtain ⟨r1, r2⟩ := rinc.mp hr
      rw [unf, if_pos hl', ihA r1 r2]
      congr 1
      funext j
      show ((orRange cd (a + 1) n).testBit j || if (cd a).toNat = j then true else bits j) =
        ((2^(cd a).toNat ||| orRange cd (a + 1) n).testBit j || bits j)
      rw [Nat.testBit_or, Nat.testBit_two_pow]
      by_cases e : (cd a).toNat = j
      · rw [if_pos e, decide_eq_true e, Bool.or_true, Bool.true_or, Bool.true_or]
      · rw [if_neg e, decide_eq_false e, Bool.false_or]
    · intro h
      rw [unf]
      by_cases hl : lower ≤ (cd a).toNat
      · rw [if_pos hl]
        apply ihB
        intro hc
        exact h ⟨Or.inr hl, rinc.mpr hc⟩
      · rw [if_neg hl]

/-- The 55 index bytes of the hint section. -/
def idxOf (cd : Nat → UInt8) : List UInt8 := slice cd 32 55

/-- The six running counts. -/
def cntOf (cd : Nat → UInt8) : List UInt8 := slice cd 87 6

/-- One row of Noble's decoder: the indices from s to c. -/
theorem row_dense (cd : Nat → UInt8) (s c : Nat) (hs : s ≤ c) (hc : c ≤ 55) :
    (RowInc cd (32 + s) (32 + c) → dense 0 (fun _ => false) (((idxOf cd).drop s).take (c - s)) =
      some (orRange cd (32 + s) (c - s)).testBit) ∧
    (¬ RowInc cd (32 + s) (32 + c) → dense 0 (fun _ => false) (((idxOf cd).drop s).take (c - s)) = none) := by
  have e : ((idxOf cd).drop s).take (c - s) = slice cd (32 + s) (c - s) := by
    unfold idxOf
    rw [slice_drop, slice_take _ _ _ _ (by omega)]
  obtain ⟨dA, dB⟩ := dense_slice cd (c - s) (32 + s) 0 (fun _ => false)
  rw [show 32 + s + (c - s) = 32 + c by omega] at dA dB
  rw [e]
  constructor
  · intro h
    rw [dA (Or.inr (Nat.zero_le _)) h]
    congr 1
    funext j
    rw [Bool.or_false]
  · intro h
    exact dB (fun hc => h hc.2)

/-- The counts from s on do not decrease and stay at most 55. -/
def mono : Nat → List UInt8 → Prop
  | _, [] => True
  | s, b :: bs => s ≤ b.toNat ∧ b.toNat ≤ 55 ∧ mono b.toNat bs

/-- Every row is in strict order. -/
def rowsOK (cd : Nat → UInt8) : Nat → List UInt8 → Prop
  | _, [] => True
  | s, b :: bs => RowInc cd (32 + s) (32 + b.toNat) ∧ rowsOK cd b.toNat bs

/-- The rows as bits of the masks. -/
def rowsOut (cd : Nat → UInt8) : Nat → List UInt8 → Rows
  | _, [] => []
  | s, b :: bs => (orRange cd (32 + s) (b.toNat - s)).testBit :: rowsOut cd b.toNat bs

theorem slices_spec (cd : Nat → UInt8) : ∀ (bs : List UInt8) (s : Nat), mono s bs →
    (rowsOK cd s bs → slices (dense 0 (fun _ => false)) (idxOf cd) s bs = some (rowsOut cd s bs)) ∧
    (¬ rowsOK cd s bs → slices (dense 0 (fun _ => false)) (idxOf cd) s bs = none) := by
  intro bs
  induction bs with
  | nil => intro s _; exact ⟨fun _ => rfl, fun h => absurd trivial h⟩
  | cons b bs ih =>
    intro s hm
    obtain ⟨m1, m2, m3⟩ := hm
    obtain ⟨dA, dB⟩ := row_dense cd s b.toNat m1 m2
    obtain ⟨iA, iB⟩ := ih b.toNat m3
    have unf : slices (dense 0 (fun _ => false)) (idxOf cd) s (b :: bs) =
        (dense 0 (fun _ => false) (((idxOf cd).drop s).take (b.toNat - s))).bind fun row =>
          (slices (dense 0 (fun _ => false)) (idxOf cd) b.toNat bs).bind fun rest => some (row :: rest) := rfl
    constructor
    · rintro ⟨h1, h2⟩
      rw [unf, dA h1, iA h2]
      rfl
    · intro h
      rw [unf]
      by_cases h1 : RowInc cd (32 + s) (32 + b.toNat)
      · rw [dA h1, iB (fun h2 => h ⟨h1, h2⟩)]
        rfl
      · rw [dB h1]
        rfl

theorem cnt_list (cd : Nat → UInt8) : cntOf cd = [cd 87, cd 88, cd 89, cd 90, cd 91, cd 92] := rfl

/-- The hint decoder of the forward kernel is Noble's hint decoder: it accepts the same sections and
    its masks hold the bits of Noble's rows. -/
theorem hints_noble (cd : Nat → UInt8) :
    (HintAcc cd → hintsNoble .l65 (idxOf cd) (cntOf cd) = some ((List.range 6).map fun i => (rowMask cd i).testBit)) ∧
    (¬ HintAcc cd → hintsNoble .l65 (idxOf cd) (cntOf cd) = none) := by
  have hlen : (idxOf cd).length = Level.l65.omega ∧ (cntOf cd).length = Level.l65.k :=
    ⟨slice_length cd 55 32, slice_length cd 6 87⟩
  have hw : weight (cntOf cd) = cnt cd 5 := rfl
  have c0 : cnt cd 0 = (cd 87).toNat := rfl
  have c1 : cnt cd 1 = (cd 88).toNat := rfl
  have c2 : cnt cd 2 = (cd 89).toNat := rfl
  have c3 : cnt cd 3 = (cd 90).toNat := rfl
  have c4 : cnt cd 4 = (cd 91).toNat := rfl
  have c5 : cnt cd 5 = (cd 92).toNat := rfl
  have hcnt : nobleCounts Level.l65.omega 0 (cntOf cd) = true ↔ CountsOK cd := by
    rw [cnt_list]
    unfold CountsOK
    rw [c0, c1, c2, c3, c4, c5]
    simp only [nobleCounts, Bool.and_eq_true, decide_eq_true_eq, show Level.l65.omega = 55 from rfl]
    omega
  have hpad : cnt cd 5 ≤ 55 → (padding (idxOf cd) (cnt cd 5) = true ↔ PadOK cd) := by
    intro h5
    unfold padding idxOf PadOK
    rw [slice_drop, slice_all]
    constructor
    · intro h t h1 h2; exact h t h1 (by omega)
    · intro h t h1 h2; exact h t h1 (by omega)
  unfold hintsNoble
  rw [if_pos hlen, hw]
  by_cases hC : CountsOK cd
  · have h5 : cnt cd 5 ≤ 55 := hC.2.2.2.2.2
    by_cases hP : PadOK cd
    · rw [hcnt.mpr hC, (hpad h5).mpr hP, Bool.and_self, if_pos rfl]
      obtain ⟨m0, m1, m2, m3, m4, m5⟩ := hC
      have hm : mono 0 (cntOf cd) := by
        rw [cnt_list]
        rw [c0, c1, c2, c3, c4, c5] at *
        exact ⟨Nat.zero_le _, by omega, m0, by omega, m1, by omega, m2, by omega, m3, by omega, m4, m5, trivial⟩
      obtain ⟨sA, sB⟩ := slices_spec cd (cntOf cd) 0 hm
      obtain ⟨d0, d1, d2, d3, d4, d5⟩ := dlt_all cd
      have ra : rowA cd 0 = 32 + 0 ∧ rowA cd 1 = 32 + cnt cd 0 ∧ rowA cd 2 = 32 + cnt cd 1 ∧
          rowA cd 3 = 32 + cnt cd 2 ∧ rowA cd 4 = 32 + cnt cd 3 ∧ rowA cd 5 = 32 + cnt cd 4 := by
        unfold rowA
        rw [d0, d1, d2, d3, d4, d5]
        omega
      obtain ⟨a0, a1, a2, a3, a4, a5⟩ := ra
      have rk : rowsOK cd 0 (cntOf cd) ↔ ∀ i, i < 6 → RowOK cd i := by
        rw [cnt_list]
        unfold RowOK
        constructor
        · rintro ⟨r0, r1, r2, r3, r4, r5, _⟩ i hi
          have cs : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 := by omega
          rcases cs with rfl | rfl | rfl | rfl | rfl | rfl
          · rw [a0, c0]; exact r0
          · rw [a1, c0, c1]; exact r1
          · rw [a2, c1, c2]; exact r2
          · rw [a3, c2, c3]; exact r3
          · rw [a4, c3, c4]; exact r4
          · rw [a5, c4, c5]; exact r5
        · intro h
          have r0 := h 0 (by decide); have r1 := h 1 (by decide); have r2 := h 2 (by decide)
          have r3 := h 3 (by decide); have r4 := h 4 (by decide); have r5 := h 5 (by decide)
          rw [a0, c0] at r0; rw [a1, c0, c1] at r1; rw [a2, c1, c2] at r2
          rw [a3, c2, c3] at r3; rw [a4, c3, c4] at r4; rw [a5, c4, c5] at r5
          exact ⟨r0, r1, r2, r3, r4, r5, trivial⟩
      have ro : rowsOut cd 0 (cntOf cd) = (List.range 6).map fun i => (rowMask cd i).testBit := by
        rw [cnt_list]
        show [(orRange cd (32 + 0) ((cd 87).toNat - 0)).testBit, (orRange cd (32 + (cd 87).toNat) ((cd 88).toNat - (cd 87).toNat)).testBit,
          (orRange cd (32 + (cd 88).toNat) ((cd 89).toNat - (cd 88).toNat)).testBit,
          (orRange cd (32 + (cd 89).toNat) ((cd 90).toNat - (cd 89).toNat)).testBit,
          (orRange cd (32 + (cd 90).toNat) ((cd 91).toNat - (cd 90).toNat)).testBit,
          (orRange cd (32 + (cd 91).toNat) ((cd 92).toNat - (cd 91).toNat)).testBit] =
          [(rowMask cd 0).testBit, (rowMask cd 1).testBit, (rowMask cd 2).testBit, (rowMask cd 3).testBit,
            (rowMask cd 4).testBit, (rowMask cd 5).testBit]
        unfold rowMask
        rw [a0, a1, a2, a3, a4, a5, d0, d1, d2, d3, d4, d5, c0, c1, c2, c3, c4, c5, Nat.sub_zero]
      constructor
      · intro ha
        rw [sA (rk.mpr ha.2.2), ro]
      · intro ha
        exact sB (fun h => ha ⟨⟨m0, m1, m2, m3, m4, m5⟩, hP, rk.mp h⟩)
    · have hp : padding (idxOf cd) (cnt cd 5) = false := by
        rw [← Bool.not_eq_true]; exact fun h => hP ((hpad h5).mp h)
      rw [hp, Bool.and_false]
      exact ⟨fun ha => absurd ha.2.1 hP, fun _ => rfl⟩
  · have hc : nobleCounts Level.l65.omega 0 (cntOf cd) = false := by
      rw [← Bool.not_eq_true]; exact fun h => hC (hcnt.mp h)
    rw [hc, Bool.false_and]
    exact ⟨fun ha => absurd ha.1 hC, fun _ => rfl⟩

/-- The masks of an accepted section hold the rows of Noble's decoder. -/
theorem out_rows (cd : Nat → UInt8) (B : List Nat) (h : Rows) (ha : HintAcc cd) (ho : HintOut cd B)
    (hh : hintsNoble .l65 (idxOf cd) (cntOf cd) = some h) (r : Nat) (hr : r < 6) (k : Nat) :
    (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k := by
  rw [(hints_noble cd).1 ha] at hh
  injection hh with hh
  subst hh
  rw [ho.2 r hr, List.getElem?_map, List.getElem?_range hr]
  rfl

/-- A run of the decoder stated on Noble's decoder: R holds of the bytes returned for an accepted
    section, J is the outcome of a rejected one. -/
theorem noble_of_acc (cd : Nat → UInt8) (R : List Nat → Prop) (J : Prop)
    (h1 : HintAcc cd → ∃ B, R B ∧ HintOut cd B) (h2 : ¬ HintAcc cd → J) :
    (∀ h, hintsNoble .l65 (idxOf cd) (cntOf cd) = some h → ∃ B, R B ∧ B.length = 192 ∧
      ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (idxOf cd) (cntOf cd) = none → J) := by
  constructor
  · intro h hh
    by_cases ha : HintAcc cd
    · obtain ⟨B, hR, ho⟩ := h1 ha
      exact ⟨B, hR, ho.1, fun r hr k => out_rows cd B h ha ho hh r hr k⟩
    · rw [(hints_noble cd).2 ha] at hh
      exact absurd hh (by intro e; cases e)
  · intro hn
    by_cases ha : HintAcc cd
    · rw [(hints_noble cd).1 ha] at hn
      exact absurd hn (by intro e; cases e)
    · exact h2 ha

/-- The forward kernel on a hint section returns the six rows of Noble's decoder as masks, and the
    word 1 when Noble's decoder rejects the section. -/
theorem fwd_hints_noble (E : Env3) (kb : Nat) (hkb : kb + 12145 < 65536) (N : HintEntry E kb) (H : HintCode E kb)
    (hsz : E.cdsize = 93) (S : List Nat) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l65 (idxOf E.toEnv.cd) (cntOf E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 192 ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (idxOf E.toEnv.cd) (cntOf E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨kb, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := fwd_hints E kb hkb N H hsz S mem rds
  exact noble_of_acc E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

/-- DFQ65X2 called with the selector 0xface6501 and a hint section: the rows of Noble's decoder. -/
theorem dfq65x2_hints_noble (E : Env3) (D : Dec.DispX E) (N : HintEntry E 1037)
    (hcode : CodeAt E.toEnv.code (1037 + 11305) hintBX) (hd : ∀ p, p ∈ hintDests → E.toEnv.jd (1037 + p) = true)
    (hsel : Dec.selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 93) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l65 (idxOf E.toEnv.cd) (cntOf E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 192 ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (idxOf E.toEnv.cd) (cntOf E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := dfq65x2_hints E D N hcode hd hsel hsz mem rds
  exact noble_of_acc E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

/-- DFQ65G2 called with the selector 0xface6501 and a hint section: the rows of Noble's decoder. -/
theorem dfq65g2_hints_noble (E : Env3) (D : Dec.DispG E) (N : HintEntry E 40162)
    (hcode : CodeAt E.toEnv.code (40162 + 11305) hintBG) (hd : ∀ p, p ∈ hintDests → E.toEnv.jd (40162 + p) = true)
    (hsel : Dec.selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 93) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l65 (idxOf E.toEnv.cd) (cntOf E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 192 ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (idxOf E.toEnv.cd) (cntOf E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := dfq65g2_hints E D N hcode hd hsel hsz mem rds
  exact noble_of_acc E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

end MLDSA.KS.Hint
