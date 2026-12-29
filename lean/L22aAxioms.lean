/- SPDX-License-Identifier: MIT -/
-- The theorems of L22a (ZKNOX_ethdilithium, first half of L21c's PreSpec: the split PreDecode/PreSample and
-- PreSpecK, the front end pc 0 -> 4425 from the bytecode, the decoding branches, preDecode_of).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L22a.Split
import L22a.Compose
import L22a.Witness

#print axioms L22a.preSpecK_of_sample
#print axioms L22a.verify4_accept_ofK
#print axioms L22a.ethVerify_correct_ofK
#print axioms L22a.ethVerify_correct_ofK_kernels
#print axioms L22a.DecIn.frame
#print axioms L22a.core2In_of_sampleIn
#print axioms L22a.keyIn_dTab
#print axioms L22a.front_run
#print axioms L22a.ret_false
#print axioms L22a.dec_reject
#print axioms L22a.dec_accept
#print axioms L22a.preDecode_of
#print axioms L22a.keyLt_empty
