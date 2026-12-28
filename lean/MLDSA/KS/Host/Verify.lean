/- SPDX-License-Identifier: MIT
   DFQ65X2: `verify(bytes,bytes32,bytes)` from the first byte of the runtime to RETURN, against the
   verification of the base model.

   dfq65x2_verify: in a call frame of the contract whose calldata is the ABI encoding of an empty key
   argument, a 32-byte message and a signature, when the verification of the base model for the
   registered key, with the helper as XOF, returns `some b`, the frame returns the selector of
   `verify` left aligned if b is true and the word 0xffffffff left aligned otherwise.

   The proof composes the paths of the host (Host/Entry, Host/Decode, Host/Mu), the challenge stage
   with the tail (`Rec.stage_tail`), and the statements of the forward kernel on its three calldata
   shapes, which the host calls as the contract itself (`SelfCall`). `HostEnv` lists what the frame
   finds around it. -/
import MLDSA.KS.Host.Model

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef PolyOf)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Rec (RecCode sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.KS.Term (ForwardOut)

/-- The frame of a call of `verify` and what it finds around it.

    The code: the host, the challenge stage, the glue and the inlined inverse kernel, with the
    immutables `helper`, `hash`, `fw` (the contract itself) and `T` (the terminal kernel). The other
    contracts: the helper answers H with 136 bytes on every input whose length is not 800 (it
    answers 800 bytes with the raw permutation), the terminal kernel is `termImage` followed by
    any bytes (the constructor creates it with zero bytes after its code), the key contract number cc
    at `addr cc` is the slab code of `key` followed by a directory. The storage:
    slot 0 holds `addr 0`, whose code holds at 22074 the three other addresses and tr. -/
structure HostEnv (E : Env3) (key : Key) (H : List Nat → List Nat) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  host : HostCode E impl helper hash fw
  stage : RecCode E T
  glue : CodeAt E.toEnv.code 13182 glueBX
  inv : CodeAt E.toEnv.code 13745 (invCode 3360)
  gjd : ∀ t ∈ ([13343, 13406, 13469, 13532, 13595, 13658, 13721, 13745] : List Nat), E.toEnv.jd t = true
  tLt : T < 2^256
  self : SelfCall E fw callee
  helperHash : E.codehash helper = hash
  shake : ∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)
  shakeLen : ∀ I, (H I).length = 136
  shakeBytes : ∀ I, ∀ v ∈ H I, v < 256
  term : ∃ pad : List UInt8, ∀ I, E.toEnv.call T I = runCode (termImage ++ pad) I
  root : E.sload 0 = addr 0
  addrLt : ∀ cc, addr cc < 2^256
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 3 → ∀ i, i < 32 → E.extcode (addr 0) (22074 + 32 * cc + i) = bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (22074 + 96 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 4 → ∀ I, E.toEnv.call (addr cc) I = runCode (slabCode key 1 cc ++ dir cc) I

theorem runCode_congr (c1 c2 : List UInt8) (I : List Nat) (h : exec c1 (cdOfL I) = exec c2 (cdOfL I)) :
    runCode c1 I = runCode c2 I := by
  unfold runCode
  rw [h]

/-- Bytes after the code of the terminal kernel are not executed. -/
theorem runCode_term (pad : List UInt8) (I : List Nat) : runCode (termImage ++ pad) I = runCode termImage I :=
  runCode_congr _ _ I ((exec_assemble termProg pad (cdOfL I) (termOut (cdOfL I)) term_plain (term_run (cdOfL I))).trans
    (term_exec (cdOfL I)).symm)

/-- The transcript that the host hashes: tr, two zero bytes, the message. -/
theorem transcript_eq (E : Env3) (M1 : Nat → Nat) (key : Key) (msg : Bytes) (hml : msg.length = 32)
    (htr : key.tr.length = 64)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (22074 + 96 + i) = (key.tr.getD i 0).toNat)
    (hm1 : ∀ i, i < 34 → M1 (0x3e00 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat) :
    readMem (u1 E M1) 0x3dc0 98 = (msgN key.tr [] msg).map UInt8.toNat := by
  obtain ⟨t1, t2⟩ := u1_read E M1
  apply rm_of_getD _ _ _ _ (by simp [msgN, htr, hml])
  intro i hi
  rw [getD_map_toNat]
  unfold msgN
  by_cases h : i < 64
  · rw [t1 i h, hx i h, getD_append_l _ _ _ _ (by rw [htr]; exact h)]
  · rw [show 0x3dc0 + i = 0x3e00 + (i - 64) by omega, t2 _ (by omega), hm1 _ (by omega),
      getD_append_r _ _ _ _ (by rw [htr]; omega), htr]
    by_cases h2 : i - 64 < 2
    · rw [if_pos h2]
      have : i = 64 ∨ i = 65 := by omega
      rcases this with rfl | rfl <;> rfl
    · rw [if_neg h2]
      obtain ⟨k, rfl⟩ : ∃ k, i = 66 + k := ⟨i - 66, by omega⟩
      rw [show 66 + k - 64 = k + 2 by omega, show k + 2 - 2 = k by omega]
      rfl

/-- Polynomial j of the response as the base model reads it in the number x. -/
def zN (x j : Nat) : Poly := fun k => (zNoble .l65 (fieldN Level.l65.zBits x (256 * j + k)) % (q : Int)).toNat

/-- The word that `verify` returns. -/
def verdict (b : Bool) : List Nat := wordBytes (if b = true then OKW else FAILW)

/-- A word read where the host wrote its bytes. -/
theorem word_of (M : Nat → Nat) (a v : Nat) (hv : v < 2^256) (h : ∀ i, i < 32 → M (a + i) = bt i v) : wordAt M a = v :=
  Rec.wordAt_bytes M a v hv h

/-- The challenge stage and the tail for the challenge c, as a run from 22241. The memory holds what
    the earlier stages leave: c̃ at 13632 with its length word at 13600, the forward blocks of the
    response at 3360, the mask words of the hints at 3168, µ at 2528, the addresses of the key contracts
    at 2336, the two return words at 2272 and 2304, and a free memory pointer above 17696. The frame
    returns the first return word exactly when the 48 bytes of c̃ in the calldata are the first 48 bytes
    of the helper output on µ followed by Noble's w1 encoding for the challenge c. -/
def StageTail (E : Env3) (key : Key) (H : List Nat → List Nat) (fw helper sigoff : Nat) (dir : Nat → List UInt8)
    (ct : List Nat) (c : Nat → Nat) : Prop :=
  ∀ (z : Nat → Poly) (h : Rows) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    (∀ a, mem a < 256) → readMem mem 13632 48 = ct → wordAt mem 13600 = 48 →
    17696 ≤ wordAt mem 64 → wordAt mem 64 < 2^32 →
    (∀ j, j < 5 → BlockOK (z j) (readMem mem (3360 + 2048 * j) 2048)) →
    (∀ r, r < 6 → ∀ k, k < 256 → (wordAt mem (3168 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ cc, cc < 4 → ∀ I, E.toEnv.call (wordAt mem (2336 + 32 * cc)) I = runCode (slabCode key 1 cc ++ dir cc) I) →
    let u : Nat → Poly := fun j => if j < 5 then z j else c
    let w1 := (List.range 6).flatMap fun r => (nobleRow .l65 key (zOf u) (cOf u) h r).map UInt8.toNat
    let out := H (readMem mem 2528 64 ++ w1)
    RunEnd E ⟨22241, 13600 :: fw :: sigoff :: helper :: R, mem, rds⟩ buf
      (.ret (if readMem (fun a => (E.toEnv.cd a).toNat) sigoff 32 = out.take 32 ∧
            readMem (fun a => (E.toEnv.cd a).toNat) (sigoff + 16) 32 = (out.drop 16).take 32
          then readMem mem 2272 32 else readMem mem 2304 32))

/-- The stage when the first 128 candidates of the helper output on c̃ supply the 49 draws: the record
    path of formal 2.6.0 (`Rec.stage_tail`). -/
theorem stageTail_rec (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (sigoff : Nat) (h3 : sigoff < 2^64)
    (ct : List Nat) (c : Nat → Nat) (hc : sampleNoble .l65 (sgnOf (H ct)) ((H ct).drop 8) = some c) :
    StageTail E key H fw helper sigoff dir ct c := by
  intro z h R mem rds buf hmem hct _ _ _ hz hmask hS
  have st := Rec.stage_tail key z h H E T X.tLt X.stage X.glue X.inv X.gjd fw sigoff helper R mem rds
  obtain ⟨pad, hterm⟩ := X.term
  exact end_of_reach3 E _ buf _ (by intro e; split at e <;> cases e) (fun m => st m h3 X.host.helperLt hmem X.shake
    X.shakeLen X.shakeBytes c (by rw [hct]; exact hc) callee
    (fun K => ⟨X.self.cd K, X.self.size K, (X.self.code K).disp, (X.self.code K).draw⟩) X.self.ret hz hmask
    (fun I => by rw [hterm I, runCode_term]) dir hS)

/-- `verify(bytes,bytes32,bytes)` of DFQ65X2 returns the verdict of the base model, for any tape `Tp` of
    the challenge whose challenge stage and tail are given (`ST`). The hashes of the base model are
    those of the helper. -/
theorem verify3_gen (key : Key) (H Tp : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (ST : ∀ c, sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c →
      StageTail E key H fw helper (4 + so + 32) dir ((sig.take 48).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l65 (xofT H Tp) key msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') := by
  suffices h : RunEnd E ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) from h 0
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  rcases core_cases_x (xofT H Tp) key msg sig [] b hb with ⟨hl, rfl⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hc, rfl⟩
  · -- another length
    exact entry_length E impl helper hash fw X.host po so sig.length A hl [] _ 0 []
  · -- the hint section is rejected
    have A' : Abi3 E po so 3309 := hl ▸ A
    have r1 := entry_setup E impl helper hash fw X.host po so A' X.helperHash [] (fun _ => 0) 0 []
    have r2 := decode_reject E impl helper hash fw X.host callee X.self (4 + so + 32) hsg (4 + so + 32) helper fw 0x24ad318
      [] (e6 E fun _ => 0) 0 []
      (Or.inl (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn))
    exact run_end r1 r2
  · -- a polynomial of the response is out of range
    have A' : Abi3 E po so 3309 := hl ▸ A
    have r1 := entry_setup E impl helper hash fw X.host po so A' X.helperHash [] (fun _ => 0) 0 []
    have nz : ¬ ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd (4 + so + 32) j)) := by
      intro h
      have := (good_iff _ _ sig hl hs).mpr h
      rw [hg] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj5, hnz⟩ := Classical.not_imp.mp hj
    have r2 := decode_reject E impl helper hash fw X.host callee X.self (4 + so + 32) hsg (4 + so + 32) helper fw 0x24ad318
      [] (e6 E fun _ => 0) 0 [] (Or.inr ⟨j, hj5, hnz⟩)
    exact run_end r1 r2
  · -- the comparison of c̃
    have A' : Abi3 E po so 3309 := hl ▸ A
    have r1 := entry_setup E impl helper hash fw X.host po so A' X.helperHash [] (fun _ => 0) 0 []
    obtain ⟨eb, e98, emsg, eok, efail⟩ := e6_read E (fun _ => 0) hz0
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp1, hl48⟩ := decode_accept E impl helper hash fw X.host callee X.self
      (4 + so + 32) hsg (4 + so + 32) helper fw 0x24ad318 [] (e6 E fun _ => 0) eb 0 [] hr
      (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn) ((good_iff _ _ sig hl hs).mp hg)
    -- the message hash
    have tl : wordAt M1 0x3da0 = 98 := by
      rw [← e98]
      apply Rec.wordAt_congr
      intro j hj
      exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
    have hm1 : ∀ i, i < 34 → M1 (0x3e00 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat := by
      intro i hi
      rw [hfr1 _ (Or.inr (by omega)) (Or.inr (by omega)), emsg i hi]
      by_cases h2 : i < 2
      · rw [if_pos h2, if_pos h2]
      · rw [if_neg h2, if_neg h2, show 34 + i = 36 + (i - 2) by omega, hm _ (by omega)]
    have hT := transcript_eq E M1 key msg hml X.trLen (by rw [X.root]; exact X.dirTr) hm1
    have r3 := mu_run E impl helper hash fw X.host (4 + so + 32) helper fw 0x24ad318 [] M1 2048 o1 98 tl (by decide)
      (by decide) (H (readMem (u1 E M1) 0x3dc0 98)) (X.shake _ (by rw [rm_length]; decide)) (X.shakeLen _)
    rw [hT] at r3
    generalize hTm : (msgN key.tr [] msg).map UInt8.toNat = Tm at r3
    obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2_read E M1 hM1 (H Tm) (X.shakeBytes Tm) (by rw [X.shakeLen]; decide)
      (by rw [X.root]; exact X.codeBytes)
    -- the memory at the challenge stage
    have keep : ∀ a n, 2592 ≤ a → a + n ≤ 15808 → readMem (u2 E M1 (H Tm)) a n = readMem M1 a n := fun a n h1 h2 =>
      rm_ext _ _ a a n (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have keepw : ∀ a, 2592 ≤ a → a + 32 ≤ 15808 → wordAt (u2 E M1 (H Tm)) a = wordAt M1 a := fun a h1 h2 =>
      Rec.wordAt_congr _ _ a (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have hct2 : readMem (u2 E M1 (H Tm)) 13632 48 = (sig.take 48).map UInt8.toNat := by
      rw [keep _ _ (by omega) (by omega)]
      apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
      intro i hi
      rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
    have hc' : sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c := by
      rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
      exact hc
    have hz : ∀ j, j < 5 → BlockOK (zN (fields .l65 sig) j) (readMem (u2 E M1 (H Tm)) (3360 + 2048 * j) 2048) := by
      intro j hj
      rw [keep _ _ (by omega) (by omega)]
      apply blockOK_congr _ _ _ _ (hblk j hj)
      intro k hk
      rw [fields65]
      exact Dec.zcoef_noble _ _ j (kPoly_poly _ _ sig hl hs j hj) k hk
    have hS : ∀ cc, cc < 4 → ∀ I, E.toEnv.call (wordAt (u2 E M1 (H Tm)) (2336 + 32 * cc)) I =
        runCode (slabCode key 1 cc ++ dir cc) I := by
      intro cc hcc I
      have e : wordAt (u2 E M1 (H Tm)) (2336 + 32 * cc) = addr cc := by
        apply word_of _ _ _ (X.addrLt cc)
        intro i hi
        cases cc with
        | zero => rw [hroot i hi, X.root]
        | succ n =>
          rw [show 2336 + 32 * (n + 1) + i = 2368 + (32 * n + i) by omega, hdir _ (by omega), X.root,
            ← Nat.add_assoc]
          exact X.dirAddr n (by omega) i hi
      rw [e]
      exact X.slab cc hcc I
    have e64 : wordAt (u2 E M1 (H Tm)) 64 = 0x5650 := by
      rw [← hfp1]
      exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
    have r4 := ST c hc' (zN (fields .l65 sig)) hr [0xfdb52ce7, 0x24ad318] (u2 E M1 (H Tm)) 136 (H Tm) hM2 hct2
      (by rw [keepw _ (by omega) (by omega)]; exact hl48) (by rw [e64]; decide) (by rw [e64]; decide) hz
      (fun r hr6 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr6 k) hS
    have r := run_end (run_trans (run_trans r1 r2) r3) r4
    -- the returned word
    have eok2 : readMem (u2 E M1 (H Tm)) 2272 32 = wordBytes OKW := by
      rw [← eok]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have efail2 : readMem (u2 E M1 (H Tm)) 2304 32 = wordBytes FAILW := by
      rw [← efail]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have emu : readMem (u2 E M1 (H Tm)) 2528 64 = (H Tm).take 64 := by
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

/-- `verify(bytes,bytes32,bytes)` of DFQ65X2 returns the verdict of the base model. -/
theorem dfq65x2_verify (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : coreNoble .l65 (xofOf H) key msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  verify3_gen key H H E impl helper hash fw T callee addr dir X X.shakeBytes (fun I => by rw [X.shakeLen]; decide)
    po so msg sig A hml hm hs
    (fun c hc => stageTail_rec key H E impl helper hash fw T callee addr dir X (4 + so + 32)
      (by have := A.sob; have := A.size; omega) _ c hc) b hb

/-- `verify(bytes,bytes32,bytes)` of DFQ65X2 returns the verdict of `verifyNoble` on the public key
    whose expansion the key contracts hold, for an XOF that the helper computes. -/
theorem dfq65x2_verify_noble (X0 : Xof) (H : List Nat → List Nat) (hx : XofOf X0 H) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 X0 pk = some key) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l65 X0 pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65x2_verify key H E impl helper hash fw T callee addr dir X po so msg sig A hml hm hs b
    (by rw [← core_xof X0 H hx]; exact verify_core X0 pk msg sig [] key hkey b hb)

end MLDSA.KS.Host
