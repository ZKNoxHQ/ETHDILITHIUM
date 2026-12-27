/- SPDX-License-Identifier: MIT
   L17d: the generic ML-DSA-87 forward kernel on a hint section (calldata of 115 bytes).

   The dispatch (route87) jumps at 19133 to 20625, where the hint decoder of
   DFQ87X2 (L5i) sits shifted by +8111 (levels/hint4487.py::hint_code(20625, 87),
   checked byte for byte against forward87 by `L17dH.hint87_code`; the proofs are
   the L5i ones with addresses shifted by tools/l17d_hint_port.py).

   fwd87_hints: accepted sections (HintAcc87) return the eight row masks
   (HintOut87), rejected ones the word 1.
   fwd87_hints_noble: the same, stated against `hintsNoble .l87`. -/
import L17d.FwdRaw87
import L17d.H87Spec

set_option autoImplicit false

namespace L17d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Dec
open MLDSA.KS.L17dH (HintAcc87 HintOut87 hintCode87_of hints87_from hint87Dests idxOf87 cntOf87 noble_of_acc87)

/-- **The generic ML-DSA-87 forward kernel on a hint section of 115 bytes.** -/
theorem fwd87_hints (E : Env3) (F : FwdCode87 E) (hsz : E.cdsize = 115) (S : List Nat) (mem : Nat → Nat)
    (rds : Nat) :
    (HintAcc87 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret B, m') ∧ HintOut87 E.toEnv.cd B) ∧
    (¬ HintAcc87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have H := hintCode87_of E F
  obtain ⟨-, -, -, d6⟩ := disp87_bytes
  have s4 := route87 E F (by rw [hsz]; decide) S mem rds
  rw [if_pos hsz.symm] at s4
  have s5 := reach3_step (st3_jumpi_yes E 19133 20625 1 S mem rds 0 (F.byte _ _ d6) (by decide)
    (H.dest 20625 (by decide)))
  have h := reach3_trans s4 s5
  obtain ⟨r1, r2⟩ := hints87_from E H hsz S mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans h hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans h hB⟩⟩

/-- **The generic ML-DSA-87 forward kernel on a hint section, against Noble's decoder `hintsNoble .l87`:**
    the eight rows as 32-byte masks when Noble's decoder accepts the 75 index bytes (calldata 32) and
    the eight counts (calldata 107), the word 1 when it rejects them. -/
theorem fwd87_hints_noble (E : Env3) (F : FwdCode87 E) (hsz : E.cdsize = 115) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l87 (idxOf87 E.toEnv.cd) (cntOf87 E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 256 ∧
        ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l87 (idxOf87 E.toEnv.cd) (cntOf87 E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, S, mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := fwd87_hints E F hsz S mem rds
  exact noble_of_acc87 E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

end L17d
