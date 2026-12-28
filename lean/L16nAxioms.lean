/- SPDX-License-Identifier: MIT -/
-- Theorems of L16n: DFS44G3 / DFS44G3C in L15's world model (Evm5 frames of the world, deployment, self-call
-- models, KeyEnv and hcdz derived from the world; world headlines, sides, closed ACVP world witness). Each must
-- depend on propext, Classical.choice, Quot.sound at most.
import L16n.Frames
import L16n.Key
import L16n.World44
import L16n.Witness
set_option autoImplicit false

#print axioms L16n.callI_of_reach5
#print axioms L16n.callI_reach5
#print axioms L16n.xsW_frame
#print axioms L16n.callModel_topI
#print axioms L16n.callModelG_topI
#print axioms L16n.callModelM_topI
#print axioms L16n.callModelH_topI
#print axioms L16n.callModelR_topI
#print axioms L16n.callI_self
#print axioms L16n.world5_iff
#print axioms L16n.ends5_of_wret
#print axioms L16n.wret_of_ends5
#print axioms L16n.world5_unique
#print axioms L16n.wret_cdsize
#print axioms L16n.TOP_pos
#print axioms L16n.worldS
#print axioms L16n.worldC
#print axioms L16n.inlineCode_length
#print axioms L16n.compactCode_length
#print axioms L16n.keyCodeOK_inline
#print axioms L16n.keyCodeOK_compact
#print axioms L16n.keyCodeOK_acvp
#print axioms L16n.keyCodeOK_acvpC
#print axioms L16n.codesOf_bytes
#print axioms L16n.keyEnv_world
#print axioms L16n.abiI
#print axioms L16n.dfs44g3_correct_world
#print axioms L16n.dfs44g3c_correct_world
#print axioms L16n.sides_world
#print axioms L16n.dfs44g3_world_sides
#print axioms L16n.dfs44g3c_world_sides
#print axioms L16n.keyRegW_inline
#print axioms L16n.keyRegW_compact
#print axioms L16n.W.init_zero
#print axioms L16n.W.witW
#print axioms L16n.W.bytes_acvp
#print axioms L16n.W.bytes_acvpC
#print axioms L16n.W.trC
#print axioms L16n.W.abiW
#print axioms L16n.W.dfs44g3_world_nonvacuous_closed
#print axioms L16n.W.dfs44g3c_world_nonvacuous_closed
#print axioms L16n.W.dfs44g3_world_fires
#print axioms L16n.W.dfs44g3c_world_fires
#print axioms L16n.W.keyRegW_nonvacuous
