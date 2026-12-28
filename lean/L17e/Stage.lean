/- SPDX-License-Identifier: MIT
   L17e: the challenge stage of the generic ML-DSA-44 verifier when the first SHAKE256 block supplies the 39 draws
   (L12i/Stage.lean for ML-DSA-44; the filters are L16d's `LoopR` with the bounds of L5f, `BOKc`).

   From pc 1969 (the helper answered 136 bytes `out`, written at 15258 = slot + 1848 with slot = 13410): the zero
   guard and the sign word (2501), the first filter (2923 -> 2666), the first two words of the record (at 15458,
   15490), the second filter (3192 -> 2812), the last two words (15522, 15554), the two tests at 1980 / 1987 (no
   refill) and the arguments of the forward call at 2003: 128 bytes at 15458 (the draw record), 3080 bytes of answer
   at 13410.

   `RecOK44g K out`: the 128 bytes K, moved up by 32 bytes (`shCd`), are L5f's well-formed record of the 39 accepted
   draws of `out`. `stage1` is the run to 2003; `fwd_draw_call` is the answer of the forward kernel on such a record
   (L17c `fwd44_draw`). -/
import L17e.CodeI
import L17e.Sub
import L16d.Loop
import L17c.FwdDraw44
import L5f.Stage44
import L12i.First

set_option autoImplicit false

namespace L17e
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

/-- The 128 bytes of the draw record of the 39 accepted draws of the helper's answer `out`. -/
def RecOK44g (K out : List Nat) : Prop :=
  K.length = 128 ∧ (∀ v ∈ K, v < 256) ∧
    ∀ i, i < 39 → DrawOK44 (shCd (cdOfL K)) i ((accepted 39 217 (out.drop 8)).getD i 0) (sgnOf out / 2^i % 2)

/-- The forward kernel on a draw record (the call model `SubCalls44` and L17c `fwd44_draw`). -/
theorem fwd_draw_call {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls44 F hp fw mx hc) (K : List Nat)
    (hK : K.length = 128) (js ss : Nat → Nat) (hrec : ∀ i, i < 39 → DrawOK44 (shCd (cdOfL K)) i (js i) (ss i)) :
    F.toEnv.call fw K = some (L12e.fwdOut fun k => (transformE false (MLDSA.KS.L5e.drawC44 js ss)).getD k 0) := by
  obtain ⟨G, FC, KF, R⟩ := S.fwd K (by omega)
  obtain ⟨m', h⟩ := L17c.fwd44_draw G FC (by rw [KF.size, hK]) js ss (fun i hi => by rw [KF.cd]; exact hrec i hi) []
    (fun _ => 0) 0 (fun _ _ _ => rfl)
  exact ans_of_reach3 R _ m' h

/-! ### The two filters of the image -/

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- The return block of both filters at 3186. -/
theorem exitR (C : VCode44 E hp hh fw mx) (σ : Nat) (hσ : E.toEnv.code σ = 0x57) (c w ret F : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hret : E.toEnv.jd ret = true) :
    Run E ⟨σ, 3186 :: 1 :: c :: w :: ret :: F :: S, mem, rds⟩ buf ⟨ret, c :: w :: S, mem, rds⟩ buf := by
  have s := run_jumpi_yes E σ 3186 1 (c :: w :: ret :: F :: S) mem rds buf hσ (by decide) (C.jd 3186 (by decide))
  replace s := run_trans s (run_jumpdest E 3186 3187 rfl (c :: w :: ret :: F :: S) mem rds buf
    (C.byte 3186 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 3187 s3187 4 k3187 3191 rfl _ _ _ _ _ _ (r3187 E _ _ _ _ _ _))
  exact run_trans s (run_jump E 3191 ret _ mem rds buf (C.byte 3191 86 (by decide +kernel)) hret)

theorem loop1R (C : VCode44 E hp hh fw mx) : LoopR E B1 2927 3186 3005 3132 where
  t0 w ret c S mem rds buf := by
    have s := run_jumpdest E 2927 2928 rfl (w :: ret :: c :: S) mem rds buf (C.byte 2927 91 (by decide +kernel))
    exact run_trans s (run_segV44 C 2928 s2928 77 k2928 3005 rfl _ _ _ _ _ _ (r2928 E _ _ _ _ _))
  u1 c w ret S mem rds buf := by
    have s := run_jumpi_no E 3005 3006 rfl 3186 0 (c :: w :: ret :: flg B1 w :: S) mem rds buf
      (C.byte 3005 87 (by decide +kernel)) rfl
    exact run_trans s (run_segV44 C 3006 s3006 126 k3006 3132 rfl _ _ _ _ _ _ (r3006 E _ _ _ _ _ _))
  u2 c w ret S mem rds buf := by
    have s := run_jumpi_no E 3132 3133 rfl 3186 0 (c :: w :: ret :: flg B1 w :: S) mem rds buf
      (C.byte 3132 87 (by decide +kernel)) rfl
    replace s := run_trans s (run_segV44 C 3133 s3133 52 k3133 3185 rfl _ _ _ _ _ _ (r3133 E _ _ _ _ _ _))
    exact run_trans s (run_jump E 3185 2927 _ _ rds buf (C.byte 3185 86 (by decide +kernel)) (C.jd 2927 (by decide)))
  ex1 σ hσ c w ret F S mem rds buf hret := by
    rcases hσ with rfl | rfl
    · exact exitR C 3005 (C.byte 3005 87 (by decide +kernel)) c w ret F S mem rds buf hret
    · exact exitR C 3132 (C.byte 3132 87 (by decide +kernel)) c w ret F S mem rds buf hret

theorem loop2R (C : VCode44 E hp hh fw mx) : LoopR E B2 3196 3186 3274 3401 where
  t0 w ret c S mem rds buf := by
    have s := run_jumpdest E 3196 3197 rfl (w :: ret :: c :: S) mem rds buf (C.byte 3196 91 (by decide +kernel))
    exact run_trans s (run_segV44 C 3197 s3197 77 k3197 3274 rfl _ _ _ _ _ _ (r3197 E _ _ _ _ _))
  u1 c w ret S mem rds buf := by
    have s := run_jumpi_no E 3274 3275 rfl 3186 0 (c :: w :: ret :: flg B2 w :: S) mem rds buf
      (C.byte 3274 87 (by decide +kernel)) rfl
    exact run_trans s (run_segV44 C 3275 s3275 126 k3275 3401 rfl _ _ _ _ _ _ (r3275 E _ _ _ _ _ _))
  u2 c w ret S mem rds buf := by
    have s := run_jumpi_no E 3401 3402 rfl 3186 0 (c :: w :: ret :: flg B2 w :: S) mem rds buf
      (C.byte 3401 87 (by decide +kernel)) rfl
    replace s := run_trans s (run_segV44 C 3402 s3402 52 k3402 3454 rfl _ _ _ _ _ _ (r3402 E _ _ _ _ _ _))
    exact run_trans s (run_jump E 3454 3196 _ _ rds buf (C.byte 3454 86 (by decide +kernel)) (C.jd 3196 (by decide)))
  ex1 σ hσ c w ret F S mem rds buf hret := by
    rcases hσ with rfl | rfl
    · exact exitR C 3274 (C.byte 3274 87 (by decide +kernel)) c w ret F S mem rds buf hret
    · exact exitR C 3401 (C.byte 3401 87 (by decide +kernel)) c w ret F S mem rds buf hret

/-- The entries of the two filters (2923 and 3192). -/
theorem ent1R (C : VCode44 E hp hh fw mx) (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : Run E ⟨2923, s0 :: ret :: S, mem, rds⟩ buf ⟨2927, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf := by
  have s := run_jumpdest E 2923 2924 rfl (s0 :: ret :: S) mem rds buf (C.byte 2923 91 (by decide +kernel))
  exact run_trans s (run_segV44 C 2924 s2924 3 k2924 2927 rfl _ _ _ _ _ _ (r2924 E _ _ _ _))

theorem ent2R (C : VCode44 E hp hh fw mx) (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : Run E ⟨3192, s0 :: ret :: S, mem, rds⟩ buf ⟨3196, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf := by
  have s := run_jumpdest E 3192 3193 rfl (s0 :: ret :: S) mem rds buf (C.byte 3192 91 (by decide +kernel))
  exact run_trans s (run_segV44 C 3193 s3193 3 k3193 3196 rfl _ _ _ _ _ _ (r3193 E _ _ _ _))

/-- From pc 1969 to the first filter (2923): the size test, the zero guard (64 bytes of calldata past its end at
    15394) and the sign word. -/
theorem to_filter1 (C : VCode44 E hp hh fw mx) (R : List Nat) (mem : Nat → Nat) (out : List Nat) :
    Run E ⟨1969, 1 :: 15258 :: fw :: 128 :: 13410 :: 0 :: R, mem, 136⟩ out
      ⟨2923, 15266 :: 0xa6a :: M4a :: M3f :: 24 :: 0xafc :: M4c ::
        wordAt (writeMem mem 15394 ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat)) 15258 ::
        M8b :: M3f :: fw :: 128 :: 13410 :: 1 :: R,
        writeMem mem 15394 ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat), 136⟩ out := by
  have s := run_segV44 C 1969 s1969 2 k1969 1971 rfl (1 :: 15258 :: fw :: 128 :: 13410 :: 0 :: R) mem 136 out
    (136 :: 1 :: 15258 :: fw :: 128 :: 13410 :: 0 :: R) mem (r1969 E _ _)
  replace s := run_trans s (run_rdsize E 1971 1972 rfl _ _ _ _ (C.byte 1971 61 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 1972 s1972 7 k1972 1979 rfl _ _ _ _ _ _ (r1972 E _ _ _ _ _ _))
  rw [show wand (if (136 : Nat) = 136 then 1 else 0) 1 = 1 by decide] at s
  replace s := run_trans s (run_jumpi_yes E 1979 2501 1 _ _ _ _ (C.byte 1979 87 (by decide +kernel)) (by decide)
    (C.jd 2501 (by decide)))
  replace s := run_trans s (run_jumpdest E 2501 2502 rfl _ _ _ _ (C.byte 2501 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 2502 s2502 163 k2502 2665 rfl _ _ _ _ _ _ (r2502 E _ _ _ _ _ _ _ _))
  rw [show wadd 13410 0x740 = 15266 by decide, show wadd 13410 0x7c0 = 15394 by decide] at s
  exact run_trans s (run_jump E 2665 2923 _ _ _ _ (C.byte 2665 86 (by decide +kernel)) (C.jd 2923 (by decide)))

/-- The memory after the zero guard holds bytes from 13410 on, and the answer at 15258. -/
theorem guard_mem (mem : Nat → Nat) (out : List Nat) (hmem : ∀ a, 13410 ≤ a → mem a < 256)
    (hstr : ∀ j, j < 136 → mem (15258 + j) = out.getD j 0) (Z : List Nat) (hZ : Z.length = 64)
    (hZb : ∀ v ∈ Z, v < 256) :
    (∀ a, 13410 ≤ a → writeMem mem 15394 Z a < 256) ∧
      ∀ j, j < 136 → writeMem mem 15394 Z (15258 + j) = out.getD j 0 := by
  refine ⟨L12i.wm_hi _ _ _ _ hmem (Or.inr hZb), ?_⟩
  intro j hj
  rw [wm_out _ _ _ _ (Or.inl (by omega)), hstr j hj]

theorem guard_bytes (E : Env3) : ∀ v ∈ (List.range 64).map (fun i => (E.toEnv.cd (E.cdsize + i)).toNat), v < 256 :=
  L12i.map_bytes _ _

/-- **The challenge stage on the first block**, from pc 1969 to the forward call at 2003. -/
theorem stage1 (C : VCode44 E hp hh fw mx) (R : List Nat) (mem : Nat → Nat) (out : List Nat)
    (hlen : out.length = 136) (hbytes : ∀ v ∈ out, v < 256) (hmem : ∀ a, 13410 ≤ a → mem a < 256)
    (hstr : ∀ j, j < 136 → mem (15258 + j) = out.getD j 0) (hno : (accepted 39 217 (out.drop 8)).length = 39) :
    ∃ M7 : Nat → Nat, RecOK44g (readMem M7 15458 128) out ∧ (∀ a, a < 15266 → M7 a = mem a) ∧
      (∀ a, 13410 ≤ a → M7 a < 256) ∧
      Run E ⟨1969, 1 :: 15258 :: fw :: 128 :: 13410 :: 0 :: R, mem, 136⟩ out
        ⟨2003, E.toEnv.gas :: fw :: 15458 :: 128 :: 13410 :: 0xc08 :: R, M7, 136⟩ out := by
  have s := to_filter1 C R mem out
  obtain ⟨mem2, em2⟩ : ∃ x, x = writeMem mem 15394 ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) :=
    ⟨_, rfl⟩
  rw [← em2] at s
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 15258 := ⟨_, rfl⟩
  rw [← esw] at s
  obtain ⟨hm2, hstr2⟩ := guard_mem mem out hmem hstr _ (by simp) (guard_bytes E)
  rw [← em2] at hm2 hstr2
  have eS : lst (fun t => mem2 (15266 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show mem2 (15266 + (0 + t)) = _
    rw [getD_drop, show 15266 + (0 + t) = 15258 + (8 + t) by omega, hstr2 _ (by omega)]
  -- the first filter
  obtain ⟨r1, w1, mem3, I1, hlow1, hz1, R1⟩ := filter_runR E B1 2927 3186 3005 3132 217 2923 24 b1_ok (loop1R C)
    (ent1R C) 13410 mem2 hm2 15266 128 39 (by omega) (by decide) (by omega) (by rw [eS]; exact hno) 2666
    (C.jd 2666 (by decide)) (M4a :: M3f :: 24 :: 0xafc :: M4c :: sw :: M8b :: M3f :: fw :: 128 :: 13410 :: 1 :: R) 136 out
  rw [eS] at I1
  obtain ⟨hr1, hb1, hA1, hl2, hA2⟩ := batch1_44 (clampM 13410 mem2) 15266 r1 w1 (clampM 13410 mem3) _ hno I1 hz1
  have hm3 : ∀ a, 13410 ≤ a → mem3 a < 256 := fun a ha => by
    have := I1.bytes a; rw [clampM_hi 13410 mem3 a ha] at this; exact this
  replace s := run_trans s R1
  -- the first two words of the record, the second filter
  replace s := run_trans s (run_jumpdest E 2666 2667 rfl _ _ _ _ (C.byte 2666 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 2667 s2667 144 k2667 2811 rfl _ _ _ _ _ _
    (r2667 E _ _ _ _ _ _ _ _ _ _ _ _ _ _ _))
  rw [show wadd (15266 + r1) 24 = 15266 + r1 + 24 from MLDSA.KS.Rec.wadd_small _ _ (by omega),
    show wadd 13410 0x800 = 15458 by decide, show wadd 13410 0x820 = 15490 by decide] at s
  obtain ⟨mem4, em4⟩ : ∃ x, x = mstore (mstore mem3 15458 (wadd (wxor M3f w1) M4a)) 15490
    (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := ⟨_, rfl⟩
  have hm4 : ∀ a, 13410 ≤ a → mem4 a < 256 := by
    rw [em4]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm3)
  replace s : Run E ⟨1969, 1 :: 15258 :: fw :: 128 :: 13410 :: 0 :: R, mem, 136⟩ out ⟨2811, 0xc78 ::
    (15266 + r1 + 24) :: 0xafc :: M4c :: sw :: M8b :: M3f :: fw :: 128 :: 13410 :: 1 :: R, mem4, 136⟩ out := by
    rw [em4]; exact s
  replace s := run_trans s (run_jump E 2811 3192 _ _ _ _ (C.byte 2811 86 (by decide +kernel)) (C.jd 3192 (by decide)))
  have eS2 : lst (fun t => mem4 (15266 + r1 + 24 + t)) 0 (104 - r1) =
      lst (fun t => clampM 13410 mem3 (15266 + r1 + 24 + t)) 0 (104 - r1) := by
    apply lst_congr
    intro t _ ht
    show mem4 (15266 + r1 + 24 + t) = clampM 13410 mem3 (15266 + r1 + 24 + t)
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)),
      clampM_hi _ _ _ (by omega)]
  obtain ⟨r2, w2, mem5, I2, hlow2, hz2, R2⟩ := filter_runR E B2 3196 3186 3274 3401 241 3192 15 b2_ok (loop2R C)
    (ent2R C) 13410 mem4 hm4 (15266 + r1 + 24) (104 - r1) 15 (by omega) (by decide) (by omega)
    (by rw [eS2]; exact hl2) 2812 (C.jd 2812 (by decide)) (M4c :: sw :: M8b :: M3f :: fw :: 128 :: 13410 :: 1 :: R) 136 out
  rw [eS2] at I2
  obtain ⟨hr2, hb2, hA2'⟩ := batch2_44 (clampM 13410 mem4) (15266 + r1 + 24) (104 - r1) r2 w2 (clampM 13410 mem5) _
    hl2 I2 hz2
  have hm5 : ∀ a, 13410 ≤ a → mem5 a < 256 := fun a ha => by
    have := I2.bytes a; rw [clampM_hi 13410 mem5 a ha] at this; exact this
  replace s := run_trans s R2
  -- the last two words of the record, the tests, the arguments of the call
  replace s := run_trans s (run_jumpdest E 2812 2813 rfl _ _ _ _ (C.byte 2812 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 2813 s2813 96 k2813 2909 rfl _ _ _ _ _ _ (r2813 E _ _ _ _ _ _ _ _ _ _ _ _))
  rw [show wadd 13410 0x840 = 15522 by decide, show wadd 13410 0x860 = 15554 by decide,
    show wadd 13410 0x7b1 = 15379 by decide, if_neg (show ¬ 15379 < 15266 + r1 + 24 + r2 by omega)] at s
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 15522 (wadd (wxor M3f w2) M4c)) 15554
    (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b) := ⟨_, rfl⟩
  have hm6 : ∀ a, 13410 ≤ a → mem6 a < 256 := by
    rw [em6]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm5)
  replace s : Run E ⟨1969, 1 :: 15258 :: fw :: 128 :: 13410 :: 0 :: R, mem, 136⟩ out
    ⟨2909, 0x7bc :: 0 :: 1 :: fw :: 128 :: 13410 :: 0 :: R, mem6, 136⟩ out := by rw [em6]; exact s
  replace s := run_trans s (run_jump E 2909 1980 _ _ _ _ (C.byte 2909 86 (by decide +kernel)) (C.jd 1980 (by decide)))
  replace s := run_trans s (run_jumpdest E 1980 1981 rfl _ _ _ _ (C.byte 1980 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 1981 s1981 5 k1981 1986 rfl _ _ _ _ _ _ (r1981 E _ _ _ _))
  replace s := run_trans s (run_jumpi_no E 1986 1987 rfl _ _ _ _ _ _ (C.byte 1986 87 (by decide +kernel)) rfl)
  replace s := run_trans s (run_segV44 C 1987 s1987 7 k1987 1994 rfl _ _ _ _ _ _ (r1987 E _ _ _ _ _ _))
  replace s := run_trans s (run_jumpi_no E 1994 1995 rfl _ _ _ _ _ _ (C.byte 1994 87 (by decide +kernel)) rfl)
  replace s := run_trans s (run_jumpdest E 1995 1996 rfl _ _ _ _ (C.byte 1995 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 1996 s1996 7 k1996 2003 rfl _ _ _ _ _ _ (r1996 E _ _ _ _ _))
  rw [show wadd 13410 0x800 = 15458 by decide] at s
  refine ⟨mem6, ?_, ?_, hm6, s⟩
  · -- the record
    have hfar5 : ∀ a, 15458 ≤ a → mem5 a = mem4 a := fun a ha => by
      have := I2.far a (by omega)
      rw [clampM_hi _ _ _ (by omega), clampM_hi _ _ _ (by omega)] at this
      exact this
    have rec0 : ∀ j, j < 32 → mem6 (15458 + j) = bt j (wadd (wxor M3f w1) M4a) := by
      intro j hj
      rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega),
        em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_in _ _ _ _ hj]
    have rec1 : ∀ j, j < 32 → mem6 (15490 + j) =
        bt j (wand (wor (wor (wmul (bt 0 sw) C0) (wmul (bt 1 sw) C1)) (wmul (bt 2 sw) C2)) M8) := by
      intro j hj
      rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hfar5 _ (by omega),
        em4, mstore_in _ _ _ _ hj]
    have rec2 : ∀ j, j < 32 → mem6 (15522 + j) = bt j (wadd (wxor M3f w2) M4c) := by
      intro j hj
      rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_in _ _ _ _ hj]
    have rec3 : ∀ j, j < 32 → mem6 (15554 + j) = bt j (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b) := by
      intro j hj
      rw [em6, mstore_in _ _ _ _ hj]
    have hsw : ∀ a, a < 8 → bt a sw = out.getD a 0 := by
      intro a ha
      rw [esw, ← clampM_word 13410 mem2 15258 (by omega), bt_wordAt _ _ a (clampM_lt 13410 mem2 hm2) (by omega),
        clampM_hi _ _ _ (by omega), hstr2 a (by omega)]
    have hK : ∀ v ∈ readMem mem6 15458 128, v < 256 := rm_lt_hi mem6 13410 15458 128 hm6 (by omega)
    have kb : ∀ x, x < 128 → (shCd (cdOfL (readMem mem6 15458 128)) (32 + x)).toNat = mem6 (15458 + x) := by
      intro x hx
      show (if 32 + x < 32 then (0 : UInt8) else cdOfL (readMem mem6 15458 128) (32 + x - 32)).toNat = _
      rw [if_neg (by omega), show 32 + x - 32 = x by omega, cdOfL_toNat _ hK, rm_getD _ _ _ _ hx]
    refine ⟨rm_length _ _ _, hK, ?_⟩
    refine record_ok44 _ out w1 w2 sw hbytes I1.wlt I2.wlt hsw _ hA1 (fun i hi => by rw [hA2 i hi, hA2' i hi]) hb1 hb2
      ?_ ?_ ?_ ?_
    · intro i hi
      rw [kb i (by omega), rec0 i (by omega)]
    · intro i hi
      rw [show 64 + i = 32 + (32 + i) by omega, kb _ (by omega), show 15458 + (32 + i) = 15490 + i by omega,
        rec1 i (by omega)]
    · intro i hi
      rw [show 96 + i = 32 + (64 + i) by omega, kb _ (by omega), show 15458 + (64 + i) = 15522 + i by omega,
        rec2 i (by omega)]
    · intro i hi
      rw [show 128 + i = 32 + (96 + i) by omega, kb _ (by omega), show 15458 + (96 + i) = 15554 + i by omega,
        rec3 i (by omega)]
  · -- the memory below the stream
    intro a ha
    rw [em6, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow2 a (by omega), em4,
      mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow1 a (by omega), em2,
      wm_out _ _ _ _ (Or.inl (by omega))]

end

end L17e
