/- SPDX-License-Identifier: MIT
   L12d: the phase tail `mphase` of the generic ML-DSA-65 matrix kernel by abstract execution, as KS's tail
   (MLDSA/KS/Inv/TailBits.lean). The two tails compute the same function with the same memory layout; they differ
   in where the eight masks live (pushed once at the start in `mphase`), in the calldata offset of the hint mask
   (0x4830 instead of 2072), and in the start state (all 64 column words in memory, three dead stack words).

   Inputs: word 8c + j is the column word (c, j); 64 the hint mask; 65 and 66 the two dead stack words; 67 the
   permuted mask (phase 2). Unknown memory bytes are variables from 2^20 on. -/
import MLDSA.KS.Inv.TailBits
import L12c.Tail65
set_option autoImplicit false

namespace L12d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits MLDSA.KS.Inv L12c

/-- The register z4 of the matrix kernel's header, the top of the stack when `mphase` starts. -/
def z4c : Nat := 0x44e62f00000000000000000000000000011f13

/-- Abstract memory at the start of `mphase`: all 64 column words at `slotAddr j c`. -/
def mem0P (x : Nat) : List BE :=
  if 24 ≤ x ∧ x < 2072 then
    let j := (x - 24) / 256
    let c := (x - 24) % 256 / 32
    let b := (x - 24) % 32
    (List.range 8).map fun t => .var (256 * (8 * c + j) + 8 * (31 - b) + t)
  else unknownByte x

def stack0P : List AW := [ofNatW z4c, varW 65, varW 66]

/-- The hint mask: the calldata word at 0x4830. -/
def maskOff : Nat := 0x4830

def cdP (n : Nat) : Option AW := if n = maskOff then some (varW 64) else none

/-! Phase 1: the nine constants and the hint mask permutation (four delta swaps). -/

def phPre : List Op := mphase.take 51
def phPost : List Op := mphase.drop 51

def preP : AR := arun cdP phPre (.run ⟨stack0P, mem0P⟩)

def preOKP : Bool :=
  match preP with
  | .run s =>
    (s.stack.length == 13) && (s.stack.tail.all noP) &&
    (((s.stack.headD []).length == 256) &&
    (List.range 256).all fun i => xorMask ((s.stack.headD []).getD i ff) == some (2 ^ piOf i))
  | _ => false

/-! Phase 2: cells, hint, increment, packing, with the permuted mask as word 67. -/

def postInitP : AR :=
  match preP with
  | .run s => .run ⟨varW 67 :: s.stack.tail, s.mem⟩
  | r => r

def postP : AR := arun cdP phPost postInitP

def bytesOKP (b0 n : Nat) : Bool :=
  match postP with
  | .ret out => (out.length == 128) && (List.range n).all fun d =>
      ((out.getD (b0 + d) []).length == 8) && (List.range 8).all fun t =>
        evalTT (vars6 (2 * (b0 + d) + t / 4)) ((out.getD (b0 + d) []).getD t ff) == some (expTT (t % 4))
  | _ => false

end L12d
