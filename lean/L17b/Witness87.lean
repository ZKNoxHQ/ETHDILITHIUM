/- SPDX-License-Identifier: MIT
   L17b: non-vacuity of the hypotheses introduced by L17b.
   * `frame87_nonvacuous`, `verifierModel87_nonvacuous`: a world whose calls to `v` run frames of the pinned generic
     ML-DSA-87 verifier (immutables 0: the solc runtime as it is) and answer the end of the frame.
   * `verifierAccept87V_nonvacuous`: `VerifierAccept87V` holds in L9's witness of `VerifierCallB`.
   * `verifier_reject87_fires`: the reject theorem applied in the witness world.
   (`MatrixIn87`: `matrixIn87_nonvacuous`, Lanes87; `MatrixW87`: `matrixW87_cdT`, Tight87.) Jointly,
   `VerifierModel87` and `VerifierAccept87V` say that the deployed verifier answers `walletCall` on the accepted
   inputs: that is the open part (see the L17b report). -/
import L17b.Call87
import L12.Witness65
set_option autoImplicit false

namespace L17b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q
open L12 (resOut start0)

/-- A frame of the pinned runtime (immutables 0) on input I. -/
def frameW87 (I : List Nat) : Env3 :=
  { toEnv := { code := v87Byte, jd := (fun _ => true), cd := cdOfL I, gas := 0, call := (fun _ _ => none) },
    cdsize := I.length, self := 0 }

theorem imm87_0 (pc : Nat) (h : (List.range 33).all (fun i => v87Byte (pc + i) == ((assemble [Op.push 32 0]).map UInt8.toNat).getD i 0) = true) :
    CodeAt v87Byte pc ((assemble [Op.push 32 0]).map UInt8.toNat) := by
  intro i hi
  have hl : ((assemble [Op.push 32 0]).map UInt8.toNat).length = 33 := by decide
  have := List.all_eq_true.mp h i (List.mem_range.mpr (by omega))
  simpa using this

theorem vcodeW87 (I : List Nat) : VCode87 (frameW87 I) 0 0 0 0 where
  hpLt := by decide
  hhLt := by decide
  fwLt := by decide
  mxLt := by decide
  code := fun _ _ => rfl
  i142 := imm87_0 142 (by decide +kernel)
  i870 := imm87_0 870 (by decide +kernel)
  i903 := imm87_0 903 (by decide +kernel)
  i3342 := imm87_0 3342 (by decide +kernel)
  i3386 := imm87_0 3386 (by decide +kernel)
  i3515 := imm87_0 3515 (by decide +kernel)
  i4194 := imm87_0 4194 (by decide +kernel)
  jd := fun _ _ => rfl

/-- **`Frame87` is satisfiable**, for every input. -/
theorem frame87_nonvacuous (I : List Nat) : Frame87 (frameW87 I) 0 0 0 0 I :=
  ⟨vcodeW87 I, rfl, rfl, rfl, rfl⟩

open Classical in
/-- The answer of the witness world: the end of the frame, if it ends. -/
noncomputable def callW87 (I : List Nat) : Option (List Nat) :=
  if h : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameW87 I) start0 ((r, m), bb) then resOut (Classical.choose h) else none

/-- The world: calls to `v` run the ML-DSA-87 verifier, all others fail. -/
noncomputable def worldW87 (v : Nat) : Env3 :=
  { toEnv := { code := (fun _ => 0), jd := (fun _ => false), cd := (fun _ => 0), gas := 0, call := (fun a I => if a = v then callW87 I else none) },
    cdsize := 0, self := 0 }

/-- **`VerifierModel87` is satisfiable.** -/
theorem verifierModel87_nonvacuous (v : Nat) : VerifierModel87 (worldW87 v) v 0 0 0 0 := by
  refine ⟨fun I _ => ⟨frameW87 I, frame87_nonvacuous I, fun r m bb hr hreach => ?_⟩⟩
  show (if v = v then callW87 I else none) = resOut r
  rw [if_pos rfl]
  have hx : ∃ r : Res, ∃ m bb, Halted r ∧ Reach4 (frameW87 I) start0 ((r, m), bb) := ⟨r, m, bb, hr, hreach⟩
  unfold callW87
  rw [dif_pos hx]
  obtain ⟨m', bb', hr', hreach'⟩ := Classical.choose_spec hx
  rw [reach4_end_unique _ _ _ _ _ _ _ _ hreach' hreach hr' hr]

/-- **`VerifierAccept87V` is satisfiable** (in L9's witness of `VerifierCallB`). -/
theorem verifierAccept87V_nonvacuous (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierAccept87V { E with toEnv := { E.toEnv with call := fun _ I => verifierAns .l87 x y err a b I } }
      v x y err a b :=
  ⟨fun blob digest sig hb hs _ _ _ => (verifierCallB_nonvacuous E v .l87 x y err a b).spec blob digest sig hb (by omega)⟩

/-- The reject theorem fires in the witness world: on a signature of the wrong length the call answers the
    reply of `walletCall`. -/
theorem verifier_reject87_fires (v x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest)
    (sig : Bytes) (hb : blob.length < 2^32) (hs : sig.length < 2^32) (h : sig.length ≠ 4627) :
    (worldW87 v).toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      some (wbytes (0xffffffff * 2^224)) := by
  rw [verifier_reject87 (worldW87 v) v 0 0 0 0 (verifierModel87_nonvacuous v) x y err a b blob digest sig hb hs (.inl h)]
  unfold walletCall
  rw [show Level.l87.sigBytes = 4627 by decide, if_pos h]
  rfl

end L17b
