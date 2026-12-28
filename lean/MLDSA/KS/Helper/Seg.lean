/- SPDX-License-Identifier: MIT
   Symbolic words as runs of rotated cells (computational part). -/
import MLDSA.KS.Evm4

namespace MLDSA.KS.Helper
open MLDSA.KS MLDSA.KS.Evm

inductive Form where
  | lin (m : Nat) (c : Bool)
  | and (a b : Form)
  | or (a b : Form)
  | xor (a b : Form)
  | not (a : Form)

def Form.beq : Form → Form → Bool
  | .lin m c, .lin n d => m == n && c == d
  | .and a b, .and c d => a.beq c && b.beq d
  | .or a b, .or c d => a.beq c && b.beq d
  | .xor a b, .xor c d => a.beq c && b.beq d
  | .not a, .not b => a.beq b
  | _, _ => false

abbrev Cell := Option Form

def Cell.beq : Cell → Cell → Bool
  | some f, some g => f.beq g
  | none, none => true
  | _, _ => false

/-- Number of 64-bit atom blocks. -/
def NB : Nat := 64
def repB : Nat → Nat
  | 0 => 0
  | n + 1 => 1 + 2 ^ 64 * repB n
def REPB : Nat := repB NB
/-- Rotate every 64-bit block of a mask left by d % 64. -/
def rotM (d m : Nat) : Nat :=
  let d := d % 64
  if d = 0 then m &&& (2 ^ (64 * NB) - 1) else
  ((m <<< d) &&& (REPB * (2 ^ 64 - 2 ^ d))) ||| ((m >>> (64 - d)) &&& (REPB * (2 ^ d - 1)))

def rotF (d : Nat) : Form → Form
  | .lin m c => .lin (rotM d m) c
  | .and a b => .and (rotF d a) (rotF d b)
  | .or a b => .or (rotF d a) (rotF d b)
  | .xor a b => .xor (rotF d a) (rotF d b)
  | .not a => .not (rotF d a)

def rotC (d : Nat) : Cell → Cell
  | some f => some (rotF d f)
  | none => none

def c0 : Cell := some (.lin 0 false)
def c1 : Cell := some (.lin 0 true)

def fnot : Form → Form
  | .lin m c => .lin m (!c)
  | .not a => a
  | a => .not a

def cnot : Cell → Cell
  | some f => some (fnot f)
  | none => none

def cxor (a b : Cell) : Cell :=
  match a, b with
  | some (.lin 0 false), b => b
  | some (.lin 0 true), b => cnot b
  | a, some (.lin 0 false) => a
  | a, some (.lin 0 true) => cnot a
  | some (.lin m c), some (.lin n d) => some (.lin (m ^^^ n) (c ^^ d))
  | some f, some g => some (.xor f g)
  | _, _ => none

def cand (a b : Cell) : Cell :=
  match a, b with
  | some (.lin 0 false), _ => c0
  | some (.lin 0 true), b => b
  | _, some (.lin 0 false) => c0
  | a, some (.lin 0 true) => a
  | some f, some g => some (.and f g)
  | _, _ => none

def cor (a b : Cell) : Cell :=
  match a, b with
  | some (.lin 0 true), _ => c1
  | some (.lin 0 false), b => b
  | _, some (.lin 0 true) => c1
  | a, some (.lin 0 false) => a
  | some f, some g => some (.or f g)
  | _, _ => none

def Cell.nz : Cell → Bool
  | some (.lin 0 false) => false
  | _ => true

def Cell.cst : Cell → Option Bool
  | some (.lin 0 c) => some c
  | _ => none

/-- A run: a length and the cell it holds at position 0 (the cell at position p is `rotC (K - p)`). -/
abbrev Seg := Nat × Cell
abbrev Word := List Seg

def K : Nat := 4096

/-- Join adjacent runs holding the same cell. -/
def mergeS : List Seg → List Seg
  | [] => []
  | (a, x) :: w =>
    match mergeS w with
    | (b, y) :: r => if x.beq y then (a + b, x) :: r else (a, x) :: (b, y) :: r
    | [] => [(a, x)]

/-- Combine two words run by run (fuel: number of runs produced). -/
def zipS (f : Cell → Cell → Cell) : Nat → List Seg → List Seg → List Seg
  | 0, _, _ => []
  | n + 1, (a, x) :: u, (b, y) :: v =>
    if a = b then (a, f x y) :: zipS f n u v
    else if a < b then (a, f x y) :: zipS f n u ((b - a, y) :: v)
    else (b, f x y) :: zipS f n ((a - b, x) :: u) v
  | _ + 1, _, _ => []

def zipW (f : Cell → Cell → Cell) (u v : Word) : Word := mergeS (zipS f 1024 u v)

def mapW (f : Cell → Cell) (u : Word) : Word := mergeS (u.map fun (n, c) => (n, f c))

/-- The first n positions. -/
def takeS (n : Nat) : List Seg → List Seg
  | [] => []
  | (a, x) :: w => if n = 0 then [] else if n < a then [(n, x)] else (a, x) :: takeS (n - a) w

/-- All but the first n positions. -/
def dropS (n : Nat) : List Seg → List Seg
  | [] => []
  | (a, x) :: w => if n = 0 then (a, x) :: w else if n < a then (a - n, x) :: w else dropS (n - a) w

/-- Rotate the cells of a run list by d. -/
def rotW (d : Nat) (w : List Seg) : List Seg := if d % 64 = 0 then w else w.map fun (a, x) => (a, rotC d x)

def zeroW (n : Nat) : List Seg := if n = 0 then [] else [(n, c0)]

def wshlS (n : Nat) (w : Word) : Word :=
  if n < 256 then mergeS (rotW (64 - n % 64) (dropS n w) ++ zeroW n) else [(256, c0)]
def wshrS (n : Nat) (w : Word) : Word :=
  if n < 256 then mergeS (zeroW n ++ rotW (n % 64) (takeS (256 - n) w)) else [(256, c0)]

def bitRuns (f : Nat → Bool) (n : Nat) : List Seg := (List.range n).map fun j => (1, if f j then c1 else c0)
def constW (v : Nat) : Word := mergeS (bitRuns (fun j => v.testBit (255 - j)) 256)

def Word.val? (w : Word) : Option Nat :=
  w.foldl (fun acc (n, c) => match acc, c.cst with
    | some v, some b => some (v * 2 ^ n + if b then 2 ^ n - 1 else 0)
    | _, _ => none) (some 0)

/-- OR of two words with no position where both may be nonzero. -/
def disjC (a b : Cell) : Option Cell := if a.nz && b.nz then none else some (if a.nz then a else b)
def disjS : Nat → List Seg → List Seg → Option (List Seg)
  | 0, _, _ => none
  | _ + 1, [], [] => some []
  | n + 1, (a, x) :: u, (b, y) :: v =>
    if a = b then (disjC x y).bind fun z => (disjS n u v).map ((a, z) :: ·)
    else if a < b then (disjC x y).bind fun z => (disjS n u ((b - a, y) :: v)).map ((a, z) :: ·)
    else (disjC x y).bind fun z => (disjS n ((a - b, x) :: u) v).map ((b, z) :: ·)
  | _ + 1, _, _ => none

def bitsOf (c : Nat) : List Nat := (List.range 256).filter fun k => c.testBit k

def shiftSum (w : Word) : List Nat → Option Word
  | [] => some [(256, c0)]
  | k :: ks => (shiftSum w ks).bind fun r => (disjS 1024 (wshlS k w) r).map mergeS

/-- Negation modulo 2^256 when a constant one is present: complement before the last constant one,
    unknown from it on. -/
def negAux : List Seg → List Seg × Bool
  | [] => ([], false)
  | (a, c) :: w =>
    let (r, found) := negAux w
    if found then ((a, cnot c) :: r, true)
    else if c.cst == some true && 0 < a then ((if a = 1 then [(1, none)] else [(a - 1, cnot c), (1, none)]) ++ r, true)
    else ((a, none) :: r, false)

def negW (s : Word) : Option Word :=
  let (r, found) := negAux s
  if found then some (mergeS r) else none

def mulC (w : Word) (c : Nat) : Option Word :=
  let bs := bitsOf c
  if bs.length ≤ 3 ∧ (bs.map (2 ^ ·)).sum = c then shiftSum w bs
  else
    let ms := bitsOf (2^256 - c)
    if c < 2^256 ∧ ms.length ≤ 3 ∧ (ms.map (2 ^ ·)).sum = 2^256 - c then (shiftSum w ms).bind negW else none

def mulS (a b : Word) : Option Word :=
  match a.val?, b.val? with
  | some x, some y => some (constW (x * y % 2^256))
  | some x, none => mulC b x
  | none, some y => mulC a y
  | none, none => none

def wordBeq (a b : Word) : Bool := a.length == b.length && (List.zipWith (fun (n, x) (m, y) => n == m && x.beq y) a b).all id

def addS (a b : Word) : Option Word :=
  match a.val?, b.val? with
  | some x, some y => some (constW ((x + y) % 2^256))
  | _, _ => if wordBeq a b && a.all (fun (_, c) => c.isSome) then some (wshlS 1 a) else (disjS 1024 a b).map mergeS

/-- Total length of a run list. -/
def wlen (w : List Seg) : Nat := (w.map Prod.fst).sum

structure SState where
  stack : List Word
  mem : List Seg

/-- What is known of the calldata: some 32-byte words, and the size. -/
structure SCtx where
  cdW : Nat → Option Word
  cdsize : Option Nat

def loadM (mem : List Seg) (a : Nat) : Word := mergeS (rotW (64 - (8 * a) % 64) (takeS 256 (dropS (8 * a) mem)))
def storeM (mem : List Seg) (a : Nat) (w : Word) : List Seg :=
  mergeS (takeS (8 * a) mem ++ rotW ((8 * a) % 64) w ++ dropS (8 * a + 256) mem)

def boolW (b : Bool) : Word := constW (if b then 1 else 0)

/-- Words of length 256 only. -/
def ok256 (w : Word) : Option Word := if wlen w = 256 then some w else none

def sStep (C : SCtx) (s : SState) (op : Op) : Option SState :=
  match op, s.stack with
  | .push _ v, st => if v < 2^256 then some ⟨constW v :: st, s.mem⟩ else none
  | .dup k, st => if 1 ≤ k ∧ k ≤ 16 then (st[k-1]?).map fun v => ⟨v :: st, s.mem⟩ else none
  | .swap k, a :: rest => if 1 ≤ k ∧ k ≤ 16 then (rest[k-1]?).map fun b => ⟨b :: rest.set (k-1) a, s.mem⟩ else none
  | .pop, _ :: st => some ⟨st, s.mem⟩
  | .add, a :: b :: st => ((addS a b).bind ok256).map fun r => ⟨r :: st, s.mem⟩
  | .mul, a :: b :: st => ((mulS a b).bind ok256).map fun r => ⟨r :: st, s.mem⟩
  | .sub, a :: b :: st => match a.val?, b.val? with
    | some x, some y => some ⟨constW (wsub x y) :: st, s.mem⟩
    | _, _ => none
  | .mod, a :: b :: st => match a.val?, b.val? with
    | some x, some y => some ⟨constW (wmod x y) :: st, s.mem⟩
    | _, _ => none
  | .and, a :: b :: st => (ok256 (zipW cand a b)).map fun r => ⟨r :: st, s.mem⟩
  | .or, a :: b :: st => (ok256 (zipW cor a b)).map fun r => ⟨r :: st, s.mem⟩
  | .xor, a :: b :: st => (ok256 (zipW cxor a b)).map fun r => ⟨r :: st, s.mem⟩
  | .shl, a :: b :: st => a.val?.bind fun n => (ok256 (wshlS n b)).map fun r => ⟨r :: st, s.mem⟩
  | .shr, a :: b :: st => a.val?.bind fun n => (ok256 (wshrS n b)).map fun r => ⟨r :: st, s.mem⟩
  | .cdl, a :: st => a.val?.bind fun x => (C.cdW x).map fun w => ⟨w :: st, s.mem⟩
  | .mload, a :: st => a.val?.bind fun x =>
      if 8 * x + 256 ≤ wlen s.mem then (ok256 (loadM s.mem x)).map fun r => ⟨r :: st, s.mem⟩ else none
  | .mstore, a :: b :: st => a.val?.bind fun x =>
      if 8 * x + 256 ≤ wlen s.mem then some ⟨st, storeM s.mem x b⟩ else none
  | .other 0x19, a :: st => some ⟨mapW cnot a :: st, s.mem⟩
  | .other 0x36, st => C.cdsize.bind fun n => if n < 2^256 then some ⟨constW n :: st, s.mem⟩ else none
  | .other 0x14, a :: b :: st => match a.val?, b.val? with
    | some x, some y => some ⟨boolW (x == y) :: st, s.mem⟩
    | _, _ => none
  | .other 0x10, a :: b :: st => match a.val?, b.val? with
    | some x, some y => some ⟨boolW (decide (x < y)) :: st, s.mem⟩
    | _, _ => none
  | .other 0x11, a :: b :: st => match a.val?, b.val? with
    | some x, some y => some ⟨boolW (decide (y < x)) :: st, s.mem⟩
    | _, _ => none
  | .other 0x15, a :: st => a.val?.map fun x => ⟨boolW (x == 0) :: st, s.mem⟩
  | _, _ => none

def sRun (C : SCtx) : List Op → SState → Option SState
  | [], s => some s
  | op :: P, s => (sStep C s op).bind (sRun C P)

end MLDSA.KS.Helper
