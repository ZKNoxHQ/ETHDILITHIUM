/- SPDX-License-Identifier: MIT
   L12e: the abstract run of the NTT body of the generic ML-DSA-65 forward kernel and the checks on its final
   state (definitions; decided in Decide.lean).

   Initial state `s0`: KS's 64 input variables (`inVar`: the lifts left by the response decoder or the challenge
   lift, meaning the unit PB^n), the 64 input words at 32 (n + 1) (words 32 and 33 with KS's phase correction
   DELTA), an empty stack, no store yet.

   Output layout (`storeAddr`, `outPos`): coefficient k is stored by an MSTORE at storeAddr k, so that its 8
   big-endian bytes land at memory outPos k + 8, i.e. at offset outPos k of the returned 3080 bytes from 8:
   outPos (4n + l) = 48 n + 24, 48, 16, 40 for l = 0, 1, 2, 3; every other returned byte is zero.

   Final checks: every residue store is the coefficient of its address (`dotsOK`, L6e's `slotDotOK` against the
   six first stages `gtab 6` and the last two `tco`), and the last writer of every returned byte is the residue
   store of its slot, or a residue store that leaves it zero (`bytesOK`). -/
import L12e.Abs
import L12e.Code
import MLDSA.KS.Fwd.Body0

set_option autoImplicit false

namespace L12e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Fwd

def inG (n : Nat) : GV := if n = 32 ∨ n = 33 then .linD ⟨0, [(n, 1)]⟩ else .lin ⟨0, [(n, 1)]⟩

def s0 : AS := ⟨(List.range 64).map inVar, [], (List.range 64).map fun n => (32 * (n + 1), inG n), []⟩

def laneOff : List Nat := [24, 48, 16, 40]

/-- Offset of coefficient k in the returned bytes. -/
def outPos (k : Nat) : Nat := 48 * (k / 4) + laneOff.getD (k % 4) 0

/-- Address of the MSTORE of coefficient k. -/
def storeAddr (k : Nat) : Nat := outPos k - 16

/-- The coefficient whose 8 bytes contain offset i, if any. -/
def slotOf (i : Nat) : Option Nat :=
  if 16 ≤ i % 48 ∧ i % 48 < 24 then some (4 * (i / 48) + 2)
  else if 24 ≤ i % 48 ∧ i % 48 < 32 then some (4 * (i / 48))
  else if 40 ≤ i % 48 then some (4 * (i / 48) + 3)
  else if i % 48 < 8 ∧ 48 ≤ i then some (4 * (i / 48 - 1) + 1)
  else none

/-- The coefficient stored by an MSTORE at a. -/
def kOf (a : Nat) : Option Nat := slotOf (a + 16)

def dotsOK (s : AS) : Bool :=
  s.out.all fun e => match e.2 with
    | none => true
    | some d => match kOf e.1 with
      | some k => decide (k < 256) && L6e.slotDotOK s.vars (k / 4) (k % 4) d
      | none => false

def byteOK (s : AS) (i : Nat) : Bool :=
  match lastW s.out (i + 8) with
  | some (a, some _) => match slotOf i with
    | some k => decide (a + 16 = outPos k)
    | none => decide (i + 8 + 3 ≤ a + 31)
  | _ => false

/-- Bytes [385 j, 385 j + 385) (eight chunks cover the 3080 returned bytes). -/
def bytesOKr (s : AS) (j : Nat) : Bool := (List.range' (385 * j) 385).all (byteOK s)

/-- The cuts of the abstract run: the states after the parts [0, c) are materialized (L12e/St*.lean). -/
def cuts : List Nat := [8, 15, 22, 29]

/-- Parts [i, j) of the body. -/
def seg (i j : Nat) : List (List Op) := (bodyParts65.drop i).take (j - i)


/-- **The 3080 bytes returned by the kernel** for the coefficients y: coefficient k as 8 big-endian bytes at
    `outPos k`, zero elsewhere. -/
def fwdOut (y : Nat → Nat) : List Nat :=
  (List.range 3080).map fun i => match slotOf i with
    | some k => y k / 256 ^ (outPos k + 7 - i) % 256
    | none => 0

end L12e
