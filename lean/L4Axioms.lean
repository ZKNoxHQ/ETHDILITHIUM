/- SPDX-License-Identifier: MIT -/
-- Theorems of L4: EIP-8024 (DUPN, SWAPN, EXCHANGE) in Evm3 and the forward kernel of DFQ65G3.
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import MLDSA.KS.Deep.Kernel

#print axioms MLDSA.KS.Deep.eip_decode
#print axioms MLDSA.KS.Deep.decodeSingle_range
#print axioms MLDSA.KS.Deep.decodePair_range
#print axioms MLDSA.KS.Deep.eip_exec
#print axioms MLDSA.KS.Deep.st3_dupn
#print axioms MLDSA.KS.Deep.st3_swapn
#print axioms MLDSA.KS.Deep.st3_exchange
#print axioms MLDSA.KS.Deep.st3_8024_bad
#print axioms MLDSA.KS.Deep.segP_run
#print axioms MLDSA.KS.Deep.reach3_segP
#print axioms MLDSA.KS.Deep.getElem?_app
#print axioms MLDSA.KS.Deep.stepP_frame
#print axioms MLDSA.KS.Deep.runP_frame
#print axioms MLDSA.KS.Deep.astepD_sound
#print axioms MLDSA.KS.Deep.arunD_sound
#print axioms MLDSA.KS.Deep.deep_dec_run
#print axioms MLDSA.KS.Deep.deep_dec_code
#print axioms MLDSA.KS.Deep.deepOK_true
#print axioms MLDSA.KS.Deep.deep_body_code
#print axioms MLDSA.KS.Deep.deep_body
#print axioms MLDSA.KS.Deep.deep_body_ret
#print axioms MLDSA.KS.Deep.adapter_code
#print axioms MLDSA.KS.Deep.deep_lift_ret
#print axioms MLDSA.KS.Deep.deep_response
#print axioms MLDSA.KS.Deep.deep_raw
#print axioms MLDSA.KS.Deep.deep_draw
#print axioms MLDSA.KS.Deep.deep_hints
#print axioms MLDSA.KS.Deep.hint3_code
#print axioms MLDSA.KS.Deep.code_g3
#print axioms MLDSA.KS.Deep.dfq65g3_response
#print axioms MLDSA.KS.Deep.dfq65g3_draw
#print axioms MLDSA.KS.Deep.dfq65g3_raw
#print axioms MLDSA.KS.Deep.dfq65g3_hints_noble
#print axioms MLDSA.KS.Evm3.ext_fail
