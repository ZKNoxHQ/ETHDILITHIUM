/- SPDX-License-Identifier: MIT
   L12: non-vacuity of the hypotheses introduced by L12.
   * `frame65_nonvacuous`, `verifierModel65_nonvacuous`: a world whose calls to `v` run frames of the pinned
     generic verifier (immutables 0 here: the solc runtime as it is) and answer the end of the frame; it satisfies
     `Frame65` and `VerifierModel65`.
   * `verifierAccept65_nonvacuous`: `VerifierAccept65` holds in L9's witness of `VerifierCallB`.
   (Jointly, `VerifierModel65` and `VerifierAccept65` say that the deployed verifier answers `walletCall` on the
   accepted inputs: that is the open part of the verifier, see the L12 report.) -/
import L12.Call65
set_option autoImplicit false

namespace L12
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q

/-- A frame of the pinned runtime (immutables 0) on input I. -/
def frameW (I : List Nat) : Env3 :=
  { toEnv := { code := v65Byte, jd := (fun _ => true), cd := cdOfL I, gas := 0, call := (fun _ _ => none) },
    cdsize := I.length, self := 0 }

theorem imm0 (pc : Nat) (h : (List.range 33).all (fun i => v65Byte (pc + i) == ((assemble [Op.push 32 0]).map UInt8.toNat).getD i 0) = true) :
    CodeAt v65Byte pc ((assemble [Op.push 32 0]).map UInt8.toNat) := by
  intro i hi
  have hl : ((assemble [Op.push 32 0]).map UInt8.toNat).length = 33 := by decide
  have := List.all_eq_true.mp h i (List.mem_range.mpr (by omega))
  simpa using this

theorem vcodeW (I : List Nat) : VCode65 (frameW I) 0 0 0 0 where
  hpLt := by decide
  hhLt := by decide
  fwLt := by decide
  mxLt := by decide
  code := fun _ _ => rfl
  i142 := imm0 142 (by decide +kernel)
  i867 := imm0 867 (by decide +kernel)
  i900 := imm0 900 (by decide +kernel)
  i2301 := imm0 2301 (by decide +kernel)
  i2345 := imm0 2345 (by decide +kernel)
  i2469 := imm0 2469 (by decide +kernel)
  jd := fun _ _ => rfl

/-- **`Frame65` is satisfiable**, for every input. -/
theorem frame65_nonvacuous (I : List Nat) : Frame65 (frameW I) 0 0 0 0 I :=
  ⟨vcodeW I, rfl, rfl, rfl, rfl⟩

open Classical in
/-- The answer of the witness world: the end of the frame, if it ends. -/
noncomputable def callW (I : List Nat) : Option (List Nat) :=
  if h : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameW I) start0 ((r, m), bb) then resOut (Classical.choose h) else none

/-- The world: calls to `v` run the verifier, all others fail. -/
noncomputable def worldW (v : Nat) : Env3 :=
  { toEnv := { code := (fun _ => 0), jd := (fun _ => false), cd := (fun _ => 0), gas := 0, call := (fun a I => if a = v then callW I else none) },
    cdsize := 0, self := 0 }

/-- **`VerifierModel65` is satisfiable.** -/
theorem verifierModel65_nonvacuous (v : Nat) : VerifierModel65 (worldW v) v 0 0 0 0 := by
  refine ⟨fun I _ => ⟨frameW I, frame65_nonvacuous I, fun r m bb hr hreach => ?_⟩⟩
  show (if v = v then callW I else none) = resOut r
  rw [if_pos rfl]
  have hx : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameW I) start0 ((r, m), bb) := ⟨r, m, bb, hr, hreach⟩
  unfold callW
  rw [dif_pos hx]
  obtain ⟨m', bb', hr', hreach'⟩ := Classical.choose_spec hx
  rw [reach4_end_unique _ _ _ _ _ _ _ _ hreach' hreach hr' hr]

/-- **`VerifierAccept65` is satisfiable** (in L9's witness of `VerifierCallB`). -/
theorem verifierAccept65_nonvacuous (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierAccept65 { E with toEnv := { E.toEnv with call := fun _ I => verifierAns .l65 x y err a b I } } v x y err a b :=
  ⟨fun blob digest sig hb hs _ => (verifierCallB_nonvacuous E v .l65 x y err a b).spec blob digest sig hb (by omega)⟩

/-- The headline lemma fires in the witness world: on a signature of the wrong length the call answers the
    reply of `walletCall`. -/
theorem verifier_reject_fires (v x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest)
    (sig : Bytes) (hb : blob.length < 2^32) (hs : sig.length < 2^32) (h : sig.length ≠ 3309) :
    (worldW v).toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      some (wbytes (0xffffffff * 2^224)) := by
  rw [verifier_reject (worldW v) v 0 0 0 0 (verifierModel65_nonvacuous v) x y err a b blob digest sig hb hs (.inl h)]
  unfold walletCall
  rw [show Level.l65.sigBytes = 3309 by decide, if_pos h]
  rfl

end L12
