/- SPDX-License-Identifier: MIT
   L18b: `verify(bytes,bytes32,bytes)` of DFQ87G3 with any tape of the challenge (port of L14c/Verify87N.lean's
   `dfq87x2_verify_gen`).

   StageTail87G: the challenge stage and the tail from 57626 (after the call for µ) for c̃ = ct and the challenge c,
     on every memory that holds what the earlier stages leave (G memory map: c̃ at 17952 with its length at 17920,
     forward blocks at 3584, hint masks at 3328, the three key addresses at 2336).
   stageTail_first87G: StageTail87G when the first block of the helper on c̃ gives the challenge (from
     `stage_tail87`).
   dfq87g3_verify_gen: the frame returns the verdict of `coreNoble .l87 (xofT (hOf Hm) Tp)` given StageTail87G for
     each challenge drawn from Tp on c̃. -/
import L18b.Verify

set_option autoImplicit false

namespace L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Host (Abi3 OKW FAILW SigAt verdict xofOf xofT rm_of_getD take_lt map_toNat_ofNat getD_map_toNat
  getD_append_l getD_append_r getD_take' blockOK_congr signs_of draws_of)
open MLDSA.KS.L5g (ZRange87)
open MLDSA.KS.H87 (core_cases87 kHint87_idx kHint87_cnt good_iff87 kPoly87_poly kPoly87 fields87 cmp64)
open L16i (HelperCallM)
open L16d.H (hOf)

/-- **The challenge stage and the tail of DFQ87G3 from 57626** for c̃ = ct and the challenge c: in a frame whose
    memory holds what the earlier stages left (c̃ at 17952 with its length 64 at 17920, a free pointer between
    22016 and 2^32, the forward blocks of the seven polynomials of the response at 3584, the hint masks at 3328,
    the addresses of the three key contracts at 2336), the frame returns the word at 2272 exactly when the 64 bytes
    of c̃ in the calldata are the first 64 bytes of the helper on µ ‖ Noble's w1, and the word at 2304 otherwise. -/
def StageTail87G (E : Env3) (key : Key) (Hm : List Nat → List Nat) (fw helper sg : Nat) (dir : Nat → List UInt8)
    (ct : List Nat) (c : Nat → Nat) : Prop :=
  sg + 64 < 2^256 →
  ∀ (z : Nat → Poly) (h : Rows) (y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    (∀ a, mem a < 256) → readMem mem 17952 64 = ct → wordAt mem 17920 = 64 →
    22016 ≤ wordAt mem 64 → wordAt mem 64 < 2^32 →
    (∀ j, j < 7 → BlockOK (z j) (readMem mem (3584 + 2048 * j) 2048)) →
    (∀ r, r < 8 → ∀ k, k < 256 → (wordAt mem (3328 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ cc, cc < 3 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * cc)) I = runCode (slabG key cc dir) I) →
    let u := uOf87 z c
    let w1 := (List.range 8).flatMap fun r => (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat
    let out := Hm (wordBytes MARK ++ (readMem mem 2496 64 ++ w1))
    RunEnd E ⟨57626, 0x4600 :: fw :: sg :: helper :: y :: S, mem, rds⟩ buf
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sg 32 = out.take 32 ∧
          readMem (fun a => (E.toEnv.cd a).toNat) (sg + 32) 32 = (out.drop 32).take 32
        then readMem mem 2272 32 else readMem mem 2304 32))

/-- The stage when the first block of the helper on c̃ supplies the challenge. -/
theorem stageTail_first87G (KC : Env3 → Prop) (FS : FwdSpec87G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir) (sg : Nat)
    (ct : List Nat) (c : Nat → Nat) (hc : sampleNoble .l87 (Rec.sgnOf (hOf Hm ct)) ((hOf Hm ct).drop 8) = some c) :
    StageTail87G E key Hm fw helper sg dir ct c := by
  intro hsg z h y S mem rds buf hmem hct _ _ _ hz hmask hS
  rw [← hct] at hc
  exact stage_tail87 key z h Hm E impl helper fw T X.host X.tail sg y S mem rds buf hsg hmem X.helper.call
    X.helper.len X.helper.bytes c hc KC FS callee X.self hz hmask X.term dir hS

set_option maxHeartbeats 1600000 in
/-- `verify(bytes,bytes32,bytes)` of DFQ87G3 returns the verdict of the base model at level .l87 whose
    hashes are those of the helper on marked inputs and whose challenge tape is Tp, given a stage tail
    (`StageTail87G`) for each challenge of Tp. -/
theorem dfq87g3_verify_gen (KC : Env3 → Prop) (FS : FwdSpec87G KC) (key : Key) (Hm : List Nat → List Nat) (E : Env3)
    (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir) (Tp : List Nat → List Nat)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (ST : ∀ c, sampleNoble .l87 (Rec.sgnOf (Tp ((sig.take 64).map UInt8.toNat)))
        ((Tp ((sig.take 64).map UInt8.toNat)).drop 8) = some c →
      StageTail87G E key Hm fw helper (4 + so + 32) dir ((sig.take 64).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l87 (xofT (hOf Hm) Tp) key msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  generalize hH : hOf Hm = H at hb
  have shakeLen : ∀ I, (H I).length = 136 := fun I => by rw [← hH]; exact X.helper.len I
  have shakeBytes : ∀ I, ∀ v ∈ H I, v < 256 := fun I => by rw [← hH]; exact X.helper.bytes I
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  rcases core_cases87 (xofT H Tp) key msg sig [] b hb with ⟨hl, rfl⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hc, rfl⟩
  · -- another length
    exact end5_of_end E xs (by intro e; cases e)
      (entry_length E impl helper fw T X.host po so sig.length A hl [] _ 0 [])
  · -- the hint section is rejected
    have A' : Abi3 E po so 4627 := hl ▸ A
    have r1 := entry_setup E impl helper fw T X.host po so A' [] (fun _ => 0) 0 []
    have r2 := decode_reject87 KC FS E impl helper fw T X.host callee X.self (4 + so + 32) hsg (4 + so + 32) helper
      fw 0x24ad318 [impl] (e6 E fun _ => 0) 0 []
      (Or.inl (by rw [kHint87_idx _ _ sig hl hs, kHint87_cnt _ _ sig hl hs]; exact hn))
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  · -- a polynomial of the response is out of range
    have A' : Abi3 E po so 4627 := hl ▸ A
    have r1 := entry_setup E impl helper fw T X.host po so A' [] (fun _ => 0) 0 []
    have nz : ¬ ∀ j, j < 7 → ZRange87 (cdOfL (kPoly87 E.toEnv.cd (4 + so + 32) j)) := by
      intro h
      have := (good_iff87 _ _ sig hl hs).mpr h
      rw [hg] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj7, hnz⟩ := Classical.not_imp.mp hj
    have r2 := decode_reject87 KC FS E impl helper fw T X.host callee X.self (4 + so + 32) hsg (4 + so + 32) helper
      fw 0x24ad318 [impl] (e6 E fun _ => 0) 0 [] (Or.inr ⟨j, hj7, hnz⟩)
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  · -- the comparison of c̃
    have A' : Abi3 E po so 4627 := hl ▸ A
    have r1 := entry_setup E impl helper fw T X.host po so A' [] (fun _ => 0) 0 []
    obtain ⟨eb, e98, emsg, eok, efail⟩ := e6_read E (fun _ => 0) hz0
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp1, hl64⟩ := decode_accept87 KC FS E impl helper fw T X.host
      callee X.self (4 + so + 32) hsg (4 + so + 32) helper fw 0x24ad318 [impl] (e6 E fun _ => 0) eb 0 [] hr
      (by rw [kHint87_idx _ _ sig hl hs, kHint87_cnt _ _ sig hl hs]; exact hn) ((good_iff87 _ _ sig hl hs).mp hg)
    -- the message hash
    have tl : wordAt M1 0x4e80 = 98 := by
      rw [← e98]
      apply Rec.wordAt_congr
      intro j hj
      exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
    have hm1 : ∀ i, i < 34 → M1 (0x4ee0 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat := by
      intro i hi
      rw [hfr1 _ (Or.inr (by omega)) (Or.inr (by omega)), emsg i hi]
      by_cases h2 : i < 2
      · rw [if_pos h2, if_pos h2]
      · rw [if_neg h2, if_neg h2, show 34 + i = 36 + (i - 2) by omega, hm _ (by omega)]
    have hT := transcript_eq87 E M1 key msg hml X.trLen (by rw [X.root]; exact X.dirTr) hm1
    have r3 := mu_run E xs impl helper fw T X.host (4 + so + 32) helper fw 0x24ad318 [impl] M1 2048 o1
      (by rw [X.root]; exact X.rootSize) 98 tl (by decide) (by decide)
      (H (readMem (u1 E M1) 0x4ea0 98)) (by rw [← hH]; exact X.helper.call _ (by rw [rm_length]; decide))
      (shakeLen _)
    rw [hT] at r3
    generalize hTm : (msgN key.tr [] msg).map UInt8.toNat = Tm at r3
    obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2_read E M1 hM1 (H Tm) (shakeBytes Tm) (by rw [shakeLen]; decide)
      (by rw [X.root]; exact X.codeBytes)
    -- the memory at the challenge stage
    have keep : ∀ a n, 2560 ≤ a → a + n ≤ 20128 → readMem (u2 E M1 (H Tm)) a n = readMem M1 a n := fun a n h1 h2 =>
      rm_ext _ _ a a n (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have keepw : ∀ a, 2560 ≤ a → a + 32 ≤ 20128 → wordAt (u2 E M1 (H Tm)) a = wordAt M1 a := fun a h1 h2 =>
      Rec.wordAt_congr _ _ a (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have hct2 : readMem (u2 E M1 (H Tm)) 17952 64 = (sig.take 64).map UInt8.toNat := by
      rw [keep _ _ (by omega) (by omega)]
      apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
      intro i hi
      rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
    have hc' : sampleNoble .l87 (Rec.sgnOf (Tp ((sig.take 64).map UInt8.toNat)))
        ((Tp ((sig.take 64).map UInt8.toNat)).drop 8) = some c := by
      rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
      exact hc
    have hz : ∀ j, j < 7 → BlockOK (zN87 (fields .l87 sig) j) (readMem (u2 E M1 (H Tm)) (3584 + 2048 * j) 2048) := by
      intro j hj
      rw [keep _ _ (by omega) (by omega)]
      apply blockOK_congr _ _ _ _ (hblk j hj)
      intro k hk
      rw [fields87]
      exact L5g.zcoef87_noble _ _ j (kPoly87_poly _ _ sig hl hs j hj) k hk
    have hS : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (wordAt (u2 E M1 (H Tm)) (2336 + 32 * cc)) I =
        runCode (slabG key cc dir) I := by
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
    subst hH
    have e64 : wordAt (u2 E M1 (hOf Hm Tm)) 64 = 0x8f40 := by
      rw [← hfp1]
      exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
    have r4 := ST c hc' (by omega) (zN87 (fields .l87 sig)) hr 0xfdb52ce7 [0x24ad318, impl] (u2 E M1 (hOf Hm Tm)) 136 (hOf Hm Tm)
      hM2 hct2 (by rw [keepw _ (by omega) (by omega)]; exact hl64) (by rw [e64]; decide) (by rw [e64]; decide) hz
      (fun r hr8 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr8 k) hS
    have r4' := end5_of_end E xs (by intro e; split at e <;> cases e) r4
    have r := run5_end (run5_trans (run5_of_run E xs (run_trans r1 r2)) r3) r4'
    -- the returned word
    have eok2 : readMem (u2 E M1 ((hOf Hm) Tm)) 2272 32 = wordBytes OKW := by
      rw [← eok]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have efail2 : readMem (u2 E M1 ((hOf Hm) Tm)) 2304 32 = wordBytes FAILW := by
      rw [← efail]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have emu : readMem (u2 E M1 ((hOf Hm) Tm)) 2496 64 = ((hOf Hm) Tm).take 64 := by
      apply rm_of_getD _ _ _ _ (by rw [List.length_take, shakeLen]; rfl)
      intro i hi
      rw [hmu i hi, getD_take' _ _ _ _ hi]
    rw [eok2, efail2, emu] at r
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
        ((xofT (hOf Hm) Tp).hash (msgN key.tr [] msg) 64 ++ wN .l87 key (fields .l87 sig) hr c).map UInt8.toNat := by
      rw [List.map_append]
      show _ = ((((hOf Hm) ((msgN key.tr [] msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat ++ _
      rw [hTm, map_toNat_ofNat _ (take_lt _ _ (shakeBytes Tm))]
    rw [ein] at r
    have cmp := cmp64 sig (by omega)
      ((hOf Hm) (((xofT (hOf Hm) Tp).hash (msgN key.tr [] msg) 64 ++ wN .l87 key (fields .l87 sig) hr c).map UInt8.toNat))
      (by rw [shakeLen]; decide) (shakeBytes _) (fun a => (E.toEnv.cd a).toNat) (4 + so + 32)
      (fun i hi => by show (E.toEnv.cd (4 + so + 32 + i)).toNat = _; rw [hs i (by omega)])
    unfold verdict
    by_cases hcmp : sig.take 64 = (xofT (hOf Hm) Tp).hash
        ((xofT (hOf Hm) Tp).hash (msgN key.tr [] msg) 64 ++ wN .l87 key (fields .l87 sig) hr c) 64
    · rw [if_pos (cmp.mpr hcmp)] at r
      rw [decide_eq_true hcmp, if_pos rfl]
      exact r
    · rw [if_neg (fun h => hcmp (cmp.mp h))] at r
      rw [decide_eq_false hcmp, if_neg (by decide)]
      exact r

end L18b
