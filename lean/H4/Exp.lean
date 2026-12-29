/- SPDX-License-Identifier: MIT
   What each word of a pass must hold, bit by bit, as sources of Seg.lean.

   Bit 4 z + k of the word of lane i is bit z of lane i of state k. The layouts are the ones of
   hinted/helper.py: the hint in the calldata, the last block of the transcript in memory, the blocks of
   mu || w1 with w1 in the calldata, the states in the 25 words at `A`. -/
import H4.Seg
set_option autoImplicit false

namespace MLDSA.KS.H4

/-- The hint: bit z of lane i of the state k = 1, 2, 3. A word of the hint, from its start, and a bit. -/
def hw (i k z : Nat) : Nat × Nat :=
  if i < 24 then
    if i % 4 < 3 then (96 * (i / 4) + 32 * (i % 4), 4 * z + k) else (96 * (i / 4) + 32 * (k - 1), 4 * z)
  else (568, if z < 16 then 4 * z + 64 * (k - 1) else 4 * z + k - 64)

/-- The same as a byte of the 600 and a bit of it. -/
def hb (i k z : Nat) : Nat × Nat := ((hw i k z).1 + 31 - (hw i k z).2 / 8, (hw i k z).2 % 8)

/-- Addresses of one pass. `at` hint and `w` w1 in the calldata; `A` states, `K` kept words of the hint, `U` last
    block of the transcript in memory. -/
structure Lay where
  hint : Nat
  w1 : Nat
  A : Nat
  K : Nat
  U : Nat
  seed : Nat
  /-- lanes of mu || w1, and its blocks. -/
  lanes : Nat
  blocks : Nat

/-- Where the word of lane i is kept, for the lanes that the hint gives in pieces. -/
def slot (l : Lay) (i : Nat) : Nat := l.K + 32 * (i / 4) + if i = 24 then 32 else 0

def hCd (l : Lay) (i k z : Nat) : List Nat := [sCd (l.hint + (hb i k z).1) (hb i k z).2]

/-- The hint once its pieces are kept in memory. -/
def hKept (l : Lay) (i k z : Nat) : List Nat :=
  if i % 4 = 3 ∨ i = 24 then [sMemW (slot l i) (4 * z + k)] else hCd l i k z

def sA (l : Lay) (i k z : Nat) : List Nat := [sMemW (l.A + 32 * i) (4 * z + k)]

/-- Bit z of a padding: 0x1f in the low byte of the lane, 0x80 in the high one. -/
def pad (first last : Bool) (z : Nat) : List Nat :=
  (if first && decide (z < 5) then [0] else []) ++ (if last && decide (z = 63) then [0] else [])

/-- Bit z of lane i of block b (from 1) of mu || w1, without the lanes of mu. -/
def msg (l : Lay) (b i z : Nat) : List Nat :=
  if i < 17 then
    let m := 17 * (b - 1) + i
    if m < 8 then [] else if m < l.lanes then [sCd (l.w1 + 8 * (m - 8) + z / 8) (z % 8)]
    else pad (m == l.lanes) (m == 17 * l.blocks - 1) z
  else []

/-- The transcript block in state 0. -/
def trB (l : Lay) (i z : Nat) : List Nat :=
  if i < 16 then [sMem (l.U + 8 * i + z / 8) (z % 8)] else if i = 16 then pad false true z else []

/-- The 64 bytes of the seed in state 3, padded. -/
def seedB (l : Lay) (i z : Nat) : List Nat :=
  if i < 8 then [sCd (l.seed + 8 * i + z / 8) (z % 8)] else if i < 17 then pad (i == 8) (i == 16) z else []

/-- Word of lane i after a function of the state and the bit. -/
def wordE (f : Nat → Nat → List Nat) (p : Nat) : List Nat := f (p % 4) (p / 4)

/-- Words of lanes 0 .. 24 at A. -/
def lanesG (l : Lay) (f : Nat → Nat → Nat → List Nat) : List Goal :=
  (List.range 25).map fun i => ⟨l.A + 32 * i, wordE (f i)⟩

def keptG (l : Lay) : List Goal :=
  [3, 7, 11, 15, 19, 23, 24].map fun i => ⟨slot l i, wordE fun k z => if k = 0 then [] else hCd l i k z⟩

/-- 32 bytes of the squeezed state k at `a`, from byte 8 g on: the first `n` lanes, then zeros. -/
def outG (l : Lay) (a g n : Nat) : Goal :=
  ⟨a, fun p => let y := 31 - p / 8
    if g + y / 8 < n then sA l (g + y / 8) 3 (8 * (y % 8) + p % 8) else []⟩

end MLDSA.KS.H4
