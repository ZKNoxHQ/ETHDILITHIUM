/- SPDX-License-Identifier: MIT
   L17g: the challenge stage of the generic ML-DSA-87 verifier before the refill (the 87 analog of L12i/Pre.lean and
   L17e's `stage_pre44g`).

   `filter_runQR87`: L17f's `filter_runR87` (a filter of L12i's `LoopR` form with L5k's invariant `LInv87` on the
   clamped memory) carrying an invariant Q of the removals (L16d's `filter_runQR` for the bounds `BOKc87`).

   `stage_pre87g` (3458 -> 5742): as L17f's `stage1_87`, on the 128 candidates followed by the 64 zero bytes of the
   guard (the calldata reads as zero past its end): both filters end (KS `ZInv`, L14c `zinv_step87`), the cursor lies
   beyond (P + 24604) (= slot + 1956), the JUMPI at 3483 sends the run to the refill branch (4648), which stores 64 at
   (P + 24664) and jumps to the refill routine at 5742 with return address 4673.

   `memC87_lo`, `memC87_facts`: the memory at 3458 below 96, its free pointer, the length word of c~ and c~. -/
import L17g.Pre
import L20e.PathsQ
import L14c.Pre87

set_option autoImplicit false
set_option maxHeartbeats 400000

namespace L20e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L17b L17f
open L17g (filter_runQR87)
open MLDSA.KS.Rec (flg nxt lst lst_congr lst_of_list bt_wordAt wordAt_lt mstore_in mstore_out getD_drop accepted_take
  accepted_zero lst_length accepted_zeros ZInv zinv_init pend C0 C1 C2 flg_zero)
open MLDSA.KS.H87 (LInv87 BOKc87 linv_step87 linv87_len B1 B2 b1_ok b2_ok M3f M4f M4c M8f SW87 zinv_step87
  split32_87)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Q (wm_in wm_out rm_ext rm_length)
open L12i (LoopR clampM clampM_hi clampM_lt clampM_mstore clampM_word rm_lt_hi mstore_lt_hi wm_hi map_bytes)

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- **The challenge stage before the refill**, from pc 3458 to the entry of the refill routine at 5742, when the
    128 candidates of the first block do not supply the 60 draws. -/
theorem stagePreP {P : Nat} [hQ : L20e.PB P] (C : VCode87 E hp hh fw mx) (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (out : List Nat)
    (hlen : out.length = 136) (hmem : ∀ a, (P + 22648) ≤ a → mem a < 256)
    (hstr : ∀ j, j < 136 → mem ((P + 24496) + j) = out.getD j 0) (hno : (accepted 60 196 (out.drop 8)).length ≠ 60) :
    ∃ M : Nat → Nat, (∀ a, a < (P + 24504) → M a = mem a) ∧ (∀ a, (P + 22648) ≤ a → M a < 256) ∧
      Run E ⟨3458, 1 :: (P + 24496) :: fw :: 128 :: (P + 22648) :: 0 :: (P + 1088) :: (P + 832) :: 164 :: hp :: S, mem, 136⟩ out
        ⟨5742, (P + 22648) :: hp :: (P + 24664) :: 4673 :: fw :: 0x800 :: (P + 22648) :: 0xc08 :: (P + 1088) :: (P + 832) :: 164 :: hp :: S, M, 136⟩ out := by
  have hP : P < 2^64 := by qo
  -- to the first filter
  have s := qA E hp hh fw mx C P hP S mem 136 out (by wq)
  rw [show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by wq] at s
  obtain ⟨mem2, em2⟩ : ∃ x, x = writeMem mem (P + 24632) ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) :=
    ⟨_, rfl⟩
  rw [← em2] at s
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 (P + 24496) := ⟨_, rfl⟩
  rw [← esw] at s
  have hm2 : ∀ a, (P + 22648) ≤ a → mem2 a < 256 := by
    rw [em2]; exact wm_hi _ _ _ _ hmem (Or.inr (map_bytes _ _))
  have hstr2 : ∀ j, j < 136 → mem2 ((P + 24496) + j) = out.getD j 0 := by
    intro j hj
    rw [em2, wm_out _ _ _ _ (Or.inl (by qo)), hstr j hj]
  have hgz : ∀ t, 128 ≤ t → t < 192 → mem2 ((P + 24504) + t) = 0 := by
    intro t h1 h2
    rw [em2, wm_in _ _ _ _ (by qo) (by simp only [List.length_map, List.length_range]; qo)]
    have e : ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD ((P + 24504) + t - (P + 24632)) 0 =
        (E.toEnv.cd (E.cdsize + ((P + 24504) + t - (P + 24632)))).toNat := by
      rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by qo)]
      rfl
    rw [e, cdz _ (by qo)]
    rfl
  -- the clamped memory of the filters
  obtain ⟨K2, eK2⟩ : ∃ x, x = clampM (P + 22648) mem2 := ⟨_, rfl⟩
  have hK2 : ∀ a, K2 a < 256 := by rw [eK2]; exact clampM_lt (P + 22648) mem2 hm2
  have hgzK : ∀ t, 128 ≤ t → t < 192 → K2 ((P + 24504) + t) = 0 := fun t h1 h2 => by
    rw [eK2, clampM_hi _ _ _ (by qo)]; exact hgz t h1 h2
  have eS : lst (fun t => K2 ((P + 24504) + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show K2 ((P + 24504) + (0 + t)) = _
    rw [eK2, clampM_hi _ _ _ (by qo), getD_drop, show (P + 24504) + (0 + t) = (P + 24496) + (8 + t) by qo,
      hstr2 _ (by qo)]
  have eSm : lst (fun t => mem2 ((P + 24504) + t)) 0 192 = lst (fun t => K2 ((P + 24504) + t)) 0 192 := by
    apply lst_congr; intro t _ _; show mem2 _ = K2 _; rw [eK2, clampM_hi _ _ _ (by qo)]
  have hA : (accepted 60 196 (lst (fun t => mem2 ((P + 24504) + t)) 0 192)).length = 60 := by
    rw [eSm]
    exact accepted_zeros (fun t => K2 ((P + 24504) + t)) 128 60 196 0 (by wq) (fun t h1 h2 => by
      show K2 ((P + 24504) + (0 + t)) = 0
      rw [Nat.zero_add]; exact hgzK t h1 h2)
  -- the first filter
  obtain ⟨r1, w1, mem3, I1, hlow1, Z1, hz1, R1⟩ := filter_runQR87 E B1 5132 5391 5210 5337 196 32 5128 b1_ok
    (loop1R87 C) (ent1R87 C) (P + 22648) mem2 hm2 (P + 24504) 192 60 (by qo) (by wq) (by qo) hA 4843
    (C.jd 4843 (by wq))
    (M4f :: M3f :: 32 :: 0x136f :: M4c :: sw :: M8f :: M3f :: fw :: 128 :: (P + 22648) :: 1 :: (P + 1088) :: (P + 832) :: 164 :: hp :: S) 136 out
    (fun r w => ZInv K2 (P + 24504) 128 60 196 (accepted 60 196 (lst (fun t => K2 ((P + 24504) + t)) 0 128)) r w)
    (fun r w mm I Z hF => zinv_step87 B1 196 32 b1_ok K2 (P + 24504) 192 128 60 _ _ r w mm
      (fun t a b => hgzK t a (by qo)) (by rw [← eK2] at I; exact I) Z hF)
    (by rw [← clampM_word (P + 22648) mem2 (P + 24504) (by qo), ← eK2]
        exact zinv_init K2 hK2 (P + 24504) 128 60 196 (fun t a b => hgzK t a (by qo)))
  rw [← eK2, eSm] at I1
  rw [eS] at Z1
  have hb1 := (flg_zero B1 w1 I1.wlt b1_ok.hi).mp hz1
  have hA' : (accepted 60 196 (lst (fun t => K2 ((P + 24504) + t)) 0 192)).length = 60 := by rw [← eSm]; exact hA
  have hr1z : r1 ≤ 128 := Z1.le
  have sp1 := split32_87 K2 (P + 24504) r1 w1 192 (by qo) hb1
  rw [I1.acc] at sp1
  have hl2 : (accepted 28 228 (lst (fun t => K2 ((P + 24504) + r1 + 32 + t)) 0 (160 - r1))).length = 28 := by
    have := congrArg List.length sp1
    rw [hA', List.length_append, lst_length, show 192 - r1 - 32 = 160 - r1 by qo] at this
    qo
  have hm3 : ∀ a, (P + 22648) ≤ a → mem3 a < 256 := fun a ha => by
    have := I1.bytes a; rw [clampM_hi (P + 22648) mem3 a ha] at this; exact this
  replace s := run_trans s R1
  -- the first two words of the record, the second filter
  replace s := run_trans s (qB E hp hh fw mx C P hP ((P + 24504) + r1) w1 sw S mem3 136 out)
  rw [show wadd ((P + 24504) + r1) 32 = (P + 24504) + r1 + 32 from MLDSA.KS.Rec.wadd_small _ _ (by qo)] at s
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 (P + 24696) (wadd (wxor M3f w1) M4f)) (P + 24728)
    (SW87 (bt 0 sw) (bt 1 sw) (bt 2 sw) (bt 3 sw)) := ⟨_, rfl⟩
  have hm4 : ∀ a, (P + 22648) ≤ a → mem4 a < 256 := by
    rw [em4]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm3)
  replace s : Run E ⟨3458, 1 :: (P + 24496) :: fw :: 128 :: (P + 22648) :: 0 :: (P + 1088) :: (P + 832) :: 164 :: hp :: S, mem, 136⟩ out
      ⟨5397, ((P + 24504) + r1 + 32) :: 0x136f :: M4c :: sw :: M8f :: M3f :: fw :: 128 :: (P + 22648) :: 1 :: (P + 1088) :: (P + 832) :: 164 :: hp :: S, mem4, 136⟩ out := by
    rw [em4]; exact s
  have e43 : ∀ a, a < (P + 24696) → mem4 a = mem3 a := by
    intro a ha
    rw [em4, mstore_out _ _ _ _ (Or.inl (by qo)), mstore_out _ _ _ _ (Or.inl (by qo))]
  obtain ⟨K4, eK4⟩ : ∃ x, x = clampM (P + 22648) mem4 := ⟨_, rfl⟩
  have hK4 : ∀ a, K4 a < 256 := by rw [eK4]; exact clampM_lt (P + 22648) mem4 hm4
  have eS2 : ∀ len, (P + 24504) + r1 + 32 + len ≤ (P + 24696) →
      lst (fun t => K4 ((P + 24504) + r1 + 32 + t)) 0 len = lst (fun t => K2 ((P + 24504) + r1 + 32 + t)) 0 len := by
    intro len hl
    apply lst_congr
    intro t _ ht
    show K4 _ = K2 _
    rw [eK4, clampM_hi _ _ _ (by qo), e43 _ (by qo), ← clampM_hi (P + 22648) mem3 _ (by qo), I1.far _ (by qo)]
  have eS2m : lst (fun t => mem4 ((P + 24504) + r1 + 32 + t)) 0 (160 - r1) =
      lst (fun t => K4 ((P + 24504) + r1 + 32 + t)) 0 (160 - r1) := by
    apply lst_congr; intro t _ _; show mem4 _ = K4 _; rw [eK4, clampM_hi _ _ _ (by qo)]
  have hg4 : ∀ t, 96 - r1 ≤ t → t < 96 - r1 + 32 → K4 ((P + 24504) + r1 + 32 + t) = 0 := by
    intro t a1 a2
    rw [eK4, clampM_hi _ _ _ (by qo), e43 _ (by qo), ← clampM_hi (P + 22648) mem3 _ (by qo), I1.far _ (by qo)]
    have := hgzK (r1 + 32 + t) (by qo) (by qo)
    rwa [show (P + 24504) + (r1 + 32 + t) = (P + 24504) + r1 + 32 + t by qo] at this
  obtain ⟨r2, w2, mem5, I2, hlow2, Z2, hz2, R2⟩ := filter_runQR87 E B2 5401 5391 5479 5606 228 28 5397 b2_ok
    (loop2R87 C) (ent2R87 C) (P + 22648) mem4 hm4 ((P + 24504) + r1 + 32) (160 - r1) 28 (by qo) (Nat.le_refl _) (by qo)
    (by rw [eS2m, eS2 _ (by qo)]; exact hl2) 4975 (C.jd 4975 (by wq))
    (M4c :: sw :: M8f :: M3f :: fw :: 128 :: (P + 22648) :: 1 :: (P + 1088) :: (P + 832) :: 164 :: hp :: S) 136 out
    (fun r w => ZInv K4 ((P + 24504) + r1 + 32) (96 - r1) 28 228
      (accepted 28 228 (lst (fun t => K4 ((P + 24504) + r1 + 32 + t)) 0 (96 - r1))) r w)
    (fun r w mm I Z hF => zinv_step87 B2 228 28 b2_ok K4 ((P + 24504) + r1 + 32) (160 - r1) (96 - r1) 28 _ _ r w mm hg4
      (by rw [← eK4] at I; exact I) Z hF)
    (by rw [← clampM_word (P + 22648) mem4 _ (by qo), ← eK4]
        exact zinv_init K4 hK4 ((P + 24504) + r1 + 32) (96 - r1) 28 228 hg4)
  rw [← eK4, eS2m] at I2
  have hb2 := (flg_zero B2 w2 I2.wlt b2_ok.hi).mp hz2
  have hr2 : 28 ≤ 160 - r1 - r2 := linv87_len K4 ((P + 24504) + r1 + 32) (160 - r1) 28 228 _ r2 w2 (clampM (P + 22648) mem5)
    (by rw [eS2 _ (by qo)]; exact hl2) I2
  -- the cursor lies beyond the place that 60 draws within the candidates would leave
  have hrr : 69 ≤ r1 + r2 := by
    apply Classical.byContradiction
    intro c
    apply hno
    have e2 := accepted_take (pend K4 ((P + 24504) + r1 + 32) r2 w2) 28 0 228 0 (96 - r1 - r2 - 28) (fun t ht => by
      show (if 0 + t < 32 then bt (0 + t) w2 else _) ≤ 228 + t
      rw [if_pos (by qo), Nat.zero_add]
      have := hb2 t (by qo)
      rw [b2_ok.lo t ht] at this; exact this)
    rw [show 28 + 0 = 28 from rfl, show 28 + (96 - r1 - r2 - 28) = 96 - r1 - r2 by qo, Z2.acc, accepted_zero,
      List.append_nil, eS2 _ (by qo)] at e2
    have sp := split32_87 K2 (P + 24504) r1 w1 128 (by qo) hb1
    rw [Z1.acc, show 128 - r1 - 32 = 96 - r1 by qo] at sp
    rw [sp, List.length_append, lst_length, e2, lst_length]
  have hm5 : ∀ a, (P + 22648) ≤ a → mem5 a < 256 := fun a ha => by
    have := I2.bytes a; rw [clampM_hi (P + 22648) mem5 a ha] at this; exact this
  replace s := run_trans s R2
  -- the last two words of the record, the refill test (taken), the refill branch
  replace s := run_trans s (qD E hp hh fw mx C P hP ((P + 24504) + r1 + 32 + r2) w2 sw S mem5 136 out
    (by rw [if_pos (by qo)]; decide))
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 (P + 24760) (wadd (wxor M3f w2) M4c)) (P + 24792)
    (SW87 (bt 4 sw) (bt 5 sw) (bt 6 sw) (bt 7 sw)) := ⟨_, rfl⟩
  have hm6 : ∀ a, (P + 22648) ≤ a → mem6 a < 256 := by
    rw [em6]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm5)
  refine ⟨mstore mem6 (P + 24664) 64, ?_, mstore_lt_hi _ _ _ _ hm6, ?_⟩
  · intro a ha
    rw [mstore_out _ _ _ _ (Or.inl (by qo)), em6, mstore_out _ _ _ _ (Or.inl (by qo)),
      mstore_out _ _ _ _ (Or.inl (by qo)), hlow2 a (by qo), em4,
      mstore_out _ _ _ _ (Or.inl (by qo)), mstore_out _ _ _ _ (Or.inl (by qo)), hlow1 a (by qo), em2,
      wm_out _ _ _ _ (Or.inl (by qo))]
  · rw [em6]; exact s

end

end L20e
