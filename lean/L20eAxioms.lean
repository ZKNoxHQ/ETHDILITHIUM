/- SPDX-License-Identifier: MIT -/
-- The theorems of L20e (the accept path of the context entry verify(bytes pk, bytes m, bytes signature, bytes ctx)
-- of the generic ML-DSA-87 verifier ZKNOX_dilithium87 with a symbolic free pointer): the refill routine at a
-- symbolic slot (QR*, QFp), the challenge stage (QStage, QPre, QChal, QChalF), the matrix rows and the tail (QRow,
-- QTail, QFin), the frame (QMem, QFrame, QAccept), the 800-byte sponge path (SRun, SMem, SBlock, S800, A800) and the
-- final statements (Final).
import L20e.A800
import L20e.Aff
import L20e.Code
import L20e.CodeS
import L20e.Final
import L20e.PathsQ
import L20e.PathsS
import L20e.PathsT
import L20e.QAccept
import L20e.QChal
import L20e.QChalF
import L20e.QFin
import L20e.QFp
import L20e.QFrame
import L20e.QMem
import L20e.QPre
import L20e.QRAbsorb
import L20e.QRDraw
import L20e.QRMem
import L20e.QRRun
import L20e.QRow
import L20e.QStage
import L20e.QTail
import L20e.S800
import L20e.SBlock
import L20e.SMem
import L20e.SRun
#print axioms L20e.J.rf_absorb
#print axioms L20e.J.rf_run
#print axioms L20e.J.rf_absorbF
#print axioms L20e.J.rf_runF
#print axioms L20e.stage1P
#print axioms L20e.stagePreP
#print axioms L20e.chalP
#print axioms L20e.chalPF
#print axioms L20e.rowCallP
#print axioms L20e.invP_step
#print axioms L20e.muInP
#print axioms L20e.finInP
#print axioms L20e.cmpP
#print axioms L20e.rowsG
#print axioms L20e.rowsK
#print axioms L20e.finRun
#print axioms L20e.tailP
#print axioms L20e.memC4_chal
#print axioms L20e.at3493_ofP
#print axioms L20e.memT4_tx
#print axioms L20e.frameP
#print axioms L20e.frame_acceptP
#print axioms L20e.fips_core87
#print axioms L20e.ctx_call87
#print axioms L20e.S.xor_chain
#print axioms L20e.S.xorblock_mem8
#print axioms L20e.S.pad_mem8
#print axioms L20e.S.block_full8
#print axioms L20e.S.blocks_run8
#print axioms L20e.S.block_last8
#print axioms L20e.tail800
#print axioms L20e.memT4_byte
#print axioms L20e.frame_accept800
#print axioms L20e.ctx_call800
#print axioms L20e.ctxAccept87
#print axioms L20e.verifierCtx87
#print axioms L20e.verifierCtx87_closed
