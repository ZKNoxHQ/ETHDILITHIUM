/- SPDX-License-Identifier: MIT -/
-- Theorems of L16l: DFS44G3 / DFS44G3C closed headlines (L16k's host environment composed with L16j's refill
-- branch, no hypothesis on the code), the accept/reject sides, the closed ACVP witness. Each must depend on
-- propext, Classical.choice, Quot.sound at most.
import L16l.Closed
import L16l.Witness
set_option autoImplicit false

#print axioms L16l.fips_accept_tape
#print axioms L16l.fips_of_core
#print axioms L16l.envs_S
#print axioms L16l.envs_C
#print axioms L16l.accept_gen
#print axioms L16l.reject_gen
#print axioms L16l.reject_halts_gen
#print axioms L16l.dfs44g3_correct_closed
#print axioms L16l.dfs44g3c_correct_closed
#print axioms L16l.dfs44g3_closed_sides
#print axioms L16l.dfs44g3c_closed_sides
#print axioms L16l.dfs44g3_correct_closed_G
#print axioms L16l.dfs44g3c_correct_closed_G
#print axioms L16l.W.callModelR_K
#print axioms L16l.W.dfs44g3_closed_nonvacuous
#print axioms L16l.W.dfs44g3c_closed_nonvacuous
#print axioms L16l.W.dfs44g3_closed_fires
#print axioms L16l.W.dfs44g3c_closed_fires
