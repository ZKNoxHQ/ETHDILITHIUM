/- SPDX-License-Identifier: MIT -/
-- Theorems of L6d: the wire front end on wire keys with derived polynomials of A: verify (symbolic key length,
-- wire_frontend*_nistD / nistP / soundD), setKey (setKey*_model / _fips), and their lemmas.
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L6d.SetRet
import L6d.SetRun44
import L6d.SetRun65
import L6d.SetRun87
import L6d.Shift
import L6d.VFront44
import L6d.VFront65
import L6d.VFront87
import L6d.VRun44
import L6d.VRun65
import L6d.VRun87
import L6d.Witness
#print axioms L6d.wordAt_wm_out
#print axioms L6d.ceil32_ceil
#print axioms L6d.wsub_add
#print axioms L6d.wbytes_zero_take
#print axioms L6d.setExit_ret
#print axioms L6d.cd_selS
#print axioms L6d.scdN
#print axioms L6d.setEntry
#print axioms L6d.setEnd
#print axioms L6d.set_bytes
#print axioms L6d.setRun44D
#print axioms L6d.setRun44E
#print axioms L6d.sshape44
#print axioms L6d.setKey44_model
#print axioms L6d.setKey44_fips
#print axioms L6d.setRun65D
#print axioms L6d.setRun65E
#print axioms L6d.sshape65
#print axioms L6d.setKey65_model
#print axioms L6d.setKey65_fips
#print axioms L6d.setRun87D
#print axioms L6d.setRun87E
#print axioms L6d.sshape87
#print axioms L6d.setKey87_model
#print axioms L6d.setKey87_fips
#print axioms L6d.cdword_shift
#print axioms L6d.grp_shift
#print axioms L6d.grpsL_shift
#print axioms L6d.polyWords_shift
#print axioms L6d.dWords_shift
#print axioms L6d.polyW_shift
#print axioms L6d.nextP_shift
#print axioms L6d.ptrAt_shift
#print axioms L6d.cdBytes_shift'
#print axioms L6d.range_shift
#print axioms L6d.headerBytes_inj
#print axioms L6d.nextP_le
#print axioms L6d.ptrAt_le
#print axioms L6d.take_getD
#print axioms L6d.shift_bytes
#print axioms L6d.encode_take
#print axioms L6d.encode_length_ge
#print axioms L6d.encode_full
#print axioms L6d.verify44D_run
#print axioms L6d.vshape44
#print axioms L6d.verify44_modelD
#print axioms L6d.wire_frontend44_nistD
#print axioms L6d.wire_frontend44_nistP
#print axioms L6d.wire_frontend44_soundD
#print axioms L6d.verify65D_run
#print axioms L6d.vshape65
#print axioms L6d.verify65_modelD
#print axioms L6d.wire_frontend65_nistD
#print axioms L6d.wire_frontend65_nistP
#print axioms L6d.wire_frontend65_soundD
#print axioms L6d.verify87D_run
#print axioms L6d.vshape87
#print axioms L6d.verify87_modelD
#print axioms L6d.wire_frontend87_nistD
#print axioms L6d.wire_frontend87_nistP
#print axioms L6d.wire_frontend87_soundD
#print axioms L6d.vcdN
#print axioms L6d.vmask44
#print axioms L6d.T44_shift
#print axioms L6d.vrun44D
#print axioms L6d.vmask65
#print axioms L6d.T65_shift
#print axioms L6d.vrun65D
#print axioms L6d.vmask87
#print axioms L6d.T87_shift
#print axioms L6d.vrun87D
#print axioms L6d.getD_app_left
#print axioms L6d.getD_app_right
#print axioms L6d.wbytes_getD_lt
#print axioms L6d.ofNat_lt
#print axioms L6d.setCall_nonvacuous
