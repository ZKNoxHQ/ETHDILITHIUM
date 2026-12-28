/- SPDX-License-Identifier: MIT
   The hint decoder of DFQ87X2 against the base model.

   `hintsNoble .l87` decodes the hint section of a signature: 75 index
   bytes and eight running counts. The kernel receives them at 32 and at 107
   of its calldata (`idxOf87`, `cntOf87`).

   hints87_noble: the kernel accepts (`HintAcc87`) exactly when
   `hintsNoble .l87` returns rows, and row i is then the bits of the mask
   `rowMask87 cd i` that the kernel returns.
   dfq87x2_hints_noble: the contract returns the eight rows of Noble's
   decoder as masks, and the word 1 when Noble's decoder rejects. -/
import L5i.Hint87Kernel
import MLDSA.KS.Hint.Spec

set_option autoImplicit false

namespace MLDSA.KS.L5i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.HintRows
open MLDSA.KS.Hint (slice slice_length slice_drop slice_take slice_all dense_slice RowInc orRange)

/-- The 75 index bytes (calldata [32, 107)). -/
def idxOf87 (cd : Nat → UInt8) : List UInt8 := slice cd 32 75

/-- The eight running counts (calldata [107, 115)). -/
def cntOf87 (cd : Nat → UInt8) : List UInt8 := slice cd 107 8

/-- One row of Noble's decoder: the indices from s to c. -/
theorem row_dense87 (cd : Nat → UInt8) (s c : Nat) (hs : s ≤ c) (hc : c ≤ 75) :
    (RowInc cd (32 + s) (32 + c) → dense 0 (fun _ => false) (((idxOf87 cd).drop s).take (c - s)) =
      some (orRange cd (32 + s) (c - s)).testBit) ∧
    (¬ RowInc cd (32 + s) (32 + c) → dense 0 (fun _ => false) (((idxOf87 cd).drop s).take (c - s)) = none) := by
  have e : ((idxOf87 cd).drop s).take (c - s) = slice cd (32 + s) (c - s) := by
    unfold idxOf87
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

/-- The counts from s on do not decrease and stay at most 75. -/
def mono87 : Nat → List UInt8 → Prop
  | _, [] => True
  | s, b :: bs => s ≤ b.toNat ∧ b.toNat ≤ 75 ∧ mono87 b.toNat bs

/-- Every row is in strict order. -/
def rowsOK87 (cd : Nat → UInt8) : Nat → List UInt8 → Prop
  | _, [] => True
  | s, b :: bs => RowInc cd (32 + s) (32 + b.toNat) ∧ rowsOK87 cd b.toNat bs

/-- The rows as bits of the masks. -/
def rowsOut87 (cd : Nat → UInt8) : Nat → List UInt8 → Rows
  | _, [] => []
  | s, b :: bs => (orRange cd (32 + s) (b.toNat - s)).testBit :: rowsOut87 cd b.toNat bs

theorem slices_spec87 (cd : Nat → UInt8) : ∀ (bs : List UInt8) (s : Nat), mono87 s bs →
    (rowsOK87 cd s bs → slices (dense 0 (fun _ => false)) (idxOf87 cd) s bs = some (rowsOut87 cd s bs)) ∧
    (¬ rowsOK87 cd s bs → slices (dense 0 (fun _ => false)) (idxOf87 cd) s bs = none) := by
  intro bs
  induction bs with
  | nil => intro s _; exact ⟨fun _ => rfl, fun h => absurd trivial h⟩
  | cons b bs ih =>
    intro s hm
    obtain ⟨m1, m2, m3⟩ := hm
    obtain ⟨dA, dB⟩ := row_dense87 cd s b.toNat m1 m2
    obtain ⟨iA, iB⟩ := ih b.toNat m3
    have unf : slices (dense 0 (fun _ => false)) (idxOf87 cd) s (b :: bs) =
        (dense 0 (fun _ => false) (((idxOf87 cd).drop s).take (b.toNat - s))).bind fun row =>
          (slices (dense 0 (fun _ => false)) (idxOf87 cd) b.toNat bs).bind fun rest => some (row :: rest) := rfl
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

theorem cnt87_list (cd : Nat → UInt8) :
    cntOf87 cd = [cd 107, cd 108, cd 109, cd 110, cd 111, cd 112, cd 113, cd 114] := rfl

theorem cnt87_vals (cd : Nat → UInt8) : cnt87 cd 0 = (cd 107).toNat ∧ cnt87 cd 1 = (cd 108).toNat ∧
    cnt87 cd 2 = (cd 109).toNat ∧ cnt87 cd 3 = (cd 110).toNat ∧ cnt87 cd 4 = (cd 111).toNat ∧
    cnt87 cd 5 = (cd 112).toNat ∧ cnt87 cd 6 = (cd 113).toNat ∧ cnt87 cd 7 = (cd 114).toNat :=
  ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

theorem rowA87_mono (cd : Nat → UInt8) (h : CountsOK87 cd) : rowA87 cd 0 = 32 + 0 ∧
    rowA87 cd 1 = 32 + cnt87 cd 0 ∧ rowA87 cd 2 = 32 + cnt87 cd 1 ∧ rowA87 cd 3 = 32 + cnt87 cd 2 ∧
    rowA87 cd 4 = 32 + cnt87 cd 3 ∧ rowA87 cd 5 = 32 + cnt87 cd 4 ∧ rowA87 cd 6 = 32 + cnt87 cd 5 ∧
    rowA87 cd 7 = 32 + cnt87 cd 6 := by
  obtain ⟨m0, m1, m2, m3, m4, m5, m6, -⟩ := h
  obtain ⟨d0, d1, d2, d3, d4, d5, d6, d7⟩ := dlt87_all cd
  unfold rowA87
  rw [d0, d1, d2, d3, d4, d5, d6, d7]
  omega

/-- The hint decoder of DFQ87X2 is Noble's hint decoder for ML-DSA-87: it accepts the same sections and
    its masks hold the bits of Noble's rows. -/
theorem hints87_noble (cd : Nat → UInt8) :
    (HintAcc87 cd →
      hintsNoble .l87 (idxOf87 cd) (cntOf87 cd) = some ((List.range 8).map fun i => (rowMask87 cd i).testBit)) ∧
    (¬ HintAcc87 cd → hintsNoble .l87 (idxOf87 cd) (cntOf87 cd) = none) := by
  have hlen : (idxOf87 cd).length = Level.l87.omega ∧ (cntOf87 cd).length = Level.l87.k :=
    ⟨slice_length cd 75 32, slice_length cd 8 107⟩
  have hw : weight (cntOf87 cd) = cnt87 cd 7 := rfl
  obtain ⟨c0, c1, c2, c3, c4, c5, c6, c7⟩ := cnt87_vals cd
  have hcnt : nobleCounts Level.l87.omega 0 (cntOf87 cd) = true ↔ CountsOK87 cd := by
    rw [cnt87_list]
    unfold CountsOK87
    rw [c0, c1, c2, c3, c4, c5, c6, c7]
    simp only [nobleCounts, Bool.and_eq_true, decide_eq_true_eq, show Level.l87.omega = 75 from rfl]
    omega
  have hpad : cnt87 cd 7 ≤ 75 → (padding (idxOf87 cd) (cnt87 cd 7) = true ↔ PadOK87 cd) := by
    intro h5
    unfold padding idxOf87 PadOK87
    rw [slice_drop, slice_all]
    constructor
    · intro h t h1 h2; exact h t h1 (by omega)
    · intro h t h1 h2; exact h t h1 (by omega)
  unfold hintsNoble
  rw [if_pos hlen, hw]
  by_cases hC : CountsOK87 cd
  · have h5 : cnt87 cd 7 ≤ 75 := hC.2.2.2.2.2.2.2
    by_cases hP : PadOK87 cd
    · rw [hcnt.mpr hC, (hpad h5).mpr hP, Bool.and_self, if_pos rfl]
      obtain ⟨a0, a1, a2, a3, a4, a5, a6, a7⟩ := rowA87_mono cd hC
      obtain ⟨m0, m1, m2, m3, m4, m5, m6, m7⟩ := hC
      have hm : mono87 0 (cntOf87 cd) := by
        rw [cnt87_list]
        rw [c0, c1, c2, c3, c4, c5, c6, c7] at *
        exact ⟨Nat.zero_le _, by omega, m0, by omega, m1, by omega, m2, by omega, m3, by omega, m4, by omega,
          m5, by omega, m6, m7, trivial⟩
      obtain ⟨sA, sB⟩ := slices_spec87 cd (cntOf87 cd) 0 hm
      obtain ⟨d0, d1, d2, d3, d4, d5, d6, d7⟩ := dlt87_all cd
      have rk : rowsOK87 cd 0 (cntOf87 cd) ↔ ∀ i, i < 8 → RowOK87 cd i := by
        rw [cnt87_list]
        unfold RowOK87
        constructor
        · rintro ⟨r0, r1, r2, r3, r4, r5, r6, r7, _⟩ i hi
          rcases cases8 i hi with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
          · rw [a0, c0]; exact r0
          · rw [a1, c0, c1]; exact r1
          · rw [a2, c1, c2]; exact r2
          · rw [a3, c2, c3]; exact r3
          · rw [a4, c3, c4]; exact r4
          · rw [a5, c4, c5]; exact r5
          · rw [a6, c5, c6]; exact r6
          · rw [a7, c6, c7]; exact r7
        · intro h
          have r0 := h 0 (by decide); have r1 := h 1 (by decide); have r2 := h 2 (by decide)
          have r3 := h 3 (by decide); have r4 := h 4 (by decide); have r5 := h 5 (by decide)
          have r6 := h 6 (by decide); have r7 := h 7 (by decide)
          rw [a0, c0] at r0; rw [a1, c0, c1] at r1; rw [a2, c1, c2] at r2; rw [a3, c2, c3] at r3
          rw [a4, c3, c4] at r4; rw [a5, c4, c5] at r5; rw [a6, c5, c6] at r6; rw [a7, c6, c7] at r7
          exact ⟨r0, r1, r2, r3, r4, r5, r6, r7, trivial⟩
      have ro : rowsOut87 cd 0 (cntOf87 cd) = (List.range 8).map fun i => (rowMask87 cd i).testBit := by
        rw [cnt87_list]
        show [(orRange cd (32 + 0) ((cd 107).toNat - 0)).testBit,
          (orRange cd (32 + (cd 107).toNat) ((cd 108).toNat - (cd 107).toNat)).testBit,
          (orRange cd (32 + (cd 108).toNat) ((cd 109).toNat - (cd 108).toNat)).testBit,
          (orRange cd (32 + (cd 109).toNat) ((cd 110).toNat - (cd 109).toNat)).testBit,
          (orRange cd (32 + (cd 110).toNat) ((cd 111).toNat - (cd 110).toNat)).testBit,
          (orRange cd (32 + (cd 111).toNat) ((cd 112).toNat - (cd 111).toNat)).testBit,
          (orRange cd (32 + (cd 112).toNat) ((cd 113).toNat - (cd 112).toNat)).testBit,
          (orRange cd (32 + (cd 113).toNat) ((cd 114).toNat - (cd 113).toNat)).testBit] =
          [(rowMask87 cd 0).testBit, (rowMask87 cd 1).testBit, (rowMask87 cd 2).testBit, (rowMask87 cd 3).testBit,
           (rowMask87 cd 4).testBit, (rowMask87 cd 5).testBit, (rowMask87 cd 6).testBit, (rowMask87 cd 7).testBit]
        unfold rowMask87
        rw [a0, a1, a2, a3, a4, a5, a6, a7, d0, d1, d2, d3, d4, d5, d6, d7, c0, c1, c2, c3, c4, c5, c6, c7,
          Nat.sub_zero]
      constructor
      · intro ha
        rw [sA (rk.mpr ha.2.2), ro]
      · intro ha
        exact sB (fun h => ha ⟨⟨m0, m1, m2, m3, m4, m5, m6, m7⟩, hP, rk.mp h⟩)
    · have hp : padding (idxOf87 cd) (cnt87 cd 7) = false := by
        rw [← Bool.not_eq_true]; exact fun h => hP ((hpad h5).mp h)
      rw [hp, Bool.and_false]
      exact ⟨fun ha => absurd ha.2.1 hP, fun _ => rfl⟩
  · have hc : nobleCounts Level.l87.omega 0 (cntOf87 cd) = false := by
      rw [← Bool.not_eq_true]; exact fun h => hC (hcnt.mp h)
    rw [hc, Bool.false_and]
    exact ⟨fun ha => absurd ha.1 hC, fun _ => rfl⟩

/-- A run of the decoder stated on Noble's decoder: R holds of the bytes returned for an accepted
    section, J is the outcome of a rejected one. -/
theorem noble_of_acc87 (cd : Nat → UInt8) (R : List Nat → Prop) (J : Prop)
    (h1 : HintAcc87 cd → ∃ B, R B ∧ HintOut87 cd B) (h2 : ¬ HintAcc87 cd → J) :
    (∀ h, hintsNoble .l87 (idxOf87 cd) (cntOf87 cd) = some h → ∃ B, R B ∧ B.length = 256 ∧
      ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l87 (idxOf87 cd) (cntOf87 cd) = none → J) := by
  constructor
  · intro h hh
    by_cases ha : HintAcc87 cd
    · obtain ⟨B, hR, ho⟩ := h1 ha
      refine ⟨B, hR, ho.1, fun r hr k => ?_⟩
      rw [(hints87_noble cd).1 ha] at hh
      injection hh with hh
      subst hh
      rw [ho.2 r hr, List.getElem?_map, List.getElem?_range hr]
      rfl
    · rw [(hints87_noble cd).2 ha] at hh
      exact absurd hh (by intro e; cases e)
  · intro hn
    by_cases ha : HintAcc87 cd
    · rw [(hints87_noble cd).1 ha] at hn
      exact absurd hn (by intro e; cases e)
    · exact h2 ha

/-- DFQ87X2 called with the selector 0xface6501 and a hint section of 115 bytes: the eight rows of
    Noble's decoder as masks, or the word 1 when Noble's decoder rejects the section. -/
theorem dfq87x2_hints_noble (E : Env3) (D : L5g.Disp87 E) (K : L5g.Kern87 E.toEnv)
    (hd : ∀ p, p ∈ hint87Dests → E.toEnv.jd p = true)
    (hsel : Dec.selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 115) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l87 (idxOf87 E.toEnv.cd) (cntOf87 E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 256 ∧
        ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l87 (idxOf87 E.toEnv.cd) (cntOf87 E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := dfq87x2_hints E D K hd hsel hsz mem rds
  exact noble_of_acc87 E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

end MLDSA.KS.L5i
