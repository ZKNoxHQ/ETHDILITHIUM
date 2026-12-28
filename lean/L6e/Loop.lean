/- SPDX-License-Identifier: MIT
   L6e: the loop over the polynomials of t1 in mode 1 (head at 6932: `i < k`, body 6946..6931 = one
   `nttTurn`), from its head with counter i to its exit at 6940 once i = k.

   `nttLoop`: with the stack 0x140, d, i, w3, w4, cp, 0xb60, k, w8..w15 at 6932 (the table _TW_WIRE at 0x160),
   the code reaches 6940 with d + 1056 n, k, cp + 320 n (n = k - i) and the rest unchanged; for every
   turn t < n the poly at d + 1056 t is 32 followed by the forward NTT of 2^13 · t1 read at cp + 320 t, as
   in `nttTurn`; memory outside [0, 64), [0x1260, 0x1a60) and [d, d + 1056 n) is unchanged. -/
import L6e.Ntt

set_option autoImplicit false

namespace L6e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Inv MLDSA.KS.Wire
  MLDSA.KS.Fwd

def s6933 : List Op := [.dup 8, .dup 4, .other 16, .push 2 0x1b22]

theorem k6933 : wireSlice 6933 ((assemble s6933).map UInt8.toNat) = true ∧ seg3OK s6933 = true ∧
    (assemble s6933).length = 6 := by decide +kernel

theorem r6933 (E : Env3) (x0 x1 x2 x3 x4 x5 x6 x7 : Nat) (S : List Nat) (mem : Nat → Nat) (m : Nat) : ∃ m',
    run1 E s6933 (.running ⟨x0 :: x1 :: x2 :: x3 :: x4 :: x5 :: x6 :: x7 :: S, mem⟩, m) =
      (.running ⟨0x1b22 :: (if x2 < x7 then 1 else 0) :: x0 :: x1 :: x2 :: x3 :: x4 :: x5 :: x6 :: x7 :: S, mem⟩,
        m') := ⟨_, rfl⟩

/-- The output of turn t: the poly of the t1 at cp. -/
def PolyAt (cd : Nat → UInt8) (mem : Nat → Nat) (d cp : Nat) : Prop :=
  wordAt mem d = 32 ∧ ∀ m, m < 32 → wordAt mem (d + 32 + 32 * m) =
    pkv ((List.range 8).map fun j => (transformE false (t1v cd cp)).getD (8 * m + j) 0)

theorem wordAt_frame (m m' : Nat → Nat) (a : Nat) (h : ∀ y, a ≤ y → y < a + 32 → m' y = m y) :
    wordAt m' a = wordAt m a := by
  rw [wordAt_eq, wordAt_eq]
  apply wordN_congr
  intro i hi
  exact h (a + i) (by omega) (by omega)

theorem polyAt_frame (cd : Nat → UInt8) (m m' : Nat → Nat) (d cp : Nat)
    (h : ∀ y, d ≤ y → y < d + 1056 → m' y = m y) (hp : PolyAt cd m d cp) : PolyAt cd m' d cp := by
  refine ⟨?_, fun k hk => ?_⟩
  · rw [wordAt_frame m m' d (fun y h1 h2 => h y h1 (by omega))]; exact hp.1
  · rw [wordAt_frame m m' _ (fun y h1 h2 => h y (by omega) (by omega))]; exact hp.2 k hk

variable {E : Env3} {v44 v65 v87 h44 h65 h87 : Nat}

theorem nttLoop (C : WireCode E v44 v65 v87 h44 h65 h87) (w3 w4 k : Nat) (ws rest : List Nat) (rds : Nat)
    (buf : List Nat) (hw3 : w3 < 2^256) (hw4 : w4 < 2^256) (hk : k < 2^64) (hws : ws.length = 8)
    (hws' : ∀ w ∈ ws, w < 2^256) :
    ∀ (n i d cp : Nat) (mem : Nat → Nat), i + n = k → cp + 320 * n < 2^64 → d + 1056 * n < 2^64 → LIM ≤ d →
      (∀ j, j < 80 → wordAt mem (0x160 + 32 * j) = twWords.getD j 0) →
      ∃ mem' : Nat → Nat,
        Run E ⟨6932, 0x140 :: d :: i :: w3 :: w4 :: cp :: 0xb60 :: k :: (ws ++ rest), mem, rds⟩ buf
          ⟨6940, 0x140 :: (d + 1056 * n) :: k :: w3 :: w4 :: (cp + 320 * n) :: 0xb60 :: k :: (ws ++ rest), mem',
            rds⟩ buf ∧
        (∀ t, t < n → PolyAt E.toEnv.cd mem' (d + 1056 * t) (cp + 320 * t)) ∧
        (∀ y, ¬ (y < 64 ∨ (BUF ≤ y ∧ y < LIM) ∨ (d ≤ y ∧ y < d + 1056 * n)) → mem' y = mem y)
  | 0, i, d, cp, mem, hik, _, _, _, _ => by
    have hik' : i = k := by omega
    subst hik'
    refine ⟨mem, ?_, fun t ht => absurd ht (Nat.not_lt_zero t), fun _ _ => rfl⟩
    simp only [Nat.add_zero, Nat.mul_zero]
    have s := run_jumpdest E 6932 6933 rfl (0x140 :: d :: i :: w3 :: w4 :: cp :: 0xb60 :: i :: (ws ++ rest)) mem
      rds buf (C.byte 6932 91 (by decide +kernel))
    replace s := run_trans s (run_segW C 6933 s6933 6 k6933 6939 rfl _ _ _ _ _ _ (r6933 E _ _ _ _ _ _ _ _ _ _))
    replace s := run_trans s (run_jumpi_no E 6939 6940 rfl _ _ _ _ _ _ (C.byte 6939 87 (by decide +kernel))
      (by rw [if_neg (Nat.lt_irrefl i)]))
    exact s
  | n + 1, i, d, cp, mem, hik, hcp, hd, hL, htab => by
    have s := run_jumpdest E 6932 6933 rfl (0x140 :: d :: i :: w3 :: w4 :: cp :: 0xb60 :: k :: (ws ++ rest)) mem
      rds buf (C.byte 6932 91 (by decide +kernel))
    replace s := run_trans s (run_segW C 6933 s6933 6 k6933 6939 rfl _ _ _ _ _ _ (r6933 E _ _ _ _ _ _ _ _ _ _))
    replace s := run_trans s (run_jumpi_yes E 6939 6946 _ _ _ _ _ (C.byte 6939 87 (by decide +kernel))
      (by rw [if_pos (by omega)]; decide) (C.jd 6946 (by decide)))
    replace s := run_trans s (run_jumpdest E 6946 6947 rfl _ _ _ _ (C.byte 6946 91 (by decide +kernel)))
    obtain ⟨mem1, r1, h32, hwords, hfr1⟩ := nttTurn C cp d i w3 w4 (k :: ws) rest mem rds buf (by omega) (by omega)
      (by omega) hL hw3 hw4 (by simp [hws]) (by
        intro w hw
        rcases List.mem_cons.mp hw with rfl | hw
        · omega
        · exact hws' w hw) htab
    replace s := run_trans s r1
    have htab1 : ∀ j, j < 80 → wordAt mem1 (0x160 + 32 * j) = twWords.getD j 0 := by
      intro j hj
      rw [wordAt_frame mem mem1 _ (fun y h1 h2 => hfr1 y (by unfold InRegion BUF LIM at *; omega))]
      exact htab j hj
    obtain ⟨mem2, r2, hp2, hfr2⟩ := nttLoop C w3 w4 k ws rest rds buf hw3 hw4 hk hws hws' n (i + 1) (d + 1056)
      (cp + 320) mem1 (by omega) (by omega) (by omega) (by omega) htab1
    refine ⟨mem2, ?_, ?_, ?_⟩
    · rw [show d + 1056 * (n + 1) = d + 1056 + 1056 * n by omega,
        show cp + 320 * (n + 1) = cp + 320 + 320 * n by omega]
      exact run_trans s r2
    · intro t ht
      cases t with
      | zero =>
        simp only [Nat.mul_zero, Nat.add_zero]
        refine polyAt_frame E.toEnv.cd mem1 mem2 d cp (fun y h1 h2 => hfr2 y (by unfold BUF LIM at *; omega))
          ⟨h32, hwords⟩
      | succ t =>
        have := hp2 t (by omega)
        rw [show d + 1056 + 1056 * t = d + 1056 * (t + 1) by omega,
          show cp + 320 + 320 * t = cp + 320 * (t + 1) by omega] at this
        exact this
    · intro y hy
      rw [hfr2 y (by omega), hfr1 y (by unfold InRegion SMAX; omega)]

end L6e
