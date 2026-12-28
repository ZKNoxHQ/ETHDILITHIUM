/- SPDX-License-Identifier: MIT
   DFQ65G3: `verify(bytes,bytes32,bytes)` from the first byte of the runtime to RETURN, against the
   verification of the base model (Host/Verify.lean for DFQ65X2).

   dfq65g3_verify: in a call frame of the contract whose calldata is the ABI encoding of an empty key
   argument, a 32-byte message and a signature, when the verification of the base model for the
   registered key, with the helper as XOF, returns `some b`, the frame returns the selector of
   `verify` left aligned if b is true and the word 0xffffffff left aligned otherwise.

   DFQ65G3 is one contract: the forward kernel, the SHAKE trampoline and the terminal are reached by
   calls of the contract by itself (`helper`, the address of the frame's code), told apart by the
   calldata. `HostEnvG3` lists what the frame finds around it; its hypotheses on the self-calls are
   stated on disjoint classes of inputs (selector 0xface6501: a run of the kernel code; marker word
   0xface6504: the oracle H; 12,288 bytes with a selector below 256: the terminal image). -/
import MLDSA.KS.HostG3.Entry
import MLDSA.KS.HostG3.Tail
import MLDSA.KS.Host.Verify

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef PolyOf)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.KS.Term (ForwardOut)

/-- The frame of a call of `verify` of DFQ65G3 and what it finds around it.

    The code: the host, the challenge stage, the glue and the inlined inverse kernel, with the
    immutables `impl` (the address of deployment) and `helper` (the contract itself). The calls of the
    contract by itself: on the selector 0xface6501 it runs the kernel code (`SelfCallG3`); on the
    marker word followed by J it answers H J (136 bytes); on 12,288 bytes with a selector below 256 it
    answers what the terminal image computes. The key contract number k < 2 at `addr k` is the slab
    code of `key` for two contracts, followed by a directory. The storage: slot 0 holds `addr 0`,
    whose code holds at 44026 the address of the second key contract, then tr. -/
structure HostEnvG3 (E : Env3) (key : Key) (H : List Nat → List Nat) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  host : HostCodeT E impl helper
  jt : E.toEnv.jd 52846 = true
  glue : CodeAt E.toEnv.code 52846 glueBG3
  inv : CodeAt E.toEnv.code 53388 (invCode 3296)
  gjd : ∀ t ∈ ([52949, 53012, 53075, 53138, 53201, 53264, 53364, 53388] : List Nat), E.toEnv.jd t = true
  self : SelfCallG3 E helper callee
  shake : ∀ J, E.toEnv.call helper (wordBytes markG ++ J) = some (H J)
  shakeLen : ∀ I, (H I).length = 136
  shakeBytes : ∀ I, ∀ v ∈ H I, v < 256
  term : ∀ I, I.length = 12288 → Dec.selector (cdOfL I) < 256 → E.toEnv.call helper I = runCode termImage I
  root : E.sload 0 = addr 0
  addrLt : ∀ k, addr k < 2^256
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ i, i < 32 → E.extcode (addr 0) (44026 + i) = bt i (addr 1)
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (44026 + 32 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ k, k < 2 → ∀ I, E.toEnv.call (addr k) I = runCode (slabCode key 2 k ++ dir k) I

/-- The transcript that the host hashes: tr, two zero bytes, the message. -/
theorem transcript_eqG3 (E : Env3) (M1 : Nat → Nat) (key : Key) (msg : Bytes) (hml : msg.length = 32)
    (htr : key.tr.length = 64)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (44026 + 32 + i) = (key.tr.getD i 0).toNat)
    (hm1 : ∀ i, i < 34 → M1 (0x3dc0 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat) :
    readMem (u1G3 E M1) 0x3d80 98 = (msgN key.tr [] msg).map UInt8.toNat := by
  obtain ⟨t1, t2⟩ := u1G3_read E M1
  apply rm_of_getD _ _ _ _ (by simp [msgN, htr, hml])
  intro i hi
  rw [getD_map_toNat]
  unfold msgN
  by_cases h : i < 64
  · rw [t1 i h, hx i h, getD_append_l _ _ _ _ (by rw [htr]; exact h)]
  · rw [show 0x3d80 + i = 0x3dc0 + (i - 64) by omega, t2 _ (by omega), hm1 _ (by omega),
      getD_append_r _ _ _ _ (by rw [htr]; omega), htr]
    by_cases h2 : i - 64 < 2
    · rw [if_pos h2]
      have : i = 64 ∨ i = 65 := by omega
      rcases this with rfl | rfl <;> rfl
    · rw [if_neg h2]
      obtain ⟨k, rfl⟩ : ∃ k, i = 66 + k := ⟨i - 66, by omega⟩
      rw [show 66 + k - 64 = k + 2 by omega, show k + 2 - 2 = k by omega]
      rfl

/-- The challenge stage and the tail of DFQ65G3 for the challenge c, as a run from 61846. -/
def StageTailG3 (E : Env3) (key : Key) (H : List Nat → List Nat) (helper sigoff : Nat) (dir : Nat → List UInt8)
    (ct : List Nat) (c : Nat → Nat) : Prop :=
  ∀ (z : Nat → Poly) (h : Rows) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    (∀ a, mem a < 256) → readMem mem 13568 48 = ct → wordAt mem 13536 = 48 → wordAt mem 64 = 0x5610 →
    (∀ j, j < 5 → BlockOK (z j) (readMem mem (3296 + 2048 * j) 2048)) →
    (∀ r, r < 6 → ∀ k, k < 256 → (wordAt mem (3104 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ k, k < 2 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * k)) I = runCode (slabCode key 2 k ++ dir k) I) →
    let u : Nat → Poly := fun j => if j < 5 then z j else c
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (readMem mem 2464 64 ++ w1)
    RunEnd E ⟨61846, 13536 :: sigoff :: helper :: R, mem, rds⟩ buf
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sigoff 32 = out.take 32 ∧
            readMem (fun a => (E.toEnv.cd a).toNat) (sigoff + 16) 32 = (out.drop 16).take 32
          then readMem mem 2272 32 else readMem mem 2304 32))

/-- The stage when the first 128 candidates of the helper output on c̃ supply the 49 draws. -/
theorem stageTail_recG3 (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (c : Nat → Nat) (hc : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8) = some c) :
    StageTailG3 E key H helper sigoff dir ct c := by
  intro z h R mem rds buf hmem hct _ _ hz hmask hS
  exact end_of_reach3 E _ buf _ (by intro e; split at e <;> cases e) (fun m =>
    stage_tailG3 key z h H E impl helper X.host X.jt X.glue X.inv X.gjd sigoff R mem rds m h3 hmem X.shake
      X.shakeLen X.shakeBytes c (by rw [hct]; exact hc) callee
      (fun K => ⟨X.self.cd K, X.self.size K, (X.self.code K).disp, (X.self.code K).code⟩) X.self.ret hz hmask
      X.term dir hS)

/-- `verify(bytes,bytes32,bytes)` of DFQ65G3 returns the verdict of the base model, for any tape `Tp` of
    the challenge whose challenge stage and tail are given (`ST`). -/
theorem verify3_genG3 (key : Key) (H Tp : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (ST : ∀ c, sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c →
      StageTailG3 E key H helper (4 + so + 32) dir ((sig.take 48).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l65 (xofT H Tp) key msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') := by
  suffices h : RunEnd E ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) from h 0
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  rcases core_cases_x (xofT H Tp) key msg sig [] b hb with ⟨hl, rfl⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hc, rfl⟩
  · -- another length
    exact entry_lengthG3 E impl helper X.host po so sig.length A hl [] _ 0 []
  · -- the hint section is rejected
    have A' : Abi3 E po so 3309 := hl ▸ A
    have r1 := entry_setupG3 E impl helper X.host po so A' [] (fun _ => 0) 0 []
    have r2 := decode_rejectG3 E impl helper X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) 0x24ad318 impl
      [] (e6G3 E fun _ => 0) 0 []
      (Or.inl (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn))
    exact run_end r1 r2
  · -- a polynomial of the response is out of range
    have A' : Abi3 E po so 3309 := hl ▸ A
    have r1 := entry_setupG3 E impl helper X.host po so A' [] (fun _ => 0) 0 []
    have nz : ¬ ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd (4 + so + 32) j)) := by
      intro h
      have := (good_iff _ _ sig hl hs).mpr h
      rw [hg] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj5, hnz⟩ := Classical.not_imp.mp hj
    have r2 := decode_rejectG3 E impl helper X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) 0x24ad318 impl
      [] (e6G3 E fun _ => 0) 0 [] (Or.inr ⟨j, hj5, hnz⟩)
    exact run_end r1 r2
  · -- the comparison of c̃
    have A' : Abi3 E po so 3309 := hl ▸ A
    have r1 := entry_setupG3 E impl helper X.host po so A' [] (fun _ => 0) 0 []
    obtain ⟨eb, e98, emsg, eok, efail⟩ := e6G3_read E (fun _ => 0) hz0
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp1, hl48⟩ := decode_acceptG3 E impl helper X.host callee X.self
      (4 + so + 32) hsg helper (4 + so + 32) 0x24ad318 impl [] (e6G3 E fun _ => 0) eb 0 [] hr
      (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn) ((good_iff _ _ sig hl hs).mp hg)
    -- the message hash
    have tl : wordAt M1 0x3d60 = 98 := by
      rw [← e98]
      apply Rec.wordAt_congr
      intro j hj
      exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
    have hm1 : ∀ i, i < 34 → M1 (0x3dc0 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat := by
      intro i hi
      rw [hfr1 _ (Or.inr (by omega)) (Or.inr (by omega)), emsg i hi]
      by_cases h2 : i < 2
      · rw [if_pos h2, if_pos h2]
      · rw [if_neg h2, if_neg h2, show 34 + i = 36 + (i - 2) by omega, hm _ (by omega)]
    have hT := transcript_eqG3 E M1 key msg hml X.trLen (by rw [X.root]; exact X.dirTr) hm1
    have r3 := mu_runG3 E impl helper X.host helper (4 + so + 32) 0x24ad318 impl [] M1 2048 o1 98 tl (by decide)
      (by decide) (H (readMem (u1G3 E M1) 0x3d80 98)) (X.shake _) (X.shakeLen _)
    rw [hT] at r3
    generalize hTm : (msgN key.tr [] msg).map UInt8.toNat = Tm at r3
    obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2G3_read E M1 hM1 (H Tm) (X.shakeBytes Tm) (by rw [X.shakeLen]; decide)
      (by rw [X.root]; exact X.codeBytes)
    -- the memory at the challenge stage
    have keep : ∀ a n, 2528 ≤ a → a + n ≤ 15712 → readMem (u2G3 E M1 (H Tm)) a n = readMem M1 a n := fun a n h1 h2 =>
      rm_ext _ _ a a n (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have keepw : ∀ a, 2528 ≤ a → a + 32 ≤ 15712 → wordAt (u2G3 E M1 (H Tm)) a = wordAt M1 a := fun a h1 h2 =>
      Rec.wordAt_congr _ _ a (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have hct2 : readMem (u2G3 E M1 (H Tm)) 13568 48 = (sig.take 48).map UInt8.toNat := by
      rw [keep _ _ (by omega) (by omega)]
      apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
      intro i hi
      rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
    have hc' : sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c := by
      rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
      exact hc
    have hz : ∀ j, j < 5 → BlockOK (zN (fields .l65 sig) j) (readMem (u2G3 E M1 (H Tm)) (3296 + 2048 * j) 2048) := by
      intro j hj
      rw [keep _ _ (by omega) (by omega)]
      apply blockOK_congr _ _ _ _ (hblk j hj)
      intro k hk
      rw [fields65]
      exact Dec.zcoef_noble _ _ j (kPoly_poly _ _ sig hl hs j hj) k hk
    have hS : ∀ k, k < 2 → ∀ I, E.toEnv.call (wordAt (u2G3 E M1 (H Tm)) (2336 + 32 * k)) I =
        runCode (slabCode key 2 k ++ dir k) I := by
      intro k hk I
      have e : wordAt (u2G3 E M1 (H Tm)) (2336 + 32 * k) = addr k := by
        apply word_of _ _ _ (X.addrLt k)
        intro i hi
        have : k = 0 ∨ k = 1 := by omega
        rcases this with rfl | rfl
        · rw [hroot i hi, X.root]
        · rw [show 2336 + 32 * 1 + i = 2368 + i by omega, hdir _ (by omega), X.root]
          exact X.dirAddr i hi
      rw [e]
      exact X.slab k hk I
    have e64 : wordAt (u2G3 E M1 (H Tm)) 64 = 0x5610 := by
      rw [← hfp1]
      exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
    have r4 := ST c hc' (zN (fields .l65 sig)) hr [0xfdb52ce7, 0x24ad318, impl] (u2G3 E M1 (H Tm)) 136 (H Tm) hM2 hct2
      (by rw [keepw _ (by omega) (by omega)]; exact hl48) e64 hz
      (fun r hr6 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr6 k) hS
    have r := run_end (run_trans (run_trans r1 r2) r3) r4
    -- the returned word
    have eok2 : readMem (u2G3 E M1 (H Tm)) 2272 32 = wordBytes OKW := by
      rw [← eok]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have efail2 : readMem (u2G3 E M1 (H Tm)) 2304 32 = wordBytes FAILW := by
      rw [← efail]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have emu : readMem (u2G3 E M1 (H Tm)) 2464 64 = (H Tm).take 64 := by
      apply rm_of_getD _ _ _ _ (by rw [List.length_take, X.shakeLen]; rfl)
      intro i hi
      rw [hmu i hi, getD_take' _ _ _ _ hi]
    rw [eok2, efail2, emu] at r
    -- the input of the last hash and the comparison
    have ez : zOf (fun j => if j < 5 then zN (fields .l65 sig) j else c) = responseN .l65 (fields .l65 sig) := by
      unfold zOf responseN
      apply congrArg List.toArray
      apply List.map_congr_left
      intro j hj
      show transformE false (if j < 5 then zN (fields .l65 sig) j else c) = _
      rw [if_pos (List.mem_range.mp hj), transform_eq]
      rfl
    have ec : cOf (fun j => if j < 5 then zN (fields .l65 sig) j else c) = transformN false c := by
      show transformE false (if (5 : Nat) < 5 then zN (fields .l65 sig) 5 else c) = _
      rw [if_neg (by decide), transform_eq]
    rw [ez, ec] at r
    have ew : ((List.range 6).flatMap fun r =>
        (nobleRow .l65 key (responseN .l65 (fields .l65 sig)) (transformN false c) hr r).map UInt8.toNat) =
        (wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat := by
      unfold wN
      rw [List.map_flatMap]
      rfl
    rw [ew] at r
    have ein : (H Tm).take 64 ++ (wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat =
        ((xofT H Tp).hash (msgN key.tr [] msg) 64 ++ wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat := by
      rw [List.map_append]
      show _ = (((H ((msgN key.tr [] msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat ++ _
      rw [hTm, map_toNat_ofNat _ (take_lt _ _ (X.shakeBytes Tm))]
    rw [ein] at r
    have cmp := cmp48 sig (by omega)
      (H (((xofT H Tp).hash (msgN key.tr [] msg) 64 ++ wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat))
      (by rw [X.shakeLen]; decide) (X.shakeBytes _) (fun a => (E.toEnv.cd a).toNat) (4 + so + 32)
      (fun i hi => by show (E.toEnv.cd (4 + so + 32 + i)).toNat = _; rw [hs i (by omega)])
    unfold verdict
    by_cases hcmp : sig.take 48 = (xofT H Tp).hash
        ((xofT H Tp).hash (msgN key.tr [] msg) 64 ++ wN .l65 key (fields .l65 sig) hr c) 48
    · rw [if_pos (cmp.mpr hcmp)] at r
      rw [decide_eq_true hcmp, if_pos rfl]
      exact r
    · rw [if_neg (fun h => hcmp (cmp.mp h))] at r
      rw [decide_eq_false hcmp, if_neg (by decide)]
      exact r

/-- `verify(bytes,bytes32,bytes)` of DFQ65G3 returns the verdict of the base model. -/
theorem dfq65g3_verify (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : coreNoble .l65 (xofOf H) key msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  verify3_genG3 key H H E impl helper callee addr dir X X.shakeBytes (fun I => by rw [X.shakeLen]; decide)
    po so msg sig A hml hm hs
    (fun c hc => stageTail_recG3 key H E impl helper callee addr dir X (4 + so + 32)
      (by have := A.sob; have := A.size; omega) _ c hc) b hb

/-- `verify(bytes,bytes32,bytes)` of DFQ65G3 returns the verdict of `verifyNoble` on the public key
    whose expansion the key contracts hold, for an XOF that the helper computes. -/
theorem dfq65g3_verify_noble (X0 : Xof) (H : List Nat → List Nat) (hx : XofOf X0 H) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 X0 pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l65 X0 pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65g3_verify key H E impl helper callee addr dir X po so msg sig A hml hm hs b
    (by rw [← core_xof X0 H hx]; exact verify_core X0 pk msg sig [] key hkey b hb)

end MLDSA.KS.Host
