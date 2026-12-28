/- SPDX-License-Identifier: MIT -/
-- The theorems of L21e (wire front end: the SHAKE helper from its installed bytes `FrontHelper` / `hperm_of_frontHelper`
-- / `hperm_of_world`; the L19a headlines without `hperm` (Front44/65/87); the joint witness frame (World); closed
-- headlines on the ACVP keys for every transport kind (Vec, Closed44/65/87); deployed forms on L19c and their closed
-- witnesses (Deploy44/65/87)). Each must depend on propext, Classical.choice, Quot.sound at most.
import L21e.Helper
import L21e.Front44
import L21e.Front65
import L21e.Front87
import L21e.World
import L21e.Vec
import L21e.Closed44
import L21e.Closed65
import L21e.Closed87
import L21e.Deploy44
import L21e.Deploy65
import L21e.Deploy87

#print axioms L21e.hperm_of_frontHelper
#print axioms L21e.hperm_of_world
#print axioms L21e.frontHelper_helpW
#print axioms L21e.frontHelper_nonvacuous
#print axioms L21e.hperm_nonvacuous
#print axioms L21e.wire_frontend44_nistD_W
#print axioms L21e.wire_frontend44_nistP_W
#print axioms L21e.wire_frontend44_soundD_W
#print axioms L21e.wire_frontend44_mode1_W
#print axioms L21e.wire_frontend44_mode1_sound_W
#print axioms L21e.wire_frontend65_nistD_W
#print axioms L21e.wire_frontend65_nistP_W
#print axioms L21e.wire_frontend65_soundD_W
#print axioms L21e.wire_frontend65_mode1_W
#print axioms L21e.wire_frontend65_mode1_sound_W
#print axioms L21e.wire_frontend87_nistD_W
#print axioms L21e.wire_frontend87_nistP_W
#print axioms L21e.wire_frontend87_soundD_W
#print axioms L21e.wire_frontend87_mode1_W
#print axioms L21e.wire_frontend87_mode1_sound_W
#print axioms L21e.immWire
#print axioms L21e.wcodeP_free
#print axioms L21e.wireCode_w
#print axioms L21e.le_ceil32
#print axioms L21e.getD_none_of_le
#print axioms L21e.verifyCall_w
#print axioms L21e.hz_w
#print axioms L21e.vm44_congr
#print axioms L21e.vm65_congr
#print axioms L21e.vm87_congr
#print axioms L21e.vm44_w
#print axioms L21e.vm65_w
#print axioms L21e.vm87_w
#print axioms L21e.frontHelper_w
#print axioms L21e.hk256_w
#print axioms L21e.world_hyps
#print axioms L21e.wireCode_codeD
#print axioms L21e.verifyCall_congr
#print axioms L21e.wireCode_d
#print axioms L21e.verifyCall_of
#print axioms L21e.hz_of
#print axioms L21e.verifyCall_d
#print axioms L21e.hz_d
#print axioms L21e.valid_of_one
#print axioms L21e.partial_one
#print axioms L21e.derived_one
#print axioms L21e.mode1D_one
#print axioms L21e.mode1_one
#print axioms L21e.explicit_one
#print axioms L21e.noble_empty
#print axioms L21e.hdef_empty
#print axioms L21e.fips_empty
#print axioms L21e.hwallet_empty
#print axioms L21e.hk44
#print axioms L21e.hpk44
#print axioms L21e.wire_frontend44_explicit_closed
#print axioms L21e.wire_frontend44_nistP_closed
#print axioms L21e.wire_frontend44_mode1_closed
#print axioms L21e.wire_frontend44_nistD_closed
#print axioms L21e.wire_frontend44_soundD_closed
#print axioms L21e.wire_frontend44_mode1_sound_closed
#print axioms L21e.wire_frontend44_explicitP_closed
#print axioms L21e.wire_frontend44_partial_closed
#print axioms L21e.wire_frontend44_derived_closed
#print axioms L21e.wire_frontend44_mode1E_closed
#print axioms L21e.wire_frontend44_mode1D_closed
#print axioms L21e.wire_frontend44_partial_sound_closed
#print axioms L21e.wire_frontend44_mode1D_sound_closed
#print axioms L21e.wire_frontend44_rejects_closed
#print axioms L21e.hk65
#print axioms L21e.hpk65
#print axioms L21e.wire_frontend65_explicit_closed
#print axioms L21e.wire_frontend65_nistP_closed
#print axioms L21e.wire_frontend65_mode1_closed
#print axioms L21e.wire_frontend65_nistD_closed
#print axioms L21e.wire_frontend65_soundD_closed
#print axioms L21e.wire_frontend65_mode1_sound_closed
#print axioms L21e.wire_frontend65_explicitP_closed
#print axioms L21e.wire_frontend65_partial_closed
#print axioms L21e.wire_frontend65_derived_closed
#print axioms L21e.wire_frontend65_mode1E_closed
#print axioms L21e.wire_frontend65_mode1D_closed
#print axioms L21e.wire_frontend65_partial_sound_closed
#print axioms L21e.wire_frontend65_mode1D_sound_closed
#print axioms L21e.wire_frontend65_rejects_closed
#print axioms L21e.hk87
#print axioms L21e.hpk87
#print axioms L21e.wire_frontend87_explicit_closed
#print axioms L21e.wire_frontend87_nistP_closed
#print axioms L21e.wire_frontend87_mode1_closed
#print axioms L21e.wire_frontend87_nistD_closed
#print axioms L21e.wire_frontend87_soundD_closed
#print axioms L21e.wire_frontend87_mode1_sound_closed
#print axioms L21e.wire_frontend87_explicitP_closed
#print axioms L21e.wire_frontend87_partial_closed
#print axioms L21e.wire_frontend87_derived_closed
#print axioms L21e.wire_frontend87_mode1E_closed
#print axioms L21e.wire_frontend87_mode1D_closed
#print axioms L21e.wire_frontend87_partial_sound_closed
#print axioms L21e.wire_frontend87_mode1D_sound_closed
#print axioms L21e.wire_frontend87_rejects_closed
#print axioms L21e.helper_kept44
#print axioms L21e.s_ne_zero44
#print axioms L21e.wire_frontend44_nistP_deployed
#print axioms L21e.wire_frontend44_soundD_deployed
#print axioms L21e.wire_frontend44_mode1_deployed
#print axioms L21e.wire_frontend44_mode1_sound_deployed
#print axioms L21e.wire_frontend44_deployed_closed
#print axioms L21e.helper_kept65
#print axioms L21e.s_ne_zero65
#print axioms L21e.wire_frontend65_nistP_deployed
#print axioms L21e.wire_frontend65_soundD_deployed
#print axioms L21e.wire_frontend65_mode1_deployed
#print axioms L21e.wire_frontend65_mode1_sound_deployed
#print axioms L21e.wire_frontend65_deployed_closed
#print axioms L21e.helper_kept87
#print axioms L21e.s_ne_zero87
#print axioms L21e.wire_frontend87_nistP_deployed
#print axioms L21e.wire_frontend87_soundD_deployed
#print axioms L21e.wire_frontend87_mode1_deployed
#print axioms L21e.wire_frontend87_mode1_sound_deployed
#print axioms L21e.wire_frontend87_deployed_closed
