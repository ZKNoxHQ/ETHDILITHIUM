/- SPDX-License-Identifier: MIT
   L20d: the challenge stage of the generic ML-DSA-44 verifier when the first SHAKE256 block supplies the 39 draws,
   for any slot s (L17e/Stage.lean is the case s = 13410 of the digest entry; the context entry's slot is
   P + 13152 for the free pointer P = 226 + |ctx| + |m| of `_verifyTranscript`). The helper's answer is at s + 1848,
   the draw record at s + 2048 (128 bytes), the forward kernel's answer at s. -/
import L17e.Stage
import L20d.RMem

set_option autoImplicit false

namespace L20d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L17a L17e.I
open L16d.Loop (LoopR clampM clampM_hi clampM_lt clampM_mstore clampM_word filter_runQR filter_runR)
open L12g (KFrame RetAns ans_of_reach3)
open L12i (shCd rm_lt_hi mstore_lt_hi)
open MLDSA.KS.R44 (B1 B2 b1_ok b2_ok batch1_44 batch2_44 record_ok44 M3f M4c M8b BOKc)
open MLDSA.KS.Rec (flg nxt LInv lst lst_congr lst_of_list bt_wordAt wordAt_lt mstore_in mstore_out cdOfL_toNat
  getD_drop sgnOf M4a M8 C0 C1 C2)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.L5e (DrawOK44)
open MLDSA.KS.Q (wm_in wm_out rm_length rm_getD cdOfL)
open L17e (RecOK44g fwd_draw_call loop1R loop2R ent1R ent2R guard_bytes)
open L20d.J (wa wn)

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- From pc 1969 to the first filter (2923): the size test, the zero guard (64 bytes of calldata past its end at
    (s + 1984)) and the sign word. -/
theorem to_filter1 (C : VCode44 E hp hh fw mx) (sl : Nat) (hs : sl + 2^20 < 2^32) (R : List Nat) (mem : Nat → Nat) (out : List Nat) :
    Run E ⟨1969, 1 :: (sl + 1848) :: fw :: 128 :: sl :: 0 :: R, mem, 136⟩ out
      ⟨2923, (sl + 1856) :: 0xa6a :: M4a :: M3f :: 24 :: 0xafc :: M4c ::
        wordAt (writeMem mem (sl + 1984) ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) (sl + 1848) ::
        M8b :: M3f :: fw :: 128 :: sl :: 1 :: R,
        writeMem mem (sl + 1984) ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), 136⟩ out := by
  have s := run_segV44 C 1969 s1969 2 k1969 1971 rfl (1 :: (sl + 1848) :: fw :: 128 :: sl :: 0 :: R) mem 136 out
    (136 :: 1 :: (sl + 1848) :: fw :: 128 :: sl :: 0 :: R) mem (r1969 E _ _)
  replace s := run_trans s (run_rdsize E 1971 1972 rfl _ _ _ _ (C.byte 1971 61 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 1972 s1972 7 k1972 1979 rfl _ _ _ _ _ _ (r1972 E _ _ _ _ _ _))
  rw [show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by decide] at s
  replace s := run_trans s (run_jumpi_yes E 1979 2501 1 _ _ _ _ (C.byte 1979 87 (by decide +kernel)) (by decide)
    (C.jd 2501 (by decide)))
  replace s := run_trans s (run_jumpdest E 2501 2502 rfl _ _ _ _ (C.byte 2501 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 2502 s2502 163 k2502 2665 rfl _ _ _ _ _ _ (r2502 E _ _ _ _ _ _ _ _))
  rw [show wadd sl 0x740 = (sl + 1856) from wa (by omega) (by omega), show wadd sl 0x7c0 = (sl + 1984) from wa (by omega) (by omega)] at s
  exact run_trans s (run_jump E 2665 2923 _ _ _ _ (C.byte 2665 86 (by decide +kernel)) (C.jd 2923 (by decide)))

/-- The memory after the zero guard holds bytes from sl on, and the answer at 15258. -/
theorem guard_mem (sl : Nat) (mem : Nat → Nat) (out : List Nat) (hmem : ∀ a, sl ≤ a → mem a < 256)
    (hstr : ∀ j, j < 136 → mem ((sl + 1848) + j) = out.getD j 0) (Z : List Nat) (hZ : Z.length = 64)
    (hZb : ∀ v ∈ Z, v < 256) :
    (∀ a, sl ≤ a → writeMem mem (sl + 1984) Z a < 256) ∧
      ∀ j, j < 136 → writeMem mem (sl + 1984) Z ((sl + 1848) + j) = out.getD j 0 := by
  refine ⟨L12i.wm_hi _ _ _ _ hmem (Or.inr hZb), ?_⟩
  intro j hj
  rw [wm_out _ _ _ _ (Or.inl (by omega)), hstr j hj]

/-- **The challenge stage on the first block**, from pc 1969 to the forward call at 2003. -/
theorem stage1 (C : VCode44 E hp hh fw mx) (sl : Nat) (hs : sl + 2^20 < 2^32) (R : List Nat) (mem : Nat → Nat) (out : List Nat)
    (hlen : out.length = 136) (hbytes : ∀ v ∈ out, v < 256) (hmem : ∀ a, sl ≤ a → mem a < 256)
    (hstr : ∀ j, j < 136 → mem ((sl + 1848) + j) = out.getD j 0) (hno : (accepted 39 217 (out.drop 8)).length = 39) :
    ∃ M7 : Nat → Nat, RecOK44g (readMem M7 (sl + 2048) 128) out ∧ (∀ a, a < (sl + 1856) → M7 a = mem a) ∧
      (∀ a, sl ≤ a → M7 a < 256) ∧
      Run E ⟨1969, 1 :: (sl + 1848) :: fw :: 128 :: sl :: 0 :: R, mem, 136⟩ out
        ⟨2003, E.toEnv.gas :: fw :: (sl + 2048) :: 128 :: sl :: 0xc08 :: R, M7, 136⟩ out := by
  have s := to_filter1 C sl hs R mem out
  obtain ⟨mem2, em2⟩ : ∃ x, x = writeMem mem (sl + 1984) ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) :=
    ⟨_, rfl⟩
  rw [← em2] at s
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 (sl + 1848) := ⟨_, rfl⟩
  rw [← esw] at s
  obtain ⟨hm2, hstr2⟩ := guard_mem sl mem out hmem hstr _ (by simp) (guard_bytes E)
  rw [← em2] at hm2 hstr2
  have eS : lst (fun t => mem2 ((sl + 1856) + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 ((sl + 1856) + (0 + t)) = _
    rw [getD_drop, show (sl + 1856) + (0 + t) = (sl + 1848) + (8 + t) by omega, hstr2 _ (by omega)]
  -- the first filter
  obtain ⟨r1, w1, mem3, I1, hlow1, hz1, R1⟩ := filter_runR E B1 2927 3186 3005 3132 217 2923 24 b1_ok (loop1R C)
    (ent1R C) sl mem2 hm2 (sl + 1856) 128 39 (by omega) (by decide) (by omega) (by rw [eS]; exact hno) 2666
    (C.jd 2666 (by decide)) (M4a :: M3f :: 24 :: 0xafc :: M4c :: sw :: M8b :: M3f :: fw :: 128 :: sl :: 1 :: R) 136 out
  rw [eS] at I1
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1_44 (clampM sl mem2) (sl + 1856) r1 w1 (clampM sl mem3) _ hno I1 hz1
  have hm3 : ∀ a, sl ≤ a → mem3 a < 256 := fun a ha => by
    have := I1.bytes a; rw [clampM_hi sl mem3 a ha] at this; exact this
  replace s := run_trans s R1
  -- the first two words of the record, the second filter
  replace s := run_trans s (run_jumpdest E 2666 2667 rfl _ _ _ _ (C.byte 2666 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 2667 s2667 144 k2667 2811 rfl _ _ _ _ _ _
    (r2667 E _ _ _ _ _ _ _ _ _ _ _ _ _ _ _))
  rw [show wadd ((sl + 1856) + r1) 24 = (sl + 1856) + r1 + 24 from MLDSA.KS.Rec.wadd_small _ _ (by omega),
    show wadd sl 0x800 = (sl + 2048) from wa (by omega) (by omega), show wadd sl 0x820 = (sl + 2080) from wa (by omega) (by omega)] at s
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 (sl + 2048) (wadd (wxor M3f w1) M4a)) (sl + 2080)
    (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := ⟨_, rfl⟩
  have hm4 : ∀ a, sl ≤ a → mem4 a < 256 := by
    rw [em4]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm3)
  replace s : Run E ⟨1969, 1 :: (sl + 1848) :: fw :: 128 :: sl :: 0 :: R, mem, 136⟩ out ⟨2811, 0xc78 ::
    ((sl + 1856) + r1 + 24) :: 0xafc :: M4c :: sw :: M8b :: M3f :: fw :: 128 :: sl :: 1 :: R, mem4, 136⟩ out := by
    rw [em4]; exact s
  replace s := run_trans s (run_jump E 2811 3192 _ _ _ _ (C.byte 2811 86 (by decide +kernel)) (C.jd 3192 (by decide)))
  have eS2 : lst (fun t => mem4 ((sl + 1856) + r1 + 24 + t)) 0 (104 - r1) =
      lst (fun t => clampM sl mem3 ((sl + 1856) + r1 + 24 + t)) 0 (104 - r1) := by
    apply lst_congr
    intro t _ ht
    show mem4 ((sl + 1856) + r1 + 24 + t) = clampM sl mem3 ((sl + 1856) + r1 + 24 + t)
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      clampM_hi _ _ _ (by omega)]
  obtain ⟨r2, w2, mem5, I2, hlow2, hz2, R2⟩ := filter_runR E B2 3196 3186 3274 3401 241 3192 15 b2_ok (loop2R C)
    (ent2R C) sl mem4 hm4 ((sl + 1856) + r1 + 24) (104 - r1) 15 (by omega) (by decide) (by omega)
    (by rw [eS2]; exact hl2) 2812 (C.jd 2812 (by decide)) (M4c :: sw :: M8b :: M3f :: fw :: 128 :: sl :: 1 :: R) 136 out
  rw [eS2] at I2
  obtain ⟨hr2, hb2, hA2'⟩ := batch2_44 (clampM sl mem4) ((sl + 1856) + r1 + 24) (104 - r1) r2 w2 (clampM sl mem5) _
    hl2 I2 hz2
  have hm5 : ∀ a, sl ≤ a → mem5 a < 256 := fun a ha => by
    have := I2.bytes a; rw [clampM_hi sl mem5 a ha] at this; exact this
  replace s := run_trans s R2
  -- the last two words of the record, the tests, the arguments of the call
  replace s := run_trans s (run_jumpdest E 2812 2813 rfl _ _ _ _ (C.byte 2812 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 2813 s2813 96 k2813 2909 rfl _ _ _ _ _ _ (r2813 E _ _ _ _ _ _ _ _ _ _ _ _))
  rw [show wadd sl 0x840 = (sl + 2112) from wa (by omega) (by omega), show wadd sl 0x860 = (sl + 2144) from wa (by omega) (by omega),
    show wadd sl 0x7b1 = (sl + 1969) from wa (by omega) (by omega), if_neg (show ¬ (sl + 1969) < (sl + 1856) + r1 + 24 + r2 by omega)] at s
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 (sl + 2112) (wadd (wxor M3f w2) M4c)) (sl + 2144)
    (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b) := ⟨_, rfl⟩
  have hm6 : ∀ a, sl ≤ a → mem6 a < 256 := by
    rw [em6]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm5)
  replace s : Run E ⟨1969, 1 :: (sl + 1848) :: fw :: 128 :: sl :: 0 :: R, mem, 136⟩ out
    ⟨2909, 0x7bc :: 0 :: 1 :: fw :: 128 :: sl :: 0 :: R, mem6, 136⟩ out := by rw [em6]; exact s
  replace s := run_trans s (run_jump E 2909 1980 _ _ _ _ (C.byte 2909 86 (by decide +kernel)) (C.jd 1980 (by decide)))
  replace s := run_trans s (run_jumpdest E 1980 1981 rfl _ _ _ _ (C.byte 1980 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 1981 s1981 5 k1981 1986 rfl _ _ _ _ _ _ (r1981 E _ _ _ _))
  replace s := run_trans s (run_jumpi_no E 1986 1987 rfl _ _ _ _ _ _ (C.byte 1986 87 (by decide +kernel)) rfl)
  replace s := run_trans s (run_segV44 C 1987 s1987 7 k1987 1994 rfl _ _ _ _ _ _ (r1987 E _ _ _ _ _ _))
  replace s := run_trans s (run_jumpi_no E 1994 1995 rfl _ _ _ _ _ _ (C.byte 1994 87 (by decide +kernel)) rfl)
  replace s := run_trans s (run_jumpdest E 1995 1996 rfl _ _ _ _ (C.byte 1995 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 1996 s1996 7 k1996 2003 rfl _ _ _ _ _ _ (r1996 E _ _ _ _ _))
  rw [show wadd sl 0x800 = (sl + 2048) from wa (by omega) (by omega)] at s
  refine ⟨mem6, ?_, ?_, hm6, s⟩
  · -- the record
    have hfar5 : ∀ a, (sl + 2048) ≤ a → mem5 a = mem4 a := fun a ha => by
      have := I2.far a (by omega)
      rw [clampM_hi _ _ _ (by omega), clampM_hi _ _ _ (by omega)] at this
      exact this
    have rec0 : ∀ j, j < 32 → mem6 ((sl + 2048) + j) = bt j (wadd (wxor M3f w1) M4a) := by
      intro j hj
      rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega),
        em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_in _ _ _ _ hj]
    have rec1 : ∀ j, j < 32 → mem6 ((sl + 2080) + j) =
        bt j (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := by
      intro j hj
      rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega),
        em4, mstore_in _ _ _ _ hj]
    have rec2 : ∀ j, j < 32 → mem6 ((sl + 2112) + j) = bt j (wadd (wxor M3f w2) M4c) := by
      intro j hj
      rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_in _ _ _ _ hj]
    have rec3 : ∀ j, j < 32 → mem6 ((sl + 2144) + j) = bt j (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b) := by
      intro j hj
      rw [em6, mstore_in _ _ _ _ hj]
    have hsw : ∀ a, a < 8 → bt a sw = out.getD a 0 := by
      intro a ha
      rw [esw, ← clampM_word sl mem2 (sl + 1848) (by omega), bt_wordAt _ _ a (clampM_lt sl mem2 hm2) (by omega),
        clampM_hi _ _ _ (by omega), hstr2 a (by omega)]
    have hK : ∀ v ∈ readMem mem6 (sl + 2048) 128, v < 256 := rm_lt_hi mem6 sl (sl + 2048) 128 hm6 (by omega)
    have kb : ∀ x, x < 128 → (shCd (cdOfL (readMem mem6 (sl + 2048) 128)) (32 + x)).toNat = mem6 ((sl + 2048) + x) := by
      intro x hx
      show (if 32 + x < 32 then (0 : UInt8) else cdOfL (readMem mem6 (sl + 2048) 128) (32 + x - 32)).toNat = _
      rw [if_neg (by omega), show 32 + x - 32 = x by omega, cdOfL_toNat _ hK, rm_getD _ _ _ _ hx]
    refine ⟨rm_length _ _ _, hK, ?_⟩
    refine record_ok44 _ out w1 w2 sw hbytes I1.wlt I2.wlt hsw _ hA1 (fun i hi => by rw [hA2 i hi, hA2' i hi]) hb1 hb2
      ?_ ?_ ?_ ?_
    · intro i hi
      rw [kb i (by omega), rec0 i (by omega)]
    · intro i hi
      rw [show 64 + i = 32 + (32 + i) by omega, kb _ (by omega), show (sl + 2048) + (32 + i) = (sl + 2080) + i by omega,
        rec1 i (by omega)]
    · intro i hi
      rw [show 96 + i = 32 + (64 + i) by omega, kb _ (by omega), show (sl + 2048) + (64 + i) = (sl + 2112) + i by omega,
        rec2 i (by omega)]
    · intro i hi
      rw [show 128 + i = 32 + (96 + i) by omega, kb _ (by omega), show (sl + 2048) + (96 + i) = (sl + 2144) + i by omega,
        rec3 i (by omega)]
  · -- the memory below the stream
    intro a ha
    rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow2 a (by omega), em4,
      mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow1 a (by omega), em2,
      wm_out _ _ _ _ (Or.inl (by omega))]

end

end L20d
