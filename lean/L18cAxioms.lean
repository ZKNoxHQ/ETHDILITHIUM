/- SPDX-License-Identifier: MIT -/
-- Theorems of L18c: DFQ87G3 / DFQ87G2 deployment (symbolic constructor runs, runtime JUMPDEST chains), Env87G
-- derived from the deployment, the 87 key registration (G slab layout), headlines generic in the verify theorem
-- (direct, ctx, L15 world forms) and closed ACVP ML-DSA-87 witnesses. Each must depend on propext,
-- Classical.choice, Quot.sound at most.
import L18c.Ctor3
import L18c.Ctor2
import L18c.CtorRun3
import L18c.CtorRun2
import L18c.Jd3
import L18c.Jd2
import L18c.Deploy
import L18c.Key
import L18c.Env
import L18c.Headline
import L18c.World
import L18c.Witness
set_option autoImplicit false

#print axioms L18c.G3.readMem_word
#print axioms L18c.G3.ofBE_byte
#print axioms L18c.G3.readMem_m5_80
#print axioms L18c.G3.readMem_m7_a0
#print axioms L18c.G3.readMem_m8_c0
#print axioms L18c.G3.v1_byte
#print axioms L18c.G3.v2_byte
#print axioms L18c.G3.v3_byte
#print axioms L18c.G3.out_eq
#print axioms L18c.G2.readMem_word
#print axioms L18c.G2.ofBE_byte
#print axioms L18c.G2.readMem_m5_80
#print axioms L18c.G2.readMem_m7_a0
#print axioms L18c.G2.readMem_m8_c0
#print axioms L18c.G2.v1_byte
#print axioms L18c.G2.v2_byte
#print axioms L18c.G2.v3_byte
#print axioms L18c.G2.out_eq
#print axioms L18c.G3.run_ret
#print axioms L18c.G3.run_rev
#print axioms L18c.G2.run_ret
#print axioms L18c.G2.run_rev
#print axioms L18c.G3.chain0
#print axioms L18c.G3.chain1
#print axioms L18c.G3.chain2
#print axioms L18c.G3.chain3
#print axioms L18c.G3.chain4
#print axioms L18c.G3.chain5
#print axioms L18c.G3.jds_eq
#print axioms L18c.G3.chain_all
#print axioms L18c.G2.chain0
#print axioms L18c.G2.chain1
#print axioms L18c.G2.chain2
#print axioms L18c.G2.chain3
#print axioms L18c.G2.chain4
#print axioms L18c.G2.chain5
#print axioms L18c.G2.jds_eq
#print axioms L18c.G2.chain_all
#print axioms L18c.G3.deploy_returns_of
#print axioms L18c.G3.deploy_exists_of
#print axioms L18c.G3.isJD_init
#print axioms L18c.G2.deploy_returns_of
#print axioms L18c.G2.deploy_exists_of
#print axioms L18c.G2.isJD_init
#print axioms L18c.deploy3_returns
#print axioms L18c.deploy3_exists
#print axioms L18c.deploy2_returns
#print axioms L18c.deploy2_exists
#print axioms L18c.firstG_nqG
#print axioms L18c.slabImage87_len
#print axioms L18c.slabZero22_length
#print axioms L18c.slabZero21_length
#print axioms L18c.slabCodeG0_length
#print axioms L18c.slabCodeG1_length
#print axioms L18c.stG_ok
#print axioms L18c.slabG_exec
#print axioms L18c.slabG_call
#print axioms L18c.keyG_size
#print axioms L18c.keyG_codeBytes
#print axioms L18c.keyG_dir
#print axioms L18c.keyG_dirAddr
#print axioms L18c.keyG_dirTr
#print axioms L18c.deployed_env87g3
#print axioms L18c.deployed_env87g2
#print axioms L18c.Env87G.code
#print axioms L18c.Env87G.jdOK
#print axioms L18c.Env87G.selfLt256
#print axioms L18c.Env87G.seg
#print axioms L18c.Env87G.push
#print axioms L18c.Env87G.jd
#print axioms L18c.Env87G.selfFrame
#print axioms L18c.Env87G.selfCode
#print axioms L18c.Env87G.selfJd
#print axioms L18c.Env87G.selfSeg
#print axioms L18c.Env87G.selfRet3
#print axioms L18c.Env87G.selfRet4
#print axioms L18c.Env87G.slabCall
#print axioms L18c.Env87G.root
#print axioms L18c.Env87G.rootSize
#print axioms L18c.Env87G.codeBytes
#print axioms L18c.Env87G.dirAddr
#print axioms L18c.Env87G.dirTr
#print axioms L18c.env3_jd
#print axioms L18c.env2_jd
#print axioms L18c.env3_selfJd
#print axioms L18c.env2_selfJd
#print axioms L18c.VerifyIff87G.mono
#print axioms L18c.correct_of_env
#print axioms L18c.correct_ctx_of_env
#print axioms L18c.dfq87g3_correct_of
#print axioms L18c.dfq87g3_correct_ctx_of
#print axioms L18c.dfq87g2_correct_of
#print axioms L18c.dfq87g2_correct_ctx_of
#print axioms L18c.keyReg_frame
#print axioms L18c.TOP3_pos
#print axioms L18c.TOP2_pos
#print axioms L18c.world3
#print axioms L18c.world2
#print axioms L18c.env_world
#print axioms L18c.correct_world_gen
#print axioms L18c.correct_ctx_world_gen
#print axioms L18c.dfq87g3_correct_world_of
#print axioms L18c.dfq87g3_correct_ctx_world_of
#print axioms L18c.dfq87g2_correct_world_of
#print axioms L18c.dfq87g2_correct_ctx_world_of
#print axioms L18c.W.keyRegW87
#print axioms L18c.W.witW87
#print axioms L18c.W.init3_zero
#print axioms L18c.W.init2_zero
#print axioms L18c.W.tr87_length
#print axioms L18c.W.abiA
#print axioms L18c.W.abiB
#print axioms L18c.W.sig0_length
#print axioms L18c.W.hypsW87
#print axioms L18c.W.dfq87g3_world_nonvacuous
#print axioms L18c.W.dfq87g2_world_nonvacuous
#print axioms L18c.W.dfq87g3_world_nonvacuous_closed
#print axioms L18c.W.dfq87g2_world_nonvacuous_closed
#print axioms L18c.W.hyps_of_world
#print axioms L18c.W.dfq87g3_correct_nonvacuous_closed
#print axioms L18c.W.dfq87g2_correct_nonvacuous_closed
#print axioms L18c.W.env87g3_nonvacuous
#print axioms L18c.W.env87g2_nonvacuous
#print axioms L18c.W.keyReg87G_nonvacuous
#print axioms L18c.W.dfq87g3_correct_fires
#print axioms L18c.W.dfq87g3_correct_ctx_fires
#print axioms L18c.W.dfq87g3_world_fires
#print axioms L18c.W.dfq87g3_ctx_world_fires
#print axioms L18c.W.dfq87g2_world_fires
