/- SPDX-License-Identifier: MIT
   L17f: the two filters of SampleInBall (`filterDraws` of `_prepareChallenge87`) in the generic ML-DSA-87 verifier,
   as runs of Evm4.

   The code has the shape of the generic ML-DSA-65 filters (L12i `LoopR`: test 77 bytes, update and test 126, update
   and jump back 52) with the bounds of ML-DSA-87 (B1 = c4..e3, B2 = e4..ff, L5k) and the common return block at
   5391. `loop_runQR87` / `filter_runR87` are L12i's `loop_runQR` / `filter_runR` on L5k's invariant `LInv87`
   (32 + 28 draws, `BOKc87`); `loop1R87` / `loop2R87` give `LoopR` for the heads 5132 and 5401. -/
import L17f.CodeC
import L12i.Loop
import L5k.Stage87

set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L17b
open MLDSA.KS.Rec (flg nxt lst lst_congr bt_wordAt wordAt_lt)
open MLDSA.KS.H87 (LInv87 BOKc87 linv_step87)
open MLDSA.KS.Dec (bt accepted)
open L12i (LoopR clampM clampM_hi clampM_lt clampM_mstore clampM_word)

/-- From either test of the loop to the return of the filter, with L5k's invariant on the clamped memory and the
    memory below the stream unchanged. -/
theorem loop_runQR87 (E : Env3) (B head ex σ1 σ2 i0 c : Nat) (hB : BOKc87 B i0 c) (L : LoopR E B head ex σ1 σ2)
    (lo : Nat) (memA : Nat → Nat) (mem0 : Nat → Nat) (s0 N n : Nat) (hlo : lo ≤ s0) (A : List Nat) (hn : c ≤ n)
    (hA : A.length = n) (hs : s0 + N < 2^256)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (buf : List Nat) :
    ∀ (d r w : Nat) (mem : Nat → Nat), N - r ≤ n + d → LInv87 mem0 s0 N n i0 A r w (clampM lo mem) →
      (∀ a, a < s0 → mem a = memA a) →
      ∀ σ, (σ = σ1 ∨ σ = σ2) →
        ∃ r' w' mem', LInv87 mem0 s0 N n i0 A r' w' (clampM lo mem') ∧ (∀ a, a < s0 → mem' a = memA a) ∧
          flg B w' = 0 ∧
          Run E ⟨σ, ex :: (if flg B w = 0 then 1 else 0) :: (s0 + r) :: w :: ret :: flg B w :: S, mem, rds⟩ buf
            ⟨ret, (s0 + r') :: w' :: S, mem', rds⟩ buf := by
  intro d
  induction d with
  | zero =>
    intro r w mem hd I hlow σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      exact ⟨r, w, mem, I, hlow, hF, L.ex1 σ hσ (s0 + r) w ret (flg B w) S mem rds buf hret⟩
    · have := (linv_step87 B i0 c hB mem0 s0 N n A r w _ hn hA I hF).2
      omega
  | succ d ih =>
    intro r w mem hd I hlow σ hσ
    by_cases hF : flg B w = 0
    · rw [if_pos hF]
      exact ⟨r, w, mem, I, hlow, hF, L.ex1 σ hσ (s0 + r) w ret (flg B w) S mem rds buf hret⟩
    · obtain ⟨I', hlen⟩ := linv_step87 B i0 c hB mem0 s0 N n A r w _ hn hA I hF
      rw [← clampM_mstore lo mem _ w (by omega), clampM_word lo _ _ (by omega)] at I'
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
        obtain ⟨r', w', mem', I2, hl2, hz, R⟩ := ih (r + 1) _ _ (by omega) I' hlow' σ2 (Or.inr rfl)
        rw [show s0 + (r + 1) = s0 + r + 1 by omega] at R
        exact ⟨r', w', mem', I2, hl2, hz, run_trans s1 R⟩
      · have s1 := L.u2 (s0 + r) w ret S mem rds buf
        rw [hc] at s1
        have s2 := L.t0 (nxt B w (wordAt (mstore mem (s0 + r) w) (s0 + r + 1))) ret (s0 + r + 1) S (mstore mem (s0 + r) w)
          rds buf
        obtain ⟨r', w', mem', I2, hl2, hz, R⟩ := ih (r + 1) _ _ (by omega) I' hlow' σ1 (Or.inl rfl)
        rw [show s0 + (r + 1) = s0 + r + 1 by omega] at R
        exact ⟨r', w', mem', I2, hl2, hz, run_trans s1 (run_trans s2 R)⟩

/-- One filter, from its entry to its return, for a memory whose bytes from `lo ≤ s0` on are bytes. -/
theorem filter_runR87 (E : Env3) (B head ex σ1 σ2 i0 c ent : Nat) (hB : BOKc87 B i0 c) (L : LoopR E B head ex σ1 σ2)
    (he : ∀ (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
      Run E ⟨ent, s0 :: ret :: S, mem, rds⟩ buf ⟨head, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf)
    (lo : Nat) (mem0 : Nat → Nat) (hm0 : ∀ a, lo ≤ a → mem0 a < 256) (s0 N n : Nat) (hlo : lo ≤ s0) (hn : c ≤ n)
    (hs : s0 + N < 2^256)
    (hA : (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)).length = n)
    (ret : Nat) (hret : E.toEnv.jd ret = true) (S : List Nat) (rds : Nat) (buf : List Nat) :
    ∃ r w mem, LInv87 (clampM lo mem0) s0 N n i0 (accepted n i0 (lst (fun t => mem0 (s0 + t)) 0 N)) r w
        (clampM lo mem) ∧ (∀ a, a < s0 → mem a = mem0 a) ∧ flg B w = 0 ∧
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
  obtain ⟨r, w, mem, I, hlow, hz, R⟩ := loop_runQR87 E B head ex σ1 σ2 i0 c hB L lo mem0 (clampM lo mem0) s0 N n hlo _
    hn hA hs ret hret S rds buf N 0 (wordAt mem0 s0) mem0 (by omega) I0 (fun _ _ => rfl) σ1 (Or.inl rfl)
  rw [Nat.add_zero] at R
  exact ⟨r, w, mem, I, hlow, hz, run_trans s1 (run_trans s2 R)⟩

/-! ### The two filters of the image -/

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- The return block of both filters at 5391. -/
theorem exitR87 (C : VCode87 E hp hh fw mx) (σ : Nat) (hσ : E.toEnv.code σ = 0x57) (c w ret F : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hret : E.toEnv.jd ret = true) :
    Run E ⟨σ, 5391 :: 1 :: c :: w :: ret :: F :: S, mem, rds⟩ buf ⟨ret, c :: w :: S, mem, rds⟩ buf := by
  have s := run_jumpi_yes E σ 5391 1 (c :: w :: ret :: F :: S) mem rds buf hσ (by decide) (C.jd 5391 (by decide))
  replace s := run_trans s (run_jumpdest E 5391 5392 rfl (c :: w :: ret :: F :: S) mem rds buf (C.byte 5391 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 5392 s5392 4 k5392 5396 rfl _ _ _ _ _ _ (r5392 E _ _ _ _ _ _))
  exact run_trans s (run_jump E 5396 ret _ mem rds buf (C.byte 5396 86 (by decide +kernel)) hret)

theorem loop1R87 (C : VCode87 E hp hh fw mx) : LoopR E MLDSA.KS.H87.B1 5132 5391 5210 5337 where
  t0 w ret c S mem rds buf := by
    have s := run_jumpdest E 5132 5133 rfl (w :: ret :: c :: S) mem rds buf (C.byte 5132 91 (by decide +kernel))
    exact run_trans s (run_segV C 5133 s5133 77 k5133 5210 rfl _ _ _ _ _ _ (r5133 E _ _ _ _ _))
  u1 c w ret S mem rds buf := by
    have s := run_jumpi_no E 5210 5211 rfl 5391 0 (c :: w :: ret :: flg MLDSA.KS.H87.B1 w :: S) mem rds buf (C.byte 5210 87 (by decide +kernel)) rfl
    exact run_trans s (run_segV C 5211 s5211 126 k5211 5337 rfl _ _ _ _ _ _ (r5211 E _ _ _ _ _ _))
  u2 c w ret S mem rds buf := by
    have s := run_jumpi_no E 5337 5338 rfl 5391 0 (c :: w :: ret :: flg MLDSA.KS.H87.B1 w :: S) mem rds buf (C.byte 5337 87 (by decide +kernel)) rfl
    replace s := run_trans s (run_segV C 5338 s5338 52 k5338 5390 rfl _ _ _ _ _ _ (r5338 E _ _ _ _ _ _))
    exact run_trans s (run_jump E 5390 5132 _ _ rds buf (C.byte 5390 86 (by decide +kernel)) (C.jd 5132 (by decide)))
  ex1 σ hσ c w ret F S mem rds buf hret := by
    rcases hσ with rfl | rfl
    · exact exitR87 C 5210 (C.byte 5210 87 (by decide +kernel)) c w ret F S mem rds buf hret
    · exact exitR87 C 5337 (C.byte 5337 87 (by decide +kernel)) c w ret F S mem rds buf hret

theorem loop2R87 (C : VCode87 E hp hh fw mx) : LoopR E MLDSA.KS.H87.B2 5401 5391 5479 5606 where
  t0 w ret c S mem rds buf := by
    have s := run_jumpdest E 5401 5402 rfl (w :: ret :: c :: S) mem rds buf (C.byte 5401 91 (by decide +kernel))
    exact run_trans s (run_segV C 5402 s5402 77 k5402 5479 rfl _ _ _ _ _ _ (r5402 E _ _ _ _ _))
  u1 c w ret S mem rds buf := by
    have s := run_jumpi_no E 5479 5480 rfl 5391 0 (c :: w :: ret :: flg MLDSA.KS.H87.B2 w :: S) mem rds buf (C.byte 5479 87 (by decide +kernel)) rfl
    exact run_trans s (run_segV C 5480 s5480 126 k5480 5606 rfl _ _ _ _ _ _ (r5480 E _ _ _ _ _ _))
  u2 c w ret S mem rds buf := by
    have s := run_jumpi_no E 5606 5607 rfl 5391 0 (c :: w :: ret :: flg MLDSA.KS.H87.B2 w :: S) mem rds buf (C.byte 5606 87 (by decide +kernel)) rfl
    replace s := run_trans s (run_segV C 5607 s5607 52 k5607 5659 rfl _ _ _ _ _ _ (r5607 E _ _ _ _ _ _))
    exact run_trans s (run_jump E 5659 5401 _ _ rds buf (C.byte 5659 86 (by decide +kernel)) (C.jd 5401 (by decide)))
  ex1 σ hσ c w ret F S mem rds buf hret := by
    rcases hσ with rfl | rfl
    · exact exitR87 C 5479 (C.byte 5479 87 (by decide +kernel)) c w ret F S mem rds buf hret
    · exact exitR87 C 5606 (C.byte 5606 87 (by decide +kernel)) c w ret F S mem rds buf hret

/-- The entries of the two filters (5128 and 5397). -/
theorem ent1R87 (C : VCode87 E hp hh fw mx) (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : Run E ⟨5128, s0 :: ret :: S, mem, rds⟩ buf ⟨5132, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf := by
  have s := run_jumpdest E 5128 5129 rfl (s0 :: ret :: S) mem rds buf (C.byte 5128 91 (by decide +kernel))
  exact run_trans s (run_segV C 5129 s5129 3 k5129 5132 rfl _ _ _ _ _ _ (r5129 E _ _ _ _))

theorem ent2R87 (C : VCode87 E hp hh fw mx) (s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) : Run E ⟨5397, s0 :: ret :: S, mem, rds⟩ buf ⟨5401, wordAt mem s0 :: ret :: s0 :: S, mem, rds⟩ buf := by
  have s := run_jumpdest E 5397 5398 rfl (s0 :: ret :: S) mem rds buf (C.byte 5397 91 (by decide +kernel))
  exact run_trans s (run_segV C 5398 s5398 3 k5398 5401 rfl _ _ _ _ _ _ (r5398 E _ _ _ _))

end

end L17f
