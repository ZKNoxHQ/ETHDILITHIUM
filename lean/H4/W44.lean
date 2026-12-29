/- SPDX-License-Identifier: MIT
   Derived from L5f/Challenge44.lean and L5h/Refill44.lean.
   The challenge stage and the tail of DFQ44X2, when the helper is only known to hash the inputs that this
   code gives it: 32 bytes (c̃) and 832 bytes (mu and w1). The proofs are those of L5f and L5h. -/
import L5h.Refill44

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv (pk)
open MLDSA.Ball (lane noble)
open MLDSA.KS.Host (PermEnv PolyAt tapeN blocks absorb tapeN_lt blocks_lt sgn8_congr getD_append_l noble_append
  noble_some lane_quad rm_of_getD)
open MLDSA.KS.R44 (RecCode44 stage_challenge44 stage_pre44 stage_post44)

/-- What holds at 13267, before the tail: the memory `MC` of the frame that has drawn the challenge c. -/
structure AtTail44 (E : Env3) (helper sigoff T : Nat) (c : Nat → Nat) (mem MC : Nat → Nat) : Prop where
  lt : ∀ a, MC a < 256
  term : wordAt MC 2144 = T
  helper : wordAt MC 2176 = helper
  ct : wordAt MC 2208 = cdword E.toEnv.cd sigoff
  block : BlockOK c (readMem MC 11520 2048)
  frame : ∀ a, 2240 ≤ a → a < 11520 ∨ 15616 ≤ a ∧ a < wordAt mem 64 → MC a = mem a

/-- The code before the tail, with the calls that it makes: the helper on c̃, and the kernel. -/
structure Pre44 (E : Env3) (H : List Nat → List Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) : Prop where
  host : HostCode E impl helper hash fw
  stage : RecCode44 E T
  tLt : T < 2^256
  self : SelfCall44 E fw callee
  shake : ∀ I, I.length = 32 → E.toEnv.call helper I = some (H I)
  shakeLen : ∀ I, (H I).length = 136
  shakeBytes : ∀ I, ∀ v ∈ H I, v < 256

set_option maxHeartbeats 1000000 in
/-- The challenge stage up to the tail, with the refill. -/
theorem pretail_refill44 (H : List Nat → List Nat) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3)
    (X : Pre44 E H impl helper hash fw T callee) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat)
    (ct : List Nat) (n : Nat) (c : Nat → Nat) (hno : (accepted 39 217 ((H ct).drop 8)).length ≠ 39)
    (hc : sampleNoble .l44 (sgnOf (H ct)) ((H ct).drop 8 ++ blocks P n (absorb P ct)) = some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 11552 32 = ct) (h32 : wordAt mem 11520 = 32) (hfa : 15616 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨22040, 11520 :: fw :: helper :: sigoff :: R, mem, rds⟩, m), buf)
      ((.run ⟨13267, R, MC, 2048⟩, m'), buf') ∧ AtTail44 E helper sigoff T c mem MC := by
  have hctl : ct.length = 32 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (readMem mem (11520 + 32) 32) = some (H ct) := by
    rw [show 11520 + 32 = 11552 from rfl, hct]
    exact X.shake _ hctl
  -- before the refill
  obtain ⟨MA, mA, RA, hbA, hfA⟩ := stage_pre44 E T X.stage (X.host.jd 22197 (by decide)) Y.cdz 11520 fw helper sigoff
    R mem rds m (by decide) (by decide) hmem (H ct) hcall (X.shakeLen _) (X.shakeBytes _) hno
  obtain ⟨bufA, RA4⟩ := reach4_of_reach3 E _ _ buf RA (by intro e; cases e)
  -- the refill
  have e32 : wordAt MA 11520 = 32 := by
    rw [← h32]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (11520 + 32) 32 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  obtain ⟨MB, rdsB, bufB, RB, hbB, hpoly, hfB⟩ := rf_run44 E impl helper hash fw X.host P helper Y.perm Y.lanes Y.cdz
    128 fw 11520 0x800 sigoff (wordAt mem 64) R MA 136 bufA hbA (by decide) efp (by omega) hfb e32 (H ct)
    (by rw [ect]; exact X.shake _ hctl) (X.shakeLen _) (X.shakeBytes _) n c (by rw [ect]; exact hc)
  obtain ⟨mB, RB4⟩ := RB mA
  -- the calldata of the kernel: the selector word and the polynomial
  generalize hK : readMem (mstore MB (11520 + 2016) Rec.SEL) (11520 + 2016) 2080 = K
  have hKl : K.length = 2080 := by rw [← hK, rm_length]
  have hKb : ∀ v ∈ K, v < 256 := by rw [← hK]; exact Rec.rm_lt _ _ _ (Rec.mstore_lt _ _ _ hbB)
  have kb : ∀ x, x < 2080 → ((callee K).toEnv.cd x).toNat = mstore MB (11520 + 2016) Rec.SEL (11520 + 2016 + x) := by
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
    have e : cdword (callee K).toEnv.cd (32 * (n' + 1)) = wordN 32 MB (11520 + 2048 + 32 * n') := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) (32 * (n' + 1)) = _
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      show ((callee K).toEnv.cd (32 * (n' + 1) + i)).toNat = MB (11520 + 2048 + 32 * n' + i)
      rw [kb _ (by omega), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
        show 11520 + 2016 + (32 * (n' + 1) + i) = 11520 + 2048 + 32 * n' + i by omega]
    have l : ∀ t, t < 4 → wordN 8 MB (11520 + 2048 + 32 * n' + 8 * t) = c (4 * n' + (3 - t)) := by
      intro t ht
      have := hpoly (4 * n' + t) (by omega)
      rw [show 11520 + 2048 + 8 * (4 * n' + t) = 11520 + 2048 + 32 * n' + 8 * t by omega] at this
      rw [this]
      show c (lane (4 * n' + t)) = _
      rw [lane_quad _ (by omega), show (4 * n' + t) / 4 = n' by omega, show (4 * n' + t) % 4 = t by omega]
    have l0 : wordN 8 MB (11520 + 2048 + 32 * n') = c (4 * n' + 3) := l 0 (by decide)
    have l1 : wordN 8 MB (11520 + 2048 + 32 * n' + 8 * 1) = c (4 * n' + 2) := l 1 (by decide)
    have l2 : wordN 8 MB (11520 + 2048 + 32 * n' + 8 * 2) = c (4 * n' + 1) := l 2 (by decide)
    have l3 : wordN 8 MB (11520 + 2048 + 32 * n' + 8 * 3) = c (4 * n') := l 3 (by decide)
    rw [e, show (32 : Nat) = 8 + (8 + (8 + 8)) from rfl, wordN_add, wordN_add, wordN_add, l0,
      show 11520 + 2048 + 32 * n' + 8 = 11520 + 2048 + 32 * n' + 8 * 1 from rfl, l1,
      show 11520 + 2048 + 32 * n' + 8 * 1 + 8 = 11520 + 2048 + 32 * n' + 8 * 2 from rfl, l2,
      show 11520 + 2048 + 32 * n' + 8 * 2 + 8 = 11520 + 2048 + 32 * n' + 8 * 3 from rfl, l3]
    unfold pk
    omega
  have KC := X.self.code K
  obtain ⟨Bk, mk, hBk, hok⟩ := L5c.dfq44x2_raw (callee K) KC.disp KC.kern hsel
    (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide)
    c (fun k _ => sample_lt44 _ _ c hc k) hrawcd (fun _ => 0) 0
  obtain ⟨hcall2, hb2⟩ := X.self.ret K Bk mk hBk
  -- the call and the stores of the tail
  obtain ⟨MC, mC, RC, hbC, e44, e76, e08, hblkC, hfC⟩ := stage_post44 E T X.tLt X.stage 11520 fw helper sigoff R
    MB rdsB mB (by decide) (by decide) X.host.helperLt hbB Bk (by rw [hK]; exact hcall2) hok.1 hb2
  obtain ⟨bufC, RC4⟩ := reach4_of_reach3 E _ _ bufB RC (by intro e; cases e)
  have eB : readMem MC 11520 2048 = Bk := rm_of_getD _ _ _ _ hok.1 hblkC
  refine ⟨MC, mC, bufC, reach4_trans RA4 (reach4_trans RB4 RC4), hbC, e44, e76, e08, by rw [eB]; exact hok, ?_⟩
  intro a a1 a2
  rw [hfC a (Or.inr a1) (by omega), hfB a (by omega) (by omega) (by omega), hfA a (by omega)]

/-- The challenge stage up to the tail, when the first block supplies the draws. -/
theorem pretail_rec44 (H : List Nat → List Nat) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3)
    (X : Pre44 E H impl helper hash fw T callee) (sigoff : Nat)
    (ct : List Nat) (c : Nat → Nat) (hc : sampleNoble .l44 (sgnOf (H ct)) ((H ct).drop 8) = some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 11552 32 = ct) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨22040, 11520 :: fw :: helper :: sigoff :: R, mem, rds⟩, m), buf)
      ((.run ⟨13267, R, MC, 2048⟩, m'), buf') ∧ AtTail44 E helper sigoff T c mem MC := by
  have hctl : ct.length = 32 := by rw [← hct, rm_length]
  obtain ⟨M, m1, RR, hMb, e44, e76, e08, hblk, hfr⟩ := R44.stage_challenge44 E T X.tLt X.stage 11520 fw helper sigoff R mem rds m
    (by omega) (by omega) X.host.helperLt hmem (H ct) (by rw [show 11520 + 32 = 11552 from rfl, hct]; exact X.shake _ hctl)
    (X.shakeLen _) (X.shakeBytes _) c hc callee X.self
  obtain ⟨b1, R4⟩ := reach4_of_reach3 E _ _ buf RR (by intro e; cases e)
  exact ⟨M, m1, b1, R4, hMb, e44, e76, e08, hblk, fun a a1 a2 => hfr a (Or.inr a1) (by omega)⟩

/-- The challenge stage up to the tail, for the tape of n more blocks. -/
theorem pretail44 (H : List Nat → List Nat) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3)
    (X : Pre44 E H impl helper hash fw T callee) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat) (ct : List Nat) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l44 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) = some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 11552 32 = ct) (h32 : wordAt mem 11520 = 32) (hfa : 15616 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨22040, 11520 :: fw :: helper :: sigoff :: R, mem, rds⟩, m), buf)
      ((.run ⟨13267, R, MC, 2048⟩, m'), buf') ∧ AtTail44 E helper sigoff T c mem MC := by
  have e1 : sgnOf (tapeN H P n ct) = sgnOf (H ct) :=
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) :=
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  rw [e1, e2] at hc
  by_cases hno : (accepted 39 217 ((H ct).drop 8)).length = 39
  · exact pretail_rec44 H E impl helper hash fw T callee X sigoff ct c
      (sample_first44 _ _ _ (fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)) c hno hc) R mem rds buf hmem hct m
  · exact pretail_refill44 H E impl helper hash fw T callee X P Y sigoff ct n c hno hc R mem rds buf hmem hct h32 hfa hfb m

end MLDSA.KS.H44
