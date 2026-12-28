/- SPDX-License-Identifier: MIT -/
-- The theorems of L19a (wire front end on derived blocks, partial masks and mode 1, joined with the proved generic
-- verifiers): `decode_keyBound` (KeyBound), the generic `FrontRuns` forms (Front), the runs of L6d / L6f without
-- the verifier (Runs44/65/87), and the headlines on VerifierCallV and on the world models VerifierModel{44,65,87}S
-- (Final44/65/87). Each must depend on propext, Classical.choice, Quot.sound at most.
import L19a.KeyBound
import L19a.Front
import L19a.Runs44
import L19a.Runs65
import L19a.Runs87
import L19a.Final44
import L19a.Final65
import L19a.Final87

#print axioms L19a.lt23_nonvacuous
#print axioms L19a.candidates_lt23
#print axioms L19a.int_mod_q
#print axioms L19a.transformE_lt23
#print axioms L19a.take_ok
#print axioms L19a.poly23_lt
#print axioms L19a.polyT1_lt
#print axioms L19a.derived_lt
#print axioms L19a.polyA_lt
#print axioms L19a.many_lt
#print axioms L19a.keySlots_length
#print axioms L19a.keySlots_lt
#print axioms L19a.decode_keyBound
#print axioms L19a.realizes_of_runs
#print axioms L19a.nist_of_runs
#print axioms L19a.sound_of_runs
#print axioms L19a.runs44D
#print axioms L19a.runs44M1
#print axioms L19a.runs65D
#print axioms L19a.runs65M1
#print axioms L19a.runs87D
#print axioms L19a.runs87M1
#print axioms L19a.wire_frontend44_nistD_CV
#print axioms L19a.wire_frontend44_soundD_CV
#print axioms L19a.wire_frontend44_mode1_CV
#print axioms L19a.wire_frontend44_mode1_sound_CV
#print axioms L19a.wire_frontend44_nistD_V
#print axioms L19a.wire_frontend44_nistP_V
#print axioms L19a.wire_frontend44_soundD_V
#print axioms L19a.wire_frontend44_mode1_V
#print axioms L19a.wire_frontend44_mode1_sound_V
#print axioms L19a.wire_frontend65_nistD_CV
#print axioms L19a.wire_frontend65_soundD_CV
#print axioms L19a.wire_frontend65_mode1_CV
#print axioms L19a.wire_frontend65_mode1_sound_CV
#print axioms L19a.wire_frontend65_nistD_V
#print axioms L19a.wire_frontend65_nistP_V
#print axioms L19a.wire_frontend65_soundD_V
#print axioms L19a.wire_frontend65_mode1_V
#print axioms L19a.wire_frontend65_mode1_sound_V
#print axioms L19a.wire_frontend87_nistD_CV
#print axioms L19a.wire_frontend87_soundD_CV
#print axioms L19a.wire_frontend87_mode1_CV
#print axioms L19a.wire_frontend87_mode1_sound_CV
#print axioms L19a.wire_frontend87_nistD_V
#print axioms L19a.wire_frontend87_nistP_V
#print axioms L19a.wire_frontend87_soundD_V
#print axioms L19a.wire_frontend87_mode1_V
#print axioms L19a.wire_frontend87_mode1_sound_V
