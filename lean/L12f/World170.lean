/- SPDX-License-Identifier: MIT
   L12f: the generic helper in the world model of L15. If account `hp` of world `w` holds the image
   (`(w hp).code = img170`), the ideal calls `callI X w (k + 1)` of L15 satisfy `Helper170Spec` at `hp`:
   the frames of L15 (`frame`, jump destinations by `isJD`) give `HelperCall170`.

   Non-vacuity: a concrete world `w170` (the image at address 1) gives a `HelperCall170` instance and a
   `Helper170Spec` instance, and a concrete answer of the helper (the empty input). -/
import L12f.Main170
import L15.World

set_option autoImplicit false

namespace L12f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Host MLDSA.KS.Q

/-! L15's answer of a call from a run of the callee in Evm4 (as `L15.callI_of_reach4`, from `L15.World` only). -/

theorem retOf_spec' (E : Env3) (xs : Nat → Nat) (B : List Nat) (m : Nat) (b : List Nat)
    (h : Reach5 E xs L15.start5 ((.ret B, m), b)) (hB : ∀ v ∈ B, v < 256) : L15.retOf E xs = some B := by
  have hx : ∃ B m b, Reach5 E xs L15.start5 ((.ret B, m), b) ∧ ∀ v ∈ B, v < 256 := ⟨B, m, b, h, hB⟩
  unfold L15.retOf
  rw [dif_pos hx]
  obtain ⟨m0, b0, h0, -⟩ := Classical.choose_spec hx
  rw [L15.reach5_ret_unique _ _ _ _ _ _ _ _ _ h0 h]

theorem retOf_bytes' (E : Env3) (xs : Nat → Nat) (B : List Nat) (h : L15.retOf E xs = some B) :
    ∀ v ∈ B, v < 256 := by
  unfold L15.retOf at h
  split at h
  · rename_i hx
    injection h with h
    rw [← h]
    obtain ⟨_, _, _, hb⟩ := Classical.choose_spec hx
    exact hb
  · cases h

theorem callI_bytes' (X : L15.Ext) (w : L15.World) : ∀ k a I B, L15.callI X w k a I = some B → ∀ v ∈ B, v < 256
  | 0, _, _, _, h => by cases h
  | _ + 1, _, _, B, h => retOf_bytes' _ _ B h

theorem callI_of_reach4' (X : L15.Ext) (w : L15.World) (k a : Nat) (I B : List Nat) (m' : Nat) (b' : List Nat)
    (h : Reach4 (L15.frame X w (L15.callI X w k) a I 0) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), b')) :
    L15.callI X w (k + 1) a I = some B := by
  have hby : L9.ByteEnv (L15.frame X w (L15.callI X w k) a I 0) :=
    ⟨fun b J o h => callI_bytes' X w k b J o h, fun _ _ => UInt8.toNat_lt _⟩
  have hB := L15.reach4_ret_bytes _ hby B m' b' h
  exact retOf_spec' _ _ B m' b' (L15.reach5_of_reach4' _ (L15.xsW w) B m' b' h) hB

/-! The world-level facts. -/

/-- **The frames of L15 for an account holding the image satisfy `HelperCall170`.** -/
theorem helperCall170_world (X : L15.Ext) (w : L15.World) (hp k : Nat) (hH : (w hp).code = img170) :
    HelperCall170 (L15.frame X w (L15.callI X w (k + 1)) hp [] 0) hp
      (fun K => L15.frame X w (L15.callI X w k) hp K 0) where
  cd _ := rfl
  size _ := rfl
  code K p hp' := by
    show L15.codeFn (w hp).code p = _
    rw [hH]
    exact img170_getD p hp'
  jd K d hd := by
    show MLDSA.KS.Deploy.isJD (L15.codeFn (w hp).code) d = true
    rw [hH]
    exact img170_isJD _ (fun p hp' => img170_getD p hp') d hd
  ret K B m' buf' _ h := callI_of_reach4' X w k hp K B m' buf' h

/-- **World-level fact**: in a world whose account `hp` holds the image, the ideal calls with `k + 1` frames
    left satisfy the specification of the generic helper. -/
theorem helper170_world (X : L15.Ext) (w : L15.World) (hp k : Nat) (hH : (w hp).code = img170) :
    Helper170Spec (L15.callI X w (k + 1)) hp :=
  helper170_spec _ hp _ (helperCall170_world X w hp k hH)

/-! Non-vacuity. -/

/-- An `Ext`: keccak 0, every creation at address 1. -/
def X170 : L15.Ext where
  kec _ := 0
  kecLt _ := Nat.two_pow_pos 256
  newAddr _ _ := 1
  newPos _ _ := Nat.one_pos
  newLt _ _ := by decide

/-- A world with the image at address 1 and no other code. -/
def w170 : L15.World := fun a => if a = 1 then ⟨img170, fun _ => 0⟩ else ⟨[], fun _ => 0⟩

theorem w170_code : (w170 1).code = img170 := by simp [w170]

/-- `HelperCall170` is satisfiable (its hypotheses hold in a concrete world). -/
theorem helperCall170_nonvacuous :
    HelperCall170 (L15.frame X170 w170 (L15.callI X170 w170 1) 1 [] 0) 1
      (fun K => L15.frame X170 w170 (L15.callI X170 w170 0) 1 K 0) :=
  helperCall170_world X170 w170 1 0 w170_code

/-- `Helper170Spec` is satisfiable. -/
theorem helper170Spec_nonvacuous : ∃ (Q : Nat → List Nat → Option (List Nat)) (hp : Nat), Helper170Spec Q hp :=
  ⟨_, 1, helper170_world X170 w170 1 0 w170_code⟩

/-- A concrete answer: the helper of `w170` returns SHAKE256 of the empty input, and the permutation of the
    zero state. -/
theorem helper170_witness :
    L15.callI X170 w170 1 1 [] = some (shakeK []) ∧
    L15.callI X170 w170 1 1 (encState fun _ => 0) = some (encState (keccakF fun _ => 0)) :=
  ⟨(helper170_world X170 w170 1 0 w170_code).shake [] (by simp) (by decide) (by decide),
   (helper170_world X170 w170 1 0 w170_code).perm _ (fun _ => by decide)⟩

end L12f
