/- SPDX-License-Identifier: MIT -/
-- 89 theorems of L12e (generic ML-DSA-65 verifier, continued): the NTT body of the forward kernel (bytes 3820-19116)
-- by abstract execution (Abs: KS's forward-body domain plus residue products and unaligned stores; Seg*/Fin*:
-- the kernel-checked runs and final checks; Run: body65), and the whole forward kernel on its response and
-- challenge paths (Kernel: fwd65_body, fwd65_resp, fwd65_resp_noble, fwd65_raw_full; Layout, Words: the matrix
-- lane layout of the output); non-vacuity (Witness).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L12e.Abs
import L12e.Code
import L12e.Check
import L12e.St0
import L12e.St1
import L12e.St2
import L12e.St3
import L12e.Seg0
import L12e.Seg1
import L12e.Seg2
import L12e.Seg3
import L12e.Fin0
import L12e.Fin1
import L12e.Fin2
import L12e.Fin3
import L12e.Run
import L12e.Kernel
import L12e.Layout
import L12e.Words
import L12e.Witness
set_option autoImplicit false

#print axioms L12e.rep_lt
#print axioms L12e.dotval_ext
#print axioms L12e.rep_ext
#print axioms L12e.RepL_length
#print axioms L12e.RepL_get
#print axioms L12e.RepL_set
#print axioms L12e.RepL_ext
#print axioms L12e.RepL_cons1
#print axioms L12e.RepL_cons2
#print axioms L12e.RepL_cons3
#print axioms L12e.addG_sound
#print axioms L12e.subG_sound
#print axioms L12e.mulC_sound
#print axioms L12e.mulG_sound
#print axioms L12e.andG_sound
#print axioms L12e.modG_sound
#print axioms L12e.mmG_sound
#print axioms L12e.lookup_filter
#print axioms L12e.wordAt_congr'
#print axioms L12e.wordAt_mstore_disj
#print axioms L12e.lookup_mem'
#print axioms L12e.lastW_mem
#print axioms L12e.lastW_win
#print axioms L12e.extract_sim
#print axioms L12e.isExt_sound
#print axioms L12e.abin_sound
#print axioms L12e.step_bin
#print axioms L12e.binStep_sound
#print axioms L12e.astep_sound
#print axioms L12e.arun_sound
#print axioms L12e.arunP_sound
#print axioms L12e.seg0_ok
#print axioms L12e.seg1_ok
#print axioms L12e.seg2_ok
#print axioms L12e.seg3_ok
#print axioms L12e.dots_ok
#print axioms L12e.bytes_ok0
#print axioms L12e.bytes_ok1
#print axioms L12e.bytes_ok2
#print axioms L12e.bytes_ok3
#print axioms L12e.bytes_ok4
#print axioms L12e.bytes_ok5
#print axioms L12e.bytes_ok6
#print axioms L12e.bytes_ok7
#print axioms L12e.dot_coef
#print axioms L12e.outPos_cases
#print axioms L12e.slotOf_outPos
#print axioms L12e.slotOf_spec
#print axioms L12e.parts_split
#print axioms L12e.bytes_all
#print axioms L12e.body65
#print axioms L12e.codeAt_append
#print axioms L12e.opsAt_sound
#print axioms L12e.body_code65
#print axioms L12e.run_retPre
#print axioms L12e.fwd65_body
#print axioms L12e.fwd65_resp
#print axioms L12e.startF_congr
#print axioms L12e.coef_congr
#print axioms L12e.fwdOut_congr
#print axioms L12e.fwd65_resp_noble
#print axioms L12e.fwd65_raw_full
#print axioms L12e.win8
#print axioms L12e.fwdOut_getD
#print axioms L12e.win_coef
#print axioms L12e.win_zero
#print axioms L12e.slotOf_c0
#print axioms L12e.slotOf_c1
#print axioms L12e.slotOf_c2
#print axioms L12e.slotOf_c3
#print axioms L12e.slotOf_z0
#print axioms L12e.slotOf_z1
#print axioms L12e.outPos_0
#print axioms L12e.outPos_1
#print axioms L12e.outPos_2
#print axioms L12e.outPos_3
#print axioms L12e.fwdOut_word
#print axioms L12e.coef_lt
#print axioms L12e.fwdOut_length
#print axioms L12e.ntt_words
#print axioms L12e.fwd65_raw_words
#print axioms L12e.fwd65_resp_words
#print axioms L12e.wordN_zero
#print axioms L12e.cdword_zero
#print axioms L12e.fwd65_raw_fires
#print axioms L12e.cdIn65_range
#print axioms L12e.cdIn65_tail
#print axioms L12e.fwd65_resp_fires
#print axioms L12e.fwd65_resp_words_fires
