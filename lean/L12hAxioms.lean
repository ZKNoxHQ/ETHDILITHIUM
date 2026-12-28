/- SPDX-License-Identifier: MIT -/
-- The theorems of L12h (generic ML-DSA-65 verifier, closing): FwdSpec65 (L12e) and HelperSpec170 / Helper170Ans
-- (L12f) discharged (Discharge), the runtime's generated pieces from pc 2452 to RETURN (Code, Paths), word arithmetic
-- (Words), the matrix kernel's input = MatrixIn65 and one matrix call = evmRow (MxIn, Rows, RowStep), the tail of the
-- accept path (TailLem, Tail), the accepting path, AcceptRest65, VerifierCallV and the front-end from
-- VerifierModel65S and the challenge stage ChalStage65 (Accept).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L12h.Discharge
import L12h.Code
import L12h.Paths
import L12h.Words
import L12h.MxIn
import L12h.Rows
import L12h.RowStep
import L12h.TailLem
import L12h.Tail
import L12h.Accept

#print axioms L12h.fwdOut_bytes
#print axioms L12h.fwdOut65_ntt
#print axioms L12h.fwdSpec65
#print axioms L12h.hcode_of_runsC
#print axioms L12h.cdOfL_mod
#print axioms L12h.helperSpec170_img
#print axioms L12h.helper170Ans_bridge
#print axioms L12h.helper170Ans_of_spec
#print axioms L12h.helper170Ans_world
#print axioms L12h.helper170Ans_img
#print axioms L12h.frame_challenge_img
#print axioms L12h.verifierCallV_img
#print axioms L12h.wire_frontend65_nistI
#print axioms L12h.wire_frontend65_soundI
#print axioms L12h.k784
#print axioms L12h.r784
#print axioms L12h.k2452
#print axioms L12h.r2452
#print axioms L12h.k2456
#print axioms L12h.r2456
#print axioms L12h.k2463
#print axioms L12h.r2463
#print axioms L12h.k2502
#print axioms L12h.r2502
#print axioms L12h.k2547
#print axioms L12h.r2547
#print axioms L12h.k2549
#print axioms L12h.r2549
#print axioms L12h.k2585
#print axioms L12h.r2585
#print axioms L12h.k2588
#print axioms L12h.r2588
#print axioms L12h.k2630
#print axioms L12h.r2630
#print axioms L12h.k2633
#print axioms L12h.r2633
#print axioms L12h.k2672
#print axioms L12h.r2672
#print axioms L12h.k2675
#print axioms L12h.r2675
#print axioms L12h.k2714
#print axioms L12h.r2714
#print axioms L12h.k2717
#print axioms L12h.r2717
#print axioms L12h.k2747
#print axioms L12h.r2747
#print axioms L12h.k2751
#print axioms L12h.r2751
#print axioms L12h.k2758
#print axioms L12h.r2758
#print axioms L12h.k2948
#print axioms L12h.r2948
#print axioms L12h.k2950
#print axioms L12h.r2950
#print axioms L12h.k2953
#print axioms L12h.r2953
#print axioms L12h.k2960
#print axioms L12h.r2960
#print axioms L12h.k2979
#print axioms L12h.r2979
#print axioms L12h.k2992
#print axioms L12h.r2992
#print axioms L12h.k2995
#print axioms L12h.r2995
#print axioms L12h.k3002
#print axioms L12h.r3002
#print axioms L12h.tMx0
#print axioms L12h.tMx1
#print axioms L12h.tMx2
#print axioms L12h.tMx3
#print axioms L12h.tMx4
#print axioms L12h.tMx5
#print axioms L12h.tMu
#print axioms L12h.tFin
#print axioms L12h.tEnd
#print axioms L12h.dme_eq
#print axioms L12h.p256
#print axioms L12h.w32_split
#print axioms L12h.wordN_lt'
#print axioms L12h.wand_dme_word
#print axioms L12h.word_mod192
#print axioms L12h.wordN_mid
#print axioms L12h.field_mid
#print axioms L12h.field_word
#print axioms L12h.cdword_cdOfL
#print axioms L12h.wordN_congr'
#print axioms L12h.getD_lt256
#print axioms L12h.blobCoeff_cd
#print axioms L12h.cdOfL_rm
#print axioms L12h.mxIn_of
#print axioms L12h.mxBits_of
#print axioms L12h.krow_blob
#print axioms L12h.zrow_resp
#print axioms L12h.matrixIn65_congr
#print axioms L12h.rowMem_low
#print axioms L12h.wordAt_low
#print axioms L12h.rowMem_mx
#print axioms L12h.rm_length'
#print axioms L12h.row_call
#print axioms L12h.vi_dig
#print axioms L12h.tr65
#print axioms L12h.vi_tr
#print axioms L12h.getD_map_toNat
#print axioms L12h.toNat_ofNat_mod
#print axioms L12h.flat_len
#print axioms L12h.flat_getD
#print axioms L12h.wordN_byte_loc
#print axioms L12h.word_eq_iff
#print axioms L12h.lor_eq_zero
#print axioms L12h.flag_out
#print axioms L12h.inv0
#print axioms L12h.inv_step
#print axioms L12h.mu_in
#print axioms L12h.fin_in
#print axioms L12h.cmp_out
#print axioms L12h.ite_iff
#print axioms L12h.tail65
#print axioms L12h.wallet_core
#print axioms L12h.memC_D
#print axioms L12h.memD_lo
#print axioms L12h.memD_z
#print axioms L12h.memZ_T
#print axioms L12h.memZ_hint
#print axioms L12h.memT_lo
#print axioms L12h.at2452_of
#print axioms L12h.ctIn_sig
#print axioms L12h.frame_accept
#print axioms L12h.reply_eq
#print axioms L12h.acceptRest65_stage
#print axioms L12h.verifierCallV_stage
#print axioms L12h.wire_frontend65_nistC
#print axioms L12h.wire_frontend65_soundC
