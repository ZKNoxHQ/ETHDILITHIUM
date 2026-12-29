/- SPDX-License-Identifier: MIT
   L21d: `nttInvPhaseTailTb(A, ti)` of the pinned runtime, from its entry 21641 to its return jump: the tail call
   of `inverse(A + 32, ti)` with the return stub 638, its first loop (middle layers, eight blocks of eight words,
   twiddles from ti − 256), its second loop (the last octet, eight columns), the stub, and the frame. -/
import L21d.PIv
import L21d.Loop
set_option autoImplicit false

namespace L21d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f

/-- The regions: the array A (length word and 64 words), the inverse table around ti (ti − 256 .. ti + 256 for
    the first loop). -/
structure IvLay (A ti : Nat) : Prop where
  a0 : 64 ≤ A
  a1 : A + 2080 < 2 ^ 32
  t0 : 320 ≤ ti
  t1 : ti + 256 < 2 ^ 32

def iv1M (E : Env3) (A ti : Nat) (mem : Nat → Nat) : Nat → (Nat → Nat)
  | 0 => mem
  | k + 1 => iv1Next_mem E (ti - 256 + 64 * k) (A + 32 + 256 * k) (A + 2080) (A + 32) 638 (iv1M E A ti mem k)

def iv1Out (E : Env3) (A ti : Nat) (mem : Nat → Nat) : Nat → Nat :=
  iv1Last_mem E (ti - 256 + 64 * 7) (A + 32 + 256 * 7) (A + 2080) (A + 32) 638 (iv1M E A ti mem 7)

def iv2M (E : Env3) (A ti : Nat) (mem : Nat → Nat) : Nat → (Nat → Nat)
  | 0 => iv1Out E A ti mem
  | k + 1 => iv2Next_mem E (A + 32 + 32 * k) (A + 288) 638 (iv2M E A ti mem k)

/-- **The memory after `nttInvPhaseTailTb(A, ti)`.** -/
def ivOut (E : Env3) (A ti : Nat) (mem : Nat → Nat) : Nat → Nat :=
  iv2Last_mem E (A + 32 + 32 * 7) (A + 288) 638 (iv2M E A ti mem 7)

def iv1St (A ti ret : Nat) (S : List Nat) (m : Nat → Nat) (rds k : Nat) : St :=
  ⟨19190, (ti - 256 + 64 * k) :: (A + 32 + 256 * k) :: (A + 2080) :: (A + 32) :: 638 :: ret :: S, m, rds⟩

def iv2St (A ret : Nat) (S : List Nat) (m : Nat → Nat) (rds k : Nat) : St :=
  ⟨21355, (A + 32 + 32 * k) :: (A + 288) :: 638 :: ret :: S, m, rds⟩

theorem wadd_neg256 (t : Nat) (h0 : 256 ≤ t) (h1 : t < 2 ^ 32) :
    wadd 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff00 t = t - 256 := by
  unfold wadd W
  rw [show 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff00 + t = (t - 256) + 2 ^ 256 by omega,
    Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

theorem iv1_step (E : Env3) (C : ECode E) (A ti ret : Nat) (L : IvLay A ti) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (k : Nat) (hk : k < 7) :
    Run E (iv1St A ti ret S mem rds k) buf
      (iv1St A ti ret S (iv1Next_mem E (ti - 256 + 64 * k) (A + 32 + 256 * k) (A + 2080) (A + 32) 638 mem) rds (k + 1))
      buf := by
  obtain ⟨a0, a1, t0, t1⟩ := L
  have h := iv1Next E C (ti - 256 + 64 * k) (A + 32 + 256 * k) (A + 2080) (A + 32) 638 (ret :: S) mem rds buf
    (by rw [wadd_c 256 _ (by omega)]; exact wsub_ne _ _ (by omega) (by omega) (by omega))
  rw [wadd_c 64 _ (by omega), wadd_c 256 _ (by omega)] at h
  unfold iv1St
  rw [show ti - 256 + 64 * (k + 1) = 64 + (ti - 256 + 64 * k) by omega,
    show A + 32 + 256 * (k + 1) = 256 + (A + 32 + 256 * k) by omega]
  exact h

theorem iv2_step (E : Env3) (C : ECode E) (A ret : Nat) (ha0 : 64 ≤ A) (ha1 : A + 2080 < 2 ^ 32) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (k : Nat) (hk : k < 7) :
    Run E (iv2St A ret S mem rds k) buf
      (iv2St A ret S (iv2Next_mem E (A + 32 + 32 * k) (A + 288) 638 mem) rds (k + 1)) buf := by
  have h := iv2Next E C (A + 32 + 32 * k) (A + 288) 638 (ret :: S) mem rds buf
    (by rw [wadd_c 32 _ (by omega)]; exact wsub_ne _ _ (by omega) (by omega) (by omega))
  rw [wadd_c 32 _ (by omega)] at h
  unfold iv2St
  rw [show A + 32 + 32 * (k + 1) = 32 + (A + 32 + 32 * k) by omega]
  exact h

/-- **`nttInvPhaseTailTb(A, ti)` from its entry to its return.** -/
theorem iv_run (E : Env3) (C : ECode E) (A ti ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (L : IvLay A ti) (hjd : E.toEnv.jd ret = true) :
    Run E ⟨21641, A :: ti :: ret :: S, mem, rds⟩ buf ⟨ret, S, ivOut E A ti mem, rds⟩ buf := by
  have L' := L
  obtain ⟨a0, a1, t0, t1⟩ := L'
  have h0 := ivEntry E C A ti ret S mem rds buf
  rw [wadd_c A 32 (by omega)] at h0
  have h1 := iv0 E C (A + 32) ti 638 (ret :: S) mem rds buf
  rw [wadd_neg256 ti (by omega) (by omega), wadd_c (A + 32) 0x800 (by omega)] at h1
  have h2 := run_iter E buf (fun k => iv1St A ti ret S (iv1M E A ti mem k) rds k) 7
    (fun k hk => iv1_step E C A ti ret L S _ rds buf k hk)
  unfold iv1St at h2
  simp only [Nat.mul_zero, Nat.add_zero] at h2
  rw [show A + 32 + 0x800 = A + 2080 by omega] at h1
  have h3 := iv1Last E C (ti - 256 + 64 * 7) (A + 32 + 256 * 7) (A + 2080) (A + 32) 638 (ret :: S) (iv1M E A ti mem 7)
    rds buf (by rw [wadd_c 256 _ (by omega), wsub_c _ _ (by omega) (by omega)]; omega)
  rw [wadd_c (A + 32) 256 (by omega)] at h3
  have h4 := run_iter E buf (fun k => iv2St A ret S (iv2M E A ti mem k) rds k) 7
    (fun k hk => iv2_step E C A ret a0 a1 S _ rds buf k hk)
  unfold iv2St at h4
  simp only [Nat.mul_zero, Nat.add_zero] at h4
  rw [show A + 32 + 256 = A + 288 by omega] at h3
  have h5 := iv2Last E C (A + 32 + 32 * 7) (A + 288) 638 (ret :: S) (iv2M E A ti mem 7) rds buf
    (by rw [wadd_c 32 _ (by omega), wsub_c _ _ (by omega) (by omega)]; omega)
  have h6 := run_jump E 21640 638 (ret :: S) (ivOut E A ti mem) rds buf (C.byte 21640 86 (by decide +kernel))
    (C.jd 638 (by decide))
  have h7 := ivStub E C ret S (ivOut E A ti mem) rds buf
  have h8 := run_jump E 639 ret S (ivOut E A ti mem) rds buf (C.byte 639 86 (by decide +kernel)) hjd
  exact run_trans h0 (run_trans h1 (run_trans h2 (run_trans h3 (run_trans h4 (run_trans h5 (run_trans h6
    (run_trans h7 h8)))))))

theorem iv1M_fr (E : Env3) (A ti : Nat) (L : IvLay A ti) (mem : Nat → Nat) (k : Nat) (hk : k ≤ 7)
    (x : Nat) (hx : x < A + 32 ∨ A + 2080 ≤ x) (hs : 64 ≤ x) : iv1M E A ti mem k x = mem x := by
  obtain ⟨a0, a1, t0, t1⟩ := L
  induction k with
  | zero => rfl
  | succ k ih =>
    show iv1Next_mem E _ _ _ _ _ _ x = mem x
    rw [iv1Next_mem_fr E (ti - 256 + 64 * k) (A + 32 + 256 * k) (A + 2080) (A + 32) 638 _ (by omega) (by omega) x
      (fun c hc => by simp at hc; omega) hs]
    exact ih (by omega)

theorem iv2M_fr (E : Env3) (A ti : Nat) (L : IvLay A ti) (mem : Nat → Nat) (k : Nat) (hk : k ≤ 7)
    (x : Nat) (hx : x < A + 32 ∨ A + 2080 ≤ x) (hs : 64 ≤ x) : iv2M E A ti mem k x = mem x := by
  have L' := L
  obtain ⟨a0, a1, t0, t1⟩ := L'
  induction k with
  | zero =>
    show iv1Last_mem E _ _ _ _ _ _ x = mem x
    rw [iv1Last_mem_fr E (ti - 256 + 64 * 7) (A + 32 + 256 * 7) (A + 2080) (A + 32) 638 _ (by omega) (by omega) x
      (fun c hc => by simp at hc; omega) hs]
    exact iv1M_fr E A ti L mem 7 (by omega) x hx hs
  | succ k ih =>
    show iv2Next_mem E _ _ _ _ x = mem x
    rw [iv2Next_mem_fr E (A + 32 + 32 * k) (A + 288) 638 _ (by omega) (by omega) x
      (fun c hc => by simp at hc; omega) hs]
    exact ih (by omega)

/-- **Frame of `nttInvPhaseTailTb`**: above the scratch words, only A's words change. -/
theorem ivOut_fr (E : Env3) (A ti : Nat) (L : IvLay A ti) (mem : Nat → Nat) (x : Nat)
    (hx : x < A + 32 ∨ A + 2080 ≤ x) (hs : 64 ≤ x) : ivOut E A ti mem x = mem x := by
  have L' := L
  obtain ⟨a0, a1, t0, t1⟩ := L'
  show iv2Last_mem E _ _ _ _ x = mem x
  rw [iv2Last_mem_fr E (A + 32 + 32 * 7) (A + 288) 638 _ (by omega) (by omega) x
    (fun c hc => by simp at hc; omega) hs]
  exact iv2M_fr E A ti L mem 7 (by omega) x hx hs

end L21d
