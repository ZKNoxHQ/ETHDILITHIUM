/- SPDX-License-Identifier: MIT
   Use of a certificate without exit: the old code goes through the first state of the certificate and ends, so the new code
   ends in the same way from the matching state. -/
import H4.SimU
import H4.Exec
import L1c.Loop
set_option autoImplicit false

namespace MLDSA.KS.H4.Sim
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem sim_fin {G : Gl} {F : Nat → Nat} {E0 E : Env3} (V : Env2 G F E0 E) {T0 T1 : List Nat} {fuel : Nat}
    (hall : G.Cs.all (segOK G fuel) = true) (hno : G.Cs.filter Cut.ex = []) {c : Cut} {S0 S1 : St}
    (hok : segOK G fuel c = true) (hex : c.ex = false) {b0 b1 : List Nat} (r : RelC G.D G.W G.nf F T0 T1 c S0 b0 S1 b1)
    {res : Res} (hres : Halted res) {g0 g : Nat} {b : List Nat} (hrun : Reach4 E0 ((.run S0, g0), b0) ((res, g), b)) :
    RunEnd E S1 b1 res := by
  intro m
  rcases sim_end1 V hall hok hex r hres hrun m with ⟨-, h⟩ | ⟨c', hc, he, -⟩
  · exact h
  · have : c' ∈ G.Cs.filter Cut.ex := List.mem_filter.mpr ⟨hc, he⟩
    rw [hno] at this; cases this

theorem sim_through {G : Gl} {F : Nat → Nat} {E0 E : Env3} (V : Env2 G F E0 E) {T0 T1 : List Nat} {fuel : Nat}
    (hall : G.Cs.all (segOK G fuel) = true) (hno : G.Cs.filter Cut.ex = []) {c : Cut} {S S0 S1 : St}
    (hok : segOK G fuel c = true) (hex : c.ex = false) {b b0 b1 : List Nat} (r : RelC G.D G.W G.nf F T0 T1 c S0 b0 S1 b1)
    {res : Res} (hres : Halted res) (h0 : Run E0 S b S0 b0) (hrun : RunEnd E0 S b res) : RunEnd E S1 b1 res := by
  obtain ⟨m1, h1⟩ := h0 0
  obtain ⟨m2, b2, h2⟩ := hrun 0
  exact sim_fin V hall hno hok hex r hres
    (MLDSA.KS.Host.reach4_det E0 _ _ _ _ _ h1 h2 (by obtain ⟨o, rfl | rfl⟩ := hres <;> trivial))

/-- A digit of a slice of a number. -/
theorem natCode_seg (N n b len M p : Nat) (h : N / 256 ^ (n - b - len) % 256 ^ len = M) (h1 : b ≤ p) (h2 : p < b + len)
    (h3 : b + len ≤ n) : natCode N n p = M / 256 ^ (b + len - 1 - p) % 256 := by
  subst h
  obtain ⟨k, hk⟩ : ∃ k, b + len - 1 - p = k := ⟨_, rfl⟩
  have e1 : n - 1 - p = (n - b - len) + k := by omega
  have e2 : len = k + (len - k - 1 + 1) := by omega
  rw [hk]
  unfold natCode
  rw [e1, Nat.pow_add, ← Nat.div_div_eq_div_mul]
  generalize N / 256 ^ (n - b - len) = x
  rw [e2, Nat.pow_add, Nat.mod_mul_right_div_self, Nat.pow_succ, Nat.mod_mul_left_mod]

end MLDSA.KS.H4.Sim
