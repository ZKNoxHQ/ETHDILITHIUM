/- SPDX-License-Identifier: MIT
   L15: the frame hypotheses of the headline theorems, derived from the world model.

   For a frame `frame X w Q a I v` of world w:
   * `frame_runsCode`, `frame_frameOf`: it runs the code of a with the EVM's JUMPDEST analysis (`RunsCode`,
     `FrameOf` of L3b);
   * `frame_extCode`, `frame_extSize`: EXTCODECOPY and EXTCODESIZE read the codes of w (`ExtCodeOf`,
     `ExtSizeOf`);
   * `frame_cdz`: CALLDATALOAD past the calldata size reads 0 (`hcdz`).
   For the ideal calls (`callI`):
   * `callI_of_reach3`, `callI_of_reach4`, `callI_of_exec`: a run of the callee's frame in Evm3 or Evm4,
     or the straight-line model `exec` of its code, that returns B gives the answer B (the clauses of
     L3b's `CallModel`, L10's `CallModelD` and L3c's `CallModelG`).
   * `patchH`: the ideal calls, except that a call of the helper on an input of at least 2^256 − 136
     bytes (`HugeLen`, never asked in the bounded model, where inputs are below 2^32 bytes) answers
     `shakeK` of its bytes. `callModelD_world`: the frame of a transaction with the calls `patchH` satisfies
     L10's `CallModelD`, and `patchH` gives L10's `hhuge`. -/
import L15.World
import Headline.World
import L5j.World
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L15
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy MLDSA.KS.Q

theorem codeFn_eq (c : List UInt8) (p : Nat) : codeFn c p = (c.map UInt8.toNat).getD p 0 := by
  unfold codeFn
  rw [getD_map_toNat]

theorem frame_runsCode (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat)
    (v : Nat) : RunsCode (frame X w Q a I v) (codesOf w a) :=
  ⟨fun p => codeFn_eq _ p, fun _ h => h⟩

theorem frame_frameOf (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat)
    (v : Nat) : FrameOf (frame X w Q a I v) (codesOf w a) a I :=
  ⟨frame_runsCode X w Q a I v, rfl, rfl, rfl⟩

theorem frame_extCode (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat)
    (v : Nat) : ExtCodeOf (frame X w Q a I v) (codesOf w) := fun b i => by
  show ((w b).code.getD i 0).toNat = ((w b).code.map UInt8.toNat).getD i 0
  rw [getD_map_toNat]

theorem frame_extSize (w : World) : L5j.ExtSizeOf (xsW w) (codesOf w) := fun b => by
  show (w b).code.length = ((w b).code.map UInt8.toNat).length
  rw [List.length_map]

theorem frame_cdz (X : Ext) (w : World) (Q : Nat → List Nat → Option (List Nat)) (a : Nat) (I : List Nat) (v : Nat) :
    ∀ i, (frame X w Q a I v).cdsize ≤ i → (frame X w Q a I v).toEnv.cd i = 0 := by
  intro i hi
  show UInt8.ofNat (I.getD i 0) = 0
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none hi]
  rfl

/-! The ideal calls. -/

theorem retOf_spec (E : Env3) (xs : Nat → Nat) (B : List Nat) (m : Nat) (b : List Nat)
    (h : Reach5 E xs start5 ((.ret B, m), b)) (hB : ∀ v ∈ B, v < 256) : retOf E xs = some B := by
  have hx : ∃ B m b, Reach5 E xs start5 ((.ret B, m), b) ∧ ∀ v ∈ B, v < 256 := ⟨B, m, b, h, hB⟩
  unfold retOf
  rw [dif_pos hx]
  obtain ⟨m0, b0, h0, -⟩ := Classical.choose_spec hx
  rw [reach5_ret_unique _ _ _ _ _ _ _ _ _ h0 h]

theorem retOf_bytes (E : Env3) (xs : Nat → Nat) (B : List Nat) (h : retOf E xs = some B) : ∀ v ∈ B, v < 256 := by
  unfold retOf at h
  split at h
  · rename_i hx
    injection h with h
    rw [← h]
    obtain ⟨_, _, _, hb⟩ := Classical.choose_spec hx
    exact hb
  · cases h

theorem callI_bytes (X : Ext) (w : World) : ∀ k a I B, callI X w k a I = some B → ∀ v ∈ B, v < 256
  | 0, _, _, _, h => by cases h
  | k + 1, a, I, B, h => retOf_bytes _ _ B h

theorem frame_byte (X : Ext) (w : World) (k a : Nat) (I : List Nat) (v : Nat) :
    L9.ByteEnv (frame X w (callI X w k) a I v) :=
  ⟨fun b J o h => callI_bytes X w k b J o h, fun _ _ => UInt8.toNat_lt _⟩

/-- A run of the callee's frame in Evm3 that returns B gives the answer B, a list of bytes. -/
theorem callI_of_reach3 (X : Ext) (w : World) (k a : Nat) (I B : List Nat) (m' : Nat)
    (h : Reach3 (frame X w (callI X w k) a I 0) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m')) :
    callI X w (k + 1) a I = some B ∧ ∀ v ∈ B, v < 256 := by
  have hB := L9.reach3_ret_bytes _ (frame_byte X w k a I 0) _ _ (fun _ => show (0 : Nat) < 256 by decide) B m' h
  obtain ⟨m'', b, h5⟩ := reach5_of_reach3 _ (xsW w) B m' h
  exact ⟨retOf_spec _ _ B m'' b h5 hB, hB⟩

/-- A run of the callee's frame in Evm4 that returns B gives the answer B. -/
theorem callI_of_reach4 (X : Ext) (w : World) (k a : Nat) (I B : List Nat) (m' : Nat) (b' : List Nat)
    (h : Reach4 (frame X w (callI X w k) a I 0) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), b')) :
    callI X w (k + 1) a I = some B := by
  have hB := reach4_ret_bytes _ (frame_byte X w k a I 0) B m' b' h
  exact retOf_spec _ _ B m' b' (reach5_of_reach4' _ (xsW w) B m' b' h) hB

/-- `exec` of the callee's code that returns o gives the answer o. -/
theorem callI_of_exec (X : Ext) (w : World) (k a : Nat) (I o : List Nat)
    (h : exec ((codesOf w a).map UInt8.ofNat) (cdOfL I) = .returned o) : callI X w (k + 1) a I = some o := by
  rw [show (codesOf w a).map UInt8.ofNat = (w a).code from map_ofNat_toNat _] at h
  obtain ⟨m', h3⟩ := exec_reach3 (frame X w (callI X w k) a I 0) (w a).code (fun _ => rfl) o h
  exact (callI_of_reach3 X w k a I o m' h3).1

/-! The helper's calls on huge inputs, and L10's `CallModelD`. -/

open Classical in
/-- The ideal calls, with the answer `shakeK` for the helper on inputs of at least 2^256 − 136 bytes. -/
noncomputable def patchH (helper : Nat) (Q : Nat → List Nat → Option (List Nat)) : Nat → List Nat → Option (List Nat) :=
  fun b J => if b = helper ∧ Helper.HugeLen J.length then some (Host.shakeK (J.map (· % 256))) else Q b J

theorem patchH_small (helper : Nat) (Q : Nat → List Nat → Option (List Nat)) (b : Nat) (J : List Nat)
    (h : J.length < MAXCD) : patchH helper Q b J = Q b J := by
  unfold patchH
  rw [if_neg]
  rintro ⟨-, hh⟩
  unfold Helper.HugeLen at hh
  unfold MAXCD at h
  have : (2 : Nat) ^ 32 + 136 < 2 ^ 256 := by decide
  omega

theorem patchH_other (helper : Nat) (Q : Nat → List Nat → Option (List Nat)) (b : Nat) (J : List Nat)
    (h : b ≠ helper) : patchH helper Q b J = Q b J := by
  unfold patchH
  rw [if_neg (fun e => h e.1)]

/-- The frame of a transaction (ideal calls, patched on the helper's huge inputs). -/
noncomputable def topH (X : Ext) (w : World) (helper a : Nat) (I : List Nat) (v : Nat) : Env3 :=
  frame X w (patchH helper (callI X w 1024)) a I v

theorem topH_hhuge (X : Ext) (w : World) (helper a : Nat) (I : List Nat) (v : Nat) :
    ∀ J, Helper.HugeLen J.length → (topH X w helper a I v).toEnv.call helper J = some (Host.shakeK (J.map (· % 256))) :=
  fun J hJ => by
    show patchH helper _ helper J = _
    unfold patchH
    rw [if_pos ⟨rfl, hJ⟩]

/-- **L10's `CallModelD`** holds for the frame of a transaction to s (s is not the helper). -/
theorem callModelD_world (X : Ext) (w : World) (helper s : Nat) (I : List Nat) (v : Nat) (hs : s ≠ helper) :
    L10.CallModelD (topH X w helper s I v) (codesOf w) s helper where
  straight a ha J o h := by
    show patchH helper (callI X w (1023 + 1)) a J = some o
    rw [patchH_other helper _ a J ha]
    exact callI_of_exec X w 1023 a J o h
  self J := ⟨frame X w (callI X w 1023) s J 0, frame_frameOf X w _ s J 0, fun B m' h => by
    show patchH helper (callI X w (1023 + 1)) s J = some B ∧ _
    rw [patchH_other helper _ s J hs]
    exact callI_of_reach3 X w 1023 s J B m' h⟩
  helper J hJ := ⟨frame X w (callI X w 1023) helper J 0, frame_frameOf X w _ helper J 0, fun B m' b' h => by
    show patchH helper (callI X w (1023 + 1)) helper J = some B
    unfold patchH
    rw [if_neg (fun e => by have := e.2; unfold Helper.HugeLen at this; omega)]
    exact callI_of_reach4 X w 1023 helper J B m' b' h⟩

theorem topH_calls_small (X : Ext) (w : World) (helper : Nat) :
    ∀ b J, J.length < MAXCD → patchH helper (callI X w 1024) b J = callI X w 1024 b J :=
  fun b J h => patchH_small helper _ b J h

end L15
