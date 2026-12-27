/- SPDX-License-Identifier: MIT
   The challenge stage of the host of DFQ44X2 with the refill of the challenge, composed with the tail.
   Port of MLDSA/KS/Host/Refill.lean.

   StageTail44: what the stage and the tail do from 22040 for c̃ = ct and the challenge c, with the memory
   that the earlier stages leave (port of `Host.StageTail`).
   stageTail_rec44: when the first 128 candidates supply the 39 draws (L5f's `stage_tail44`).
   stageTail_refill44: when they do not: the two filters to the refill (`stage_pre44`), the refill
   (`rf_run44`), the call of the kernel on the polynomial (`L5c.dfq44x2_raw`, `stage_post44`) and the
   tail (`L5c.dfq44x2_tail_blocks`).
   stageTail_n44: the stage for the tape `tapeN H P n`, whichever way the challenge is drawn. The helper
   assumptions of the refill are the 65 structure `Host.PermEnv` (the helper permutes 800-byte states by
   P, P keeps 64-bit lanes, the calldata reads as zero past its end); `HostEnv44` is unchanged. -/
import L5h.Rf44
import L5h.Pre44
import L5f.Verify44
import MLDSA.KS.Host.Refill

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv (pk)
open MLDSA.Ball (lane noble)
open MLDSA.KS.Host (PermEnv PolyAt tapeN blocks absorb tapeN_lt blocks_lt sgn8_congr getD_append_l noble_append
  noble_some lane_quad rm_of_getD)
open MLDSA.KS.R44 (RecCode44 stage_tail44 stage_pre44 stage_post44)

/-! The sampler of ML-DSA-44 on a tape of several blocks. -/

/-- The challenge of a tape that supplies the draws is the challenge of any longer tape. -/
theorem sample_prefix44 (sg : Nat) (xs ys : List Nat) (c : Nat → Nat) (h : sampleNoble .l44 sg xs = some c) :
    sampleNoble .l44 sg (xs ++ ys) = some c := by
  unfold sampleNoble Ball.runN at h ⊢
  rw [List.map_append]
  cases hn : noble Level.l44.tau (256 - Level.l44.tau) sg Ball.zero (xs.map (· % 256)) with
  | none => rw [hn] at h; cases h
  | some r =>
    rw [hn] at h
    rw [noble_append _ _ _ _ _ _ r hn]
    exact h

/-- When the first block supplies the 39 draws, the challenge of the whole tape is the challenge of the
    first block. -/
theorem sample_first44 (sg : Nat) (xs ys : List Nat) (hx : ∀ v ∈ xs, v < 256) (c : Nat → Nat)
    (hno : (accepted 39 217 xs).length = 39) (h : sampleNoble .l44 sg (xs ++ ys) = some c) :
    sampleNoble .l44 sg xs = some c := by
  obtain ⟨r, hr⟩ := noble_some xs 39 217 sg Ball.zero hno
  have h1 : sampleNoble .l44 sg xs = some fun k => Ball.repr (r.2.1 k) := by
    unfold sampleNoble Ball.runN
    rw [Rec.map_mod xs hx]
    show (noble 39 217 sg Ball.zero xs).map _ = _
    rw [hr]
    rfl
  rw [sample_prefix44 sg xs ys _ h1] at h
  rw [h1]
  exact h

/-- The coefficients of the challenge are residues. -/
theorem sample_lt44 (sg : Nat) (T : List Nat) (c : Nat → Nat) (h : sampleNoble .l44 sg T = some c) (k : Nat) :
    c k < 8380417 := by
  unfold sampleNoble Ball.runN at h
  cases hn : noble Level.l44.tau (256 - Level.l44.tau) sg Ball.zero (T.map (· % 256)) with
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

/-- The challenge stage and the tail from 22040 for c̃ = ct and the challenge c: in a frame whose memory
    holds what the earlier stages left (c̃ at 11552 with its length 32 at 11520, a free pointer between
    15616 and 2^32, the forward blocks of the four polynomials of the response at 3328, the mask words of
    the hints at 3200, the addresses of the three key contracts at 2336), the frame returns the first
    return word exactly when the 32 bytes of c̃ in the calldata are the first 32 bytes of the helper
    output on µ followed by Noble's w1 encoding. -/
def StageTail44 (E : Env3) (key : Key) (H : List Nat → List Nat) (fw helper sigoff : Nat) (dir : Nat → List UInt8)
    (ct : List Nat) (c : Nat → Nat) : Prop :=
  ∀ (z : Nat → Poly) (h : Rows) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    (∀ a, mem a < 256) → readMem mem 11552 32 = ct → wordAt mem 11520 = 32 →
    15616 ≤ wordAt mem 64 → wordAt mem 64 < 2^32 →
    (∀ j, j < 4 → BlockOK (z j) (readMem mem (3328 + 2048 * j) 2048)) →
    (∀ r, r < 4 → ∀ k, k < 256 → (wordAt mem (3200 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ cc, cc < 3 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * cc)) I =
      runCode (S44.slabCode key (L5c.first44 cc) (L5c.nq44 cc) (L5c.st44 cc) ++ dir cc) I) →
    let u : Nat → Poly := fun j => if j < 4 then z j else c
    let w1 := (List.range 4).flatMap fun r => (nobleRow .l44 key (L5b.zOf44 u) (L5b.cOf44 u) h r).map UInt8.toNat
    let out := H (readMem mem 2496 64 ++ w1)
    RunEnd E ⟨22040, 11520 :: fw :: helper :: sigoff :: R, mem, rds⟩ buf
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sigoff 32 = out.take 32
        then readMem mem 2272 32 else readMem mem 2304 32))

/-- The stage when the first 128 candidates of the helper output on c̃ supply the 39 draws. -/
theorem stageTail_rec44 (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir) (sigoff : Nat)
    (ct : List Nat) (c : Nat → Nat) (hc : sampleNoble .l44 (sgnOf (H ct)) ((H ct).drop 8) = some c) :
    StageTail44 E key H fw helper sigoff dir ct c := by
  intro z h R mem rds buf hmem hct _ _ _ hz hmask hS
  intro u w1 out
  apply end_of_reach3 E _ buf _ (by intro e; split at e <;> cases e)
  intro m
  rw [← hct] at hc
  exact stage_tail44 key z h H E T X.tLt X.stage X.glue X.inv X.gjd fw helper sigoff R mem rds m X.host.helperLt hmem
    X.shake X.shakeLen X.shakeBytes c hc callee X.self hz hmask X.term dir hS

set_option maxHeartbeats 1000000 in
/-- The challenge stage and the tail when the first 128 candidates of the helper output on c̃ do not
    supply the 39 draws: the host refills the challenge from the tape of n more blocks. -/
theorem stageTail_refill44 (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat)
    (ct : List Nat) (n : Nat) (c : Nat → Nat) (hno : (accepted 39 217 ((H ct).drop 8)).length ≠ 39)
    (hc : sampleNoble .l44 (sgnOf (H ct)) ((H ct).drop 8 ++ blocks P n (absorb P ct)) = some c) :
    StageTail44 E key H fw helper sigoff dir ct c := by
  intro z h R mem rds buf hmem hct h32 hfa hfb hz hmask hS
  intro u w1 out m
  have hctl : ct.length = 32 := by rw [← hct, rm_length]
  have hcall : E.toEnv.call helper (readMem mem (11520 + 32) 32) = some (H ct) := by
    rw [show 11520 + 32 = 11552 from rfl, hct]
    exact X.shake _ (by rw [hctl]; decide)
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
    (by rw [ect]; exact X.shake _ (by rw [hctl]; decide)) (X.shakeLen _) (X.shakeBytes _) n c (by rw [ect]; exact hc)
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
  -- the memory at the tail
  have fr : ∀ a, 2240 ≤ a → a < 11520 → MC a = mem a := by
    intro a a1 a2
    rw [hfC a (Or.inr a1) (Or.inl a2), hfB a (by omega) (Or.inl (by omega)) (Or.inl (by omega)),
      hfA a (Or.inl (by omega))]
  have keep : ∀ a n, 2240 ≤ a → a + n ≤ 11520 → readMem MC a n = readMem mem a n := fun a n h1 h2 =>
    rm_ext MC mem a a n (fun j hj => fr (a + j) (by omega) (by omega))
  have keepw : ∀ a, 2240 ≤ a → a + 32 ≤ 11520 → wordAt MC a = wordAt mem a := fun a h1 h2 =>
    Rec.wordAt_congr MC mem a (fun j hj => fr (a + j) (by omega) (by omega))
  have cw : readMem MC 2208 32 = readMem (fun x => (E.toEnv.cd x).toNat) sigoff 32 := by
    apply rm_ext
    intro j hj
    rw [← Rec.bt_wordAt MC 2208 j hbC hj, e08, Dec.cdword_bt _ _ _ hj]
  have eB : readMem MC 11520 2048 = Bk := rm_of_getD _ _ _ _ hok.1 hblkC
  have tl := L5c.dfq44x2_tail_blocks key z c h H E.toEnv X.glue X.inv X.gjd MC hbC R 2048
    (fun j hj => by rw [keep _ _ (by omega) (by omega)]; exact hz j hj) (by rw [eB]; exact hok)
    (by rw [e44]; exact X.term) dir
    (fun cc hcc I => by rw [keepw _ (by omega) (by omega)]; exact hS cc hcc I)
    (fun r hr k hk => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr k hk)
    (by rw [e76]; exact fun I hI => X.shake I (by rw [hI]; decide)) X.shakeLen X.shakeBytes
  rw [keep 2496 64 (by omega) (by omega), keep 2272 32 (by omega) (by omega), keep 2304 32 (by omega) (by omega),
    cw] at tl
  obtain ⟨mT, RT⟩ := reach3_of_reach E ⟨13267, R, MC, 2048⟩ mC _ tl (by intro e; split at e <;> cases e)
  obtain ⟨bufT, RT4⟩ := reach4_of_reach3 E _ _ bufC RT (by intro e; split at e <;> cases e)
  exact ⟨mT, bufT, reach4_trans RA4 (reach4_trans RB4 (reach4_trans RC4 RT4))⟩

/-- The challenge stage and the tail for the tape of n more blocks: the record when the first block
    supplies the draws, the refill otherwise. -/
theorem stageTail_n44 (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (sigoff : Nat) (ct : List Nat) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l44 (sgnOf (tapeN H P n ct)) ((tapeN H P n ct).drop 8) = some c) :
    StageTail44 E key H fw helper sigoff dir ct c := by
  have e1 : sgnOf (tapeN H P n ct) = sgnOf (H ct) :=
    sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.shakeLen]; omega))
  have e2 : (tapeN H P n ct).drop 8 = (H ct).drop 8 ++ blocks P n (absorb P ct) :=
    List.drop_append_of_le_length (by rw [X.shakeLen]; decide)
  rw [e1, e2] at hc
  by_cases hno : (accepted 39 217 ((H ct).drop 8)).length = 39
  · exact stageTail_rec44 key H E xs impl helper hash fw T callee addr dir X sigoff ct c
      (sample_first44 _ _ _ (fun v hv => X.shakeBytes ct v (List.mem_of_mem_drop hv)) c hno hc)
  · exact stageTail_refill44 key H E xs impl helper hash fw T callee addr dir X P Y sigoff ct n c hno hc

end MLDSA.KS.H44
