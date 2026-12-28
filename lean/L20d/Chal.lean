/- SPDX-License-Identifier: MIT
   L20d: the challenge stage of the generic ML-DSA-44 verifier for any slot sl (L17e/First.lean and
   L17e/Chal.lean are the case sl = 13410 of the digest entry; the context entry's slot is P + 13152).

   `tape_link44g` / `tape_first44g`: L17e's tape lemmas for any 32 bytes c~. `stage_pre44s` (1969 -> 3537) and
   `post44s` (2496 -> 2004): L17e's `stage_pre44g` and `post44` with the slot symbolic. `chal44s`: from 1969 to
   2004, the forward NTT of the challenge c at sl, under the memory facts of pc 1969. -/
import L20d.Stage
import L20d.RRun
import L17e.Chal

set_option autoImplicit false

namespace L20d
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
open MLDSA.KS.Host (PolyAt shakeK shakeK_length shakeK_lt keccakF keccakF_lt absorb blocks tapeN tapeN_lt
  map_toNat_ofNat map_ofNat_toNat signs_of draws_of sgn8_congr getD_append_l shake256_tape)
open L17e (SubCalls44 helper170Ans_img loop1R loop2R ent1R ent2R guard_bytes fwd_raw_call fwd_draw_call)
open L20d.J (wa wn)

/-- **nist-lean's challenge on y blocks is the challenge of the verifier's tape**, for any 32 bytes c~. -/
theorem tape_link44g (ct : List Nat) (hct : ∀ v ∈ ct, v < 256) (y : Nat) (c : Nat → Nat)
    (hc : sampleEvm .l44 (signs (shake256 (ct.map UInt8.ofNat) (136 * y)))
      (draws (shake256 (ct.map UInt8.ofNat) (136 * y))) = some c) :
    ∃ n, y = n + 1 ∧ sampleNoble .l44 (Rec.sgnOf (shakeK ct))
      ((shakeK ct).drop 8 ++ blocks keccakF n (absorb keccakF ct)) = some c := by
  rw [sample_eq] at hc
  cases y with
  | zero =>
    exfalso
    have e : shake256 (ct.map UInt8.ofNat) (136 * 0) = [] :=
      List.eq_nil_of_length_eq_zero (by rw [shake256_length])
    rw [e] at hc
    unfold sampleNoble Ball.runN at hc
    cases hn : Ball.noble Level.l44.tau (256 - Level.l44.tau) (signs []) Ball.zero ((draws []).map (· % 256)) with
    | none => rw [hn] at hc; cases hc
    | some r =>
      have := MLDSA.KS.Rec.noble_len _ _ _ _ _ r hn
      have e0 : (accepted Level.l44.tau (256 - Level.l44.tau) []).length = 0 := by
        cases h : Level.l44.tau with
        | zero => simp [Level.tau] at h
        | succ k => rfl
      rw [show (List.map (fun x => x % 256) (draws [])) = ([] : List Nat) from rfl, e0] at this
      exact absurd this (by decide)
  | succ n =>
    refine ⟨n, rfl, ?_⟩
    have ht := shake256_tape (ct.map UInt8.ofNat) n
    rw [map_toNat_ofNat _ hct] at ht
    have ht' : shake256 (ct.map UInt8.ofNat) (136 * (n + 1)) =
        (tapeN shakeK keccakF n ct).map UInt8.ofNat := by
      rw [← ht, map_ofNat_toNat]
    have hb : ∀ v ∈ tapeN shakeK keccakF n ct, v < 256 := tapeN_lt _ _ n _ (shakeK_lt _)
    rw [ht', signs_of _ hb (by unfold tapeN; rw [List.length_append, shakeK_length]; omega), draws_of _ hb] at hc
    have e1 : Rec.sgnOf (tapeN shakeK keccakF n ct) = Rec.sgnOf (shakeK ct) :=
      sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [shakeK_length]; omega))
    have e2 : (tapeN shakeK keccakF n ct).drop 8 =
        (shakeK ct).drop 8 ++ blocks keccakF n (absorb keccakF ct) :=
      List.drop_append_of_le_length (by rw [shakeK_length]; decide)
    rw [e1, e2] at hc
    exact hc

/-- When the first block supplies the 39 draws, the challenge is the one of the first block. -/
theorem tape_first44g (ct : List Nat) (hct : ∀ v ∈ ct, v < 256) (y : Nat) (c : Nat → Nat)
    (hc : sampleEvm .l44 (signs (shake256 (ct.map UInt8.ofNat) (136 * y)))
      (draws (shake256 (ct.map UInt8.ofNat) (136 * y))) = some c)
    (hno : (accepted 39 217 ((shakeK ct).drop 8)).length = 39) :
    sampleNoble .l44 (Rec.sgnOf (shakeK ct)) ((shakeK ct).drop 8) = some c := by
  obtain ⟨n, _, h⟩ := tape_link44g ct hct y c hc
  exact MLDSA.KS.H44.sample_first44 _ _ _ (fun v hv => shakeK_lt _ v (List.mem_of_mem_drop hv)) c hno h

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- **The challenge stage before the refill**, from pc 1969 to the entry of the refill routine at 3537. -/
theorem stage_pre44s (C : VCode44 E hp hh fw mx) (sl : Nat) (hs : sl + 2^20 < 2^32) (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (x4 x5 x6 x7 : Nat) (R : List Nat) (mem : Nat → Nat) (out : List Nat)
    (hlen : out.length = 136) (hmem : ∀ a, sl ≤ a → mem a < 256)
    (hstr : ∀ j, j < 136 → mem ((sl + 1848) + j) = out.getD j 0) (hno : (accepted 39 217 (out.drop 8)).length ≠ 39) :
    ∃ M : Nat → Nat, (∀ a, a < (sl + 1856) → M a = mem a) ∧ (∀ a, sl ≤ a → M a < 256) ∧
      Run E ⟨1969, 1 :: (sl + 1848) :: fw :: 128 :: sl :: 0 :: x4 :: x5 :: x6 :: x7 :: R, mem, 136⟩ out
        ⟨3537, sl :: x7 :: (sl + 2016) :: 0x9c0 :: fw :: 0x800 :: sl :: 0xc08 :: x4 :: x5 :: x6 :: x7 :: R, M, 136⟩
        out := by
  have s := to_filter1 C sl hs (x4 :: x5 :: x6 :: x7 :: R) mem out
  obtain ⟨mem2, em2⟩ : ∃ x, x = writeMem mem (sl + 1984) ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) :=
    ⟨_, rfl⟩
  rw [← em2] at s
  obtain ⟨sw, esw⟩ : ∃ x, x = wordAt mem2 (sl + 1848) := ⟨_, rfl⟩
  rw [← esw] at s
  obtain ⟨hm2, hstr2⟩ := guard_mem sl mem out hmem hstr _ (by simp) (guard_bytes E)
  rw [← em2] at hm2 hstr2
  have hgz : ∀ t, 128 ≤ t → t < 192 → mem2 ((sl + 1856) + t) = 0 := by
    intro t h1 h2
    rw [em2, wm_in _ _ _ _ (by omega) (by simp only [List.length_map, List.length_range]; omega)]
    have e : ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD ((sl + 1856) + t - (sl + 1984)) 0 =
        (E.toEnv.cd (E.cdsize + ((sl + 1856) + t - (sl + 1984)))).toNat := by
      rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
      rfl
    rw [e, cdz _ (by omega)]
    rfl
  -- the clamped memory of the filters
  obtain ⟨K2, eK2⟩ : ∃ x, x = clampM sl mem2 := ⟨_, rfl⟩
  have hK2 : ∀ a, K2 a < 256 := by rw [eK2]; exact clampM_lt sl mem2 hm2
  have hgzK : ∀ t, 128 ≤ t → t < 192 → K2 ((sl + 1856) + t) = 0 := fun t h1 h2 => by
    rw [eK2, clampM_hi _ _ _ (by omega)]; exact hgz t h1 h2
  have eS : lst (fun t => K2 ((sl + 1856) + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show K2 ((sl + 1856) + (0 + t)) = _
    rw [eK2, clampM_hi _ _ _ (by omega), getD_drop, show (sl + 1856) + (0 + t) = (sl + 1848) + (8 + t) by omega,
      hstr2 _ (by omega)]
  have eSm : lst (fun t => mem2 ((sl + 1856) + t)) 0 192 = lst (fun t => K2 ((sl + 1856) + t)) 0 192 := by
    apply lst_congr; intro t _ _; show mem2 _ = K2 _; rw [eK2, clampM_hi _ _ _ (by omega)]
  have hA : (accepted 39 217 (lst (fun t => mem2 ((sl + 1856) + t)) 0 192)).length = 39 := by
    rw [eSm]
    exact accepted_zeros (fun t => K2 ((sl + 1856) + t)) 128 39 217 0 (by decide) (fun t h1 h2 => by
      show K2 ((sl + 1856) + (0 + t)) = 0
      rw [Nat.zero_add]; exact hgzK t h1 h2)
  -- the first filter
  obtain ⟨r1, w1, mem3, I1, hlow1, Z1, hz1, R1⟩ := filter_runQR E B1 2927 3186 3005 3132 217 2923 24 b1_ok
    (loop1R C) (ent1R C) sl mem2 hm2 (sl + 1856) 192 39 (by omega) (by decide) (by omega) hA 2666 (C.jd 2666 (by decide))
    (M4a :: M3f :: 24 :: 0xafc :: M4c :: sw :: M8b :: M3f :: fw :: 128 :: sl :: 1 :: x4 :: x5 :: x6 :: x7 :: R)
    136 out
    (fun r w => ZInv K2 (sl + 1856) 128 39 217 (accepted 39 217 (lst (fun t => K2 ((sl + 1856) + t)) 0 128)) r w)
    (fun r w mm I Z hF => zinv_step44 B1 217 24 b1_ok K2 (sl + 1856) 192 128 39 _ _ r w mm
      (fun t a b => hgzK t a (by omega)) (by rw [← eK2] at I; exact I) Z hF)
    (by rw [← clampM_word sl mem2 (sl + 1856) (by omega), ← eK2]
        exact zinv_init K2 hK2 (sl + 1856) 128 39 217 (fun t a b => hgzK t a (by omega)))
  rw [← eK2, eSm] at I1
  rw [eS] at Z1
  have hb1 := (flg_zero B1 w1 I1.wlt b1_ok.hi).mp hz1
  have hA' : (accepted 39 217 (lst (fun t => K2 ((sl + 1856) + t)) 0 192)).length = 39 := by rw [← eSm]; exact hA
  have hr1 : r1 + 39 ≤ 192 := by
    have := linv_len K2 (sl + 1856) 192 39 217 _ r1 w1 (clampM sl mem3) hA' I1
    omega
  have hr1z : r1 ≤ 128 := Z1.le
  have sp1 := split24_44 K2 (sl + 1856) r1 w1 (clampM sl mem3) 192 (by omega) I1.near I1.far hb1
  rw [I1.acc] at sp1
  have hl2 : (accepted 15 241 (lst (fun t => clampM sl mem3 ((sl + 1856) + r1 + 24 + t)) 0 (168 - r1))).length = 15 := by
    have := congrArg List.length sp1
    rw [hA', List.length_append, lst_length, show 192 - r1 - 24 = 168 - r1 by omega] at this
    omega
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
  replace s : Run E ⟨1969, 1 :: (sl + 1848) :: fw :: 128 :: sl :: 0 :: x4 :: x5 :: x6 :: x7 :: R, mem, 136⟩ out
    ⟨2811, 0xc78 :: ((sl + 1856) + r1 + 24) :: 0xafc :: M4c :: sw :: M8b :: M3f :: fw :: 128 :: sl :: 1 :: x4 :: x5 ::
      x6 :: x7 :: R, mem4, 136⟩ out := by rw [em4]; exact s
  replace s := run_trans s (run_jump E 2811 3192 _ _ _ _ (C.byte 2811 86 (by decide +kernel)) (C.jd 3192 (by decide)))
  have e43 : ∀ a, a < (sl + 2048) → mem4 a = mem3 a := by
    intro a ha
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))]
  obtain ⟨K4, eK4⟩ : ∃ x, x = clampM sl mem4 := ⟨_, rfl⟩
  have hK4 : ∀ a, K4 a < 256 := by rw [eK4]; exact clampM_lt sl mem4 hm4
  have eS2 : ∀ len, (sl + 1856) + r1 + 24 + len ≤ (sl + 2048) →
      lst (fun t => K4 ((sl + 1856) + r1 + 24 + t)) 0 len = lst (fun t => clampM sl mem3 ((sl + 1856) + r1 + 24 + t)) 0 len := by
    intro len hl
    apply lst_congr
    intro t _ ht
    show K4 _ = clampM sl mem3 _
    rw [eK4, clampM_hi _ _ _ (by omega), clampM_hi _ _ _ (by omega), e43 _ (by omega)]
  have eS2m : lst (fun t => mem4 ((sl + 1856) + r1 + 24 + t)) 0 (168 - r1) =
      lst (fun t => K4 ((sl + 1856) + r1 + 24 + t)) 0 (168 - r1) := by
    apply lst_congr; intro t _ _; show mem4 _ = K4 _; rw [eK4, clampM_hi _ _ _ (by omega)]
  -- the zeros after the candidates, as the second filter reads them
  have hg3 : ∀ a, (sl + 1856) + r1 + 24 ≤ a → (sl + 1984) ≤ a → a < (sl + 2048) → clampM sl mem3 a = 0 := by
    intro a a1 a2 a3
    by_cases hw : a < (sl + 1856) + r1 + 32
    · have := I1.near (a - ((sl + 1856) + r1)) (by omega) (by omega)
      rw [show (sl + 1856) + r1 + (a - ((sl + 1856) + r1)) = a by omega] at this
      rw [this]
      exact Z1.zero _ (by omega) (by omega)
    · rw [I1.far a (by omega)]
      have := hgzK (a - (sl + 1856)) (by omega) (by omega)
      rw [show (sl + 1856) + (a - (sl + 1856)) = a by omega] at this
      exact this
  have hg4 : ∀ t, 104 - r1 ≤ t → t < 104 - r1 + 32 → K4 ((sl + 1856) + r1 + 24 + t) = 0 := by
    intro t a1 a2
    rw [eK4, clampM_hi _ _ _ (by omega), e43 _ (by omega), ← clampM_hi sl mem3 _ (by omega)]
    exact hg3 _ (by omega) (by omega) (by omega)
  obtain ⟨r2, w2, mem5, I2, hlow2, Z2, hz2, R2⟩ := filter_runQR E B2 3196 3186 3274 3401 241 3192 15 b2_ok
    (loop2R C) (ent2R C) sl mem4 hm4 ((sl + 1856) + r1 + 24) (168 - r1) 15 (by omega) (by decide) (by omega)
    (by rw [eS2m, eS2 _ (by omega)]; exact hl2) 2812 (C.jd 2812 (by decide))
    (M4c :: sw :: M8b :: M3f :: fw :: 128 :: sl :: 1 :: x4 :: x5 :: x6 :: x7 :: R) 136 out
    (fun r w => ZInv K4 ((sl + 1856) + r1 + 24) (104 - r1) 15 241
      (accepted 15 241 (lst (fun t => K4 ((sl + 1856) + r1 + 24 + t)) 0 (104 - r1))) r w)
    (fun r w mm I Z hF => zinv_step44 B2 241 15 b2_ok K4 ((sl + 1856) + r1 + 24) (168 - r1) (104 - r1) 15 _ _ r w mm hg4
      (by rw [← eK4] at I; exact I) Z hF)
    (by rw [← clampM_word sl mem4 _ (by omega), ← eK4]
        exact zinv_init K4 hK4 ((sl + 1856) + r1 + 24) (104 - r1) 15 241 hg4)
  rw [← eK4, eS2m] at I2
  have hb2 := (flg_zero B2 w2 I2.wlt b2_ok.hi).mp hz2
  have hr2 : 15 ≤ 168 - r1 - r2 := linv_len K4 ((sl + 1856) + r1 + 24) (168 - r1) 15 241 _ r2 w2 (clampM sl mem5)
    (by rw [eS2 _ (by omega)]; exact hl2) I2
  -- the cursor lies beyond the place that 39 draws within the candidates would leave
  have hrr : 90 ≤ r1 + r2 := by
    apply Classical.byContradiction
    intro c
    apply hno
    have e2 := accepted_take (pend K4 ((sl + 1856) + r1 + 24) r2 w2) 15 0 241 0 (104 - r1 - r2 - 15) (fun t ht => by
      show (if 0 + t < 32 then bt (0 + t) w2 else _) ≤ 241 + t
      rw [if_pos (by omega), Nat.zero_add]
      have := hb2 t (by omega)
      rw [b2_ok.lo t ht] at this; exact this)
    rw [show 15 + 0 = 15 from rfl, show 15 + (104 - r1 - r2 - 15) = 104 - r1 - r2 by omega, Z2.acc, accepted_zero,
      List.append_nil, eS2 _ (by omega)] at e2
    have sp := split24_44 K2 (sl + 1856) r1 w1 (clampM sl mem3) 128 (by omega) I1.near I1.far hb1
    rw [Z1.acc, show 128 - r1 - 24 = 104 - r1 by omega] at sp
    rw [sp, List.length_append, lst_length, e2, lst_length]
  have hm5 : ∀ a, sl ≤ a → mem5 a < 256 := fun a ha => by
    have := I2.bytes a; rw [clampM_hi sl mem5 a ha] at this; exact this
  replace s := run_trans s R2
  -- the last two words of the record, the tests, the refill branch
  replace s := run_trans s (run_jumpdest E 2812 2813 rfl _ _ _ _ (C.byte 2812 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 2813 s2813 96 k2813 2909 rfl _ _ _ _ _ _ (r2813 E _ _ _ _ _ _ _ _ _ _ _ _))
  rw [show wadd sl 0x840 = (sl + 2112) from wa (by omega) (by omega), show wadd sl 0x860 = (sl + 2144) from wa (by omega) (by omega),
    show wadd sl 0x7b1 = (sl + 1969) from wa (by omega) (by omega), if_pos (show (sl + 1969) < (sl + 1856) + r1 + 24 + r2 by omega)] at s
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 (sl + 2112) (wadd (wxor M3f w2) M4c)) (sl + 2144)
    (wand (wor (wmul (bt 3 sw) C0) (wmul (bt 4 sw) C1)) M8b) := ⟨_, rfl⟩
  have hm6 : ∀ a, sl ≤ a → mem6 a < 256 := by
    rw [em6]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm5)
  replace s : Run E ⟨1969, 1 :: (sl + 1848) :: fw :: 128 :: sl :: 0 :: x4 :: x5 :: x6 :: x7 :: R, mem, 136⟩ out
    ⟨2909, 0x7bc :: 0 :: 1 :: fw :: 128 :: sl :: 1 :: x4 :: x5 :: x6 :: x7 :: R, mem6, 136⟩ out := by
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
  rw [show wadd sl 0x7e0 = (sl + 2016) from wa (by omega) (by omega)] at s
  replace s := run_trans s (run_jump E 2495 3537 _ _ _ _ (C.byte 2495 86 (by decide +kernel)) (C.jd 3537 (by decide)))
  refine ⟨mstore mem6 (sl + 2016) 64, ?_, mstore_lt_hi _ _ _ _ hm6, s⟩
  intro a ha
  rw [mstore_out _ _ _ _ (Or.inl (by omega)), em6, mstore_out _ _ _ _ (Or.inl (by omega)),
    mstore_out _ _ _ _ (Or.inl (by omega)), hlow2 a (by omega), em4,
    mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow1 a (by omega), em2,
    wm_out _ _ _ _ (Or.inl (by omega))]

/-- **After the refill**: from the return of the refill routine at 2496 to 2004, the forward kernel's answer on
    the challenge c (lanes at (sl + 2048)) written at 13410. -/
theorem post44s (C : VCode44 E hp hh fw mx) (sl : Nat) (hs : sl + 2^20 < 2^32) (SC : SubCalls44 E hp fw mx L12f.img170) (R : List Nat)
    (M : Nat → Nat) (rds : Nat) (buf : List Nat) (hM : ∀ x, sl ≤ x → M x < 256) (c : Nat → Nat)
    (hcq : ∀ k, k < 256 → c k < 8380417) (hpoly : PolyAt M (sl + 2048) (fun k => c (lane k))) :
    Run E ⟨2496, fw :: 2048 :: sl :: 3080 :: R, M, rds⟩ buf
      ⟨2004, 1 :: R, writeMem M sl (L12e.fwdOut fun k => (transformE false c).getD k 0), 3080⟩
      (L12e.fwdOut fun k => (transformE false c).getD k 0) := by
  have s := run_jumpdest E 2496 2497 rfl (fw :: 2048 :: sl :: 3080 :: R) M rds buf (C.byte 2496 91 (by decide +kernel))
  replace s := run_trans s (run_segV44 C 2497 s2497 3 k2497 2500 rfl _ _ _ _ _ _ (r2497 E _ _))
  replace s := run_trans s (run_jump E 2500 1995 _ _ _ _ (C.byte 2500 86 (by decide +kernel)) (C.jd 1995 (by decide)))
  replace s := run_trans s (run_jumpdest E 1995 1996 rfl _ _ _ _ (C.byte 1995 91 (by decide +kernel)))
  replace s := run_trans s (run_segV44 C 1996 s1996 7 k1996 2003 rfl _ _ _ _ _ _ (r1996 E _ _ _ _ _))
  rw [show wadd sl 0x800 = (sl + 2048) from wa (by omega) (by omega)] at s
  have hcall := fwd_raw_call SC (readMem M (sl + 2048) 2048) (rm_length _ _ _) c hcq
    (raw_words M (sl + 2048) (fun x hx => hM x (by omega)) c hpoly)
  have s2 := run_call E 2003 2004 rfl E.toEnv.gas fw (sl + 2048) 2048 sl 3080 R M rds buf
    (C.byte 2003 250 (by decide +kernel)) _ hcall
  have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
  rw [hBl, List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)] at s2
  exact run_trans s s2

end


/-- **The challenge stage of the generic ML-DSA-44 verifier, slot sl**: from 1969 to 2004, the forward NTT of
    nist-lean's challenge c (sampled from SHAKE256 of the 32 bytes c~ at sl + 32) written at sl. -/
theorem chal44s {E : Env3} {hp hh fw mx : Nat} (C : VCode44 E hp hh fw mx) (SC : SubCalls44 E hp fw mx L12f.img170)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (sl : Nat) (hs : sl + 2^20 < 2^32) (hs0 : 96 ≤ sl)
    (x4 x5 x6 : Nat) (R : List Nat) (mem : Nat → Nat) (ct : List Nat)
    (hctb : ∀ v ∈ ct, v < 256) (hctl : ct.length = 32)
    (hmem : ∀ a, sl ≤ a → mem a < 256) (hlo : ∀ a, a < 96 → mem a < 256)
    (hstr : ∀ j, j < 136 → mem ((sl + 1848) + j) = (shakeK ct).getD j 0)
    (f64 : wordAt mem 64 = sl + 8384) (f32 : wordAt mem sl = 32) (fct : readMem mem (sl + 32) 32 = ct)
    (y : Nat) (c : Poly)
    (hc : sampleEvm .l44 (signs (shake256 (ct.map UInt8.ofNat) (136 * y)))
      (draws (shake256 (ct.map UInt8.ofNat) (136 * y))) = some c) :
    ∃ M' : Nat → Nat,
      Run E ⟨1969, 1 :: (sl + 1848) :: fw :: 128 :: sl :: 0 :: x4 :: x5 :: x6 :: hp :: R, mem, 136⟩ (shakeK ct)
        ⟨2004, 1 :: x4 :: x5 :: x6 :: hp :: R, M', 3080⟩ (L12e.fwdOut fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (sl + x) = (L12e.fwdOut fun k => (transformE false c).getD k 0).getD x 0) ∧
      (∀ a, 96 ≤ a → a < sl → M' a = mem a) ∧ sl + 8384 ≤ wordAt M' 64 ∧ wordAt M' 64 ≤ sl + 9184 := by
  have hl := shakeK_length ct
  have hb := shakeK_lt ct
  have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
  by_cases hno : (accepted 39 217 ((shakeK ct).drop 8)).length = 39
  · obtain ⟨M7, ⟨hKl, _, hrec⟩, hlow, _, s⟩ := stage1 C sl hs (x4 :: x5 :: x6 :: hp :: R) mem (shakeK ct) hl hb
      hmem hstr hno
    have hcall := fwd_draw_call SC _ hKl _ _ hrec
    have s2 := run_call E 2003 2004 rfl E.toEnv.gas fw (sl + 2048) 128 sl 0xc08 (x4 :: x5 :: x6 :: hp :: R) M7 136
      (shakeK ct) (C.byte 2003 250 (by decide +kernel)) _ hcall
    have hsm := tape_first44g ct hctb y c hc hno
    have eC : MLDSA.KS.L5e.drawC44 (fun i => (accepted 39 217 ((shakeK ct).drop 8)).getD i 0)
        (fun i => Rec.sgnOf (shakeK ct) / 2 ^ i % 2) = c := by
      funext k
      have := MLDSA.KS.R44.draw44_sample _ _ c hsm k
      rw [MLDSA.KS.Rec.map_mod _ (fun v hv => hb v (List.mem_of_mem_drop hv))] at this
      exact this
    rw [eC, hBl] at s2
    have w64 : wordAt (writeMem M7 sl ((L12e.fwdOut fun k => (transformE false c).getD k 0).take 3080)) 64 =
        sl + 8384 := by
      rw [← f64]
      apply Rec.wordAt_congr
      intro j hj
      rw [wm_out _ _ _ _ (Or.inl (by omega)), hlow _ (by omega)]
    refine ⟨writeMem M7 sl ((L12e.fwdOut fun k => (transformE false c).getD k 0).take 3080), ?_, ?_, ?_, by omega,
      by omega⟩
    · exact run_trans s s2
    · intro x hx
      rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take, hBl]; omega), show sl + x - sl = x by omega,
        List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)]
    · intro a _ ha
      rw [wm_out _ _ _ _ (Or.inl ha), hlow a (by omega)]
  · obtain ⟨M1, hlow1, hb1, s1⟩ := stage_pre44s C sl hs cdz x4 x5 x6 hp R mem (shakeK ct) hl hmem hstr hno
    obtain ⟨n, -, hsm⟩ := tape_link44g ct hctb y c hc
    have HA := helper170Ans_img SC
    have hbz : L20d.J.Bz sl M1 := by
      intro x hx
      rcases hx with hx | hx
      · rw [hlow1 x (by omega)]; exact hlo x hx
      · exact hb1 x hx
    have h64 : wordAt M1 64 = sl + 8384 := by
      rw [Rec.wordAt_congr _ _ 64 (fun j hj => hlow1 _ (by omega))]; exact f64
    have h32 : wordAt M1 sl = 32 := by
      rw [Rec.wordAt_congr _ _ sl (fun j hj => hlow1 _ (by omega))]; exact f32
    have hct : readMem M1 (sl + 32) 32 = ct := by
      rw [rm_ext _ mem (sl + 32) (sl + 32) 32 (fun j hj => hlow1 _ (by omega))]; exact fct
    have hout : E.toEnv.call hp (readMem M1 (sl + 32) 32) = some (shakeK ct) := by
      rw [hct]
      exact HA.shake _ hctb (by rw [hctl]; decide) (by rw [hctl]; decide)
    obtain ⟨M2, rds2, buf2, s2, hb2, hpoly, hlow2, h642⟩ := L20d.J.rf_run C hs hs0 keccakF HA.perm
      (fun S _ i => keccakF_lt S i) cdz (fw :: 0x800 :: sl :: 0xc08 :: x4 :: x5 :: x6 :: hp :: R) M1 136 (shakeK ct)
      hbz h64 h32 (shakeK ct) hout (shakeK_length _) (shakeK_lt _) n c (by rw [hct]; exact hsm)
    have s3 := post44s C sl hs SC (x4 :: x5 :: x6 :: hp :: R) M2 rds2 buf2 (fun x hx => hb2 x (Or.inr hx)) c
      (fun k _ => MLDSA.KS.H44.sample_lt44 _ _ c hsm k) hpoly
    have w64 : wordAt (writeMem M2 sl (L12e.fwdOut fun k => (transformE false c).getD k 0)) 64 = sl + 9184 := by
      rw [← h642]
      apply Rec.wordAt_congr
      intro j hj
      rw [wm_out _ _ _ _ (Or.inl (by omega))]
    refine ⟨writeMem M2 sl (L12e.fwdOut fun k => (transformE false c).getD k 0), ?_, ?_, ?_, by omega, by omega⟩
    · exact run_trans s1 (run_trans s2 s3)
    · intro x hx
      rw [wm_in _ _ _ _ (by omega) (by rw [hBl]; omega), show sl + x - sl = x by omega]
    · intro a h1 h2
      rw [wm_out _ _ _ _ (Or.inl h2), hlow2 a h1 h2, hlow1 a (by omega)]

end L20d
