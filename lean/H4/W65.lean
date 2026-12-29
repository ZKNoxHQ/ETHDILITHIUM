/- SPDX-License-Identifier: MIT
   Derived from MLDSA/KS/Host/Refill.lean and L1c/Loop.lean.
   The challenge stage of DFQ65X2 up to the tail, when the helper is only known to hash 48 bytes (c̃) and to
   permute. The proofs are those of MLDSA/KS/Host and L1c. -/
import MLDSA.KS.Host.Refill
import L1c.Loop

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (RecCode sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.Ball (lane noble)

/-- What holds at 13182, before the tail: the memory `MC` of the frame that has drawn the challenge c. -/
structure AtTail65 (E : Env3) (helper sigoff T : Nat) (c : Nat → Nat) (mem MC : Nat → Nat) : Prop where
  lt : ∀ a, MC a < 256
  term : wordAt MC 2144 = T
  helper : wordAt MC 2176 = helper
  ct : wordAt MC 2208 = cdword E.toEnv.cd sigoff
  ct2 : wordAt MC 2240 = cdword E.toEnv.cd (sigoff + 16)
  block : BlockOK c (readMem MC 13600 2048)
  frame : ∀ a, 2272 ≤ a → a < 13600 ∨ 17696 ≤ a ∧ a < wordAt mem 64 → MC a = mem a

/-- The code before the tail, with the calls that it makes: the helper on c̃, and the kernel. -/
structure Pre65 (E : Env3) (H : List Nat → List Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) : Prop where
  host : HostCode E impl helper hash fw
  stage : RecCode E T
  tLt : T < 2^256
  self : SelfCall E fw callee
  raw : ∀ K, Dec.RawCode (callee K) 1037
  shake : ∀ I, I.length = 48 → E.toEnv.call helper I = some (H I)
  shakeLen : ∀ I, (H I).length = 136
  shakeBytes : ∀ I, ∀ v ∈ H I, v < 256

set_option maxHeartbeats 1000000 in
/-- The challenge stage up to the tail, with the refill. -/
theorem pretail_refill65 (H : List Nat → List Nat) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3)
    (X : Pre65 E H impl helper hash fw T callee) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (n : Nat) (c : Nat → Nat) (hno : (accepted 49 207 ((H ct).drop 8)).length ≠ 49)
    (hc : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8 ++ blocks P n (absorb P ct)) = some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 13632 48 = ct) (h48 : wordAt mem 13600 = 48) (hfa : 17696 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨22241, 13600 :: fw :: sigoff :: helper :: R, mem, rds⟩, m), buf)
      ((.run ⟨13182, R, MC, 2048⟩, m'), buf') ∧ AtTail65 E helper sigoff T c mem MC := by
  have hraw := X.raw
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (readMem mem (13600 + 32) 48) = some (H ct) := by
    rw [show 13600 + 32 = 13632 from rfl, hct]
    exact X.shake _ hctl
  -- before the refill
  obtain ⟨MA, mA, RA, hbA, hfA⟩ := Rec.stage_pre E T X.stage (X.host.jd 22409 (by decide)) Y.cdz 13600 fw sigoff helper
    R mem rds m (by decide) (by decide) hmem (H ct) hcall (X.shakeLen _) (X.shakeBytes _) hno
  obtain ⟨bufA, RA4⟩ := reach4_of_reach3 E _ _ buf RA (by intro e; cases e)
  -- the refill
  have e48 : wordAt MA 13600 = 48 := by
    rw [← h48]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (13600 + 32) 48 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  obtain ⟨MB, rdsB, bufB, RB, hbB, hpoly, hfB⟩ := rf_run E impl helper hash fw X.host P helper Y.perm Y.lanes Y.cdz 128
    fw 13600 0x800 sigoff (wordAt mem 64) R MA 136 bufA hbA (by decide) efp (by omega) hfb e48 (H ct)
    (by rw [ect]; exact X.shake _ hctl) (X.shakeLen _) (X.shakeBytes _) n c (by rw [ect]; exact hc)
  obtain ⟨mB, RB4⟩ := RB mA
  -- the calldata of the kernel: the selector word and the polynomial
  generalize hK : readMem (mstore MB (13600 + 2016) Rec.SEL) (13600 + 2016) 2080 = K
  have hKl : K.length = 2080 := by rw [← hK, rm_length]
  have hKb : ∀ v ∈ K, v < 256 := by rw [← hK]; exact Rec.rm_lt _ _ _ (Rec.mstore_lt _ _ _ hbB)
  have kb : ∀ x, x < 2080 → ((callee K).toEnv.cd x).toNat = mstore MB (13600 + 2016) Rec.SEL (13600 + 2016 + x) := by
    intro x hx
    rw [X.self.cd K, Rec.cdOfL_toNat _ hKb, ← hK, rm_getD _ _ _ _ hx]
  have hsel : Dec.selector (callee K).toEnv.cd = 0xface6501 := by
    have e : cdword (callee K).toEnv.cd 0 = Rec.SEL := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) 0 = Rec.SEL
      apply Rec.wordAt_bytes _ _ _ (by decide)
      intro j hj
      show ((callee K).toEnv.cd (0 + j)).toNat = _
      rw [Nat.zero_add, kb j (by omega), Rec.mstore_in _ _ _ _ hj]
    show wshr 224 (cdword (callee K).toEnv.cd 0) = _
    rw [e]
    decide +kernel
  have hrawcd : ∀ n', n' < 64 → cdword (callee K).toEnv.cd (32 * (n' + 1)) =
      pk (c (4 * n')) (c (4 * n' + 1)) (c (4 * n' + 2)) (c (4 * n' + 3)) := by
    intro n' hn'
    have e : cdword (callee K).toEnv.cd (32 * (n' + 1)) = wordN 32 MB (13600 + 2048 + 32 * n') := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) (32 * (n' + 1)) = _
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      show ((callee K).toEnv.cd (32 * (n' + 1) + i)).toNat = MB (13600 + 2048 + 32 * n' + i)
      rw [kb _ (by omega), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
        show 13600 + 2016 + (32 * (n' + 1) + i) = 13600 + 2048 + 32 * n' + i by omega]
    have l : ∀ t, t < 4 → wordN 8 MB (13600 + 2048 + 32 * n' + 8 * t) = c (4 * n' + (3 - t)) := by
      intro t ht
      have := hpoly (4 * n' + t) (by omega)
      rw [show 13600 + 2048 + 8 * (4 * n' + t) = 13600 + 2048 + 32 * n' + 8 * t by omega] at this
      rw [this]
      show c (lane (4 * n' + t)) = _
      rw [lane_quad _ (by omega), show (4 * n' + t) / 4 = n' by omega, show (4 * n' + t) % 4 = t by omega]
    have l0 : wordN 8 MB (13600 + 2048 + 32 * n') = c (4 * n' + 3) := l 0 (by decide)
    have l1 : wordN 8 MB (13600 + 2048 + 32 * n' + 8 * 1) = c (4 * n' + 2) := l 1 (by decide)
    have l2 : wordN 8 MB (13600 + 2048 + 32 * n' + 8 * 2) = c (4 * n' + 1) := l 2 (by decide)
    have l3 : wordN 8 MB (13600 + 2048 + 32 * n' + 8 * 3) = c (4 * n') := l 3 (by decide)
    rw [e, show (32 : Nat) = 8 + (8 + (8 + 8)) from rfl, wordN_add, wordN_add, wordN_add, l0,
      show 13600 + 2048 + 32 * n' + 8 = 13600 + 2048 + 32 * n' + 8 * 1 from rfl, l1,
      show 13600 + 2048 + 32 * n' + 8 * 1 + 8 = 13600 + 2048 + 32 * n' + 8 * 2 from rfl, l2,
      show 13600 + 2048 + 32 * n' + 8 * 2 + 8 = 13600 + 2048 + 32 * n' + 8 * 3 from rfl, l3]
    unfold pk
    omega
  obtain ⟨Bk, mk, hBk, hok⟩ := Dec.dfq65x2_raw (callee K) (X.self.code K).disp (hraw K) hsel
    (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide)
    c (fun k _ => sample_lt _ _ c hc k) hrawcd (fun _ => 0) 0
  obtain ⟨hcall2, hb2⟩ := X.self.ret K Bk mk hBk
  -- the call and the stores of the tail
  obtain ⟨MC, mC, RC, hbC, e44, e76, e08, e40, hblkC, hfC⟩ := Rec.stage_post E T X.tLt X.stage 13600 fw sigoff helper R
    MB rdsB mB (by decide) (by decide) h3 X.host.helperLt hbB Bk (by rw [hK]; exact hcall2) hok.1 hb2
  obtain ⟨bufC, RC4⟩ := reach4_of_reach3 E _ _ bufB RC (by intro e; cases e)
  have eB : readMem MC 13600 2048 = Bk := rm_of_getD _ _ _ _ hok.1 hblkC
  refine ⟨MC, mC, bufC, reach4_trans RA4 (reach4_trans RB4 RC4), hbC, e44, e76, e08, e40, by rw [eB]; exact hok, ?_⟩
  intro a a1 a2
  rw [hfC a (Or.inr a1) (by omega), hfB a (by omega) (by omega) (by omega), hfA a (by omega)]

/-- The challenge stage up to the tail, when the first block supplies the draws. -/
theorem pretail_rec65 (H : List Nat → List Nat) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3)
    (X : Pre65 E H impl helper hash fw T callee) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (c : Nat → Nat) (hc : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8) = some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 13632 48 = ct) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨22241, 13600 :: fw :: sigoff :: helper :: R, mem, rds⟩, m), buf)
      ((.run ⟨13182, R, MC, 2048⟩, m'), buf') ∧ AtTail65 E helper sigoff T c mem MC := by
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  obtain ⟨M, m1, RR, hMb, e44, e76, e08, e40, hblk, hfr⟩ := Rec.stage_challenge E T X.tLt X.stage 13600 fw sigoff helper R mem rds m
    (by omega) (by omega) h3 X.host.helperLt hmem (H ct) (by rw [show 13600 + 32 = 13632 from rfl, hct]; exact X.shake _ hctl)
    (X.shakeLen _) (X.shakeBytes _) c hc callee
    (fun K => ⟨X.self.cd K, X.self.size K, (X.self.code K).disp, (X.self.code K).draw⟩) X.self.ret
  obtain ⟨b1, R4⟩ := reach4_of_reach3 E _ _ buf RR (by intro e; cases e)
  exact ⟨M, m1, b1, R4, hMb, e44, e76, e08, e40, hblk, fun a a1 a2 => hfr a (Or.inr a1) (by omega)⟩

/-- The challenge stage up to the tail, for the tape of n more blocks. -/
theorem pretail65 (H : List Nat → List Nat) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3)
    (X : Pre65 E H impl helper hash fw T callee) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat) (h3 : sigoff < 2^64) (ct : List Nat) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l65 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) = some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 13632 48 = ct) (h48 : wordAt mem 13600 = 48) (hfa : 17696 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨22241, 13600 :: fw :: sigoff :: helper :: R, mem, rds⟩, m), buf)
      ((.run ⟨13182, R, MC, 2048⟩, m'), buf') ∧ AtTail65 E helper sigoff T c mem MC := by
  have e1 : sgnOf (tapeN H P n ct) = sgnOf (H ct) :=
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) :=
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  rw [e1, e2] at hc
  by_cases hno : (accepted 49 207 ((H ct).drop 8)).length = 49
  · exact pretail_rec65 H E impl helper hash fw T callee X sigoff h3 ct c
      (sample_first _ _ _ (fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)) c hno hc) R mem rds buf hmem hct m
  · exact pretail_refill65 H E impl helper hash fw T callee X P Y sigoff h3 ct n c hno hc R mem rds buf hmem hct h48 hfa hfb m

/-- When the sampler of the base model fails on the tape `tapeN H P n ct` for every n, the challenge
    stage at 22241 does not end, with the memory that the earlier stages leave. -/
theorem stage_div65w (H : List Nat → List Nat) (E : Env3)
    (impl helper hash fw T : Nat)
    (hHost : HostCode E impl helper hash fw) (hStage : RecCode E T) (hH : ∀ I, I.length = 48 → E.toEnv.call helper I = some (H I))
    (hHl : ∀ I, (H I).length = 136) (hHb : ∀ I, ∀ v ∈ H I, v < 256) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat) (ct : List Nat)
    (hnv : ∀ n c, sampleNoble .l65 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) ≠ some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ a, mem a < 256) (hct : readMem mem 13632 48 = ct) (h48 : wordAt mem 13600 = 48)
    (hfa : 17696 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) :
    NoHalt E ⟨22241, 13600 :: fw :: sigoff :: helper :: R, mem, rds⟩ buf := by
  intro m r m' b' hr hreach
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (readMem mem (13600 + 32) 48) = some (H ct) := by
    rw [show 13600 + 32 = 13632 from rfl, hct]
    exact hH _ hctl
  have e1 : ∀ n, sgnOf (tapeN H P n ct) = sgnOf (H ct) := fun n =>
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [hHl]; omega))
  have e2 : ∀ n, (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) := fun n =>
    List.drop_append_of_le_length (by rw [hHl]; decide)
  -- the first block does not supply the draws
  have hno : (accepted 49 207 ((H ct).drop 8)).length ≠ 49 := by
    intro hno
    have hx : ∀ v ∈ (H ct).drop 8, v < 256 := fun v hv => hHb ct v (List.mem_of_mem_drop hv)
    obtain ⟨rr, hrr⟩ := noble_some ((H ct).drop 8) 49 207 (sgnOf (H ct)) Ball.zero hno
    have h1 : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8) = some fun k => Ball.repr (rr.2.1 k) := by
      unfold sampleNoble Ball.runN
      rw [Rec.map_mod _ hx]
      show (noble 49 207 (sgnOf (H ct)) Ball.zero ((H ct).drop 8)).map _ = _
      rw [hrr]
      rfl
    apply hnv 0 _
    rw [e1 0, tapeN_zero]
    exact h1
  -- to the refill
  obtain ⟨MA, mA, RA, hbA, hfA⟩ := Rec.stage_pre E T hStage (hHost.jd 22409 (by decide)) Y.cdz 13600 fw sigoff helper
    R mem rds m (by decide) (by decide) hmem (H ct) hcall (hHl _) (hHb _) hno
  obtain ⟨bufA, RA4⟩ := reach4_of_reach3 E _ _ buf RA (by intro e; cases e)
  have e48 : wordAt MA 13600 = 48 := by
    rw [← h48]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (13600 + 32) 48 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have D := rf_run_div E impl helper hash fw hHost P helper Y.perm Y.lanes Y.cdz 128 fw 13600 0x800 sigoff
    (wordAt mem 64) R MA 136 bufA hbA (by decide) efp (by omega) hfb e48 (H ct)
    (by rw [ect]; exact hH _ hctl) (hHl _) (hHb _)
    (fun k c hc => by
      apply hnv k c
      rw [e1 k, e2 k]
      rw [ect] at hc
      exact hc)
  exact D mA r m' b' hr (reach4_det E _ _ r m' b' RA4 hreach hr)

end MLDSA.KS.Host
