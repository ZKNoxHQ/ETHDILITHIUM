/- SPDX-License-Identifier: MIT
   L16c: non-vacuity of the hypotheses: a multiplier (`MulOK`), a word of residues (`RelR`), the relation of the
   interval analysis (`Rel`, from `rel_prod`), and a frame whose code holds s_inv at 39897 (`inv_reach`). -/
import L16c.AbsH
import L16c.InvFrame
set_option autoImplicit false

namespace L16c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

theorem mulOK_witness : MulOK 0 L4.z := mulOK_of 0 L4.z (by decide)

theorem z_get (t : Nat) : L4.z.get t = 0 := by
  match t with
  | 0 => rfl
  | 1 => rfl
  | 2 => rfl
  | _ + 3 => rfl

theorem relR_witness : RelR 0 L4.z :=
  ⟨L4.z, ⟨fun t _ => by rw [z_get]; decide, by decide⟩, fun t _ => by rw [z_get]; exact ⟨0, by decide⟩⟩

theorem rel_witness : Rel (elem L4.z) (wmulmod 0 0 NP) (nmul L4.z (wL 0)) := rel_prod 0 0 L4.z L4.z mulOK_witness relR_witness

/-- A frame whose code is the region of s_inv at 39897. -/
def invCodeW (i : Nat) : Nat := if 39897 ≤ i then invB.getD (i - 39897) 0 else 0

def invEnvW : Env3 := ⟨⟨invCodeW, fun _ => true, fun _ => 0, 0, fun _ _ => none⟩, 0, 0, 0, fun _ => 0, fun _ => 0, fun _ _ => 0⟩

theorem invCode_witness : CodeAt invEnvW.toEnv.code 39897 invB := by
  intro i _
  show invCodeW _ = _
  unfold invCodeW
  rw [if_pos (by omega), show 39897 + i - 39897 = i by omega]

end L16c
