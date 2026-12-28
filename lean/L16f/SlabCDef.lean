/- SPDX-License-Identifier: MIT
   L16f: the checks of the compact key contract template: the residents, the path of each class (symbolic run
   along the jumps to L16a's `slabOut`, with L16c's `stoOK`), the addresses of the paths, and the end. -/
import L16f.SlabCT
import L16c.SlabDef
set_option autoImplicit false

namespace L16f
open MLDSA.KS.Evm MLDSA.KS.Deep L16c

/-- Class c along its path: from the residents, back to the residents, with the 32 stores of `slabOut`. -/
def clsOKC (c : Nat) : Bool :=
  match symRunJ slabCAtoms slabCJD ⟨resSt, []⟩ (clsPath c) with
  | some s => listEqC s.st resSt && stoOK c s.sto
  | none => false

/-- The path of class c starts at its first atom and ends at the first atom of class c + 1. -/
def layOKC (c : Nat) : Bool := layJ slabCAtoms slabCJD (clsPc c) (clsPath c) == some (clsPc (c + 1))

/-- The residents (atom 0, from pc 0), and the end: PUSH2 8192, PUSH0 at clsPc 8, then RETURN. -/
def preOKC : Bool :=
  (match symRun ⟨[], []⟩ (slabCAtoms.getD 0 []) with
   | some s => listEqC s.st resSt && s.sto.isEmpty
   | none => false) &&
  layJ slabCAtoms slabCJD 0 [.seg 0] == some (clsPc 0) && offs slabCAtoms 0 == 0

def endOKC : Bool :=
  offs slabCAtoms kEnd == clsPc 8 && offs slabCAtoms kRet == clsPc 8 + 4 &&
  (match slabCAtoms.getD kEnd [] with
   | [.d (.op (.push 2 8192)), .d (.op (.push 0 0))] => true
   | _ => false) &&
  (match slabCAtoms.getD kRet [] with
   | [.d (.op .ret)] => true
   | _ => false)

end L16f
