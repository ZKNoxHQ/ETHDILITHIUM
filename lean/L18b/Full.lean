/- SPDX-License-Identifier: MIT
   L18b: `verify(bytes,bytes32,bytes)` of DFQ87G3 against FIPS 204 ML-DSA.Verify at every number of SHAKE256 blocks
   of the challenge (port of L14c/Full87.lean and the composition part of L14c/Verify87N.lean, Loop87.lean).

   The refill branch of the challenge stage (the first block of the helper on c̃ does not supply the 60 draws) is
   the hypothesis `RefillSpec87G` (StageTail87G for every challenge of `tapeN (hOf Hm) P n c̃`, and no halt when no
   n supplies the challenge): the refill function of DFQ87G3 (58930–59060, the marked first call) is not the code
   of DFQ87X2 that L14c proved, see REPORT.md. `refillSpec87G_of_first` / `refillSpec87G_sat`: it holds when the
   first block always suffices (non-vacuity).

   stageTail_n87G, stage_div87G: the stage for every n / its divergence.
   dfq87g3_verify_n, verify3_div87G: the frame on the n-block tape / no halt when no n gives a verdict.
   dfq87g3_verify_verdict_gen, dfq87g3_verify_iff_gen: FIPS 204 at every budget for a helper whose XOF is FIPS 202.
   dfq87g3_verify_verdict_full, dfq87g3_verify_iff_full: with the helper function of the code (`L16i.hS`,
     `hOf hS = shakeM`). -/
import L18b.VerifyN
import L14c.Full87
import L16i.VerifyM

set_option autoImplicit false

namespace L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Host (Abi3 OKW FAILW SigAt verdict xofOf xofT xofN rm_of_getD take_lt map_toNat_ofNat getD_map_toNat
  getD_append_l getD_append_r getD_take' blockOK_congr signs_of draws_of tapeN tapeN_lt tapeN_len8 tapeN_zero shakeK
  keccakF NoHalt noble_some sgn8_congr blocks absorb key_at verify_lift)
open MLDSA.KS.Host.M (shakeM shakeM_bytes)
open MLDSA.KS.L5g (ZRange87)
open MLDSA.KS.H87 (core_cases87 kHint87_idx kHint87_cnt good_iff87 kPoly87_poly kPoly87 fields87 cmp64
  sample_first87 XofN87 core_xofN87 xofN87_fips core_none87 verify_of_core87 verdict_ne)
open MLDSA.KS.H44 (NoHalt5 nohalt5_of_nohalt div5_of_run5)
open L16i (HelperCallM hS hOf_hS map_toNat_lt)
open L16d.H (hOf)

/-- **The refill branch of the challenge stage of DFQ87G3, as a hypothesis**: when the first block of the helper
    on c̃ (64 bytes) does not supply the 60 draws, the stage from 57626 is `StageTail87G` for every challenge c
    that the sampler draws from the tape of n more blocks of the sponge of P, and, when no n gives a challenge, the
    frame does not halt from 57626 (on the memory that the earlier stages leave). -/
def RefillSpec87G (E : Env3) (key : Key) (Hm : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (fw helper : Nat)
    (dir : Nat → List UInt8) : Prop :=
  ∀ (sg : Nat) (ct : List Nat), (accepted 60 196 ((hOf Hm ct).drop 8)).length ≠ 60 →
    (∀ n c, sampleNoble .l87 (sgnOf (tapeN (hOf Hm) P n ct)) ((tapeN (hOf Hm) P n ct).drop 8) = some c →
      StageTail87G E key Hm fw helper sg dir ct c) ∧
    ((∀ n c, sampleNoble .l87 (sgnOf (tapeN (hOf Hm) P n ct)) ((tapeN (hOf Hm) P n ct).drop 8) ≠ some c) →
      ∀ (y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
        (∀ a, mem a < 256) → readMem mem 17952 64 = ct → wordAt mem 17920 = 64 →
        22016 ≤ wordAt mem 64 → wordAt mem 64 < 2^32 →
        NoHalt E ⟨57626, 0x4600 :: fw :: sg :: helper :: y :: S, mem, rds⟩ buf)

/-- `RefillSpec87G` holds when the first block of the helper always supplies the 60 draws. -/
theorem refillSpec87G_of_first (E : Env3) (key : Key) (Hm : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat)
    (fw helper : Nat) (dir : Nat → List UInt8) (h : ∀ ct, (accepted 60 196 ((hOf Hm ct).drop 8)).length = 60) :
    RefillSpec87G E key Hm P fw helper dir :=
  fun _ ct hno => absurd (h ct) hno

/-- Non-vacuity of `RefillSpec87G`: the helper function that answers 136 zero bytes. -/
theorem refillSpec87G_sat (E : Env3) (key : Key) (P : (Nat → Nat) → Nat → Nat) (fw helper : Nat)
    (dir : Nat → List UInt8) : RefillSpec87G E key (fun _ => List.replicate 136 0) P fw helper dir :=
  refillSpec87G_of_first E key _ P fw helper dir (fun _ => by
    show (accepted 60 196 ((List.replicate 136 0).drop 8)).length = 60
    decide)

/-- The stage for every challenge of the n-block tape. -/
theorem stageTail_n87G (KC : Env3 → Prop) (FS : FwdSpec87G KC) (key : Key) (Hm : List Nat → List Nat) (E : Env3)
    (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (RS : RefillSpec87G E key Hm P fw helper dir) (sg : Nat) (ct : List Nat) (n : Nat)
    (c : Nat → Nat) (hc : sampleNoble .l87 (sgnOf (tapeN (hOf Hm) P n ct)) ((tapeN (hOf Hm) P n ct).drop 8) = some c) :
    StageTail87G E key Hm fw helper sg dir ct c := by
  by_cases hno : (accepted 60 196 ((hOf Hm ct).drop 8)).length = 60
  · have e1 : sgnOf (tapeN (hOf Hm) P n ct) = sgnOf (hOf Hm ct) :=
      sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.helper.len]; omega))
    have e2 : (tapeN (hOf Hm) P n ct).drop 8 = (hOf Hm ct).drop 8 ++ blocks P n (absorb P ct) :=
      List.drop_append_of_le_length (by rw [X.helper.len]; decide)
    rw [e1, e2] at hc
    exact stageTail_first87G KC FS key Hm E xs impl helper fw T callee addr dir X sg ct c
      (sample_first87 _ _ _ (fun v hv => X.helper.bytes ct v (List.mem_of_mem_drop hv)) c hno hc)
  · exact (RS sg ct hno).1 n c hc

/-- When the sampler fails on every n-block tape, the stage from 57626 does not halt. -/
theorem stage_div87G (key : Key) (Hm : List Nat → List Nat) (E : Env3) (helper fw : Nat) (HC : HelperCallM E helper Hm)
    (dir : Nat → List UInt8) (P : (Nat → Nat) → Nat → Nat)
    (RS : RefillSpec87G E key Hm P fw helper dir) (sg y : Nat) (ct : List Nat)
    (hnv : ∀ n c, sampleNoble .l87 (sgnOf (tapeN (hOf Hm) P n ct)) ((tapeN (hOf Hm) P n ct).drop 8) ≠ some c)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ a, mem a < 256) (hct : readMem mem 17952 64 = ct) (h64 : wordAt mem 17920 = 64)
    (hfa : 22016 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) :
    NoHalt E ⟨57626, 0x4600 :: fw :: sg :: helper :: y :: S, mem, rds⟩ buf := by
  have hno : (accepted 60 196 ((hOf Hm ct).drop 8)).length ≠ 60 := by
    intro hno
    have hx : ∀ v ∈ (hOf Hm ct).drop 8, v < 256 := fun v hv => HC.bytes ct v (List.mem_of_mem_drop hv)
    obtain ⟨rr, hrr⟩ := noble_some ((hOf Hm ct).drop 8) 60 196 (sgnOf (hOf Hm ct)) Ball.zero hno
    have h1 : sampleNoble .l87 (sgnOf (hOf Hm ct)) ((hOf Hm ct).drop 8) = some fun k => Ball.repr (rr.2.1 k) := by
      unfold sampleNoble Ball.runN
      rw [Rec.map_mod _ hx]
      show (Ball.noble 60 196 (sgnOf (hOf Hm ct)) Ball.zero ((hOf Hm ct).drop 8)).map _ = _
      rw [hrr]
      rfl
    apply hnv 0 _
    rw [tapeN_zero]
    exact h1
  exact (RS sg ct hno).2 hnv y S mem rds buf hmem hct h64 hfa hfb

/-- `verify(bytes,bytes32,bytes)` of DFQ87G3 returns the verdict of the base model whose challenge is drawn from
    the answer of the helper on c̃ followed by n blocks of the sponge of P. -/
theorem dfq87g3_verify_n (KC : Env3 → Prop) (FS : FwdSpec87G KC) (key : Key) (Hm : List Nat → List Nat) (E : Env3)
    (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (RS : RefillSpec87G E key Hm P fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (n : Nat) (b : Bool) (hb : coreNoble .l87 (xofN (hOf Hm) P n) key msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq87g3_verify_gen KC FS key Hm E xs impl helper fw T callee addr dir X (tapeN (hOf Hm) P n)
    (fun I => tapeN_lt _ P n I (X.helper.bytes I)) (fun I => tapeN_len8 _ P n I (X.helper.len I)) po so msg sig A
    hml hm hs
    (fun c hc => stageTail_n87G KC FS key Hm E xs impl helper fw T callee addr dir X P RS (4 + so + 32) _ n c hc) b hb

set_option maxHeartbeats 1600000 in
/-- `verify(bytes,bytes32,bytes)` on a signature of 4,627 bytes whose hints and response pass: when the sampler
    never draws the challenge from the tape `tapeN (hOf Hm) P n c̃`, the frame does not end (Evm5). -/
theorem verify3_div87G (KC : Env3 → Prop) (FS : FwdSpec87G KC) (key : Key) (Hm : List Nat → List Nat) (E : Env3)
    (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (RS : RefillSpec87G E key Hm P fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hl : sig.length = 4627) (hr : Rows)
    (hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hr) (hg : goodN .l87 (fields .l87 sig) = true)
    (hnv : ∀ n c, sampleNoble .l87 (sgnOf (tapeN (hOf Hm) P n ((sig.take 64).map UInt8.toNat)))
      ((tapeN (hOf Hm) P n ((sig.take 64).map UInt8.toNat)).drop 8) ≠ some c) :
    NoHalt5 E xs ⟨0, [], fun _ => 0, 0⟩ [] := by
  generalize hH : hOf Hm = H at hnv
  have shakeLen : ∀ I, (H I).length = 136 := fun I => by rw [← hH]; exact X.helper.len I
  have shakeBytes : ∀ I, ∀ v ∈ H I, v < 256 := fun I => by rw [← hH]; exact X.helper.bytes I
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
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
  have e64 : wordAt (u2 E M1 (H Tm)) 64 = 0x8f40 := by
    rw [← hfp1]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
  subst hH
  have D := stage_div87G key Hm E helper fw X.helper dir P RS (4 + so + 32) 0xfdb52ce7 _ hnv
    [0x24ad318, impl] (u2 E M1 (hOf Hm Tm)) 136 (hOf Hm Tm) hM2 hct2
    (by rw [keepw _ (by omega) (by omega)]; exact hl64) (by rw [e64]; decide) (by rw [e64]; decide)
  exact div5_of_run5 (run5_trans (run5_of_run E xs (run_trans r1 r2)) r3) (nohalt5_of_nohalt E xs _ _ D)

/-! FIPS 204 at every budget. -/

/-- **A verdict of FIPS 204 is the word that `verify(bytes,bytes32,bytes)` of DFQ87G3 returns**, for a helper
    function whose XOF (read through `hOf`) is FIPS 202 at every budget. -/
theorem dfq87g3_verify_verdict_gen (KC : Env3 → Prop) (FS : FwdSpec87G KC) (Hm : List Nat → List Nat)
    (hx : ∀ a n, XofN87 (fips a (n + 1)) (hOf Hm) keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (RS : RefillSpec87G E key Hm keccakF fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l87 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l87 a c pk msg sig [] key b hk hpk hb
  exact dfq87g3_verify_n KC FS key Hm E xs impl helper fw T callee addr dir X keccakF RS po so msg sig A hml hm hs n b
    (by rw [← core_xofN87 (fips A0 (n + 1)) (hOf Hm) keccakF n (hx A0 n)]
        exact MLDSA.KS.H87.verify_core87 _ pk msg sig [] key hk' b hv)

/-- **`verify(bytes,bytes32,bytes)` of DFQ87G3 returns the success word if and only if FIPS 204 accepts**, for a
    helper function whose XOF is FIPS 202 at every budget. -/
theorem dfq87g3_verify_iff_gen (KC : Env3 → Prop) (FS : FwdSpec87G KC) (Hm : List Nat → List Nat)
    (hx : ∀ a n, XofN87 (fips a (n + 1)) (hOf Hm) keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (RS : RefillSpec87G E key Hm keccakF fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true := by
  constructor
  · intro hok
    have hHb : ∀ I, ∀ v ∈ hOf Hm I, v < 256 := X.helper.bytes
    have hHl : ∀ I, (hOf Hm I).length = 136 := X.helper.len
    obtain ⟨a, c0, hk⟩ := hkey
    by_cases hex : ∃ n b, coreNoble .l87 (xofN (hOf Hm) keccakF n) key msg sig [] = some b
    · obtain ⟨n, b, hb⟩ := hex
      have Rb := ends5_of E xs _ (dfq87g3_verify_n KC FS key Hm E xs impl helper fw T callee addr dir X keccakF RS
        po so msg sig A hml hm hs n b hb)
      have e := ends5_unique E xs _ _ hok Rb trivial trivial
      have hbt : b = true := by
        cases b with
        | true => rfl
        | false => exact absurd (Res.ret.inj e) verdict_ne
      subst hbt
      have hk' := key_at .l87 a c0 pk key hk a (n + 1) (Nat.le_refl _)
      have hc := hb
      rw [← core_xofN87 (fips a (n + 1)) (hOf Hm) keccakF n (hx a n)] at hc
      have hv := verify_of_core87 _ pk msg sig [] key hk' hpk (Nat.zero_le _) true hc
      refine ⟨a, n + 1, ?_⟩
      rw [← fips_standard]
      exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv
    · exfalso
      have hnone : ∀ n, coreNoble .l87 (xofN (hOf Hm) keccakF n) key msg sig [] = none := by
        intro n
        cases h : coreNoble .l87 (xofN (hOf Hm) keccakF n) key msg sig [] with
        | none => rfl
        | some b => exact absurd ⟨n, b, h⟩ hex
      obtain ⟨hl, hr, hn, hg, -⟩ := core_none87 _ key msg sig [] (hnone 0)
      have hnv : ∀ n c, sampleNoble .l87 (sgnOf (tapeN (hOf Hm) keccakF n ((sig.take 64).map UInt8.toNat)))
          ((tapeN (hOf Hm) keccakF n ((sig.take 64).map UInt8.toNat)).drop 8) ≠ some c := by
        intro n c hc
        obtain ⟨-, -, -, -, hs0⟩ := core_none87 _ key msg sig [] (hnone n)
        have hc' : sampleNoble .l87 (signs ((xofN (hOf Hm) keccakF n).ball (sig.take 64)))
            (draws ((xofN (hOf Hm) keccakF n).ball (sig.take 64))) = some c := by
          show sampleNoble .l87 (signs ((tapeN (hOf Hm) keccakF n ((sig.take 64).map UInt8.toNat)).map UInt8.ofNat))
            (draws ((tapeN (hOf Hm) keccakF n ((sig.take 64).map UInt8.toNat)).map UInt8.ofNat)) = some c
          rw [signs_of _ (tapeN_lt _ keccakF n _ (hHb _)) (tapeN_len8 _ keccakF n _ (hHl _)),
            draws_of _ (tapeN_lt _ keccakF n _ (hHb _))]
          exact hc
        rw [hs0] at hc'
        cases hc'
      have D := verify3_div87G KC FS key Hm E xs impl helper fw T callee addr dir X keccakF RS po so msg sig A hml hm
        hs hl hr hn hg hnv
      obtain ⟨m', b', hR⟩ := hok
      exact D 0 (.ret (verdict true)) m' b' trivial hR
  · intro hb
    exact ends5_of E xs _ (dfq87g3_verify_verdict_gen KC FS Hm hx pk key hkey hpk E xs impl helper fw T callee addr
      dir X RS po so msg sig A hml hm hs true hb)

/-! The helper function of the code: `hS` (L16i), `hOf hS = shakeM`. -/

/-- The XOF of the base model on n refill blocks, read through `hS`, is FIPS 202's SHAKE at `(blocksA, n + 1)`. -/
theorem xofN87_hS (blocksA n : Nat) : XofN87 (fips blocksA (n + 1)) (hOf hS) keccakF n where
  h64 I := by rw [hOf_hS, shakeM_bytes _ (map_toNat_lt I)]; exact (xofN87_fips blocksA n).h64 I
  tape ct := by
    rw [(xofN87_fips blocksA n).tape ct, hOf_hS]
    unfold tapeN
    rw [shakeM_bytes _ (map_toNat_lt ct)]

/-- **A verdict of FIPS 204 is the word that `verify(bytes,bytes32,bytes)` of DFQ87G3 returns** (any budget of the
    challenge stream, no hypothesis on SampleInBall), with the helper function of the code. -/
theorem dfq87g3_verify_verdict_full (KC : Env3 → Prop) (FS : FwdSpec87G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key hS impl helper fw T KC callee addr dir)
    (RS : RefillSpec87G E key hS keccakF fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l87 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq87g3_verify_verdict_gen KC FS hS xofN87_hS pk key hkey hpk E xs impl helper fw T callee addr dir X RS po so msg
    sig A hml hm hs b hb

/-- **`verify(bytes,bytes32,bytes)` of DFQ87G3 returns the success word if and only if FIPS 204 ML-DSA-87.Verify
    accepts** (any budget, no hypothesis on SampleInBall), given the forward kernel (`FwdSpec87G`), the host
    environment (`HostEnv87G3`, helper function of the code) and the refill branch (`RefillSpec87G`). -/
theorem dfq87g3_verify_iff_full (KC : Env3 → Prop) (FS : FwdSpec87G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key hS impl helper fw T KC callee addr dir)
    (RS : RefillSpec87G E key hS keccakF fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true :=
  dfq87g3_verify_iff_gen KC FS hS xofN87_hS pk key hkey hpk E xs impl helper fw T callee addr dir X RS po so msg sig A
    hml hm hs

end L18b
