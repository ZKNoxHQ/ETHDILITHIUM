/- SPDX-License-Identifier: MIT -/
import L19f.Spec
import L19f.Py
import L19f.Keccak
import L19f.Key
import L19f.Contract
import L19f.ContractW
import L19f.Base
import L19f.Image
import L19f.Code
import L19f.Paths
import L19f.Reject
import L19f.Witness
import L19f.Deploy
-- Theorems of L19f: ZKNOX_ethdilithium (ML-DSA-44 with the Keccak PRNG): the spec EthMLDSA.verify on nist-lean's
-- FIPS 204 code and its relation to FIPS204.Verify, the python PRNG, the contract core, the pinned runtime image, its
-- code segments and reject paths, deployment and SSTORE2, non-vacuity witnesses.
-- Each must depend on propext, Classical.choice, Quot.sound at most.
set_option autoImplicit false

#print axioms L19f.EthMLDSA.fips_verdict_iff
#print axioms L19f.EthMLDSA.eth_verdict_iff
#print axioms L19f.EthMLDSA.fips_gen
#print axioms L19f.EthMLDSA.eth_gen
#print axioms L19f.EthMLDSA.same_reject_len
#print axioms L19f.EthMLDSA.same_reject_ctx
#print axioms L19f.EthMLDSA.stream_prefix
#print axioms L19f.EthMLDSA.xof_extends
#print axioms L19f.EthMLDSA.verify_mono
#print axioms L19f.EthMLDSA.verdict_unique
#print axioms L19f.EthMLDSA.wordBytes_length
#print axioms L19f.EthMLDSA.block_length
#print axioms L19f.EthMLDSA.read64
#print axioms L19f.EthMLDSA.read32
#print axioms L19f.EthMLDSA.eth_eq_noble
#print axioms L19f.EthMLDSA.core_matrix_free
#print axioms L19f.EthMLDSA.take_drop_range
#print axioms L19f.EthMLDSA.range_add_map
#print axioms L19f.EthMLDSA.fill_zero
#print axioms L19f.EthMLDSA.fill_spec
#print axioms L19f.EthMLDSA.extract_spec
#print axioms L19f.EthMLDSA.pyRead_spec
#print axioms L19f.EthMLDSA.stream_length
#print axioms L19f.EthMLDSA.stream_getD
#print axioms L19f.EthMLDSA.pyRead_stream
#print axioms L19f.EthMLDSA.py_h
#print axioms L19f.EthMLDSA.contractCore_eq
#print axioms L19f.EthMLDSA.contract_spec
#print axioms L19f.EthMLDSA.coreNoble_mono
#print axioms L19f.EthMLDSA.contract_unbounded
#print axioms L19f.EthMLDSA.W.expandA0
#print axioms L19f.EthMLDSA.W.ball0
#print axioms L19f.EthMLDSA.W.enough0
#print axioms L19f.EthMLDSA.W.key0
#print axioms L19f.EthMLDSA.W.contract_spec_fires
#print axioms L19f.ECode.at
#print axioms L19f.ECode.byte
#print axioms L19f.run_segE
#print axioms L19f.ecode_envOf
#print axioms L19f.ethJD_reach0
#print axioms L19f.ethJD_chunk0
#print axioms L19f.ethJD_reach1
#print axioms L19f.ethJD_chunk1
#print axioms L19f.ethJD_reach2
#print axioms L19f.ethJD_chunk2
#print axioms L19f.ethJD_reach3
#print axioms L19f.ethJD_chunk3
#print axioms L19f.k0
#print axioms L19f.r0
#print axioms L19f.k14
#print axioms L19f.r14
#print axioms L19f.k18
#print axioms L19f.r18
#print axioms L19f.k34
#print axioms L19f.r34
#print axioms L19f.k45
#print axioms L19f.r45
#print axioms L19f.k55
#print axioms L19f.r55
#print axioms L19f.k64
#print axioms L19f.r64
#print axioms L19f.k69
#print axioms L19f.r69
#print axioms L19f.k74
#print axioms L19f.r74
#print axioms L19f.k116
#print axioms L19f.r116
#print axioms L19f.k134
#print axioms L19f.r134
#print axioms L19f.k148
#print axioms L19f.r148
#print axioms L19f.k168
#print axioms L19f.r168
#print axioms L19f.k188
#print axioms L19f.r188
#print axioms L19f.k200
#print axioms L19f.r200
#print axioms L19f.k246
#print axioms L19f.r246
#print axioms L19f.k258
#print axioms L19f.r258
#print axioms L19f.k276
#print axioms L19f.r276
#print axioms L19f.k292
#print axioms L19f.r292
#print axioms L19f.k297
#print axioms L19f.r297
#print axioms L19f.k339
#print axioms L19f.r339
#print axioms L19f.k357
#print axioms L19f.r357
#print axioms L19f.k371
#print axioms L19f.r371
#print axioms L19f.k389
#print axioms L19f.r389
#print axioms L19f.k403
#print axioms L19f.r403
#print axioms L19f.k424
#print axioms L19f.r424
#print axioms L19f.k438
#print axioms L19f.r438
#print axioms L19f.k458
#print axioms L19f.r458
#print axioms L19f.k479
#print axioms L19f.r479
#print axioms L19f.k1287
#print axioms L19f.r1287
#print axioms L19f.k1300
#print axioms L19f.r1300
#print axioms L19f.k1438
#print axioms L19f.r1438
#print axioms L19f.k1552
#print axioms L19f.r1552
#print axioms L19f.k1568
#print axioms L19f.r1568
#print axioms L19f.k1834
#print axioms L19f.r1834
#print axioms L19f.k1928
#print axioms L19f.r1928
#print axioms L19f.k1943
#print axioms L19f.r1943
#print axioms L19f.eShort
#print axioms L19f.eSel
#print axioms L19f.e3Len
#print axioms L19f.e3Pk
#print axioms L19f.e4Len
#print axioms L19f.e4Pk
#print axioms L19f.wadd_m4
#print axioms L19f.hb_head
#print axioms L19f.hb_short
#print axioms L19f.hb_sel
#print axioms L19f.hb_nsel
#print axioms L19f.wsub_ne
#print axioms L19f.wsub_eq
#print axioms L19f.read_word
#print axioms L19f.verify3_badsig
#print axioms L19f.verify3_badpk
#print axioms L19f.verify4_badsig
#print axioms L19f.verify4_badpk
#print axioms L19f.short_reverts
#print axioms L19f.badsel_reverts
#print axioms L19f.verify3_badsig_spec
#print axioms L19f.verify4_badsig_spec
#print axioms L19f.verify3_badsig5
#print axioms L19f.verify3_badpk5
#print axioms L19f.verify4_badsig5
#print axioms L19f.verify4_badpk5
#print axioms L19f.W.abi3a
#print axioms L19f.W.abi3b
#print axioms L19f.W.abi4a
#print axioms L19f.W.abi4b
#print axioms L19f.W.verify3_badsig_fires
#print axioms L19f.W.verify3_badpk_fires
#print axioms L19f.W.verify4_badsig_fires
#print axioms L19f.W.verify4_badpk_fires
#print axioms L19f.ethLen_eq
#print axioms L19f.run_ret
#print axioms L19f.run_rev
#print axioms L19f.out_eq
#print axioms L19f.deploy_returns
#print axioms L19f.deploy_exists
#print axioms L19f.hdr_len
#print axioms L19f.init_lo
#print axioms L19f.init_hi
#print axioms L19f.push4_len
#print axioms L19f.codeBytes_tail
#print axioms L19f.read_write
#print axioms L19f.sstore2_run
#print axioms L19f.sstore2_returns
#print axioms L19f.sstore2_code
