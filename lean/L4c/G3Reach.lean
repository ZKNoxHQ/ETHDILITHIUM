/- SPDX-License-Identifier: MIT
   L4c: a run of `verify(bytes,bytes32,bytes)` of DFQ65G3 that ends has drawn its challenge from finitely
   many blocks of the refill (the port of L1c/Reach.lean).

   verify3_divG3: the frame from its first instruction to the challenge stage (the first part of
   `verify3_genG3`), followed by `stage_divG3`.
   dfq65g3_verify_sound_ends: an accepting run reads a signature whose challenge the sampler draws from
   n + 1 blocks of the tape for some n, and at that n the base model with the XOF `xofN H P n` accepts. -/
import L4c.G3Loop
import L1c.Reach

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef PolyOf selector)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm

/-- `verify(bytes,bytes32,bytes)` of DFQ65G3 on a signature of 3,309 bytes whose hints and response pass:
    when the sampler never draws the challenge from the tape `tapeN H P n c̃`, the frame does not end. -/
theorem verify3_divG3 (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hl : sig.length = 3309) (hr : Rows)
    (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hr) (hg : goodN .l65 (fields .l65 sig) = true)
    (hnv : ∀ n c, sampleNoble .l65 (sgnOf (tapeN H P n ((sig.take 48).map UInt8.toNat)))
      ((tapeN H P n ((sig.take 48).map UInt8.toNat)).drop 8) ≠ some c) :
    NoHalt E ⟨0, [], fun _ => 0, 0⟩ [] := by
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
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
  have e64 : wordAt (u2G3 E M1 (H Tm)) 64 = 0x5610 := by
    rw [← hfp1]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
  have D := stage_divG3 key H E impl helper callee addr dir X P Y (4 + so + 32) _ hnv 0xfdb52ce7 [0x24ad318, impl]
    (u2G3 E M1 (H Tm)) 136 (H Tm) hM2 hct2 (by rw [keepw _ (by omega) (by omega)]; exact hl48) (by rw [e64]; decide)
    (by rw [e64]; decide)
  exact div_of_run (run_trans (run_trans r1 r2) r3) D

/-- **An accepting run of `verify(bytes,bytes32,bytes)` of DFQ65G3 has read finitely many blocks of the
    refill.** On the message and signature read in the calldata, the sampler of the base model draws the
    challenge from the n + 1 blocks of the tape `tapeN H P n c̃` for some n, and the base model with the XOF
    `xofN H P n` of the run at tape length n accepts. -/
theorem dfq65g3_verify_sound_ends (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      (∀ n, coreNoble .l65 (xofN H P n) key (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false) ∧
      ∃ n c, sampleNoble .l65 (sgnOf (tapeN H P n (((cdBytes E (4 + so + 32) 3309).take 48).map UInt8.toNat)))
          ((tapeN H P n (((cdBytes E (4 + so + 32) 3309).take 48).map UInt8.toNat)).drop 8) = some c ∧
        coreNoble .l65 (xofN H P n) key (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] = some true := by
  obtain ⟨po, so, A, hne⟩ := dfq65g3_verify_sound_n key H E impl helper callee addr dir X P Y hraw hsel h4 hsz hok
  refine ⟨po, so, A, hne, ?_⟩
  generalize hsig : cdBytes E (4 + so + 32) 3309 = sig at hne ⊢
  have hl : sig.length = 3309 := by rw [← hsig, cdBytes_length]
  cases hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) with
  | none => exact absurd (core_hint_none _ key _ sig [] hl hn) (hne 0)
  | some hr =>
    cases hg : goodN .l65 (fields .l65 sig) with
    | false => exact absurd (core_good_false _ key _ sig [] hl hr hn hg) (hne 0)
    | true =>
      by_cases hex : ∃ n c, sampleNoble .l65 (sgnOf (tapeN H P n ((sig.take 48).map UInt8.toNat)))
          ((tapeN H P n ((sig.take 48).map UInt8.toNat)).drop 8) = some c
      · obtain ⟨n, c, hc⟩ := hex
        obtain ⟨b, hb⟩ := core_some H P n X.shakeBytes X.shakeLen key (cdBytes E 36 32) sig [] hl hr hn hg c hc
        refine ⟨n, c, hc, ?_⟩
        cases b with
        | false => exact absurd hb (hne n)
        | true => exact hb
      · exfalso
        have D := verify3_divG3 key H E impl helper callee addr dir X P Y po so (cdBytes E 36 32) sig
          (by rw [hl]; exact A) (cdBytes_length _ _ _)
          (fun i hi => cdBytes_at E 36 32 i (by rw [cdBytes_length]; exact hi)) (by rw [← hsig]; exact cdBytes_at _ _ _)
          hl hr hn hg (fun n c hc => hex ⟨n, c, hc⟩)
        obtain ⟨m', b', hR⟩ := hok
        exact D 0 (.ret (wordBytes OKW)) m' b' trivial hR

end MLDSA.KS.Host
