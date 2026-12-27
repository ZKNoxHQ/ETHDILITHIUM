/- SPDX-License-Identifier: MIT
   L17f: the challenge stage of the generic ML-DSA-87 verifier when the first SHAKE256 block of c~ supplies the 60
   draws (the 87 analog of L12i's Stage, Tape and First, with L5k's `batch1_87`, `batch2_87`, `record_ok87`).

   From pc 3458 (the helper answered 136 bytes `out`, written at 24754 = slot + 1848 with slot = 22906): the
   sign word and the cleared 64 bytes after the stream (`cA`), the first filter (5128 -> 4843, 32 draws from 196),
   the first two words of the record at 24954, 24986 (`cB`), the second filter (5397 -> 4975, 28 draws from 228), the
   last two words at 25018, 25050, the refill test (not taken) and the forward call on the 128-byte record (`cC`).

   `RecOK87G K out`: the 128 bytes K, moved up by 32 bytes (`shCd`), are L5g's well-formed record (`DrawOK87`) of
   the 60 accepted draws of `out`. `chal_first87`: the conclusion of `ChalStage87` when the first block suffices. -/
import L17f.Loop
import L17f.PathsC
import L17f.Accept
import L12i.First
import L14c.Refill87
import L5k.Challenge87

set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L17b
open MLDSA.KS.Rec (flg nxt lst lst_congr lst_of_list bt_wordAt wordAt_lt mstore_in mstore_out cdOfL_toNat getD_drop
  sgnOf sgn8 C0 C1 C2)
open MLDSA.KS.H87 (LInv87 B1 B2 b1_ok b2_ok batch1_87 batch2_87 record_ok87 M3f M4f M4c M8f SW87 C3w)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.L5g (DrawOK87 drawC87)
open MLDSA.KS.Q (wm_in wm_out rm_length rm_getD cdOfL)
open L12i (clampM clampM_hi clampM_lt clampM_word shCd rm_lt_hi mstore_lt_hi wm_hi map_bytes take_len_le)
open L12g (FwdOut65)

/-- The 128 bytes of the draw record of the 60 accepted draws of the helper's answer `out`. -/
def RecOK87G (K out : List Nat) : Prop :=
  K.length = 128 ∧ (∀ v ∈ K, v < 256) ∧
    ∀ i, i < 60 → DrawOK87 (shCd (cdOfL K)) i ((accepted 60 196 (out.drop 8)).getD i 0) (sgnOf out / 2^i % 2)

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- **The challenge stage on the first block**, from pc 3458 to the answer of the forward call on the record. -/
theorem stage1_87 (C : VCode87 E hp hh fw mx) (S : List Nat) (mem : Nat → Nat) (out : List Nat)
    (hlen : out.length = 136) (hbytes : ∀ v ∈ out, v < 256) (hmem : ∀ a, 22906 ≤ a → mem a < 256)
    (hstr : ∀ j, j < 136 → mem (24754 + j) = out.getD j 0) (hno : (accepted 60 196 (out.drop 8)).length = 60) :
    ∃ M7 : Nat → Nat, RecOK87G (readMem M7 24954 128) out ∧ (∀ a, a < 24762 → M7 a = mem a) ∧
      ∀ Bc : List Nat, E.toEnv.call fw (readMem M7 24954 128) = some Bc →
      Run E ⟨3458, 1 :: 0x60b2 :: fw :: 128 :: 0x597a :: 0 :: 0x542 :: 0x442 :: 132 :: hp :: 258 :: 0x10904 :: 786 ::
          128 :: 0xfdb52ce7 :: 0x24ad318 :: S, mem, 136⟩ out
        ⟨3493, 1 :: 0x542 :: 0x442 :: 132 :: hp :: 258 :: 0x10904 :: 786 :: 128 :: 0xfdb52ce7 :: 0x24ad318 :: S,
          writeMem M7 0x597a (Bc.take 0xc08), Bc.length⟩ Bc := by
  -- to the first filter
  have s := cA E hp hh fw mx C S mem 136 out (by decide)
  rw [show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by decide] at s
  obtain ⟨mem2, em2⟩ : ∃ x, x = writeMem mem 0x613a ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) :=
    ⟨_, rfl⟩
  rw [← em2] at s
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 0x60b2 := ⟨_, rfl⟩
  rw [← esw] at s
  have hm2 : ∀ a, 22906 ≤ a → mem2 a < 256 := by
    rw [em2]; exact wm_hi _ _ _ _ hmem (Or.inr (map_bytes _ _))
  have hstr2 : ∀ j, j < 136 → mem2 (24754 + j) = out.getD j 0 := by
    intro j hj
    rw [em2, wm_out _ _ _ _ (Or.inl (by omega)), hstr j hj]
  have eS : lst (fun t => mem2 (24762 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 (24762 + (0 + t)) = _
    rw [getD_drop, show 24762 + (0 + t) = 24754 + (8 + t) by omega, hstr2 _ (by omega)]
  -- the first filter
  obtain ⟨r1, w1, mem3, I1, hlow1, hz1, R1⟩ := filter_runR87 E B1 5132 5391 5210 5337 196 32 5128 b1_ok (loop1R87 C)
    (ent1R87 C) 22906 mem2 hm2 24762 128 60 (by omega) (by decide) (by omega) (by rw [eS]; exact hno) 4843
    (C.jd 4843 (by decide))
    (M4f :: M3f :: 32 :: 0x136f :: M4c :: sw :: M8f :: M3f :: fw :: 128 :: 0x597a :: 1 :: 0x542 :: 0x442 :: 132 :: hp ::
      258 :: 0x10904 :: 786 :: 128 :: 0xfdb52ce7 :: 0x24ad318 :: S) 136 out
  rw [eS] at I1
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1_87 (clampM 22906 mem2) 24762 r1 w1 (clampM 22906 mem3) _ hno I1 hz1
  have hm3 : ∀ a, 22906 ≤ a → mem3 a < 256 := fun a ha => by
    have := I1.bytes a; rw [clampM_hi 22906 mem3 a ha] at this; exact this
  replace s := run_trans s R1
  -- the first two words of the record, the second filter
  replace s := run_trans s (cB E hp hh fw mx C (24762 + r1) w1 sw S mem3 136 out)
  rw [show wadd (24762 + r1) 32 = 24762 + r1 + 32 from MLDSA.KS.Rec.wadd_small _ _ (by omega)] at s
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 0x617a (wadd (wxor M3f w1) M4f)) 0x619a
    (SW87 (bt 0 sw) (bt 1 sw) (bt 2 sw) (bt 3 sw)) := ⟨_, rfl⟩
  have hm4 : ∀ a, 22906 ≤ a → mem4 a < 256 := by
    rw [em4]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm3)
  replace s : Run E ⟨3458, 1 :: 0x60b2 :: fw :: 128 :: 0x597a :: 0 :: 0x542 :: 0x442 :: 132 :: hp :: 258 :: 0x10904 ::
      786 :: 128 :: 0xfdb52ce7 :: 0x24ad318 :: S, mem, 136⟩ out
      ⟨5397, (24762 + r1 + 32) :: 0x136f :: M4c :: sw :: M8f :: M3f :: fw :: 128 :: 0x597a :: 1 :: 0x542 :: 0x442 ::
        132 :: hp :: 258 :: 0x10904 :: 786 :: 128 :: 0xfdb52ce7 :: 0x24ad318 :: S, mem4, 136⟩ out := by
    rw [em4]; exact s
  have eS2 : lst (fun t => mem4 (24762 + r1 + 32 + t)) 0 (96 - r1) =
      lst (fun t => clampM 22906 mem2 (24762 + r1 + 32 + t)) 0 (96 - r1) := by
    apply lst_congr
    intro t _ ht
    show mem4 (24762 + r1 + 32 + t) = clampM 22906 mem2 (24762 + r1 + 32 + t)
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      ← I1.far _ (by omega), clampM_hi _ _ _ (by omega)]
  obtain ⟨r2, w2, mem5, I2, hlow2, hz2, R2⟩ := filter_runR87 E B2 5401 5391 5479 5606 228 28 5397 b2_ok (loop2R87 C)
    (ent2R87 C) 22906 mem4 hm4 (24762 + r1 + 32) (96 - r1) 28 (by omega) (Nat.le_refl _) (by omega)
    (by rw [eS2]; exact hl2) 4975 (C.jd 4975 (by decide))
    (M4c :: sw :: M8f :: M3f :: fw :: 128 :: 0x597a :: 1 :: 0x542 :: 0x442 :: 132 :: hp :: 258 :: 0x10904 :: 786 ::
      128 :: 0xfdb52ce7 :: 0x24ad318 :: S) 136 out
  rw [eS2] at I2
  obtain ⟨hr2, hb2, hA2'⟩ := batch2_87 (clampM 22906 mem4) (24762 + r1 + 32) (96 - r1) r2 w2 (clampM 22906 mem5) _
    hl2 I2 hz2
  replace s := run_trans s R2
  obtain ⟨M7, eM7⟩ : ∃ x, x = mstore (mstore mem5 0x61ba (wadd (wxor M3f w2) M4c)) 0x61da
    (SW87 (bt 4 sw) (bt 5 sw) (bt 6 sw) (bt 7 sw)) := ⟨_, rfl⟩
  have hm7 : ∀ a, 22906 ≤ a → M7 a < 256 := by
    have hm5 : ∀ a, 22906 ≤ a → mem5 a < 256 := fun a ha => by
      have := I2.bytes a; rw [clampM_hi 22906 mem5 a ha] at this; exact this
    rw [eM7]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm5)
  refine ⟨M7, ?_, ?_, fun Bc hc => ?_⟩
  · -- the record
    have hfar5 : ∀ a, 24954 ≤ a → mem5 a = mem4 a := fun a ha => by
      have := I2.far a (by omega)
      rw [clampM_hi _ _ _ (by omega), clampM_hi _ _ _ (by omega)] at this
      exact this
    have rec0 : ∀ j, j < 32 → M7 (24954 + j) = bt j (wadd (wxor M3f w1) M4f) := by
      intro j hj
      rw [eM7, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega),
        em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_in _ _ _ _ hj]
    have rec1 : ∀ j, j < 32 → M7 (24986 + j) = bt j (SW87 (bt 0 sw) (bt 1 sw) (bt 2 sw) (bt 3 sw)) := by
      intro j hj
      rw [eM7, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega),
        em4, mstore_in _ _ _ _ hj]
    have rec2 : ∀ j, j < 32 → M7 (25018 + j) = bt j (wadd (wxor M3f w2) M4c) := by
      intro j hj
      rw [eM7, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_in _ _ _ _ hj]
    have rec3 : ∀ j, j < 32 → M7 (25050 + j) = bt j (SW87 (bt 4 sw) (bt 5 sw) (bt 6 sw) (bt 7 sw)) := by
      intro j hj
      rw [eM7, mstore_in _ _ _ _ hj]
    have hsw : ∀ a, a < 8 → bt a sw = out.getD a 0 := by
      intro a ha
      rw [esw, ← clampM_word 22906 mem2 0x60b2 (by omega), bt_wordAt _ _ a (clampM_lt 22906 mem2 hm2) (by omega),
        clampM_hi _ _ _ (by omega), show 0x60b2 + a = 24754 + a from rfl, hstr2 a (by omega)]
    have hK : ∀ v ∈ readMem M7 24954 128, v < 256 := rm_lt_hi M7 22906 24954 128 hm7 (by omega)
    have kb : ∀ x, x < 128 → (shCd (cdOfL (readMem M7 24954 128)) (32 + x)).toNat = M7 (24954 + x) := by
      intro x hx
      show (if 32 + x < 32 then (0 : UInt8) else cdOfL (readMem M7 24954 128) (32 + x - 32)).toNat = _
      rw [if_neg (by omega), show 32 + x - 32 = x by omega, cdOfL_toNat _ hK, rm_getD _ _ _ _ hx]
    refine ⟨rm_length _ _ _, hK, ?_⟩
    refine record_ok87 _ out w1 w2 sw hbytes I1.wlt I2.wlt hsw _ hA1 (fun i hi => by rw [hA2 i hi, hA2' i hi]) hb1 hb2
      ?_ ?_ ?_ ?_
    · intro i hi
      rw [kb i (by omega), rec0 i (by omega)]
    · intro i hi
      rw [show 64 + i = 32 + (32 + i) by omega, kb _ (by omega), show 24954 + (32 + i) = 24986 + i by omega,
        rec1 i (by omega)]
    · intro i hi
      rw [show 96 + i = 32 + (64 + i) by omega, kb _ (by omega), show 24954 + (64 + i) = 25018 + i by omega,
        rec2 i (by omega)]
    · intro i hi
      rw [show 128 + i = 32 + (96 + i) by omega, kb _ (by omega), show 24954 + (96 + i) = 25050 + i by omega,
        rec3 i (by omega)]
  · -- the memory below the stream
    intro a ha
    rw [eM7, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow2 a (by omega), em4,
      mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow1 a (by omega), em2,
      wm_out _ _ _ _ (Or.inl (by omega))]
  · -- the refill test, the call
    have hb : (if 0x611e < 24762 + r1 + 32 + r2 then 1 else 0) = 0 := by rw [if_neg (by omega)]
    refine run_trans s ?_
    subst eM7
    exact cC E hp hh fw mx C (24762 + r1 + 32 + r2) w2 sw Bc S mem5 136 out hb hc

end

end L17f
