/- SPDX-License-Identifier: MIT -/
-- Theorems of L5g: the forward kernel of DFQ87X2 (ML-DSA-87) beyond the tail: runtime image, dispatch,
-- raw path, response decoder, draw-record path, Noble links and witnesses (L5g/*).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L5g.Dec87Data
import L5g.Draw87
import L5g.Draw87Code
import L5g.Draw87Data
import L5g.Draw87Defs
import L5g.Fwd87Data
import L5g.Link87
import L5g.Raw87
import L5g.Resp87
import L5g.Run87
import L5g.Spec87
import L5g.Window87
import L5g.Witness87

#print axioms MLDSA.KS.L5g.mv2_high
#print axioms MLDSA.KS.L5g.step87
#print axioms MLDSA.KS.L5g.chain87
#print axioms MLDSA.KS.L5g.foldE87_add
#print axioms MLDSA.KS.L5g.foldE87_lt
#print axioms MLDSA.KS.L5g.foldE87_one
#print axioms MLDSA.KS.L5g.fold60
#print axioms MLDSA.KS.L5g.bits_eq
#print axioms MLDSA.KS.L5g.shl3_byte
#print axioms MLDSA.KS.L5g.shl3_low
#print axioms MLDSA.KS.L5g.scr_head87
#print axioms MLDSA.KS.L5g.window31
#print axioms MLDSA.KS.L5g.xw31
#print axioms MLDSA.KS.L5g.xwA
#print axioms MLDSA.KS.L5g.xwB
#print axioms MLDSA.KS.L5g.inv_head87
#print axioms MLDSA.KS.L5g.head87_run
#print axioms MLDSA.KS.L5g.mid87_run
#print axioms MLDSA.KS.L5g.condA87
#print axioms MLDSA.KS.L5g.condB87
#print axioms MLDSA.KS.L5g.lane252_87
#print axioms MLDSA.KS.L5g.cdword_lt
#print axioms MLDSA.KS.L5g.seg_split87
#print axioms MLDSA.KS.L5g.seg_split87A
#print axioms MLDSA.KS.L5g.draw87_run
#print axioms MLDSA.KS.L5g.drawC87_lt
#print axioms MLDSA.KS.L5g.draw87_words
#print axioms MLDSA.KS.L5g.fwd87_draw
#print axioms MLDSA.KS.L5g.dfq87x2_draw
#print axioms MLDSA.KS.L5g.fold87_pack
#print axioms MLDSA.KS.L5g.draw87_noble
#print axioms MLDSA.KS.L5g.draw87_bytes
#print axioms MLDSA.KS.L5g.draw87_plain
#print axioms MLDSA.KS.L5g.draw87_len
#print axioms MLDSA.KS.L5g.it87_0
#print axioms MLDSA.KS.L5g.it87_1
#print axioms MLDSA.KS.L5g.it87_2
#print axioms MLDSA.KS.L5g.it87_3
#print axioms MLDSA.KS.L5g.it87_4
#print axioms MLDSA.KS.L5g.it87_5
#print axioms MLDSA.KS.L5g.it87_6
#print axioms MLDSA.KS.L5g.it87_7
#print axioms MLDSA.KS.L5g.it87_8
#print axioms MLDSA.KS.L5g.it87_9
#print axioms MLDSA.KS.L5g.it87_10
#print axioms MLDSA.KS.L5g.it87_11
#print axioms MLDSA.KS.L5g.it87_12
#print axioms MLDSA.KS.L5g.it87_13
#print axioms MLDSA.KS.L5g.it87_14
#print axioms MLDSA.KS.L5g.it87_15
#print axioms MLDSA.KS.L5g.it87_16
#print axioms MLDSA.KS.L5g.it87_17
#print axioms MLDSA.KS.L5g.it87_18
#print axioms MLDSA.KS.L5g.it87_19
#print axioms MLDSA.KS.L5g.it87_20
#print axioms MLDSA.KS.L5g.it87_21
#print axioms MLDSA.KS.L5g.it87_22
#print axioms MLDSA.KS.L5g.it87_23
#print axioms MLDSA.KS.L5g.it87_24
#print axioms MLDSA.KS.L5g.it87_25
#print axioms MLDSA.KS.L5g.it87_26
#print axioms MLDSA.KS.L5g.it87_27
#print axioms MLDSA.KS.L5g.it87_28
#print axioms MLDSA.KS.L5g.it87_29
#print axioms MLDSA.KS.L5g.it87_30
#print axioms MLDSA.KS.L5g.it87_31
#print axioms MLDSA.KS.L5g.it87_32
#print axioms MLDSA.KS.L5g.it87_33
#print axioms MLDSA.KS.L5g.it87_34
#print axioms MLDSA.KS.L5g.it87_35
#print axioms MLDSA.KS.L5g.it87_36
#print axioms MLDSA.KS.L5g.it87_37
#print axioms MLDSA.KS.L5g.it87_38
#print axioms MLDSA.KS.L5g.it87_39
#print axioms MLDSA.KS.L5g.it87_40
#print axioms MLDSA.KS.L5g.it87_41
#print axioms MLDSA.KS.L5g.it87_42
#print axioms MLDSA.KS.L5g.it87_43
#print axioms MLDSA.KS.L5g.it87_44
#print axioms MLDSA.KS.L5g.it87_45
#print axioms MLDSA.KS.L5g.it87_46
#print axioms MLDSA.KS.L5g.it87_47
#print axioms MLDSA.KS.L5g.it87_48
#print axioms MLDSA.KS.L5g.it87_49
#print axioms MLDSA.KS.L5g.it87_50
#print axioms MLDSA.KS.L5g.it87_51
#print axioms MLDSA.KS.L5g.it87_52
#print axioms MLDSA.KS.L5g.it87_53
#print axioms MLDSA.KS.L5g.it87_54
#print axioms MLDSA.KS.L5g.it87_55
#print axioms MLDSA.KS.L5g.it87_56
#print axioms MLDSA.KS.L5g.it87_57
#print axioms MLDSA.KS.L5g.it87_58
#print axioms MLDSA.KS.L5g.it87_59
#print axioms MLDSA.KS.L5g.semA87
#print axioms MLDSA.KS.L5g.semB87
#print axioms MLDSA.KS.L5g.zcoef87_noble
#print axioms MLDSA.KS.L5g.zrange87_noble
#print axioms MLDSA.KS.L5g.kern87A_ok
#print axioms MLDSA.KS.L5g.kern87B_ok
#print axioms MLDSA.KS.L5g.kA87_byte
#print axioms MLDSA.KS.L5g.kA87_slice
#print axioms MLDSA.KS.L5g.kB87_byte
#print axioms MLDSA.KS.L5g.kB87_slice
#print axioms MLDSA.KS.L5g.fwd87_lift_ret
#print axioms MLDSA.KS.L5g.entry87_run
#print axioms MLDSA.KS.L5g.raw87_run
#print axioms MLDSA.KS.L5g.fwd87_raw
#print axioms MLDSA.KS.L5g.dispX87_len
#print axioms MLDSA.KS.L5g.head87_eq
#print axioms MLDSA.KS.L5g.sel87_ok
#print axioms MLDSA.KS.L5g.x87_dispatch
#print axioms MLDSA.KS.L5g.dfq87x2_raw
#print axioms MLDSA.KS.L5g.fwd87_response_at
#print axioms MLDSA.KS.L5g.codeAt_dropTake87
#print axioms MLDSA.KS.L5g.dec87_slice
#print axioms MLDSA.KS.L5g.kern87_resp
#print axioms MLDSA.KS.L5g.fwd87_response
#print axioms MLDSA.KS.L5g.dfq87x2_response
#print axioms MLDSA.KS.L5g.consts87_run
#print axioms MLDSA.KS.L5g.blk87_21
#print axioms MLDSA.KS.L5g.dec87_run
#print axioms MLDSA.KS.L5g.dec87_code
#print axioms MLDSA.KS.L5g.chk_flags87
#print axioms MLDSA.KS.L5g.consts_std87
#print axioms MLDSA.KS.L5g.consts_last87
#print axioms MLDSA.KS.L5g.blk_flags87
#print axioms MLDSA.KS.L5g.last_flags87
#print axioms MLDSA.KS.L5g.accF87_zero
#print axioms MLDSA.KS.L5g.wins_range87
#print axioms MLDSA.KS.L5g.winsL_range87
#print axioms MLDSA.KS.L5g.flag_zero87
#print axioms MLDSA.KS.L5g.W87.Y1_lt
#print axioms MLDSA.KS.L5g.W87.Y1_cons
#print axioms MLDSA.KS.L5g.W87.Y2_low
#print axioms MLDSA.KS.L5g.W87.and3_zero
#print axioms MLDSA.KS.L5g.W87.lo_lt
#print axioms MLDSA.KS.L5g.W87.lo_lt'
#print axioms MLDSA.KS.L5g.W87.in_lt
#print axioms MLDSA.KS.L5g.W87.in_le
#print axioms MLDSA.KS.L5g.W87.in_sum
#print axioms MLDSA.KS.L5g.W87.hi_gt
#print axioms MLDSA.KS.L5g.W87.hi_lt
#print axioms MLDSA.KS.L5g.W87.lo_gt
#print axioms MLDSA.KS.L5g.W87.lo2_lt
#print axioms MLDSA.KS.L5g.W87.b19_hi
#print axioms MLDSA.KS.L5g.W87.b19_hi2
#print axioms MLDSA.KS.L5g.W87.b19_lo
#print axioms MLDSA.KS.L5g.W87.b19_lo2
#print axioms MLDSA.KS.L5g.W87.window_flags
#print axioms MLDSA.KS.L5g.disp87_kern87_nonvacuous
#print axioms MLDSA.KS.L5g.sel_cdRaw
#print axioms MLDSA.KS.L5g.cdRaw_words
#print axioms MLDSA.KS.L5g.raw87_world_nonvacuous
#print axioms MLDSA.KS.L5g.cdIn87_range
#print axioms MLDSA.KS.L5g.cdOut87_range
#print axioms MLDSA.KS.L5g.sel_cdIn87
#print axioms MLDSA.KS.L5g.sel_cdOut87
#print axioms MLDSA.KS.L5g.resp87_world_nonvacuous
#print axioms MLDSA.KS.L5g.resp87_branches
#print axioms MLDSA.KS.L5g.polyOf87_nonvacuous
#print axioms MLDSA.KS.L5g.cdD87_idx
#print axioms MLDSA.KS.L5g.cdD87_sgn
#print axioms MLDSA.KS.L5g.cdD87_rec
#print axioms MLDSA.KS.L5g.sel_cdD87
#print axioms MLDSA.KS.L5g.draw87_world_nonvacuous
