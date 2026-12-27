/- SPDX-License-Identifier: MIT
   L16b: the abstract run of the decoder's reference program (kernel check). -/
import L16b.DecAbs
import L16b.Ref
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits

/-- The accumulators ACC0..ACC3 are the values 24..27. -/
def env0 : List (Nat × AV) := [(24, .acc 0 []), (25, .acc 1 []), (26, .acc 2 []), (27, .acc 3 [])]

def ast0 : AState := ⟨env0, [], decN0⟩

/-- Bit of the field of the words of class v mod 8 in their lanes (sring/fwd.py SHIFT). -/
def shiftOf (c : Nat) : Nat := [32, 18, 4, 38, 8, 34, 20, 6].getD c 0

/-- q - gamma1: the lift of a field. -/
def LIFT : Nat := 8249345

/-- The slots of the input word X_v: field 64u + v + LIFT in lane u at bit 56u + SHIFT[v mod 8]. -/
def xSlots (v : Nat) : List Slot := (List.range 4).map fun u => ⟨56 * u + shiftOf (v % 8), 64 * u + v, LIFT, false⟩

def accList (st : AState) (j : Nat) : List (Nat × Nat) :=
  match decOut.getD (68 - j) (.k 0) with
  | .v i => match lookE st.env i with
    | .acc _ s => s
    | _ => []
  | .k _ => []

def decOKst (st : AState) : Bool :=
  (List.range 64).all (fun k => match decOut.getD k (.k 0) with
    | .v i => lookE st.env i == .pk (xSlots (xOrder.getD k 0))
    | .k _ => false) &&
  (List.range 4).all (fun j => (match decOut.getD (68 - j) (.k 0) with
    | .v i => lookE st.env i == .acc j (accList st j)
    | .k _ => false) && gmaskOK (guardWords.getD j 0) (accList st j) &&
      (accList st j).all (fun e => decide (e.2 < 256))) &&
  (List.range 256).all (fun F => (List.range 4).any fun j => (accList st j).any fun e => e.2 == F)

def decOK : Bool :=
  match aexec ast0 (lowerAll decN0 decRef) with
  | some st => decOKst st
  | none => false


end L16b

namespace L16b
open MLDSA.KS.Bits

/-! Compact words for the materialized states. -/

inductive WS where
  | f (n : Nat)
  | r (a n : Nat)
  | b (e : BE)

def seg : List WS → AW
  | [] => []
  | .f n :: r => List.replicate n ff ++ seg r
  | .r a n :: r => (List.range n).map (fun t => BE.var (a + t)) ++ seg r
  | .b e :: r => e :: seg r

instance : DecidableEq AState := fun a b =>
  match a, b with
  | ⟨e1, m1, n1⟩, ⟨e2, m2, n2⟩ =>
    if h : e1 = e2 ∧ m1 = m2 ∧ n1 = n2 then isTrue (by obtain ⟨rfl, rfl, rfl⟩ := h; rfl)
    else isFalse (by intro hh; cases hh; exact h ⟨rfl, rfl, rfl⟩)

/-- The decoder's reference program, lowered. -/
def decP : List PI := lowerAll decN0 decRef

/-- Keep the values bound in a given state. -/
def keepOf (st : AState) (i : Nat) : Bool := st.env.any (fun e => e.1 == i)

/-- A chunk step: run `l` from `s`, forget what `t` does not bind, land on `t`. -/
def stepOK (s : AState) (l : List PI) (t : AState) : Bool :=
  decide ((aexec s l).map (weaken (keepOf t)) = some t)

end L16b
