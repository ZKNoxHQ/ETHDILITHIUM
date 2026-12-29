/- SPDX-License-Identifier: MIT
   L20c: the challenge stage of the generic ML-DSA-65 verifier when the first SHAKE256 block supplies the 49 draws,
   with the free pointer bs symbolic (L12i/Stage.lean is bs = 258; slot = bs + 16232): from pc 2417 (the helper
   answered 136 bytes at slot + 1848) through the two filter loops to the forward call at 2451 on the 128-byte
   draw record at slot + 2048. -/
import L12i.Stage
import L20c.Base

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L12 L12g
open MLDSA.KS.Rec (flg nxt LInv BOK B1 B2 b1_ok b2_ok batch1 batch2 record_ok lst lst_congr lst_of_list bt_wordAt
  wordAt_lt mstore_in mstore_out cdOfL_toNat getD_drop sgnOf M3a M4a M3b M4b M8 C0 C1 C2 C3)
open MLDSA.KS.Dec (bt accepted DrawOK drawC)
open MLDSA.KS.Q (wm_in wm_out rm_length rm_getD cdOfL)
open L12i

section
variable {E : Env3} {hp hh fw mx : Nat} {bs : Nat}

/-- **The challenge stage on the first block**, from pc 2417 to the forward call at 2451. -/
theorem stage1P (C : VCode65 E hp hh fw mx) (hbs : bs < 3 * 2^30) (R : List Nat) (mem : Nat → Nat) (out : List Nat)
    (hlen : out.length = 136) (hbytes : ∀ v ∈ out, v < 256) (hmem : ∀ a, bs + 16232 ≤ a → mem a < 256)
    (hstr : ∀ j, j < 136 → mem ((bs + 18080) + j) = out.getD j 0) (hno : (accepted 49 207 (out.drop 8)).length = 49) :
    ∃ M7 : Nat → Nat, RecOK65 (readMem M7 (bs + 18280) 128) out ∧ (∀ a, a < (bs + 18088) → M7 a = mem a) ∧
      (∀ a, bs + 16232 ≤ a → M7 a < 256) ∧
      Run E ⟨2417, 1 :: (bs + 18080) :: fw :: 128 :: (bs + 16232) :: 0 :: R, mem, 136⟩ out
        ⟨2451, E.toEnv.gas :: fw :: (bs + 18280) :: 128 :: (bs + 16232) :: 0xc08 :: R, M7, 136⟩ out := by
  -- to the first filter
  have s := run_segV C 2417 s2417 2 k2417 2419 rfl (1 :: (bs + 18080) :: fw :: 128 :: (bs + 16232) :: 0 :: R) mem 136 out
    (136 :: 1 :: (bs + 18080) :: fw :: 128 :: (bs + 16232) :: 0 :: R) mem (r2417 E _ _)
  replace s := run_trans s (run_rdsize E 2419 2420 rfl _ _ _ _ (C.byte 2419 61 (by decide +kernel)))
  replace s := run_trans s (run_segV C 2420 s2420 7 k2420 2427 rfl _ _ _ _ _ _ (r2420 E _ _ _ _ _ _))
  rw [show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by dw] at s
  replace s := run_trans s (run_jumpi_yes E 2427 3044 1 _ _ _ _ (C.byte 2427 87 (by decide +kernel)) (by dw)
    (C.jd 3044 (by dw)))
  replace s := run_trans s (run_jumpdest E 3044 3045 rfl _ _ _ _ (C.byte 3044 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 3045 s3045 161 k3045 3206 rfl _ _ _ _ _ _ (r3045 E _ _ _ _ _ _ _ _))
  rw [show wadd (bs + 16232) 0x740 = (bs + 18088) by dw, show wadd (bs + 16232) 0x7c0 = (bs + 18216) by dw] at s
  obtain ⟨mem2, em2⟩ : ∃ x, x = writeMem mem (bs + 18216) ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) :=
    ⟨_, rfl⟩
  rw [← em2] at s
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 (bs + 18080) := ⟨_, rfl⟩
  rw [← esw] at s
  replace s := run_trans s (run_jump E 3206 3537 _ _ _ _ (C.byte 3206 86 (by decide +kernel)) (C.jd 3537 (by dw)))
  have hm2 : ∀ a, bs + 16232 ≤ a → mem2 a < 256 := by
    intro a ha
    rw [em2]
    by_cases h : (bs + 18216) ≤ a ∧ a < (bs + 18216) + 64
    · rw [wm_in _ _ _ _ h.1 (by simp; omega)]
      simp only [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (show a - (bs + 18216) < 64 by omega),
        Option.map_some, Option.getD_some]
      exact UInt8.toNat_lt _
    · rw [wm_out _ _ _ _ (by simp; omega)]; exact hmem a ha
  have hstr2 : ∀ j, j < 136 → mem2 ((bs + 18080) + j) = out.getD j 0 := by
    intro j hj
    rw [em2, wm_out _ _ _ _ (Or.inl (by omega)), hstr j hj]
  have eS : lst (fun t => mem2 ((bs + 18088) + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 ((bs + 18088) + (0 + t)) = _
    rw [getD_drop, show (bs + 18088) + (0 + t) = (bs + 18080) + (8 + t) by omega, hstr2 _ (by omega)]
  -- the first filter
  obtain ⟨r1, w1, mem3, I1, hlow1, hz1, R1⟩ := filter_runR E B1 3541 3800 3619 3746 207 3537 b1_ok (loop1R C) (ent1R C)
    (bs + 16232) mem2 hm2 (bs + 18088) 128 49 (by omega) (by dw) (by omega) (by rw [eS]; exact hno) 3207 (C.jd 3207 (by dw))
    (M4a :: M3a :: 24 :: 0xd19 :: M4b :: sw :: M3b :: fw :: 128 :: (bs + 16232) :: 1 :: R) 136 out
  rw [eS] at I1
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1 (clampM (bs + 16232) mem2) (bs + 18088) r1 w1 (clampM (bs + 16232) mem3) _ hno I1 hz1
  have hm3 : ∀ a, bs + 16232 ≤ a → mem3 a < 256 := fun a ha => by
    have := I1.bytes a; rw [clampM_hi (bs + 16232) mem3 a ha] at this; exact this
  replace s := run_trans s R1
  -- the first two words of the record, the second filter
  replace s := run_trans s (run_jumpdest E 3207 3208 rfl _ _ _ _ (C.byte 3207 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 3208 s3208 144 k3208 3352 rfl _ _ _ _ _ _
    (r3208 E _ _ _ _ _ _ _ _ _ _ _ _ _ _))
  rw [show wadd ((bs + 18088) + r1) 24 = (bs + 18088) + r1 + 24 from MLDSA.KS.Rec.wadd_small _ _ (by omega),
    show wadd (bs + 16232) 0x800 = (bs + 18280) by dw, show wadd (bs + 16232) 0x820 = (bs + 18312) by dw] at s
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 (bs + 18280) (wadd (wxor M3a w1) M4a)) (bs + 18312)
    (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := ⟨_, rfl⟩
  have hm4 : ∀ a, bs + 16232 ≤ a → mem4 a < 256 := by
    rw [em4]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm3)
  replace s : Run E ⟨2417, 1 :: (bs + 18080) :: fw :: 128 :: (bs + 16232) :: 0 :: R, mem, 136⟩ out ⟨3352, 0xede :: ((bs + 18088) + r1 + 24) :: 0xd19 :: M4b :: sw :: M3b :: fw :: 128 :: (bs + 16232) :: 1 :: R,
    mem4, 136⟩ out := by rw [em4]; exact s
  replace s := run_trans s (run_jump E 3352 3806 _ _ _ _ (C.byte 3352 86 (by decide +kernel)) (C.jd 3806 (by dw)))
  have eS2 : lst (fun t => mem4 ((bs + 18088) + r1 + 24 + t)) 0 (104 - r1) =
      lst (fun t => clampM (bs + 16232) mem3 ((bs + 18088) + r1 + 24 + t)) 0 (104 - r1) := by
    apply lst_congr
    intro t _ ht
    show mem4 ((bs + 18088) + r1 + 24 + t) = clampM (bs + 16232) mem3 ((bs + 18088) + r1 + 24 + t)
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      clampM_hi _ _ _ (by omega)]
  obtain ⟨r2, w2, mem5, I2, hlow2, hz2, R2⟩ := filter_runR E B2 3810 3800 3888 4015 231 3806 b2_ok (loop2R C) (ent2R C)
    (bs + 16232) mem4 hm4 ((bs + 18088) + r1 + 24) (104 - r1) 25 (by omega) (by dw) (by omega) (by rw [eS2]; exact hl2) 3353
    (C.jd 3353 (by dw)) (M4b :: sw :: M3b :: fw :: 128 :: (bs + 16232) :: 1 :: R) 136 out
  rw [eS2] at I2
  obtain ⟨hr2, hb2, hA2'⟩ := batch2 (clampM (bs + 16232) mem4) ((bs + 18088) + r1 + 24) (104 - r1) r2 w2 (clampM (bs + 16232) mem5) _ hl2
    I2 hz2
  have hm5 : ∀ a, bs + 16232 ≤ a → mem5 a < 256 := fun a ha => by
    have := I2.bytes a; rw [clampM_hi (bs + 16232) mem5 a ha] at this; exact this
  replace s := run_trans s R2
  -- the last two words of the record, the tests, the arguments of the call
  replace s := run_trans s (run_jumpdest E 3353 3354 rfl _ _ _ _ (C.byte 3353 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 3354 s3354 169 k3354 3523 rfl _ _ _ _ _ _ (r3354 E _ _ _ _ _ _ _ _ _ _ _))
  rw [show wadd (bs + 16232) 0x840 = (bs + 18344) by dw, show wadd (bs + 16232) 0x860 = (bs + 18376) by dw,
    show wadd (bs + 16232) 0x7a7 = (bs + 18191) by dw, if_neg (show ¬ (bs + 18191) < (bs + 18088) + r1 + 24 + r2 by omega)] at s
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 (bs + 18344) (wadd (wxor M3b w2) M4b)) (bs + 18376)
    (wor (wand (wor (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) (wmul (bt 5 sw) C2)) M8) (wand (wshr 141 sw) C3)) :=
    ⟨_, rfl⟩
  have hm6 : ∀ a, bs + 16232 ≤ a → mem6 a < 256 := by
    rw [em6]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm5)
  replace s : Run E ⟨2417, 1 :: (bs + 18080) :: fw :: 128 :: (bs + 16232) :: 0 :: R, mem, 136⟩ out ⟨3523, 0x97c :: 0 :: 1 :: fw :: 128 :: (bs + 16232) :: 0 :: R, mem6, 136⟩ out := by rw [em6]; exact s
  replace s := run_trans s (run_jump E 3523 2428 _ _ _ _ (C.byte 3523 86 (by decide +kernel)) (C.jd 2428 (by dw)))
  replace s := run_trans s (run_jumpdest E 2428 2429 rfl _ _ _ _ (C.byte 2428 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 2429 s2429 5 k2429 2434 rfl _ _ _ _ _ _ (r2429 E _ _ _ _))
  replace s := run_trans s (run_jumpi_no E 2434 2435 rfl _ _ _ _ _ _ (C.byte 2434 87 (by decide +kernel)) rfl)
  replace s := run_trans s (run_segV C 2435 s2435 7 k2435 2442 rfl _ _ _ _ _ _ (r2435 E _ _ _ _ _ _))
  replace s := run_trans s (run_jumpi_no E 2442 2443 rfl _ _ _ _ _ _ (C.byte 2442 87 (by decide +kernel)) rfl)
  replace s := run_trans s (run_jumpdest E 2443 2444 rfl _ _ _ _ (C.byte 2443 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 2444 s2444 7 k2444 2451 rfl _ _ _ _ _ _ (r2444 E _ _ _ _ _))
  rw [show wadd (bs + 16232) 0x800 = (bs + 18280) by dw] at s
  refine ⟨mem6, ?_, ?_, hm6, s⟩
  · -- the record
    have hfar5 : ∀ a, (bs + 18280) ≤ a → mem5 a = mem4 a := fun a ha => by
      have := I2.far a (by omega)
      rw [clampM_hi _ _ _ (by omega), clampM_hi _ _ _ (by omega)] at this
      exact this
    have rec0 : ∀ j, j < 32 → mem6 ((bs + 18280) + j) = bt j (wadd (wxor M3a w1) M4a) := by
      intro j hj
      rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega),
        em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_in _ _ _ _ hj]
    have rec1 : ∀ j, j < 32 → mem6 ((bs + 18312) + j) =
        bt j (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := by
      intro j hj
      rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega),
        em4, mstore_in _ _ _ _ hj]
    have rec2 : ∀ j, j < 32 → mem6 ((bs + 18344) + j) = bt j (wadd (wxor M3b w2) M4b) := by
      intro j hj
      rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_in _ _ _ _ hj]
    have rec3 : ∀ j, j < 32 → mem6 ((bs + 18376) + j) =
        bt j (wor (wand (wor (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) (wmul (bt 5 sw) C2)) M8)
          (wand (wshr 141 sw) C3)) := by
      intro j hj
      rw [em6, mstore_in _ _ _ _ hj]
    have hsw : ∀ a, a < 8 → bt a sw = out.getD a 0 := by
      intro a ha
      rw [esw, ← clampM_word (bs + 16232) mem2 (bs + 18080) (by omega), bt_wordAt _ _ a (clampM_lt (bs + 16232) mem2 hm2) (by omega),
        clampM_hi _ _ _ (by omega), hstr2 a (by omega)]
    have hK : ∀ v ∈ readMem mem6 (bs + 18280) 128, v < 256 := rm_lt_hi mem6 (bs + 16232) (bs + 18280) 128 hm6 (by omega)
    have kb : ∀ x, x < 128 → (shCd (cdOfL (readMem mem6 (bs + 18280) 128)) (32 + x)).toNat = mem6 ((bs + 18280) + x) := by
      intro x hx
      show (if 32 + x < 32 then (0 : UInt8) else cdOfL (readMem mem6 (bs + 18280) 128) (32 + x - 32)).toNat = _
      rw [if_neg (by omega), show 32 + x - 32 = x by omega, cdOfL_toNat _ hK, rm_getD _ _ _ _ hx]
    refine ⟨rm_length _ _ _, hK, ?_⟩
    refine record_ok _ out w1 w2 sw hbytes I1.wlt I2.wlt hsw _ hA1 (fun i hi => by rw [hA2 i hi, hA2' i hi]) hb1 hb2
      ?_ ?_ ?_ ?_
    · intro i hi
      rw [kb i (by omega), rec0 i (by omega)]
    · intro i hi
      rw [show 64 + i = 32 + (32 + i) by omega, kb _ (by omega), show (bs + 18280) + (32 + i) = (bs + 18312) + i by omega,
        rec1 i (by omega)]
    · intro i hi
      rw [show 96 + i = 32 + (64 + i) by omega, kb _ (by omega), show (bs + 18280) + (64 + i) = (bs + 18344) + i by omega,
        rec2 i (by omega)]
    · intro i hi
      rw [show 128 + i = 32 + (96 + i) by omega, kb _ (by omega), show (bs + 18280) + (96 + i) = (bs + 18376) + i by omega,
        rec3 i (by omega)]
  · -- the memory below the stream
    intro a ha
    rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow2 a (by omega), em4,
      mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow1 a (by omega), em2,
      wm_out _ _ _ _ (Or.inl (by omega))]

end

end L20c
