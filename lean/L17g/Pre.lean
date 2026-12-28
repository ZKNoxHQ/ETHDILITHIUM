/- SPDX-License-Identifier: MIT
   L17g: the challenge stage of the generic ML-DSA-87 verifier before the refill (the 87 analog of L12i/Pre.lean and
   L17e's `stage_pre44g`).

   `filter_runQR87`: L17f's `filter_runR87` (a filter of L12i's `LoopR` form with L5k's invariant `LInv87` on the
   clamped memory) carrying an invariant Q of the removals (L16d's `filter_runQR` for the bounds `BOKc87`).

   `stage_pre87g` (3458 -> 5742): as L17f's `stage1_87`, on the 128 candidates followed by the 64 zero bytes of the
   guard (the calldata reads as zero past its end): both filters end (KS `ZInv`, L14c `zinv_step87`), the cursor lies
   beyond 24862 (= slot + 1956), the JUMPI at 3483 sends the run to the refill branch (4648), which stores 64 at
   24922 and jumps to the refill routine at 5742 with return address 4673.

   `memC87_lo`, `memC87_facts`: the memory at 3458 below 96, its free pointer, the length word of c~ and c~. -/
import L17f.First
import L14c.Pre87

set_option autoImplicit false

namespace L17g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L17b L17f
open MLDSA.KS.Rec (flg nxt lst lst_congr lst_of_list bt_wordAt wordAt_lt mstore_in mstore_out getD_drop accepted_take
  accepted_zero lst_length accepted_zeros ZInv zinv_init pend C0 C1 C2 flg_zero)
open MLDSA.KS.H87 (LInv87 BOKc87 linv_step87 linv87_len B1 B2 b1_ok b2_ok M3f M4f M4c M8f SW87 zinv_step87
  split32_87)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.Q (wm_in wm_out rm_ext rm_length)
open L12i (LoopR clampM clampM_hi clampM_lt clampM_mstore clampM_word rm_lt_hi mstore_lt_hi wm_hi map_bytes)

/-- From either test of the loop to the return of the filter, with L5k's invariant on the clamped memory, the
    memory below the stream unchanged and an invariant `Q` of the removals. -/
theorem loop_runQR87Q (E : Env3) (B head ex σ1 σ2 i0 c : Nat) (hB : BOKc87 B i0 c) (L : LoopR E B head ex σ1 σ2)
    (lo : Nat) (memA : Nat → Nat) (mem0 : Nat → Nat) (s0 N n : Nat) (hlo : lo ≤ s0) (A : List Nat) (hn : c ≤ n)
    (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (buf : List Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv87 mem0 s0 N n i0 A r w mem → Q r w → flg B w ≠ 0 →
      Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))) :
    ∀ (d r w : Nat) (mem : Nat → Nat), N - r ≤ n + d → LInv87 mem0 s0 N n i0 A r w (clampM lo mem) →
      (∀ a, a < s0 → mem a = memA a) → Q r w →
      ∀ σ, (σ = σ1 ∨ σ = σ2) →
        ∃ r' w' mem', LInv87 mem0 s0 N n i0 A r' w' (clampM lo mem') ∧ (∀ a, a < s0 → mem' a = memA a) ∧ Q r' w' ∧
          flg B w' = 0 ∧
          Run E ⟨σ, ex :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S, mem, rds⟩ buf
            ⟨ret, (s0 + r') :: w' :: S, mem', rds⟩ buf := by
  intro d
  induction d with
  | zero =>
    intro r w mem hd I hlow hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      exact ⟨r, w, mem, I, hlow, hq, hF, L.ex1 σ hσ (s0 + r) w ret (flg B w) S mem rds buf hret⟩
    · have := (linv_step87 B i0 c hB mem0 s0 N n A r w _ hn hA I hF).2
      omega
  | succ d ih =>
    intro r w mem hd I hlow hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      exact ⟨r, w, mem, I, hlow, hq, hF, L.ex1 σ hσ (s0 + r) w ret (flg B w) S mem rds buf hret⟩
    · obtain ⟨I', hlen⟩ := linv_step87 B i0 c hB mem0 s0 N n A r w _ hn hA I hF
      rw [← clampM_mstore lo mem _ w (by omega), clampM_word lo _ _ (by omega)] at I'
      have hq' := hQ r w _ I hq hF
      rw [← clampM_mstore lo mem _ w (by omega), clampM_word lo _ _ (by omega)] at hq'
      have hlow' : ∀ a, a < s0 → mstore mem (s0 + r) w a = memA a := fun a ha => by
        rw [MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl (by omega))]; exact hlow a ha
      have hc : wadd 1 (s0 + r) = s0 + r + 1 := by
        show (1 + (s0 + r)) % W = _
        rw [Nat.mod_eq_of_lt (by show 1 + (s0 + r) < 2^256; omega)]
        omega
      rw [if_neg hF]
      rcases hσ with rfl | rfl
      · have s1 := L.u1 (s0 + r) w ret S mem rds buf
        rw [hc] at s1
        obtain ⟨r', w', mem', I2, hl2, hq2, hz, R⟩ := ih (r + 1) _ _ (by omega) I' hlow' hq' σ2 (Or.inr rfl)
        rw [show s0 + (r + 1) = s0 + r + 1 by omega] at R
        exact ⟨r', w', mem', I2, hl2, hq2, hz, run_trans s1 R⟩
      · have s1 := L.u2 (s0 + r) w ret S mem rds buf
        rw [hc] at s1
        have s2 := L.t0 (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S (mstore mem (s0 + r) w)
          rds buf
        obtain ⟨r', w', mem', I2, hl2, hq2, hz, R⟩ := ih (r + 1) _ _ (by omega) I' hlow' hq' σ1 (Or.inl rfl)
        rw [show s0 + (r + 1) = s0 + r + 1 by omega] at R
        exact ⟨r', w', mem', I2, hl2, hq2, hz, run_trans s1 (run_trans s2 R)⟩

/-- One filter, from its entry to its return, for a memory whose cells from `lo ≤ s0` on are bytes, with an
    invariant `Q` of the removals. -/
theorem filter_runQR87 (E : Env3) (B head ex σ1 σ2 i0 c ent : Nat) (hB : BOKc87 B i0 c) (L : LoopR E B head ex σ1 σ2)
    (he : ∀ (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
      Run E ⟨ent, s0 :: ret :: S, mem, rds⟩ buf ⟨head, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf)
    (lo : Nat) (mem0 : Nat → Nat) (hm0 : ∀ a, lo ≤ a → mem0 a < 256) (s0 N n : Nat) (hlo : lo ≤ s0) (hn : c ≤ n)
    (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (buf : List Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv87 (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem →
      Q r w → flg B w ≠ 0 → Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))))
    (hq0 : Q 0 (wordAt mem0 s0)) :
    ∃ r w mem, LInv87 (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w
        (clampM lo mem) ∧ (∀ a, a < s0 → mem a = mem0 a) ∧ Q r w ∧ flg B w = 0 ∧
      Run E ⟨ent, s0 :: ret :: S, mem0, rds⟩ buf ⟨ret, (s0 + r) :: w :: S, mem, rds⟩ buf := by
  have s1 := he s0 ret S mem0 rds buf
  have s2 := L.t0 (wordAt mem0 s0) ret s0 S mem0 rds buf
  have hm0' : ∀ a, clampM lo mem0 a < 256 := clampM_lt lo mem0 hm0
  have ew : wordAt (clampM lo mem0) s0 = wordAt mem0 s0 := clampM_word lo mem0 s0 hlo
  have I0 : LInv87 (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) 0 (wordAt mem0 s0)
      (clampM lo mem0) :=
    { wlt := by rw [← ew]; exact wordAt_lt _ _ hm0'
      bytes := hm0'
      far := fun _ _ => rfl
      low := fun _ _ => rfl
      acc := by
        rw [Nat.sub_zero]
        congr 1
        apply lst_congr
        intro t _ _
        show (if t < 32 then bt t (wordAt mem0 s0) else clampM lo mem0 (s0 + 0 + t)) = mem0 (s0 + t)
        by_cases h : t < 32
        · rw [if_pos h, ← ew, bt_wordAt _ _ t hm0' h, clampM_hi lo mem0 _ (by omega)]
        · rw [if_neg h, Nat.add_zero, clampM_hi lo mem0 _ (by omega)] }
  obtain ⟨r, w, mem, I, hlow, hq, hz, R⟩ := loop_runQR87Q E B head ex σ1 σ2 i0 c hB L lo mem0 (clampM lo mem0) s0 N n
    hlo _ hn hA hs ret hret S rds buf Q hQ N 0 (wordAt mem0 s0) mem0 (by omega) I0 (fun _ _ => rfl) hq0 σ1
    (Or.inl rfl)
  rw [Nat.add_zero] at R
  exact ⟨r, w, mem, I, hlow, hq, hz, run_trans s1 (run_trans s2 R)⟩

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- **The challenge stage before the refill**, from pc 3458 to the entry of the refill routine at 5742, when the
    128 candidates of the first block do not supply the 60 draws. -/
theorem stage_pre87g (C : VCode87 E hp hh fw mx) (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (S : List Nat) (mem : Nat → Nat) (out : List Nat)
    (hlen : out.length = 136) (hmem : ∀ a, 22906 ≤ a → mem a < 256)
    (hstr : ∀ j, j < 136 → mem (24754 + j) = out.getD j 0) (hno : (accepted 60 196 (out.drop 8)).length ≠ 60) :
    ∃ M : Nat → Nat, (∀ a, a < 24762 → M a = mem a) ∧ (∀ a, 22906 ≤ a → M a < 256) ∧
      Run E ⟨3458, 1 :: 0x60b2 :: fw :: 128 :: 0x597a :: 0 :: 0x542 :: 0x442 :: 132 :: hp :: 258 :: 0x10904 :: 786 ::
          128 :: 0xfdb52ce7 :: 0x24ad318 :: S, mem, 136⟩ out
        ⟨5742, 22906 :: hp :: 24922 :: 4673 :: fw :: 0x800 :: 22906 :: 0xc08 :: 0x542 :: 0x442 :: 132 :: hp :: 258 ::
          0x10904 :: 786 :: 128 :: 0xfdb52ce7 :: 0x24ad318 :: S, M, 136⟩ out := by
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
  have hgz : ∀ t, 128 ≤ t → t < 192 → mem2 (24762 + t) = 0 := by
    intro t h1 h2
    rw [em2, wm_in _ _ _ _ (by omega) (by simp only [List.length_map, List.length_range]; omega)]
    have e : ((List.range 64).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat).getD (24762 + t - 0x613a) 0 =
        (E.toEnv.cd (E.cdsize + (24762 + t - 0x613a))).toNat := by
      rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
      rfl
    rw [e, cdz _ (by omega)]
    rfl
  -- the clamped memory of the filters
  obtain ⟨K2, eK2⟩ : ∃ x, x = clampM 22906 mem2 := ⟨_, rfl⟩
  have hK2 : ∀ a, K2 a < 256 := by rw [eK2]; exact clampM_lt 22906 mem2 hm2
  have hgzK : ∀ t, 128 ≤ t → t < 192 → K2 (24762 + t) = 0 := fun t h1 h2 => by
    rw [eK2, clampM_hi _ _ _ (by omega)]; exact hgz t h1 h2
  have eS : lst (fun t => K2 (24762 + t)) 0 128 = out.drop 8 := by
    have hl : (out.drop 8).length = 128 := by rw [List.length_drop, hlen]
    rw [← hl]
    apply lst_of_list
    intro t ht
    rw [hl] at ht
    show K2 (24762 + (0 + t)) = _
    rw [eK2, clampM_hi _ _ _ (by omega), getD_drop, show 24762 + (0 + t) = 24754 + (8 + t) by omega,
      hstr2 _ (by omega)]
  have eSm : lst (fun t => mem2 (24762 + t)) 0 192 = lst (fun t => K2 (24762 + t)) 0 192 := by
    apply lst_congr; intro t _ _; show mem2 _ = K2 _; rw [eK2, clampM_hi _ _ _ (by omega)]
  have hA : (accepted 60 196 (lst (fun t => mem2 (24762 + t)) 0 192)).length = 60 := by
    rw [eSm]
    exact accepted_zeros (fun t => K2 (24762 + t)) 128 60 196 0 (by decide) (fun t h1 h2 => by
      show K2 (24762 + (0 + t)) = 0
      rw [Nat.zero_add]; exact hgzK t h1 h2)
  -- the first filter
  obtain ⟨r1, w1, mem3, I1, hlow1, Z1, hz1, R1⟩ := filter_runQR87 E B1 5132 5391 5210 5337 196 32 5128 b1_ok
    (loop1R87 C) (ent1R87 C) 22906 mem2 hm2 24762 192 60 (by omega) (by decide) (by omega) hA 4843
    (C.jd 4843 (by decide))
    (M4f :: M3f :: 32 :: 0x136f :: M4c :: sw :: M8f :: M3f :: fw :: 128 :: 0x597a :: 1 :: 0x542 :: 0x442 :: 132 :: hp ::
      258 :: 0x10904 :: 786 :: 128 :: 0xfdb52ce7 :: 0x24ad318 :: S) 136 out
    (fun r w => ZInv K2 24762 128 60 196 (accepted 60 196 (lst (fun t => K2 (24762 + t)) 0 128)) r w)
    (fun r w mm I Z hF => zinv_step87 B1 196 32 b1_ok K2 24762 192 128 60 _ _ r w mm
      (fun t a b => hgzK t a (by omega)) (by rw [← eK2] at I; exact I) Z hF)
    (by rw [← clampM_word 22906 mem2 24762 (by omega), ← eK2]
        exact zinv_init K2 hK2 24762 128 60 196 (fun t a b => hgzK t a (by omega)))
  rw [← eK2, eSm] at I1
  rw [eS] at Z1
  have hb1 := (flg_zero B1 w1 I1.wlt b1_ok.hi).mp hz1
  have hA' : (accepted 60 196 (lst (fun t => K2 (24762 + t)) 0 192)).length = 60 := by rw [← eSm]; exact hA
  have hr1z : r1 ≤ 128 := Z1.le
  have sp1 := split32_87 K2 24762 r1 w1 192 (by omega) hb1
  rw [I1.acc] at sp1
  have hl2 : (accepted 28 228 (lst (fun t => K2 (24762 + r1 + 32 + t)) 0 (160 - r1))).length = 28 := by
    have := congrArg List.length sp1
    rw [hA', List.length_append, lst_length, show 192 - r1 - 32 = 160 - r1 by omega] at this
    omega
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
  have e43 : ∀ a, a < 24954 → mem4 a = mem3 a := by
    intro a ha
    rw [em4, mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega))]
  obtain ⟨K4, eK4⟩ : ∃ x, x = clampM 22906 mem4 := ⟨_, rfl⟩
  have hK4 : ∀ a, K4 a < 256 := by rw [eK4]; exact clampM_lt 22906 mem4 hm4
  have eS2 : ∀ len, 24762 + r1 + 32 + len ≤ 24954 →
      lst (fun t => K4 (24762 + r1 + 32 + t)) 0 len = lst (fun t => K2 (24762 + r1 + 32 + t)) 0 len := by
    intro len hl
    apply lst_congr
    intro t _ ht
    show K4 _ = K2 _
    rw [eK4, clampM_hi _ _ _ (by omega), e43 _ (by omega), ← clampM_hi 22906 mem3 _ (by omega), I1.far _ (by omega)]
  have eS2m : lst (fun t => mem4 (24762 + r1 + 32 + t)) 0 (160 - r1) =
      lst (fun t => K4 (24762 + r1 + 32 + t)) 0 (160 - r1) := by
    apply lst_congr; intro t _ _; show mem4 _ = K4 _; rw [eK4, clampM_hi _ _ _ (by omega)]
  have hg4 : ∀ t, 96 - r1 ≤ t → t < 96 - r1 + 32 → K4 (24762 + r1 + 32 + t) = 0 := by
    intro t a1 a2
    rw [eK4, clampM_hi _ _ _ (by omega), e43 _ (by omega), ← clampM_hi 22906 mem3 _ (by omega), I1.far _ (by omega)]
    have := hgzK (r1 + 32 + t) (by omega) (by omega)
    rwa [show 24762 + (r1 + 32 + t) = 24762 + r1 + 32 + t by omega] at this
  obtain ⟨r2, w2, mem5, I2, hlow2, Z2, hz2, R2⟩ := filter_runQR87 E B2 5401 5391 5479 5606 228 28 5397 b2_ok
    (loop2R87 C) (ent2R87 C) 22906 mem4 hm4 (24762 + r1 + 32) (160 - r1) 28 (by omega) (Nat.le_refl _) (by omega)
    (by rw [eS2m, eS2 _ (by omega)]; exact hl2) 4975 (C.jd 4975 (by decide))
    (M4c :: sw :: M8f :: M3f :: fw :: 128 :: 0x597a :: 1 :: 0x542 :: 0x442 :: 132 :: hp :: 258 :: 0x10904 :: 786 ::
      128 :: 0xfdb52ce7 :: 0x24ad318 :: S) 136 out
    (fun r w => ZInv K4 (24762 + r1 + 32) (96 - r1) 28 228
      (accepted 28 228 (lst (fun t => K4 (24762 + r1 + 32 + t)) 0 (96 - r1))) r w)
    (fun r w mm I Z hF => zinv_step87 B2 228 28 b2_ok K4 (24762 + r1 + 32) (160 - r1) (96 - r1) 28 _ _ r w mm hg4
      (by rw [← eK4] at I; exact I) Z hF)
    (by rw [← clampM_word 22906 mem4 _ (by omega), ← eK4]
        exact zinv_init K4 hK4 (24762 + r1 + 32) (96 - r1) 28 228 hg4)
  rw [← eK4, eS2m] at I2
  have hb2 := (flg_zero B2 w2 I2.wlt b2_ok.hi).mp hz2
  have hr2 : 28 ≤ 160 - r1 - r2 := linv87_len K4 (24762 + r1 + 32) (160 - r1) 28 228 _ r2 w2 (clampM 22906 mem5)
    (by rw [eS2 _ (by omega)]; exact hl2) I2
  -- the cursor lies beyond the place that 60 draws within the candidates would leave
  have hrr : 69 ≤ r1 + r2 := by
    apply Classical.byContradiction
    intro c
    apply hno
    have e2 := accepted_take (pend K4 (24762 + r1 + 32) r2 w2) 28 0 228 0 (96 - r1 - r2 - 28) (fun t ht => by
      show (if 0 + t < 32 then bt (0 + t) w2 else _) ≤ 228 + t
      rw [if_pos (by omega), Nat.zero_add]
      have := hb2 t (by omega)
      rw [b2_ok.lo t ht] at this; exact this)
    rw [show 28 + 0 = 28 from rfl, show 28 + (96 - r1 - r2 - 28) = 96 - r1 - r2 by omega, Z2.acc, accepted_zero,
      List.append_nil, eS2 _ (by omega)] at e2
    have sp := split32_87 K2 24762 r1 w1 128 (by omega) hb1
    rw [Z1.acc, show 128 - r1 - 32 = 96 - r1 by omega] at sp
    rw [sp, List.length_append, lst_length, e2, lst_length]
  have hm5 : ∀ a, 22906 ≤ a → mem5 a < 256 := fun a ha => by
    have := I2.bytes a; rw [clampM_hi 22906 mem5 a ha] at this; exact this
  replace s := run_trans s R2
  -- the last two words of the record, the refill test (taken), the refill branch
  replace s := run_trans s (run_jumpdest E 4975 4976 rfl _ _ _ _ (C.byte 4975 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 4976 s4976 138 k4976 5114 rfl _ _ _ _ _ _ (r4976 E _ _ _ _ _ _ _ _ _ _ _ _))
  rw [show wadd 0x597a 0x840 = 0x61ba by decide, show wadd 0x597a 0x860 = 0x61da by decide,
    show wadd 0x597a 0x7a4 = 0x611e by decide, if_pos (show 0x611e < 24762 + r1 + 32 + r2 by omega)] at s
  replace s := run_trans s (run_jump E 5114 3469 _ _ _ _ (C.byte 5114 86 (by decide +kernel)) (C.jd 3469 (by decide)))
  replace s := run_trans s (run_jumpdest E 3469 3470 rfl _ _ _ _ (C.byte 3469 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 3470 s3470 5 k3470 3475 rfl _ _ _ _ _ _ (r3470 E _ _ _ _))
  replace s := run_trans s (run_jumpi_no E 3475 3476 rfl _ _ _ _ _ _ (C.byte 3475 87 (by decide +kernel))
    (by decide +kernel))
  replace s := run_trans s (run_segV C 3476 s3476 7 k3476 3483 rfl _ _ _ _ _ _ (r3476 E _ _ _ _ _ _))
  replace s := run_trans s (run_jumpi_yes E 3483 4648 1 _ _ _ _ (C.byte 3483 87 (by decide +kernel)) (by decide)
    (C.jd 4648 (by decide)))
  replace s := run_trans s (run_jumpdest E 4648 4649 rfl _ _ _ _ (C.byte 4648 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 4649 s4649 23 k4649 4672 rfl _ _ _ _ _ _ (r4649 E _ _ _ _ _ _ _ _ _ _))
  rw [show wadd 0x597a 0x7e0 = 24922 by decide] at s
  replace s := run_trans s (run_jump E 4672 5742 _ _ _ _ (C.byte 4672 86 (by decide +kernel)) (C.jd 5742 (by decide)))
  obtain ⟨mem6, em6⟩ : ∃ x, x = mstore (mstore mem5 0x61ba (wadd (wxor M3f w2) M4c)) 0x61da
    (SW87 (bt 4 sw) (bt 5 sw) (bt 6 sw) (bt 7 sw)) := ⟨_, rfl⟩
  have hm6 : ∀ a, 22906 ≤ a → mem6 a < 256 := by
    rw [em6]; exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hm5)
  refine ⟨mstore mem6 24922 64, ?_, mstore_lt_hi _ _ _ _ hm6, ?_⟩
  · intro a ha
    rw [mstore_out _ _ _ _ (Or.inl (by omega)), em6, mstore_out _ _ _ _ (Or.inl (by omega)),
      mstore_out _ _ _ _ (Or.inl (by omega)), hlow2 a (by omega), em4,
      mstore_out _ _ _ _ (Or.inl (by omega)), mstore_out _ _ _ _ (Or.inl (by omega)), hlow1 a (by omega), em2,
      wm_out _ _ _ _ (Or.inl (by omega))]
  · rw [em6]; exact s

end

/-! ### The memory at pc 3458 -/

theorem mstore_byte87 (M : Nat → Nat) (c v a : Nat) (h : M a < 256) : mstore M c v a < 256 := by
  unfold mstore
  split
  · exact Nat.mod_lt _ (by decide)
  · exact h

theorem memC87_lo (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) (T : List Nat) (a : Nat) (h : a < 96) :
    memC87 cd B Z T a < 256 := by
  unfold memC87
  rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
  apply mstore_byte87
  apply mstore_byte87
  unfold memD87
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega))]
  unfold memZ87
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega))]
  unfold memT87
  rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
  apply mstore_byte87; apply mstore_byte87; apply mstore_byte87; apply mstore_byte87
  apply mstore_byte87
  show (0 : Nat) < 256
  decide

theorem memC87_facts (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) (T : List Nat) :
    wordAt (memC87 cd B Z T) 64 = 34434 ∧ wordAt (memC87 cd B Z T) 22906 = 64 ∧
      readMem (memC87 cd B Z T) 22938 64 = ctIn87 cd := by
  have e : ∀ a, a < 24754 → memC87 cd B Z T a = mstore (mstore (memD87 cd B Z) 64 34434) 22906 64 a := by
    intro a ha
    unfold memC87
    rw [writeMem_out _ _ _ _ (Or.inl ha)]
  refine ⟨?_, ?_, ?_⟩
  · rw [Rec.wordAt_congr _ (mstore (memD87 cd B Z) 64 34434) 64 (fun j hj => by
      rw [e _ (by omega), Rec.mstore_out _ _ _ _ (Or.inl (by omega))])]
    exact Rec.wordAt_mstore _ _ _ (by decide)
  · rw [Rec.wordAt_congr _ (mstore (mstore (memD87 cd B Z) 64 34434) 22906 64) 22906 (fun j hj => e _ (by omega))]
    exact Rec.wordAt_mstore _ _ _ (by decide)
  · rw [rm_ext _ (mstore (mstore (memD87 cd B Z) 64 34434) 22906 64) 22938 22938 64 (fun j hj => e _ (by omega))]
    exact memD_ct87 cd B Z

end L17g
