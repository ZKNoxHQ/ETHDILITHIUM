/- SPDX-License-Identifier: MIT
   L20b: `verify(bytes,bytes32,bytes)` of DFQ44G3 against FIPS 204 ML-DSA.Verify at every number of SHAKE256 blocks
   of the challenge (port of L18b/Full.lean to DFQ44G3, on `HostEnv44G3S`; the ML-DSA-44 model facts of L5h/L16i).

   `RefillSpec44G`: the refill branch of the challenge stage (the first block of the helper on c̃ does not supply the
   39 draws), as an intermediate statement: StageTail44G for every challenge of `tapeN (hOf Hm) P n c̃`, and no halt
   when no n supplies the challenge. It is proved from the bytes in L20b/Spec.lean (`refillSpec44G_of`).

   stageTail_n44G, stage_div44G: the stage for every n / its divergence.
   dfq44g3_verify_n, verify3_div44G: the frame on the n-block tape / no halt when no n gives a verdict.
   dfq44g3_verify_verdict_gen, dfq44g3_verify_iff_gen: FIPS 204 at every budget for a helper whose XOF is FIPS 202.
   dfq44g3_verify_verdict_full, dfq44g3_verify_iff_full: with the helper function of the code (`L16i.hS`). -/
import L20b.Verify
import L5h.Full44
import L16i.Full
import L16i.VerifyM

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Host (Abi3 OKW FAILW SigAt verdict xofOf xofT xofN rm_of_getD take_lt map_toNat_ofNat getD_map_toNat
  getD_append_l getD_append_r getD_take' blockOK_congr signs_of draws_of tapeN tapeN_lt tapeN_len8 tapeN_zero shakeK
  keccakF NoHalt noble_some sgn8_congr blocks absorb key_at verify_lift)
open MLDSA.KS.Host.M (shakeM shakeM_bytes)
open MLDSA.KS.L5e (ZRange44)
open MLDSA.KS.H44 (core_cases44 kHint44_idx kHint44_cnt good_iff44 kPoly44_poly kPoly44 fields44 cmp32 zN44
  sample_first44 XofN44 core_xofN44 core_none44 verify_of_core44 verdict_ne)
open MLDSA.KS.H44 (NoHalt5 nohalt5_of_nohalt div5_of_run5)
open L16i (HelperCallM hS hOf_hS map_toNat_lt)
open L16d.H (hOf)

/-- **The refill branch of the challenge stage of DFQ44G3, as a hypothesis**: when the first block of the helper
    on c̃ (32 bytes) does not supply the 39 draws, the stage from 58848 is `StageTail44G` for every challenge c
    that the sampler draws from the tape of n more blocks of the sponge of P, and, when no n gives a challenge, the
    frame does not halt from 58848 (on the memory that the earlier stages leave). -/
def RefillSpec44G (E : Env3) (key : Key) (Hm : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (fw helper : Nat)
    (dir : Nat → List UInt8) : Prop :=
  ∀ (sg : Nat) (ct : List Nat), (accepted 39 217 ((hOf Hm ct).drop 8)).length ≠ 39 →
    (∀ n c, sampleNoble .l44 (sgnOf (tapeN (hOf Hm) P n ct)) ((tapeN (hOf Hm) P n ct).drop 8) = some c →
      StageTail44G E key Hm fw helper sg dir ct c) ∧
    ((∀ n c, sampleNoble .l44 (sgnOf (tapeN (hOf Hm) P n ct)) ((tapeN (hOf Hm) P n ct).drop 8) ≠ some c) →
      ∀ (y : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
        (∀ a, mem a < 256) → readMem mem 11488 32 = ct → wordAt mem 11456 = 32 →
        0x5da0 ≤ wordAt mem 64 → wordAt mem 64 < 2^32 →
        NoHalt E ⟨58848, 0x2cc0 :: fw :: helper :: sg :: y :: S, mem, rds⟩ buf)

/-- `RefillSpec44G` holds when the first block of the helper always supplies the 39 draws. -/
theorem refillSpec44G_of_first (E : Env3) (key : Key) (Hm : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat)
    (fw helper : Nat) (dir : Nat → List UInt8) (h : ∀ ct, (accepted 39 217 ((hOf Hm ct).drop 8)).length = 39) :
    RefillSpec44G E key Hm P fw helper dir :=
  fun _ ct hno => absurd (h ct) hno

/-- Non-vacuity of `RefillSpec44G`: the helper function that answers 136 zero bytes. -/
theorem refillSpec44G_sat (E : Env3) (key : Key) (P : (Nat → Nat) → Nat → Nat) (fw helper : Nat)
    (dir : Nat → List UInt8) : RefillSpec44G E key (fun _ => List.replicate 136 0) P fw helper dir :=
  refillSpec44G_of_first E key _ P fw helper dir (fun _ => by
    show (accepted 39 217 ((List.replicate 136 0).drop 8)).length = 39
    decide)

/-- The stage for every challenge of the n-block tape. -/
theorem stageTail_n44G (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (key : Key) (Hm : List Nat → List Nat) (E : Env3)
    (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (RS : RefillSpec44G E key Hm P fw helper dir) (sg : Nat) (ct : List Nat) (n : Nat)
    (c : Nat → Nat) (hc : sampleNoble .l44 (sgnOf (tapeN (hOf Hm) P n ct)) ((tapeN (hOf Hm) P n ct).drop 8) = some c) :
    StageTail44G E key Hm fw helper sg dir ct c := by
  by_cases hno : (accepted 39 217 ((hOf Hm ct).drop 8)).length = 39
  · have e1 : sgnOf (tapeN (hOf Hm) P n ct) = sgnOf (hOf Hm ct) :=
      sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [X.helper.len]; omega))
    have e2 : (tapeN (hOf Hm) P n ct).drop 8 = (hOf Hm ct).drop 8 ++ blocks P n (absorb P ct) :=
      List.drop_append_of_le_length (by rw [X.helper.len]; decide)
    rw [e1, e2] at hc
    exact stageTail_first44G KC FS key Hm E xs impl helper fw T callee addr dir X sg ct c
      (sample_first44 _ _ _ (fun v hv => X.helper.bytes ct v (List.mem_of_mem_drop hv)) c hno hc)
  · exact (RS sg ct hno).1 n c hc

/-- When the sampler fails on every n-block tape, the stage from 58848 does not halt. -/
theorem stage_div44G (key : Key) (Hm : List Nat → List Nat) (E : Env3) (helper fw : Nat) (HC : HelperCallM E helper Hm)
    (dir : Nat → List UInt8) (P : (Nat → Nat) → Nat → Nat)
    (RS : RefillSpec44G E key Hm P fw helper dir) (sg y : Nat) (ct : List Nat)
    (hnv : ∀ n c, sampleNoble .l44 (sgnOf (tapeN (hOf Hm) P n ct)) ((tapeN (hOf Hm) P n ct).drop 8) ≠ some c)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hmem : ∀ a, mem a < 256) (hct : readMem mem 11488 32 = ct) (h64 : wordAt mem 11456 = 32)
    (hfa : 0x5da0 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32) :
    NoHalt E ⟨58848, 0x2cc0 :: fw :: helper :: sg :: y :: S, mem, rds⟩ buf := by
  have hno : (accepted 39 217 ((hOf Hm ct).drop 8)).length ≠ 39 := by
    intro hno
    have hx : ∀ v ∈ (hOf Hm ct).drop 8, v < 256 := fun v hv => HC.bytes ct v (List.mem_of_mem_drop hv)
    obtain ⟨rr, hrr⟩ := noble_some ((hOf Hm ct).drop 8) 39 217 (sgnOf (hOf Hm ct)) Ball.zero hno
    have h1 : sampleNoble .l44 (sgnOf (hOf Hm ct)) ((hOf Hm ct).drop 8) = some fun k => Ball.repr (rr.2.1 k) := by
      unfold sampleNoble Ball.runN
      rw [Rec.map_mod _ hx]
      show (Ball.noble 39 217 (sgnOf (hOf Hm ct)) Ball.zero ((hOf Hm ct).drop 8)).map _ = _
      rw [hrr]
      rfl
    apply hnv 0 _
    rw [tapeN_zero]
    exact h1
  exact (RS sg ct hno).2 hnv y S mem rds buf hmem hct h64 hfa hfb

/-- `verify(bytes,bytes32,bytes)` of DFQ44G3 returns the verdict of the base model whose challenge is drawn from
    the answer of the helper on c̃ followed by n blocks of the sponge of P. -/
theorem dfq44g3_verify_n (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (key : Key) (Hm : List Nat → List Nat) (E : Env3)
    (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (RS : RefillSpec44G E key Hm P fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (n : Nat) (b : Bool) (hb : coreNoble .l44 (xofN (hOf Hm) P n) key msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq44g3_verify_gen KC FS key Hm E xs impl helper fw T callee addr dir X (tapeN (hOf Hm) P n)
    (fun I => tapeN_lt _ P n I (X.helper.bytes I)) (fun I => tapeN_len8 _ P n I (X.helper.len I)) po so msg sig A
    hml hm hs
    (fun c hc => stageTail_n44G KC FS key Hm E xs impl helper fw T callee addr dir X P RS (4 + so + 32) _ n c hc) b hb

set_option maxHeartbeats 1600000 in
/-- `verify(bytes,bytes32,bytes)` on a signature of 2,420 bytes whose hints and response pass: when the sampler
    never draws the challenge from the tape `tapeN (hOf Hm) P n c̃`, the frame does not end (Evm5). -/
theorem verify3_div44G (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (key : Key) (Hm : List Nat → List Nat) (E : Env3)
    (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (RS : RefillSpec44G E key Hm P fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hl : sig.length = 2420) (hr : Rows)
    (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr) (hg : goodN .l44 (fields .l44 sig) = true)
    (hnv : ∀ n c, sampleNoble .l44 (sgnOf (tapeN (hOf Hm) P n ((sig.take 32).map UInt8.toNat)))
      ((tapeN (hOf Hm) P n ((sig.take 32).map UInt8.toNat)).drop 8) ≠ some c) :
    NoHalt5 E xs ⟨0, [], fun _ => 0, 0⟩ [] := by
  generalize hH : hOf Hm = H at hnv
  have shakeLen : ∀ I, (H I).length = 136 := fun I => by rw [← hH]; exact X.helper.len I
  have shakeBytes : ∀ I, ∀ v ∈ H I, v < 256 := fun I => by rw [← hH]; exact X.helper.bytes I
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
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
  have D := stage_div44G key Hm E helper fw X.helper dir P RS (4 + so + 32) 0xfdb52ce7 _ hnv
    [0x24ad318, impl] (u2 E M1 (hOf Hm Tm)) 136 (hOf Hm Tm) hM2 hct2
    (by rw [keepw _ (by omega) (by omega)]; exact hl32) (by rw [e64]; decide) (by rw [e64]; decide)
  exact div5_of_run5 (run5_trans (run5_of_run E xs (run_trans r1 r2)) r3) (nohalt5_of_nohalt E xs _ _ D)

/-! FIPS 204 at every budget. -/

/-- **A verdict of FIPS 204 is the word that `verify(bytes,bytes32,bytes)` of DFQ44G3 returns**, for a helper
    function whose XOF (read through `hOf`) is FIPS 202 at every budget. -/
theorem dfq44g3_verify_verdict_gen (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (Hm : List Nat → List Nat)
    (hx : ∀ a n, XofN44 (fips a (n + 1)) (hOf Hm) keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir)
    (RS : RefillSpec44G E key Hm keccakF fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l44 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l44 a c pk msg sig [] key b hk hpk hb
  exact dfq44g3_verify_n KC FS key Hm E xs impl helper fw T callee addr dir X keccakF RS po so msg sig A hml hm hs n b
    (by rw [← core_xofN44 (fips A0 (n + 1)) (hOf Hm) keccakF n (hx A0 n)]
        exact MLDSA.KS.H44.verify_core44 _ pk msg sig [] key hk' b hv)

/-- **`verify(bytes,bytes32,bytes)` of DFQ44G3 returns the success word if and only if FIPS 204 accepts**, for a
    helper function whose XOF is FIPS 202 at every budget. -/
theorem dfq44g3_verify_iff_gen (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (Hm : List Nat → List Nat)
    (hx : ∀ a n, XofN44 (fips a (n + 1)) (hOf Hm) keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir)
    (RS : RefillSpec44G E key Hm keccakF fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true := by
  constructor
  · intro hok
    have hHb : ∀ I, ∀ v ∈ hOf Hm I, v < 256 := X.helper.bytes
    have hHl : ∀ I, (hOf Hm I).length = 136 := X.helper.len
    obtain ⟨a, c0, hk⟩ := hkey
    by_cases hex : ∃ n b, coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig [] = some b
    · obtain ⟨n, b, hb⟩ := hex
      have Rb := ends5_of E xs _ (dfq44g3_verify_n KC FS key Hm E xs impl helper fw T callee addr dir X keccakF RS
        po so msg sig A hml hm hs n b hb)
      have e := ends5_unique E xs _ _ hok Rb trivial trivial
      have hbt : b = true := by
        cases b with
        | true => rfl
        | false => exact absurd (Res.ret.inj e) verdict_ne
      subst hbt
      have hk' := key_at .l44 a c0 pk key hk a (n + 1) (Nat.le_refl _)
      have hc := hb
      rw [← core_xofN44 (fips a (n + 1)) (hOf Hm) keccakF n (hx a n)] at hc
      have hv := verify_of_core44 _ pk msg sig [] key hk' hpk (Nat.zero_le _) true hc
      refine ⟨a, n + 1, ?_⟩
      rw [← fips_standard]
      exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv
    · exfalso
      have hnone : ∀ n, coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig [] = none := by
        intro n
        cases h : coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig [] with
        | none => rfl
        | some b => exact absurd ⟨n, b, h⟩ hex
      obtain ⟨hl, hr, hn, hg, -⟩ := core_none44 _ key msg sig [] (hnone 0)
      have hnv : ∀ n c, sampleNoble .l44 (sgnOf (tapeN (hOf Hm) keccakF n ((sig.take 32).map UInt8.toNat)))
          ((tapeN (hOf Hm) keccakF n ((sig.take 32).map UInt8.toNat)).drop 8) ≠ some c := by
        intro n c hc
        obtain ⟨-, -, -, -, hs0⟩ := core_none44 _ key msg sig [] (hnone n)
        have hc' : sampleNoble .l44 (signs ((xofN (hOf Hm) keccakF n).ball (sig.take 32)))
            (draws ((xofN (hOf Hm) keccakF n).ball (sig.take 32))) = some c := by
          show sampleNoble .l44 (signs ((tapeN (hOf Hm) keccakF n ((sig.take 32).map UInt8.toNat)).map UInt8.ofNat))
            (draws ((tapeN (hOf Hm) keccakF n ((sig.take 32).map UInt8.toNat)).map UInt8.ofNat)) = some c
          rw [signs_of _ (tapeN_lt _ keccakF n _ (hHb _)) (tapeN_len8 _ keccakF n _ (hHl _)),
            draws_of _ (tapeN_lt _ keccakF n _ (hHb _))]
          exact hc
        rw [hs0] at hc'
        cases hc'
      have D := verify3_div44G KC FS key Hm E xs impl helper fw T callee addr dir X keccakF RS po so msg sig A hml hm
        hs hl hr hn hg hnv
      obtain ⟨m', b', hR⟩ := hok
      exact D 0 (.ret (verdict true)) m' b' trivial hR
  · intro hb
    exact ends5_of E xs _ (dfq44g3_verify_verdict_gen KC FS Hm hx pk key hkey hpk E xs impl helper fw T callee addr
      dir X RS po so msg sig A hml hm hs true hb)

/-! The helper function of the code: `hS` (L16i), `hOf hS = shakeM`. -/

/-- **A verdict of FIPS 204 is the word that `verify(bytes,bytes32,bytes)` of DFQ44G3 returns** (any budget of the
    challenge stream, no hypothesis on SampleInBall), with the helper function of the code. -/
theorem dfq44g3_verify_verdict_full (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key L16i.hS impl helper fw T KC callee addr dir)
    (RS : RefillSpec44G E key L16i.hS keccakF fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l44 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq44g3_verify_verdict_gen KC FS L16i.hS L16i.xofN44_hS pk key hkey hpk E xs impl helper fw T callee addr dir X RS po so msg
    sig A hml hm hs b hb

/-- **`verify(bytes,bytes32,bytes)` of DFQ44G3 returns the success word if and only if FIPS 204 ML-DSA-44.Verify
    accepts** (any budget, no hypothesis on SampleInBall), given the forward kernel (`L19e.FwdSpec44G`), the host
    environment (`HostEnv44G3S`, helper function of the code) and the refill branch (`RefillSpec44G`). -/
theorem dfq44g3_verify_iff_full (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key L16i.hS impl helper fw T KC callee addr dir)
    (RS : RefillSpec44G E key L16i.hS keccakF fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true :=
  dfq44g3_verify_iff_gen KC FS L16i.hS L16i.xofN44_hS pk key hkey hpk E xs impl helper fw T callee addr dir X RS po so msg sig A
    hml hm hs

end L20b
