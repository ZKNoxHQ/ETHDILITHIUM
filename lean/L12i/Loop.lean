/- SPDX-License-Identifier: MIT
   L12i: the two filters of SampleInBall (`filterDraws`) in the generic ML-DSA-65 verifier, as runs of Evm4.

   The code is the one of KS `Rec/Loop.lean` (DFQ65X2) with the all-ones word pushed by PUSH32 instead of
   PUSH0 NOT (49-byte update instead of 18) and the common return block at 3800 (`ex`). `LoopR` states the
   four runs that make a filter (the test from the head, the update and test, the update and jump back,
   the exit); `loop_runQR` is KS `loop_runQE` on them, `filter_runQR` the whole filter from its entry.
   `loop1R` / `loop2R` give `LoopR` for the two filters of the image (heads 3541 and 3810). -/
import L12i.Code
import MLDSA.KS.Rec.Stage

set_option autoImplicit false

namespace L12i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L12
open MLDSA.KS.Rec (flg nxt LInv BOK linv_step lst lst_congr bt_wordAt wordAt_lt H80)
open MLDSA.KS.Dec (bt accepted)

/-- The runs of a filter loop with bounds B, head `head`, exit `ex` and its two tests at σ1 and σ2. -/
structure LoopR (E : Env3) (B head ex σ1 σ2 : Nat) : Prop where
  t0 : ∀ (w ret c : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    Run E ⟨head, w :: ret :: c :: S, mem, rds⟩ buf
      ⟨σ1, ex :: (if flg B w = 0 then 1 else 0) :: c :: w :: ret :: flg B w :: S, mem, rds⟩ buf
  u1 : ∀ (c w ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    Run E ⟨σ1, ex :: 0 :: c :: w :: ret :: flg B w :: S, mem, rds⟩ buf
      ⟨σ2, ex :: (if flg B (nxt B w (wordAt (mstore mem c w) (wadd 1 c))) = 0 then 1 else 0) :: wadd 1 c ::
        nxt B w (wordAt (mstore mem c w) (wadd 1 c)) :: ret :: flg B (nxt B w (wordAt (mstore mem c w) (wadd 1 c))) ::
        S, mstore mem c w, rds⟩ buf
  u2 : ∀ (c w ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    Run E ⟨σ2, ex :: 0 :: c :: w :: ret :: flg B w :: S, mem, rds⟩ buf
      ⟨head, nxt B w (wordAt (mstore mem c w) (wadd 1 c)) :: ret :: wadd 1 c :: S, mstore mem c w, rds⟩ buf
  ex1 : ∀ σ, (σ = σ1 ∨ σ = σ2) → ∀ (c w ret F : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    E.toEnv.jd ret = true → Run E ⟨σ, ex :: 1 :: c :: w :: ret :: F :: S, mem, rds⟩ buf ⟨ret, c :: w :: S, mem, rds⟩ buf

/-- The memory with every byte below `lo` cleared: the filters only read and write from `lo` on, so their
    invariant (KS `LInv`, which asks for bytes everywhere) is stated on this memory. -/
def clampM (lo : Nat) (M : Nat → Nat) : Nat → Nat := fun a => if a < lo then 0 else M a

theorem clampM_hi (lo : Nat) (M : Nat → Nat) (a : Nat) (h : lo ≤ a) : clampM lo M a = M a := by
  unfold clampM; rw [if_neg (by omega)]

theorem clampM_lt (lo : Nat) (M : Nat → Nat) (hM : ∀ a, lo ≤ a → M a < 256) (a : Nat) : clampM lo M a < 256 := by
  unfold clampM; split
  · decide
  · exact hM a (by omega)

theorem clampM_mstore (lo : Nat) (M : Nat → Nat) (c w : Nat) (h : lo ≤ c) :
    clampM lo (mstore M c w) = mstore (clampM lo M) c w := by
  funext a
  unfold clampM mstore
  by_cases h1 : a < lo
  · rw [if_pos h1, if_neg (by omega)]; show 0 = if a < lo then 0 else M a; rw [if_pos h1]
  · rw [if_neg h1]
    split
    · rfl
    · show _ = if a < lo then 0 else M a
      rw [if_neg h1]

theorem clampM_word (lo : Nat) (M : Nat → Nat) (a : Nat) (h : lo ≤ a) : wordAt (clampM lo M) a = wordAt M a :=
  MLDSA.KS.Rec.wordAt_congr _ _ a (fun j _ => clampM_hi lo M _ (by omega))

/-- From either test of the loop to the return of the filter (KS `loop_runQE`), with the invariant on the
    clamped memory and the memory below the stream unchanged. -/
theorem loop_runQR (E : Env3) (B head ex σ1 σ2 i0 : Nat) (hB : BOK B i0) (L : LoopR E B head ex σ1 σ2)
    (lo : Nat) (memA : Nat → Nat) (mem0 : Nat → Nat) (s0 N n : Nat) (hlo : lo ≤ s0) (A : List Nat) (hn : 24 ≤ n)
    (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (buf : List Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv mem0 s0 N n i0 A r w mem → Q r w → flg B w ≠ 0 →
      Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1)))) :
    ∀ (d r w : Nat) (mem : Nat → Nat), N - r ≤ n + d → LInv mem0 s0 N n i0 A r w (clampM lo mem) →
      (∀ a, a < s0 → mem a = memA a) → Q r w →
      ∀ σ, (σ = σ1 ∨ σ = σ2) →
        ∃ r' w' mem', LInv mem0 s0 N n i0 A r' w' (clampM lo mem') ∧ (∀ a, a < s0 → mem' a = memA a) ∧ Q r' w' ∧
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
    · have := (linv_step B i0 hB mem0 s0 N n A r w _ hn hA I hF).2
      omega
  | succ d ih =>
    intro r w mem hd I hlow hq σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      exact ⟨r, w, mem, I, hlow, hq, hF, L.ex1 σ hσ (s0 + r) w ret (flg B w) S mem rds buf hret⟩
    · obtain ⟨I', hlen⟩ := linv_step B i0 hB mem0 s0 N n A r w _ hn hA I hF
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

/-- One filter, from its entry (`JUMPDEST SWAP1 DUP2 MLOAD` before the head) to its return (KS `filter_runQE`),
    for a memory whose bytes from `lo ≤ s0` on are bytes. -/
theorem filter_runQR (E : Env3) (B head ex σ1 σ2 i0 ent : Nat) (hB : BOK B i0) (L : LoopR E B head ex σ1 σ2)
    (he : ∀ (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
      Run E ⟨ent, s0 :: ret :: S, mem, rds⟩ buf ⟨head, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf)
    (lo : Nat) (mem0 : Nat → Nat) (hm0 : ∀ a, lo ≤ a → mem0 a < 256) (s0 N n : Nat) (hlo : lo ≤ s0) (hn : 24 ≤ n)
    (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (buf : List Nat) (Q : Nat → Nat → Prop)
    (hQ : ∀ r w mem, LInv (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w mem →
      Q r w → flg B w ≠ 0 → Q (r + 1) (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))))
    (hq0 : Q 0 (wordAt mem0 s0)) :
    ∃ r w mem, LInv (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w
        (clampM lo mem) ∧ (∀ a, a < s0 → mem a = mem0 a) ∧ Q r w ∧ flg B w = 0 ∧
      Run E ⟨ent, s0 :: ret :: S, mem0, rds⟩ buf ⟨ret, (s0 + r) :: w :: S, mem, rds⟩ buf := by
  have s1 := he s0 ret S mem0 rds buf
  have s2 := L.t0 (wordAt mem0 s0) ret s0 S mem0 rds buf
  have hm0' : ∀ a, clampM lo mem0 a < 256 := clampM_lt lo mem0 hm0
  have ew : wordAt (clampM lo mem0) s0 = wordAt mem0 s0 := clampM_word lo mem0 s0 hlo
  have I0 : LInv (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) 0 (wordAt mem0 s0)
      (clampM lo mem0) :=
    { wlt := by rw [← ew]; exact wordAt_lt _ _ hm0'
      bytes := hm0'
      far := fun _ _ => rfl
      near := fun k _ h2 => by rw [← ew, bt_wordAt _ _ k hm0' h2]; rfl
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
  obtain ⟨r, w, mem, I, hlow, hq, hz, R⟩ := loop_runQR E B head ex σ1 σ2 i0 hB L lo mem0 (clampM lo mem0) s0 N n hlo _
    hn hA hs ret hret S rds buf Q hQ N 0 (wordAt mem0 s0) mem0 (by omega) I0 (fun _ _ => rfl) hq0 σ1 (Or.inl rfl)
  rw [Nat.add_zero] at R
  exact ⟨r, w, mem, I, hlow, hq, hz, run_trans s1 (run_trans s2 R)⟩

theorem filter_runR (E : Env3) (B head ex σ1 σ2 i0 ent : Nat) (hB : BOK B i0) (L : LoopR E B head ex σ1 σ2)
    (he : ∀ (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
      Run E ⟨ent, s0 :: ret :: S, mem, rds⟩ buf ⟨head, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf)
    (lo : Nat) (mem0 : Nat → Nat) (hm0 : ∀ a, lo ≤ a → mem0 a < 256) (s0 N n : Nat) (hlo : lo ≤ s0) (hn : 24 ≤ n)
    (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (buf : List Nat) :
    ∃ r w mem, LInv (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w
        (clampM lo mem) ∧ (∀ a, a < s0 → mem a = mem0 a) ∧ flg B w = 0 ∧
      Run E ⟨ent, s0 :: ret :: S, mem0, rds⟩ buf ⟨ret, (s0 + r) :: w :: S, mem, rds⟩ buf := by
  obtain ⟨r, w, mem, I, hlow, _, hz, R⟩ := filter_runQR E B head ex σ1 σ2 i0 ent hB L he lo mem0 hm0 s0 N n hlo hn hs
    hA ret hret S rds buf (fun _ _ => True) (fun _ _ _ _ _ _ => trivial) trivial
  exact ⟨r, w, mem, I, hlow, hz, R⟩

/-! ### The two filters of the image -/

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- The return block of both filters at 3800. -/
theorem exitR (C : VCode65 E hp hh fw mx) (σ : Nat) (hσ : E.toEnv.code σ = 0x57) (c w ret F : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hret : E.toEnv.jd ret = true) :
    Run E ⟨σ, 3800 :: 1 :: c :: w :: ret :: F :: S, mem, rds⟩ buf ⟨ret, c :: w :: S, mem, rds⟩ buf := by
  have s := run_jumpi_yes E σ 3800 1 (c :: w :: ret :: F :: S) mem rds buf hσ (by decide) (C.jd 3800 (by decide))
  replace s := run_trans s (run_jumpdest E 3800 3801 rfl (c :: w :: ret :: F :: S) mem rds buf (C.byte 3800 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 3801 s3801 4 k3801 3805 rfl _ _ _ _ _ _ (r3801 E _ _ _ _ _ _))
  exact run_trans s (run_jump E 3805 ret _ mem rds buf (C.byte 3805 86 (by decide +kernel)) hret)

theorem loop1R (C : VCode65 E hp hh fw mx) : LoopR E MLDSA.KS.Rec.B1 3541 3800 3619 3746 where
  t0 w ret c S mem rds buf := by
    have s := run_jumpdest E 3541 3542 rfl (w :: ret :: c :: S) mem rds buf (C.byte 3541 91 (by decide +kernel))
    exact run_trans s (run_segV C 3542 s3542 77 k3542 3619 rfl _ _ _ _ _ _ (r3542 E _ _ _ _ _))
  u1 c w ret S mem rds buf := by
    have s := run_jumpi_no E 3619 3620 rfl 3800 0 (c :: w :: ret :: flg MLDSA.KS.Rec.B1 w :: S) mem rds buf (C.byte 3619 87 (by decide +kernel)) rfl
    exact run_trans s (run_segV C 3620 s3620 126 k3620 3746 rfl _ _ _ _ _ _ (r3620 E _ _ _ _ _ _))
  u2 c w ret S mem rds buf := by
    have s := run_jumpi_no E 3746 3747 rfl 3800 0 (c :: w :: ret :: flg MLDSA.KS.Rec.B1 w :: S) mem rds buf (C.byte 3746 87 (by decide +kernel)) rfl
    replace s := run_trans s (run_segV C 3747 s3747 52 k3747 3799 rfl _ _ _ _ _ _ (r3747 E _ _ _ _ _ _))
    exact run_trans s (run_jump E 3799 3541 _ _ rds buf (C.byte 3799 86 (by decide +kernel)) (C.jd 3541 (by decide)))
  ex1 σ hσ c w ret F S mem rds buf hret := by
    rcases hσ with rfl | rfl
    · exact exitR C 3619 (C.byte 3619 87 (by decide +kernel)) c w ret F S mem rds buf hret
    · exact exitR C 3746 (C.byte 3746 87 (by decide +kernel)) c w ret F S mem rds buf hret

theorem loop2R (C : VCode65 E hp hh fw mx) : LoopR E MLDSA.KS.Rec.B2 3810 3800 3888 4015 where
  t0 w ret c S mem rds buf := by
    have s := run_jumpdest E 3810 3811 rfl (w :: ret :: c :: S) mem rds buf (C.byte 3810 91 (by decide +kernel))
    exact run_trans s (run_segV C 3811 s3811 77 k3811 3888 rfl _ _ _ _ _ _ (r3811 E _ _ _ _ _))
  u1 c w ret S mem rds buf := by
    have s := run_jumpi_no E 3888 3889 rfl 3800 0 (c :: w :: ret :: flg MLDSA.KS.Rec.B2 w :: S) mem rds buf (C.byte 3888 87 (by decide +kernel)) rfl
    exact run_trans s (run_segV C 3889 s3889 126 k3889 4015 rfl _ _ _ _ _ _ (r3889 E _ _ _ _ _ _))
  u2 c w ret S mem rds buf := by
    have s := run_jumpi_no E 4015 4016 rfl 3800 0 (c :: w :: ret :: flg MLDSA.KS.Rec.B2 w :: S) mem rds buf (C.byte 4015 87 (by decide +kernel)) rfl
    replace s := run_trans s (run_segV C 4016 s4016 52 k4016 4068 rfl _ _ _ _ _ _ (r4016 E _ _ _ _ _ _))
    exact run_trans s (run_jump E 4068 3810 _ _ rds buf (C.byte 4068 86 (by decide +kernel)) (C.jd 3810 (by decide)))
  ex1 σ hσ c w ret F S mem rds buf hret := by
    rcases hσ with rfl | rfl
    · exact exitR C 3888 (C.byte 3888 87 (by decide +kernel)) c w ret F S mem rds buf hret
    · exact exitR C 4015 (C.byte 4015 87 (by decide +kernel)) c w ret F S mem rds buf hret

/-- The entries of the two filters (3537 and 3806). -/
theorem ent1R (C : VCode65 E hp hh fw mx) (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : Run E ⟨3537, s0 :: ret :: S, mem, rds⟩ buf ⟨3541, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf := by
  have s := run_jumpdest E 3537 3538 rfl (s0 :: ret :: S) mem rds buf (C.byte 3537 91 (by decide +kernel))
  exact run_trans s (run_segV C 3538 s3538 3 k3538 3541 rfl _ _ _ _ _ _ (r3538 E _ _ _ _))

theorem ent2R (C : VCode65 E hp hh fw mx) (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : Run E ⟨3806, s0 :: ret :: S, mem, rds⟩ buf ⟨3810, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf := by
  have s := run_jumpdest E 3806 3807 rfl (s0 :: ret :: S) mem rds buf (C.byte 3806 91 (by decide +kernel))
  exact run_trans s (run_segV C 3807 s3807 3 k3807 3810 rfl _ _ _ _ _ _ (r3807 E _ _ _ _))

end

end L12i
