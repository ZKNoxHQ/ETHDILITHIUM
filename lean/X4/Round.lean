/- SPDX-License-Identifier: MIT
   The nodes of several rounds in a row, their values, and Keccak-f on the four states. -/
import X4.RoundNodes

set_option autoImplicit false

namespace X4
open MLDSA.KS MLDSA.KS.Host MLDSA.KS.Helper

/-- A round starts from the words `ins`, its constant is `rc`, its first node is number b. -/
def renA (ins : List AV) (rc : AV) (b : Nat) : AV → AV
  | .c v => .c v
  | .n i => if i < 25 then ins.getD i (.c 0) else if i = 25 then rc else .n (b + (i - 26))

def renN (ins : List AV) (rc : AV) (b : Nat) : Nd → Nd
  | .not a => .not (renA ins rc b a)
  | .and x y => .and (renA ins rc b x) (renA ins rc b y)
  | .or x y => .or (renA ins rc b x) (renA ins rc b y)
  | .xor x y => .xor (renA ins rc b x) (renA ins rc b y)
  | .shl x y => .shl (renA ins rc b x) (renA ins rc b y)
  | .shr x y => .shr (renA ins rc b x) (renA ins rc b y)

/-- Values of the numbers of a round taken alone. -/
def env (vs : List Nat) (I : Nat → Nat) (rc : Nat) (i : Nat) : Nat :=
  if i < 25 then I i else if i = 25 then rc else vs.getD (i - 26) 0

theorem relU_G (o : Ops) (I : Nat → Nat) (rc : Nat) :
    relU.map (evG o (env (valsU o I rc) I rc)) = valsU o I rc := by krfl
theorem relL_G (o : Ops) (I : Nat → Nat) (rc : Nat) :
    relL.map (evG o (env (valsL o I rc) I rc)) = valsL o I rc := by krfl

theorem outU_G (o : Ops) (I : Nat → Nat) (rc : Nat) :
    (List.range 25).map (fun j => (valsU o I rc).getD (outU.getD j 0) 0) = (List.range 25).map (oG o I rc) := by krfl
theorem outL_G (o : Ops) (I : Nat → Nat) (rc : Nat) :
    (List.range 25).map (fun j => (valsL o I rc).getD (outL.getD j 0) 0) =
      o.xor (chG o I 0) rc :: (List.range 24).map (fun j => oG o I rc (j + 1)) := by krfl

theorem relU_vals (I : Nat → Nat) (rc : Nat) : relU.map (ev (env (valsU wO I rc) I rc)) = valsU wO I rc := by
  rw [← List.map_congr_left (fun nd _ => evG_w _ nd)]; exact relU_G wO I rc
theorem relL_vals (I : Nat → Nat) (rc : Nat) : relL.map (ev (env (valsL wO I rc) I rc)) = valsL wO I rc := by
  rw [← List.map_congr_left (fun nd _ => evG_w _ nd)]; exact relL_G wO I rc

end X4
