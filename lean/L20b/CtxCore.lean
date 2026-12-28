/- SPDX-License-Identifier: MIT
   L20b: `verify(bytes,bytes,bytes,bytes)` of DFQ44G3 from the first byte of the runtime to RETURN (port of
   L18f/B/CtxCore.lean to DFQ44G3, on `HostEnv44G3S`; the 44 tail part as in L20b's `dfq44g3_verify_gen`).

   * `MuRun44G`: the stage that computes µ (from 58635 to the challenge stage at 58848), as an interface: µ at
     2432, the root key contract at 2336, the memory of the decode stage kept on [2272, 2336) and [2496, 13664).
   * `mu_ne800_44`: `MuRun44G` for a transcript whose length is not 800 (one call of the helper).
   * `ctx_tail44`: from the challenge stage to RETURN on the path of the context entry (the word 1 / 0).
   * `ctx_core44`: from byte 0 to RETURN, the verdict of `coreNoble .l44 (xofT (hOf Hm) Tp)` with the context. -/
import L20b.CtxEntry

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host (Abi4 SigAt verdictC xofT rm_of_getD take_lt map_toNat_ofNat getD_map_toNat getD_take'
  blockOK_congr signs_of draws_of)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt)
open MLDSA.KS.L5e (ZRange44 zcoef44)
open MLDSA.KS.H44 (core_cases44 kHint44_idx kHint44_cnt good_iff44 kPoly44_poly kPoly44 fields44 cmp32 zN44)
open L16d.H (hOf)

/-- The stage that computes µ on the path of the context entry, as the rest of the proof uses it. -/
def MuRun44G (E : Env3) (xs : Nat → Nat) (H : List Nat → List Nat) (key : Key) (impl helper fw so : Nat)
    (msg ctx : Bytes) : Prop :=
  ∀ (M1 : Nat → Nat) (rds : Nat) (buf : List Nat), (∀ a, M1 a < 256) →
    wordAt M1 0x3540 = 66 + ctx.length + msg.length → wordAt M1 64 = 0x5da0 →
    readMem (u1 E M1) 0x3560 (66 + ctx.length + msg.length) = (msgN key.tr ctx msg).map UInt8.toNat →
    ∃ M2 rds2 buf2, Run5 E xs ⟨58635, [0x2cc0, helper, 4 + so + 32, fw, 482, 0x67874cf, impl], M1, rds⟩ buf
        ⟨58848, [0x2cc0, fw, helper, 4 + so + 32, 0x67874cf, impl], M2, rds2⟩ buf2 ∧
      (∀ a, M2 a < 256) ∧ readMem M2 2432 64 = (H ((msgN key.tr ctx msg).map UInt8.toNat)).take 64 ∧
      (∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0)) ∧
      (∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2496 ≤ a ∧ a < 13664) → M2 a = M1 a) ∧
      0x5da0 ≤ wordAt M2 64 ∧ wordAt M2 64 < 2^32

set_option maxHeartbeats 1600000 in
/-- From the challenge stage to RETURN on the path of `verify(bytes,bytes,bytes,bytes)`. -/
theorem ctx_tail44 (key : Key) (Hm Tp : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (KC : Env3 → Prop) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (so : Nat) (msg sig ctx : Bytes) (hl : sig.length = 2420)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hr : Rows) (c : Nat → Nat)
    (hcc : sampleNoble .l44 (signs ((xofT (hOf Hm) Tp).ball (sig.take 32))) (draws ((xofT (hOf Hm) Tp).ball (sig.take 32))) = some c)
    (ST : ∀ c, sampleNoble .l44 (sgnOf (Tp ((sig.take 32).map UInt8.toNat)))
        ((Tp ((sig.take 32).map UInt8.toNat)).drop 8) = some c →
      StageTail44G E key Hm fw helper (4 + so + 32) dir ((sig.take 32).map UInt8.toNat) c)
    (M1 M2 : Nat → Nat) (rds2 : Nat) (buf2 : List Nat) (h32 : wordAt M1 11456 = 32)
    (hfa : 0x5da0 ≤ wordAt M2 64) (hfb : wordAt M2 64 < 2^32)
    (hmask : ∀ r, r < 4 → ∀ k, (wordAt M1 (3136 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k)
    (hblk : ∀ j, j < 4 → BlockOK (zcoef44 (cdOfL (kPoly44 E.toEnv.cd (4 + so + 32) j))) (readMem M1 (3264 + 2048 * j) 2048))
    (hct : ∀ i, i < 32 → M1 (11488 + i) = (E.toEnv.cd (4 + so + 32 + i)).toNat)
    (eok : readMem M1 2272 32 = wordBytes 1) (efail : readMem M1 2304 32 = wordBytes 0)
    (hM2 : ∀ a, M2 a < 256)
    (hmu : readMem M2 2432 64 = ((hOf Hm) ((msgN key.tr ctx msg).map UInt8.toNat)).take 64)
    (hroot : ∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0))
    (hkeep : ∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2496 ≤ a ∧ a < 13664) → M2 a = M1 a) :
    RunEnd E ⟨58848, [0x2cc0, fw, helper, 4 + so + 32, 0x67874cf, impl], M2, rds2⟩ buf2
      (.ret (verdictC (decide (sig.take 32 = (xofT (hOf Hm) Tp).hash
        ((xofT (hOf Hm) Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c) 32)))) := by
  generalize hTm : (msgN key.tr ctx msg).map UInt8.toNat = Tm at hmu
  have keep : ∀ a n, 2496 ≤ a → a + n ≤ 13664 → readMem M2 a n = readMem M1 a n := fun a n h1 h2 =>
    rm_ext _ _ a a n (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have keepw : ∀ a, 2496 ≤ a → a + 32 ≤ 13664 → wordAt M2 a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have hct2 : readMem M2 11488 32 = (sig.take 32).map UInt8.toNat := by
    rw [keep _ _ (by omega) (by omega)]
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  have hc' : sampleNoble .l44 (sgnOf (Tp ((sig.take 32).map UInt8.toNat)))
      ((Tp ((sig.take 32).map UInt8.toNat)).drop 8) = some c := by
    rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
    exact hcc
  have hz : ∀ j, j < 4 → BlockOK (zN44 (fields .l44 sig) j) (readMem M2 (3264 + 2048 * j) 2048) := by
    intro j hj
    rw [keep _ _ (by omega) (by omega)]
    apply blockOK_congr _ _ _ _ (hblk j hj)
    intro k hk
    rw [fields44]
    exact L5e.zcoef44_noble _ _ j (kPoly44_poly _ _ sig hl hs j hj) k hk
  have hS : ∀ I, E.toEnv.call (wordAt M2 2336) I = runCode (L19e.slabG key ++ dir 0) I := by
    intro I
    have e : wordAt M2 2336 = addr 0 := by
      apply Rec.wordAt_bytes _ _ _ (X.addrLt 0)
      intro i hi
      rw [hroot i hi, X.root]
    rw [e]
    exact X.slab I
  have r := ST c hc' (zN44 (fields .l44 sig)) hr 0x67874cf [impl] M2 rds2 buf2 hM2 hct2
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
  have ez : L5b.zOf44 (uOf44G (zN44 (fields .l44 sig)) c) = responseN .l44 (fields .l44 sig) := by
    unfold L5b.zOf44 responseN
    apply congrArg List.toArray
    apply List.map_congr_left
    intro j hj
    show transformE false (uOf44G (zN44 (fields .l44 sig)) c j) = _
    unfold uOf44G
    rw [if_pos (List.mem_range.mp hj), transform_eq]
    rfl
  have ec : L5b.cOf44 (uOf44G (zN44 (fields .l44 sig)) c) = transformN false c := by
    show transformE false (uOf44G (zN44 (fields .l44 sig)) c 4) = _
    unfold uOf44G
    rw [if_neg (by decide), transform_eq]
  rw [ez, ec] at r
  have ew : ((List.range 4).flatMap fun r =>
      (nobleRow .l44 key (responseN .l44 (fields .l44 sig)) (transformN false c) hr r).map UInt8.toNat) =
      (wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat := by
    unfold wN
    rw [List.map_flatMap]
    rfl
  rw [ew] at r
  have ein : ((hOf Hm) Tm).take 64 ++ (wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat =
      ((xofT (hOf Hm) Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat := by
    rw [List.map_append]
    show _ = ((((hOf Hm) ((msgN key.tr ctx msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat ++ _
    rw [hTm, map_toNat_ofNat _ (take_lt _ _ (X.helper.bytes Tm))]
  rw [ein] at r
  have cmp := cmp32 sig (by omega)
    ((hOf Hm) (((xofT (hOf Hm) Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat))
    (by rw [X.helper.len]; decide) (X.helper.bytes _) (fun a => (E.toEnv.cd a).toNat) (4 + so + 32)
    (fun i hi => by show (E.toEnv.cd (4 + so + 32 + i)).toNat = _; rw [hs i (by omega)])
  unfold verdictC
  by_cases hcmp : sig.take 32 = (xofT (hOf Hm) Tp).hash
      ((xofT (hOf Hm) Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l44 key (fields .l44 sig) hr c) 32
  · rw [if_pos (cmp.mpr hcmp)] at r
    rw [decide_eq_true hcmp, if_pos rfl]
    exact r
  · rw [if_neg (fun h => hcmp (cmp.mp h))] at r
    rw [decide_eq_false hcmp, if_neg (by decide)]
    exact r

/-- A transcript whose length is not 800: one call of the helper. -/
theorem mu_ne800_44 (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (KC : Env3 → Prop) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir) (so : Nat)
    (msg ctx : Bytes)
    (hlt : 66 + ctx.length + msg.length + 200 < 2^256) (h800 : 66 + ctx.length + msg.length ≠ 800) :
    MuRun44G E xs (hOf Hm) key impl helper fw so msg ctx := by
  intro M1 rds buf hM1 tl hfp hT
  have r3 := mu_runC44 E xs impl helper fw T X.host helper (4 + so + 32) fw 0x67874cf [impl] M1 rds buf
    (by rw [X.root]; exact X.rootSize) (66 + ctx.length + msg.length) tl (by omega) h800
    ((hOf Hm) (readMem (u1 E M1) 0x3560 (66 + ctx.length + msg.length)))
    (X.helper.call _ (by rw [rm_length]; omega)) (X.helper.len _)
  rw [hT] at r3
  generalize hTm : (msgN key.tr ctx msg).map UInt8.toNat = Tm at r3
  obtain ⟨hM2, hmu, hroot, -, hfr2⟩ := u2_read E M1 hM1 ((hOf Hm) Tm) (X.helper.bytes Tm) (by rw [X.helper.len]; decide)
    (by rw [X.root]; exact X.codeBytes)
  have e64 : wordAt (u2 E M1 ((hOf Hm) Tm)) 64 = 0x5da0 := by
    rw [← hfp]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
  refine ⟨u2 E M1 ((hOf Hm) Tm), 136, (hOf Hm) Tm, r3, hM2, ?_, hroot, fun a ha => hfr2 a (by omega) (by omega),
    by rw [e64]; exact Nat.le_refl _, by rw [e64]; decide⟩
  apply rm_of_getD _ _ _ _ (by rw [List.length_take, X.helper.len]; rfl)
  intro i hi
  rw [hmu i hi, getD_take' _ _ _ _ hi]

/-- `verify(bytes,bytes,bytes,bytes)` from the first byte of the runtime to RETURN, for either way of
    computing µ and for any tape `Tp` of the challenge whose challenge stage and tail are given. -/
theorem ctx_core44 (key : Key) (Hm Tp : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (KC : Env3 → Prop) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir)
    (FS : L19e.FwdSpec44G KC)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255) (hmu : MuRun44G E xs (hOf Hm) key impl helper fw so msg ctx)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (ST : ∀ c, sampleNoble .l44 (sgnOf (Tp ((sig.take 32).map UInt8.toNat)))
        ((Tp ((sig.take 32).map UInt8.toNat)).drop 8) = some c →
      StageTail44G E key Hm fw helper (4 + so + 32) dir ((sig.take 32).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l44 (xofT (hOf Hm) Tp) key msg sig ctx = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) := by
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hmlt : msg.length < 2^64 := by have := A.mob; have := A.size; omega
  have A' : Abi4 E po mo so co msg.length 2420 ctx.length := hsl ▸ A
  have r1 := entry_setupC44 E impl helper fw T X.host po mo so co msg.length ctx.length A' hcl []
    (fun _ => 0) 0 []
  obtain ⟨eb, elen, etr, eok, efail⟩ := e6c44_read E (fun _ => 0) hz0 ctx.length msg.length (4 + co + 32)
    (4 + mo + 32) hcl hmlt
  rcases core_cases44 (xofT (hOf Hm) Tp) key msg sig ctx b hb with ⟨hl, _⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hcc, rfl⟩
  · exact absurd hsl hl
  · -- the hint section is rejected
    have r2 := decode_rejectC E impl helper fw T X.host KC FS callee X.self (4 + so + 32) hsg helper (4 + so + 32)
      fw 0x67874cf [impl] (e6c44 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 []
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
    have r2 := decode_rejectC E impl helper fw T X.host KC FS callee X.self (4 + so + 32) hsg helper (4 + so + 32)
      fw 0x67874cf [impl] (e6c44 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 []
      (Or.inr ⟨j, hj4, hnz⟩)
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  · -- the comparison of c̃
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp, hl32⟩ := decode_acceptC E impl helper fw T X.host
      KC FS callee X.self (4 + so + 32) hsg helper (4 + so + 32) fw 0x67874cf [impl]
      (e6c44 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) eb 0 [] hr
      (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn) ((good_iff44 _ _ sig hl hs).mp hg)
    -- the message hash
    have tl : wordAt M1 0x3540 = 66 + ctx.length + msg.length := by
      rw [← elen]
      apply Rec.wordAt_congr
      intro j hj
      exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
    have hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x35a0 + i) =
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
    obtain ⟨M2, rds2, buf2, r3, hM2, hmu2, hroot, hkeep, hfa, hfb⟩ := hmu M1 2048 o1 hM1 tl hfp hT
    -- from the challenge stage to RETURN
    have eok1 : readMem M1 2272 32 = wordBytes 1 := by
      rw [← eok]
      exact rm_ext _ _ _ _ _ (fun j hj => hfr1 _ (Or.inr (by omega)) (Or.inl (by omega)))
    have efail1 : readMem M1 2304 32 = wordBytes 0 := by
      rw [← efail]
      exact rm_ext _ _ _ _ _ (fun j hj => hfr1 _ (Or.inr (by omega)) (Or.inl (by omega)))
    have r4 := ctx_tail44 key Hm Tp E xs impl helper fw T callee addr dir KC X hTb hTl so msg sig ctx hl hs
      hr c hcc ST M1 M2 rds2 buf2 hl32 hfa hfb (fun r hr4 k => hmask r hr4 k) hblk hct eok1 efail1 hM2 hmu2 hroot
      hkeep
    exact run5_end (run5_trans (run5_of_run E xs (run_trans r1 r2)) r3)
      (end5_of_end E xs (by unfold verdictC; intro e; cases e) r4)

end L20b
