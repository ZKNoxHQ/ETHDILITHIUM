/- SPDX-License-Identifier: MIT
   Derived from L5h/Loop44.lean.
   When the sampler never draws the challenge, the challenge stage of DFQ44X2 does not end; the helper is only
   known to hash 32 bytes (c̃) and to permute. The proof is the one of L5h. -/
import L5h.Loop44
import H4.W44

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Dec (bt accepted)
open MLDSA.Ball (Packed Signed noble)
open MLDSA.KS.Host (NoHalt reach4_det div_of_run stackOf4 noble_of_fy PolyAt ScrAt StAt absorb blocks blocks_lt
  encState fy fy_le getD_drop' le64 le64_congr le64_sgn poly_frame rm_of_getD scr_mstore sr_val stAt_frame sub32
  swar swar_lanes PermEnv tapeN tapeN_zero noble_some sgn8_congr getD_append_l)
open MLDSA.KS.R44 (stage_pre44 RecCode44)

/-- When the sampler of the base model fails on the tape `tapeN H P n ct` for every n, the challenge
    stage at 22040 does not end, with the memory that the earlier stages leave. -/
theorem stage_div44w (H : List Nat → List Nat) (E : Env3)
    (impl helper hash fw T : Nat) 
    (hHost : HostCode E impl helper hash fw) (hStage : RecCode44 E T) (hH : ∀ I, I.length = 32 → E.toEnv.call helper I = some (H I))
    (hHl : ∀ I, (H I).length = 136) (hHb : ∀ I, ∀ v ∈ H I, v < 256) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat) (ct : List Nat)
    (hnv : ∀ n c, sampleNoble .l44 (Rec.sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) ≠ some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ a, mem a < 256) (hct : readMem mem 11552 32 = ct) (h32 : wordAt mem 11520 = 32)
    (hfa : 15616 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) :
    NoHalt E ⟨22040, 11520 :: fw :: helper :: sigoff :: R, mem, rds⟩ buf := by
  intro m r m' b' hr hreach
  have hctl : ct.length = 32 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (readMem mem (11520 + 32) 32) = some (H ct) := by
    rw [show 11520 + 32 = 11552 from rfl, hct]
    exact hH _ hctl
  have e1 : ∀ n, Rec.sgnOf (tapeN H P n ct) = Rec.sgnOf (H ct) := fun n =>
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [hHl]; omega))
  have e2 : ∀ n, (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) := fun n =>
    List.drop_append_of_le_length (by rw [hHl]; decide)
  -- the first block does not supply the draws
  have hno : (accepted 39 217 ((H ct).drop 8)).length ≠ 39 := by
    intro hno
    have hx : ∀ v ∈ (H ct).drop 8, v < 256 := fun v hv => hHb ct v (List.mem_of_mem_drop hv)
    obtain ⟨rr, hrr⟩ := noble_some ((H ct).drop 8) 39 217 (Rec.sgnOf (H ct)) Ball.zero hno
    have h1 : sampleNoble .l44 (Rec.sgnOf (H ct)) ((H ct).drop 8) = some fun k => Ball.repr (rr.2.1 k) := by
      unfold sampleNoble Ball.runN
      rw [Rec.map_mod _ hx]
      show (noble 39 217 (Rec.sgnOf (H ct)) Ball.zero ((H ct).drop 8)).map _ = _
      rw [hrr]
      rfl
    apply hnv 0 _
    rw [e1 0, tapeN_zero]
    exact h1
  -- to the refill
  obtain ⟨MA, mA, RA, hbA, hfA⟩ := stage_pre44 E T hStage (hHost.jd 22197 (by decide)) Y.cdz 11520 fw helper sigoff
    R mem rds m (by decide) (by decide) hmem (H ct) hcall (hHl _) (hHb _) hno
  obtain ⟨bufA, RA4⟩ := reach4_of_reach3 E _ _ buf RA (by intro e; cases e)
  have e32 : wordAt MA 11520 = 32 := by
    rw [← h32]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (11520 + 32) 32 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have D := rf_run_div44 E impl helper hash fw hHost P helper Y.perm Y.lanes Y.cdz 128 fw 11520 0x800 sigoff
    (wordAt mem 64) R MA 136 bufA hbA (by decide) efp (by omega) hfb e32 (H ct)
    (by rw [ect]; exact hH _ hctl) (hHl _) (hHb _)
    (fun k c hc => by
      apply hnv k c
      rw [e1 k, e2 k]
      rw [ect] at hc
      exact hc)
  exact D mA r m' b' hr (reach4_det E _ _ r m' b' RA4 hreach hr)

end MLDSA.KS.H44
