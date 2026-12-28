/- SPDX-License-Identifier: MIT
   L16m: **the challenge stage of DFS44G3 / DFS44G3C for any transcript**, from 48910 (first-block branch and
   refill branch) to the reply, over any host memory `HMem` (L16m/TailG.lean) and any stack bottom.

   * `ct_hmem`: the input of the helper call on c̃ in an `HMem` memory.
   * `stage_gen`: every verdict of the n-block base model with context `ctx` whose tape supplies the challenge is
     returned as the word `vword okw failw b`; no halt when no n-block tape supplies it. It is the generic form of
     L16d `stage_run` + L16h `TailSpec` (first block) and L16j `refillSpecT_of` (refill), proved from the same
     pieces with a generic stack bottom (L16m/HPaths4.lean, L16m/HPathsR4.lean). -/
import L16m.DivG
import L16m.TailRG
import L16m.Stage4
import L16j.Spec

set_option autoImplicit false
set_option linter.deprecated false

namespace L16m
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (SigAt xofOf xofN tapeN blocks absorb keccakF PermEnv NoHalt div_of_run poly_frame PolyAt)
open MLDSA.KS.Dec (accepted)
open MLDSA.KS.H44 (kHint44 NoHalt5 nohalt5_of_nohalt)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (HCode MARK hOf sm1)
open L16i (HelperCallM)
open L16j (doneMem ball_xofN tape_parts)

/-- c̃ in an `HMem` memory: the first 32 bytes of the signature. -/
theorem ct_hmem (E : Env3) (sg : Nat) (B : List Nat) (okw failw : Nat) (mu : List Nat) (M0 : Nat → Nat)
    (HM0 : HMem E sg B okw failw mu M0) (sig : Bytes) (hs : SigAt E.toEnv.cd sg sig) (hl : 32 ≤ sig.length) :
    readMem M0 0xce0 32 = (sig.take 32).map UInt8.toNat := by
  rw [← L16i.cdc_sig E sg sig hs hl]
  apply MLDSA.KS.Host.rm_of_getD _ _ _ _ (by simp)
  intro i hi
  rw [HM0.ct i hi, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
  rfl

/-- The input of the helper call on c̃ in an `HMem` memory: the marker word and c̃. -/
theorem ctin_hmem (E : Env3) (sg : Nat) (B : List Nat) (okw failw : Nat) (mu : List Nat) (M0 : Nat → Nat)
    (HM0 : HMem E sg B okw failw mu M0) (sig : Bytes) (hs : SigAt E.toEnv.cd sg sig) (hl : 32 ≤ sig.length) :
    readMem (sm1 M0) 0xcc0 64 = wordBytes MARK ++ (sig.take 32).map UInt8.toNat := by
  rw [show (64 : Nat) = 32 + 32 from rfl, L16i.rm_mark, ← ct_hmem E sg B okw failw mu M0 HM0 sig hs hl]
  congr 1

set_option maxHeartbeats 4000000 in
/-- **The challenge stage for any transcript.** From 48910 over an `HMem` memory (µ of the base model with
    context `ctx`, any reply words `okw`/`failw`) whose free pointer `fp` is past the stage's scratch, with any
    stack bottom `S`: (1) every verdict b of the n-block base model whose tape supplies the challenge is returned
    as `vword okw failw b`; (2) when no n-block tape supplies the challenge, no halted state is reached. -/
theorem stage_gen (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat)
    (C : HCode E impl helper fw ksz kof) (Hm : List Nat → List Nat) (key : Key) (HM : HelperCallM E helper Hm)
    (PE : PermEnv E helper keccakF) (hhel : helper < 2 ^ 256)
    (TC : L16g.T.TCode E) (C44 : L16b.Code44 E) (CI : CodeAt E.toEnv.code 39897 L16c.invB)
    (KC : L16h.KeyCall E (E.sload 0) key)
    (sg : Nat) (hsg : sg < 2 ^ 64) (msg sig ctx : Bytes) (hs : SigAt E.toEnv.cd sg sig)
    (hl : sig.length = 2420) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some hr)
    (B : List Nat) (hBl : B.length = 128) (hBb : ∀ v ∈ B, v < 256)
    (hBw : ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k)
    (okw failw : Nat) (hok : okw < 2 ^ 256) (hfw : failw < 2 ^ 256)
    (M0 : Nat → Nat) (HM0 : HMem E sg B okw failw (muOf Hm key ctx msg) M0)
    (fp : Nat) (hfp : wordAt M0 64 = fp) (hf1 : 0x3cc0 ≤ fp) (hf2 : fp < 2 ^ 32)
    (S : List Nat) (rds : Nat) (buf : List Nat) :
    (∀ (n : Nat) (b : Bool), coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig ctx = some b →
        (∃ c, sampleNoble .l44 (signs ((xofN (hOf Hm) keccakF n).ball (sig.take 32)))
          (draws ((xofN (hOf Hm) keccakF n).ball (sig.take 32))) = some c) →
        RunEnd5 E xs ⟨48910, 0x2cc0 :: helper :: sg :: S, M0, rds⟩ buf (.ret (vword okw failw b))) ∧
      ((∀ n, sampleNoble .l44 (signs ((xofN (hOf Hm) keccakF n).ball (sig.take 32)))
          (draws ((xofN (hOf Hm) keccakF n).ball (sig.take 32))) = none) →
        NoHalt5 E xs ⟨48910, 0x2cc0 :: helper :: sg :: S, M0, rds⟩ buf) := by
  have hHb : ∀ I, ∀ v ∈ hOf Hm I, v < 256 := fun I => HM.bytes _
  have hHl : ∀ I, (hOf Hm I).length = 136 := fun I => HM.len _
  have hctl : ((sig.take 32).map UInt8.toNat).length = 32 := by
    rw [List.length_map, List.length_take]; omega
  have hc0 : E.toEnv.call helper (readMem (sm1 M0) 0xcc0 64) = some (ctOut Hm sig) := by
    rw [ctin_hmem E sg B okw failw _ M0 HM0 sig hs (by omega)]; exact HM.call _ (by rw [hctl]; decide)
  have hol := HM.len ((sig.take 32).map UInt8.toNat)
  have hob := HM.bytes ((sig.take 32).map UInt8.toNat)
  have hT := fun n => tape_parts (hOf Hm) ((sig.take 32).map UInt8.toNat) (HM.bytes _) (HM.len _) n
  by_cases hR : (accepted 39 217 ((ctOut Hm sig).drop 8)).length = 39
  · -- the first block supplies the challenge
    obtain ⟨M, hAt, RS⟩ := L16d.H.stage_runG E impl helper fw ksz kof C sg S M0 HM0.bytes rds buf _ hc0 hol hob hR
    constructor
    · intro n b hb _
      have hb1 : coreNoble .l44 (xofOf (hOf Hm)) key msg sig ctx = some b := by
        rw [← L16i.core_first (hOf Hm) hHb hHl key msg sig ctx n hR]; exact hb
      exact run5_end (run5_of_run E xs RS)
        (tail_gen E xs helper Hm key TC C44 CI HM KC sg hsg msg sig ctx hs hl hr hn B hBl hBb hBw okw failw hok hfw
          M0 HM0 b hb1 M hAt S)
    · intro hnone
      exfalso
      obtain ⟨c, h1, -⟩ := L16i.sample_tape_first (hOf Hm) ((sig.take 32).map UInt8.toNat) (hHb _) (hHl _) 0 hR
      have h := hnone 0
      rw [ball_xofN] at h
      rw [h] at h1
      cases h1
  · -- the refill branch
    obtain ⟨M, RS, hMb, hMf, hM32⟩ := L16j.stage_refillG E impl helper fw ksz kof C PE.cdz sg S M0 HM0.bytes rds buf
      _ hc0 hol hob hR
    have hfpM : wordAt M 64 = fp := by
      rw [Rec.wordAt_congr M M0 64 (fun j hj => hMf _ (Or.inl (by omega)) (Or.inl (by omega)))]
      exact hfp
    have hct32 : readMem M 0xce0 32 = (sig.take 32).map UInt8.toNat := by
      rw [← ct_hmem E sg B okw failw _ M0 HM0 sig hs (by omega)]
      exact rm_ext _ _ _ _ _ (fun j hj => hMf _ (Or.inr (by omega)) (Or.inl (by omega)))
    have hout : E.toEnv.call helper (wordBytes MARK ++ readMem M 0xce0 32) = some (ctOut Hm sig) := by
      rw [hct32]; exact HM.call _ (by rw [hctl]; decide)
    constructor
    · intro n b hb ⟨c, hc⟩
      have hc2 := hc
      rw [ball_xofN, (hT n).1, (hT n).2] at hc2
      obtain ⟨M', rds', buf', RR, hb', hP, hfr'⟩ := rf_runG E impl helper fw ksz kof C keccakF helper PE.perm
        PE.lanes PE.cdz sg fp S M 136 _ hMb hfpM hf1 hf2 hM32 _ hout hol hob n c (by rw [hct32]; exact hc2)
      have dfr : ∀ a, (a < 0x860 ∨ 0x8c0 ≤ a) → doneMem E M' 0x800 helper sg a = M' a := by
        intro a h
        unfold doneMem
        rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
      have hDb : ∀ a, doneMem E M' 0x800 helper sg a < 256 := by
        unfold doneMem
        exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hb'))
      have T := tail_refillG E xs helper Hm key TC C44 CI HM KC sg hsg msg sig ctx hs hl hr hn B hBl hBb hBw okw
        failw hok hfw M0 HM0 (xofN (hOf Hm) keccakF n) (fun _ _ => rfl) b hb c hc
        (doneMem E M' 0x800 helper sg) hDb
        (fun a h1 h2 h3 h4 => by
          rw [dfr a h3, hfr' a h1 (Or.inl h2) (Or.inl (by omega)), hMf a h4 (Or.inl h2)])
        (by
          unfold doneMem
          rw [L16d.H.wa_out _ _ _ _ (Or.inl (by decide)), L16d.H.wa_out _ _ _ _ (Or.inl (by decide)),
            Rec.wordAt_mstore _ _ _ (by decide)])
        (by
          unfold doneMem
          rw [L16d.H.wa_out _ _ _ _ (Or.inl (by decide)), Rec.wordAt_mstore _ _ _ hhel])
        (by
          unfold doneMem
          exact Rec.wordAt_mstore _ _ _ (Rec.wordAt_lt _ _ (fun x => UInt8.toNat_lt _)))
        (poly_frame M' _ 0x34c0 _ hP (fun x h1 h2 => dfr x (Or.inr (by omega)))) S rds' buf'
      exact run5_end (run5_of_run E xs (run_trans RS RR)) T
    · intro hnone
      apply nohalt5_of_nohalt
      apply div_of_run RS
      apply rf_run_divG E impl helper fw ksz kof C keccakF helper PE.perm PE.lanes PE.cdz sg fp S M 136 _ hMb hfpM
        hf1 hf2 hM32 _ hout hol hob
      intro k c hc
      have h := hnone k
      rw [ball_xofN, (hT k).1, (hT k).2] at h
      rw [hct32, h] at hc
      cases hc

end L16m
