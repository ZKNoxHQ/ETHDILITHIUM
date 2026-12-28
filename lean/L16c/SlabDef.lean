/- SPDX-License-Identifier: MIT
   L16c: the checks of the key contract template (symbolic run of each class against L16a's `slabOut`). -/
import L16c.SlabT
import L16c.SpecE
set_option autoImplicit false

namespace L16c

/-- The residents of the key contract, top of the stack first: Z3, Z2, Z1, NPL = 10 NP, K = SK ONES, NP, LOU, HI. -/
def resVals : List Nat := [374144419156711147060143317175368453031918731001856, 5192296858534827628530496329220096,
  72057594037927936, 269599466671506397946670150870196306736371444225405724811036102492170,
  724300272556809796862982565622113918375317645924692132052912,
  26959946667150639794667015087019630673637144422540572481103610249217,
  226156397331686530174572778976999751769172690206716229728876773465682608128,
  26959946664012089301118093818256745248593362996910688820299764334592]

def resSt : List Ex := resVals.map .k

/-- Address of word idx = 8 u + c of row i, for t = 8 i + u. -/
def addrOf (c t : Nat) : Nat := 2048 * (t / 8) + 32 * (8 * (t % 8) + c)

/-- The stores of class c: aligned in the 8192 bytes of the output, of class c, each the expression of
    `slabOut` at its word, and the 32 words of the class all stored. -/
def stoOK (c : Nat) (sto : List (Nat × Ex)) : Bool :=
  sto.all (fun p => decide (p.1 % 32 = 0 ∧ p.1 < 8192 ∧ p.1 % 2048 / 32 % 8 = c) &&
    eqC p.2 (slabOutE (p.1 / 2048) (p.1 % 2048 / 32))) &&
  (List.range 32).all (fun t => sto.any (fun p => p.1 == addrOf c t))

def clsOK (c : Nat) : Bool :=
  match symRun ⟨resSt, []⟩ (slabCls c) with
  | some s => listEqC s.st resSt && stoOK c s.sto
  | none => false

def preOK : Bool :=
  match symRun ⟨[], []⟩ slabPre with
  | some s => listEqC s.st resSt && s.sto.isEmpty
  | none => false

end L16c
