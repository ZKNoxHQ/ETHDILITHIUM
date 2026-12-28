/- SPDX-License-Identifier: MIT
   L5h: `verify(bytes,bytes,bytes,bytes)` of DFQ44X2 from the first byte of the runtime to RETURN, against
   the base model (port of the second part of MLDSA/KS/Host/Ctx.lean to ML-DSA-44).

   ctx_tail44: from the challenge stage to RETURN, for any memory that holds µ at 2496, the root key
     contract and its directory, and what the decode stage left; the frame returns the word 1 exactly when
     c̃ is the hash of µ followed by the w1 encoding (any tape `Tp` with its stage tails `StageTail44`).
   MuRun44: the stage that computes µ, from the decode stage (21827) to the challenge stage (22040), as
     the proof uses it; mu_ne800_44 gives it when the transcript does not have 800 bytes (one call of the
     helper); Ctx800_44.lean gives it when it has (the sponge of the host).
   ctx_core44: the frame returns `verdictC b` when the base model with the XOF `xofT H Tp` returns b, for a
     signature of 2,420 bytes and a context of at most 255 bytes. -/
import L5h.CtxEntry44
import L5h.Refill44

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (Abi4 SigAt verdictC xofT rm_of_getD take_lt map_toNat_ofNat getD_map_toNat getD_take'
  blockOK_congr signs_of draws_of)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt)
open MLDSA.KS.L5e (ZRange44 zcoef44)

set_option maxHeartbeats 1600000 in
/-- From the challenge stage to RETURN on the path of `verify(bytes,bytes,bytes,bytes)`. -/
theorem ctx_tail44 (key : Key) (H Tp : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (so : Nat) (msg sig ctx : Bytes) (hl : sig.length = 2420) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hr : Rows) (c : Nat → Nat)
    (hcc : sampleNoble .l44 (signs ((xofT H Tp).ball (sig.take 32))) (draws ((xofT H Tp).ball (sig.take 32))) = some c)
    (ST : ∀ c, sampleNoble .l44 (sgnOf (Tp ((sig.take 32).map UInt8.toNat)))
        ((Tp ((sig.take 32).map UInt8.toNat)).drop 8) = some c →
      StageTail44 E key H fw helper (4 + so + 32) dir ((sig.take 32).map UInt8.toNat) c)
    (M1 M2 : Nat → Nat) (rds2 : Nat) (buf2 : List Nat) (h32 : wordAt M1 11520 = 32)
    (hfa : 15616 ≤ wordAt M2 64) (hfb : wordAt M2 64 < 2^32)
    (hmask : ∀ r, r < 4 → ∀ k, (wordAt M1 (3200 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k)
    (hblk : ∀ j, j < 4 → BlockOK (zcoef44 (cdOfL (kPoly44 E.toEnv.cd (4 + so + 32) j))) (readMem M1 (3328 + 2048 * j) 2048))
    (hct : ∀ i, i < 32 → M1 (11552 + i) = (E.toEnv.cd (4 + so + 32 + i)).toNat)
    (eok : readMem M1 2272 32 = wordBytes 1) (efail : readMem M1 2304 32 = wordBytes 0)
    (hM2 : ∀ a, M2 a < 256)
    (hmu : readMem M2 2496 64 = (H ((msgN key.tr ctx msg).map UInt8.toNat)).take 64)
    (hroot : ∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0))
    (hdir : ∀ i, i < 128 → M2 (2368 + i) = E.extcode (E.sload 0) (17898 + i))
    (hkeep : ∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2560 ≤ a ∧ a < 13728) → M2 a = M1 a) :
    RunEnd E ⟨22040, [0x2d00, fw, helper, 4 + so + 32, 0x67874cf], M2, rds2⟩ buf2
      (.ret (verdictC (decide (sig.take 32 = (xofT H Tp).hash
        ((xofT H Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c) 32)))) := by
  generalize hTm : (msgN key.tr ctx msg).map UInt8.toNat = Tm at hmu
  have keep : ∀ a n, 2560 ≤ a → a + n ≤ 13728 → readMem M2 a n = readMem M1 a n := fun a n h1 h2 =>
    rm_ext _ _ a a n (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have keepw : ∀ a, 2560 ≤ a → a + 32 ≤ 13728 → wordAt M2 a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have hct2 : readMem M2 11552 32 = (sig.take 32).map UInt8.toNat := by
    rw [keep _ _ (by omega) (by omega)]
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  have hc' : sampleNoble .l44 (sgnOf (Tp ((sig.take 32).map UInt8.toNat)))
      ((Tp ((sig.take 32).map UInt8.toNat)).drop 8) = some c := by
    rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
    exact hcc
  have hz : ∀ j, j < 4 → BlockOK (zN44 (fields .l44 sig) j) (readMem M2 (3328 + 2048 * j) 2048) := by
    intro j hj
    rw [keep _ _ (by omega) (by omega)]
    apply blockOK_congr _ _ _ _ (hblk j hj)
    intro k hk
    rw [fields44]
    exact L5e.zcoef44_noble _ _ j (kPoly44_poly _ _ sig hl hs j hj) k hk
  have hS : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (wordAt M2 (2336 + 32 * cc)) I =
      runCode (S44.slabCode key (L5c.first44 cc) (L5c.nq44 cc) (L5c.st44 cc) ++ dir cc) I := by
    intro cc hcc3 I
    have e : wordAt M2 (2336 + 32 * cc) = addr cc := by
      apply Rec.wordAt_bytes _ _ _ (X.addrLt cc)
      intro i hi
      cases cc with
      | zero => rw [hroot i hi, X.root]
      | succ n =>
        rw [show 2336 + 32 * (n + 1) + i = 2368 + (32 * n + i) by omega, hdir _ (by omega), X.root,
          ← Nat.add_assoc]
        exact X.dirAddr n (by omega) i hi
    rw [e]
    exact X.slab cc hcc3 I
  have r := ST c hc' (zN44 (fields .l44 sig)) hr [0x67874cf] M2 rds2 buf2 hM2 hct2
    (by rw [keepw _ (by omega) (by omega)]; exact h32) hfa hfb hz
    (fun r hr4 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr4 k) hS
  dsimp only at r
  -- the returned word
  have eok2 : readMem M2 2272 32 = wordBytes 1 := by
    rw [← eok]
    exact rm_ext _ _ _ _ _ (fun j hj => hkeep _ (Or.inl (by omega)))
  have efail2 : readMem M2 2304 32 = wordBytes 0 := by
    rw [← efail]
    exact rm_ext _ _ _ _ _ (fun j hj => hkeep _ (Or.inl (by omega)))
  rw [eok2, efail2, hmu] at r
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
      ((xofT H Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat := by
    rw [List.map_append]
    show _ = (((H ((msgN key.tr ctx msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat ++ _
    rw [hTm, map_toNat_ofNat _ (take_lt _ _ (X.shakeBytes Tm))]
  rw [ein] at r
  have cmp := cmp32 sig (by omega)
    (H (((xofT H Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat))
    (by rw [X.shakeLen]; decide) (X.shakeBytes _) (fun a => (E.toEnv.cd a).toNat) (4 + so + 32)
    (fun i hi => by show (E.toEnv.cd (4 + so + 32 + i)).toNat = _; rw [hs i (by omega)])
  unfold verdictC
  by_cases hcmp : sig.take 32 = (xofT H Tp).hash
      ((xofT H Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c) 32
  · rw [if_pos (cmp.mpr hcmp)] at r
    rw [decide_eq_true hcmp, if_pos rfl]
    exact r
  · rw [if_neg (fun h => hcmp (cmp.mp h))] at r
    rw [decide_eq_false hcmp, if_neg (by decide)]
    exact r

/-- The stage that computes µ, as the rest of the proof uses it: from the end of the decode stage to
    the challenge stage, with the first 64 bytes of H of the transcript at 2496, the address of the root
    key contract and the directory, and the memory of the decode stage elsewhere. -/
def MuRun44 (E : Env3) (xs : Nat → Nat) (H : List Nat → List Nat) (key : Key) (helper fw so : Nat)
    (msg ctx : Bytes) : Prop :=
  ∀ (M1 : Nat → Nat) (rds : Nat) (buf : List Nat), (∀ a, M1 a < 256) →
    wordAt M1 0x3580 = 66 + ctx.length + msg.length → wordAt M1 64 = 0x5de0 →
    readMem (u1 E M1) 0x35a0 (66 + ctx.length + msg.length) = (msgN key.tr ctx msg).map UInt8.toNat →
    ∃ M2 rds2 buf2, Run5 E xs ⟨21827, 0x2d00 :: helper :: (4 + so + 32) :: fw :: 584 :: 0x67874cf :: [], M1, rds⟩ buf
        ⟨22040, [0x2d00, fw, helper, 4 + so + 32, 0x67874cf], M2, rds2⟩ buf2 ∧
      (∀ a, M2 a < 256) ∧ readMem M2 2496 64 = (H ((msgN key.tr ctx msg).map UInt8.toNat)).take 64 ∧
      (∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0)) ∧
      (∀ i, i < 128 → M2 (2368 + i) = E.extcode (E.sload 0) (17898 + i)) ∧
      (∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2560 ≤ a ∧ a < 13728) → M2 a = M1 a) ∧
      15616 ≤ wordAt M2 64 ∧ wordAt M2 64 < 2^32

/-- A transcript whose length is not 800: one call of the helper. -/
theorem mu_ne800_44 (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir) (so : Nat) (msg ctx : Bytes)
    (hlt : 66 + ctx.length + msg.length < 2^256) (h800 : 66 + ctx.length + msg.length ≠ 800) :
    MuRun44 E xs H key helper fw so msg ctx := by
  intro M1 rds buf hM1 tl hfp hT
  have r3 := mu_runC44 E xs impl helper hash fw X.host helper (4 + so + 32) fw 0x67874cf [] M1 rds buf
    (by rw [X.root]; exact X.rootSize) (66 + ctx.length + msg.length) tl hlt h800
    (H (readMem (u1 E M1) 0x35a0 (66 + ctx.length + msg.length)))
    (X.shake _ (by rw [rm_length]; exact h800)) (X.shakeLen _)
  rw [hT] at r3
  generalize hTm : (msgN key.tr ctx msg).map UInt8.toNat = Tm at r3
  obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2_read E M1 hM1 (H Tm) (X.shakeBytes Tm) (by rw [X.shakeLen]; decide)
    (by rw [X.root]; exact X.codeBytes)
  have e64 : wordAt (u2 E M1 (H Tm)) 64 = 0x5de0 := by
    rw [← hfp]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
  refine ⟨u2 E M1 (H Tm), 136, H Tm, r3, hM2, ?_, hroot, hdir, fun a ha => hfr2 a (by omega) (by omega),
    by rw [e64]; decide, by rw [e64]; decide⟩
  apply rm_of_getD _ _ _ _ (by rw [List.length_take, X.shakeLen]; rfl)
  intro i hi
  rw [hmu i hi, getD_take' _ _ _ _ hi]

/-- `verify(bytes,bytes,bytes,bytes)` from the first byte of the runtime to RETURN, for either way of
    computing µ and for any tape `Tp` of the challenge whose challenge stage and tail are given. -/
theorem ctx_core44 (key : Key) (H Tp : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key H impl helper hash fw T callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255) (hmu : MuRun44 E xs H key helper fw so msg ctx)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (ST : ∀ c, sampleNoble .l44 (sgnOf (Tp ((sig.take 32).map UInt8.toNat)))
        ((Tp ((sig.take 32).map UInt8.toNat)).drop 8) = some c →
      StageTail44 E key H fw helper (4 + so + 32) dir ((sig.take 32).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l44 (xofT H Tp) key msg sig ctx = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) := by
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hmlt : msg.length < 2^64 := by have := A.mob; have := A.size; omega
  have A' : Abi4 E po mo so co msg.length 2420 ctx.length := hsl ▸ A
  have r1 := entry_setupC44 E impl helper hash fw X.host po mo so co msg.length ctx.length A' hcl X.helperHash []
    (fun _ => 0) 0 []
  obtain ⟨eb, elen, etr, eok, efail⟩ := e6c44_read E (fun _ => 0) hz0 ctx.length msg.length (4 + co + 32)
    (4 + mo + 32) hcl hmlt
  rcases core_cases44 (xofT H Tp) key msg sig ctx b hb with ⟨hl, _⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hcc, rfl⟩
  · exact absurd hsl hl
  · -- the hint section is rejected
    have r2 := decode_rejectC44 E impl helper hash fw X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) fw
      0x67874cf [] (e6c44 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 []
      (Or.inl (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn))
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  · -- a polynomial of the response is out of range
    have nz : ¬ ∀ j, j < 4 → ZRange44 (cdOfL (kPoly44 E.toEnv.cd (4 + so + 32) j)) := by
      intro h
      have := (good_iff44 _ _ sig hl hs).mpr h
      rw [hg] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj4, hnz⟩ := Classical.not_imp.mp hj
    have r2 := decode_rejectC44 E impl helper hash fw X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) fw
      0x67874cf [] (e6c44 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 []
      (Or.inr ⟨j, hj4, hnz⟩)
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  · -- the comparison of c̃
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp, hl32⟩ := decode_acceptC44 E impl helper hash fw X.host
      callee X.self (4 + so + 32) hsg helper (4 + so + 32) fw 0x67874cf []
      (e6c44 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) eb 0 [] hr
      (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn) ((good_iff44 _ _ sig hl hs).mp hg)
    -- the message hash
    have tl : wordAt M1 0x3580 = 66 + ctx.length + msg.length := by
      rw [← elen]
      apply Rec.wordAt_congr
      intro j hj
      exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
    have hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x35e0 + i) =
        if i = 0 then 0 else if i = 1 then ctx.length else if i < 2 + ctx.length then (ctx.getD (i - 2) 0).toNat
          else (msg.getD (i - 2 - ctx.length) 0).toNat := by
      intro i hi
      rw [hfr1 _ (Or.inr (by omega)) (Or.inr (by omega)), etr i hi]
      by_cases h0 : i = 0
      · rw [if_pos h0, if_pos h0]
      · rw [if_neg h0, if_neg h0]
        by_cases h1 : i = 1
        · rw [if_pos h1, if_pos h1]
        · rw [if_neg h1, if_neg h1]
          by_cases h2 : i < 2 + ctx.length
          · rw [if_pos h2, if_pos h2, hc _ (by omega)]
          · rw [if_neg h2, if_neg h2, hm _ (by omega)]
    have hT := transcript_eqC44 E M1 key msg ctx X.trLen hcl (by rw [X.root]; exact X.dirTr) hm1
    obtain ⟨M2, rds2, buf2, r3, hM2, hmu2, hroot, hdir, hkeep, hfa, hfb⟩ := hmu M1 2048 o1 hM1 tl hfp hT
    -- from the challenge stage to RETURN
    have eok1 : readMem M1 2272 32 = wordBytes 1 := by
      rw [← eok]
      exact rm_ext _ _ _ _ _ (fun j hj => hfr1 _ (Or.inr (by omega)) (Or.inl (by omega)))
    have efail1 : readMem M1 2304 32 = wordBytes 0 := by
      rw [← efail]
      exact rm_ext _ _ _ _ _ (fun j hj => hfr1 _ (Or.inr (by omega)) (Or.inl (by omega)))
    have r4 := ctx_tail44 key H Tp E xs impl helper hash fw T callee addr dir X hTb hTl so msg sig ctx hl hs hr c hcc
      ST M1 M2 rds2 buf2 hl32 hfa hfb (fun r hr4 k => hmask r hr4 k) hblk hct eok1 efail1 hM2 hmu2 hroot hdir hkeep
    exact run5_end (run5_trans (run5_of_run E xs (run_trans r1 r2)) r3)
      (end5_of_end E xs (by unfold verdictC; intro e; cases e) r4)

end MLDSA.KS.H44
