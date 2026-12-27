/- SPDX-License-Identifier: MIT
   L12d: the hint decoder of the generic ML-DSA-65 forward kernel IS KS's hint decoder.

   The forward kernel created by the generic verifier (tests/generic/forward65.hex) answers a 93-byte call (the
   verifier's `decode`: 55 index bytes at 32, six running counts at 87) with the six 256-bit hint masks, or with
   the word 1 when the hint section is malformed. Its bytes [20426, 21266) are KS's decoder `pieces kb` at
   kb = 9121 (`hint_slice`, kernel-checked): KS's proofs (MLDSA/KS/Hint, written for any place kb of the decoder)
   apply unchanged. Only the dispatch differs (CALLDATASIZE 644 at 0, size 93 at 19125), run here.

   * `FwdCode65 E`: the frame runs the pinned forward kernel (its bytes from 0, its JUMPDESTs).
   * `fwd65_hints_noble`: on 93 bytes of calldata, the kernel returns the rows of nist-lean/Noble's hint decoder
     `hintsNoble .l65` (as six 256-bit masks), or the word 1 when the decoder rejects. -/
import L12d.FwdImage65
import MLDSA.KS.Hint.Spec
set_option autoImplicit false

namespace L12d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Hint
open MLDSA.KS.Inv (eqNL eqNL_eq)

/-- **A frame of the generic ML-DSA-65 forward kernel**: its code from 0 and its jump destinations. -/
structure FwdCode65 (E : Env3) : Prop where
  code : CodeAt E.toEnv.code 0 fwd65Code
  jd : ∀ p, p ∈ fwd65JD → E.toEnv.jd p = true

/-- The bytes `bs` are the kernel from `pc` on (one pass over the list). -/
def fwdSlice : Nat → List Nat → Bool
  | _, [] => true
  | pc, b :: bs => decide (pc < fwd65Len) && fwd65Byte pc == b && fwdSlice (pc + 1) bs

theorem fwd65Code_getD (i : Nat) (hi : i < fwd65Len) : fwd65Code.getD i 0 = fwd65Byte i := by
  unfold fwd65Code
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
  rfl

theorem fwdSlice_get : ∀ (bs : List Nat) (pc : Nat), fwdSlice pc bs = true → ∀ i, i < bs.length →
    pc + i < fwd65Len ∧ fwd65Byte (pc + i) = bs.getD i 0
  | [], _, _, i, hi => absurd hi (by simp)
  | b :: bs, pc, h, i, hi => by
    simp only [fwdSlice, Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at h
    obtain ⟨⟨h1, h2⟩, h3⟩ := h
    cases i with
    | zero => exact ⟨by omega, by simpa using h2⟩
    | succ i =>
      have := fwdSlice_get bs (pc + 1) h3 i (by simp at hi; omega)
      rw [show pc + (i + 1) = pc + 1 + i by omega]
      exact ⟨this.1, by rw [this.2]; simp⟩

theorem FwdCode65.at {E : Env3} (F : FwdCode65 E) (pc : Nat) (bs : List Nat) (h : fwdSlice pc bs = true) :
    CodeAt E.toEnv.code pc bs := by
  intro i hi
  obtain ⟨hlt, hb⟩ := fwdSlice_get bs pc h i hi
  have := F.code (pc + i) (by unfold fwd65Code; simp; omega)
  rw [Nat.zero_add] at this
  rw [this, fwd65Code_getD _ hlt, hb]

theorem FwdCode65.byte {E : Env3} (F : FwdCode65 E) (pc o : Nat) (h : fwdSlice pc [o] = true) :
    E.toEnv.code pc = o := by
  have := F.at pc [o] h 0 (by simp)
  simpa using this

set_option maxRecDepth 1000000 in
/-- **The decoder of the generic forward kernel is KS's decoder at kb = 9121.** -/
theorem hint_slice : fwdSlice (9121 + 11305) (Hint.asmN (pieces 9121).flatten) = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem hint_dests : ∀ p, p ∈ hintDests → (9121 + p) ∈ fwd65JD := by decide +kernel

set_option maxRecDepth 100000 in
theorem disp_bytes : fwdSlice 0 (Hint.asmN (Dec.entryOps 9123)) = true ∧ fwdSlice 8 [0x57] = true ∧
    fwdSlice 19125 [0x5b] = true ∧ 19125 ∈ fwd65JD ∧ fwdSlice 19126 (Hint.asmN (Dec.sizeOps 93 20426)) = true ∧
    fwdSlice 19133 [0x57] = true := by decide +kernel

theorem hintCode_of {E : Env3} (F : FwdCode65 E) : HintCode E 9121 :=
  ⟨F.at _ _ hint_slice, fun p hp => F.jd _ (hint_dests p hp)⟩

/-- **The generic forward kernel on a hint section** (93 bytes): KS's conclusion, from its first byte. -/
theorem fwd65_hints (E : Env3) (F : FwdCode65 E) (hsz : E.cdsize = 93) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) :
    (HintAcc E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret B, m') ∧ HintOut E.toEnv.cd B) ∧
    (¬ HintAcc E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨d1, d2, d3, d4, d5, d6⟩ := disp_bytes
  have H := hintCode_of F
  have s1 := reach3_seg E (Dec.entryOps 9123) (Dec.entry_plain 9123 (by omega)) 0 S mem rds 0 _ _ 0 (F.at _ _ d1)
    (Dec.entry_run E 9123 S mem)
  rw [show (assemble (Dec.entryOps 9123)).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 8) (9123 + 10002) _ S mem rds 0 (F.byte _ _ d2)
    (Dec.xor_ne 644 E.cdsize (by rw [hsz]; decide)) (F.jd _ d4))
  have s3 := reach3_step (st3_jumpdest E (9123 + 10002) S mem rds 0 (F.byte _ _ d3))
  have s4 := reach3_seg E (Dec.sizeOps 93 20426) (Dec.size_plain _ _ (by decide) (by omega)) (9123 + 10002 + 1)
    S mem rds 0 _ _ 0 (F.at _ _ d5) (Dec.size_run E _ _ S mem 0)
  rw [show (assemble (Dec.sizeOps 93 20426)).length = 7 from rfl, if_pos hsz.symm,
    show 9123 + 10002 + 1 + 7 = 19133 by omega] at s4
  have s5 := reach3_step (st3_jumpi_yes E 19133 (9121 + 11305) 1 S mem rds 0 (F.byte _ _ d6) (by decide)
    (H.dest 11305 (by decide)))
  have h := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5)))
  obtain ⟨r1, r2⟩ := hints_from E 9121 H (by decide) hsz S mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans h hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans h hB⟩⟩

/-- **The generic forward kernel on a hint section, against nist-lean's hint decoder**: when `hintsNoble .l65`
    accepts the 55 index bytes and six counts, the kernel returns 192 bytes whose word r is the mask of row r; when
    it rejects, the kernel returns the word 1. -/
theorem fwd65_hints_noble (E : Env3) (F : FwdCode65 E) (hsz : E.cdsize = 93) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) :
    (∀ h, hintsNoble .l65 (idxOf E.toEnv.cd) (cntOf E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 192 ∧
        ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l65 (idxOf E.toEnv.cd) (cntOf E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := fwd65_hints E F hsz S mem rds
  exact noble_of_acc E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

end L12d
