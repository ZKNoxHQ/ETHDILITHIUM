/- SPDX-License-Identifier: MIT -/
import L23d.Witness
-- Theorems of L23d: `_unpackZRotCalldata` (L22a's ZRun) from the bytecode, L21d's ArithOK for every environment
-- (L22d + L22e), the key pointer words (Core2Lo, KeyContig), and the composition: ETH ML-DSA-44 on the
-- ZKNOX_ethdilithium bytecode with L22a's HintRun as the one remaining hypothesis (frame and world forms).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
set_option autoImplicit false
#print axioms L23d.grp_check
#print axioms L23d.tgrp_check
#print axioms L23d.win_vals
#print axioms L23d.tail_vals
#print axioms L23d.win_bad
#print axioms L23d.tail_bad
#print axioms L23d.zLoop_lanes
#print axioms L23d.zTail_slot
#print axioms L23d.unpack_run
#print axioms L23d.fieldAt_fields
#print axioms L23d.good_iff
#print axioms L23d.goodN_iff
#print axioms L23d.zRun
#print axioms L23d.TW_eq
#print axioms L23d.arithOK
#print axioms L23d.keyWords_dTab
#print axioms L23d.lo_contig_of
#print axioms L23d.front_runX
#print axioms L23d.dec_acceptX
#print axioms L23d.preSpecXK_of
#print axioms L23d.verify4_accept_XK
#print axioms L23d.ethVerify_correct_XK
#print axioms L23d.ethVerify_correct_of_hint
#print axioms L23d.cdz_frame6
#print axioms L23d.ethVerify_world_of_hint
#print axioms L23d.W.unpack_run_fires
#print axioms L23d.W.zRun_fires
#print axioms L23d.W.keyWords_nonvacuous
#print axioms L23d.W.cdz0
