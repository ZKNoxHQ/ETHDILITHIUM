/- SPDX-License-Identifier: MIT
   L17c: the generic ML-DSA-44 forward kernel on a hint section (116 bytes of calldata).

   The kernel's size test at 0 (582) fails and jumps to 19521; there `sizeOps 116 20642` (KS's) and a JUMPI enter
   the hint decoder at 20642, DFQ44X2's decoder relocated (HFrame44/HRows44/HKern44, `hints44_from`).
   * `fwd44_hints`: the four masks (`HintOut44`) when the section is accepted (`HintAcc44`, L5e), the word 1
     otherwise.
   * `fwd44_hints_noble`: the same stated on nist-lean/Noble's decoder `hintsNoble .l44` (L5e's link). -/
import L17c.HKern44
import L17c.FwdResp44
import L5e.Hint44Spec
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q
open MLDSA.KS.Dec (sizeOps size_plain size_run xor_ne)
open MLDSA.KS.L5e (HintAcc44 HintOut44 idxOf44 cntOf44 noble_of_acc44)

theorem hint_disp_bytes : fwdSlice44 19521 [0x5b] = true ∧ 19521 ∈ fwd44JD ∧
    fwdSlice44 19522 ((assemble (sizeOps 116 20642)).map UInt8.toNat) = true ∧ fwdSlice44 19529 [0x57] = true ∧
    20642 ∈ fwd44JD := by
  decide +kernel

/-- **The generic ML-DSA-44 forward kernel on a hint section**, from byte 0. -/
theorem fwd44_hints (E : Env3) (F : FwdCode44 E) (hsz : E.cdsize = 116) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) :
    (HintAcc44 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret B, m') ∧ HintOut44 E.toEnv.cd B) ∧
    (¬ HintAcc44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨b1, b2, -⟩ := resp_bytes
  obtain ⟨c0, c1, c2, c3, c4⟩ := hint_disp_bytes
  have s1 := reach3_seg E entF44 (seg3OK_sound _ (by decide)) 0 S mem rds 0 _ _ 0 (F.at _ _ b1)
    (entF44_run E S mem)
  rw [show (assemble entF44).length = 8 from rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 8) 19521 _ S mem rds 0 (F.byte _ _ b2)
    (xor_ne 582 E.cdsize (by rw [hsz]; decide)) (F.jd _ c1))
  have s3 := reach3_step (st3_jumpdest E 19521 S mem rds 0 (F.byte _ _ c0))
  have s4 := reach3_seg E (sizeOps 116 20642) (size_plain _ _ (by decide) (by decide)) (19521 + 1) S mem rds 0
    _ _ 0 (F.at _ _ c2) (size_run E _ _ S mem 0)
  rw [show (assemble (sizeOps 116 20642)).length = 7 from rfl, if_pos hsz.symm] at s4
  have s5 := reach3_step (st3_jumpi_yes E (19521 + 1 + 7) 20642 1 S mem rds 0 (F.byte _ _ c3) (by decide)
    (F.jd _ c4))
  have h := reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 s5)))
  obtain ⟨r1, r2⟩ := H44.hints44_from E (H44.hintCode44_of E F) hsz S mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans h hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans h hB⟩⟩

/-- **The same on nist-lean/Noble's hint decoder**: the four rows of `hintsNoble .l44` as masks, or the word 1
    when Noble's decoder rejects the section. -/
theorem fwd44_hints_noble (E : Env3) (F : FwdCode44 E) (hsz : E.cdsize = 116) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l44 (idxOf44 E.toEnv.cd) (cntOf44 E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 128 ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l44 (idxOf44 E.toEnv.cd) (cntOf44 E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := fwd44_hints E F hsz [] mem rds
  exact noble_of_acc44 E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

end L17c
