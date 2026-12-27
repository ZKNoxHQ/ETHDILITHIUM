/- SPDX-License-Identifier: MIT
   L17a: non-vacuity of the hypotheses introduced in Reject44/Call44 (as L12/Witness65.lean).
   * `frame44_nonvacuous`, `verifierModel44_nonvacuous`: a world whose calls to `v` run frames of the pinned
     generic ML-DSA-44 verifier (immutables 0: the solc runtime as it is) and answer the end of the frame.
   * `verifierAccept44V_nonvacuous`: `VerifierAccept44V` holds in L9's witness world of `VerifierCallB`.
   * `verifier_reject44_fires`: the reject theorem applies in the witness world. -/
import L17a.Call44
set_option autoImplicit false

namespace L17a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q
open L12 (resOut start0)

/-- A frame of the pinned runtime (immutables 0) on input I. -/
def frameW44 (I : List Nat) : Env3 :=
  { toEnv := { code := v44Byte, jd := (fun _ => true), cd := cdOfL I, gas := 0, call := (fun _ _ => none) },
    cdsize := I.length, self := 0 }

theorem imm0_44 (pc : Nat) (h : (List.range 33).all (fun i => v44Byte (pc + i) == ((assemble [Op.push 32 0]).map UInt8.toNat).getD i 0) = true) :
    CodeAt v44Byte pc ((assemble [Op.push 32 0]).map UInt8.toNat) := by
  intro i hi
  have hl : ((assemble [Op.push 32 0]).map UInt8.toNat).length = 33 := by decide
  have := List.all_eq_true.mp h i (List.mem_range.mpr (by omega))
  simpa using this

theorem vcodeW44 (I : List Nat) : VCode44 (frameW44 I) 0 0 0 0 where
  hpLt := by decide
  hhLt := by decide
  fwLt := by decide
  mxLt := by decide
  code := fun _ _ => rfl
  i142 := imm0_44 142 (by decide +kernel)
  i867 := imm0_44 867 (by decide +kernel)
  i900 := imm0_44 900 (by decide +kernel)
  i1854 := imm0_44 1854 (by decide +kernel)
  i1898 := imm0_44 1898 (by decide +kernel)
  i2021 := imm0_44 2021 (by decide +kernel)
  jd := fun _ _ => rfl

/-- **`Frame44` is satisfiable**, for every input. -/
theorem frame44_nonvacuous (I : List Nat) : Frame44 (frameW44 I) 0 0 0 0 I :=
  ⟨vcodeW44 I, rfl, rfl, rfl, rfl⟩

open Classical in
/-- The answer of the witness world: the end of the frame, if it ends. -/
noncomputable def callW44 (I : List Nat) : Option (List Nat) :=
  if h : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameW44 I) start0 ((r, m), bb) then resOut (Classical.choose h) else none

/-- The world: calls to `v` run the ML-DSA-44 verifier, all others fail. -/
noncomputable def worldW44 (v : Nat) : Env3 :=
  { toEnv := { code := (fun _ => 0), jd := (fun _ => false), cd := (fun _ => 0), gas := 0, call := (fun a I => if a = v then callW44 I else none) },
    cdsize := 0, self := 0 }

/-- **`VerifierModel44` is satisfiable.** -/
theorem verifierModel44_nonvacuous (v : Nat) : VerifierModel44 (worldW44 v) v 0 0 0 0 := by
  refine ⟨fun I _ => ⟨frameW44 I, frame44_nonvacuous I, fun r m bb hr hreach => ?_⟩⟩
  show (if v = v then callW44 I else none) = resOut r
  rw [if_pos rfl]
  have hx : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameW44 I) start0 ((r, m), bb) := ⟨r, m, bb, hr, hreach⟩
  unfold callW44
  rw [dif_pos hx]
  obtain ⟨m', bb', hr', hreach'⟩ := Classical.choose_spec hx
  rw [reach4_end_unique _ _ _ _ _ _ _ _ hreach' hreach hr' hr]

/-- **`VerifierAccept44V` is satisfiable** (in L9's witness world). -/
theorem verifierAccept44V_nonvacuous (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierAccept44V { E with toEnv := { E.toEnv with call := fun _ I => verifierAns .l44 x y err a b I } } v x y err a b :=
  ⟨fun blob digest sig hb hs _ hk hw =>
    (L12g.verifierCallV_nonvacuous E v .l44 x y err a b).spec blob digest sig hb (by omega) hk hw⟩

/-- The reject theorem fires in the witness world: on a signature of the wrong length the call answers the
    reply of `walletCall .l44`. -/
theorem verifier_reject44_fires (v x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest)
    (sig : Bytes) (hb : blob.length < 2^32) (hs : sig.length < 2^32) (h : sig.length ≠ 2420) :
    (worldW44 v).toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      some (wbytes (0xffffffff * 2^224)) := by
  rw [verifier_reject44 (worldW44 v) v 0 0 0 0 (verifierModel44_nonvacuous v) x y err a b blob digest sig hb hs (.inl h)]
  unfold walletCall
  rw [show Level.l44.sigBytes = 2420 by decide, if_pos h]
  rfl

end L17a
