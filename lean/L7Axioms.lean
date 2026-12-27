/- SPDX-License-Identifier: MIT -/
-- Theorems of L7: ZKNOX's FIPS 204 transcription (MLDSA/Fips204.lean) against Anthropic's
-- (vendor/standards/Standards/Fips204.lean). Each must depend on propext, Classical.choice, Quot.sound at most.
import L7.Verify

#print axioms L7.Shake.keccakP_eq
#print axioms L7.Shake.shake128_eq
#print axioms L7.Shake.shake256_eq
#print axioms L7.BytesToBits_eq'
#print axioms L7.H_bits_eq
#print axioms L7.H_eq
#print axioms L7.G_eq
#print axioms L7.rejNTTPoly_fwd
#print axioms L7.rejNTTPoly_bwd
#print axioms L7.expandA_fwd
#print axioms L7.expandA_bwd
#print axioms L7.sampleInBall_fwd
#print axioms L7.sampleInBall_bwd
#print axioms L7.ntt_eq
#print axioms L7.nttInv_eq
#print axioms L7.modpm_eq
#print axioms L7.decompose_eq
#print axioms L7.useHint_eq
#print axioms L7.HU.aunpack_eq_some
#print axioms L7.HU.zunpack
#print axioms L7.HU.hintBitUnpack_eq
#print axioms L7.simpleBitUnpack_eq
#print axioms L7.bitUnpack_eq
#print axioms L7.pkDecode_eq
#print axioms L7.sigDecode_c
#print axioms L7.sigDecode_z
#print axioms L7.sigDecode_h
#print axioms L7.integerToBits_eq
#print axioms L7.simpleBitPack_eq
#print axioms L7.w1Encode_eq
#print axioms L7.rel_add
#print axioms L7.rel_mul
#print axioms L7.rel_sub
#print axioms L7.rel_matrixVector
#print axioms L7.mu_eq
#print axioms L7.normBelow_eq
#print axioms L7.final_eq
#print axioms L7.internal_fwd
#print axioms L7.formatted_eq
#print axioms L7.verify_fwd
#print axioms L7.verify_some
#print axioms L7.verify_bwd
#print axioms L7.verdict_iff
#print axioms L7.ctx_long
#print axioms Standards.Fips204.HintBitUnpack_eq_some
