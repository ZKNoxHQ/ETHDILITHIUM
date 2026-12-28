/- SPDX-License-Identifier: MIT -/
-- 71 theorems of L9 (soundness audit): the bytes and determinism facts of Evm3/Evm4 (MemBytes, Witness), the
-- unsatisfiability of the old field `term` (OldTerm), the vacuity of `dfq65x2_verify_nist_deployed4` and its
-- repaired form `dfq65x2_verify_nist_deployed5` (Kec), the unsatisfiability of L6b's `VerifierCall` (Verifier)
-- and the wire theorems with the satisfiable `VerifierCallB` (WireB), the non-vacuity witnesses of HostEnv,
-- PermEnv, RawCode, HostEnvC, RuntimeRest, KeyHelperRest, HelperRest (Witness) and VerifierCallB (WireB).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L9.MemBytes
import L9.OldTerm
import L9.Kec
import L9.Witness
import L9.Verifier
import L9.WireB

#print axioms L9.runN3_ret
#print axioms L9.reach3_ret_unique
#print axioms L9.writeMem_b
#print axioms L9.readMem_b
#print axioms L9.take_b
#print axioms L9.mstore_b
#print axioms L9.step_b
#print axioms L9.ctl_b
#print axioms L9.ext_b
#print axioms L9.step2_b
#print axioms L9.step3_b
#print axioms L9.runN3_b
#print axioms L9.reach3_ret_bytes
#print axioms L9.run_failed
#print axioms L9.exec_invalid
#print axioms L9.runCode_invalid
#print axioms L9.oldTerm_unsat
#print axioms L9.pigeonhole
#print axioms L9.not_injective_bounded
#print axioms L9.ctorCtx_kecCR_false
#print axioms L9.deployed4_hyps_inconsistent
#print axioms L9.dfq65x2_verify_nist_deployed5
#print axioms L9.crh_of_eq
#print axioms L9.runN4_ret
#print axioms L9.reach4_ret_unique
#print axioms L9.selfAns_spec
#print axioms L9.helperAns_spec
#print axioms L9.envX2_call
#print axioms L9.envH_call
#print axioms L9.callX_term
#print axioms L9.callX_slab
#print axioms L9.kFrame_byte
#print axioms L9.jdOK_true
#print axioms L9.envX2_selfCall
#print axioms L9.dirByte_lt
#print axioms L9.envX2_hostEnv
#print axioms L9.envH_helperCall
#print axioms L9.envX2_permEnv
#print axioms L9.kFrame_raw
#print axioms L9.dfq65x2_env_nonvacuous
#print axioms L9.hostEnvC_nonvacuous
#print axioms L9.runtimeRest_nonvacuous
#print axioms L9.keyHelperRest_nonvacuous
#print axioms L9.helperRest_nonvacuous
#print axioms L9.wbytes_add_pow
#print axioms L9.wbytes_lt
#print axioms L9.map_toNat_ofNat
#print axioms L9.ceil32_add
#print axioms L9.zeros_toNat
#print axioms L9.wB_toNat
#print axioms L9.wB_length
#print axioms L9.pow_ge
#print axioms L9.sig1_length
#print axioms L9.blob2_length
#print axioms L9.verifyInput_collision
#print axioms L9.blobBytes_lt
#print axioms L9.verifierCall_unsat
#print axioms MLDSA.KS.Wire.verify44_modelB
#print axioms MLDSA.KS.Wire.wire_frontend44_nistB
#print axioms MLDSA.KS.Wire.wire_frontend44_soundB
#print axioms MLDSA.KS.Wire.verify65_modelB
#print axioms MLDSA.KS.Wire.wire_frontend65_nistB
#print axioms MLDSA.KS.Wire.wire_frontend65_soundB
#print axioms MLDSA.KS.Wire.verify87_modelB
#print axioms MLDSA.KS.Wire.wire_frontend87_nistB
#print axioms MLDSA.KS.Wire.wire_frontend87_soundB
#print axioms MLDSA.KS.Wire.wbytes_inj_l9
#print axioms MLDSA.KS.Wire.append_inj_len
#print axioms MLDSA.KS.Wire.verifyInput_inj
#print axioms MLDSA.KS.Wire.map_toNat_inj_l9
#print axioms MLDSA.KS.Wire.verifierCallB_nonvacuous
