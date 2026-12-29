/- SPDX-License-Identifier: MIT -/
-- The theorems of L21b: the 800-byte transcript path of the context entry of the generic ML-DSA-44 verifier
-- ZKNOX_dilithium (`L20d.Mu800`, discharged for all immutables by `mu800_44`: SRun, SBlock, Mu800) and the context
-- entry closed for ML-DSA-44 (Final: ctxAccept44, verifierCtx44, verifierCtx44_closed, verifierCtx44_fips).
import L21b.SRun
import L21b.SBlock
import L21b.Mu800
import L21b.Final

#print axioms L21b.rev_f
#print axioms L21b.rev_g
#print axioms L21b.xor_step0
#print axioms L21b.xor_step32
#print axioms L21b.xor_step64
#print axioms L21b.xor_step96
#print axioms L21b.xor_chain
#print axioms L21b.block_full
#print axioms L21b.blocks_run
#print axioms L21b.block_pad
#print axioms L21b.block_last
#print axioms L21b.absorbM_last
#print axioms L21b.e_wadd_tr
#print axioms L21b.e_wadd_cd
#print axioms L21b.e_wadd_160
#print axioms L21b.mu800_44
#print axioms L21b.ctxAccept44
#print axioms L21b.verifierCtx44
#print axioms L21b.verifierCtx44_closed
#print axioms L21b.verifierCtx44_fips
#print axioms L21b.verifierCtx44_fips_closed
