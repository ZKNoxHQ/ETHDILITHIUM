/- SPDX-License-Identifier: MIT
   Derived from L18e/Refill.lean and L18e/Loop.lean.
   The challenge stage of DFQ87G3 up to its tail, when the helper is only known to hash c̃ (64 bytes) and to
   permute. The proofs are those of L18e. -/
import L18e.Refill
import L18e.Loop

set_option autoImplicit false

namespace MLDSA.KS.H87G
open L18b L18e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv (pk)
open MLDSA.Ball (lane noble)
open MLDSA.KS.Host (PermEnv PolyAt tapeN blocks absorb tapeN_lt blocks_lt sgn8_congr getD_append_l noble_append
  noble_some lane_quad rm_of_getD)
open MLDSA.KS.H87 (SELW sample_lt87)
open L16d.H (hOf)

/-- What holds at 50815, before the tail: the memory `MC` of the frame that has drawn the challenge c. -/
structure AtTail87 (E : Env3) (helper sg T : Nat) (c : Nat → Nat) (mem MC : Nat → Nat) : Prop where
  lt : ∀ a, MC a < 256
  term : wordAt MC 2144 = T
  helper : wordAt MC 2176 = helper
  ct : wordAt MC 2208 = cdword E.toEnv.cd sg
  ct2 : wordAt MC 2240 = cdword E.toEnv.cd (sg + 32)
  block : BlockOK c (readMem MC 17920 2048)
  frame : ∀ a, 2272 ≤ a → a < 17920 ∨ 22016 ≤ a ∧ a < wordAt mem 64 → MC a = mem a

/-- The code before the tail, with the calls that it makes: the hash of c̃, and the kernel. -/
structure Pre87 (E : Env3) (H : List Nat → List Nat) (impl helper fw T : Nat) (KC : Env3 → Prop) (callee : List Nat → Env3) : Prop where
  host : HostCode87G E impl helper fw T
  self : SelfCall87G E fw KC callee
  spec : FwdSpec87G KC
  raw : FwdRaw87G KC
  shake : ∀ I, I.length = 64 → E.toEnv.call helper (wordBytes MARK ++ I) = some (H I)
  shakeLen : ∀ I, (H I).length = 136
  shakeBytes : ∀ I, ∀ v ∈ H I, v < 256

set_option maxHeartbeats 1600000 in
/-- The challenge stage up to the tail, with the refill. -/
theorem pretail_refill87 (H : List Nat → List Nat) (E : Env3)
    (impl helper fw T : Nat) (KC : Env3 → Prop) (callee : List Nat → Env3)
    (X : Pre87 E H impl helper fw T KC callee) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sg y4 : Nat) (hsg : sg + 64 < 2^256)
    (ct : List Nat) (n : Nat) (c : Nat → Nat) (hno : (accepted 60 196 ((H ct).drop 8)).length ≠ 60)
    (hc : sampleNoble .l87 (sgnOf (H ct)) ((H ct).drop 8 ++ blocks P n (absorb P ct)) = some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 17952 64 = ct) (h64 : wordAt mem 17920 = 64) (hfa : 22016 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨57626, 0x4600 :: fw :: sg :: helper :: y4 :: R, mem, rds⟩, m), buf)
      ((.run ⟨50815, y4 :: R, MC, 2048⟩, m'), buf') ∧ AtTail87 E helper sg T c mem MC := by
  have hctl : ct.length = 64 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (wordBytes MARK ++ readMem mem 17952 64) = some (H ct) := by
    rw [hct]
    exact X.shake _ hctl
  -- before the refill
  obtain ⟨MA, mA, bufA, RA4, hbA, hfA⟩ := stage_pre87 E impl helper fw T X.host Y.cdz sg y4 R mem rds buf
    hmem h64 (H ct) hcall (X.shakeLen _) (X.shakeBytes _) hno m
  -- the refill
  have e64 : wordAt MA 17920 = 64 := by
    rw [← h64]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (17920 + 32) 64 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  obtain ⟨MB, rdsB, bufB, RB, hbB, hpoly, hfB⟩ := rf_run87 E impl helper fw T X.host P helper Y.perm Y.lanes
    Y.cdz 128 fw 17920 0x800 sg (wordAt mem 64) y4 R MA 136 bufA hbA (by decide) efp (by omega) hfb
    e64 (H ct) (by rw [ect]; exact X.shake _ hctl) (X.shakeLen _)
    (X.shakeBytes _) n c (by rw [ect]; exact hc)
  obtain ⟨mB, RB4⟩ := RB mA
  -- the calldata of the kernel: the selector word and the polynomial
  generalize hK : readMem (mstore MB 19936 SELW) 19936 2080 = K
  have hKl : K.length = 2080 := by rw [← hK, rm_length]
  have hKb : ∀ v ∈ K, v < 256 := by rw [← hK]; exact Rec.rm_lt _ _ _ (Rec.mstore_lt _ _ _ hbB)
  have kb : ∀ x, x < 2080 → ((callee K).toEnv.cd x).toNat = mstore MB 19936 SELW (19936 + x) := by
    intro x hx
    rw [X.self.cd K, Rec.cdOfL_toNat _ hKb, ← hK, rm_getD _ _ _ _ hx]
  have hsel : Dec.selector (callee K).toEnv.cd = 0xface6501 := by
    have e : cdword (callee K).toEnv.cd 0 = SELW := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) 0 = SELW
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
    have e : cdword (callee K).toEnv.cd (32 * (n' + 1)) = wordN 32 MB (17920 + 2048 + 32 * n') := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) (32 * (n' + 1)) = _
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      show ((callee K).toEnv.cd (32 * (n' + 1) + i)).toNat = MB (17920 + 2048 + 32 * n' + i)
      rw [kb _ (by omega), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
        show 19936 + (32 * (n' + 1) + i) = 17920 + 2048 + 32 * n' + i by omega]
    have l : ∀ t, t < 4 → wordN 8 MB (17920 + 2048 + 32 * n' + 8 * t) = c (4 * n' + (3 - t)) := by
      intro t ht
      have := hpoly (4 * n' + t) (by omega)
      rw [show 17920 + 2048 + 8 * (4 * n' + t) = 17920 + 2048 + 32 * n' + 8 * t by omega] at this
      rw [this]
      show c (lane (4 * n' + t)) = _
      rw [lane_quad _ (by omega), show (4 * n' + t) / 4 = n' by omega, show (4 * n' + t) % 4 = t by omega]
    have l0 : wordN 8 MB (17920 + 2048 + 32 * n') = c (4 * n' + 3) := l 0 (by decide)
    have l1 : wordN 8 MB (17920 + 2048 + 32 * n' + 8 * 1) = c (4 * n' + 2) := l 1 (by decide)
    have l2 : wordN 8 MB (17920 + 2048 + 32 * n' + 8 * 2) = c (4 * n' + 1) := l 2 (by decide)
    have l3 : wordN 8 MB (17920 + 2048 + 32 * n' + 8 * 3) = c (4 * n') := l 3 (by decide)
    rw [e, show (32 : Nat) = 8 + (8 + (8 + 8)) from rfl, wordN_add, wordN_add, wordN_add, l0,
      show 17920 + 2048 + 32 * n' + 8 = 17920 + 2048 + 32 * n' + 8 * 1 from rfl, l1,
      show 17920 + 2048 + 32 * n' + 8 * 1 + 8 = 17920 + 2048 + 32 * n' + 8 * 2 from rfl, l2,
      show 17920 + 2048 + 32 * n' + 8 * 2 + 8 = 17920 + 2048 + 32 * n' + 8 * 3 from rfl, l3]
    unfold pk
    omega
  obtain ⟨Bk, mk, hBk, hok⟩ := X.raw (callee K) (X.self.code K) hsel
    (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide)
    c (fun k _ => sample_lt87 _ _ c hc k) hrawcd (fun _ => 0) 0
  obtain ⟨hcall2, hb2⟩ := X.self.ret K Bk mk hBk
  -- the call and the stores of the tail
  obtain ⟨mC, RC4⟩ := stage_post87 E impl helper fw T X.host sg y4 R MB rdsB bufB (by omega) Bk
    (by rw [hK]; exact hcall2) hok.1 mB
  generalize hMC : tmem E T helper sg (writeMem (mstore MB 19936 SELW) 17920 Bk) = MC at RC4
  have hbC : ∀ a, MC a < 256 := by
    rw [← hMC]
    exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _
      (Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hbB) hb2))))
  have e44 : wordAt MC 2144 = T := by
    rw [← hMC, tmem, Rec.wordAt_congr _ (mstore (writeMem (mstore MB 19936 SELW) 17920 Bk) 2144 T) 2144 (fun j hj => by
      rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega)),
        Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ X.host.tLt
  have e76 : wordAt MC 2176 = helper := by
    rw [← hMC, tmem, Rec.wordAt_congr _ (mstore (mstore (writeMem (mstore MB 19936 SELW) 17920 Bk) 2144 T) 2176 helper)
      2176 (fun j hj => by
      rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ X.host.helperLt
  have e08 : wordAt MC 2208 = cdword E.toEnv.cd sg := by
    rw [← hMC, tmem, Rec.wordAt_congr _ (mstore (mstore (mstore (writeMem (mstore MB 19936 SELW) 17920 Bk) 2144 T) 2176
      helper) 2208 (cdword E.toEnv.cd sg)) 2208 (fun j hj => by rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
  have e40 : wordAt MC 2240 = cdword E.toEnv.cd (sg + 32) := by
    rw [← hMC, tmem]
    exact Rec.wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
  have hblk : ∀ j, j < 2048 → MC (17920 + j) = Bk.getD j 0 := by
    intro j hj
    rw [← hMC, tmem, Rec.mstore_out _ _ _ _ (Or.inr (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      Rec.mstore_out _ _ _ _ (Or.inr (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      Q.wm_in _ _ _ _ (by omega) (by have := hok.1; omega), show 17920 + j - 17920 = j by omega]
  have hfr : ∀ a, 2272 ≤ a → a < 17920 ∨ 22016 ≤ a ∧ a < wordAt mem 64 → MC a = mem a := by
    intro a a1 a2
    rw [← hMC, tmem, Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Q.wm_out _ _ _ _ (by have := hok.1; omega),
      Rec.mstore_out _ _ _ _ (by omega), hfB a (by omega) (by omega) (Or.inl (by omega)),
      hfA a (by omega)]
  have eB : readMem MC 17920 2048 = Bk := rm_of_getD _ _ _ _ hok.1 hblk
  exact ⟨MC, mC, _, reach4_trans RA4 (reach4_trans RB4 RC4), hbC, e44, e76, e08, e40, by rw [eB]; exact hok, hfr⟩

/-- The challenge stage up to the tail, when the first block supplies the draws. -/
theorem pretail_rec87 (H : List Nat → List Nat) (E : Env3)
    (impl helper fw T : Nat) (KC : Env3 → Prop) (callee : List Nat → Env3)
    (X : Pre87 E H impl helper fw T KC callee) (sg y4 : Nat) (hsg : sg + 64 < 2^256)
    (ct : List Nat) (c : Nat → Nat) (hc : sampleNoble .l87 (sgnOf (H ct)) ((H ct).drop 8) = some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 17952 64 = ct) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨57626, 0x4600 :: fw :: sg :: helper :: y4 :: R, mem, rds⟩, m), buf)
      ((.run ⟨50815, y4 :: R, MC, 2048⟩, m'), buf') ∧ AtTail87 E helper sg T c mem MC := by
  have hctl : ct.length = 64 := by rw [← hct, rm_length]
  obtain ⟨M, m1, bb, RR, hMb, e44, e76, e08, e40, hblk, hfr⟩ := stage_challenge87 E impl helper fw T X.host sg y4 R
    mem rds buf (by omega) hmem (H ct) (by rw [hct]; exact X.shake _ hctl) (X.shakeLen _) (X.shakeBytes _) c hc KC X.spec callee X.self m
  exact ⟨M, m1, bb, RR, hMb, e44, e76, e08, e40, hblk, fun a a1 a2 => hfr a (Or.inr a1) (by omega)⟩

/-- The challenge stage up to the tail, for the tape of n more blocks. -/
theorem pretail87 (H : List Nat → List Nat) (E : Env3)
    (impl helper fw T : Nat) (KC : Env3 → Prop) (callee : List Nat → Env3)
    (X : Pre87 E H impl helper fw T KC callee) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sg y4 : Nat) (hsg : sg + 64 < 2^256)
    (ct : List Nat) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l87 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) = some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256)
    (hct : readMem mem 17952 64 = ct) (h64 : wordAt mem 17920 = 64) (hfa : 22016 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) (m : Nat) :
    ∃ MC m' buf', Reach4 E ((.run ⟨57626, 0x4600 :: fw :: sg :: helper :: y4 :: R, mem, rds⟩, m), buf)
      ((.run ⟨50815, y4 :: R, MC, 2048⟩, m'), buf') ∧ AtTail87 E helper sg T c mem MC := by
  have e1 : sgnOf (tapeN H P n ct) = sgnOf (H ct) :=
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) :=
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  rw [e1, e2] at hc
  by_cases hno : (accepted 60 196 ((H ct).drop 8)).length = 60
  · exact pretail_rec87 H E impl helper fw T KC callee X sg y4 hsg ct c
      (H87.sample_first87 _ _ _ (fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)) c hno hc) R mem rds buf hmem hct m
  · exact pretail_refill87 H E impl helper fw T KC callee X P Y sg y4 hsg ct n c hno hc R mem rds buf hmem hct h64 hfa hfb m

section
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Dec (bt accepted)
open MLDSA.Ball (Packed Signed noble)
open MLDSA.KS.Host (NoHalt reach4_det div_of_run stackOf4 noble_of_fy PolyAt ScrAt StAt absorb blocks blocks_lt
  encState fy fy_le getD_drop' le64 le64_congr le64_sgn poly_frame rm_of_getD scr_mstore sr_val stAt_frame sub32
  swar swar_lanes PermEnv tapeN tapeN_zero noble_some sgn8_congr getD_append_l)

/-- When the sampler of the base model fails on the tape `tapeN H P n ct` for every n, the challenge
    stage of DFQ87G3 at 57626 does not end, with the memory that the earlier stages leave. -/
theorem stage_div87w (H : List Nat → List Nat) (E : Env3)
    (impl helper fw T : Nat) (KC : Env3 → Prop) (callee : List Nat → Env3)
    (X : Pre87 E H impl helper fw T KC callee)
    (P : (Nat → Nat) → Nat → Nat) (Y : PermEnv E helper P) (sg y4 : Nat) (ct : List Nat)
    (hnv : ∀ n c, sampleNoble .l87 (Rec.sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) ≠ some c)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ a, mem a < 256) (hct : readMem mem 17952 64 = ct) (h64 : wordAt mem 17920 = 64)
    (hfa : 22016 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) :
    NoHalt E ⟨57626, 0x4600 :: fw :: sg :: helper :: y4 :: S, mem, rds⟩ buf := by
  intro m r m' b' hr hreach
  have hctl : ct.length = 64 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (wordBytes MARK ++ readMem mem 17952 64) = some (H ct) := by
    rw [hct]
    exact X.shake _ hctl
  have e1 : ∀ n, Rec.sgnOf (tapeN H P n ct) = Rec.sgnOf (H ct) := fun n =>
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : ∀ n, (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) := fun n =>
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  -- the first block does not supply the draws
  have hno : (accepted 60 196 ((H ct).drop 8)).length ≠ 60 := by
    intro hno
    have hx : ∀ v ∈ (H ct).drop 8, v < 256 := fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)
    obtain ⟨rr, hrr⟩ := noble_some ((H ct).drop 8) 60 196 (Rec.sgnOf (H ct)) Ball.zero hno
    have h1 : sampleNoble .l87 (Rec.sgnOf (H ct)) ((H ct).drop 8) = some fun k => Ball.repr (rr.2.1 k) := by
      unfold sampleNoble Ball.runN
      rw [Rec.map_mod _ hx]
      show (noble 60 196 (Rec.sgnOf (H ct)) Ball.zero ((H ct).drop 8)).map _ = _
      rw [hrr]
      rfl
    apply hnv 0 _
    rw [e1 0, tapeN_zero]
    exact h1
  -- to the refill
  obtain ⟨MA, mA, bufA, RA4, hbA, hfA⟩ := stage_pre87 E impl helper fw T X.host Y.cdz sg y4 S mem rds buf
    hmem h64 (H ct) hcall (X.shakeLen _) (X.shakeBytes _) hno m
  have e64 : wordAt MA 17920 = 64 := by
    rw [← h64]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (17920 + 32) 64 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have D := rf_run_div87 E impl helper fw T X.host P helper Y.perm Y.lanes Y.cdz 128 fw 17920 0x800 sg
    (wordAt mem 64) y4 S MA 136 bufA hbA (by decide) efp (by omega) hfb e64 (H ct)
    (by rw [ect]; exact X.shake _ hctl) (X.shakeLen _) (X.shakeBytes _)
    (fun k c hc => by
      apply hnv k c
      rw [e1 k, e2 k]
      rw [ect] at hc
      exact hc)
  exact D mA r m' b' hr (reach4_det E _ _ r m' b' RA4 hreach hr)

end

end MLDSA.KS.H87G
