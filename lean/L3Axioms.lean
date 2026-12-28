/- SPDX-License-Identifier: MIT -/
-- Theorems of L3: the constructor of DFQ65X2 (MLDSA/KS/Deploy). Each must depend on propext,
-- Classical.choice, Quot.sound at most.
import MLDSA.KS.Deploy.Nist

#print axioms MLDSA.KS.Deploy.ssim_step
#print axioms MLDSA.KS.Deploy.ssim_run
#print axioms MLDSA.KS.Deploy.rt_byte
#print axioms MLDSA.KS.Deploy.toCreate
#print axioms MLDSA.KS.Deploy.post
#print axioms MLDSA.KS.Deploy.postFail
#print axioms MLDSA.KS.Deploy.preAll
#print axioms MLDSA.KS.Deploy.stub_run
#print axioms MLDSA.KS.Deploy.deploy_returns
#print axioms MLDSA.KS.Deploy.deployed_regions
#print axioms MLDSA.KS.Deploy.hostCode_of_rt
#print axioms MLDSA.KS.Deploy.recCode_of_rt
#print axioms MLDSA.KS.Deploy.hostEnv_of_deploy
#print axioms MLDSA.KS.Deploy.dfq65x2_verify_nist_deployed
