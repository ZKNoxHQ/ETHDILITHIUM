/- SPDX-License-Identifier: MIT
   The inverse kernel of ML-DSA-44 inlined in DFQ44X2 (tail/kernels.py,
   inverse_inline(44, rows, pack=True)): its op list and its bytes.

   The transform is the one of the 65 kernel (MLDSA.KS.Inv: preOps and the
   eight column segments) except its last five instructions: instead of
   leaving the column words (2, 3) and (2, 5) on the stack, it stores them at
   856 and 1368 (fin44). The UseHint and w1 stage of slab/pack44.py follows
   (Inv44Data). The rows are read where the three key contracts of DFQ44X2
   return them (rows44). -/
import MLDSA.KS.Inv.InlineInv
import L5b.Inv44Data

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

def last5 : List Op := [.dup 2, .dup 2, .sub, .swap 2, .add]

def colPre : List Op := colOpsAll.take (colOpsAll.length - 5)

set_option maxRecDepth 100000 in
theorem colOps_split : colOpsAll = colPre ++ last5 := by decide +kernel

/-- The end of the 44 transform: both column words go to memory. -/
def fin44 : List Op := [.dup 1, .dup 3, .add, .push 2 856, .mstore, .sub, .push 2 1368, .mstore]

def octOps (t : Nat) : List Op :=
  match t with
  | 0 => gath0 ++ hnt0 ++ post0
  | 1 => gath1 ++ hnt1 ++ post1
  | 2 => gath2 ++ hnt2 ++ post2
  | 3 => gath3 ++ hnt3 ++ post3
  | 4 => gath4 ++ hnt4 ++ post4
  | 5 => gath5 ++ hnt5 ++ post5
  | 6 => gath6 ++ hnt6 ++ post6
  | _ => gath7 ++ hnt7 ++ post7

/-- The stage without its RETURN. -/
def stBody : List Op :=
  stPre ++ octOps 0 ++ octOps 1 ++ octOps 2 ++ octOps 3 ++ octOps 4 ++ octOps 5 ++ octOps 6 ++ octOps 7

/-- The 44 kernel in calldata form, without its RETURN. -/
def body44 : List Op := ((preOps ++ colPre) ++ fin44) ++ stBody

/-- Row word n in DFQ44X2: three key contracts of 22, 21 and 21 quartets,
    whose outputs start at zs + 32, zs + 3024 and zs + 5880. -/
def rows44 (zs n : Nat) : Nat :=
  if n < 22 then zs + 32 + 32 * n
  else if n < 43 then zs + 3024 + 32 * (n - 22)
  else zs + 5880 + 32 * (n - 43)

def rowF44 (zs a : Nat) : Nat := if a = 2072 then 2072 else rows44 zs ((a - 24) / 32)

def inl44 (zs : Nat) : List Op := inl (rowF44 zs) body44

set_option maxRecDepth 100000 in
theorem inl44_bytesB : eqNL ((assemble (inl44 3328)).map UInt8.toNat) inlB44 = true := by decide +kernel

theorem inl44_bytes : (assemble (inl44 3328)).map UInt8.toNat = inlB44 := eqNL_eq _ _ inl44_bytesB

end MLDSA.KS.L5b
