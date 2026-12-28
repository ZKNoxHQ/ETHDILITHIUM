/- SPDX-License-Identifier: MIT
   L14c: the challenge stage of the host of DFQ87X2 with the refill of the challenge, composed with the
   tail. Port of L5h/Refill44.lean.

   StageTail87: what the stage and the tail do from 22310 for c̃ = ct and the challenge c, with the memory
   that the earlier stages leave.
   stageTail_rec87: when the first 128 candidates supply the 60 draws (L5k's `stage_tail87`).
   stageTail_refill87: when they do not: the two filters to the refill (`stage_pre87`), the refill
   (`rf_run87`), the call of the kernel on the polynomial (`L5g.dfq87x2_raw`, `stage_post87`) and the
   tail (`L5d.dfq87x2_tail`).
   stageTail_n87: the stage for the tape `tapeN H P n`, whichever way the challenge is drawn. The helper
   assumptions of the refill are `Host.PermEnv` (the helper permutes 800-byte states by P, P keeps 64-bit
   lanes, the calldata reads as zero past its end) and the code of the regions of L14c (`HostCode87X`);
   `HostEnv87` is unchanged. -/
import L14c.Rf87
import L14c.Pre87
import L14c.StageG87
import L5k.Verify87
import MLDSA.KS.Host.Refill

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv (pk)
open MLDSA.Ball (lane noble)
open MLDSA.KS.Host (PermEnv PolyAt tapeN blocks absorb tapeN_lt blocks_lt sgn8_congr getD_append_l noble_append
  noble_some lane_quad rm_of_getD)

/-! The sampler of ML-DSA-87 on a tape of several blocks. -/

/-- The challenge of a tape that supplies the draws is the challenge of any longer tape. -/
theorem sample_prefix87 (sg : Nat) (xs ys : List Nat) (c : Nat → Nat) (h : sampleNoble .l87 sg xs = some c) :
    sampleNoble .l87 sg (xs ++ ys) = some c := by
  unfold sampleNoble Ball.runN at h ⊢
  rw [List.map_append]
  cases hn : noble Level.l87.tau (256 - Level.l87.tau) sg Ball.zero (xs.map (· % 256)) with
  | none => rw [hn] at h; cases h
  | some r =>
    rw [hn] at h
    rw [noble_append _ _ _ _ _ _ r hn]
    exact h

/-- When the first block supplies the 60 draws, the challenge of the whole tape is the challenge of the
    first block. -/
theorem sample_first87 (sg : Nat) (xs ys : List Nat) (hx : ∀ v ∈ xs, v < 256) (c : Nat → Nat)
    (hno : (accepted 60 196 xs).length = 60) (h : sampleNoble .l87 sg (xs ++ ys) = some c) :
    sampleNoble .l87 sg xs = some c := by
  obtain ⟨r, hr⟩ := noble_some xs 60 196 sg Ball.zero hno
  have h1 : sampleNoble .l87 sg xs = some fun k => Ball.repr (r.2.1 k) := by
    unfold sampleNoble Ball.runN
    rw [Rec.map_mod xs hx]
    show (noble 60 196 sg Ball.zero xs).map _ = _
    rw [hr]
    rfl
  rw [sample_prefix87 sg xs ys _ h1] at h
  rw [h1]
  exact h

/-- The coefficients of the challenge are residues. -/
theorem sample_lt87 (sg : Nat) (T : List Nat) (c : Nat → Nat) (h : sampleNoble .l87 sg T = some c) (k : Nat) :
    c k < 8380417 := by
  unfold sampleNoble Ball.runN at h
  cases hn : noble Level.l87.tau (256 - Level.l87.tau) sg Ball.zero (T.map (· % 256)) with
  | none => rw [hn] at h; cases h
  | some r =>
    rw [hn] at h
    have e : c = fun k => Ball.repr (r.2.1 k) := (Option.some.inj h).symm
    rw [e]
    show ((r.2.1 k) % (MLDSA.q : Int)).toNat < 8380417
    have h1 := Int.emod_nonneg (r.2.1 k) (show (MLDSA.q : Int) ≠ 0 by decide)
    have h2 := Int.emod_lt_of_pos (r.2.1 k) (show (0 : Int) < MLDSA.q by decide)
    have : (MLDSA.q : Int) = 8380417 := rfl
    omega

/-! The stage and the tail. -/

/-- The challenge stage and the tail from 22310 for c̃ = ct and the challenge c: in a frame whose memory
    holds what the earlier stages left (c̃ at 18048 with its length 64 at 18016, a free pointer between
    22112 and 2^32, the forward blocks of the seven polynomials of the response at 3680, the mask words of
    the hints at 3424, the addresses of the six key contracts at 2336), the frame returns the first return
    word exactly when the 64 bytes of c̃ in the calldata are the first 64 bytes of the helper output on µ
    followed by Noble's w1 encoding. -/
def StageTail87 (E : Env3) (key : Key) (H : List Nat → List Nat) (fw helper sg : Nat) (dir : Nat → List UInt8)
    (ct : List Nat) (c : Nat → Nat) : Prop :=
  sg + 64 < 2^256 →
  ∀ (z : Nat → Poly) (h : Rows) (y4 : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    (∀ a, mem a < 256) → readMem mem 18048 64 = ct → wordAt mem 18016 = 64 →
    22112 ≤ wordAt mem 64 → wordAt mem 64 < 2^32 →
    (∀ j, j < 7 → BlockOK (z j) (readMem mem (3680 + 2048 * j) 2048)) →
    (∀ r, r < 8 → ∀ k, k < 256 → (wordAt mem (3424 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ cc, cc < 6 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * cc)) I =
      runCode (S87.slabCode key (L5d.firstC cc) (L5d.nqC cc) 384 ++ dir cc) I) →
    let u := uOf87 z c
    let w1 := (List.range 8).flatMap fun r => (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat
    let out := H (readMem mem 2592 64 ++ w1)
    RunEnd E ⟨22310, 0x4660 :: fw :: sg :: helper :: y4 :: S, mem, rds⟩ buf
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sg 32 = out.take 32 ∧
          readMem (fun a => (E.toEnv.cd a).toNat) (sg + 32) 32 = (out.drop 32).take 32
        then readMem mem 2272 32 else readMem mem 2304 32))

/-- The stage when the first 128 candidates of the helper output on c̃ supply the 60 draws. -/
theorem stageTail_rec87 (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir) (XC : HostCode87X E) (sg : Nat)
    (ct : List Nat) (c : Nat → Nat) (hc : sampleNoble .l87 (sgnOf (H ct)) ((H ct).drop 8) = some c) :
    StageTail87 E key H fw helper sg dir ct c := by
  intro hsg z h y4 S mem rds buf hmem hct _ _ _ hz hmask hS
  rw [← hct] at hc
  exact stage_tailG87 key z h H E impl helper hash fw T X.host XC X.glue X.inv X.gjd sg y4 S mem rds buf hsg hmem
    X.shake X.shakeLen X.shakeBytes c hc callee X.self hz hmask X.term dir hS

set_option maxHeartbeats 1600000 in
/-- The challenge stage and the tail when the first 128 candidates of the helper output on c̃ do not
    supply the 60 draws: the host refills the challenge from the tape of n more blocks. -/
theorem stageTail_refill87 (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir) (XC : HostCode87X E)
    (P : (Nat → Nat) → Nat → Nat) (Y : PermEnv E helper P) (sg : Nat)
    (ct : List Nat) (n : Nat) (c : Nat → Nat) (hno : (accepted 60 196 ((H ct).drop 8)).length ≠ 60)
    (hc : sampleNoble .l87 (sgnOf (H ct)) ((H ct).drop 8 ++ blocks P n (absorb P ct)) = some c) :
    StageTail87 E key H fw helper sg dir ct c := by
  intro hsg z h y4 S mem rds buf hmem hct h64 hfa hfb hz hmask hS
  intro u w1 out m
  have hctl : ct.length = 64 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (readMem mem 18048 64) = some (H ct) := by
    rw [hct]
    exact X.shake _ (by rw [hctl]; decide)
  -- before the refill
  obtain ⟨MA, mA, bufA, RA4, hbA, hfA⟩ := stage_pre87 E impl helper hash fw T X.host XC Y.cdz sg y4 S mem rds buf
    hmem (H ct) hcall (X.shakeLen _) (X.shakeBytes _) hno m
  -- the refill
  have e64 : wordAt MA 18016 = 64 := by
    rw [← h64]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have efp : wordAt MA 64 = wordAt mem 64 := Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  have ect : readMem MA (18016 + 32) 64 = ct := by
    rw [← hct]
    exact rm_ext _ _ _ _ _ (fun j hj => hfA _ (Or.inl (by omega)))
  obtain ⟨MB, rdsB, bufB, RB, hbB, hpoly, hfB⟩ := rf_run87 E impl helper hash fw T X.host XC P helper Y.perm Y.lanes
    Y.cdz 128 fw 18016 0x800 sg (wordAt mem 64) (y4 :: S) MA 136 bufA hbA (by decide) efp (by omega) hfb
    e64 (H ct) (by rw [ect]; exact X.shake _ (by rw [hctl]; decide)) (X.shakeLen _) (X.shakeBytes _) n c
    (by rw [ect]; exact hc)
  obtain ⟨mB, RB4⟩ := RB mA
  -- the calldata of the kernel: the selector word and the polynomial
  generalize hK : readMem (mstore MB 20032 SELW) 20032 2080 = K
  have hKl : K.length = 2080 := by rw [← hK, rm_length]
  have hKb : ∀ v ∈ K, v < 256 := by rw [← hK]; exact Rec.rm_lt _ _ _ (Rec.mstore_lt _ _ _ hbB)
  have kb : ∀ x, x < 2080 → ((callee K).toEnv.cd x).toNat = mstore MB 20032 SELW (20032 + x) := by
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
    have e : cdword (callee K).toEnv.cd (32 * (n' + 1)) = wordN 32 MB (18016 + 2048 + 32 * n') := by
      show wordAt (fun a => ((callee K).toEnv.cd a).toNat) (32 * (n' + 1)) = _
      rw [wordAt_eq]
      apply wordN_shift
      intro i hi
      show ((callee K).toEnv.cd (32 * (n' + 1) + i)).toNat = MB (18016 + 2048 + 32 * n' + i)
      rw [kb _ (by omega), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
        show 20032 + (32 * (n' + 1) + i) = 18016 + 2048 + 32 * n' + i by omega]
    have l : ∀ t, t < 4 → wordN 8 MB (18016 + 2048 + 32 * n' + 8 * t) = c (4 * n' + (3 - t)) := by
      intro t ht
      have := hpoly (4 * n' + t) (by omega)
      rw [show 18016 + 2048 + 8 * (4 * n' + t) = 18016 + 2048 + 32 * n' + 8 * t by omega] at this
      rw [this]
      show c (lane (4 * n' + t)) = _
      rw [lane_quad _ (by omega), show (4 * n' + t) / 4 = n' by omega, show (4 * n' + t) % 4 = t by omega]
    have l0 : wordN 8 MB (18016 + 2048 + 32 * n') = c (4 * n' + 3) := l 0 (by decide)
    have l1 : wordN 8 MB (18016 + 2048 + 32 * n' + 8 * 1) = c (4 * n' + 2) := l 1 (by decide)
    have l2 : wordN 8 MB (18016 + 2048 + 32 * n' + 8 * 2) = c (4 * n' + 1) := l 2 (by decide)
    have l3 : wordN 8 MB (18016 + 2048 + 32 * n' + 8 * 3) = c (4 * n') := l 3 (by decide)
    rw [e, show (32 : Nat) = 8 + (8 + (8 + 8)) from rfl, wordN_add, wordN_add, wordN_add, l0,
      show 18016 + 2048 + 32 * n' + 8 = 18016 + 2048 + 32 * n' + 8 * 1 from rfl, l1,
      show 18016 + 2048 + 32 * n' + 8 * 1 + 8 = 18016 + 2048 + 32 * n' + 8 * 2 from rfl, l2,
      show 18016 + 2048 + 32 * n' + 8 * 2 + 8 = 18016 + 2048 + 32 * n' + 8 * 3 from rfl, l3]
    unfold pk
    omega
  have KC := X.self.code K
  obtain ⟨Bk, mk, hBk, hok⟩ := L5g.dfq87x2_raw (callee K) KC.disp KC.kern hsel
    (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide) (by rw [X.self.size K, hKl]; decide)
    c (fun k _ => sample_lt87 _ _ c hc k) hrawcd (fun _ => 0) 0
  obtain ⟨hcall2, hb2⟩ := X.self.ret K Bk mk hBk
  -- the call and the stores of the tail
  obtain ⟨mC, RC4⟩ := stage_post87 E impl helper hash fw T X.host XC sg y4 S MB rdsB bufB (by omega) Bk
    (by rw [hK]; exact hcall2) hok.1 mB
  generalize hMC : tmem E T helper sg (writeMem (mstore MB 20032 SELW) 18016 Bk) = MC at RC4
  have hbC : ∀ a, MC a < 256 := by
    rw [← hMC]
    exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _
      (Rec.wm_lt _ _ _ (Rec.mstore_lt _ _ _ hbB) hb2))))
  have e44 : wordAt MC 2144 = T := by
    rw [← hMC, tmem, Rec.wordAt_congr _ (mstore (writeMem (mstore MB 20032 SELW) 18016 Bk) 2144 T) 2144 (fun j hj => by
      rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega)),
        Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ X.host.tLt
  have e76 : wordAt MC 2176 = helper := by
    rw [← hMC, tmem, Rec.wordAt_congr _ (mstore (mstore (writeMem (mstore MB 20032 SELW) 18016 Bk) 2144 T) 2176 helper)
      2176 (fun j hj => by
      rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ X.host.helperLt
  have e08 : wordAt MC 2208 = cdword E.toEnv.cd sg := by
    rw [← hMC, tmem, Rec.wordAt_congr _ (mstore (mstore (mstore (writeMem (mstore MB 20032 SELW) 18016 Bk) 2144 T) 2176
      helper) 2208 (cdword E.toEnv.cd sg)) 2208 (fun j hj => by rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
  have e40 : wordAt MC 2240 = cdword E.toEnv.cd (sg + 32) := by
    rw [← hMC, tmem]
    exact Rec.wordAt_mstore _ _ _ (Hint.cdword_lt _ _)
  have hblk : ∀ j, j < 2048 → MC (18016 + j) = Bk.getD j 0 := by
    intro j hj
    rw [← hMC, tmem, Rec.mstore_out _ _ _ _ (Or.inr (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      Rec.mstore_out _ _ _ _ (Or.inr (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
      Q.wm_in _ _ _ _ (by omega) (by have := hok.1; omega), show 18016 + j - 18016 = j by omega]
  have hfr : ∀ a, 2272 ≤ a → a < 18016 → MC a = mem a := by
    intro a a1 a2
    rw [← hMC, tmem, Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Q.wm_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega), hfB a (by omega) (Or.inl (by omega)) (Or.inl (by omega)),
      hfA a (Or.inl (by omega))]
  -- the tail
  have keep : ∀ a n, 2272 ≤ a → a + n ≤ 18016 → readMem MC a n = readMem mem a n := fun a n h1 h2 =>
    rm_ext MC mem a a n (fun j hj => hfr (a + j) (by omega) (by omega))
  have keepw : ∀ a, 2272 ≤ a → a + 32 ≤ 18016 → wordAt MC a = wordAt mem a := fun a h1 h2 =>
    Rec.wordAt_congr MC mem a (fun j hj => hfr (a + j) (by omega) (by omega))
  have cw : ∀ o w, wordAt MC o = cdword E.toEnv.cd w →
      readMem MC o 32 = readMem (fun x => (E.toEnv.cd x).toNat) w 32 := by
    intro o w e
    apply rm_ext
    intro j hj
    rw [← Rec.bt_wordAt MC o j hbC hj, e, Dec.cdword_bt _ _ _ hj]
  have eB : readMem MC 18016 2048 = Bk := rm_of_getD _ _ _ _ hok.1 hblk
  have hF : ∀ g, g < 2 → L5.ForwardOutN 4 (cdOfL (readMem MC (3680 + 8192 * g) 8192)) (u g) := by
    intro g hg2
    have := L5.forwardOutN_of_blocks 4 MC hbC (3680 + 8192 * g) (u g) (fun j hj => by
      show BlockOK (uOf87 z c g j) _
      unfold uOf87
      by_cases hlt : 4 * g + j < 7
      · rw [if_pos hlt, show 3680 + 8192 * g + 2048 * j = 3680 + 2048 * (4 * g + j) by omega,
          keep _ _ (by omega) (by omega)]
        exact hz _ hlt
      · rw [if_neg hlt, show 3680 + 8192 * g + 2048 * j = 18016 by omega, eB]
        exact hok)
    exact this
  have tl := L5d.dfq87x2_tail key u h H E X.glue X.inv X.gjd MC hbC (y4 :: S) 2048 mC hF
    (by rw [e44]; exact X.term) dir
    (fun cc hcc I => by rw [keepw _ (by omega) (by omega)]; exact hS cc hcc I)
    (fun r hr k hk => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr k hk)
    (by rw [e76]; exact fun I hI => X.shake I (by rw [hI]; decide)) X.shakeLen X.shakeBytes
  rw [keep 2592 64 (by omega) (by omega), keep 2272 32 (by omega) (by omega), keep 2304 32 (by omega) (by omega),
    cw 2208 sg e08, cw 2240 (sg + 32) e40] at tl
  obtain ⟨mT, RT⟩ := tl
  obtain ⟨bufT, RT4⟩ := reach4_of_reach3 E _ _ Bk RT (by intro e; split at e <;> cases e)
  exact ⟨mT, bufT, reach4_trans RA4 (reach4_trans RB4 (reach4_trans RC4 RT4))⟩

/-- The challenge stage and the tail for the tape of n more blocks: the record when the first block
    supplies the draws, the refill otherwise. -/
theorem stageTail_n87 (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir) (XC : HostCode87X E)
    (P : (Nat → Nat) → Nat → Nat) (Y : PermEnv E helper P) (sg : Nat) (ct : List Nat) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l87 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) = some c) :
    StageTail87 E key H fw helper sg dir ct c := by
  have e1 : sgnOf (tapeN H P n ct) = sgnOf (H ct) :=
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) :=
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  rw [e1, e2] at hc
  by_cases hno : (accepted 60 196 ((H ct).drop 8)).length = 60
  · exact stageTail_rec87 key H E xs impl helper hash fw T callee addr dir X XC sg ct c
      (sample_first87 _ _ _ (fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)) c hno hc)
  · exact stageTail_refill87 key H E xs impl helper hash fw T callee addr dir X XC P Y sg ct n c hno hc

end MLDSA.KS.H87
