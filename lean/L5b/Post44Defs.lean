/- SPDX-License-Identifier: MIT
   The UseHint and w1 stage of the ML-DSA-44 kernel (slab/pack44.py), the
   parts that run on abstract bits (MLDSA.KS.Bits):

   * preOK44: the mask load and the delta swaps put the hint of coefficient
     c at bit hpos c of the word they leave under the twelve registers;
   * postOK t: from the word X1 of octet t, whose byte b is a 7-bit value
     (variables 7b .. 7b + 6), the fold and the four pack rounds write the
     24 bytes [24t, 24t + 24): bit j of byte 24t + d is bit (8d + j) % 6 of
     the folded value fold(x) >> 1 of the byte of coefficient
     32t + (8d + j) / 6, checked by truth table over its 7 variables. -/
import MLDSA.KS.Inv.TailSpec
import L5b.Kernel44

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits MLDSA.KS.Inv

/-- The twelve registers of the stage, top first: m32, p0, p8, p16, p24, ones,
    c40, m16, ma, Ka, mb, Kb. -/
def regsV : List Nat :=
  [26959946660873538060741835960174461801791452538186943042387869433855,
   3423913226728131254108321623992517766173847292056932219471387477147648,
   876521786042401601051730335742084548140504906766574648184675194149797888,
   224389577226854809869242965949973644323969256132243109935276849702348259328,
   57443731770074831326526199283193252946936129569854236143430873523801154387968,
   454086624460063511464984254936031011189294057512315937409637584344757371137,
   18163464978402540458599370197441240447571762300492637496385503373790294845480,
   203265108395291496505549556707944483210694813007084746520428158,
   13269349541153024182693701678118579035027064644261052222650470891646,
   13479973333575319897379179469676406055547738562749128887909459558400,
   685078933332744773450303443654447114949599690752,
   696898287454082011858617423688394887659520]

def regsA : List AW := regsV.map ofNatW

/-- Byte k of a lane holding word k of an octet: SLOT / 8 of pack44.py. -/
def slotT (k : Nat) : Nat := [24, 0, 32, 8, 40, 16, 56, 48].getD k 0
def phaseT (t : Nat) : Nat := [0, 4, 2, 6, 1, 5, 3, 7].getD t 0

/-- Position of the hint of coefficient c in the permuted mask. -/
def hpos (c : Nat) : Nat := 64 * rho (c % 4) + slotT (c / 4 % 8) + phaseT (c / 32)

/-- Byte of the octet word that holds coefficient c (lane rho, byte slot / 8). -/
def byteOf (c : Nat) : Nat := 8 * rho (c % 4) + slotT (c / 4 % 8) / 8

/-! Abstract inputs. -/

/-- The octet word X1: byte b holds a 7-bit value, variables 7b .. 7b + 6. -/
def X1A : AW := (List.range 256).map fun i => if i % 8 = 7 then ff else .var (7 * (i / 8) + i % 8)

def HA : AW := varW 65

def amem0 : Nat → List BE := unknownByte

def cdNone : Nat → Option AW := fun _ => none

def postA (P : List Op) : AR := arun cdNone P (.run ⟨X1A :: regsA ++ [HA], amem0⟩)

/-! Truth tables over seven variables. -/

def pat7 (i : Nat) : Nat := ((List.range 128).filter fun a => a.testBit i).foldl (fun acc a => acc + 2^a) 0

def evalTT7 (vs : List Nat) : BE → Option Nat
  | .lit b => some (if b then 2^128 - 1 else 0)
  | .var n => (pos vs n).map pat7
  | .xor a b => match evalTT7 vs a, evalTT7 vs b with
    | some x, some y => some (x ^^^ y)
    | _, _ => none
  | .and a b => match evalTT7 vs a, evalTT7 vs b with
    | some x, some y => some (x &&& y)
    | _, _ => none
  | .or a b => match evalTT7 vs a, evalTT7 vs b with
    | some x, some y => some (x ||| y)
    | _, _ => none

def vars7 (b : Nat) : List Nat := (List.range 7).map fun i => 7 * b + i

/-- The fold of slab/pack44.py and of correctCell 44 on x = (v xor h) + 1. -/
def fold44 (x : Nat) : Nat := (x ^^^ ((((x + 40) &&& 128) * 11) >>> 4)) >>> 1

/-- Truth table of bit u of fold44. -/
def expTT44 (u : Nat) : Nat := ((List.range 128).filter fun a => (fold44 a).testBit u).foldl (fun acc a => acc + 2^a) 0

def bitOK (t : Nat) (m : Nat → List BE) (d j : Nat) : Bool :=
  let sb := 8 * d + j
  evalTT7 (vars7 (byteOf (32 * t + sb / 6))) ((m (24 * t + d)).getD j ff) == some (expTT44 (sb % 6))

def postOK (t : Nat) (P : List Op) : Bool :=
  match postA P with
  | .run s => (s.stack == regsA ++ [HA]) &&
      (List.range 24).all fun d => ((s.mem (24 * t + d)).length == 8) && (List.range 8).all fun j => bitOK t s.mem d j
  | _ => false

/-! The permutation of the mask. -/

def preA44 : AR := arun cdA0 stPre (.run ⟨[], amem0⟩)

def preOK44 : Bool :=
  match preA44 with
  | .run s => (s.stack.length == 13) && (s.stack.take 12 == regsA) && ((s.stack.getD 12 []).length == 256) &&
      (List.range 256).all fun c => xorMask ((s.stack.getD 12 []).getD (hpos c) ff) == some (2 ^ c)
  | _ => false

end MLDSA.KS.L5b
