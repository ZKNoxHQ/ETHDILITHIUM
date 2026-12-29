/- SPDX-License-Identifier: MIT
   Derived from MLDSA/KS/HostG3/StageF.lean, Tail.lean and L4c/G3Loop.lean.
   The challenge stage of DFQ65G3 up to the tail, when the kernels are those of DFQ65G3H and the contract is only known
   to hash MARK and 48 bytes (c̃) and to permute. The proofs are those of MLDSA/KS/HostG3 and L4c. -/
import H4.K65G3Fwd
import L4c.G3Loop

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (B1 B2 b1_ok b2_ok segR byteR record_ok RecOK SEL M3a M4a M3b
  M4b M8 C0 C1 C2 C3 wadd_small mstore_lt mstore_in wordAt_mstore wordAt_congr
  wordAt_bytes bt_wordAt rm_lt cdOfL_toNat getD_drop lst lst_congr lst_of_list st3_call st3_rdsize
  wm_lt lst_length accepted_zeros ZInv zinv_step zinv_init split24 flg_zero linv_len accepted_take pend accepted_zero sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.Ball (lane)

open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (RecCode sgnOf)
open MLDSA.Ball (Signed Packed Result noble insertN insertE insert_eq lane)

/-- What holds at 52846, before the tail: the memory `MC` of the frame that has drawn the challenge c. -/
structure AtTail65G (E : Env3) (helper sigoff : Nat) (c : Nat → Nat) (mem MC : Nat → Nat) : Prop where
  lt : ∀ a, MC a < 256
  term : wordAt MC 2144 = helper
  helper : wordAt MC 2176 = helper
  ct : wordAt MC 2208 = cdword E.toEnv.cd sigoff
  ct2 : wordAt MC 2240 = cdword E.toEnv.cd (sigoff + 16)
  block : BlockOK c (readMem MC 13536 2048)
  frame : ∀ a, 2272 ≤ a → a < 13536 ∨ 17632 ≤ a ∧ a < wordAt mem 64 → MC a = mem a

/-- The code before the tail, with the calls that it makes to the contract itself: the sponge on c̃, and the kernel. -/
structure Pre65G (E : Env3) (H : List Nat → List Nat) (impl helper : Nat) (callee : List Nat → Env3) : Prop where
  host : HostCodeT E impl helper
  jt : E.toEnv.jd 52846 = true
  self : SelfCallH65 E helper callee
  shake : ∀ J, J.length = 48 → E.toEnv.call helper (wordBytes markG ++ J) = some (H J)
  shakeLen : ∀ I, (H I).length = 136
  shakeBytes : ∀ I, ∀ v ∈ H I, v < 256

set_option maxHeartbeats 1600000 in
/-- The stage of DFQ65G3 and the call of the forward kernel on the draw record (`Rec.stage_challenge`). -/
theorem stage_challengeH65 (E : Env3) (impl helper : Nat) (C : HostCodeT E impl helper) (hjt : E.toEnv.jd 52846 = true)
    (slot sigoff : Nat) (R : List Nat) (mem : Nat → Nat) (rds m : Nat) (h1 : 2272 ≤ slot) (h2 : slot < 2^64)
    (h3 : sigoff < 2^64) (hh : helper < 2^256) (hmem : ∀ a, mem a < 256) (out : List Nat)
    (hcall : E.toEnv.call helper (readMem (mstore mem slot markG) slot 80) = some out) (hlen : out.length = 136)
    (hbytes : ∀ v ∈ out, v < 256) (c : Nat → Nat) (hc : sampleNoble .l65 (sgnOf out) (out.drop 8) = some c)
    (callee : List Nat → Env3)
    (hcal : ∀ K, (callee K).toEnv.cd = cdOfL K ∧ (callee K).cdsize = K.length ∧ H4.G65.DispH65 (callee K) ∧
      Deep.G3Code (callee K) 40253)
    (hself : ∀ K B m', Reach3 (callee K) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') →
      E.toEnv.call helper K = some B ∧ ∀ v ∈ B, v < 256) :
    ∃ M m', Reach3 E (.run ⟨61846, slot :: sigoff :: helper :: R, mem, rds⟩, m)
        (.run ⟨52846, R, M, 2048⟩, m') ∧
      (∀ a, M a < 256) ∧ wordAt M 2144 = helper ∧ wordAt M 2176 = helper ∧
      wordAt M 2208 = cdword E.toEnv.cd sigoff ∧ wordAt M 2240 = cdword E.toEnv.cd (sigoff + 16) ∧
      BlockOK c (readMem M slot 2048) ∧
      ∀ a, (a < 2144 ∨ 2272 ≤ a) → (a < slot ∨ slot + 2176 ≤ a) → M a = mem a := by
  have hd : ∀ v ∈ out.drop 8, v < 256 := fun v hv => hbytes v (List.mem_of_mem_drop hv)
  have hm := Rec.map_mod (out.drop 8) hd
  have hno : (accepted 49 207 (out.drop 8)).length = 49 := by
    unfold sampleNoble Ball.runN at hc
    rw [hm] at hc
    cases hn : Ball.noble Level.l65.tau (256 - Level.l65.tau) (sgnOf out) Ball.zero (out.drop 8) with
    | none => rw [hn] at hc; simp at hc
    | some r => exact Rec.noble_len _ _ _ _ _ r hn
  obtain ⟨K, ⟨hKl, _, hsel, hrec⟩, hrest⟩ := stage_runG3 E impl helper C hjt slot sigoff R mem rds m h1 h2 h3 hh hmem
    out hcall hlen hbytes hno
  obtain ⟨hcd, hsz, D, DC⟩ := hcal K
  obtain ⟨B, m', hB, hok⟩ := H4.G65.dfq65g3h_draw (callee K) D DC (by rw [hcd]; exact hsel) (by rw [hsz]; exact hKl)
    (fun i => (accepted 49 207 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2)
    (fun i hi => by rw [hcd]; exact hrec i hi) (fun _ => 0) 0 (fun _ _ _ => rfl)
  obtain ⟨hcB, hbB⟩ := hself K B m' hB
  obtain ⟨M, m'', RR, hMb, w1, w2, w3, w4, hblock, hframe⟩ := hrest B hcB hok.1 hbB
  have eB : readMem M slot 2048 = B := by
    apply List.ext_getElem?
    intro j
    by_cases hj : j < 2048
    · have a := rm_getD M slot 2048 j hj
      rw [hblock j hj, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD] at a
      have l1 : j < (readMem M slot 2048).length := by rw [rm_length]; exact hj
      have l2 : j < B.length := by rw [hok.1]; exact hj
      rw [List.getElem?_eq_getElem l1, List.getElem?_eq_getElem l2] at a ⊢
      exact congrArg some a
    · rw [List.getElem?_eq_none (by rw [rm_length]; omega), List.getElem?_eq_none (by rw [hok.1]; omega)]
  have eC : Dec.drawC (fun i => (accepted 49 207 (out.drop 8)).getD i 0) (fun i => sgnOf out / 2^i % 2) = c := by
    funext k
    have := Dec.draw_sample (sgnOf out) (out.drop 8) c hc k
    rw [hm] at this
    exact this
  refine ⟨M, m'', RR, hMb, w1, w2, w3, w4, ?_, hframe⟩
  rw [eB, ← eC]
  exact hok

set_option maxHeartbeats 1000000 in
/-- The challenge stage up to the tail, with the refill. -/
theorem pretail_refill65G (H : List Nat → List Nat) (E : Env3) (impl helper : Nat) (callee : List Nat → Env3)
    (X : Pre65G E H impl helper callee) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (n : Nat) (c : Nat → Nat) (hno : (accepted 49 207 ((H ct).drop 8)).length ≠ 49)
    (hc : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8 ++ blocks P n (absorb P ct)) = some c) (x5 : Nat)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 13568 48 = ct) (h48 : wordAt mem 13536 = 48) (hfp : 17632 ≤ wordAt mem 64) (hfp' : wordAt mem 64 < 2^32) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨61846, 13536 :: sigoff :: helper :: x5 :: R, mem, rds⟩, m), buf)
      ((.run ⟨52846, x5 :: R, MC, 2048⟩, m'), buf') ∧ AtTail65G E helper sigoff c mem MC := by
  have hraw : ∀ K, Deep.G3Code (callee K) 40253 := fun K => (X.self.code K).code
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (readMem (mstore mem 13536 markG) 13536 80) = some (H ct) := by
    rw [show (80 : Nat) = 32 + 48 from rfl, rm_mark3, hct]
    exact X.shake _ hctl
  -- before the refill
  obtain ⟨MA, mA, RA, hbA, hfA⟩ := stage_preG3 E impl helper X.host Y.cdz 13536 sigoff (x5 :: R) mem rds m
    (by decide) (by decide) hmem h48 (H ct) hcall (X.shakeLen _) (X.shakeBytes _) hno
  obtain ⟨bufA, RA4⟩ := reach4_of_reach3 E _ _ buf RA (by intro e; cases e)
  -- the refill
  have e48 : wordAt MA 13536 = 48 := by
    rw [← h48]
    exact wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (13536 + 32) 48 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  obtain ⟨MB, rdsB, bufB, RB, hbB, hpoly, hfB⟩ := rf_runG3 E impl helper X.host P helper Y.perm Y.lanes Y.cdz 128
    13536 0x800 sigoff x5 (wordAt mem 64) R MA 136 bufA hbA (by decide) efp (by omega) (by omega) e48 (H ct)
    (by rw [ect]; exact X.shake _ hctl) (X.shakeLen _) (X.shakeBytes _) n c (by rw [ect]; exact hc)
  obtain ⟨mB, RB4⟩ := RB mA
  -- the calldata of the kernel: the selector word and the polynomial
  generalize hK : readMem (mstore MB (13536 + 2016) SEL) (13536 + 2016) 2080 = K
  have hKl : K.length = 2080 := by rw [← hK, rm_length]
  have hKb : ∀ v ∈ K, v < 256 := by rw [← hK]; exact rm_lt _ _ _ (mstore_lt _ _ _ hbB)
  have kb : ∀ x, x < 2080 → ((callee K).toEnv.cd x).toNat = mstore MB (13536 + 2016) SEL (13536 + 2016 + x) := by
    intro x hx
    rw [X.self.cd K, cdOfL_toNat _ hKb, ← hK, rm_getD _ _ _ _ hx]
  have hsel : Dec.selector (callee K).toEnv.cd = 0xface6501 := by
    have e : cdword (callee K).toEnv.cd 0 = SEL := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) 0 = SEL
      apply wordAt_bytes _ _ _ (by decide)
      intro j hj
      show ((callee K).toEnv.cd (0 + j)).toNat = _
      rw [Nat.zero_add, kb j (by omega), mstore_in _ _ _ _ hj]
    show wshr 224 (cdword (callee K).toEnv.cd 0) = _
    rw [e]
    decide +kernel
  have hrawcd : ∀ n', n' < 64 → cdword (callee K).toEnv.cd (32 * (n' + 1)) =
      pk (c (4 * n')) (c (4 * n' + 1)) (c (4 * n' + 2)) (c (4 * n' + 3)) := by
    intro n' hn'
    have e : cdword (callee K).toEnv.cd (32 * (n' + 1)) = wordN 32 MB (13536 + 2048 + 32 * n') := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) (32 * (n' + 1)) = _
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      show ((callee K).toEnv.cd (32 * (n' + 1) + i)).toNat = MB (13536 + 2048 + 32 * n' + i)
      rw [kb _ (by omega), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
        show 13536 + 2016 + (32 * (n' + 1) + i) = 13536 + 2048 + 32 * n' + i by omega]
    have l : ∀ t, t < 4 → wordN 8 MB (13536 + 2048 + 32 * n' + 8 * t) = c (4 * n' + (3 - t)) := by
      intro t ht
      have := hpoly (4 * n' + t) (by omega)
      rw [show 13536 + 2048 + 8 * (4 * n' + t) = 13536 + 2048 + 32 * n' + 8 * t by omega] at this
      rw [this]
      show c (lane (4 * n' + t)) = _
      rw [lane_quad _ (by omega), show (4 * n' + t) / 4 = n' by omega, show (4 * n' + t) % 4 = t by omega]
    have l0 : wordN 8 MB (13536 + 2048 + 32 * n') = c (4 * n' + 3) := l 0 (by decide)
    have l1 : wordN 8 MB (13536 + 2048 + 32 * n' + 8 * 1) = c (4 * n' + 2) := l 1 (by decide)
    have l2 : wordN 8 MB (13536 + 2048 + 32 * n' + 8 * 2) = c (4 * n' + 1) := l 2 (by decide)
    have l3 : wordN 8 MB (13536 + 2048 + 32 * n' + 8 * 3) = c (4 * n') := l 3 (by decide)
    rw [e, show (32 : Nat) = 8 + (8 + (8 + 8)) from rfl, wordN_add, wordN_add, wordN_add, l0,
      show 13536 + 2048 + 32 * n' + 8 = 13536 + 2048 + 32 * n' + 8 * 1 from rfl, l1,
      show 13536 + 2048 + 32 * n' + 8 * 1 + 8 = 13536 + 2048 + 32 * n' + 8 * 2 from rfl, l2,
      show 13536 + 2048 + 32 * n' + 8 * 2 + 8 = 13536 + 2048 + 32 * n' + 8 * 3 from rfl, l3]
    unfold pk
    omega
  obtain ⟨Bk, mk, hBk, hok⟩ := H4.G65.dfq65g3h_raw (callee K) (X.self.code K).disp (hraw K) hsel
    (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide)
    c (fun k _ => sample_lt _ _ c hc k) hrawcd (fun _ => 0) 0
  obtain ⟨hcall2, hb2⟩ := X.self.ret K Bk mk hBk
  -- the call and the stores of the tail
  obtain ⟨MC, mC, RC, hbC, e44, e76, e08, e40, hblkC, hfC⟩ := stage_postG3 E impl helper X.host X.jt 13536 sigoff
    (x5 :: R) MB rdsB mB (by decide) (by decide) h3 X.host.helperLt hbB Bk (by rw [hK]; exact hcall2) hok.1 hb2
  obtain ⟨bufC, RC4⟩ := reach4_of_reach3 E _ _ bufB RC (by intro e; cases e)
  have eB : readMem MC 13536 2048 = Bk := rm_of_getD _ _ _ _ hok.1 hblkC
  refine ⟨MC, mC, bufC, reach4_trans RA4 (reach4_trans RB4 RC4), hbC, e44, e76, e08, e40, by rw [eB]; exact hok, ?_⟩
  intro a a1 a2
  rw [hfC a (Or.inr a1) (by omega), hfB a (by omega) (by omega) (by omega), hfA a (by omega)]

/-- The challenge stage up to the tail, when the first block supplies the draws. -/
theorem pretail_rec65G (H : List Nat → List Nat) (E : Env3) (impl helper : Nat) (callee : List Nat → Env3)
    (X : Pre65G E H impl helper callee) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (c : Nat → Nat) (hc : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8) = some c) (x5 : Nat)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 13568 48 = ct) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨61846, 13536 :: sigoff :: helper :: x5 :: R, mem, rds⟩, m), buf)
      ((.run ⟨52846, x5 :: R, MC, 2048⟩, m'), buf') ∧ AtTail65G E helper sigoff c mem MC := by
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  obtain ⟨M, m1, RR, hMb, e44, e76, e08, e40, hblk, hfr⟩ := stage_challengeH65 E impl helper X.host X.jt 13536 sigoff (x5 :: R) mem rds m
    (by decide) (by decide) h3 X.host.helperLt hmem (H ct)
    (by rw [show (80 : Nat) = 32 + 48 from rfl, rm_mark3, hct]; exact X.shake _ hctl)
    (X.shakeLen _) (X.shakeBytes _) c hc callee
    (fun K => ⟨X.self.cd K, X.self.size K, (X.self.code K).disp, (X.self.code K).code⟩) X.self.ret
  obtain ⟨b1, R4⟩ := reach4_of_reach3 E _ _ buf RR (by intro e; cases e)
  exact ⟨M, m1, b1, R4, hMb, e44, e76, e08, e40, hblk, fun a a1 a2 => hfr a (Or.inr a1) (by omega)⟩

/-- The challenge stage up to the tail, for the tape of n more blocks. -/
theorem pretail65G (H : List Nat → List Nat) (E : Env3) (impl helper : Nat) (callee : List Nat → Env3)
    (X : Pre65G E H impl helper callee) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat) (h3 : sigoff < 2^64) (ct : List Nat) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l65 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) = some c) (x5 : Nat)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 13568 48 = ct) (h48 : wordAt mem 13536 = 48) (hfp : 17632 ≤ wordAt mem 64) (hfp' : wordAt mem 64 < 2^32) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨61846, 13536 :: sigoff :: helper :: x5 :: R, mem, rds⟩, m), buf)
      ((.run ⟨52846, x5 :: R, MC, 2048⟩, m'), buf') ∧ AtTail65G E helper sigoff c mem MC := by
  have e1 : sgnOf (tapeN H P n ct) = sgnOf (H ct) :=
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) :=
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  rw [e1, e2] at hc
  by_cases hno : (accepted 49 207 ((H ct).drop 8)).length = 49
  · exact pretail_rec65G H E impl helper callee X sigoff h3 ct c
      (sample_first _ _ _ (fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)) c hno hc) x5 R mem rds buf hmem hct m
  · exact pretail_refill65G H E impl helper callee X P Y sigoff h3 ct n c hno hc x5 R mem rds buf hmem hct h48 hfp hfp' m

/-- When the sampler of the base model fails on the tape `tapeN H P n ct` for every n, the challenge
    stage at 61846 does not end, with the memory that the earlier stages leave. -/
theorem stage_div65G (H : List Nat → List Nat) (E : Env3) (impl helper : Nat) (callee : List Nat → Env3)
    (X : Pre65G E H impl helper callee) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat) (ct : List Nat)
    (hnv : ∀ n c, sampleNoble .l65 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) ≠ some c) (x5 : Nat)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 13568 48 = ct) (h48 : wordAt mem 13536 = 48) (hfa : 17632 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) :
    NoHalt E ⟨61846, 13536 :: sigoff :: helper :: x5 :: R, mem, rds⟩ buf := by
  intro m r m' b' hr hreach
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (readMem (mstore mem 13536 markG) 13536 80) = some (H ct) := by
    rw [show (80 : Nat) = 32 + 48 from rfl, rm_mark3, hct]
    exact X.shake _ hctl
  have e1 : ∀ n, sgnOf (tapeN H P n ct) = sgnOf (H ct) := fun n =>
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : ∀ n, (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) := fun n =>
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  -- the first block does not supply the draws
  have hno : (accepted 49 207 ((H ct).drop 8)).length ≠ 49 := by
    intro hno
    have hx : ∀ v ∈ (H ct).drop 8, v < 256 := fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)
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
  obtain ⟨MA, mA, RA, hbA, hfA⟩ := stage_preG3 E impl helper X.host Y.cdz 13536 sigoff (x5 :: R) mem rds m
    (by decide) (by decide) hmem h48 (H ct) hcall (X.shakeLen _) (X.shakeBytes _) hno
  obtain ⟨bufA, RA4⟩ := reach4_of_reach3 E _ _ buf RA (by intro e; cases e)
  have e48 : wordAt MA 13536 = 48 := by
    rw [← h48]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (13536 + 32) 48 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have D := rf_run_divG3 E impl helper X.host P helper Y.perm Y.lanes Y.cdz 128 13536 0x800 sigoff x5
    (wordAt mem 64) R MA 136 bufA hbA (by decide) efp (by omega) hfb e48 (H ct)
    (by rw [ect]; exact X.shake _ hctl) (X.shakeLen _) (X.shakeBytes _)
    (fun k c hc => by
      apply hnv k c
      rw [e1 k, e2 k]
      rw [ect] at hc
      exact hc)
  exact D mA r m' b' hr (reach4_det E _ _ r m' b' RA4 hreach hr)


end MLDSA.KS.Host
