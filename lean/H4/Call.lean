/- SPDX-License-Identifier: MIT
   A helper on its bytes: the blocks, the jump destinations, the four-way permutation as a routine. -/
import H4.Pass
import X4.KLoop0
import X4.KLoop160
import X4.KRes0
import X4.KRes160
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The frame runs the code of `n` bytes given as the number N; the destinations of `J` are valid. -/
structure HCode (E : Env3) (N n : Nat) (J : List Nat) : Prop where
  code : ∀ p, p < n → E.toEnv.code p = natCode N n p
  jd : ∀ d ∈ J, E.toEnv.jd d = true

theorem has_of (E : Env3) (N n : Nat) (B : List Blk) (J J' : List Nat) (h : HCode E N n J') (hJ : J ⊆ J')
    (h1 : B.all (blkOK N n) = true) (h2 : J.all (fun d => Nat.blt d n && Nat.beq (natCode N n d) 0x5b) = true) :
    Has E B J := by
  simp only [List.all_eq_true, Bool.and_eq_true] at h1 h2
  constructor
  · intro b hb
    exact natCode_at N n b (h1 b hb) _ h.code
  · intro d hd
    obtain ⟨a, b⟩ := h2 d hd
    exact ⟨h.jd d (hJ hd), by rw [h.code d (Nat.blt_eq.mp a)]; exact Nat.eq_of_beq_eq_true b⟩

/-- A list of bytes in the code. -/
theorem codeAt_nat (code : Nat → Nat) (N n base : Nat) (L : List Nat) (hc : ∀ p, p < n → code p = natCode N n p)
    (hL : ∀ b ∈ L, b < 256) (hn : base + L.length ≤ n) (h : N / 256 ^ (n - (base + L.length)) % 256 ^ L.length = bigN L) :
    CodeAt code base L := by
  intro i hi
  rw [hc _ (by omega), ← bigN_getD L hL i hi, ← h, natCode]
  have e : n - 1 - (base + i) = (n - (base + L.length)) + (L.length - 1 - i) := by omega
  rw [e, Nat.pow_add, ← Nat.div_div_eq_div_mul]
  generalize N / 256 ^ (n - (base + L.length)) = X
  have e2 : L.length = (L.length - 1 - i) + (i + 1) := by omega
  generalize L.length - 1 - i = k at *
  rw [e2, Nat.pow_add, Nat.mod_mul_right_div_self, Nat.mod_mod_of_dvd _ (by
    rw [Nat.pow_succ]; exact Nat.dvd_mul_left _ _)]

/-- The permutation at `pe`, called with the return address on the top of the stack. -/
def PermCall (E : Env3) (A B pe back : Nat) : Prop :=
  ∀ (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat) (F : Nat → State), (∀ x, m x < 256) → St4 m A F →
    ∃ m', Run E ⟨pe, back :: S, m, rds⟩ buf ⟨back + 1, S, m', rds⟩ buf ∧ (∀ x, m' x < 256) ∧
      St4 m' A (fun k => keccakF (F k)) ∧ ∀ x, x < A ∨ A + 800 ≤ x → x < B ∨ B + 800 ≤ x → m' x = m x

theorem perm_call (E : Env3) (A B pe len back : Nat) (hK : X4.KernelRun E A B (pe + 1) len)
    (h1 : E.toEnv.code pe = 0x5b) (h2 : E.toEnv.code (pe + 1 + len) = 0x56) (h3 : E.toEnv.code back = 0x5b)
    (h4 : E.toEnv.jd back = true) : PermCall E A B pe back := by
  intro S m rds buf F hm hF
  obtain ⟨m', R, hm', hP, hO⟩ := hK (back :: S) m rds buf hm
  refine ⟨m', ?_, hm', ?_, fun x a b => hO x (by omega) (by omega)⟩
  · exact run_trans (run_jumpdest E pe _ rfl _ m rds buf h1) (run_trans R
      (run_trans (run_jump E _ back S m' rds buf h2 h4) (run_jumpdest E back _ rfl S m' rds buf h3)))
  · intro i hi k hk
    rw [hP i hi k hk]
    exact congrFun (fnOf_congr keccakL _ _ fun j hj => hF j hj k hk) i

end MLDSA.KS.H4
