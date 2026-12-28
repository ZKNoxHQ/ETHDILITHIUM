/- SPDX-License-Identifier: MIT -/
-- The theorems of L12i (generic ML-DSA-65 verifier, the challenge stage): the runtime segments of the stage and of
-- the refill branch (Code), the filter loops as Evm4 runs on a clamped memory (Loop), the forward kernel's 128-byte
-- draw mode (Draw), the first-block stage (Stage, Tape, First), ChalStage65 from its refill case (Compose), the
-- stage before the refill (Pre), after the refill with the kernel's raw mode (Post), and ChalStage65 / VerifierCallV /
-- the front-end from the run of the refill routine RefillRun65 (Chal).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
import L12i.Code
import L12i.Loop
import L12i.Draw
import L12i.Stage
import L12i.Tape
import L12i.First
import L12i.Compose
import L12i.Pre
import L12i.Post
import L12i.Chal
#print axioms L12i.k2417
#print axioms L12i.r2417
#print axioms L12i.k2420
#print axioms L12i.r2420
#print axioms L12i.k2429
#print axioms L12i.r2429
#print axioms L12i.k2435
#print axioms L12i.r2435
#print axioms L12i.k2444
#print axioms L12i.r2444
#print axioms L12i.k3015
#print axioms L12i.r3015
#print axioms L12i.k3040
#print axioms L12i.r3040
#print axioms L12i.k3045
#print axioms L12i.r3045
#print axioms L12i.k3208
#print axioms L12i.r3208
#print axioms L12i.k3354
#print axioms L12i.r3354
#print axioms L12i.k3525
#print axioms L12i.r3525
#print axioms L12i.k3538
#print axioms L12i.r3538
#print axioms L12i.k3542
#print axioms L12i.r3542
#print axioms L12i.k3620
#print axioms L12i.r3620
#print axioms L12i.k3747
#print axioms L12i.r3747
#print axioms L12i.k3801
#print axioms L12i.r3801
#print axioms L12i.k3807
#print axioms L12i.r3807
#print axioms L12i.k3811
#print axioms L12i.r3811
#print axioms L12i.k3889
#print axioms L12i.r3889
#print axioms L12i.k4016
#print axioms L12i.r4016
#print axioms L12i.k4070
#print axioms L12i.r4070
#print axioms L12i.k4099
#print axioms L12i.r4099
#print axioms L12i.k4107
#print axioms L12i.r4107
#print axioms L12i.clampM_hi
#print axioms L12i.clampM_lt
#print axioms L12i.clampM_mstore
#print axioms L12i.clampM_word
#print axioms L12i.loop_runQR
#print axioms L12i.filter_runQR
#print axioms L12i.filter_runR
#print axioms L12i.exitR
#print axioms L12i.loop1R
#print axioms L12i.loop2R
#print axioms L12i.ent1R
#print axioms L12i.ent2R
#print axioms L12i.cdword_sh
#print axioms L12i.draw65_bytes
#print axioms L12i.head65_run0
#print axioms L12i.mid65_run0
#print axioms L12i.head65_run
#print axioms L12i.mid65_run
#print axioms L12i.draw65_run
#print axioms L12i.lift65
#print axioms L12i.fwd65_draw
#print axioms L12i.fwd_draw_call
#print axioms L12i.rm_lt_hi
#print axioms L12i.mstore_lt_hi
#print axioms L12i.stage1
#print axioms L12i.ctIn_bytes
#print axioms L12i.ctIn_map
#print axioms L12i.tape_link
#print axioms L12i.tape_first
#print axioms L12i.wm_hi
#print axioms L12i.map_bytes
#print axioms L12i.take_len_le
#print axioms L12i.memC_hi
#print axioms L12i.memC_str
#print axioms L12i.stC_eq
#print axioms L12i.chal_first
#print axioms L12i.chalStage65_of
#print axioms L12i.verifierCallV_R
#print axioms L12i.wire_frontend65_nistR
#print axioms L12i.wire_frontend65_soundR
#print axioms L12i.stage_pre65
#print axioms L12i.sample_lt65
#print axioms L12i.fwd_raw_call
#print axioms L12i.raw_words
#print axioms L12i.post65
#print axioms L12i.mstore_byte
#print axioms L12i.memC_lo
#print axioms L12i.memC_facts
#print axioms L12i.chalRefill65_of
#print axioms L12i.chalStage65_rf
#print axioms L12i.verifierCallV_RR
#print axioms L12i.wire_frontend65_nistRR
#print axioms L12i.wire_frontend65_soundRR
