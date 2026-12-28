/- SPDX-License-Identifier: MIT
   L20b: `verify(bytes,bytes32,bytes)` of DFQ44G3 from the first byte of the runtime to RETURN, with any tape of the
   challenge (port of L18b/Verify.lean + L18b/VerifyN.lean, in L18f's corrected form, to the ML-DSA-44 G3 host;
   the ML-DSA-44 model facts are L5f's).

   * `HostEnv44G3S`: the frame of a call of `verify` (L18f's `HostEnv87G3S` for the 44 G layout: one key contract,
     root at storage slot 0 with code size 51,898, tr at 51834; the tail `TailSpec44G3S`; the terminal asked only on
     10,240-byte inputs whose selector is below 256). L18b's unrestricted form is not used (it is vacuous when the
     terminal and the helper share an address, L18f's `hostEnv87G3_vacuous`).
   * `StageTail44G`: the challenge stage and the tail from 58848 for c̃ = ct and the challenge c.
   * `stageTail_first44G`: StageTail44G when the first block of the helper on c̃ gives the challenge.
   * `dfq44g3_verify_gen`: the frame returns the verdict of `coreNoble .l44 (xofT (hOf Hm) Tp)` given StageTail44G
     for each challenge drawn from Tp on c̃. -/
import L20b.Challenge
import L20b.Mu
import L5f.Verify44
import L16i.HostM
import L16d.Verify
import MLDSA.KS.Host.Verify

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Host (Abi3 OKW FAILW SigAt verdict xofOf xofT rm_of_getD take_lt map_toNat_ofNat getD_map_toNat
  getD_append_l getD_append_r getD_take' blockOK_congr signs_of draws_of)
open MLDSA.KS.L5e (ZRange44)
open MLDSA.KS.H44 (core_cases44 kHint44_idx kHint44_cnt good_iff44 kPoly44_poly kPoly44 fields44 cmp32 zN44)
open L16i (HelperCallM)
open L16d.H (hOf)

/-- **The frame of a call of `verify` of DFQ44G3 and what it finds around it** (L18f's `HostEnv87G3S` for the
    ML-DSA-44 G layout).

    The code: the host (dispatcher, helper calls, decoder calls, µ, challenge stage) with the immutables `impl`,
    `helper`, `fw` (the contract itself) and `T` (the terminal); the tail is `TailSpec44G3S` for the hash function
    `Hm` of the helper on marked inputs; the self-calls of the forward kernel run frames whose code satisfies `KC`.
    The terminal answers its 10,240-byte inputs whose selector is below 256 as `QT44.termImage`; the key contract
    `addr 0` (storage slot 0, 51,898 bytes of code, tr at 51834) is `slabG key ++ dir 0`. -/
structure HostEnv44G3S (E : Env3) (xs : Nat → Nat) (key : Key) (Hm : List Nat → List Nat) (impl helper fw T : Nat)
    (KC : Env3 → Prop) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  host : HostCode44G E impl helper fw T
  helper : HelperCallM E helper Hm
  self : SelfCall44G E fw KC callee
  tail : TailSpec44G3S E key Hm
  term : ∀ I, I.length = 10240 → MLDSA.KS.Dec.selector (cdOfL I) < 256 → E.toEnv.call T I = runCode QT44.termImage I
  root : E.sload 0 = addr 0
  rootSize : xs (addr 0) = 51898
  addrLt : ∀ cc, addr cc < 2^256
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (51834 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ I, E.toEnv.call (addr 0) I = runCode (L19e.slabG key ++ dir 0) I

/-- The transcript that the host hashes: tr, two zero bytes, the message. -/
theorem transcript_eq44G (E : Env3) (M1 : Nat → Nat) (key : Key) (msg : Bytes) (hml : msg.length = 32)
    (htr : key.tr.length = 64)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (51834 + i) = (key.tr.getD i 0).toNat)
    (hm1 : ∀ i, i < 34 → M1 (0x35a0 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat) :
    readMem (u1 E M1) 0x3560 98 = (msgN key.tr [] msg).map UInt8.toNat := by
  obtain ⟨t1, t2⟩ := u1_read E M1
  apply rm_of_getD _ _ _ _ (by simp [msgN, htr, hml])
  intro i hi
  rw [getD_map_toNat]
  unfold msgN
  by_cases h : i < 64
  · rw [t1 i h, hx i h, getD_append_l _ _ _ _ (by rw [htr]; exact h)]
  · rw [show 0x3560 + i = 0x35a0 + (i - 64) by omega, t2 _ (by omega), hm1 _ (by omega),
      getD_append_r _ _ _ _ (by rw [htr]; omega), htr]
    by_cases h2 : i - 64 < 2
    · rw [if_pos h2]
      have : i = 64 ∨ i = 65 := by omega
      rcases this with rfl | rfl <;> rfl
    · rw [if_neg h2]
      obtain ⟨k, rfl⟩ : ∃ k, i = 66 + k := ⟨i - 66, by omega⟩
      rw [show 66 + k - 64 = k + 2 by omega, show k + 2 - 2 = k by omega]
      rfl

/-- **The challenge stage and the tail of DFQ44G3 from 58848** for c̃ = ct and the challenge c: in a frame whose
    memory holds what the earlier stages left (c̃ at 11488 with its length 32 at 11456, a free pointer between
    0x5da0 and 2^32, the forward blocks of the four polynomials of the response at 3264, the hint masks at 3136,
    the address of the key contract at 2336), the frame returns the word at 2272 exactly when the 32 bytes of c̃ in
    the calldata are the first 32 bytes of the helper on µ ‖ Noble's w1, and the word at 2304 otherwise. -/
def StageTail44G (E : Env3) (key : Key) (Hm : List Nat → List Nat) (fw helper sg : Nat) (dir : Nat → List UInt8)
    (ct : List Nat) (c : Nat → Nat) : Prop :=
  ∀ (z : Nat → Poly) (h : Rows) (y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    (∀ a, mem a < 256) → readMem mem 11488 32 = ct → wordAt mem 11456 = 32 →
    0x5da0 ≤ wordAt mem 64 → wordAt mem 64 < 2^32 →
    (∀ j, j < 4 → BlockOK (z j) (readMem mem (3264 + 2048 * j) 2048)) →
    (∀ r, r < 4 → ∀ k, k < 256 → (wordAt mem (3136 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ I, E.toEnv.call (wordAt mem 2336) I = runCode (L19e.slabG key ++ dir 0) I) →
    let u := uOf44G z c
    let w1 := (List.range 4).flatMap fun r => (nobleRow .l44 key (L5b.zOf44 u) (L5b.cOf44 u) h r).map UInt8.toNat
    let out := Hm (wordBytes MARK ++ (readMem mem 2432 64 ++ w1))
    RunEnd E ⟨58848, 0x2cc0 :: fw :: helper :: sg :: y :: S, mem, rds⟩ buf
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sg 32 = out.take 32
        then readMem mem 2272 32 else readMem mem 2304 32))

/-- The stage when the first block of the helper on c̃ supplies the challenge. -/
theorem stageTail_first44G (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir) (sg : Nat)
    (ct : List Nat) (c : Nat → Nat) (hc : sampleNoble .l44 (Rec.sgnOf (hOf Hm ct)) ((hOf Hm ct).drop 8) = some c) :
    StageTail44G E key Hm fw helper sg dir ct c := by
  intro z h y S mem rds buf hmem hct _ _ _ hz hmask hS
  rw [← hct] at hc
  exact stage_tail44G key z h Hm E impl helper fw T X.host X.tail sg y S mem rds buf hmem X.helper.call
    X.helper.len X.helper.bytes c hc KC FS callee X.self hz hmask X.term dir hS

set_option maxHeartbeats 1600000 in
/-- `verify(bytes,bytes32,bytes)` of DFQ44G3 returns the verdict of the base model at level .l44 whose
    hashes are those of the helper on marked inputs and whose challenge tape is Tp, given a stage tail
    (`StageTail44G`) for each challenge of Tp. -/
theorem dfq44g3_verify_gen (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8)
    (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir) (Tp : List Nat → List Nat)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (ST : ∀ c, sampleNoble .l44 (Rec.sgnOf (Tp ((sig.take 32).map UInt8.toNat)))
        ((Tp ((sig.take 32).map UInt8.toNat)).drop 8) = some c →
      StageTail44G E key Hm fw helper (4 + so + 32) dir ((sig.take 32).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l44 (xofT (hOf Hm) Tp) key msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  generalize hH : hOf Hm = H at hb
  have shakeLen : ∀ I, (H I).length = 136 := fun I => by rw [← hH]; exact X.helper.len I
  have shakeBytes : ∀ I, ∀ v ∈ H I, v < 256 := fun I => by rw [← hH]; exact X.helper.bytes I
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  rcases core_cases44 (xofT H Tp) key msg sig [] b hb with ⟨hl, rfl⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hc, rfl⟩
  · -- another length
    exact end5_of_end E xs (by intro e; cases e)
      (entry_length E impl helper fw T X.host po so sig.length A hl [] _ 0 [])
  · -- the hint section is rejected
    have A' : Abi3 E po so 2420 := hl ▸ A
    have r1 := entry_setup E impl helper fw T X.host po so A' [] (fun _ => 0) 0 []
    have r2 := decode_reject E impl helper fw T X.host KC FS callee X.self (4 + so + 32) hsg helper
      (4 + so + 32) fw 0x24ad318 [impl] (e6 E fun _ => 0) 0 []
      (Or.inl (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn))
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  · -- a polynomial of the response is out of range
    have A' : Abi3 E po so 2420 := hl ▸ A
    have r1 := entry_setup E impl helper fw T X.host po so A' [] (fun _ => 0) 0 []
    have nz : ¬ ∀ j, j < 4 → ZRange44 (cdOfL (kPoly44 E.toEnv.cd (4 + so + 32) j)) := by
      intro h
      have := (good_iff44 _ _ sig hl hs).mpr h
      rw [hg] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj4, hnz⟩ := Classical.not_imp.mp hj
    have r2 := decode_reject E impl helper fw T X.host KC FS callee X.self (4 + so + 32) hsg helper
      (4 + so + 32) fw 0x24ad318 [impl] (e6 E fun _ => 0) 0 [] (Or.inr ⟨j, hj4, hnz⟩)
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  · -- the comparison of c̃
    have A' : Abi3 E po so 2420 := hl ▸ A
    have r1 := entry_setup E impl helper fw T X.host po so A' [] (fun _ => 0) 0 []
    obtain ⟨eb, e98, emsg, eok, efail⟩ := e6_read E (fun _ => 0) hz0
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp1, hl32⟩ := decode_accept E impl helper fw T X.host
      KC FS callee X.self (4 + so + 32) hsg helper (4 + so + 32) fw 0x24ad318 [impl] (e6 E fun _ => 0) eb 0 [] hr
      (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn) ((good_iff44 _ _ sig hl hs).mp hg)
    -- the message hash
    have tl : wordAt M1 0x3540 = 98 := by
      rw [← e98]
      apply Rec.wordAt_congr
      intro j hj
      exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
    have hm1 : ∀ i, i < 34 → M1 (0x35a0 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat := by
      intro i hi
      rw [hfr1 _ (Or.inr (by omega)) (Or.inr (by omega)), emsg i hi]
      by_cases h2 : i < 2
      · rw [if_pos h2, if_pos h2]
      · rw [if_neg h2, if_neg h2, show 34 + i = 36 + (i - 2) by omega, hm _ (by omega)]
    have hT := transcript_eq44G E M1 key msg hml X.trLen (by rw [X.root]; exact X.dirTr) hm1
    have r3 := mu_run E xs impl helper fw T X.host (4 + so + 32) helper fw 0x24ad318 [impl] M1 2048 o1
      (by rw [X.root]; exact X.rootSize) 98 tl (by decide) (by decide)
      (H (readMem (u1 E M1) 0x3560 98)) (by rw [← hH]; exact X.helper.call _ (by rw [rm_length]; decide))
      (shakeLen _)
    rw [hT] at r3
    generalize hTm : (msgN key.tr [] msg).map UInt8.toNat = Tm at r3
    obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2_read E M1 hM1 (H Tm) (shakeBytes Tm) (by rw [shakeLen]; decide)
      (by rw [X.root]; exact X.codeBytes)
    -- the memory at the challenge stage
    have keep : ∀ a n, 2496 ≤ a → a + n ≤ 13664 → readMem (u2 E M1 (H Tm)) a n = readMem M1 a n := fun a n h1 h2 =>
      rm_ext _ _ a a n (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have keepw : ∀ a, 2496 ≤ a → a + 32 ≤ 13664 → wordAt (u2 E M1 (H Tm)) a = wordAt M1 a := fun a h1 h2 =>
      Rec.wordAt_congr _ _ a (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have hct2 : readMem (u2 E M1 (H Tm)) 11488 32 = (sig.take 32).map UInt8.toNat := by
      rw [keep _ _ (by omega) (by omega)]
      apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
      intro i hi
      rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
    have hc' : sampleNoble .l44 (Rec.sgnOf (Tp ((sig.take 32).map UInt8.toNat)))
        ((Tp ((sig.take 32).map UInt8.toNat)).drop 8) = some c := by
      rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
      exact hc
    have hz : ∀ j, j < 4 → BlockOK (zN44 (fields .l44 sig) j) (readMem (u2 E M1 (H Tm)) (3264 + 2048 * j) 2048) := by
      intro j hj
      rw [keep _ _ (by omega) (by omega)]
      apply blockOK_congr _ _ _ _ (hblk j hj)
      intro k hk
      rw [fields44]
      exact L5e.zcoef44_noble _ _ j (kPoly44_poly _ _ sig hl hs j hj) k hk
    have hS : ∀ I, E.toEnv.call (wordAt (u2 E M1 (H Tm)) 2336) I = runCode (L19e.slabG key ++ dir 0) I := by
      intro I
      have e : wordAt (u2 E M1 (H Tm)) 2336 = addr 0 := by
        apply Rec.wordAt_bytes _ _ _ (X.addrLt 0)
        intro i hi
        rw [hroot i hi, X.root]
      rw [e]
      exact X.slab I
    subst hH
    have e64 : wordAt (u2 E M1 (hOf Hm Tm)) 64 = 0x5da0 := by
      rw [← hfp1]
      exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
    have r4 := ST c hc' (zN44 (fields .l44 sig)) hr 0xfdb52ce7 [0x24ad318, impl] (u2 E M1 (hOf Hm Tm)) 136
      (hOf Hm Tm) hM2 hct2 (by rw [keepw _ (by omega) (by omega)]; exact hl32) (by rw [e64]; decide)
      (by rw [e64]; decide) hz
      (fun r hr4 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr4 k) hS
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
    have emu : readMem (u2 E M1 ((hOf Hm) Tm)) 2432 64 = ((hOf Hm) Tm).take 64 := by
      apply rm_of_getD _ _ _ _ (by rw [List.length_take, shakeLen]; rfl)
      intro i hi
      rw [hmu i hi, getD_take' _ _ _ _ hi]
    rw [eok2, efail2, emu] at r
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
        ((xofT (hOf Hm) Tp).hash (msgN key.tr [] msg) 64 ++ wN .l44 key (fields .l44 sig) hr c).map UInt8.toNat := by
      rw [List.map_append]
      show _ = ((((hOf Hm) ((msgN key.tr [] msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat ++ _
      rw [hTm, map_toNat_ofNat _ (take_lt _ _ (shakeBytes Tm))]
    rw [ein] at r
    have cmp := cmp32 sig (by omega)
      ((hOf Hm) (((xofT (hOf Hm) Tp).hash (msgN key.tr [] msg) 64 ++ wN .l44 key (fields .l44 sig) hr c).map
        UInt8.toNat))
      (by rw [shakeLen]; decide) (shakeBytes _) (fun a => (E.toEnv.cd a).toNat) (4 + so + 32)
      (fun i hi => by show (E.toEnv.cd (4 + so + 32 + i)).toNat = _; rw [hs i (by omega)])
    unfold verdict
    by_cases hcmp : sig.take 32 = (xofT (hOf Hm) Tp).hash
        ((xofT (hOf Hm) Tp).hash (msgN key.tr [] msg) 64 ++ wN .l44 key (fields .l44 sig) hr c) 32
    · rw [if_pos (cmp.mpr hcmp)] at r
      rw [decide_eq_true hcmp, if_pos rfl]
      exact r
    · rw [if_neg (fun h => hcmp (cmp.mp h))] at r
      rw [decide_eq_false hcmp, if_neg (by decide)]
      exact r

end L20b
