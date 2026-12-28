/- SPDX-License-Identifier: MIT
   L14c: `verify(bytes,bytes,bytes,bytes)` of DFQ87X2 from the first byte of the runtime to RETURN, against
   the base model (port of L5h/CtxCore44.lean to ML-DSA-87).

   ctx_tail87: from the challenge stage to RETURN, for any memory that holds µ at 2496, the root key
     contract and its directory, and what the decode stage left; the frame returns the word 1 exactly when
     c̃ is the hash of µ followed by the w1 encoding (any tape `Tp` with its stage tails `StageTail87`).
   MuRun87: the stage that computes µ, from the decode stage (57413) to the challenge stage (57626), as the
     proof uses it; mu_ne800_87 gives it when the transcript does not have 800 bytes (one call of the helper);
     Ctx800_87.lean gives it when it has (the sponge of the host).
   ctx_core87: the frame returns `verdictC b` when the base model with the XOF `xofT (hOf Hm) Tp` returns b, for a
     signature of 4,627 bytes and a context of at most 255 bytes. -/
import L18b.CtxEntry
import L18b.VerifyN
import L18b.CtxEntry

set_option autoImplicit false

namespace L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (Abi4 SigAt verdictC xofT rm_of_getD take_lt map_toNat_ofNat getD_map_toNat getD_take'
  blockOK_congr signs_of draws_of)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt zcoef)
open MLDSA.KS.L5g (ZRange87)
open MLDSA.KS.H87 (core_cases87 kHint87_idx kHint87_cnt good_iff87 kPoly87_poly kPoly87 fields87 cmp64)
open L16d.H (hOf)

set_option maxHeartbeats 1600000 in
/-- From the challenge stage to RETURN on the path of `verify(bytes,bytes,bytes,bytes)`. -/
theorem ctx_tail87 (key : Key) (Hm Tp : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (KC : Env3 → Prop) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (so : Nat) (hsg : 4 + so + 32 + 64 < 2^256) (msg sig ctx : Bytes) (hl : sig.length = 4627)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hr : Rows) (c : Nat → Nat)
    (hcc : sampleNoble .l87 (signs ((xofT (hOf Hm) Tp).ball (sig.take 64))) (draws ((xofT (hOf Hm) Tp).ball (sig.take 64))) = some c)
    (ST : ∀ c, sampleNoble .l87 (sgnOf (Tp ((sig.take 64).map UInt8.toNat)))
        ((Tp ((sig.take 64).map UInt8.toNat)).drop 8) = some c →
      StageTail87G E key Hm fw helper (4 + so + 32) dir ((sig.take 64).map UInt8.toNat) c)
    (M1 M2 : Nat → Nat) (rds2 : Nat) (buf2 : List Nat) (h64 : wordAt M1 17920 = 64)
    (hfa : 22016 ≤ wordAt M2 64) (hfb : wordAt M2 64 < 2^32)
    (hmask : ∀ r, r < 8 → ∀ k, (wordAt M1 (3328 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k)
    (hblk : ∀ j, j < 7 → BlockOK (zcoef (cdOfL (kPoly87 E.toEnv.cd (4 + so + 32) j))) (readMem M1 (3584 + 2048 * j) 2048))
    (hct : ∀ i, i < 64 → M1 (17952 + i) = (E.toEnv.cd (4 + so + 32 + i)).toNat)
    (eok : readMem M1 2272 32 = wordBytes 1) (efail : readMem M1 2304 32 = wordBytes 0)
    (hM2 : ∀ a, M2 a < 256)
    (hmu : readMem M2 2496 64 = ((hOf Hm) ((msgN key.tr ctx msg).map UInt8.toNat)).take 64)
    (hroot : ∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0))
    (hdir : ∀ i, i < 128 → M2 (2368 + i) = E.extcode (E.sload 0) (47114 + i))
    (hkeep : ∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2560 ≤ a ∧ a < 20128) → M2 a = M1 a) :
    RunEnd E ⟨57626, [0x4600, fw, 4 + so + 32, helper, 0x67874cf, impl], M2, rds2⟩ buf2
      (.ret (verdictC (decide (sig.take 64 = (xofT (hOf Hm) Tp).hash
        ((xofT (hOf Hm) Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l87 key (fields .l87 sig) hr c) 64)))) := by
  generalize hTm : (msgN key.tr ctx msg).map UInt8.toNat = Tm at hmu
  have keep : ∀ a n, 2560 ≤ a → a + n ≤ 20128 → readMem M2 a n = readMem M1 a n := fun a n h1 h2 =>
    rm_ext _ _ a a n (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have keepw : ∀ a, 2560 ≤ a → a + 32 ≤ 20128 → wordAt M2 a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have hct2 : readMem M2 17952 64 = (sig.take 64).map UInt8.toNat := by
    rw [keep _ _ (by omega) (by omega)]
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  have hc' : sampleNoble .l87 (sgnOf (Tp ((sig.take 64).map UInt8.toNat)))
      ((Tp ((sig.take 64).map UInt8.toNat)).drop 8) = some c := by
    rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
    exact hcc
  have hz : ∀ j, j < 7 → BlockOK (zN87 (fields .l87 sig) j) (readMem M2 (3584 + 2048 * j) 2048) := by
    intro j hj
    rw [keep _ _ (by omega) (by omega)]
    apply blockOK_congr _ _ _ _ (hblk j hj)
    intro k hk
    rw [fields87]
    exact L5g.zcoef87_noble _ _ j (kPoly87_poly _ _ sig hl hs j hj) k hk
  have hS : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (wordAt M2 (2336 + 32 * cc)) I =
      runCode (slabG key cc dir) I := by
    intro cc hcc6 I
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
    exact X.slab cc hcc6 I
  have r := ST c hc' hsg (zN87 (fields .l87 sig)) hr 0x67874cf [impl] M2 rds2 buf2 hM2 hct2
    (by rw [keepw _ (by omega) (by omega)]; exact h64) hfa hfb hz
    (fun r hr8 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr8 k) hS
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
  have ez : L5d.zOf87 (uOf87 (zN87 (fields .l87 sig)) c) = responseN .l87 (fields .l87 sig) := by
    unfold L5d.zOf87 responseN
    apply congrArg List.toArray
    apply List.map_congr_left
    intro j hj
    have hj7 : j < 7 := List.mem_range.mp hj
    show transformE false (uOf87 (zN87 (fields .l87 sig)) c (j / 4) (j % 4)) = _
    unfold uOf87
    rw [if_pos (by omega), show 4 * (j / 4) + j % 4 = j by omega, transform_eq]
    rfl
  have ec : L5d.cOf87 (uOf87 (zN87 (fields .l87 sig)) c) = transformN false c := by
    show transformE false (uOf87 (zN87 (fields .l87 sig)) c 1 3) = _
    unfold uOf87
    rw [if_neg (by decide), transform_eq]
  rw [ez, ec] at r
  have ew : ((List.range 8).flatMap fun r =>
      (nobleRow .l87 key (responseN .l87 (fields .l87 sig)) (transformN false c) hr r).map UInt8.toNat) =
      (wN .l87 key (fields .l87 sig) hr c).map UInt8.toNat := by
    unfold wN
    rw [List.map_flatMap]
    rfl
  rw [ew] at r
  have ein : ((hOf Hm) Tm).take 64 ++ (wN .l87 key (fields .l87 sig) hr c).map UInt8.toNat =
      ((xofT (hOf Hm) Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l87 key (fields .l87 sig) hr c).map UInt8.toNat := by
    rw [List.map_append]
    show _ = ((((hOf Hm) ((msgN key.tr ctx msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat ++ _
    rw [hTm, map_toNat_ofNat _ (take_lt _ _ (X.helper.bytes Tm))]
  rw [ein] at r
  have cmp := cmp64 sig (by omega)
    ((hOf Hm) (((xofT (hOf Hm) Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l87 key (fields .l87 sig) hr c).map UInt8.toNat))
    (by rw [X.helper.len]; decide) (X.helper.bytes _) (fun a => (E.toEnv.cd a).toNat) (4 + so + 32)
    (fun i hi => by show (E.toEnv.cd (4 + so + 32 + i)).toNat = _; rw [hs i (by omega)])
  unfold verdictC
  by_cases hcmp : sig.take 64 = (xofT (hOf Hm) Tp).hash
      ((xofT (hOf Hm) Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l87 key (fields .l87 sig) hr c) 64
  · rw [if_pos (cmp.mpr hcmp)] at r
    rw [decide_eq_true hcmp, if_pos rfl]
    exact r
  · rw [if_neg (fun h => hcmp (cmp.mp h))] at r
    rw [decide_eq_false hcmp, if_neg (by decide)]
    exact r

/-- The stage that computes µ, as the rest of the proof uses it: from the end of the decode stage to
    the challenge stage, with the first 64 bytes of H of the transcript at 2496, the address of the root
    key contract and the directory, and the memory of the decode stage elsewhere. -/
def MuRun87G (E : Env3) (xs : Nat → Nat) (H : List Nat → List Nat) (key : Key) (impl helper fw so : Nat)
    (msg ctx : Bytes) : Prop :=
  ∀ (M1 : Nat → Nat) (rds : Nat) (buf : List Nat), (∀ a, M1 a < 256) →
    wordAt M1 0x4e80 = 66 + ctx.length + msg.length → wordAt M1 64 = 0x8f40 →
    readMem (u1 E M1) 0x4ea0 (66 + ctx.length + msg.length) = (msgN key.tr ctx msg).map UInt8.toNat →
    ∃ M2 rds2 buf2, Run5 E xs ⟨57413, [0x4600, 4 + so + 32, helper, fw, 482, 0x67874cf, impl], M1, rds⟩ buf
        ⟨57626, [0x4600, fw, 4 + so + 32, helper, 0x67874cf, impl], M2, rds2⟩ buf2 ∧
      (∀ a, M2 a < 256) ∧ readMem M2 2496 64 = (H ((msgN key.tr ctx msg).map UInt8.toNat)).take 64 ∧
      (∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0)) ∧
      (∀ i, i < 128 → M2 (2368 + i) = E.extcode (E.sload 0) (47114 + i)) ∧
      (∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2560 ≤ a ∧ a < 20128) → M2 a = M1 a) ∧
      22016 ≤ wordAt M2 64 ∧ wordAt M2 64 < 2^32

/-- A transcript whose length is not 800: one call of the helper. -/
theorem mu_ne800_87 (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (KC : Env3 → Prop) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir) (so : Nat)
    (msg ctx : Bytes)
    (hlt : 66 + ctx.length + msg.length + 200 < 2^256) (h800 : 66 + ctx.length + msg.length ≠ 800) :
    MuRun87G E xs (hOf Hm) key impl helper fw so msg ctx := by
  intro M1 rds buf hM1 tl hfp hT
  have r3 := mu_runC87 E xs impl helper fw T X.host (4 + so + 32) helper fw 0x67874cf [impl] M1 rds buf
    (by rw [X.root]; exact X.rootSize) (66 + ctx.length + msg.length) tl (by omega) h800
    ((hOf Hm) (readMem (u1 E M1) 0x4ea0 (66 + ctx.length + msg.length)))
    (X.helper.call _ (by rw [rm_length]; omega)) (X.helper.len _)
  rw [hT] at r3
  generalize hTm : (msgN key.tr ctx msg).map UInt8.toNat = Tm at r3
  obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2_read E M1 hM1 ((hOf Hm) Tm) (X.helper.bytes Tm) (by rw [X.helper.len]; decide)
    (by rw [X.root]; exact X.codeBytes)
  have e64 : wordAt (u2 E M1 ((hOf Hm) Tm)) 64 = 0x8f40 := by
    rw [← hfp]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
  refine ⟨u2 E M1 ((hOf Hm) Tm), 136, (hOf Hm) Tm, r3, hM2, ?_, hroot, hdir, fun a ha => hfr2 a (by omega) (by omega),
    by rw [e64]; decide, by rw [e64]; decide⟩
  apply rm_of_getD _ _ _ _ (by rw [List.length_take, X.helper.len]; rfl)
  intro i hi
  rw [hmu i hi, getD_take' _ _ _ _ hi]

/-- `verify(bytes,bytes,bytes,bytes)` from the first byte of the runtime to RETURN, for either way of
    computing µ and for any tape `Tp` of the challenge whose challenge stage and tail are given. -/
theorem ctx_core87 (key : Key) (Hm Tp : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (KC : Env3 → Prop) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (FS : FwdSpec87G KC)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255) (hmu : MuRun87G E xs (hOf Hm) key impl helper fw so msg ctx)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (ST : ∀ c, sampleNoble .l87 (sgnOf (Tp ((sig.take 64).map UInt8.toNat)))
        ((Tp ((sig.take 64).map UInt8.toNat)).drop 8) = some c →
      StageTail87G E key Hm fw helper (4 + so + 32) dir ((sig.take 64).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l87 (xofT (hOf Hm) Tp) key msg sig ctx = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) := by
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hmlt : msg.length < 2^64 := by have := A.mob; have := A.size; omega
  have A' : Abi4 E po mo so co msg.length 4627 ctx.length := hsl ▸ A
  have r1 := entry_setupC87 E impl helper fw T X.host po mo so co msg.length ctx.length A' hcl []
    (fun _ => 0) 0 []
  obtain ⟨eb, elen, etr, eok, efail⟩ := e6c87_read E (fun _ => 0) hz0 ctx.length msg.length (4 + co + 32)
    (4 + mo + 32) hcl hmlt
  rcases core_cases87 (xofT (hOf Hm) Tp) key msg sig ctx b hb with ⟨hl, _⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hcc, rfl⟩
  · exact absurd hsl hl
  · -- the hint section is rejected
    have r2 := decode_rejectC87 KC FS E impl helper fw T X.host callee X.self (4 + so + 32) hsg (4 + so + 32)
      helper fw 0x67874cf [impl] (e6c87 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 []
      (Or.inl (by rw [kHint87_idx _ _ sig hl hs, kHint87_cnt _ _ sig hl hs]; exact hn))
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  · -- a polynomial of the response is out of range
    have nz : ¬ ∀ j, j < 7 → ZRange87 (cdOfL (kPoly87 E.toEnv.cd (4 + so + 32) j)) := by
      intro h
      have := (good_iff87 _ _ sig hl hs).mpr h
      rw [hg] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj7, hnz⟩ := Classical.not_imp.mp hj
    have r2 := decode_rejectC87 KC FS E impl helper fw T X.host callee X.self (4 + so + 32) hsg (4 + so + 32)
      helper fw 0x67874cf [impl] (e6c87 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 []
      (Or.inr ⟨j, hj7, hnz⟩)
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  · -- the comparison of c̃
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp, hl64⟩ := decode_acceptC87 KC FS E impl helper fw T X.host
      callee X.self (4 + so + 32) hsg (4 + so + 32) helper fw 0x67874cf [impl]
      (e6c87 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) eb 0 [] hr
      (by rw [kHint87_idx _ _ sig hl hs, kHint87_cnt _ _ sig hl hs]; exact hn) ((good_iff87 _ _ sig hl hs).mp hg)
    -- the message hash
    have tl : wordAt M1 0x4e80 = 66 + ctx.length + msg.length := by
      rw [← elen]
      apply Rec.wordAt_congr
      intro j hj
      exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
    have hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x4ee0 + i) =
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
    have hT := transcript_eqC87 E M1 key msg ctx X.trLen hcl (by rw [X.root]; exact X.dirTr) hm1
    obtain ⟨M2, rds2, buf2, r3, hM2, hmu2, hroot, hdir, hkeep, hfa, hfb⟩ := hmu M1 2048 o1 hM1 tl hfp hT
    -- from the challenge stage to RETURN
    have eok1 : readMem M1 2272 32 = wordBytes 1 := by
      rw [← eok]
      exact rm_ext _ _ _ _ _ (fun j hj => hfr1 _ (Or.inr (by omega)) (Or.inl (by omega)))
    have efail1 : readMem M1 2304 32 = wordBytes 0 := by
      rw [← efail]
      exact rm_ext _ _ _ _ _ (fun j hj => hfr1 _ (Or.inr (by omega)) (Or.inl (by omega)))
    have r4 := ctx_tail87 key Hm Tp E xs impl helper fw T callee addr dir KC X hTb hTl so (by omega) msg sig ctx hl hs
      hr c hcc ST M1 M2 rds2 buf2 hl64 hfa hfb (fun r hr8 k => hmask r hr8 k) hblk hct eok1 efail1 hM2 hmu2 hroot
      hdir hkeep
    exact run5_end (run5_trans (run5_of_run E xs (run_trans r1 r2)) r3)
      (end5_of_end E xs (by unfold verdictC; intro e; cases e) r4)

end L18b
