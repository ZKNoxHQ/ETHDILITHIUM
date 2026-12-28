/- SPDX-License-Identifier: MIT
   Words of the last three inverse layers: per column, the Phase.factored
   form of MLDSA.Phase on unlifted operands. -/
import MLDSA.KS.Inv.Lanes
import MLDSA.KS.Inv.Read
import MLDSA.KS.Inv.Phase0
import MLDSA.KS.Mem

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

def outOf : Nat → Phase.Out
  | 0 => .o0 | 1 => .o1 | 2 => .o2 | 3 => .o3 | 4 => .o4 | 5 => .o5 | 6 => .o6 | _ => .o7

/-- Address of slot c of block j. -/
def slotAddr (j c : Nat) : Nat := 24 + 256*j + 32*c

/-- Column offsets removed before the last layers: slot 0 carries 22q. -/
def off (c : Nat) : Int := if c = 0 then 22 * 8380417 else 0

/-- Octet of column c, lane l: block j ↦ value. -/
def colV (u : Nat → Nat → Nat → Int) (c l : Nat) : Phase.Octet := fun j => u j c l - off c

def colLane (u : Nat → Nat → Nat → Int) (c j l : Nat) : Int :=
  Phase.factored (outOf j) (Phase.operands (outOf j) (colV u c l) 0) + 18446744065119617024

/-- Word of block j, slot c after the last three layers, before the hint. -/
def colWord (u : Nat → Nat → Nat → Int) (c j : Nat) : Nat := W4 (colLane u c j)

/-- Stores of a column. -/
def colSt (u : Nat → Nat → Nat → Int) (c : Nat) (js : List Nat) : List (Nat × Nat) :=
  js.map fun j => (slotAddr j c, colWord u c j)

theorem wordAt_mstore_ne (m : Nat → Nat) (a v b : Nat) (h : a + 32 ≤ b ∨ b + 32 ≤ a) :
    wordAt (mstore m a v) b = wordAt m b := by
  rw [wordAt_eq, wordAt_eq]
  apply wordN_congr
  intro i _
  unfold mstore
  rw [if_neg (by omega)]

theorem mstore_congr (m m' : Nat → Nat) (a v v' : Nat) (h1 : m = m') (h2 : v = v') :
    mstore m a v = mstore m' a v' := by rw [h1, h2]

theorem ipk_mod (a0 a1 a2 a3 b0 b1 b2 b3 : Int)
    (h : (a0 + 2^64*a1 + 2^128*a2 + 2^192*a3) % 2^256 = (b0 + 2^64*b1 + 2^128*b2 + 2^192*b3) % 2^256) :
    ipk a0 a1 a2 a3 = ipk b0 b1 b2 b3 := by
  unfold ipk; rw [h]

/-- Any literal below 2^256 is a word of its four digits. -/
theorem lit_ipk (n : Nat) (h : n < 2^256) :
    n = ipk (n % 2^64 : Nat) (n / 2^64 % 2^64 : Nat) (n / 2^128 % 2^64 : Nat) (n / 2^192 : Nat) := by
  rw [← pk_ipk _ _ _ _ (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide)) (by omega)]
  unfold pk; omega

theorem fin8_3 : ((3 : Fin 8) : Nat) = 3 := rfl
theorem fin8_4 : ((4 : Fin 8) : Nat) = 4 := rfl
theorem fin8_5 : ((5 : Fin 8) : Nat) = 5 := rfl
theorem fin8_6 : ((6 : Fin 8) : Nat) = 6 := rfl
theorem fin8_7 : ((7 : Fin 8) : Nat) = 7 := rfl

end MLDSA.KS.Inv
