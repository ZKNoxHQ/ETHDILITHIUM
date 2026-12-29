/- SPDX-License-Identifier: MIT -/
import L22c.Spec
import L22c.GlueLem
import L22c.JLoop
import L22c.ILoop
import L22c.Glue
import L22c.Join
import L22c.Hint44
import L22c.Lane
import L22c.Iter
import L22c.WpIter
import L22c.WpLoop
import L22c.Final
-- Theorems of L22c: the glue of dilithiumCore2DotPacked (pc 3984 -> 2887) in the pinned ZKNOX_ethdilithium runtime,
-- writePhaseHint44 from the bytecode, the join of the L21c / L21d kernel interfaces and the accept theorems of
-- verify(bytes,bytes,bytes,bytes) from ArithOK and PreSpecX.
-- Each must depend on propext, Classical.choice, Quot.sound at most.
set_option autoImplicit false

#print axioms L22c.ks2_of_l21c
#print axioms L22c.ks2_of_l21d
#print axioms L22c.jloop
#print axioms L22c.iloop
#print axioms L22c.core2_glue
#print axioms L22c.core2RunE_of
#print axioms L22c.mvExtra_of
#print axioms L22c.core2RunEC_of
#print axioms L22c.preSpec_of_X
#print axioms L22c.verify4_accept_of_EC
#print axioms L22c.ethVerify_correct_of_EC
#print axioms L22c.verify4_accept_of_arith_wp
#print axioms L22c.ethVerify_correct_of_arith_wp
#print axioms L22c.phase_core
#print axioms L22c.code_cell
#print axioms L22c.phaseCell_cell
#print axioms L22c.adj_hint
#print axioms L22c.add_eq_or
#print axioms L22c.testBit_sumT
#print axioms L22c.packW_bit
#print axioms L22c.packW_byte
#print axioms L22c.codeW_ln
#print axioms L22c.adjW_L4
#print axioms L22c.adj_gam
#print axioms L22c.raw_gam
#print axioms L22c.mem_B0
#print axioms L22c.mem_B1
#print axioms L22c.mem_B2
#print axioms L22c.mem_B3
#print axioms L22c.wp_iter
#print axioms L22c.byte_window
#print axioms L22c.wp_loop
#print axioms L22c.wpRun
#print axioms L22c.core2RunE_of_kernels
#print axioms L22c.core2RunEC_of_arith
#print axioms L22c.verify4_accept_of_arith
#print axioms L22c.ethVerify_correct_of_arith
#print axioms L22c.core2Lo_keyContig_witness
#print axioms L22c.wpRun_premises
