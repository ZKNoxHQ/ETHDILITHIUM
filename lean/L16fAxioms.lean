/- SPDX-License-Identifier: MIT -/
-- Theorems of L16f: the w1 row of s_inv of DFS44G3 / DFS44G3C as the row of the Noble model (`row_nobleRow`:
-- the 192 bytes = nobleRow .l44 key (responseN .l44 x) (transformN false c) hr i, from L16e's row theorem through
-- nist-lean's NTT / NTT^-1 and Noble's networks), its non-vacuity; the compact key contract of DFS44G3C (JUMP
-- subroutine zd): symbolic runs along jump paths (`runJ_sound`), the template checks, `slabC_exec` /
-- `slabC_exec_jd` (JUMPDEST analysis from the bytes), the ACVP instance (`acvpC_code`, `acvpC_exec`). Each must
-- depend on propext, Classical.choice, Quot.sound at most.
import L16f.RowWitness
import L16f.SlabCWitness
#print axioms L16f.keyNtt_eq
#print axioms L16f.zPoly_lt
#print axioms L16f.negPoly_lt
#print axioms L16f.nttOf_congr
#print axioms L16f.tN_mod
#print axioms L16f.coeff_eq
#print axioms L16f.toNat_of
#print axioms L16f.tN_get
#print axioms L16f.arith_inv
#print axioms L16f.fin_inv
#print axioms L16f.inv_link
#print axioms L16f.getD_range_toArray
#print axioms L16f.resp_get
#print axioms L16f.chal_get
#print axioms L16f.range4
#print axioms L16f.dot_arith
#print axioms L16f.rowNtt_dot
#print axioms L16f.rowW_noble
#print axioms L16f.row_nobleRow
#print axioms L16f.wN_rows
#print axioms L16f.negPoly_lift
#print axioms L16f.negPoly_chal
#print axioms L16f.fW_le
#print axioms L16f.fW_z
#print axioms L16f.fW_c
#print axioms L16f.row_nobleRow_fires
#print axioms L16f.asmD_cons
#print axioms L16f.asmD_len
#print axioms L16f.codeAt_app
#print axioms L16f.codeAt_atom
#print axioms L16f.isOne_eq
#print axioms L16f.one_code
#print axioms L16f.runJ_sound
#print axioms L16f.preC_ok
#print axioms L16f.endC_ok
#print axioms L16f.layC_all
#print axioms L16f.clsC0_ok
#print axioms L16f.clsC1_ok
#print axioms L16f.clsC2_ok
#print axioms L16f.clsC3_ok
#print axioms L16f.clsC4_ok
#print axioms L16f.clsC5_ok
#print axioms L16f.clsC6_ok
#print axioms L16f.clsC7_ok
#print axioms L16f.clsC_ok
#print axioms L16f.layC_ok
#print axioms L16f.clsC_spec
#print axioms L16f.read_clsC
#print axioms L16f.read_afterC
#print axioms L16f.stoV_nil
#print axioms L16f.reach_cls
#print axioms L16f.reach_pre
#print axioms L16f.one_ret
#print axioms L16f.reach_end
#print axioms L16f.readMem_words
#print axioms L16f.slabC_exec
#print axioms L16f.walk_step
#print axioms L16f.walk2
#print axioms L16f.walk_instr
#print axioms L16f.walk_list
#print axioms L16f.lenT_append
#print axioms L16f.lenT_flatten
#print axioms L16f.wOK_inst
#print axioms L16f.jd_atom
#print axioms L16f.jdC_ok
#print axioms L16f.slabC_jd
#print axioms L16f.slabC_exec_jd
#print axioms L16f.acvp_ch0
#print axioms L16f.acvp_ch1
#print axioms L16f.acvp_ch2
#print axioms L16f.acvp_ch3
#print axioms L16f.acvp_ch4
#print axioms L16f.acvp_ch5
#print axioms L16f.acvp_ch6
#print axioms L16f.acvp_ch7
#print axioms L16f.flat_split
#print axioms L16f.atoms_len
#print axioms L16f.flat_end
#print axioms L16f.acvpC_code
#print axioms L16f.acvpC_len
#print axioms L16f.acvpC_root
#print axioms L16f.acvpC_exec_hj
#print axioms L16f.acvpC_exec
#print axioms L16f.codeW_at
#print axioms L16f.jdW
#print axioms L16f.slabCJD_witness
#print axioms L16f.acvpC_exec_fires
