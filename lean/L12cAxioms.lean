/- SPDX-License-Identifier: MIT -/
-- 53 theorems of L12c (generic ML-DSA-65 verifier, continued): the matrix kernel's inverse part is the KS inverse
-- kernel with MLOAD for CALLDATALOAD (Sim, KsLink), the generalized KS column steps (ColsZ), its run to the phase
-- tail on the L12b input interface, KS's model = nist-lean transformE on its windows, and the tail split (Tail65).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L12c.Tail65
import L12c.Sim
import L12c.ColsZ
import L12c.KsLink

#print axioms L12c.mtail_split
#print axioms L12c.run_cons
#print axioms L12c.run_failed
#print axioms L12c.run_nr
#print axioms L12c.step_cd
#print axioms L12c.step_mem
#print axioms L12c.other_case
#print axioms L12c.sim
#print axioms L12c.run_nocdl
#print axioms L12c.col0_z
#print axioms L12c.mcolStep0
#print axioms L12c.col1_z
#print axioms L12c.mcolStep1
#print axioms L12c.col2_z
#print axioms L12c.mcolStep2
#print axioms L12c.col3_z
#print axioms L12c.mcolStep3
#print axioms L12c.col4_z
#print axioms L12c.mcolStep4
#print axioms L12c.col5_z
#print axioms L12c.mcolStep5
#print axioms L12c.col6_z
#print axioms L12c.mcolStep6
#print axioms L12c.col7_z
#print axioms L12c.mcolStep7
#print axioms L12c.colOpsAll_split
#print axioms L12c.mtail_ks
#print axioms L12c.wf_preM
#print axioms L12c.colsA_nocdl
#print axioms L12c.hdr6_run
#print axioms L12c.oct_run'
#print axioms L12c.blk10_run'
#print axioms L12c.oct_step'
#print axioms L12c.blk10_step'
#print axioms L12c.mpre_run
#print axioms L12c.mcols_run
#print axioms L12c.endSwap
#print axioms L12c.cdword_cdOf
#print axioms L12c.mtail_run
#print axioms L12c.lanesMem_lt
#print axioms L12c.word_of_pieces
#print axioms L12c.laneWord8
#print axioms L12c.lanes_word
#print axioms L12c.yA_lt
#print axioms L12c.groups_word
#print axioms L12c.matrix65_mphase
#print axioms L12c.updL_eq
#print axioms L12c.rest_eq
#print axioms L12c.A2_size_ks
#print axioms L12c.start_getD
#print axioms L12c.toCoeffs_congr
#print axioms L12c.vOf_A2
#print axioms L12c.matrix65_digit
