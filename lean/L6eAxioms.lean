/- SPDX-License-Identifier: MIT -/
-- Theorems of L6e: mode 1 of the wire front end (t1 in FIPS 10-bit form, nttFwWire inlined): one turn of the loop
-- over t1 against Noble's forward NTT (`nttTurn`), the loop (`nttLoop`), the abstract interpreter and its soundness.
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L6e.Witness
#print axioms L6e.t1w_fields
#print axioms L6e.xr_eq
#print axioms L6e.wmul_exact
#print axioms L6e.wshl_pkv
#print axioms L6e.pkv_or
#print axioms L6e.repW_ext
#print axioms L6e.abin_sound
#print axioms L6e.astep_sound
#print axioms L6e.arun_sound
#print axioms L6e.wireSlice_app
#print axioms L6e.opsOK_sound
#print axioms L6e.landJD_sound
#print axioms L6e.aterm_sound
#print axioms L6e.aexec_sound
#print axioms L6e.nttBlocks_ok
#print axioms L6e.nttOK_true
#print axioms L6e.fwd_res
#print axioms L6e.fy_tco
#print axioms L6e.dot_arith
#print axioms L6e.dot_out
#print axioms L6e.repL_det
#print axioms L6e.repL_syms
#print axioms L6e.nttTurn
#print axioms L6e.k6933
#print axioms L6e.nttLoop
#print axioms L6e.tabBytes_ok
#print axioms L6e.table_hyp_satisfiable
