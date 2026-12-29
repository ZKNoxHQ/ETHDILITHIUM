/- SPDX-License-Identifier: MIT
   L20c: the challenge stage of the generic ML-DSA-65 verifier when the first block does not supply the 49 draws,
   from pc 2417 to the entry of the refill routine (4151), with the free pointer bs symbolic (L12i/Pre.lean is
   bs = 258). -/
import L20c.Stage
import MLDSA.KS.Rec.Refill

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L12 L12g
open MLDSA.KS.Rec (flg nxt LInv BOK B1 B2 b1_ok b2_ok lst lst_congr lst_of_list bt_wordAt pend linv_len
  flg_zero accepted_take accepted_zero lst_length accepted_zeros ZInv zinv_step zinv_init split24 bt_lt
  wordAt_lt mstore_in mstore_out getD_drop M3a M4a M3b M4b M8 C0 C1 C2 C3)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Q (wm_in wm_out)
open L12i

section
variable {E : Env3} {hp hh fw mx : Nat} {bs : Nat}

/-- **The challenge stage before the refill**, from pc 2417 to the entry of the refill routine at 4151. -/
theorem stage_pre65P (C : VCode65 E hp hh fw mx) (hbs : bs < 3 * 2^30) (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (x4 x5 x6 x7 : Nat) (R : List Nat) (mem : Nat → Nat) (out : List Nat)
    (hlen : out.length = 136) (hmem : ∀ a, bs + 16232 ≤ a → mem a < 256)
    (hstr : ∀ j, j < 136 → mem ((bs + 18080) + j) = out.getD j 0) (hno : (accepted 49 207 (out.drop 8)).length ≠ 49) :
    ∃ M : Nat → Nat, (∀ a, a < (bs + 18088) → M a = mem a) ∧ (∀ a, bs + 16232 ≤ a → M a < 256) ∧
      Run E ⟨2417, 1 :: (bs + 18080) :: fw :: 128 :: (bs + 16232) :: 0 :: x4 :: x5 :: x6 :: x7 :: R, mem, 136⟩ out
        ⟨4151, (bs + 16232) :: x7 :: (bs + 18248) :: 0xbdf :: fw :: 0x800 :: (bs + 16232) :: 0xc08 :: x4 :: x5 :: x6 :: x7 :: R, M, 136⟩
        out := by
  -- to the first filter
  have s := run_segV C 2417 s2417 2 k2417 2419 rfl (1 :: (bs + 18080) :: fw :: 128 :: (bs + 16232) :: 0 :: x4 :: x5 :: x6 :: x7 :: R)
    mem 136 out (136 :: 1 :: (bs + 18080) :: fw :: 128 :: (bs + 16232) :: 0 :: x4 :: x5 :: x6 :: x7 :: R) mem (r2417 E _ _)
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
  have hgz : ∀ t, 128 ≤ t → t < 192 → mem2 ((bs + 18088) + t) = 0 := by
    intro t h1 h2
    rw [em2, wm_in _ _ _ _ (by omega) (by simp only [List.length_map, List.length_range]; omega)]
    have e : ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD ((bs + 18088) + t - (bs + 18216)) 0 =
        (E.toEnv.cd (E.cdsize + ((bs + 18088) + t - (bs + 18216)))).toNat := by
      rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
      rfl
    rw [e, cdz _ (by omega)]
    rfl
  -- the clamped memory of the filters
  obtain ⟨K2, eK2⟩ : ∃ x, x = clampM (bs + 16232) mem2 := ⟨_, rfl⟩
  have hK2 : ∀ a, K2 a < 256 := by rw [eK2]; exact clampM_lt (bs + 16232) mem2 hm2
  have hgzK : ∀ t, 128 ≤ t → t < 192 → K2 ((bs + 18088) + t) = 0 := fun t h1 h2 => by
    rw [eK2, clampM_hi _ _ _ (by omega)]; exact hgz t h1 h2
  have eS : lst (fun t => K2 ((bs + 18088) + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show K2 ((bs + 18088) + (0 + t)) = _
    rw [eK2, clampM_hi _ _ _ (by omega), getD_drop, show (bs + 18088) + (0 + t) = (bs + 18080) + (8 + t) by omega,
      hstr2 _ (by omega)]
  have eSm : lst (fun t => mem2 ((bs + 18088) + t)) 0 192 = lst (fun t => K2 ((bs + 18088) + t)) 0 192 := by
    apply lst_congr; intro t _ _; show mem2 _ = K2 _; rw [eK2, clampM_hi _ _ _ (by omega)]
  have hA : (accepted 49 207 (lst (fun t => mem2 ((bs + 18088) + t)) 0 192)).length = 49 := by
    rw [eSm]
    exact accepted_zeros (fun t => K2 ((bs + 18088) + t)) 128 49 207 0 (by dw) (fun t h1 h2 => by
      show K2 ((bs + 18088) + (0 + t)) = 0
      rw [Nat.zero_add]; exact hgzK t h1 h2)
  -- the first filter
  obtain ⟨r1, w1, mem3, I1, hlow1, Z1, hz1, R1⟩ := filter_runQR E B1 3541 3800 3619 3746 207 3537 b1_ok (loop1R C)
    (ent1R C) (bs + 16232) mem2 hm2 (bs + 18088) 192 49 (by omega) (by dw) (by omega) hA 3207 (C.jd 3207 (by dw))
    (M4a :: M3a :: 24 :: 0xd19 :: M4b :: sw :: M3b :: fw :: 128 :: (bs + 16232) :: 1 :: x4 :: x5 :: x6 :: x7 :: R) 136 out
    (fun r w => ZInv K2 (bs + 18088) 128 49 207 (accepted 49 207 (lst (fun t => K2 ((bs + 18088) + t)) 0 128)) r w)
    (fun r w mm I Z hF => zinv_step B1 207 b1_ok K2 (bs + 18088) 192 128 49 _ _ r w mm
      (fun t a b => hgzK t a (by omega)) (by rw [← eK2] at I; exact I) Z hF)
    (by rw [← clampM_word (bs + 16232) mem2 (bs + 18088) (by omega), ← eK2]
        exact zinv_init K2 hK2 (bs + 18088) 128 49 207 (fun t a b => hgzK t a (by omega)))
  rw [← eK2, eSm] at I1
  rw [eS] at Z1
  have hb1 := (flg_zero B1 w1 I1.wlt b1_ok.hi).mp hz1
  have hA' : (accepted 49 207 (lst (fun t => K2 ((bs + 18088) + t)) 0 192)).length = 49 := by rw [← eSm]; exact hA
  have hr1 : r1 + 49 ≤ 192 := by
    have := linv_len K2 (bs + 18088) 192 49 207 _ r1 w1 (clampM (bs + 16232) mem3) hA' I1
    omega
  have hr1z : r1 ≤ 128 := Z1.le
  have sp1 := split24 K2 (bs + 18088) r1 w1 (clampM (bs + 16232) mem3) 192 (by omega) I1.near I1.far hb1
  rw [I1.acc] at sp1
  have hl2 : (accepted 25 231 (lst (fun t => clampM (bs + 16232) mem3 ((bs + 18088) + r1 + 24 + t)) 0 (168 - r1))).length = 25 := by
    have := congrArg List.length sp1
    rw [hA', List.length_append, lst_length, show 192 - r1 - 24 = 168 - r1 by omega] at this
    omega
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
  replace s : Run E ⟨2417, 1 :: (bs + 18080) :: fw :: 128 :: (bs + 16232) :: 0 :: x4 :: x5 :: x6 :: x7 :: R, mem, 136⟩ out
    ⟨3352, 0xede :: ((bs + 18088) + r1 + 24) :: 0xd19 :: M4b :: sw :: M3b :: fw :: 128 :: (bs + 16232) :: 1 :: x4 :: x5 :: x6 ::
      x7 :: R, mem4, 136⟩ out := by rw [em4]; exact s
  replace s := run_trans s (run_jump E 3352 3806 _ _ _ _ (C.byte 3352 86 (by decide +kernel)) (C.jd 3806 (by dw)))
  have e43 : ∀ a, a < (bs + 18280) → mem4 a = mem3 a := by
    intro a ha
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))]
  obtain ⟨K4, eK4⟩ : ∃ x, x = clampM (bs + 16232) mem4 := ⟨_, rfl⟩
  have hK4 : ∀ a, K4 a < 256 := by rw [eK4]; exact clampM_lt (bs + 16232) mem4 hm4
  have eS2 : ∀ len, (bs + 18088) + r1 + 24 + len ≤ (bs + 18280) →
      lst (fun t => K4 ((bs + 18088) + r1 + 24 + t)) 0 len = lst (fun t => clampM (bs + 16232) mem3 ((bs + 18088) + r1 + 24 + t)) 0 len := by
    intro len hl
    apply lst_congr
    intro t _ ht
    show K4 _ = clampM (bs + 16232) mem3 _
    rw [eK4, clampM_hi _ _ _ (by omega), clampM_hi _ _ _ (by omega), e43 _ (by omega)]
  have eS2m : lst (fun t => mem4 ((bs + 18088) + r1 + 24 + t)) 0 (168 - r1) =
      lst (fun t => K4 ((bs + 18088) + r1 + 24 + t)) 0 (168 - r1) := by
    apply lst_congr; intro t _ _; show mem4 _ = K4 _; rw [eK4, clampM_hi _ _ _ (by omega)]
  -- the zeros after the candidates, as the second filter reads them
  have hg3 : ∀ a, (bs + 18088) + r1 + 24 ≤ a → (bs + 18216) ≤ a → a < (bs + 18280) → clampM (bs + 16232) mem3 a = 0 := by
    intro a a1 a2 a3
    by_cases hw : a < (bs + 18088) + r1 + 32
    · have := I1.near (a - ((bs + 18088) + r1)) (by omega) (by omega)
      rw [show (bs + 18088) + r1 + (a - ((bs + 18088) + r1)) = a by omega] at this
      rw [this]
      exact Z1.zero _ (by omega) (by omega)
    · rw [I1.far a (by omega)]
      have := hgzK (a - (bs + 18088)) (by omega) (by omega)
      rw [show (bs + 18088) + (a - (bs + 18088)) = a by omega] at this
      exact this
  have hg4 : ∀ t, 104 - r1 ≤ t → t < 104 - r1 + 32 → K4 ((bs + 18088) + r1 + 24 + t) = 0 := by
    intro t a1 a2
    rw [eK4, clampM_hi _ _ _ (by omega), e43 _ (by omega), ← clampM_hi (bs + 16232) mem3 _ (by omega)]
    exact hg3 _ (by omega) (by omega) (by omega)
  obtain ⟨r2, w2, mem5, I2, hlow2, Z2, hz2, R2⟩ := filter_runQR E B2 3810 3800 3888 4015 231 3806 b2_ok (loop2R C)
    (ent2R C) (bs + 16232) mem4 hm4 ((bs + 18088) + r1 + 24) (168 - r1) 25 (by omega) (by dw) (by omega)
    (by rw [eS2m, eS2 _ (by omega)]; exact hl2) 3353 (C.jd 3353 (by dw))
    (M4b :: sw :: M3b :: fw :: 128 :: (bs + 16232) :: 1 :: x4 :: x5 :: x6 :: x7 :: R) 136 out
    (fun r w => ZInv K4 ((bs + 18088) + r1 + 24) (104 - r1) 25 231
      (accepted 25 231 (lst (fun t => K4 ((bs + 18088) + r1 + 24 + t)) 0 (104 - r1))) r w)
    (fun r w mm I Z hF => zinv_step B2 231 b2_ok K4 ((bs + 18088) + r1 + 24) (168 - r1) (104 - r1) 25 _ _ r w mm hg4
      (by rw [← eK4] at I; exact I) Z hF)
    (by rw [← clampM_word (bs + 16232) mem4 _ (by omega), ← eK4]
        exact zinv_init K4 hK4 ((bs + 18088) + r1 + 24) (104 - r1) 25 231 hg4)
  rw [← eK4, eS2m] at I2
  have hb2 := (flg_zero B2 w2 I2.wlt b2_ok.hi).mp hz2
  have hr2 : 25 ≤ 168 - r1 - r2 := linv_len K4 ((bs + 18088) + r1 + 24) (168 - r1) 25 231 _ r2 w2 (clampM (bs + 16232) mem5)
    (by rw [eS2 _ (by omega)]; exact hl2) I2
  -- the cursor lies beyond the place that 49 draws within the candidates would leave
  have hrr : 80 ≤ r1 + r2 := by
    apply Classical.byContradiction
    intro c
    apply hno
    have e2 := accepted_take (pend K4 ((bs + 18088) + r1 + 24) r2 w2) 25 0 231 0 (104 - r1 - r2 - 25) (fun t ht => by
      show (if 0 + t < 32 then bt (0 + t) w2 else _) ≤ 231 + t
      rw [if_pos (by omega), Nat.zero_add]
      have := hb2 t (by omega)
      by_cases h : t < 24
      · rw [b2_ok.lo t h] at this; exact this
      · have := bt_lt t w2; omega)
    rw [show 25 + 0 = 25 from rfl, show 25 + (104 - r1 - r2 - 25) = 104 - r1 - r2 by omega, Z2.acc, accepted_zero,
      List.append_nil, eS2 _ (by omega)] at e2
    have sp := split24 K2 (bs + 18088) r1 w1 (clampM (bs + 16232) mem3) 128 (by omega) I1.near I1.far hb1
    rw [Z1.acc, show 128 - r1 - 24 = 104 - r1 by omega] at sp
    rw [sp, List.length_append, lst_length, e2, lst_length]
  have hm5 : ∀ a, bs + 16232 ≤ a → mem5 a < 256 := fun a ha => by
    have := I2.bytes a; rw [clampM_hi (bs + 16232) mem5 a ha] at this; exact this
  replace s := run_trans s R2
  -- the last two words of the record, the tests, the refill branch
  replace s := run_trans s (run_jumpdest E 3353 3354 rfl _ _ _ _ (C.byte 3353 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 3354 s3354 169 k3354 3523 rfl _ _ _ _ _ _ (r3354 E _ _ _ _ _ _ _ _ _ _ _))
  rw [show wadd (bs + 16232) 0x840 = (bs + 18344) by dw, show wadd (bs + 16232) 0x860 = (bs + 18376) by dw,
    show wadd (bs + 16232) 0x7a7 = (bs + 18191) by dw, if_pos (show (bs + 18191) < (bs + 18088) + r1 + 24 + r2 by omega)] at s
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 (bs + 18344) (wadd (wxor M3b w2) M4b)) (bs + 18376)
    (wor (wand (wor (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) (wmul (bt 5 sw) C2)) M8) (wand (wshr 141 sw) C3)) :=
    ⟨_, rfl⟩
  have hm6 : ∀ a, bs + 16232 ≤ a → mem6 a < 256 := by
    rw [em6]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm5)
  replace s : Run E ⟨2417, 1 :: (bs + 18080) :: fw :: 128 :: (bs + 16232) :: 0 :: x4 :: x5 :: x6 :: x7 :: R, mem, 136⟩ out
    ⟨3523, 0x97c :: 0 :: 1 :: fw :: 128 :: (bs + 16232) :: 1 :: x4 :: x5 :: x6 :: x7 :: R, mem6, 136⟩ out := by
    rw [em6]; exact s
  replace s := run_trans s (run_jump E 3523 2428 _ _ _ _ (C.byte 3523 86 (by decide +kernel)) (C.jd 2428 (by dw)))
  replace s := run_trans s (run_jumpdest E 2428 2429 rfl _ _ _ _ (C.byte 2428 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 2429 s2429 5 k2429 2434 rfl _ _ _ _ _ _ (r2429 E _ _ _ _))
  replace s := run_trans s (run_jumpi_no E 2434 2435 rfl _ _ _ _ _ _ (C.byte 2434 87 (by decide +kernel)) rfl)
  replace s := run_trans s (run_segV C 2435 s2435 7 k2435 2442 rfl _ _ _ _ _ _ (r2435 E _ _ _ _ _ _))
  replace s := run_trans s (run_jumpi_yes E 2442 3014 1 _ _ _ _ (C.byte 2442 87 (by decide +kernel)) (by dw)
    (C.jd 3014 (by dw)))
  replace s := run_trans s (run_jumpdest E 3014 3015 rfl _ _ _ _ (C.byte 3014 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 3015 s3015 23 k3015 3038 rfl _ _ _ _ _ _ (r3015 E _ _ _ _ _ _ _ _ _ _))
  rw [show wadd (bs + 16232) 0x7e0 = (bs + 18248) by dw] at s
  replace s := run_trans s (run_jump E 3038 4151 _ _ _ _ (C.byte 3038 86 (by decide +kernel)) (C.jd 4151 (by dw)))
  refine ⟨mstore mem6 (bs + 18248) 64, ?_, mstore_lt_hi _ _ _ _ hm6, s⟩
  intro a ha
  rw [mstore_out _ _ _ _ (Or.inl (by omega)), em6, mstore_out _ _ _ _ (Or.inl (by omega)),
    mstore_out _ _ _ _ (Or.inl (by omega)), hlow2 a (by omega), em4,
    mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow1 a (by omega), em2,
    wm_out _ _ _ _ (Or.inl (by omega))]

end

end L20c
