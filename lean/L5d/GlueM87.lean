/- SPDX-License-Identifier: MIT
   Memory facts for the tail glue of DFQ87X2: the output windows of the key
   contracts are disjoint, the memory after the calls (memK) holds each
   output in its window, and the copy subroutine (copyK) moves the words of
   one row of every window onto row 0 and touches nothing else. -/
import L5d.GlueB87

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q

theorem six (c : Nat) (hc : c < 6) : c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 ∨ c = 4 ∨ c = 5 := by omega

theorem retA_lt (c : Nat) (hc : c < 6) : retA c + retN c ≤ 23968 ∧ 5120 ≤ retA c := by
  rcases six c hc with rfl|rfl|rfl|rfl|rfl|rfl <;> decide

theorem nqC_le (c : Nat) : 10 ≤ nqC c ∧ nqC c ≤ 11 := by unfold nqC; split <;> omega

/-- The output windows of two key contracts are disjoint. -/
theorem reg_disj (c c' : Nat) (hc : c < 6) (hc' : c' < 6) (hne : c ≠ c') (x : Nat) (h1 : retA c ≤ x)
    (h2 : x < retA c + retN c) : x < retA c' ∨ retA c' + retN c' ≤ x := by
  rcases six c hc with rfl|rfl|rfl|rfl|rfl|rfl <;> rcases six c' hc' with rfl|rfl|rfl|rfl|rfl|rfl <;>
    simp only [retA, retN, nqC, List.getD_cons_zero, List.getD_cons_succ] at * <;> simp at * <;> omega

theorem memT_bytes (Ft : List Nat → List Nat) (hTb : ∀ I, ∀ v ∈ Ft I, v < 256) (M0 : Nat → Nat)
    (hM0 : ∀ a, M0 a < 256) : ∀ x, memT Ft M0 x < 256 :=
  wm_bytes _ (wm_bytes _ hM0 _ _ (hTb _)) _ _ (hTb _)

theorem memK_bytes (Fs : Nat → List Nat → List Nat) (hSb : ∀ c I, ∀ v ∈ Fs c I, v < 256) (MT : Nat → Nat)
    (hMT : ∀ a, MT a < 256) : ∀ k x, memK Fs MT k x < 256 := by
  intro k
  induction k with
  | zero => exact hMT
  | succ k ih => exact wm_bytes _ ih _ _ (hSb _ _)

/-- The output of key contract c, on the bytes it reads. -/
def outC (Fs : Nat → List Nat → List Nat) (MT : Nat → Nat) (c : Nat) : List Nat :=
  Fs c (readMem (memK Fs MT (5 - c)) (argA c) (argN c))

theorem memK_reg (Fs : Nat → List Nat → List Nat) (hSl : ∀ c I, c < 6 → (Fs c I).length = retN c) (MT : Nat → Nat)
    (c : Nat) (hc : c < 6) (j : Nat) (hj : j < retN c) : memK Fs MT 6 (retA c + j) = (outC Fs MT c).getD j 0 := by
  have step : ∀ k, 5 - c < k → k ≤ 6 → memK Fs MT k (retA c + j) = (outC Fs MT c).getD j 0 := by
    intro k
    induction k with
    | zero => intro h; omega
    | succ k ih =>
      intro h1 h2
      simp only [memK]
      by_cases hk : k = 5 - c
      · subst hk
        rw [show 5 - (5 - c) = c by omega, wm_in _ _ _ _ (by omega) (by rw [hSl _ _ hc]; omega)]
        unfold outC
        exact congrArg (fun i => List.getD _ i 0) (by omega)
      · rw [wm_out _ _ _ _ (by
          rw [hSl _ _ (by omega)]
          exact reg_disj c (5 - k) hc (by omega) (by omega) _ (by omega) (by omega)), ih (by omega) (by omega)]
  exact step 6 (by omega) (by decide)

/-! ## The copy subroutine -/

theorem copyK_bytes (s : Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256) : ∀ k x, copyK s M k x < 256 := by
  intro k
  induction k with
  | zero => exact hM
  | succ k ih => exact wm_bytes _ ih _ _ (rm_bytes _ ih _ _)

theorem copyK_out (s : Nat) (M : Nat → Nat) (x : Nat) :
    ∀ k, k ≤ 6 → (∀ c, c < k → x < retA c ∨ retA c + 32 * nqC c ≤ x) → copyK s M k x = M x := by
  intro k
  induction k with
  | zero => intro _ _; rfl
  | succ k ih =>
    intro hk h
    simp only [copyK]
    rw [wm_out _ _ _ _ (by rw [rm_length]; exact h k (by omega)), ih (by omega) (fun c hc => h c (by omega))]

/-- Outside the row-0 slots of the six windows, the copy leaves memory unchanged. -/
theorem copyK_out6 (s : Nat) (M : Nat → Nat) (x : Nat) (h : ∀ c, c < 6 → x < retA c ∨ retA c + 32 * nqC c ≤ x) :
    copyK s M 6 x = M x := copyK_out s M x 6 (by decide) h

theorem copyK_in (s : Nat) (hs1 : 384 ≤ s) (hs2 : s ≤ 2688) (M : Nat → Nat) (c : Nat) (hc : c < 6) (j : Nat)
    (hj : j < 32 * nqC c) : copyK s M 6 (retA c + j) = M (retA c + s + j) := by
  have hn := nqC_le c
  have later : ∀ k, c < k → k ≤ 6 → copyK s M k (retA c + j) = copyK s M (c + 1) (retA c + j) := by
    intro k
    induction k with
    | zero => intro h; omega
    | succ k ih =>
      intro h1 h2
      by_cases hk : k = c
      · subst hk; rfl
      · rw [show copyK s M (k + 1) (retA c + j) = writeMem (copyK s M k) (retA k)
            (readMem (copyK s M k) (retA k + s) (32 * nqC k)) (retA c + j) from rfl]
        rw [wm_out _ _ _ _ (by
          rw [rm_length]
          have := reg_disj c k hc (by omega) (fun h => hk h.symm) (retA c + j) (by omega) (by unfold retN; omega)
          unfold retN at this; omega), ih (by omega) (by omega)]
  rw [later 6 (by omega) (by decide)]
  simp only [copyK]
  rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega), show retA c + j - retA c = j by omega,
    rm_getD _ _ _ _ hj]
  apply copyK_out s M _ c (by omega)
  intro c' hc'
  have := reg_disj c c' hc (by omega) (by omega) (retA c + s + j) (by omega) (by unfold retN; omega)
  unfold retN at this; omega

end MLDSA.KS.L5d
