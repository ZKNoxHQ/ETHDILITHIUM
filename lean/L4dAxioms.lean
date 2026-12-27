/- SPDX-License-Identifier: MIT
   L4d: axiom gate. Every theorem must depend on a subset of [propext, Classical.choice, Quot.sound]. -/
import L4d.TermG
import L4d.G2Code
import L4d.G3Code
import L4d.ShakeG
import L4d.TermWitness

set_option autoImplicit false

#print axioms MLDSA.KS.L4d.routeA_run
#print axioms MLDSA.KS.L4d.routeB_run
#print axioms MLDSA.KS.L4d.routeC_run
#print axioms MLDSA.KS.L4d.term_dispatch
#print axioms MLDSA.KS.L4d.termProg_split
#print axioms MLDSA.KS.L4d.termBody_run
#print axioms MLDSA.KS.L4d.evm1All_true
#print axioms MLDSA.KS.L4d.termBody_ok
#print axioms MLDSA.KS.L4d.termImage_split
#print axioms MLDSA.KS.L4d.termBody_len
#print axioms MLDSA.KS.L4d.term_body
#print axioms MLDSA.KS.L4d.term_route
#print axioms MLDSA.KS.L4d.term_of_route
#print axioms MLDSA.KS.L4d.term_of_selfG
#print axioms MLDSA.KS.L4d.term_of_selfG3
#print axioms MLDSA.KS.L4d.HostEnvGT.toHostEnvG
#print axioms MLDSA.KS.L4d.dfq65g2_verify_iff_code
#print axioms MLDSA.KS.L4d.dfq65g2_verify_iff_anthropic_code
#print axioms MLDSA.KS.L4d.dfq65g2_verify_ctx_iff_code
#print axioms MLDSA.KS.L4d.dfq65g2_verify_ctx_iff_anthropic_code
#print axioms MLDSA.KS.L4d.HostEnvG3T.toHostEnvG3
#print axioms MLDSA.KS.L4d.dfq65g3_verify_iff_code
#print axioms MLDSA.KS.L4d.dfq65g3_verify_iff_anthropic_code
#print axioms MLDSA.KS.L4d.dfq65g3_verify_ctx_iff_code
#print axioms MLDSA.KS.L4d.dfq65g3_verify_ctx_iff_anthropic_code
#print axioms MLDSA.KS.L4d.selector_mark
#print axioms MLDSA.KS.L4d.shake_dispatch
#print axioms MLDSA.KS.L4d.shake_of_route
#print axioms MLDSA.KS.L4d.codeOfL_head
#print axioms MLDSA.KS.L4d.codeOfL_tail
#print axioms MLDSA.KS.L4d.layoutL_at
#print axioms MLDSA.KS.L4d.termImage_len
#print axioms MLDSA.KS.L4d.codeW_one
#print axioms MLDSA.KS.L4d.codeW_at
#print axioms MLDSA.KS.L4d.frameW_code
#print axioms MLDSA.KS.L4d.disp_of_codeW
#print axioms MLDSA.KS.L4d.route_of_codeW
#print axioms MLDSA.KS.L4d.frameW_disp
#print axioms MLDSA.KS.L4d.frameW_route
#print axioms MLDSA.KS.L4d.envW_ret4
#print axioms MLDSA.KS.L4d.envW_selfCall4
#print axioms MLDSA.KS.L4d.term_of_route_nonvacuous
#print axioms MLDSA.KS.L4d.termW_call
#print axioms MLDSA.KS.L4d.frameW_shakeRoute
#print axioms MLDSA.KS.L4d.frameW_shakeImg
#print axioms MLDSA.KS.L4d.shake_of_route_nonvacuous
#print axioms MLDSA.KS.L4d.route_bytes
