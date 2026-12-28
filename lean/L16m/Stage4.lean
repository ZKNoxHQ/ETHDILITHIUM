/- SPDX-License-Identifier: MIT
   L16m: the challenge stage of DFS44G3 / DFS44G3C with any stack below the registers `helper`, `sg` of
   `_verifyTranscript` (L16d's `stage_run` and L16j's `stage_refill` on the pieces of L16m/HPaths4.lean): verify3
   leaves `0xfdb52ce7 :: sel :: impl` there, verify4 `sel :: impl`. The proofs are L16d's and L16j's. -/
import L16m.HPaths4
import L16j.StageR

set_option autoImplicit false

namespace L16d.H
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Rec (LoopAtE3 tstE3 upd flg nxt LInv lst)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.R44 (B1 B2 b1_ok b2_ok BOKc batch1_44 batch2_44)
open L16d.Loop (clampM clampM_hi loopR_of filter_headR)

set_option maxHeartbeats 4000000 in
/-- **The challenge stage** from the call of the helper on c̃ to the jump into the tail, when the first block
    of 136 bytes supplies the 39 draws. -/
theorem stage_runG (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof) (sg : Nat)
    (S : List Nat) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (rds : Nat) (buf : List Nat) (out : List Nat)
    (hc : E.toEnv.call helper (readMem (sm1 M0) 0xcc0 64) = some out) (hl : out.length = 136)
    (hb : ∀ v ∈ out, v < 256) (hno : (accepted 39 217 (out.drop 8)).length = 39) :
    ∃ M, AtTail E helper sg M0 out M ∧
      Run E ⟨48910, 0x2cc0 :: helper :: sg :: S, M0, rds⟩ buf
        ⟨19049, S, M, 136⟩ out := by
  have r0 := qSt0 E impl helper fw ksz kof C helper sg S M0 rds buf out hc (by rw [hl]; decide)
  rw [e738, e740, e7c0, hl] at r0
  have hb2 := sm2_bytes E M0 hM0 out hb
  -- the first filter
  have hA : (accepted 39 217 (lst (fun t => sm2 E M0 out (0x3400 + t)) 0 128)).length = 39 := by
    rw [sm2_stream E M0 out hl]; exact hno
  obtain ⟨r1, w1, mem1, I1, low1, -, hz1, R1⟩ := filter_headR E B1 49692 49889 (49692 + 78) (49692 + 174) 217 24 b1_ok
    (loopR_of E B1 49692 49889 b1_ok.lt (by decide) (by decide) (loop1S C)) 0 (sm2 E M0 out) (fun a _ => hb2 a)
    0x3400 128 39 (by omega) (by decide) (by decide) hA 49144 (C.jd 49144 (by decide))
    (K3 :: 24 :: 0xc0b7 :: wordAt (sm2 E M0 out) 0x33f8 :: K8 :: K3 :: wand (if 136 = 136 then 1 else 0) 1 :: 0x2cc0 ::
      128 :: helper :: sg :: S) 136 out
    (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) trivial
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1_44 _ _ _ _ _ _ hA I1 hz1
  have r2 := qStA E impl helper fw ksz kof C (0x3400 + r1) w1 (wordAt (sm2 E M0 out) 0x33f8)
    (wand (if 136 = 136 then 1 else 0) 1) helper sg S mem1 136 out
  rw [e800, e820, Rec.wadd_small _ _ (by omega)] at r2
  have R := run_trans r0 (run_trans R1 r2)
  have m1b : ∀ a, mem1 a < 256 := fun a => by rw [← clampM_hi 0 mem1 a (Nat.zero_le _)]; exact I1.bytes a
  generalize hsw : wordAt (sm2 E M0 out) 0x33f8 = sw at R
  -- the second filter
  have hM3 : ∀ a, mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw) a < 256 :=
    Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ m1b)
  have eq2 : lst (fun t => mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw) (0x3400 + r1 + 24 + t)) 0 (104 - r1) =
      lst (fun t => clampM 0 mem1 (0x3400 + r1 + 24 + t)) 0 (104 - r1) := by
    apply lst_eq
    intro t ht
    rw [Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega)),
      clampM_hi 0 mem1 _ (Nat.zero_le _)]
  have hA2' := hl2
  rw [← eq2] at hA2'
  obtain ⟨r2, w2, mem2, I2, low2, -, hz2, R2⟩ := filter_headR E B2 49899 49889 (49899 + 78) (49899 + 174) 241 15 b2_ok
    (loopR_of E B2 49899 49889 b2_ok.lt (by decide) (by decide) (loop2S C)) 0
    (mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw)) (fun a _ => hM3 a)
    (0x3400 + r1 + 24) (104 - r1) 15 (by omega) (Nat.le_refl _) (by omega) hA2' 49335 (C.jd 49335 (by decide))
    (sw :: K8 :: K3 :: wand (if 136 = 136 then 1 else 0) 1 :: 0x2cc0 :: 128 :: helper :: sg :: S)
    136 out (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) trivial
  obtain ⟨hr2, hb2', hA2b⟩ := batch2_44 _ _ _ _ _ _ _ hA2' I2 hz2
  have r3 := qStB E impl helper fw ksz kof C (0x3400 + r1 + 24 + r2) w2 sw (wand (if 136 = 136 then 1 else 0) 1) helper sg
    S mem2 136 out (by decide) (by rw [e7b1, if_neg (by omega)])
  rw [e840, e860] at r3
  have RR := run_trans R (run_trans R2 r3)
  have m2b : ∀ a, mem2 a < 256 := fun a => by rw [← clampM_hi 0 mem2 a (Nat.zero_le _)]; exact I2.bytes a
  -- frames of the filters
  have f1 : ∀ a, (a < 0x3400 ∨ 0x3480 ≤ a) → mem1 a = sm2 E M0 out a := by
    intro a ha
    rcases ha with ha | ha
    · exact low1 a ha
    · have := I1.far a (by omega)
      rwa [clampM_hi 0 _ a (Nat.zero_le _), clampM_hi 0 _ a (Nat.zero_le _)] at this
  have f2 : ∀ a, (a < 0x3400 + r1 + 24 ∨ 0x34c0 ≤ a) →
      mem2 a = mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw) a := by
    intro a ha
    rcases ha with ha | ha
    · exact low2 a ha
    · have := I2.far a (by omega)
      rwa [clampM_hi 0 _ a (Nat.zero_le _), clampM_hi 0 _ a (Nat.zero_le _)] at this
  have esw : ∀ k, k < 32 → bS k sw = out.getD k 0 := fun k hk => by
    rw [← hsw]; exact sm2_sw E M0 hM0 out hb hl k hk
  have es1 : sgnW1 sw = sgn1 out := by
    simp only [sgnW1, sgn1]; rw [esw 0 (by decide), esw 1 (by decide), esw 2 (by decide)]
  have es2 : sgnW2 sw = sgn2 out := by
    simp only [sgnW2, sgn2]; rw [esw 3 (by decide), esw 4 (by decide)]
  have hacc : accepted 39 217 (lst (fun t => clampM 0 (sm2 E M0 out) (0x3400 + t)) 0 128) = accepted 39 217 (out.drop 8) := by
    rw [← sm2_stream E M0 out hl]
    congr 1
  refine ⟨_, ?_, RR⟩
  refine ⟨?_, ?_, ?_, ?_, ?_, ⟨w1, w2, I1.wlt, I2.wlt, hb1, hb2', ?_, ?_, ?_, ?_, ?_, ?_⟩⟩
  · repeat (first | exact m2b | apply Rec.mstore_lt)
  · intro a h1 h2 h3
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
      Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), f2 a (by omega),
      Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), f1 a (by omega)]
    simp only [sm2, sm1]
    rw [Evm2.writeMem_out _ _ _ _ (by simp; omega), Rec.mstore_out _ _ _ _ (by omega),
      Evm2.writeMem_out _ _ _ _ (by rw [List.length_take, hl]; omega), Rec.mstore_out _ _ _ _ (by omega)]
  · rw [wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ (by decide)
  · rw [wa_out _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ C.helperLt
  · exact Rec.wordAt_mstore _ _ _ (Rec.wordAt_lt _ _ (fun x => UInt8.toNat_lt _))
  · intro i hi
    rw [← sm2_stream E M0 out hl]
    exact hA1 i hi
  · intro i hi
    rw [← sm2_stream E M0 out hl, hA2 i hi, ← eq2]
    exact hA2b i hi
  · rw [wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega),
      wa_out _ _ _ _ (by omega)]
    rw [Rec.wordAt_congr mem2 (mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw)) 0x34c0
      (fun j hj => f2 _ (Or.inr (by omega))), wa_out _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ (recW_lt w1)
  · rw [← es1, wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega),
      wa_out _ _ _ _ (by omega)]
    rw [Rec.wordAt_congr mem2 (mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw)) 0x34e0
      (fun j hj => f2 _ (Or.inr (by omega)))]
    exact Rec.wordAt_mstore _ _ _ (wand_lt _ _ (by decide))
  · rw [wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ (recW_lt w2)
  · rw [← es2, wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega), wa_out _ _ _ _ (by omega)]
    exact Rec.wordAt_mstore _ _ _ (wand_lt _ _ (by decide))

end L16d.H

namespace L16j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Rec (LoopAtE3 flg nxt LInv lst lst_congr lst_length linv_len pend accepted_take accepted_zero flg_zero
  ZInv zinv_init accepted_zeros)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.R44 (B1 B2 b1_ok b2_ok BOKc zinv_step44 split24_44)
open L16d.Loop (clampM clampM_hi clampM_lt clampM_word loopR_of filter_headR)
open L16d.H (HCode MARK sm1 sm2 cdp recW sgnW1 K3 K8 e738 e740 e7c0 e800 e820 e840 e860 e7b1 sm2_bytes qSt0 qStA
  qStRf loop1S loop2S)

set_option maxHeartbeats 4000000 in
/-- **The challenge stage when the first block does not supply the 39 draws**: from the call of the helper on c̃
    (48910) to the refill branch (49016). The memory changes only in the area of the stage. -/
theorem stage_refillG (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (sg : Nat)
    (S : List Nat) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (rds : Nat) (buf : List Nat) (out : List Nat)
    (hc : E.toEnv.call helper (readMem (sm1 M0) 0xcc0 64) = some out) (hl : out.length = 136)
    (hb : ∀ v ∈ out, v < 256) (hno : (accepted 39 217 (out.drop 8)).length ≠ 39) :
    ∃ M, Run E ⟨48910, 0x2cc0 :: helper :: sg :: S, M0, rds⟩ buf
        ⟨49016, 0x2cc0 :: 128 :: helper :: sg :: S, M, 136⟩ out ∧
      (∀ a, M a < 256) ∧ (∀ a, (a < 0xcc0 ∨ 0xce0 ≤ a) → (a < 0x33f8 ∨ 0x3540 ≤ a) → M a = M0 a) ∧
      wordAt M 0xcc0 = 32 := by
  have r0 := qSt0 E impl helper fw ksz kof C helper sg S M0 rds buf out hc (by rw [hl]; decide)
  rw [e738, e740, e7c0, hl] at r0
  generalize hm2 : writeMem (mstore (writeMem (sm1 M0) 0x33f8 (out.take 136)) 0xcc0 32) 0x3480 (cdp E) = m2 at r0
  have hb2 : ∀ a, m2 a < 256 := by rw [← hm2]; exact sm2_bytes E M0 hM0 out hb
  have hgz : ∀ t, 128 ≤ t → t < 192 → clampM 0 m2 (0x3400 + t) = 0 := by
    intro t h1 h2
    rw [clampM_hi 0 _ _ (Nat.zero_le _), ← hm2]
    exact sm2_zero E cdz M0 out hl t h1 h2
  have eS : lst (fun t => clampM 0 m2 (0x3400 + t)) 0 128 = out.drop 8 := by
    rw [← hm2]; exact sm2_stream E M0 out hl
  have hA : (accepted 39 217 (lst (fun t => m2 (0x3400 + t)) 0 192)).length = 39 := by
    have := accepted_zeros (fun t => clampM 0 m2 (0x3400 + t)) 128 39 217 0 (by decide) (fun t h1 h2 => by
      show clampM 0 m2 (0x3400 + (0 + t)) = 0
      rw [Nat.zero_add]; exact hgz t h1 h2)
    rw [← this]
    congr 2
  have hm2c : ∀ a, clampM 0 m2 a < 256 := clampM_lt 0 m2 (fun a _ => hb2 a)
  -- the first filter
  obtain ⟨r1, w1, mem1, I1, low1, Z1, hz1, R1⟩ := filter_headR E B1 49692 49889 (49692 + 78) (49692 + 174) 217 24 b1_ok
    (loopR_of E B1 49692 49889 b1_ok.lt (by decide) (by decide) (loop1S C)) 0 m2 (fun a _ => hb2 a)
    0x3400 192 39 (by omega) (by decide) (by decide) hA 49144 (C.jd 49144 (by decide))
    (K3 :: 24 :: 0xc0b7 :: wordAt m2 0x33f8 :: K8 :: K3 :: wand (if 136 = 136 then 1 else 0) 1 :: 0x2cc0 ::
      128 :: helper :: sg :: S) 136 out
    (fun r w => ZInv (clampM 0 m2) 0x3400 128 39 217
      (accepted 39 217 (lst (fun t => clampM 0 m2 (0x3400 + t)) 0 128)) r w)
    (fun r w mm I Z hF => zinv_step44 B1 217 24 b1_ok (clampM 0 m2) 0x3400 192 128 39 _ _ r w mm
      (fun t a b => hgz t a (by omega)) I Z hF)
    (by
      rw [← clampM_word 0 m2 0x3400 (Nat.zero_le _)]
      exact zinv_init (clampM 0 m2) hm2c 0x3400 128 39 217 (fun t a b => hgz t a (by omega)))
  rw [eS] at Z1
  have hb1 := (flg_zero B1 w1 I1.wlt b1_ok.hi).mp hz1
  have hr1 : r1 + 39 ≤ 192 := by
    have := linv_len (clampM 0 m2) 0x3400 192 39 217 _ r1 w1 (clampM 0 mem1) hA I1
    omega
  have hr1z : r1 ≤ 128 := Z1.le
  have sp1 := split24_44 (clampM 0 m2) 0x3400 r1 w1 (clampM 0 mem1) 192 (by omega) I1.near I1.far hb1
  rw [I1.acc] at sp1
  have hl2 : (accepted 15 241 (lst (fun t => clampM 0 mem1 (0x3400 + r1 + 24 + t)) 0 (168 - r1))).length = 15 := by
    have := congrArg List.length sp1
    rw [hA, List.length_append, lst_length, show 192 - r1 - 24 = 168 - r1 by omega] at this
    omega
  have m1b : ∀ a, mem1 a < 256 := fun a => by rw [← clampM_hi 0 mem1 a (Nat.zero_le _)]; exact I1.bytes a
  -- the first two words of the record
  have r2 := qStA E impl helper fw ksz kof C (0x3400 + r1) w1 (wordAt m2 0x33f8)
    (wand (if 136 = 136 then 1 else 0) 1) helper sg S mem1 136 out
  rw [e800, e820, Rec.wadd_small _ _ (by omega)] at r2
  have R := run_trans r0 (run_trans R1 r2)
  generalize hsw : wordAt m2 0x33f8 = sw at R
  generalize hm4 : mstore (mstore mem1 0x34c0 (recW w1)) 0x34e0 (sgnW1 sw) = m4 at R
  have hM4 : ∀ a, m4 a < 256 := by rw [← hm4]; exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ m1b)
  have e41 : ∀ a, a < 0x34c0 → m4 a = mem1 a := by
    intro a ha
    rw [← hm4, Rec.mstore_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega))]
  -- the zeros after the candidates, as the second filter reads them
  have hg3 : ∀ a, 0x3400 + r1 + 24 ≤ a → 0x3480 ≤ a → a < 0x34c0 → mem1 a = 0 := by
    intro a a1 a2 a3
    rw [← clampM_hi 0 mem1 a (Nat.zero_le _)]
    by_cases hw : a < 0x3400 + r1 + 32
    · have := I1.near (a - (0x3400 + r1)) (by omega) (by omega)
      rw [show 0x3400 + r1 + (a - (0x3400 + r1)) = a by omega] at this
      rw [this]
      exact Z1.zero _ (by omega) (by omega)
    · rw [I1.far a (by omega)]
      have := hgz (a - 0x3400) (by omega) (by omega)
      rw [show 0x3400 + (a - 0x3400) = a by omega] at this
      exact this
  have hg4 : ∀ t, 104 - r1 ≤ t → t < 104 - r1 + 32 → clampM 0 m4 (0x3400 + r1 + 24 + t) = 0 := by
    intro t a1 a2
    rw [clampM_hi 0 _ _ (Nat.zero_le _), e41 _ (by omega)]
    exact hg3 _ (by omega) (by omega) (by omega)
  have eS2 : ∀ len, 0x3400 + r1 + 24 + len ≤ 0x34c0 →
      lst (fun t => clampM 0 m4 (0x3400 + r1 + 24 + t)) 0 len = lst (fun t => clampM 0 mem1 (0x3400 + r1 + 24 + t)) 0 len := by
    intro len hlen
    apply lst_congr
    intro t _ ht
    rw [clampM_hi 0 _ _ (Nat.zero_le _), clampM_hi 0 _ _ (Nat.zero_le _)]
    exact e41 _ (by omega)
  have hA2 : (accepted 15 241 (lst (fun t => m4 (0x3400 + r1 + 24 + t)) 0 (168 - r1))).length = 15 := by
    have e : lst (fun t => m4 (0x3400 + r1 + 24 + t)) 0 (168 - r1) =
        lst (fun t => clampM 0 mem1 (0x3400 + r1 + 24 + t)) 0 (168 - r1) := by
      apply lst_congr
      intro t _ ht
      rw [clampM_hi 0 _ _ (Nat.zero_le _)]
      exact e41 _ (by omega)
    rw [e]; exact hl2
  have hm4c : ∀ a, clampM 0 m4 a < 256 := clampM_lt 0 m4 (fun a _ => hM4 a)
  obtain ⟨r2, w2, mem2, I2, low2, Z2, hz2, R2⟩ := filter_headR E B2 49899 49889 (49899 + 78) (49899 + 174) 241 15 b2_ok
    (loopR_of E B2 49899 49889 b2_ok.lt (by decide) (by decide) (loop2S C)) 0 m4 (fun a _ => hM4 a)
    (0x3400 + r1 + 24) (168 - r1) 15 (by omega) (Nat.le_refl _) (by omega) hA2 49335 (C.jd 49335 (by decide))
    (sw :: K8 :: K3 :: wand (if 136 = 136 then 1 else 0) 1 :: 0x2cc0 :: 128 :: helper :: sg :: S)
    136 out
    (fun r w => ZInv (clampM 0 m4) (0x3400 + r1 + 24) (104 - r1) 15 241
      (accepted 15 241 (lst (fun t => clampM 0 m4 (0x3400 + r1 + 24 + t)) 0 (104 - r1))) r w)
    (fun r w mm I Z hF => zinv_step44 B2 241 15 b2_ok (clampM 0 m4) (0x3400 + r1 + 24) (168 - r1) (104 - r1) 15 _ _ r w
      mm hg4 I Z hF)
    (by
      rw [← clampM_word 0 m4 _ (Nat.zero_le _)]
      exact zinv_init (clampM 0 m4) hm4c (0x3400 + r1 + 24) (104 - r1) 15 241 hg4)
  have hb2' := (flg_zero B2 w2 I2.wlt b2_ok.hi).mp hz2
  have hr2 : r2 + 15 ≤ 168 - r1 := by
    have := linv_len _ _ _ _ _ _ r2 w2 _ hA2 I2
    omega
  -- the cursor lies beyond the place that 39 draws within the candidates would leave
  have hrr : 90 ≤ r1 + r2 := by
    apply Classical.byContradiction
    intro c
    apply hno
    have e2 := accepted_take (pend (clampM 0 m4) (0x3400 + r1 + 24) r2 w2) 15 0 241 0 (104 - r1 - r2 - 15)
      (fun t ht => by
        show (if 0 + t < 32 then bt (0 + t) w2 else _) ≤ 241 + t
        rw [if_pos (by omega), Nat.zero_add]
        have := hb2' t (by omega)
        rw [b2_ok.lo t ht] at this; exact this)
    rw [show 15 + 0 = 15 from rfl, show 15 + (104 - r1 - r2 - 15) = 104 - r1 - r2 by omega, Z2.acc, accepted_zero,
      List.append_nil, eS2 _ (by omega)] at e2
    have sp := split24_44 (clampM 0 m2) 0x3400 r1 w1 (clampM 0 mem1) 128 (by omega) I1.near I1.far hb1
    rw [Z1.acc, show 128 - r1 - 24 = 104 - r1 by omega] at sp
    rw [sp, List.length_append, lst_length, e2, lst_length]
  -- the last two words of the record, to the refill branch
  have r3 := qStRf E impl helper fw ksz kof C (0x3400 + r1 + 24 + r2) w2 sw (wand (if 136 = 136 then 1 else 0) 1)
    helper sg S mem2 136 out (by decide) (by rw [e7b1, if_pos (by omega)]; decide)
  rw [e840, e860] at r3
  refine ⟨_, run_trans R (run_trans R2 r3), ?_, ?_, ?_⟩
  · have m2b : ∀ a, mem2 a < 256 := fun a => by rw [← clampM_hi 0 mem2 a (Nat.zero_le _)]; exact I2.bytes a
    exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ m2b)
  · intro a h1 h2
    have f2 : mem2 a = m4 a := by
      rcases h2 with h | h
      · exact low2 a (by omega)
      · have := I2.far a (by omega)
        rwa [clampM_hi 0 _ a (Nat.zero_le _), clampM_hi 0 _ a (Nat.zero_le _)] at this
    have f1 : mem1 a = m2 a := by
      rcases h2 with h | h
      · exact low1 a (by omega)
      · have := I1.far a (by omega)
        rwa [clampM_hi 0 _ a (Nat.zero_le _), clampM_hi 0 _ a (Nat.zero_le _)] at this
    rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), f2, ← hm4,
      Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), f1, ← hm2]
    simp only [sm1]
    rw [Evm2.writeMem_out _ _ _ _ (by simp; omega), Rec.mstore_out _ _ _ _ (by omega),
      Evm2.writeMem_out _ _ _ _ (by rw [List.length_take, hl]; omega), Rec.mstore_out _ _ _ _ (by omega)]
  · have f2 : ∀ j, j < 32 → mem2 (0xcc0 + j) = m2 (0xcc0 + j) := by
      intro j hj
      rw [low2 _ (by omega), ← hm4, Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
        low1 _ (by omega)]
    rw [L16d.H.wa_out _ _ _ _ (by omega), L16d.H.wa_out _ _ _ _ (by omega),
      Rec.wordAt_congr mem2 m2 _ f2, ← hm2]
    rw [Rec.wordAt_congr _ (mstore (writeMem (sm1 M0) 0x33f8 (out.take 136)) 0xcc0 32) _
      (fun j hj => Evm2.writeMem_out _ _ _ _ (by simp; omega))]
    exact Rec.wordAt_mstore _ _ _ (by decide)

end L16j
