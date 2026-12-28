/- SPDX-License-Identifier: MIT
   L16j: **the refill branch of the challenge stage of DFS44G3 / DFS44G3C on the bytes**, from the challenge stage
   (48910) through `_refillBallM` to the tail in the 2048-byte raw mode.

   L16i's `RefillSpec` asks, for every n, that the frame return the verdict b of the base model on the n-block tape
   whenever that model has one. When the signature's z is out of range the model's verdict is `false` for every n
   (`goodN` is checked before SampleInBall), but the contract runs the refill before the tail checks z: if the
   SHAKE256 stream of c̃ never supplied the 39 draws, the contract would loop while `RefillSpec` asks for a return.
   Discharging `RefillSpec` as stated thus needs a fact about Keccak (every c̃ eventually supplies the draws) that
   is not provable here. `RefillSpecT` is the form the code satisfies: the return is asked for the n whose tape
   supplies the challenge (`∃ c, sampleNoble … = some c`), and the divergence when no n does. It suffices for the
   headlines: an accepting verdict has a challenge (`core_true_sample`).

   * `refillSpecT_of`: `RefillSpecT` from the code of the host (L16d `HCode`), the helper on marked inputs
     (`HelperCallM`), its raw permutation (`PermEnv` with Keccak-f[1600], L16i `permEnvS/C`), the tail's code
     (L16g `TCode`, L16b `Code44`, s_inv) and `TailEnvM` (the key contract and tr; L16h's `TailEnv` without its
     helper clause).
   * `dfs44g3_verify_iffT`: the success word ⇔ FIPS 204 (any budget) under `HostEnvM` and `RefillSpecT`.
   * `dfs44g3_correct_fullR` / `dfs44g3c_correct_fullR`: L16i's `dfs44g3(c)_correct_full` with the refill branch
     proved (no `RefillSpec`); the first-block tail stays L16h's `TailSpec` in `HostEnvRM`. -/
import L16j.StageR
import L16j.Div
import L16j.TailSpecR
import L16i.Headline
import L16g.CodeRt

set_option autoImplicit false
set_option linter.deprecated false

namespace L16j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict xofOf xofT xofN tapeN blocks absorb keccakF signs_of draws_of tapeN_lt
  tapeN_len8 key_at verify_lift PermEnv NoHalt div_of_run poly_frame PolyAt)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (kHint44 kHint44_idx kHint44_cnt core_cases44 verdict_ne XofN44 core_xofN44 core_none44
  verify_of_core44 NoHalt5 div5_of_run5 nohalt5_of_nohalt)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (HCode HintCall MARK hOf TailSpec ctIn muIn mmu dd dh cdc hostMem host_length host_hints sm1)
open L16i (HelperCallM HostEnvM NoRefill HostEnvRM CallModelM CallModelR)

/-! The tape of the base model. -/

theorem ball_xofN (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat) (sig : Bytes) :
    (xofN H P n).ball (sig.take 32) = (tapeN H P n ((sig.take 32).map UInt8.toNat)).map UInt8.ofNat := rfl

/-- The signs and the draws of the n-block tape: the signs of the first block, then its 128 candidates and n
    blocks of the sponge on c̃. -/
theorem tape_parts (H : List Nat → List Nat) (ct : List Nat) (hb : ∀ v ∈ H ct, v < 256) (hl : (H ct).length = 136)
    (n : Nat) :
    signs ((tapeN H keccakF n ct).map UInt8.ofNat) = sgnOf (H ct) ∧
      draws ((tapeN H keccakF n ct).map UInt8.ofNat) = (H ct).drop 8 ++ blocks keccakF n (absorb keccakF ct) := by
  have hT := tapeN_lt H keccakF n ct hb
  rw [signs_of _ hT (tapeN_len8 H keccakF n ct hl), draws_of _ hT]
  exact ⟨Host.sgn8_congr _ _ (fun a ha => Host.getD_append_l _ _ _ _ (by rw [hl]; omega)),
    List.drop_append_of_le_length (by rw [hl]; decide)⟩

/-- An accepting verdict of the base model has a challenge. -/
theorem core_true_sample (X : Xof) (key : Key) (msg sig : Bytes)
    (h : coreNoble .l44 X key msg sig [] = some true) :
    ∃ c, sampleNoble .l44 (signs (X.ball (sig.take 32))) (draws (X.ball (sig.take 32))) = some c := by
  rcases core_cases44 _ key msg sig [] true h with ⟨-, e⟩ | ⟨-, -, e⟩ | ⟨-, -, -, e⟩ | ⟨-, hr, c, -, -, hc, -⟩
  · cases e
  · cases e
  · cases e
  · exact ⟨c, hc⟩

/-- A base model without a verdict has no challenge. -/
theorem core_some_of_sample (X : Xof) (key : Key) (msg sig : Bytes) (c : Nat → Nat)
    (hc : sampleNoble .l44 (signs (X.ball (sig.take 32))) (draws (X.ball (sig.take 32))) = some c) :
    ∃ b, coreNoble .l44 X key msg sig [] = some b := by
  cases h : coreNoble .l44 X key msg sig [] with
  | some b => exact ⟨b, rfl⟩
  | none =>
    obtain ⟨-, -, -, -, h5⟩ := core_none44 _ key msg sig [] h
    rw [h5] at hc
    cases hc

/-! The host memory at the challenge stage. -/

theorem hm_fp (E : Env3) (kof : Nat) (Hm : List Nat → List Nat) (sg : Nat) (B : List Nat) :
    wordAt (hostMem E kof Hm sg B) 64 = 0x5da0 := by
  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  simp only [hostMem, mmu, L16d.H.mv0, dd, dh, cdc, L16d.H.e6]
  memr

/-! The refill branch. -/

/-- **The refill branch of the challenge stage, in the form the code satisfies.** As L16i's `RefillSpec`, except
    that the return of the verdict of the n-block base model is asked only when the n-block tape supplies the
    challenge, and the divergence when no n-block tape does. -/
def RefillSpecT (E : Env3) (xs : Nat → Nat) (impl helper fw kof : Nat) (Hm : List Nat → List Nat) (key : Key) :
    Prop :=
  ∀ (po so : Nat) (msg sig : Bytes), Abi3 E po so 2420 → msg.length = 32 →
    (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) → SigAt E.toEnv.cd (4 + so + 32) sig → sig.length = 2420 →
    ∀ (hr : Rows), hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = some hr →
    ∀ (B : List Nat), B.length = 128 → (∀ v ∈ B, v < 256) →
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) →
    ¬ NoRefill Hm sig →
      (∀ (n : Nat) (b : Bool), coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig [] = some b →
        (∃ c, sampleNoble .l44 (signs ((xofN (hOf Hm) keccakF n).ball (sig.take 32)))
          (draws ((xofN (hOf Hm) keccakF n).ball (sig.take 32))) = some c) →
        RunEnd5 E xs
          ⟨48910, [0x2cc0, helper, 4 + so + 32, 0xfdb52ce7, 0x24ad318, impl], hostMem E kof Hm (4 + so + 32) B, 136⟩
          (Hm (muIn E kof (dd E (4 + so + 32) (L16d.H.e6 E fun _ => 0) B))) (.ret (verdict b))) ∧
      ((∀ n, sampleNoble .l44 (signs ((xofN (hOf Hm) keccakF n).ball (sig.take 32)))
          (draws ((xofN (hOf Hm) keccakF n).ball (sig.take 32))) = none) →
        NoHalt5 E xs
          ⟨48910, [0x2cc0, helper, 4 + so + 32, 0xfdb52ce7, 0x24ad318, impl], hostMem E kof Hm (4 + so + 32) B, 136⟩
          (Hm (muIn E kof (dd E (4 + so + 32) (L16d.H.e6 E fun _ => 0) B))))

/-- What the tail needs from the frame besides its code and the helper: the key contract at the root address and
    tr in the root's code at kof (L16h's `TailEnv` without `helperCall`). -/
structure TailEnvM (E : Env3) (kof : Nat) (key : Key) : Prop where
  keyCall : L16h.KeyCall E (E.sload 0) key
  trLen : key.tr.length = 64
  dirTr : ∀ i, i < 64 → E.extcode (E.sload 0) (kof + i) = (key.tr.getD i 0).toNat

/-- L16h's `TailEnv` gives `TailEnvM` (non-vacuity: `TailEnvM` is weaker than L16h's hypothesis). -/
theorem TailEnvM.of_tailEnv {E : Env3} {helper kof : Nat} {Hm : List Nat → List Nat} {key : Key}
    (T : L16h.TailEnv E helper kof Hm key) : TailEnvM E kof key :=
  ⟨T.keyCall, T.trLen, T.dirTr⟩

set_option maxHeartbeats 4000000 in
/-- **`RefillSpecT` from the bytes**: the stage to the refill branch (`stage_refill`), `_refillBallM`
    (`rf_runJ` / `rf_run_divJ`, raw permutation calls answered by `PermEnv`), the tail in the raw mode
    (`tail_refill`). -/
theorem refillSpecT_of (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat)
    (C : HCode E impl helper fw ksz kof) (Hm : List Nat → List Nat) (key : Key) (HM : HelperCallM E helper Hm)
    (PE : PermEnv E helper keccakF) (hhel : helper < 2 ^ 256) (hx : ∀ i, E.extcode (E.sload 0) i < 256)
    (TC : L16g.T.TCode E) (C44 : L16b.Code44 E) (CI : CodeAt E.toEnv.code 39897 L16c.invB)
    (TE : TailEnvM E kof key) : RefillSpecT E xs impl helper fw kof Hm key := by
  intro po so msg sig A hml hm hs hl hr hn B hBl hBb hBw hR
  have hsg : 4 + so + 32 < 2 ^ 64 := by have := A.sob; have := A.size; omega
  -- the host memory
  obtain ⟨eb, -, -, -, -⟩ := L16d.H.e6_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _)
  have h98 := L16d.H.h98_dd E (4 + so + 32) B
  have hmb : ∀ v ∈ Hm (muIn E kof (dd E (4 + so + 32) (L16d.H.e6 E fun _ => 0) B)), v < 256 := by
    rw [L16i.muIn_eq E kof _ h98]; exact HM.bytes _
  have hM0 : ∀ a, hostMem E kof Hm (4 + so + 32) B a < 256 :=
    L16d.H.mmu_bytes E kof (dd E (4 + so + 32) (L16d.H.e6 E fun _ => 0) B) (L16d.H.dd_bytes E _ _ eb B hBb) _ hmb hx
  -- the helper on c̃
  have hctl : ((sig.take 32).map UInt8.toNat).length = 32 := by
    rw [List.length_map, List.length_take]; omega
  have hctIn : ctIn E kof Hm (4 + so + 32) B = wordBytes MARK ++ (sig.take 32).map UInt8.toNat :=
    L16i.ct_eq E kof Hm (4 + so + 32) B sig hs (by omega)
  have hc0 : E.toEnv.call helper (readMem (sm1 (hostMem E kof Hm (4 + so + 32) B)) 0xcc0 64) =
      some (Hm (wordBytes MARK ++ (sig.take 32).map UInt8.toNat)) := by
    show E.toEnv.call helper (ctIn E kof Hm (4 + so + 32) B) = _
    rw [hctIn]; exact HM.call _ (by rw [hctl]; decide)
  have hol := HM.len ((sig.take 32).map UInt8.toNat)
  have hob := HM.bytes ((sig.take 32).map UInt8.toNat)
  -- the stage to the refill branch
  obtain ⟨M, RS, hMb, hMf, hM32⟩ := stage_refill E impl helper fw ksz kof C PE.cdz (4 + so + 32) 0x24ad318 impl []
    _ hM0 136 (Hm (muIn E kof (dd E (4 + so + 32) (L16d.H.e6 E fun _ => 0) B))) _ hc0 hol hob hR
  have hfp : wordAt M 64 = 0x5da0 := by
    rw [Rec.wordAt_congr M (hostMem E kof Hm (4 + so + 32) B) 64 (fun j hj => hMf _ (Or.inl (by omega))
      (Or.inl (by omega)))]
    exact hm_fp E kof Hm (4 + so + 32) B
  have hct32 : readMem M 0xce0 32 = (sig.take 32).map UInt8.toNat := by
    rw [← L16i.cdc_sig E (4 + so + 32) sig hs (by omega), ← L16i.ct_read E kof Hm (4 + so + 32) B]
    exact rm_ext _ _ _ _ _ (fun j hj => by
      rw [hMf _ (Or.inr (by omega)) (Or.inl (by omega))]
      simp only [sm1]
      rw [Rec.mstore_out _ _ _ _ (Or.inr (by omega))])
  have hout : E.toEnv.call helper (wordBytes MARK ++ readMem M 0xce0 32) =
      some (Hm (wordBytes MARK ++ (sig.take 32).map UInt8.toNat)) := by
    rw [hct32]; exact HM.call _ (by rw [hctl]; decide)
  have hT := fun n => tape_parts (hOf Hm) ((sig.take 32).map UInt8.toNat) (HM.bytes _) (HM.len _) n
  constructor
  · intro n b hb ⟨c, hc⟩
    have hc2 := hc
    rw [ball_xofN, (hT n).1, (hT n).2] at hc2
    obtain ⟨M', rds', buf', RR, hb', hP, hfr'⟩ := rf_runJ E impl helper fw ksz kof C keccakF helper PE.perm PE.lanes
      PE.cdz (4 + so + 32) 0xfdb52ce7 0x24ad318 impl 0x5da0 [] M 136 _ hMb hfp (by decide) (by decide) hM32 _ hout
      hol hob n c (by rw [hct32]; exact hc2)
    have dfr : ∀ a, (a < 0x860 ∨ 0x8c0 ≤ a) → doneMem E M' 0x800 helper (4 + so + 32) a = M' a := by
      intro a h
      unfold doneMem
      rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
    have hDb : ∀ a, doneMem E M' 0x800 helper (4 + so + 32) a < 256 := by
      unfold doneMem
      exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hb'))
    have T := tail_refill E xs impl helper kof Hm key TC C44 CI HM TE.keyCall TE.trLen TE.dirTr po so msg sig A hml hm
      hs hl hr hn B hBl hBb hBw (xofN (hOf Hm) keccakF n) (fun _ _ => rfl) b hb c hc
      (doneMem E M' 0x800 helper (4 + so + 32)) hDb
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
      (poly_frame M' _ 0x34c0 _ hP (fun x h1 h2 => dfr x (Or.inr (by omega)))) rds' buf'
    exact run5_end (run5_of_run E xs (run_trans RS RR)) T
  · intro hnone
    apply nohalt5_of_nohalt
    apply div_of_run RS
    apply rf_run_divJ E impl helper fw ksz kof C keccakF helper PE.perm PE.lanes PE.cdz (4 + so + 32) 0xfdb52ce7
      0x24ad318 impl 0x5da0 [] M 136 _ hMb hfp (by decide) (by decide) hM32 _ hout hol hob
    intro k c hc
    have h := hnone k
    rw [ball_xofN, (hT k).1, (hT k).2] at h
    rw [hct32, h] at hc
    cases hc

end L16j
