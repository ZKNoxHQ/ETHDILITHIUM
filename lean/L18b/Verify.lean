/- SPDX-License-Identifier: MIT
   L18b: `verify(bytes,bytes32,bytes)` of DFQ87G3 from the first byte of the runtime to RETURN, against the
   verification of the base model at level .l87 (port of L5k/Verify87.lean to the G3 host).

   The semantics is Evm5: the host checks that the root key contract has 47,242 bytes of code before it reads its
   directory (two addresses and tr, 128 bytes at 47114). The forward kernel (bytes [35778, 50815)) is the hypothesis
   `FwdSpec87G KC` (the conclusions of L18a's `fwd87g3_*` for every frame whose code satisfies KC), the tail
   [50815, 56858) is `TailSpec87G3`, the helper is `L16i.HelperCallM` (answers on marked inputs).

   dfq87g3_verify: in a call frame of the contract whose calldata is the ABI encoding of an empty key argument,
   a 32-byte message and a signature, when `coreNoble .l87` with `hOf Hm` as XOF (one block of 136 bytes as the
   tape of the challenge) returns `some b`, the frame returns the verdict word of b. -/
import L18b.Challenge
import L18b.Mu
import L5k.Verify87
import L16i.HostM
import L16d.Verify
import MLDSA.KS.Host.Verify

set_option autoImplicit false

namespace L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Host (Abi3 OKW FAILW SigAt verdict xofOf rm_of_getD take_lt map_toNat_ofNat getD_map_toNat
  getD_append_l getD_append_r getD_take' blockOK_congr signs_of draws_of)
open MLDSA.KS.L5g (ZRange87)
open MLDSA.KS.H87 (core_cases87 kHint87_idx kHint87_cnt good_iff87 kPoly87_poly kPoly87 fields87 cmp64
  XofOf87 core_xof87 verify_core87)
open L16i (HelperCallM)
open L16d.H (hOf)

/-- **The frame of a call of `verify` of DFQ87G3 and what it finds around it.**

    The code: the host (dispatcher, helper calls, decoder calls, µ, challenge stage) with the immutables
    `impl`, `helper`, `fw` (the contract itself) and `T` (the terminal kernel); the tail is `TailSpec87G3`
    for the hash function `Hm` of the helper on marked inputs; the self-calls of the forward kernel run frames
    whose code satisfies `KC`. The terminal kernel answers its 8,192-byte input as `QT87.termImage`, the key
    contract number cc < 3 at `addr cc` is `slabG key cc dir`. The storage: slot 0 holds `addr 0`, whose
    code (47,242 bytes) holds at 47114 the two other addresses and tr. -/
structure HostEnv87G3 (E : Env3) (xs : Nat → Nat) (key : Key) (Hm : List Nat → List Nat) (impl helper fw T : Nat)
    (KC : Env3 → Prop) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8) : Prop where
  host : HostCode87G E impl helper fw T
  helper : HelperCallM E helper Hm
  self : SelfCall87G E fw KC callee
  tail : TailSpec87G3 E key Hm
  term : ∀ I, I.length = 8192 → E.toEnv.call T I = runCode QT87.termImage I
  root : E.sload 0 = addr 0
  rootSize : xs (addr 0) = 47242
  addrLt : ∀ cc, addr cc < 2^256
  codeBytes : ∀ i, E.extcode (addr 0) i < 256
  dirAddr : ∀ cc, cc < 2 → ∀ i, i < 32 → E.extcode (addr 0) (47114 + 32 * cc + i) = bt i (addr (cc + 1))
  dirTr : ∀ i, i < 64 → E.extcode (addr 0) (47114 + 64 + i) = (key.tr.getD i 0).toNat
  trLen : key.tr.length = 64
  slab : ∀ cc, cc < 3 → ∀ I, E.toEnv.call (addr cc) I = runCode (slabG key cc dir) I

/-- The transcript that the host hashes: tr, two zero bytes, the message. -/
theorem transcript_eq87 (E : Env3) (M1 : Nat → Nat) (key : Key) (msg : Bytes) (hml : msg.length = 32)
    (htr : key.tr.length = 64)
    (hx : ∀ i, i < 64 → E.extcode (E.sload 0) (47114 + 64 + i) = (key.tr.getD i 0).toNat)
    (hm1 : ∀ i, i < 34 → M1 (0x4ee0 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat) :
    readMem (u1 E M1) 0x4ea0 98 = (msgN key.tr [] msg).map UInt8.toNat := by
  obtain ⟨t1, t2⟩ := u1_read E M1
  apply rm_of_getD _ _ _ _ (by simp [msgN, htr, hml])
  intro i hi
  rw [getD_map_toNat]
  unfold msgN
  by_cases h : i < 64
  · rw [t1 i h, hx i h, getD_append_l _ _ _ _ (by rw [htr]; exact h)]
  · rw [show 0x4ea0 + i = 0x4ee0 + (i - 64) by omega, t2 _ (by omega), hm1 _ (by omega),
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
def zN87 (x j : Nat) : Poly := fun k => (zNoble .l87 (fieldN Level.l87.zBits x (256 * j + k)) % (q : Int)).toNat

set_option maxHeartbeats 1600000 in
/-- `verify(bytes,bytes32,bytes)` of DFQ87G3 returns the verdict of the base model at level .l87 whose
    hashes and challenge tape are those of the helper on marked inputs, given the forward kernel (`FwdSpec87G`). -/
theorem dfq87g3_verify (KC : Env3 → Prop) (FS : FwdSpec87G KC) (key : Key) (Hm : List Nat → List Nat) (E : Env3)
    (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : coreNoble .l87 (xofOf (hOf Hm)) key msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  generalize hH : hOf Hm = H at hb
  have shakeLen : ∀ I, (H I).length = 136 := fun I => by rw [← hH]; exact X.helper.len I
  have shakeBytes : ∀ I, ∀ v ∈ H I, v < 256 := fun I => by rw [← hH]; exact X.helper.bytes I
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  rcases core_cases87 (xofOf H) key msg sig [] b hb with ⟨hl, rfl⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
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
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, -, -⟩ := decode_accept87 KC FS E impl helper fw T X.host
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
    have hc' : sampleNoble .l87 (Rec.sgnOf (H (readMem (u2 E M1 (H Tm)) 17952 64)))
        ((H (readMem (u2 E M1 (H Tm)) 17952 64)).drop 8) = some c := by
      rw [hct2, ← signs_of _ (shakeBytes _) (by rw [shakeLen]; decide), ← draws_of _ (shakeBytes _)]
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
    have r4 := stage_tail87 key (zN87 (fields .l87 sig)) hr Hm E impl helper fw T X.host X.tail
      (4 + so + 32) 0xfdb52ce7 [0x24ad318, impl] (u2 E M1 (hOf Hm Tm)) 136 (hOf Hm Tm) (by omega) hM2 X.helper.call
      X.helper.len X.helper.bytes c hc' KC FS callee X.self hz
      (fun r hr8 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr8 k) X.term dir hS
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
        ((xofOf (hOf Hm)).hash (msgN key.tr [] msg) 64 ++ wN .l87 key (fields .l87 sig) hr c).map UInt8.toNat := by
      rw [List.map_append]
      show _ = ((((hOf Hm) ((msgN key.tr [] msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat ++ _
      rw [hTm, map_toNat_ofNat _ (take_lt _ _ (shakeBytes Tm))]
    rw [ein] at r
    have cmp := cmp64 sig (by omega)
      ((hOf Hm) (((xofOf (hOf Hm)).hash (msgN key.tr [] msg) 64 ++ wN .l87 key (fields .l87 sig) hr c).map UInt8.toNat))
      (by rw [shakeLen]; decide) (shakeBytes _) (fun a => (E.toEnv.cd a).toNat) (4 + so + 32)
      (fun i hi => by show (E.toEnv.cd (4 + so + 32 + i)).toNat = _; rw [hs i (by omega)])
    unfold verdict
    by_cases hcmp : sig.take 64 = (xofOf (hOf Hm)).hash
        ((xofOf (hOf Hm)).hash (msgN key.tr [] msg) 64 ++ wN .l87 key (fields .l87 sig) hr c) 64
    · rw [if_pos (cmp.mpr hcmp)] at r
      rw [decide_eq_true hcmp, if_pos rfl]
      exact r
    · rw [if_neg (fun h => hcmp (cmp.mp h))] at r
      rw [decide_eq_false hcmp, if_neg (by decide)]
      exact r

/-- `verify(bytes,bytes32,bytes)` of DFQ87G3 returns the verdict of `verifyNoble .l87` on the public key whose
    expansion the key contracts hold, for an XOF that the helper computes on marked inputs. -/
theorem dfq87g3_verify_noble (KC : Env3 → Prop) (FS : FwdSpec87G KC) (X0 : Xof) (Hm : List Nat → List Nat)
    (hx : XofOf87 X0 (hOf Hm)) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l87 X0 pk = some key) (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l87 X0 pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq87g3_verify KC FS key Hm E xs impl helper fw T callee addr dir X po so msg sig A hml hm hs b
    (by rw [← core_xof87 X0 (hOf Hm) hx]; exact verify_core87 X0 pk msg sig [] key hkey b hb)

end L18b
