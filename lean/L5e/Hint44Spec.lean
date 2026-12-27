/- SPDX-License-Identifier: MIT
   The hint decoder of DFQ44X2 against the base model.

   `hintsNoble .l44` decodes the hint section of a signature: 80 index
   bytes and four running counts. The kernel receives them at 32 and at 112
   of its calldata (`idxOf44`, `cntOf44`).

   hints44_noble: the kernel accepts (`HintAcc44`) exactly when
   `hintsNoble .l44` returns rows, and row i is then the bits of the mask
   `rowMask44 cd i` that the kernel returns.
   dfq44x2_hints_noble: the contract returns the four rows of Noble's
   decoder as masks, and the word 1 when Noble's decoder rejects. -/
import L5e.Hint44Kernel
import MLDSA.KS.Hint.Spec

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.HintRows
open MLDSA.KS.Hint (slice slice_length slice_drop slice_take slice_all dense_slice RowInc orRange)

/-- The 80 index bytes. -/
def idxOf44 (cd : Nat → UInt8) : List UInt8 := slice cd 32 80

/-- The four running counts. -/
def cntOf44 (cd : Nat → UInt8) : List UInt8 := slice cd 112 4

/-- One row of Noble's decoder: the indices from s to c. -/
theorem row_dense44 (cd : Nat → UInt8) (s c : Nat) (hs : s ≤ c) (hc : c ≤ 80) :
    (RowInc cd (32 + s) (32 + c) → dense 0 (fun _ => false) (((idxOf44 cd).drop s).take (c - s)) =
      some (orRange cd (32 + s) (c - s)).testBit) ∧
    (¬ RowInc cd (32 + s) (32 + c) → dense 0 (fun _ => false) (((idxOf44 cd).drop s).take (c - s)) = none) := by
  have e : ((idxOf44 cd).drop s).take (c - s) = slice cd (32 + s) (c - s) := by
    unfold idxOf44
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

/-- The counts from s on do not decrease and stay at most 80. -/
def mono44 : Nat → List UInt8 → Prop
  | _, [] => True
  | s, b :: bs => s ≤ b.toNat ∧ b.toNat ≤ 80 ∧ mono44 b.toNat bs

/-- Every row is in strict order. -/
def rowsOK44 (cd : Nat → UInt8) : Nat → List UInt8 → Prop
  | _, [] => True
  | s, b :: bs => RowInc cd (32 + s) (32 + b.toNat) ∧ rowsOK44 cd b.toNat bs

/-- The rows as bits of the masks. -/
def rowsOut44 (cd : Nat → UInt8) : Nat → List UInt8 → Rows
  | _, [] => []
  | s, b :: bs => (orRange cd (32 + s) (b.toNat - s)).testBit :: rowsOut44 cd b.toNat bs

theorem slices_spec44 (cd : Nat → UInt8) : ∀ (bs : List UInt8) (s : Nat), mono44 s bs →
    (rowsOK44 cd s bs → slices (dense 0 (fun _ => false)) (idxOf44 cd) s bs = some (rowsOut44 cd s bs)) ∧
    (¬ rowsOK44 cd s bs → slices (dense 0 (fun _ => false)) (idxOf44 cd) s bs = none) := by
  intro bs
  induction bs with
  | nil => intro s _; exact ⟨fun _ => rfl, fun h => absurd trivial h⟩
  | cons b bs ih =>
    intro s hm
    obtain ⟨m1, m2, m3⟩ := hm
    obtain ⟨dA, dB⟩ := row_dense44 cd s b.toNat m1 m2
    obtain ⟨iA, iB⟩ := ih b.toNat m3
    have unf : slices (dense 0 (fun _ => false)) (idxOf44 cd) s (b :: bs) =
        (dense 0 (fun _ => false) (((idxOf44 cd).drop s).take (b.toNat - s))).bind fun row =>
          (slices (dense 0 (fun _ => false)) (idxOf44 cd) b.toNat bs).bind fun rest => some (row :: rest) := rfl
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

theorem cnt44_list (cd : Nat → UInt8) : cntOf44 cd = [cd 112, cd 113, cd 114, cd 115] := rfl

/-- The hint decoder of DFQ44X2 is Noble's hint decoder for ML-DSA-44: it accepts the same sections and
    its masks hold the bits of Noble's rows. -/
theorem hints44_noble (cd : Nat → UInt8) :
    (HintAcc44 cd →
      hintsNoble .l44 (idxOf44 cd) (cntOf44 cd) = some ((List.range 4).map fun i => (rowMask44 cd i).testBit)) ∧
    (¬ HintAcc44 cd → hintsNoble .l44 (idxOf44 cd) (cntOf44 cd) = none) := by
  have hlen : (idxOf44 cd).length = Level.l44.omega ∧ (cntOf44 cd).length = Level.l44.k :=
    ⟨slice_length cd 80 32, slice_length cd 4 112⟩
  have hw : weight (cntOf44 cd) = cnt44 cd 3 := rfl
  have c0 : cnt44 cd 0 = (cd 112).toNat := rfl
  have c1 : cnt44 cd 1 = (cd 113).toNat := rfl
  have c2 : cnt44 cd 2 = (cd 114).toNat := rfl
  have c3 : cnt44 cd 3 = (cd 115).toNat := rfl
  have hcnt : nobleCounts Level.l44.omega 0 (cntOf44 cd) = true ↔ CountsOK44 cd := by
    rw [cnt44_list]
    unfold CountsOK44
    rw [c0, c1, c2, c3]
    simp only [nobleCounts, Bool.and_eq_true, decide_eq_true_eq, show Level.l44.omega = 80 from rfl]
    omega
  have hpad : cnt44 cd 3 ≤ 80 → (padding (idxOf44 cd) (cnt44 cd 3) = true ↔ PadOK44 cd) := by
    intro h5
    unfold padding idxOf44 PadOK44
    rw [slice_drop, slice_all]
    constructor
    · intro h t h1 h2; exact h t h1 (by omega)
    · intro h t h1 h2; exact h t h1 (by omega)
  unfold hintsNoble
  rw [if_pos hlen, hw]
  by_cases hC : CountsOK44 cd
  · have h5 : cnt44 cd 3 ≤ 80 := hC.2.2.2
    by_cases hP : PadOK44 cd
    · rw [hcnt.mpr hC, (hpad h5).mpr hP, Bool.and_self, if_pos rfl]
      obtain ⟨m0, m1, m2, m3⟩ := hC
      have hm : mono44 0 (cntOf44 cd) := by
        rw [cnt44_list]
        rw [c0, c1, c2, c3] at *
        exact ⟨Nat.zero_le _, by omega, m0, by omega, m1, by omega, m2, m3, trivial⟩
      obtain ⟨sA, sB⟩ := slices_spec44 cd (cntOf44 cd) 0 hm
      obtain ⟨d0, d1, d2, d3⟩ := dlt44_all cd
      have ra : rowA44 cd 0 = 32 + 0 ∧ rowA44 cd 1 = 32 + cnt44 cd 0 ∧ rowA44 cd 2 = 32 + cnt44 cd 1 ∧
          rowA44 cd 3 = 32 + cnt44 cd 2 := by
        unfold rowA44
        rw [d0, d1, d2, d3]
        omega
      obtain ⟨a0, a1, a2, a3⟩ := ra
      have rk : rowsOK44 cd 0 (cntOf44 cd) ↔ ∀ i, i < 4 → RowOK44 cd i := by
        rw [cnt44_list]
        unfold RowOK44
        constructor
        · rintro ⟨r0, r1, r2, r3, _⟩ i hi
          rcases cases4 i hi with rfl | rfl | rfl | rfl
          · rw [a0, c0]; exact r0
          · rw [a1, c0, c1]; exact r1
          · rw [a2, c1, c2]; exact r2
          · rw [a3, c2, c3]; exact r3
        · intro h
          have r0 := h 0 (by decide); have r1 := h 1 (by decide); have r2 := h 2 (by decide)
          have r3 := h 3 (by decide)
          rw [a0, c0] at r0; rw [a1, c0, c1] at r1; rw [a2, c1, c2] at r2; rw [a3, c2, c3] at r3
          exact ⟨r0, r1, r2, r3, trivial⟩
      have ro : rowsOut44 cd 0 (cntOf44 cd) = (List.range 4).map fun i => (rowMask44 cd i).testBit := by
        rw [cnt44_list]
        show [(orRange cd (32 + 0) ((cd 112).toNat - 0)).testBit,
          (orRange cd (32 + (cd 112).toNat) ((cd 113).toNat - (cd 112).toNat)).testBit,
          (orRange cd (32 + (cd 113).toNat) ((cd 114).toNat - (cd 113).toNat)).testBit,
          (orRange cd (32 + (cd 114).toNat) ((cd 115).toNat - (cd 114).toNat)).testBit] =
          [(rowMask44 cd 0).testBit, (rowMask44 cd 1).testBit, (rowMask44 cd 2).testBit, (rowMask44 cd 3).testBit]
        unfold rowMask44
        rw [a0, a1, a2, a3, d0, d1, d2, d3, c0, c1, c2, c3, Nat.sub_zero]
      constructor
      · intro ha
        rw [sA (rk.mpr ha.2.2), ro]
      · intro ha
        exact sB (fun h => ha ⟨⟨m0, m1, m2, m3⟩, hP, rk.mp h⟩)
    · have hp : padding (idxOf44 cd) (cnt44 cd 3) = false := by
        rw [← Bool.not_eq_true]; exact fun h => hP ((hpad h5).mp h)
      rw [hp, Bool.and_false]
      exact ⟨fun ha => absurd ha.2.1 hP, fun _ => rfl⟩
  · have hc : nobleCounts Level.l44.omega 0 (cntOf44 cd) = false := by
      rw [← Bool.not_eq_true]; exact fun h => hC (hcnt.mp h)
    rw [hc, Bool.false_and]
    exact ⟨fun ha => absurd ha.1 hC, fun _ => rfl⟩

/-- A run of the decoder stated on Noble's decoder: R holds of the bytes returned for an accepted
    section, J is the outcome of a rejected one. -/
theorem noble_of_acc44 (cd : Nat → UInt8) (R : List Nat → Prop) (J : Prop)
    (h1 : HintAcc44 cd → ∃ B, R B ∧ HintOut44 cd B) (h2 : ¬ HintAcc44 cd → J) :
    (∀ h, hintsNoble .l44 (idxOf44 cd) (cntOf44 cd) = some h → ∃ B, R B ∧ B.length = 128 ∧
      ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l44 (idxOf44 cd) (cntOf44 cd) = none → J) := by
  constructor
  · intro h hh
    by_cases ha : HintAcc44 cd
    · obtain ⟨B, hR, ho⟩ := h1 ha
      refine ⟨B, hR, ho.1, fun r hr k => ?_⟩
      rw [(hints44_noble cd).1 ha] at hh
      injection hh with hh
      subst hh
      rw [ho.2 r hr, List.getElem?_map, List.getElem?_range hr]
      rfl
    · rw [(hints44_noble cd).2 ha] at hh
      exact absurd hh (by intro e; cases e)
  · intro hn
    by_cases ha : HintAcc44 cd
    · rw [(hints44_noble cd).1 ha] at hn
      exact absurd hn (by intro e; cases e)
    · exact h2 ha

/-- DFQ44X2 called with the selector 0xface6501 and a hint section of 116 bytes: the four rows of
    Noble's decoder as masks, or the word 1 when Noble's decoder rejects the section. -/
theorem dfq44x2_hints_noble (E : Env3) (D : L5c.Disp44 E) (K : L5c.Kern44 E.toEnv)
    (hd : ∀ p, p ∈ hint44Dests → E.toEnv.jd p = true)
    (hsel : Dec.selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 116) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l44 (idxOf44 E.toEnv.cd) (cntOf44 E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 128 ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l44 (idxOf44 E.toEnv.cd) (cntOf44 E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := dfq44x2_hints E D K hd hsel hsz mem rds
  exact noble_of_acc44 E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

end MLDSA.KS.L5e
