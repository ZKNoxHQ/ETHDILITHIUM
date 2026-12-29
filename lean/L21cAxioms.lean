/- SPDX-License-Identifier: MIT -/
import L21c.Kernels
import L21c.Code
import L21c.Paths
import L21c.Final
import L21c.Accept
-- Theorems of L21c: ZKNOX_ethdilithium accept path, part 1: the kernel interface KernelSpecs (for L21d), the
-- generated segments from pc 2887 to the RETURN at 507 (five KECCAK256 sites), the final hash stage `final_run`, and
-- the composition `verify4_accept_of_kernels` / `ethVerify_correct_of_kernels` with the open obligations PreSpec and
-- Core2Glue stated in L21c/Accept.lean. Only propext, Classical.choice and Quot.sound are allowed.
#print axioms L21c.k487
#print axioms L21c.r487
#print axioms L21c.k1698
#print axioms L21c.r1698
#print axioms L21c.k2627
#print axioms L21c.r2627
#print axioms L21c.k2635
#print axioms L21c.r2635
#print axioms L21c.k2659
#print axioms L21c.r2659
#print axioms L21c.k2681
#print axioms L21c.r2681
#print axioms L21c.k2691
#print axioms L21c.r2691
#print axioms L21c.k2888
#print axioms L21c.r2888
#print axioms L21c.k2912
#print axioms L21c.r2912
#print axioms L21c.k2918
#print axioms L21c.r2918
#print axioms L21c.k2921
#print axioms L21c.r2921
#print axioms L21c.k2942
#print axioms L21c.r2942
#print axioms L21c.k2945
#print axioms L21c.r2945
#print axioms L21c.k2981
#print axioms L21c.r2981
#print axioms L21c.k2984
#print axioms L21c.r2984
#print axioms L21c.k3004
#print axioms L21c.r3004
#print axioms L21c.k3007
#print axioms L21c.r3007
#print axioms L21c.k3017
#print axioms L21c.r3017
#print axioms L21c.k3020
#print axioms L21c.r3020
#print axioms L21c.k3026
#print axioms L21c.r3026
#print axioms L21c.k3032
#print axioms L21c.r3032
#print axioms L21c.fin0
#print axioms L21c.fin1
#print axioms L21c.fin2
#print axioms L21c.fin3
#print axioms L21c.fin4
#print axioms L21c.fin5
#print axioms L21c.wadd_s
#print axioms L21c.fin0_facts
#print axioms L21c.wsub_s
#print axioms L21c.wand_le
#print axioms L21c.mstore_out
#print axioms L21c.wm_out
#print axioms L21c.alloc_ok
#print axioms L21c.fin0_len
#print axioms L21c.scratch40
#print axioms L21c.fin3_facts
#print axioms L21c.wordBytes_map
#print axioms L21c.be64_0
#print axioms L21c.be64_1
#print axioms L21c.block_eq
#print axioms L21c.keccak_eq
#print axioms L21c.finHash_eq
#print axioms L21c.wbytes_inj
#print axioms L21c.wordBytes_inj
#print axioms L21c.word_agree
#print axioms L21c.read_agree
#print axioms L21c.scr_out
#print axioms L21c.final_run
#print axioms L21c.wordN_digit
#print axioms L21c.ct_word
#print axioms L21c.argB_length
#print axioms L21c.final_of
#print axioms L21c.verify4_accept_of
#print axioms L21c.verify4_accept_of_kernels
#print axioms L21c.ethVerify_correct_of
#print axioms L21c.ethVerify_correct_of_kernels
