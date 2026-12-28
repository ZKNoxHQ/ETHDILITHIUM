/- SPDX-License-Identifier: MIT
   L17e: the refill case of the challenge stage of the generic ML-DSA-44 verifier, and `ChalStage44` proved
   (L12i/Pre.lean, L12i/Post.lean, L12i/Chal.lean and L12j/Run.lean for ML-DSA-44).

   `stage_pre44g` (1969 -> 3537): as `stage1`, on the 128 candidates followed by the 64 zero bytes of the guard (the
   calldata reads as zero past its end): both filters end (KS `ZInv`, L5h `zinv_step44`), the cursor lies beyond
   15379 (= slot + 1969), the test at 1987 sends the run to the refill branch (2471), which stores 64 at 15426 and
   jumps to the refill routine at 3537 with return address 2496. `post44` (2496 -> 2004): the forward kernel on the
   2048 bytes of the polynomial (L17c `fwd44_raw_full`). `chal_refill`: the refill case from `rf_run` (L17e/RRun).
   `chalStage44_proved`: L17e's `ChalStage44` holds for every immutables. -/
import L17e.First
import L17e.RRun
import L17c.FwdRaw44
import L5h.Pre44
import L12i.Post

set_option autoImplicit false

namespace L17e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L17a L17e.I
open L16d.Loop (LoopR clampM clampM_hi clampM_lt clampM_mstore clampM_word filter_runQR filter_runR)
open L12g (FwdOut65 ans_of_reach3)
open L12i (rm_lt_hi mstore_lt_hi raw_words)
open MLDSA.KS.R44 (B1 B2 b1_ok b2_ok M3f M4c M8b BOKc zinv_step44 split24_44)
open MLDSA.KS.Rec (flg nxt LInv lst lst_congr lst_of_list bt_wordAt linv_len flg_zero accepted_take accepted_zero
  lst_length accepted_zeros ZInv zinv_init pend bt_lt wordAt_lt mstore_in mstore_out getD_drop M4a M8 C0 C1 C2)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Q (wm_in wm_out rm_ext rm_length cdOfL)
open MLDSA.KS.Inv (pk)
open MLDSA.Ball (lane)
open MLDSA.KS.Host (PolyAt shakeK shakeK_length shakeK_lt keccakF keccakF_lt absorb blocks)

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- **The challenge stage before the refill**, from pc 1969 to the entry of the refill routine at 3537. -/
theorem stage_pre44g (C : VCode44 E hp hh fw mx) (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (x4 x5 x6 x7 : Nat) (R : List Nat) (mem : Nat → Nat) (out : List Nat)
    (hlen : out.length = 136) (hmem : ∀ a, 13410 ≤ a → mem a < 256)
    (hstr : ∀ j, j < 136 → mem (15258 + j) = out.getD j 0) (hno : (accepted 39 217 (out.drop 8)).length ≠ 39) :
    ∃ M : Nat → Nat, (∀ a, a < 15266 → M a = mem a) ∧ (∀ a, 13410 ≤ a → M a < 256) ∧
      Run E ⟨1969, 1 :: 15258 :: fw :: 128 :: 13410 :: 0 :: x4 :: x5 :: x6 :: x7 :: R, mem, 136⟩ out
        ⟨3537, 13410 :: x7 :: 15426 :: 0x9c0 :: fw :: 0x800 :: 13410 :: 0xc08 :: x4 :: x5 :: x6 :: x7 :: R, M, 136⟩
        out := by
  have s := to_filter1 C (x4 :: x5 :: x6 :: x7 :: R) mem out
  obtain ⟨mem2, em2⟩ : ∃ x, x = writeMem mem 15394 ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) :=
    ⟨_, rfl⟩
  rw [← em2] at s
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 15258 := ⟨_, rfl⟩
  rw [← esw] at s
  obtain ⟨hm2, hstr2⟩ := guard_mem mem out hmem hstr _ (by simp) (guard_bytes E)
  rw [← em2] at hm2 hstr2
  have hgz : ∀ t, 128 ≤ t → t < 192 → mem2 (15266 + t) = 0 := by
    intro t h1 h2
    rw [em2, wm_in _ _ _ _ (by omega) (by simp only [List.length_map, List.length_range]; omega)]
    have e : ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD (15266 + t - 15394) 0 =
        (E.toEnv.cd (E.cdsize + (15266 + t - 15394))).toNat := by
      rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
      rfl
    rw [e, cdz _ (by omega)]
    rfl
  -- the clamped memory of the filters
  obtain ⟨K2, eK2⟩ : ∃ x, x = clampM 13410 mem2 := ⟨_, rfl⟩
  have hK2 : ∀ a, K2 a < 256 := by rw [eK2]; exact clampM_lt 13410 mem2 hm2
  have hgzK : ∀ t, 128 ≤ t → t < 192 → K2 (15266 + t) = 0 := fun t h1 h2 => by
    rw [eK2, clampM_hi _ _ _ (by omega)]; exact hgz t h1 h2
  have eS : lst (fun t => K2 (15266 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show K2 (15266 + (0 + t)) = _
    rw [eK2, clampM_hi _ _ _ (by omega), getD_drop, show 15266 + (0 + t) = 15258 + (8 + t) by omega,
      hstr2 _ (by omega)]
  have eSm : lst (fun t => mem2 (15266 + t)) 0 192 = lst (fun t => K2 (15266 + t)) 0 192 := by
    apply lst_congr; intro t _ _; show mem2 _ = K2 _; rw [eK2, clampM_hi _ _ _ (by omega)]
  have hA : (accepted 39 217 (lst (fun t => mem2 (15266 + t)) 0 192)).length = 39 := by
    rw [eSm]
    exact accepted_zeros (fun t => K2 (15266 + t)) 128 39 217 0 (by decide) (fun t h1 h2 => by
      show K2 (15266 + (0 + t)) = 0
      rw [Nat.zero_add]; exact hgzK t h1 h2)
  -- the first filter
  obtain ⟨r1, w1, mem3, I1, hlow1, Z1, hz1, R1⟩ := filter_runQR E B1 2927 3186 3005 3132 217 2923 24 b1_ok
    (loop1R C) (ent1R C) 13410 mem2 hm2 15266 192 39 (by omega) (by decide) (by omega) hA 2666 (C.jd 2666 (by decide))
    (M4a :: M3f :: 24 :: 0xafc :: M4c :: sw :: M8b :: M3f :: fw :: 128 :: 13410 :: 1 :: x4 :: x5 :: x6 :: x7 :: R)
    136 out
    (fun r w => ZInv K2 15266 128 39 217 (accepted 39 217 (lst (fun t => K2 (15266 + t)) 0 128)) r w)
    (fun r w mm I Z hF => zinv_step44 B1 217 24 b1_ok K2 15266 192 128 39 _ _ r w mm
      (fun t a b => hgzK t a (by omega)) (by rw [← eK2] at I; exact I) Z hF)
    (by rw [← clampM_word 13410 mem2 15266 (by omega), ← eK2]
        exact zinv_init K2 hK2 15266 128 39 217 (fun t a b => hgzK t a (by omega)))
  rw [← eK2, eSm] at I1
  rw [eS] at Z1
  have hb1 := (flg_zero B1 w1 I1.wlt b1_ok.hi).mp hz1
  have hA' : (accepted 39 217 (lst (fun t => K2 (15266 + t)) 0 192)).length = 39 := by rw [← eSm]; exact hA
  have hr1 : r1 + 39 ≤ 192 := by
    have := linv_len K2 15266 192 39 217 _ r1 w1 (clampM 13410 mem3) hA' I1
    omega
  have hr1z : r1 ≤ 128 := Z1.le
  have sp1 := split24_44 K2 15266 r1 w1 (clampM 13410 mem3) 192 (by omega) I1.near I1.far hb1
  rw [I1.acc] at sp1
  have hl2 : (accepted 15 241 (lst (fun t => clampM 13410 mem3 (15266 + r1 + 24 + t)) 0 (168 - r1))).length = 15 := by
    have := congrArg List.length sp1
    rw [hA', List.length_append, lst_length, show 192 - r1 - 24 = 168 - r1 by omega] at this
    omega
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
  replace s : Run E ⟨1969, 1 :: 15258 :: fw :: 128 :: 13410 :: 0 :: x4 :: x5 :: x6 :: x7 :: R, mem, 136⟩ out
    ⟨2811, 0xc78 :: (15266 + r1 + 24) :: 0xafc :: M4c :: sw :: M8b :: M3f :: fw :: 128 :: 13410 :: 1 :: x4 :: x5 ::
      x6 :: x7 :: R, mem4, 136⟩ out := by rw [em4]; exact s
  replace s := run_trans s (run_jump E 2811 3192 _ _ _ _ (C.byte 2811 86 (by decide +kernel)) (C.jd 3192 (by decide)))
  have e43 : ∀ a, a < 15458 → mem4 a = mem3 a := by
    intro a ha
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))]
  obtain ⟨K4, eK4⟩ : ∃ x, x = clampM 13410 mem4 := ⟨_, rfl⟩
  have hK4 : ∀ a, K4 a < 256 := by rw [eK4]; exact clampM_lt 13410 mem4 hm4
  have eS2 : ∀ len, 15266 + r1 + 24 + len ≤ 15458 →
      lst (fun t => K4 (15266 + r1 + 24 + t)) 0 len = lst (fun t => clampM 13410 mem3 (15266 + r1 + 24 + t)) 0 len := by
    intro len hl
    apply lst_congr
    intro t _ ht
    show K4 _ = clampM 13410 mem3 _
    rw [eK4, clampM_hi _ _ _ (by omega), clampM_hi _ _ _ (by omega), e43 _ (by omega)]
  have eS2m : lst (fun t => mem4 (15266 + r1 + 24 + t)) 0 (168 - r1) =
      lst (fun t => K4 (15266 + r1 + 24 + t)) 0 (168 - r1) := by
    apply lst_congr; intro t _ _; show mem4 _ = K4 _; rw [eK4, clampM_hi _ _ _ (by omega)]
  -- the zeros after the candidates, as the second filter reads them
  have hg3 : ∀ a, 15266 + r1 + 24 ≤ a → 15394 ≤ a → a < 15458 → clampM 13410 mem3 a = 0 := by
    intro a a1 a2 a3
    by_cases hw : a < 15266 + r1 + 32
    · have := I1.near (a - (15266 + r1)) (by omega) (by omega)
      rw [show 15266 + r1 + (a - (15266 + r1)) = a by omega] at this
      rw [this]
      exact Z1.zero _ (by omega) (by omega)
    · rw [I1.far a (by omega)]
      have := hgzK (a - 15266) (by omega) (by omega)
      rw [show 15266 + (a - 15266) = a by omega] at this
      exact this
  have hg4 : ∀ t, 104 - r1 ≤ t → t < 104 - r1 + 32 → K4 (15266 + r1 + 24 + t) = 0 := by
    intro t a1 a2
    rw [eK4, clampM_hi _ _ _ (by omega), e43 _ (by omega), ← clampM_hi 13410 mem3 _ (by omega)]
    exact hg3 _ (by omega) (by omega) (by omega)
  obtain ⟨r2, w2, mem5, I2, hlow2, Z2, hz2, R2⟩ := filter_runQR E B2 3196 3186 3274 3401 241 3192 15 b2_ok
    (loop2R C) (ent2R C) 13410 mem4 hm4 (15266 + r1 + 24) (168 - r1) 15 (by omega) (by decide) (by omega)
    (by rw [eS2m, eS2 _ (by omega)]; exact hl2) 2812 (C.jd 2812 (by decide))
    (M4c :: sw :: M8b :: M3f :: fw :: 128 :: 13410 :: 1 :: x4 :: x5 :: x6 :: x7 :: R) 136 out
    (fun r w => ZInv K4 (15266 + r1 + 24) (104 - r1) 15 241
      (accepted 15 241 (lst (fun t => K4 (15266 + r1 + 24 + t)) 0 (104 - r1))) r w)
    (fun r w mm I Z hF => zinv_step44 B2 241 15 b2_ok K4 (15266 + r1 + 24) (168 - r1) (104 - r1) 15 _ _ r w mm hg4
      (by rw [← eK4] at I; exact I) Z hF)
    (by rw [← clampM_word 13410 mem4 _ (by omega), ← eK4]
        exact zinv_init K4 hK4 (15266 + r1 + 24) (104 - r1) 15 241 hg4)
  rw [← eK4, eS2m] at I2
  have hb2 := (flg_zero B2 w2 I2.wlt b2_ok.hi).mp hz2
  have hr2 : 15 ≤ 168 - r1 - r2 := linv_len K4 (15266 + r1 + 24) (168 - r1) 15 241 _ r2 w2 (clampM 13410 mem5)
    (by rw [eS2 _ (by omega)]; exact hl2) I2
  -- the cursor lies beyond the place that 39 draws within the candidates would leave
  have hrr : 90 ≤ r1 + r2 := by
    apply Classical.byContradiction
    intro c
    apply hno
    have e2 := accepted_take (pend K4 (15266 + r1 + 24) r2 w2) 15 0 241 0 (104 - r1 - r2 - 15) (fun t ht => by
      show (if 0 + t < 32 then bt (0 + t) w2 else _) ≤ 241 + t
      rw [if_pos (by omega), Nat.zero_add]
      have := hb2 t (by omega)
      rw [b2_ok.lo t ht] at this; exact this)
    rw [show 15 + 0 = 15 from rfl, show 15 + (104 - r1 - r2 - 15) = 104 - r1 - r2 by omega, Z2.acc, accepted_zero,
      List.append_nil, eS2 _ (by omega)] at e2
    have sp := split24_44 K2 15266 r1 w1 (clampM 13410 mem3) 128 (by omega) I1.near I1.far hb1
    rw [Z1.acc, show 128 - r1 - 24 = 104 - r1 by omega] at sp
    rw [sp, List.length_append, lst_length, e2, lst_length]
  have hm5 : ∀ a, 13410 ≤ a → mem5 a < 256 := fun a ha => by
    have := I2.bytes a; rw [clampM_hi 13410 mem5 a ha] at this; exact this
  replace s := run_trans s R2
  -- the last two words of the record, the tests, the refill branch
  replace s := run_trans s (run_jumpdest E 2812 2813 rfl _ _ _ _ (C.byte 2812 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 2813 s2813 96 k2813 2909 rfl _ _ _ _ _ _ (r2813 E _ _ _ _ _ _ _ _ _ _ _ _))
  rw [show wadd 13410 0x840 = 15522 by decide, show wadd 13410 0x860 = 15554 by decide,
    show wadd 13410 0x7b1 = 15379 by decide, if_pos (show 15379 < 15266 + r1 + 24 + r2 by omega)] at s
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 15522 (wadd (wxor M3f w2) M4c)) 15554
    (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b) := ⟨_, rfl⟩
  have hm6 : ∀ a, 13410 ≤ a → mem6 a < 256 := by
    rw [em6]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm5)
  replace s : Run E ⟨1969, 1 :: 15258 :: fw :: 128 :: 13410 :: 0 :: x4 :: x5 :: x6 :: x7 :: R, mem, 136⟩ out
    ⟨2909, 0x7bc :: 0 :: 1 :: fw :: 128 :: 13410 :: 1 :: x4 :: x5 :: x6 :: x7 :: R, mem6, 136⟩ out := by
    rw [em6]; exact s
  replace s := run_trans s (run_jump E 2909 1980 _ _ _ _ (C.byte 2909 86 (by decide +kernel)) (C.jd 1980 (by decide)))
  replace s := run_trans s (run_jumpdest E 1980 1981 rfl _ _ _ _ (C.byte 1980 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 1981 s1981 5 k1981 1986 rfl _ _ _ _ _ _ (r1981 E _ _ _ _))
  replace s := run_trans s (run_jumpi_no E 1986 1987 rfl _ _ _ _ _ _ (C.byte 1986 87 (by decide +kernel)) rfl)
  replace s := run_trans s (run_segV44 C 1987 s1987 7 k1987 1994 rfl _ _ _ _ _ _ (r1987 E _ _ _ _ _ _))
  replace s := run_trans s (run_jumpi_yes E 1994 2471 1 _ _ _ _ (C.byte 1994 87 (by decide +kernel)) (by decide)
    (C.jd 2471 (by decide)))
  replace s := run_trans s (run_jumpdest E 2471 2472 rfl _ _ _ _ (C.byte 2471 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 2472 s2472 23 k2472 2495 rfl _ _ _ _ _ _ (r2472 E _ _ _ _ _ _ _ _ _ _))
  rw [show wadd 13410 0x7e0 = 15426 by decide] at s
  replace s := run_trans s (run_jump E 2495 3537 _ _ _ _ (C.byte 2495 86 (by decide +kernel)) (C.jd 3537 (by decide)))
  refine ⟨mstore mem6 15426 64, ?_, mstore_lt_hi _ _ _ _ hm6, s⟩
  intro a ha
  rw [mstore_out _ _ _ _ (Or.inl (by omega)), em6, mstore_out _ _ _ _ (Or.inl (by omega)),
    mstore_out _ _ _ _ (Or.inl (by omega)), hlow2 a (by omega), em4,
    mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow1 a (by omega), em2,
    wm_out _ _ _ _ (Or.inl (by omega))]

/-- The forward kernel on 2048 bytes whose 64 words pack a polynomial of residues (raw mode, L17c). -/
theorem fwd_raw_call {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls44 F hp fw mx hc) (K : List Nat)
    (hK : K.length = 2048) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword (cdOfL K) (32 * n) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    F.toEnv.call fw K = some (L12e.fwdOut fun k => (transformE false c).getD k 0) := by
  obtain ⟨G, FC, KF, R⟩ := S.fwd K (by omega)
  obtain ⟨m', h⟩ := L17c.fwd44_raw_full G FC (by rw [KF.size, hK]; decide) (by rw [KF.size, hK]; decide)
    (by rw [KF.size, hK]; decide) c hcq (fun n hn => by rw [KF.cd]; exact hraw n hn) [] (fun _ => 0) 0
  exact ans_of_reach3 R _ m' h

/-- **After the refill**: from the return of the refill routine at 2496 to 2004, the forward kernel's answer on
    the challenge c (lanes at 15458) written at 13410. -/
theorem post44 (C : VCode44 E hp hh fw mx) (SC : SubCalls44 E hp fw mx L12f.img170) (R : List Nat)
    (M : Nat → Nat) (rds : Nat) (buf : List Nat) (hM : ∀ x, 13410 ≤ x → M x < 256) (c : Nat → Nat)
    (hcq : ∀ k, k < 256 → c k < 8380417) (hpoly : PolyAt M 15458 (fun k => c (lane k))) :
    Run E ⟨2496, fw :: 2048 :: 13410 :: 3080 :: R, M, rds⟩ buf
      ⟨2004, 1 :: R, writeMem M 13410 (L12e.fwdOut fun k => (transformE false c).getD k 0), 3080⟩
      (L12e.fwdOut fun k => (transformE false c).getD k 0) := by
  have s := run_jumpdest E 2496 2497 rfl (fw :: 2048 :: 13410 :: 3080 :: R) M rds buf (C.byte 2496 91 (by decide +kernel))
  replace s := run_trans s (run_segV44 C 2497 s2497 3 k2497 2500 rfl _ _ _ _ _ _ (r2497 E _ _))
  replace s := run_trans s (run_jump E 2500 1995 _ _ _ _ (C.byte 2500 86 (by decide +kernel)) (C.jd 1995 (by decide)))
  replace s := run_trans s (run_jumpdest E 1995 1996 rfl _ _ _ _ (C.byte 1995 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 1996 s1996 7 k1996 2003 rfl _ _ _ _ _ _ (r1996 E _ _ _ _ _))
  rw [show wadd 13410 0x800 = 15458 by decide] at s
  have hcall := fwd_raw_call SC (readMem M 15458 2048) (rm_length _ _ _) c hcq
    (raw_words M 15458 (fun x hx => hM x (by omega)) c hpoly)
  have s2 := run_call E 2003 2004 rfl E.toEnv.gas fw 15458 2048 13410 3080 R M rds buf
    (C.byte 2003 250 (by decide +kernel)) _ hcall
  have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
  rw [hBl, List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)] at s2
  exact run_trans s s2

end

/-- **The refill case of the challenge stage.** -/
theorem chal_refill (F : Env3) (hp hh fw mx : Nat) (I : List Nat) (Fr : Frame44 F hp hh fw mx I)
    (SC : SubCalls44 F hp fw mx L12f.img170) (Bh Z0 Z1 Z2 Z3 : List Nat) (y : Nat) (c : Poly)
    (hc : sampleEvm .l44 (signs (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn F.toEnv.cd).map UInt8.ofNat) (136 * y))) = some c)
    (hno : (accepted 39 217 ((shakeK (ctIn F.toEnv.cd)).drop 8)).length ≠ 39) :
    ∃ (M' : Nat → Nat) (Bc : List Nat),
      Run F ⟨1969, stC fw hp, memC F.toEnv.cd Bh Z0 Z1 Z2 Z3, (shakeK (ctIn F.toEnv.cd)).length⟩
        (shakeK (ctIn F.toEnv.cd))
        ⟨2004, [1, 0x442, 962, 132, hp, 258, 0x5384, 783, 128, 0xfdb52ce7, 0x24ad318], M', 3080⟩ Bc ∧
      FwdOut65 Bc (fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (13410 + x) = Bc.getD x 0) ∧
      ∀ a, 96 ≤ a → a < 13410 → M' a = memC F.toEnv.cd Bh Z0 Z1 Z2 Z3 a := by
  have hl := shakeK_length (ctIn F.toEnv.cd)
  have cdz : ∀ i, F.cdsize ≤ i → F.toEnv.cd i = 0 := by
    intro i hi
    rw [Fr.cd]
    show UInt8.ofNat (I.getD i 0) = 0
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [← Fr.size]; exact hi)]
    rfl
  obtain ⟨M1, hlow1, hb1, s1⟩ := stage_pre44g Fr.code cdz 1090 962 132 hp
    [258, 21380, 783, 128, 0xfdb52ce7, 0x24ad318] (memC F.toEnv.cd Bh Z0 Z1 Z2 Z3) (shakeK (ctIn F.toEnv.cd)) hl
    (memC_hi _ _ _ _ _ _) (memC_str _ _ _ _ _ _) hno
  obtain ⟨f64, f32, fct⟩ := memC_facts F.toEnv.cd Bh Z0 Z1 Z2 Z3
  obtain ⟨n, -, hs⟩ := tape_link44 F.toEnv.cd y c hc
  -- the refill routine
  have HA := helper170Ans_img SC
  have hbz : L17e.J.Bz M1 := by
    intro x hx
    rcases hx with hx | hx
    · rw [hlow1 x (by omega)]; exact memC_lo _ _ _ _ _ _ x hx
    · exact hb1 x hx
  have h64 : wordAt M1 64 = 21794 := by
    rw [Rec.wordAt_congr _ _ 64 (fun j hj => hlow1 _ (by omega))]; exact f64
  have h32 : wordAt M1 13410 = 32 := by
    rw [Rec.wordAt_congr _ _ 13410 (fun j hj => hlow1 _ (by omega))]; exact f32
  have hct : readMem M1 13442 32 = ctIn F.toEnv.cd := by
    rw [rm_ext _ (memC F.toEnv.cd Bh Z0 Z1 Z2 Z3) 13442 13442 32 (fun j hj => hlow1 _ (by omega))]; exact fct
  have hctb := ctIn_bytes F.toEnv.cd
  have hctl : (ctIn F.toEnv.cd).length = 32 := by simp [ctIn]
  have hout : F.toEnv.call hp (readMem M1 13442 32) = some (shakeK (ctIn F.toEnv.cd)) := by
    rw [hct]
    exact HA.shake _ hctb (by rw [hctl]; decide) (by rw [hctl]; decide)
  obtain ⟨M2, rds2, buf2, s2, hb2, hpoly, hlow2⟩ := L17e.J.rf_run Fr.code keccakF HA.perm
    (fun S _ i => keccakF_lt S i) cdz (fw :: 0x800 :: 13410 :: 0xc08 :: R44 hp) M1 136 (shakeK (ctIn F.toEnv.cd))
    hbz h64 h32 (shakeK (ctIn F.toEnv.cd)) hout (shakeK_length _) (shakeK_lt _) n c (by rw [hct]; exact hs)
  have s3 := post44 Fr.code SC (R44 hp) M2 rds2 buf2 (fun x hx => hb2 x (Or.inr hx)) c
    (fun k _ => MLDSA.KS.H44.sample_lt44 _ _ c hs k) hpoly
  refine ⟨writeMem M2 13410 (L12e.fwdOut fun k => (transformE false c).getD k 0),
    L12e.fwdOut fun k => (transformE false c).getD k 0, ?_, L12h.fwdOut65_ntt c, ?_, ?_⟩
  · rw [stC_eq, hl]
    exact run_trans s1 (run_trans s2 s3)
  · intro x hx
    have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
    rw [wm_in _ _ _ _ (by omega) (by rw [hBl]; omega), show 13410 + x - 13410 = x by omega]
  · intro a h1 h2
    rw [wm_out _ _ _ _ (Or.inl h2), hlow2 a h1 h2, hlow1 a (by omega)]

/-- **The challenge stage of the generic ML-DSA-44 verifier holds**, for every immutables. -/
theorem chalStage44_proved (hp hh fw mx : Nat) : ChalStage44 hp hh fw mx := by
  intro F I Fr SC Bh Z0 Z1 Z2 Z3 y c hc
  by_cases hno : (accepted 39 217 ((shakeK (ctIn F.toEnv.cd)).drop 8)).length = 39
  · exact chal_first F hp hh fw mx I Fr SC Bh Z0 Z1 Z2 Z3 y c hc hno
  · exact chal_refill F hp hh fw mx I Fr SC Bh Z0 Z1 Z2 Z3 y c hc hno

end L17e
