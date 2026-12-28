/- SPDX-License-Identifier: MIT -/
-- 50 theorems of L12d (generic ML-DSA-65 verifier, continued): the matrix kernel's phase tail by abstract
-- execution (TailBits65, TailCheck65*, TailSpec65) and the whole matrix kernel against nist-lean evmRow (MatrixRow65);
-- the forward kernel's image (FwdImage65) and its hint decoder, response decoder and challenge lift = KS's
-- (FwdHint65, FwdDec65, FwdRaw65); non-vacuity (Witness).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L12d.TailBits65
import L12d.TailCheck65A
import L12d.TailCheck65B
import L12d.TailCheck65P
import L12d.TailSpec65
import L12d.MatrixRow65
import L12d.FwdImage65
import L12d.FwdHint65
import L12d.FwdDec65
import L12d.FwdRaw65
import L12d.Witness

#print axioms L12d.bytesOKP_0
#print axioms L12d.bytesOKP_1
#print axioms L12d.bytesOKP_2
#print axioms L12d.bytesOKP_3
#print axioms L12d.bytesOKP_4
#print axioms L12d.bytesOKP_5
#print axioms L12d.bytesOKP_6
#print axioms L12d.bytesOKP_7
#print axioms L12d.preP_eq
#print axioms L12d.preOKP_true
#print axioms L12d.wordAt_mstore_same
#print axioms L12d.wordAt_mstore_other
#print axioms L12d.colWord_lt
#print axioms L12d.memP_get
#print axioms L12d.memP_lt
#print axioms L12d.stack0P_ag
#print axioms L12d.mem0P_ag
#print axioms L12d.postInitP_eq
#print axioms L12d.mem0P_vars
#print axioms L12d.chunkOKP
#print axioms L12d.chunkP_facts
#print axioms L12d.outP_bytes
#print axioms L12d.mphase_spec
#print axioms L12d.groupsMem_lt
#print axioms L12d.matrix65_returns
#print axioms L12d.matrix65_noble
#print axioms L12d.rawX_bound
#print axioms L12d.matrix65_row
#print axioms L12d.fwd65JD_valid
#print axioms L12d.fwd65Code_getD
#print axioms L12d.fwdSlice_get
#print axioms L12d.FwdCode65.at
#print axioms L12d.FwdCode65.byte
#print axioms L12d.hint_slice
#print axioms L12d.hint_dests
#print axioms L12d.disp_bytes
#print axioms L12d.hintCode_of
#print axioms L12d.fwd65_hints
#print axioms L12d.fwd65_hints_noble
#print axioms L12d.dec_bytes
#print axioms L12d.fwd65_dec
#print axioms L12d.raw65_plain
#print axioms L12d.raw65_run
#print axioms L12d.rawMem65_word
#print axioms L12d.raw_bytes
#print axioms L12d.fwd65_raw
#print axioms L12d.fwdCode65_nonvacuous
#print axioms L12d.fwd65_hints_fires
#print axioms L12d.fwd65_dec_fires
#print axioms L12d.matrix65_returns_fires
