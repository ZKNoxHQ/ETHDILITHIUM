/- SPDX-License-Identifier: MIT
   The tail glue of DFQ87X2 (runtime bytes [15507, 16187)), part A: the two
   terminal calls and the six key-contract calls, in the pc-based model.

   The terminal is called in place on the forward records of group 1 (at
   11872) and of group 0 (at 3680), 8192 bytes each. Key contract c (c = 5
   down to 0) is called on the bytes [argA c, argA c + argN c) and answers
   retN c bytes at retA c. The calls are given as functions of their inputs
   (Ft, Fs c); memT and memK are the memories they leave. -/
import L5d.Call87
import MLDSA.KS.Q.GlueOK

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q

/-- Quartets held by key contract c, and its first quartet. -/
def nqC (c : Nat) : Nat := if c < 4 then 11 else 10
def firstC (c : Nat) : Nat := if c < 5 then 11 * c else 54
/-- Input and output windows of key contract c. -/
def argA (c : Nat) : Nat := 3680 + 128 * firstC c
def argN (c : Nat) : Nat := 8192 + 128 * nqC c
def retA (c : Nat) : Nat := [11872, 5120, 14912, 8160, 17952, 20960].getD c 0
def retN (c : Nat) : Nat := 2688 + 32 * nqC c

theorem retA_ge (c : Nat) (hc : c ≤ 5) : 5120 ≤ retA c := by
  rcases (show c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 ∨ c = 4 ∨ c = 5 by omega) with rfl|rfl|rfl|rfl|rfl|rfl <;> decide

/-- Memory after the two terminal calls. -/
def memT (Ft : List Nat → List Nat) (M0 : Nat → Nat) : Nat → Nat :=
  writeMem (writeMem M0 11872 (Ft (readMem M0 11872 8192))) 3680 (Ft (readMem M0 3680 8192))

/-- Memory after k key-contract calls (contracts 5, 4, ..., 6 - k). -/
def memK (Fs : Nat → List Nat → List Nat) (MT : Nat → Nat) : Nat → Nat → Nat
  | 0 => MT
  | k + 1 => writeMem (memK Fs MT k) (retA (5 - k)) (Fs (5 - k) (readMem (memK Fs MT k) (argA (5 - k)) (argN (5 - k))))

theorem memT_low (Ft : List Nat → List Nat) (M0 : Nat → Nat) (x : Nat)
    (hx : x < 3680) : memT Ft M0 x = M0 x := by
  unfold memT
  rw [wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega)]

theorem memK_low (Fs : Nat → List Nat → List Nat) (MT : Nat → Nat) (x : Nat) (hx : x < 5120) :
    ∀ k, memK Fs MT k x = MT x := by
  intro k
  induction k with
  | zero => rfl
  | succ k ih =>
    simp only [memK]
    rw [wm_out _ _ _ _ (Or.inl (by have := retA_ge (5 - k) (by omega); omega)), ih]

set_option maxRecDepth 100000 in
theorem callsA87_ok : callOK glueB87 1 8192 11872 8192 11872 2144 8192 16099 = true ∧
    callOK glueB87 30 8192 3680 8192 3680 2144 8192 16099 = true ∧
    (List.range 6).all (fun k => callOK glueB87 (59 + 29 * k) (retN (5 - k)) (retA (5 - k)) (argN (5 - k))
      (argA (5 - k)) (2336 + 32 * (5 - k)) (retN (5 - k)) 16099) = true := by
  decide +kernel

/-- The eight calls: from pc 15508 to 15740. -/
theorem callsA87 (E : Env) (hg : CodeAt E.code 15507 glueB87) (M0 : Nat → Nat) (S : List Nat) (rds : Nat)
    (Ft : List Nat → List Nat) (hT : ∀ I, I.length = 8192 → E.call (wordAt M0 2144) I = some (Ft I))
    (hTl : ∀ I, (Ft I).length = 8192)
    (Fs : Nat → List Nat → List Nat)
    (hS : ∀ c, c < 6 → ∀ I, I.length = argN c → E.call (wordAt M0 (2336 + 32 * c)) I = some (Fs c I))
    (hSl : ∀ c I, c < 6 → (Fs c I).length = retN c) :
    ∃ rd, Reach E (.run ⟨15508, S, M0, rds⟩) (.run ⟨15740, S, memK Fs (memT Ft M0) 6, rd⟩) := by
  obtain ⟨h1, h2, h3⟩ := callsA87_ok
  have tk (l : List Nat) (n : Nat) (h : l.length = n) : l.take n = l := List.take_of_length_le (by omega)
  -- terminal, group 1
  have s1 := call_ok E 15507 glueB87 hg 1 8192 11872 8192 11872 2144 8192 16099 h1 S M0 rds
    (Ft (readMem M0 11872 8192)) (hT _ (rm_length _ _ _)) (hTl _) (by decide)
  rw [tk _ _ (hTl _)] at s1
  generalize hM1 : writeMem M0 11872 (Ft (readMem M0 11872 8192)) = M1 at s1
  have w1 : wordAt M1 2144 = wordAt M0 2144 := by
    apply word_congr; intro j hj; rw [← hM1, wm_out _ _ _ _ (by omega)]
  have i2 : readMem M1 3680 8192 = readMem M0 3680 8192 := by
    apply rm_ext; intro j hj; rw [← hM1, wm_out _ _ _ _ (by omega)]
  -- terminal, group 0
  have s2 := call_ok E 15507 glueB87 hg 30 8192 3680 8192 3680 2144 8192 16099 h2 S M1 8192
    (Ft (readMem M0 3680 8192)) (by rw [w1, i2]; exact hT _ (rm_length _ _ _)) (hTl _) (by decide)
  rw [tk _ _ (hTl _)] at s2
  have eT : writeMem M1 3680 (Ft (readMem M0 3680 8192)) = memT Ft M0 := by rw [← hM1]; rfl
  rw [eT] at s2
  -- key contracts
  have slots (k c : Nat) (hc : c < 6) : wordAt (memK Fs (memT Ft M0) k) (2336 + 32 * c) = wordAt M0 (2336 + 32 * c) := by
    apply word_congr; intro j hj
    rw [memK_low _ _ _ (by omega), memT_low _ _ _ (by omega)]
  have ind : ∀ k, k ≤ 6 → ∃ rd, Reach E (.run ⟨15566, S, memT Ft M0, 8192⟩)
      (.run ⟨15566 + 29 * k, S, memK Fs (memT Ft M0) k, rd⟩) := by
    intro k
    induction k with
    | zero => exact fun _ => ⟨8192, reach_refl _ _⟩
    | succ k ih =>
      intro hk
      obtain ⟨rd, hr⟩ := ih (by omega)
      have hk' := List.all_eq_true.mp h3 k (List.mem_range.mpr (by omega))
      have s := call_ok E 15507 glueB87 hg (59 + 29 * k) _ _ _ _ _ _ _ hk' S (memK Fs (memT Ft M0) k) rd
        (Fs (5 - k) (readMem (memK Fs (memT Ft M0) k) (argA (5 - k)) (argN (5 - k))))
        (by rw [slots k (5 - k) (by omega)]; exact hS _ (by omega) _ (rm_length _ _ _))
        (hSl _ _ (by omega)) (by unfold retN nqC; split <;> decide)
      rw [tk _ _ (hSl _ _ (by omega)), show 15507 + (59 + 29 * k) = 15566 + 29 * k by omega,
        show 15566 + 29 * k + 29 = 15566 + 29 * (k + 1) by omega] at s
      exact ⟨_, reach_trans hr s⟩
  obtain ⟨rd, s3⟩ := ind 6 (by decide)
  exact ⟨rd, reach_trans s1 (reach_trans s2 s3)⟩

end MLDSA.KS.L5d
