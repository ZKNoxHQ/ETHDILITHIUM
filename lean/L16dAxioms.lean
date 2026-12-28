/- SPDX-License-Identifier: MIT -/
-- Theorems of L16d: the host of DFS44G3 / DFS44G3C (S-ring ML-DSA-44): deployment (constructor run, EIP-8024
-- runtime), host code from the deployed runtime, the verify3 path (entry, hint stage, µ, challenge stage with
-- both filters) to the tail, the host rejections, and the verdict theorems and headlines under `TailSpec` /
-- `HostEnvR`. Each must depend on propext, Classical.choice, Quot.sound at most.
import L16d.Headline
#print axioms L16d.deployS_returns
#print axioms L16d.deployS_exists
#print axioms L16d.deployC_returns
#print axioms L16d.deployC_exists
#print axioms L16d.S.hcode_of_rt
#print axioms L16d.C.hcode_of_rt
#print axioms L16d.deployed_hcodeS
#print axioms L16d.deployed_hcodeC
#print axioms L16d.H.entry_run
#print axioms L16d.H.entry_length
#print axioms L16d.H.entry_setup
#print axioms L16d.H.e6_read
#print axioms L16d.H.decode_reject
#print axioms L16d.H.decode_accept
#print axioms L16d.H.mu_run
#print axioms L16d.H.mu_badsize
#print axioms L16d.Loop.loop_runQR
#print axioms L16d.Loop.filter_headR
#print axioms L16d.Loop.loopR_of
#print axioms L16d.H.loop1S
#print axioms L16d.H.loop2S
#print axioms L16d.H.sm2_stream
#print axioms L16d.H.stage_run
#print axioms L16d.H.host_length
#print axioms L16d.H.host_hints
#print axioms L16d.H.host_badsize
#print axioms L16d.H.host_run
#print axioms L16d.H.dfs44g3_verify
#print axioms L16d.H.dfs44g3_verify_noble
#print axioms L16d.H.dfs44g3_verify_nist
#print axioms L16d.H.dfs44g3_verify_iff
#print axioms L16d.H.dfs44g3_verify_iff_L7
#print axioms L16d.dfs44g3_correct
#print axioms L16d.dfs44g3c_correct
