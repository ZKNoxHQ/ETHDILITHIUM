/- SPDX-License-Identifier: MIT
   L5h: `verify(bytes,bytes32,bytes)` of DFQ44X2 with the refill of the challenge (any number of SHAKE256
   blocks), against the base model and against FIPS 204 ML-DSA.Verify, in both directions
   (port of MLDSA/KS/Host/Full.lean, L1c/Reach.lean, L1c/Complete.lean and Headline/IffH.lean to ML-DSA-44).

   L5f proves the frame for a challenge drawn from the first block of SHAKE256(c̃) (hypothesis on
   SampleInBall). Here the tape is `tapeN H P n`, the answer of the helper on c̃ followed by n blocks of
   the sponge of P, and the frame draws the challenge from as many blocks as it needs (Refill44.lean);
   when the sampler never ends, the frame does not end (Loop44.lean).

   dfq44x2_verify_gen: the frame for any tape Tp with a stage tail (`StageTail44`) for each challenge.
   dfq44x2_verify_n: the frame returns the verdict of `coreNoble .l44 (xofN H P n)`, for every n.
   XofN44, core_xofN44, xofN44_fips, xofN44_shakeH: the XOF of FIPS 202 at the budgets (a, n + 1) is
     the XOF of the helper `shakeK` (or `shakeH`) with the permutation `keccakF`.
   verify3_div44: a well-formed signature whose sampler never ends on `tapeN H P n c̃`: no halted state.
   dfq44x2_verify_verdict_gen, dfq44x2_verify_iff_gen: for a helper function H whose XOF is FIPS 202 at
     every budget, the frame returns the verdict of FIPS 204, and returns the success word iff FIPS 204
     accepts (`FIPS204.Verdict .l44 pk msg sig [] true`), with no hypothesis on SampleInBall.
   dfq44x2_verify_nist_full, dfq44x2_verify_iff_full: the same with the helper `shakeK` (the statements
     of L5f without the one-block hypothesis); `_H`: with `shakeH`, the function of the helper code. -/
import L5h.Loop44
import L5f.Nist44
import MLDSA.KS.Host.Full
import L1b.Nist
import MLDSA.KS.Helper.S.Main2

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Host (Abi3 OKW FAILW SigAt verdict xofT xofN rm_of_getD take_lt map_toNat_ofNat getD_map_toNat
  getD_append_l getD_append_r getD_take' blockOK_congr signs_of draws_of PermEnv tapeN tapeN_lt tapeN_len8
  NoHalt shakeK keccakF squeeze absorb squeeze_take map_ofNat_toNat shake256_shakeP fips_hash fips_ball
  shake256_tape shakeK_lt shakeK_length verify_lift key_at)
open MLDSA.KS.Helper (shakeH shakeH_bytes toNat_bytes)
open MLDSA.KS.R44 (RecCode44 stage_tail44)
open MLDSA.KS.L5e (ZRange44 zcoef44)

set_option maxHeartbeats 1600000 in
/-- `verify(bytes,bytes32,bytes)` of DFQ44X2 returns the verdict of the base model at level .l44 whose
    hashes and challenge tape are those of the helper. -/
theorem dfq44x2_verify_gen (key : Key) (H Tp : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (ST : ∀ c, sampleNoble .l44 (sgnOf (Tp ((sig.take 32).map UInt8.toNat)))
        ((Tp ((sig.take 32).map UInt8.toNat)).drop 8) = some c →
      StageTail44 E key H fw helper (4 + so + 32) dir ((sig.take 32).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l44 (xofT H Tp) key msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  rcases core_cases44 (xofT H Tp) key msg sig [] b hb with ⟨hl, rfl⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hc, rfl⟩
  · -- another length
    exact end5_of_end E xs (by intro e; cases e) (entry_length E impl helper hash fw X.host po so sig.length A hl [] _ 0 [])
  · -- the hint section is rejected
    have A' : Abi3 E po so 2420 := hl ▸ A
    have r1 := entry_setup E impl helper hash fw X.host po so A' X.helperHash [] (fun _ => 0) 0 []
    have r2 := decode_reject E impl helper hash fw X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) fw
      0x24ad318 [] (e6 E fun _ => 0) 0 []
      (Or.inl (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn))
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  · -- a polynomial of the response is out of range
    have A' : Abi3 E po so 2420 := hl ▸ A
    have r1 := entry_setup E impl helper hash fw X.host po so A' X.helperHash [] (fun _ => 0) 0 []
    have nz : ¬ ∀ j, j < 4 → ZRange44 (cdOfL (kPoly44 E.toEnv.cd (4 + so + 32) j)) := by
      intro h
      have := (good_iff44 _ _ sig hl hs).mpr h
      rw [hg] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj4, hnz⟩ := Classical.not_imp.mp hj
    have r2 := decode_reject E impl helper hash fw X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) fw
      0x24ad318 [] (e6 E fun _ => 0) 0 [] (Or.inr ⟨j, hj4, hnz⟩)
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  · -- the comparison of c̃
    have A' : Abi3 E po so 2420 := hl ▸ A
    have r1 := entry_setup E impl helper hash fw X.host po so A' X.helperHash [] (fun _ => 0) 0 []
    obtain ⟨eb, e98, emsg, eok, efail⟩ := e6_read E (fun _ => 0) hz0
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp1, hl32⟩ := decode_accept E impl helper hash fw X.host callee
      X.self (4 + so + 32) hsg helper (4 + so + 32) fw 0x24ad318 [] (e6 E fun _ => 0) eb 0 [] hr
      (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn) ((good_iff44 _ _ sig hl hs).mp hg)
    -- the message hash
    have tl : wordAt M1 0x3580 = 98 := by
      rw [← e98]
      apply Rec.wordAt_congr
      intro j hj
      exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
    have hm1 : ∀ i, i < 34 → M1 (0x35e0 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat := by
      intro i hi
      rw [hfr1 _ (Or.inr (by omega)) (Or.inr (by omega)), emsg i hi]
      by_cases h2 : i < 2
      · rw [if_pos h2, if_pos h2]
      · rw [if_neg h2, if_neg h2, show 34 + i = 36 + (i - 2) by omega, hm _ (by omega)]
    have hT := transcript_eq44 E M1 key msg hml X.trLen (by rw [X.root]; exact X.dirTr) hm1
    have r3 := mu_run E xs impl helper hash fw X.host helper (4 + so + 32) fw 0x24ad318 [] M1 2048 o1
      (by rw [X.root]; exact X.rootSize) 98 tl (by decide) (by decide)
      (H (readMem (u1 E M1) 0x35a0 98)) (X.shake _ (by rw [rm_length]; decide)) (X.shakeLen _)
    rw [hT] at r3
    generalize hTm : (msgN key.tr [] msg).map UInt8.toNat = Tm at r3
    obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2_read E M1 hM1 (H Tm) (X.shakeBytes Tm) (by rw [X.shakeLen]; decide)
      (by rw [X.root]; exact X.codeBytes)
    -- the memory at the challenge stage
    have keep : ∀ a n, 2560 ≤ a → a + n ≤ 13728 → readMem (u2 E M1 (H Tm)) a n = readMem M1 a n := fun a n h1 h2 =>
      rm_ext _ _ a a n (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have keepw : ∀ a, 2560 ≤ a → a + 32 ≤ 13728 → wordAt (u2 E M1 (H Tm)) a = wordAt M1 a := fun a h1 h2 =>
      Rec.wordAt_congr _ _ a (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have hct2 : readMem (u2 E M1 (H Tm)) 11552 32 = (sig.take 32).map UInt8.toNat := by
      rw [keep _ _ (by omega) (by omega)]
      apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
      intro i hi
      rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
    have hc' : sampleNoble .l44 (sgnOf (Tp ((sig.take 32).map UInt8.toNat)))
        ((Tp ((sig.take 32).map UInt8.toNat)).drop 8) = some c := by
      rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
      exact hc
    have hz : ∀ j, j < 4 → BlockOK (zN44 (fields .l44 sig) j) (readMem (u2 E M1 (H Tm)) (3328 + 2048 * j) 2048) := by
      intro j hj
      rw [keep _ _ (by omega) (by omega)]
      apply blockOK_congr _ _ _ _ (hblk j hj)
      intro k hk
      rw [fields44]
      exact L5e.zcoef44_noble _ _ j (kPoly44_poly _ _ sig hl hs j hj) k hk
    have hS : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (wordAt (u2 E M1 (H Tm)) (2336 + 32 * cc)) I =
        runCode (S44.slabCode key (L5c.first44 cc) (L5c.nq44 cc) (L5c.st44 cc) ++ dir cc) I := by
      intro cc hcc I
      have e : wordAt (u2 E M1 (H Tm)) (2336 + 32 * cc) = addr cc := by
        apply Rec.wordAt_bytes _ _ _ (X.addrLt cc)
        intro i hi
        cases cc with
        | zero => rw [hroot i hi, X.root]
        | succ n =>
          rw [show 2336 + 32 * (n + 1) + i = 2368 + (32 * n + i) by omega, hdir _ (by omega), X.root,
            ← Nat.add_assoc]
          exact X.dirAddr n (by omega) i hi
      rw [e]
      exact X.slab cc hcc I
    have e64 : wordAt (u2 E M1 (H Tm)) 64 = 0x5de0 := by
      rw [← hfp1]
      exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
    have r4 := ST c hc' (zN44 (fields .l44 sig)) hr [0xfdb52ce7, 0x24ad318] (u2 E M1 (H Tm)) 136 (H Tm) hM2 hct2
      (by rw [keepw _ (by omega) (by omega)]; exact hl32) (by rw [e64]; decide) (by rw [e64]; decide) hz
      (fun r hr4 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr4 k) hS
    have r4' := end5_of_end E xs (by intro e; split at e <;> cases e) r4
    have r := run5_end (run5_trans (run5_of_run E xs (run_trans r1 r2)) r3) r4'
    -- the returned word
    have eok2 : readMem (u2 E M1 (H Tm)) 2272 32 = wordBytes OKW := by
      rw [← eok]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have efail2 : readMem (u2 E M1 (H Tm)) 2304 32 = wordBytes FAILW := by
      rw [← efail]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have emu : readMem (u2 E M1 (H Tm)) 2496 64 = (H Tm).take 64 := by
      apply rm_of_getD _ _ _ _ (by rw [List.length_take, X.shakeLen]; rfl)
      intro i hi
      rw [hmu i hi, getD_take' _ _ _ _ hi]
    rw [eok2, efail2, emu] at r
    -- the input of the last hash and the comparison
    have ez : L5b.zOf44 (fun j => if j < 4 then zN44 (fields .l44 sig) j else c) = responseN .l44 (fields .l44 sig) := by
      unfold L5b.zOf44 responseN
      apply congrArg List.toArray
      apply List.map_congr_left
      intro j hj
      show transformE false (if j < 4 then zN44 (fields .l44 sig) j else c) = _
      rw [if_pos (List.mem_range.mp hj), transform_eq]
      rfl
    have ec : L5b.cOf44 (fun j => if j < 4 then zN44 (fields .l44 sig) j else c) = transformN false c := by
      show transformE false (if (4 : Nat) < 4 then zN44 (fields .l44 sig) 4 else c) = _
      rw [if_neg (by decide), transform_eq]
    rw [ez, ec] at r
    have ew : ((List.range 4).flatMap fun r =>
        (nobleRow .l44 key (responseN .l44 (fields .l44 sig)) (transformN false c) hr r).map UInt8.toNat) =
        (wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat := by
      unfold wN
      rw [List.map_flatMap]
      rfl
    rw [ew] at r
    have ein : (H Tm).take 64 ++ (wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat =
        ((xofT H Tp).hash (msgN key.tr [] msg) 64 ++ wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat := by
      rw [List.map_append]
      show _ = (((H ((msgN key.tr [] msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat ++ _
      rw [hTm, map_toNat_ofNat _ (take_lt _ _ (X.shakeBytes Tm))]
    rw [ein] at r
    have cmp := cmp32 sig (by omega)
      (H (((xofT H Tp).hash (msgN key.tr [] msg) 64 ++ wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat))
      (by rw [X.shakeLen]; decide) (X.shakeBytes _) (fun a => (E.toEnv.cd a).toNat) (4 + so + 32)
      (fun i hi => by show (E.toEnv.cd (4 + so + 32 + i)).toNat = _; rw [hs i (by omega)])
    unfold verdict
    by_cases hcmp : sig.take 32 = (xofT H Tp).hash
        ((xofT H Tp).hash (msgN key.tr [] msg) 64 ++ wN .l44 key (fields .l44 sig) hr c) 32
    · rw [if_pos (cmp.mpr hcmp)] at r
      rw [decide_eq_true hcmp, if_pos rfl]
      exact r
    · rw [if_neg (fun h => hcmp (cmp.mp h))] at r
      rw [decide_eq_false hcmp, if_neg (by decide)]
      exact r


/-- `verify(bytes,bytes32,bytes)` of DFQ44X2 returns the verdict of the base model whose challenge is
    drawn from the answer of the helper on c̃ followed by n blocks of the sponge of P. -/
theorem dfq44x2_verify_n (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (n : Nat) (b : Bool) (hb : coreNoble .l44 (xofN H P n) key msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq44x2_verify_gen key H (tapeN H P n) E xs impl helper hash fw T callee addr dir X
    (fun I => tapeN_lt H P n I (X.shakeBytes I)) (fun I => tapeN_len8 H P n I (X.shakeLen I)) po so msg sig A hml hm hs
    (fun c hc => stageTail_n44 key H E xs impl helper hash fw T callee addr dir X P Y (4 + so + 32) _ n c hc) b hb

/-! The XOF. -/

/-- An XOF of the base model that the helper and the sponge of P compute, at level .l44: the 64-byte
    and 32-byte hashes are prefixes of the answer of the helper, and the tape of the challenge is this
    answer followed by n blocks of the sponge of P. -/
structure XofN44 (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat) : Prop where
  h64 : ∀ I, X0.hash I 64 = ((H (I.map UInt8.toNat)).take 64).map UInt8.ofNat
  h32 : ∀ I, X0.hash I 32 = ((H (I.map UInt8.toNat)).take 32).map UInt8.ofNat
  tape : ∀ ct, X0.ball ct = (tapeN H P n (ct.map UInt8.toNat)).map UInt8.ofNat

theorem core_xofN44 (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hx : XofN44 X0 H P n) (key : Key) (msg sig ctx : Bytes) :
    coreNoble .l44 X0 key msg sig ctx = coreNoble .l44 (xofN H P n) key msg sig ctx := by
  have a64 : ∀ I, (xofN H P n).hash I 64 = X0.hash I 64 := fun I => (hx.h64 I).symm
  have a32 : ∀ I, (xofN H P n).hash I 32 = X0.hash I 32 := fun I => (hx.h32 I).symm
  have at' : ∀ ct, (xofN H P n).ball ct = X0.ball ct := fun ct => (hx.tape ct).symm
  unfold coreNoble
  rw [show Level.l44.ct = 32 from rfl]
  simp only [a64, a32, at']

/-- The XOF `fips blocksA (n + 1)` of the base model (SHAKE of FIPS 202) is the XOF of the helper
    `shakeK` and the permutation `keccakF` with n blocks of refill (also the witness that `XofN44` holds). -/
theorem xofN44_fips (blocksA n : Nat) : XofN44 (fips blocksA (n + 1)) shakeK keccakF n where
  h64 I := by
    rw [fips_hash, show shakeK (I.map UInt8.toNat) = squeeze (absorb keccakF (I.map UInt8.toNat)) 136 from rfl,
      squeeze_take _ 64 136 (by decide), ← map_ofNat_toNat (shake256 I 64), shake256_shakeP I 64 (by decide)]
    rfl
  h32 I := by
    rw [fips_hash, show shakeK (I.map UInt8.toNat) = squeeze (absorb keccakF (I.map UInt8.toNat)) 136 from rfl,
      squeeze_take _ 32 136 (by decide), ← map_ofNat_toNat (shake256 I 32), shake256_shakeP I 32 (by decide)]
    rfl
  tape ct := by rw [fips_ball, ← shake256_tape, map_ofNat_toNat]

/-- The same for `shakeH`, the function that the code of the SHAKE helper computes. -/
theorem xofN44_shakeH (blocksA n : Nat) : XofN44 (fips blocksA (n + 1)) shakeH keccakF n where
  h64 I := by rw [shakeH_bytes _ (toNat_bytes I)]; exact (xofN44_fips blocksA n).h64 I
  h32 I := by rw [shakeH_bytes _ (toNat_bytes I)]; exact (xofN44_fips blocksA n).h32 I
  tape ct := by
    rw [(xofN44_fips blocksA n).tape ct]
    unfold tapeN
    rw [shakeH_bytes _ (toNat_bytes ct)]

/-! The base model without a verdict. -/

/-- The base model has no verdict only on a well-formed signature whose hints and response pass and
    whose challenge the sampler does not draw. -/
theorem core_none44 (X0 : Xof) (key : Key) (msg sig ctx : Bytes) (h : coreNoble .l44 X0 key msg sig ctx = none) :
    sig.length = 2420 ∧ ∃ hr, hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr ∧
      goodN .l44 (fields .l44 sig) = true ∧
      sampleNoble .l44 (signs (X0.ball (sig.take 32))) (draws (X0.ball (sig.take 32))) = none := by
  unfold coreNoble at h
  simp only [bind, pure] at h
  by_cases hl : sig.length = 2420
  · rw [if_neg (by rw [hl]; decide)] at h
    simp only [Option.bind] at h
    cases hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) with
    | none =>
      rw [hn] at h
      cases h
    | some hr =>
      rw [hn] at h
      simp only [] at h
      cases hg : goodN .l44 (fields .l44 sig) with
      | false =>
        rw [hg] at h
        cases h
      | true =>
        rw [hg] at h
        simp only [Bool.not_true, Bool.false_eq_true, if_false] at h
        refine ⟨hl, hr, rfl, rfl, ?_⟩
        cases hc : sampleNoble .l44 (signs (X0.ball (sig.take 32))) (draws (X0.ball (sig.take 32))) with
        | none => rfl
        | some c =>
          rw [show Level.l44.ct = 32 from rfl, hc] at h
          cases h
  · rw [if_pos (by simpa [show Level.l44.sigBytes = 2420 from rfl] using hl)] at h
    cases h

/-- The verification of the base model on a key it expands is its core on that key. -/
theorem verify_of_core44 (X0 : Xof) (pk msg sig ctx : Bytes) (key : Key) (hkey : expandNoble .l44 X0 pk = some key)
    (hpk : pk.length = 1312) (hctx : ctx.length ≤ 255)
    (b : Bool) (hb : coreNoble .l44 X0 key msg sig ctx = some b) : verifyNoble .l44 X0 pk msg sig ctx = some b := by
  unfold verifyNoble
  rw [if_neg (by simp [hpk, show Level.l44.pkBytes = 1312 from rfl]; omega)]
  show (expandNoble .l44 X0 pk).bind (fun key => coreNoble .l44 X0 key msg sig ctx) = some b
  rw [hkey]
  exact hb

/-! Divergence. -/

/-- `verify(bytes,bytes32,bytes)` on a signature of 2,420 bytes whose hints and response pass: when the
    sampler never draws the challenge from the tape `tapeN H P n c̃`, the frame does not end (Evm5). -/
theorem verify3_div44 (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hl : sig.length = 2420) (hr : Rows)
    (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr) (hg : goodN .l44 (fields .l44 sig) = true)
    (hnv : ∀ n c, sampleNoble .l44 (sgnOf (tapeN H P n ((sig.take 32).map UInt8.toNat)))
      ((tapeN H P n ((sig.take 32).map UInt8.toNat)).drop 8) ≠ some c) :
    NoHalt5 E xs ⟨0, [], fun _ => 0, 0⟩ [] := by
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have A' : Abi3 E po so 2420 := hl ▸ A
  have r1 := entry_setup E impl helper hash fw X.host po so A' X.helperHash [] (fun _ => 0) 0 []
  obtain ⟨eb, e98, emsg, eok, efail⟩ := e6_read E (fun _ => 0) hz0
  obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp1, hl32⟩ := decode_accept E impl helper hash fw X.host callee
    X.self (4 + so + 32) hsg helper (4 + so + 32) fw 0x24ad318 [] (e6 E fun _ => 0) eb 0 [] hr
    (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn) ((good_iff44 _ _ sig hl hs).mp hg)
  -- the message hash
  have tl : wordAt M1 0x3580 = 98 := by
    rw [← e98]
    apply Rec.wordAt_congr
    intro j hj
    exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
  have hm1 : ∀ i, i < 34 → M1 (0x35e0 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat := by
    intro i hi
    rw [hfr1 _ (Or.inr (by omega)) (Or.inr (by omega)), emsg i hi]
    by_cases h2 : i < 2
    · rw [if_pos h2, if_pos h2]
    · rw [if_neg h2, if_neg h2, show 34 + i = 36 + (i - 2) by omega, hm _ (by omega)]
  have hT := transcript_eq44 E M1 key msg hml X.trLen (by rw [X.root]; exact X.dirTr) hm1
  have r3 := mu_run E xs impl helper hash fw X.host helper (4 + so + 32) fw 0x24ad318 [] M1 2048 o1
    (by rw [X.root]; exact X.rootSize) 98 tl (by decide) (by decide)
    (H (readMem (u1 E M1) 0x35a0 98)) (X.shake _ (by rw [rm_length]; decide)) (X.shakeLen _)
  rw [hT] at r3
  generalize hTm : (msgN key.tr [] msg).map UInt8.toNat = Tm at r3
  obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2_read E M1 hM1 (H Tm) (X.shakeBytes Tm) (by rw [X.shakeLen]; decide)
    (by rw [X.root]; exact X.codeBytes)
  -- the memory at the challenge stage
  have keep : ∀ a n, 2560 ≤ a → a + n ≤ 13728 → readMem (u2 E M1 (H Tm)) a n = readMem M1 a n := fun a n h1 h2 =>
    rm_ext _ _ a a n (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have keepw : ∀ a, 2560 ≤ a → a + 32 ≤ 13728 → wordAt (u2 E M1 (H Tm)) a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have hct2 : readMem (u2 E M1 (H Tm)) 11552 32 = (sig.take 32).map UInt8.toNat := by
    rw [keep _ _ (by omega) (by omega)]
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  have e64 : wordAt (u2 E M1 (H Tm)) 64 = 0x5de0 := by
    rw [← hfp1]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
  have D := stage_div44 key H E xs impl helper hash fw T callee addr dir X P Y (4 + so + 32) _ hnv
    [0xfdb52ce7, 0x24ad318] (u2 E M1 (H Tm)) 136 (H Tm) hM2 hct2
    (by rw [keepw _ (by omega) (by omega)]; exact hl32) (by rw [e64]; decide) (by rw [e64]; decide)
  exact div5_of_run5 (run5_trans (run5_of_run E xs (run_trans r1 r2)) r3) (nohalt5_of_nohalt E xs _ _ D)

end MLDSA.KS.H44
