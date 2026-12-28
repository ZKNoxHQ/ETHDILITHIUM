/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/ULoop.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the generic absorb loop of the inlined helper (L2d's `Helper/U/Loop.lean`, relocated by +1135), from the
   checks of L4e/UChecks*.lean and the hand runs of L4e/UHand.lean. The calldata is `mI I` (the marker word, then
   the input); the block k is read at the absolute offset `32 + 136 k`, which is the word at 288 between two
   permutations. The state at the end of the rounds (pc 13532) after k full blocks: the lanes are
   `chainS keccakF I k`, the label is 1858 (CONTINUE), the word at 288 is `32 + 136 k`. -/
import L16i.HK.UDefs
import L16i.HK.UHand
import L16i.HK.Perm
import L16i.HK.ShortChecks0
import MLDSA.KS.Helper.U.Loop

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

/-- The calldata of the SHAKE route: the marker word, then the input. -/
abbrev mI (I : List Nat) : List Nat := wordBytes markG ++ I

theorem mI_len (I : List Nat) : (mI I).length = I.length + 32 := by
  simp only [mI, List.length_append, markG_len]; omega

/-- The block bytes of the tape at the absolute offset `32 + b` are the input bytes at `b`. -/
theorem tape_lo (I : List Nat) (b : Nat) (mem : Nat → Nat) (j : Nat) (hj : j < 136) :
    tapeL (mI I) (32 + b) mem (0 + j) = cdOfL I (b + j) := by
  unfold tapeL
  rw [if_pos (by omega), Nat.zero_add, show 32 + b + j = (b + j) + 32 by omega, cd_mark]

theorem stack_split (A : Nat → Nat) (L : Nat) (hL : L < 2 ^ 256)
    (hA : ∀ i, i < 4 → A (57 + i) = L / 2 ^ (64 * (3 - i)) % 2 ^ 64) (st : List Nat) (mem : Nat → Nat)
    (h : StOK (ρA A) st mem finStateS) :
    ∃ w0 w1 w2 w3 w4 w5 w6 cs, st = w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: L :: cs := by
  obtain ⟨w0, w1, w2, w3, w4, w5, w6, ys, rfl, h2⟩ := split7 _ st lowStackS h.1
  obtain ⟨y, cs, rfl, k1, _⟩ := wordsOK_cons _ ys _ _ h2
  exact ⟨w0, w1, w2, w3, w4, w5, w6, cs, by rw [label_val A L y hL hA k1]⟩

/-- The start of `chkFull`. -/
theorem start_full (E : Env3) (I : List Nat) (hcd : E.toEnv.cd = cdOfL I) (off : Nat) (a : Array UInt64)
    (G : Nat → Nat) (hG : ∀ i, i < 4 → extL a G (57 + i) = 1858 / 2 ^ (64 * (3 - i)) % 2 ^ 64)
    (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (extL a G)) st mem finStateS) (M : List Seg)
    (hM : memFull = some M) :
    StOK (ρL 1600 (extL a G) (tapeL I off mem) 0) st (mstore (writeMem mem 80 (blkAt E off)) 288 (off + 136))
      ⟨stackK 1858, M⟩ := by
  have h0 := start_ok a G 1858 (by decide) hG (tapeL I off mem) 0 [(2048, none)] st mem hs
    ⟨fun _ _ => trivial, trivial⟩
  unfold memFull at hM
  obtain ⟨M1, h1, hM⟩ := Option.bind_eq_some_iff.1 hM
  obtain ⟨M2, h2, hM⟩ := Option.bind_eq_some_iff.1 hM
  obtain ⟨M3, h3, h4⟩ := Option.bind_eq_some_iff.1 hM
  have hC := relCtxZ_ok 1600 248 (by decide) (by decide) (extL a G) (envV E (tapeL I off mem) 0) 136 136 0
    (fun j h1 h2 => absurd h2 (by omega))
  have m1 := storeCD_ok _ _ _ hC mem memIn h0.2 80 0 136 M1 h1
  have m2 := storeCD_ok _ _ _ hC _ M1 m1 288 136 32 M2 h2
  have m3 := storeCD_ok _ _ _ hC _ M2 m2 216 168 72 M3 h3
  have m4 := storeCD_ok _ _ _ hC _ M3 m3 72 240 8 M h4
  have e1 := blkAt_eq E I hcd off (envV E (tapeL I off mem) 0).toEnv.cd (fun i hi => by
    show tapeL I off mem (0 + i) = _
    unfold tapeL; rw [if_pos (by omega), Nat.zero_add])
  rw [e1] at m4
  change MemOK _ (writeMem (writeMem (writeMem (writeMem mem 80 (blkAt E off)) 288
    ((List.range 32).map fun i => (tapeL I off mem (136 + i)).toNat)) 216
    ((List.range 72).map fun i => (tapeL I off mem (168 + i)).toNat)) 72
    ((List.range 8).map fun i => (tapeL I off mem (240 + i)).toNat)) M at m4
  rw [mstore_tapeL] at m4
  have hm : ∀ x, mstore (writeMem mem 80 (blkAt E off)) 288 (off + 136) x < 256 := by
    have h2 : ∀ x, writeMem (writeMem mem 80 (blkAt E off)) 288
        ((List.range 32).map fun i => (tapeL I off mem (136 + i)).toNat) x < 256 := by rw [← e1]; exact m2.1
    rw [mstore_tapeL] at h2; exact h2
  rw [tape_hi _ hm I off mem (fun x hx hx2 => by
    rw [Rec.mstore_out _ _ _ _ (by omega)]; unfold writeMem; rw [if_neg (by unfold blkAt; simp; omega)])] at m4
  exact ⟨h0.1, m4⟩

/-- The start of `chkTail r`. -/
theorem start_tail (E : Env3) (I : List Nat) (hcd : E.toEnv.cd = cdOfL I) (off r : Nat) (hr : off + r = I.length)
    (a : Array UInt64) (G : Nat → Nat) (hG : ∀ i, i < 4 → extL a G (57 + i) = 1858 / 2 ^ (64 * (3 - i)) % 2 ^ 64)
    (st : List Nat) (mem : Nat → Nat) (hs : StOK (ρA (extL a G)) st mem finStateS) (M : List Seg)
    (hM : memTail r = some M) (hr' : r < 2 ^ 256) :
    StOK (ρL 1600 (extL a G) (tapeL I off mem) 0) (r :: st) (writeMem mem 80 (blkAt E off))
      ⟨constW r :: stackK 1858, M⟩ := by
  have h0 := start_ok a G 1858 (by decide) hG (tapeL I off mem) 0 [(2048, none)] st mem hs
    ⟨fun _ _ => trivial, trivial⟩
  unfold memTail at hM
  obtain ⟨M1, h1, hM⟩ := Option.bind_eq_some_iff.1 hM
  obtain ⟨M3, h3, h4⟩ := Option.bind_eq_some_iff.1 hM
  have hC := relCtxZ_ok 1600 248 (by decide) (by decide) (extL a G) (envV E (tapeL I off mem) 0) r 136 0
    (fun j h1 h2 => by
      show tapeL I off mem j = 0
      unfold tapeL; rw [if_pos h2]; exact cdOfL_zero' I _ (by omega))
  have m1 := storeCD_ok _ _ _ hC mem memIn h0.2 80 0 136 M1 h1
  have m3 := storeCD_ok _ _ _ hC _ M1 m1 216 168 72 M3 h3
  have m4 := storeCD_ok _ _ _ hC _ M3 m3 72 240 8 M h4
  have e1 := blkAt_eq E I hcd off (envV E (tapeL I off mem) 0).toEnv.cd (fun i hi => by
    show tapeL I off mem (0 + i) = _
    unfold tapeL; rw [if_pos (by omega), Nat.zero_add])
  rw [e1] at m4
  change MemOK _ (writeMem (writeMem (writeMem mem 80 (blkAt E off)) 216
    ((List.range 72).map fun i => (tapeL I off mem (168 + i)).toNat)) 72
    ((List.range 8).map fun i => (tapeL I off mem (240 + i)).toNat)) M at m4
  have hm1 : ∀ x, writeMem mem 80 (blkAt E off) x < 256 := by rw [← e1]; exact m1.1
  rw [tape_hi _ hm1 I off mem (fun x hx hx2 => by
    unfold writeMem; rw [if_neg (by unfold blkAt; simp; omega)])] at m4
  exact ⟨⟨constW_ok _ r hr', h0.1⟩, m4⟩

/-! After a leg: the rounds. -/

/-- From the end of a leg at 2161 (checked by `r0Check`) through the rounds to 13532. -/
theorem fin_round (E : Env3) (hE : HCode E sJds) (ρ : Nat → Bool) (σ : Nat → Option (Nat × Bool)) (S' : Nat → Nat)
    (hS' : ∀ i, S' i < 2 ^ 64) (hσ : ∀ α p, σ α = some p → α < 1600 ∧ ρA S' α = (par ρ p.1 ^^ p.2)) (L : Nat)
    (hL : L < 2 ^ 256) (st1 : List Nat) (mem1 : Nat → Nat) (s : SState) (hs1 : StOK ρ st1 mem1 s)
    (h0 : r0Check σ L s = true) (rds : Nat) (buf : List Nat) :
    ∃ st2 mem2 G', Run E ⟨2161, st1, mem1, rds⟩ buf ⟨13532, st2, mem2, rds⟩ buf ∧
      StOK (ρA (extL (kRC.foldl kRound (a0Of S')) G')) st2 mem2 finStateS ∧
      (∀ i, i < 4 → extL (kRC.foldl kRound (a0Of S')) G' (57 + i) = L / 2 ^ (64 * (3 - i)) % 2 ^ 64) ∧
      (∀ a, 288 ≤ a → a < 544 → mem2 a = mem1 a) := by
  have h2 := r0_entry ρ σ S' (fun i _ => hS' i) hσ L hL st1 mem1 s hs1 h0
  obtain ⟨st2, mem2, h3, r2⟩ := rounds_runS (a0Of S') (gOf L mem1) E (hcodeRaw E hE) rds buf st1 mem1 h2
  exact ⟨st2, mem2, gOf L mem1, r2, h3, fun i hi => gOf_label L mem1 _ i hi,
    frame_same _ mem1 mem2 hs1.2.1 (fun c hc => gOf_frame L mem1 _ c hc) h3.2⟩

/-- From the end of the last leg at 2161 through the rounds and the output leg. -/
theorem fin_out (E : Env3) (hE : HCode E sJds) (I : List Nat) (k : Nat) (hk : I.length / 136 = k)
    (hI : ∀ v ∈ I, v < 256) (ρ : Nat → Bool) (σ : Nat → Option (Nat × Bool))
    (hσ : ∀ α p, σ α = some p → α < 1600 ∧
      ρA (xorBlock (chainS keccakF I k) (padBlock (I.drop (136 * k)))) α = (par ρ p.1 ^^ p.2))
    (st1 : List Nat) (mem1 : Nat → Nat) (s : SState) (hs1 : StOK ρ st1 mem1 s) (h0 : r0Check σ OUTPUT s = true)
    (rds : Nat) (buf : List Nat) : RunEnd E ⟨2161, st1, mem1, rds⟩ buf (.ret (shakeK I)) := by
  have hD : ∀ v ∈ I.drop (136 * k), v < 256 := fun v hv => hI v (List.mem_of_mem_drop hv)
  obtain ⟨st2, mem2, G', r2, h3, g3, _⟩ := fin_round E hE ρ σ _
    (xorBlock_lt _ (chainS_lt I k) _ (fun x => getD_byte _ (padBlock_lt _ hD) x)) hσ OUTPUT (by decide)
    st1 mem1 s hs1 h0 rds buf
  have hout := out_run E hE out_ok _ g3 st2 mem2 rds buf h3
  have e : squeeze (extL (kRC.foldl kRound (a0Of (xorBlock (chainS keccakF I k) (padBlock (I.drop (136 * k)))))) G')
      136 = shakeK I := by
    unfold shakeK shakeP
    rw [absorb_chain, hk]
    apply squeeze_eq17 _ _ 136 (by decide)
    intro l hl
    rw [extL_lo _ _ _ (by omega)]
    exact lanes_fin _ l
  rw [← e]
  exact run_end r2 hout

/-! A full block. -/

theorem full_step (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hcd : E.toEnv.cd = cdOfL (mI I)) (hsz : E.cdsize = I.length + 32) (hb : I.length + 168 < 2 ^ 256)
    (hchk : chkFull = true)
    (k : Nat) (hk : 136 * k + 136 ≤ I.length) (a : Array UInt64) (G : Nat → Nat)
    (hG : ∀ i, i < 4 → extL a G (57 + i) = 1858 / 2 ^ (64 * (3 - i)) % 2 ^ 64)
    (hSA : ∀ l, l < 25 → chainS keccakF I k l = extL a G l)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK (ρA (extL a G)) st mem finStateS)
    (hctr : wordAt mem 288 = 32 + 136 * k) :
    ∃ st' mem' a' G', Run E ⟨13532, st, mem, rds⟩ buf ⟨13532, st', mem', rds⟩ buf ∧
      StOK (ρA (extL a' G')) st' mem' finStateS ∧
      (∀ i, i < 4 → extL a' G' (57 + i) = 1858 / 2 ^ (64 * (3 - i)) % 2 ^ 64) ∧
      (∀ l, l < 25 → chainS keccakF I (k + 1) l = extL a' G' l) ∧ wordAt mem' 288 = 32 + 136 * (k + 1) := by
  obtain ⟨w0, w1, w2, w3, w4, w5, w6, cs, rfl⟩ := stack_split (extL a G) 1858 (by decide) hG st mem hs
  have hw : wadd 136 (wordAt mem 288) = 32 + 136 * k + 136 := by
    rw [hctr]; unfold wadd W; rw [Nat.mod_eq_of_lt (by omega)]; omega
  have r1 := cont_full E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf (by rw [hw, hsz]; omega)
  rw [hw, hctr] at r1
  unfold chkFull at hchk
  split at hchk
  · next M hM =>
    simp only [Bool.and_eq_true, beq_iff_eq, decide_eq_true_eq] at hchk
    obtain ⟨⟨⟨hkn, hwl⟩, hlM⟩, hchk⟩ := hchk
    split at hchk
    · next pc s hr =>
      simp only [Bool.and_eq_true, beq_iff_eq] at hchk
      obtain ⟨⟨hpc, h0⟩, hle⟩ := hchk
      subst hpc
      have hst := start_full E (mI I) hcd (32 + 136 * k) a G hG _ mem hs M hM
      obtain ⟨st1, mem1, hs1, r2⟩ := pRunS_ok _ E C0 sJds hE (C0_ok _ E) legFull 1890 2161 _ s _ _ rds buf hst hr
      have hσ := σB_ok 1600 (by decide) (extL a G) (chainS keccakF I k) hSA (tapeL (mI I) (32 + 136 * k) mem) 0 0
        1600 136 true false (by omega) (by omega) (by decide) ((I.drop (136 * k)).take 136)
        (fun v hv => hI v (List.mem_of_mem_drop (List.mem_of_mem_take hv))) (by simp; omega)
        (fun j hj => by rw [blk_getD I hI _ j, if_pos hj, tape_lo I (136 * k) mem j hj])
        (fun _ => rfl)
      simp only [↓reduceIte, Bool.false_eq_true] at hσ
      have hB : ∀ x, ((I.drop (136 * k)).take 136).getD x 0 < 256 :=
        fun x => getD_byte _ (fun v hv => hI v (List.mem_of_mem_drop (List.mem_of_mem_take hv))) x
      obtain ⟨st2, mem2, G', r3, h3, g3, hfr⟩ := fin_round E hE _ _ _ (xorBlock_lt _ (chainS_lt I k) _ hB) hσ 1858
        (by decide) st1 mem1 s hs1 h0 rds buf
      refine ⟨st2, mem2, _, G', run_trans r1 (run_trans r2 r3), h3, g3, fun l hl => ?_, ?_⟩
      · show keccakF _ l = _
        rw [extL_lo _ _ _ hl]; exact (lanes_fin _ l).symm
      · have hm0 := hst.2
        have e1 : wordAt mem2 288 = wordAt mem1 288 :=
          Rec.wordAt_congr _ _ 288 (fun j hj => hfr _ (by omega) (by omega))
        have hc1 : SegsOK _ (bitM mem1) 2304 (ctrCells M) :=
          segs_tail _ _ 2304 _ (leS_ok _ _ 8192 _ _ 0 hle hs1.2.2)
        have hc0 : SegsOK _ (bitM _) 2304 (ctrCells M) := segs_ctr _ _ M hm0.2 hlM
        rw [e1, counter_same _ mem1 _ hs1.2.1 hm0.1 _ hkn hwl hc1 hc0, Rec.wordAt_mstore _ _ _ (by omega)]
        omega
    · cases hchk
  · cases hchk

/-! The last block. -/

theorem tail_step (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hcd : E.toEnv.cd = cdOfL (mI I)) (hsz : E.cdsize = I.length + 32) (hb : I.length + 168 < 2 ^ 256)
    (hchk : ∀ r, r < 136 → chkTail r = true)
    (k : Nat) (hk1 : 136 * k ≤ I.length) (hk2 : I.length < 136 * k + 136) (a : Array UInt64) (G : Nat → Nat)
    (hG : ∀ i, i < 4 → extL a G (57 + i) = 1858 / 2 ^ (64 * (3 - i)) % 2 ^ 64)
    (hSA : ∀ l, l < 25 → chainS keccakF I k l = extL a G l)
    (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hs : StOK (ρA (extL a G)) st mem finStateS)
    (hctr : wordAt mem 288 = 32 + 136 * k) : RunEnd E ⟨13532, st, mem, rds⟩ buf (.ret (shakeK I)) := by
  obtain ⟨w0, w1, w2, w3, w4, w5, w6, cs, rfl⟩ := stack_split (extL a G) 1858 (by decide) hG st mem hs
  have hw : wadd 136 (wordAt mem 288) = 32 + 136 * k + 136 := by
    rw [hctr]; unfold wadd W; rw [Nat.mod_eq_of_lt (by omega)]; omega
  have r1 := cont_short E hE w0 w1 w2 w3 w4 w5 w6 cs mem rds buf (by rw [hw, hsz]; omega)
  rw [hsz, hctr, wsub_off _ _ (by omega) (by omega)] at r1
  generalize hr : I.length + 32 - (32 + 136 * k) = r at r1
  have hr136 : r < 136 := by omega
  have hdiv : I.length / 136 = k := by omega
  have hD : ∀ v ∈ I.drop (136 * k), v < 256 := fun v hv => hI v (List.mem_of_mem_drop hv)
  have hσ := σB_ok 1600 (by decide) (extL a G) (chainS keccakF I k) hSA (tapeL (mI I) (32 + 136 * k) mem) 0 0 1600 r
    true true (by omega) (by omega) (by decide) (I.drop (136 * k)) hD (by simp; omega)
    (fun j hj => by rw [drop_getD I hI, tape_lo I (136 * k) mem j (by omega)])
    (fun h => by cases h)
  simp only [↓reduceIte] at hσ
  have hfin := fun st1 mem1 s hs1 h0 => fin_out E hE I k hdiv hI _ _ hσ st1 mem1 s hs1 h0 rds buf
  have hmod : (E.cdsize - 32) % 136 = r := by rw [hsz]; omega
  have hc := hchk r hr136
  unfold chkTail at hc
  split at hc
  · next M hM =>
    split at hc
    · next pc s hrun =>
      have hst := start_tail E (mI I) hcd (32 + 136 * k) r (by rw [mI_len]; omega) a G hG _ mem hs M hM (by omega)
      obtain ⟨st1, mem1, hs1, r2⟩ := pRunS_ok _ E C0 sJds hE (C0_ok _ E) (legTail r) 14098 pc _ s _ _ rds buf hst hrun
      split at hc
      · next hpc =>
        subst hpc
        exact run_end (run_trans r1 r2) (hfin st1 mem1 s hs1 hc)
      · simp only [Bool.and_eq_true, beq_iff_eq] at hc
        obtain ⟨hpc, ht⟩ := hc
        subst hpc
        unfold tailEnd at ht
        obtain ⟨S, Mm⟩ := s
        obtain ⟨hst1, hmem1⟩ := hs1
        simp only at ht hst1 hmem1
        split at ht
        · next x y st0 =>
          simp only [Bool.and_eq_true, beq_iff_eq] at ht
          obtain ⟨⟨hx, hy⟩, ht⟩ := ht
          obtain ⟨u, us, rfl, hu, hus⟩ := wordsOK_cons _ st1 _ _ hst1
          obtain ⟨v, vs, rfl, hv, hvs⟩ := wordsOK_cons _ us _ _ hus
          rw [val_eq _ u 136 x hu hx, val_eq _ v 56 y hv hy] at r2
          split at ht
          · next hlt =>
            exact run_end (run_trans r1 (run_trans r2 (bridge_lo E hE vs mem1 rds buf (by omega) (by omega)
              (by omega)))) (hfin vs mem1 ⟨st0, Mm⟩ ⟨hvs, hmem1⟩ ht)
          · next hge =>
            split at ht
            · next pc' s' hrun' =>
              simp only [Bool.and_eq_true, beq_iff_eq] at ht
              obtain ⟨hpc', h0⟩ := ht
              subst hpc'
              obtain ⟨st2, mem2, hs2, r3⟩ := pRunS_ok _ E C0 sJds hE (C0_ok _ E) legTailB 14327 2161 _ s' vs mem1
                rds buf ⟨hvs, hmem1⟩ hrun'
              exact run_end (run_trans r1 (run_trans r2 (run_trans (bridge_hi E hE vs mem1 rds buf (by omega)
                (by omega) (by omega)) r3))) (hfin st2 mem2 s' hs2 h0)
            · cases ht
        · cases ht
    · cases hc
  · cases hc

/-! Leg 0. -/

theorem ctx0_ok (E : Env3) (I : List Nat) (hcd : E.toEnv.cd = cdOfL (mI I)) (hsz : E.cdsize = I.length + 32) :
    CtxOK (ρL 1600 (fun _ => 0) (cdOfL I) 0) E ctx0 :=
  relG_ok 1600 136 (by decide) (by decide) (fun _ => 0) E I hcd hsz none 0 (fun m h => by cases h)

theorem leg0_run (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hcd : E.toEnv.cd = cdOfL (mI I)) (hsz : E.cdsize = I.length + 32) (hn : 136 ≤ I.length)
    (hb : I.length + 168 < 2 ^ 256) (h832 : I.length ≠ 832) (h1088 : I.length ≠ 1088) (hchk : chkG0 = true)
    (x y : Nat) (hx : x < 2 ^ 256) (hy : y < 2 ^ 256) (rds : Nat) (buf : List Nat) :
    ∃ st mem a G, Run E ⟨1135, [x, y], fun _ => 0, rds⟩ buf ⟨13532, st, mem, rds⟩ buf ∧
      StOK (ρA (extL a G)) st mem finStateS ∧
      (∀ i, i < 4 → extL a G (57 + i) = 1858 / 2 ^ (64 * (3 - i)) % 2 ^ 64) ∧
      (∀ l, l < 25 → chainS keccakF I 1 l = extL a G l) ∧ wordAt mem 288 = 32 + 136 * 1 := by
  have hC := ctx0_ok E I hcd hsz
  unfold chkG0 at hchk
  split at hchk
  · next pc s hr1 =>
    simp only [Bool.and_eq_true, beq_iff_eq] at hchk
    obtain ⟨hpc, hchk⟩ := hchk
    subst hpc
    obtain ⟨st1, mem1, hs1, r1⟩ := pRunS_ok _ E ctx0 sJds hE hC legG0a 1135 1389 ⟨botW, memZ⟩ s [x, y] (fun _ => 0)
      rds buf ⟨botW_ok _ x y hx hy, memZ_ok _⟩ hr1
    have r2 := dispatch_long E hE (by omega) (by omega) (by omega) (by omega) st1 mem1 rds buf
    split at hchk
    · next pc' s' hr2 =>
      simp only [Bool.and_eq_true, beq_iff_eq] at hchk
      obtain ⟨⟨hpc', h0⟩, hle⟩ := hchk
      subst hpc'
      obtain ⟨st2, mem2, hs2, r3⟩ := pRunS_ok _ E ctx0 sJds hE hC legG0b 1812 2161 s s' st1 mem1 rds buf hs1 hr2
      have hσ := σB_ok 1600 (by decide) (fun _ => 0) (fun _ => 0) (fun _ _ => rfl) (cdOfL I) 0 0 1600 136 false
        false (by omega) (by omega) (by decide) ((I.drop 0).take 136)
        (fun v hv => hI v (List.mem_of_mem_drop (List.mem_of_mem_take hv))) (by simp; omega)
        (fun j hj => by rw [blk_getD I hI _ j, if_pos hj])
        (fun _ => rfl)
      simp only [Bool.false_eq_true, ↓reduceIte] at hσ
      have hB : ∀ x, ((I.drop 0).take 136).getD x 0 < 256 :=
        fun x => getD_byte _ (fun v hv => hI v (List.mem_of_mem_drop (List.mem_of_mem_take hv))) x
      obtain ⟨st3, mem3, G', r4, h3, g3, hfr⟩ := fin_round E hE _ _ _
        (xorBlock_lt _ (fun _ => by decide) _ hB) hσ 1858 (by decide) st2 mem2 s' hs2 h0 rds buf
      refine ⟨st3, mem3, _, G', run_trans r1 (run_trans r2 (run_trans r3 r4)), h3, g3, fun l hl => ?_, ?_⟩
      · show keccakF _ l = _
        rw [extL_lo _ _ _ hl]; exact (lanes_fin _ l).symm
      · have e1 : wordAt mem3 288 = wordAt mem2 288 :=
          Rec.wordAt_congr _ _ 288 (fun j hj => hfr _ (by omega) (by omega))
        have hc1 : SegsOK _ (bitM mem2) 2304 (constW 168) :=
          segs_tail _ _ 2304 _ (leS_ok _ _ 8192 _ _ 0 hle hs2.2.2)
        have hw := word_of_segs _ mem2 hs2.2.1 288 (by decide) _ (by decide) hc1
        rw [e1, val_eq _ _ 168 _ hw (by decide +kernel)]
    · cases hchk
  · cases hchk

/-! The loop. -/

theorem loop_run (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hcd : E.toEnv.cd = cdOfL (mI I)) (hsz : E.cdsize = I.length + 32) (hb : I.length + 168 < 2 ^ 256)
    (hF : chkFull = true) (hT : ∀ r, r < 136 → chkTail r = true) :
    ∀ m k, I.length < 136 * k + 136 * (m + 1) → 136 * k ≤ I.length → ∀ (a : Array UInt64) (G : Nat → Nat)
      (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
      (∀ i, i < 4 → extL a G (57 + i) = 1858 / 2 ^ (64 * (3 - i)) % 2 ^ 64) →
      (∀ l, l < 25 → chainS keccakF I k l = extL a G l) → StOK (ρA (extL a G)) st mem finStateS →
      wordAt mem 288 = 32 + 136 * k → RunEnd E ⟨13532, st, mem, rds⟩ buf (.ret (shakeK I)) := by
  intro m
  induction m with
  | zero =>
    intro k hm hk a G st mem rds buf hG hSA hs hctr
    exact tail_step E hE I hI hcd hsz hb hT k hk (by omega) a G hG hSA st mem rds buf hs hctr
  | succ m ih =>
    intro k hm hk a G st mem rds buf hG hSA hs hctr
    by_cases hlt : I.length < 136 * k + 136
    · exact tail_step E hE I hI hcd hsz hb hT k hk hlt a G hG hSA st mem rds buf hs hctr
    · obtain ⟨st', mem', a', G', r1, s1, g1, l1, c1⟩ := full_step E hE I hI hcd hsz hb hF k (by omega) a G hG hSA
        st mem rds buf hs hctr
      exact run_end r1 (ih (k + 1) (by omega) (by omega) a' G' st' mem' rds buf g1 l1 s1 c1)

/-- **The inlined helper on a marked input of at least 136 bytes other than 832 and 1088**, from the checks. -/
theorem helper_long_of (E : Env3) (hE : HCode E sJds) (I : List Nat) (hI : ∀ v ∈ I, v < 256)
    (hn : 136 ≤ I.length) (hb : I.length + 168 < 2 ^ 256) (h832 : I.length ≠ 832) (h1088 : I.length ≠ 1088)
    (hcd : E.toEnv.cd = cdOfL (mI I)) (hsz : E.cdsize = I.length + 32)
    (x y : Nat) (hx : x < 2 ^ 256) (hy : y < 2 ^ 256) (rds : Nat) (buf : List Nat)
    (h0 : chkG0 = true) (hF : chkFull = true) (hT : ∀ r, r < 136 → chkTail r = true) :
    RunEnd E ⟨1135, [x, y], fun _ => 0, rds⟩ buf (.ret (shakeK I)) := by
  obtain ⟨st, mem, a, G, r1, hs, hG, hSA, hctr⟩ :=
    leg0_run E hE I hI hcd hsz hn hb h832 h1088 h0 x y hx hy rds buf
  exact run_end r1 (loop_run E hE I hI hcd hsz hb hF hT I.length 1 (by omega) (by omega) a G st mem rds buf hG hSA hs
    hctr)

end MLDSA.KS.Helper.GS
