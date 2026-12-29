/- SPDX-License-Identifier: MIT
   L23d: one 27-byte window of `unpack` (the five sparse products of a byte-pair-swapped calldata word) and the
   9-byte tail window, on symbolic words (`L23d/Bits.lean`), checked by `decide`. -/
import L23d.Bits
set_option autoImplicit false

namespace L23d
open MLDSA.KS MLDSA.KS.Evm

def MB : Nat := 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
def MA : Nat := 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
def NN : Nat := 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff

/-- The byte-pair-swapped calldata word of a window (src = a, b = a + 2). -/
def wv (cd : Nat → UInt8) (a b : Nat) : Nat :=
  wadd (wand (cdword cd a) MB) (wand (cdword cd b) MA)

/-- One sparse product: mask, multiply modulo N, mask. -/
def tm (w M K O N : Nat) : Nat := wand (wmulmod (wand w M) K N) O

/-- The 54-bit fields of a window, three per 64-bit lane. -/
def grp (w N : Nat) : Nat :=
  wadd (tm w 0xffff00000000ffc0000000000fffc000000000000000000f0000000000000000
      0x400000004000000000000000000000000000000004000000000000100010000 0x30000003ff0000000000000000003ffc0f00000000000000000000ffff N)
    (wadd (tm w 0xffff0000000000000000000000000000000000000000ffc000ff00000000
        0x100000001000000000000000400000000001000000000000 0xffffc000000000000000000000000000000003fff0000000000030000 N)
      (wadd (tm w 0xf0000ff00000000003fff0000ffff000300000000000000000000
          0x40000000400000000000040001000000000000000010000000000 0x3fff0000000000000000000003c00000000ffffffc0000 N)
        (wadd (tm w 0xfff0000000ff03fff00000000000000000000000003f000000000000
            0x10000000100000004000000000000000000004000100 0x3fc00000000ffc0000fff0000000000000000003ff00000000000 N)
          (tm w 0x3f0000fc0000000000ffff0000fffcfff00000000000000000
            0x1000040000000000000000400000000040000000000000000001
            0x3fffc000000000000000003ffff000000003f0fffc00000000000000000000 N))))

/-- The four fields of the tail window, one per lane. -/
def tgrp (w N : Nat) : Nat :=
  wadd (tm w 0xff00fc00f000c000000000000000000000000000000000000000000000000000
      0x4000000000000000000100000000000000000004000000000000000000100 0x3000000000000000f000000000000003f00000000000000ff N)
    (tm w 0x3ff0fff3fffffff00000000000000000000000000000000000000000000
      0x10000000000000000000400000000000000000010000040000 0x3fffc000000000003fff0000000000003ffc0000000000003ff00 N)

/-! ### Symbolic counterparts -/

def addO (A B : List Nat) : Option (List Nat) :=
  if (addJ false A B).2 = false ∧ (addJ false A B).1.length = 256 then some (addJ false A B).1 else none

def tmL (W : List Nat) (M K O : Nat) : Option (List Nat) := (mmL K (andL W M)).map fun R => andL R O

def grpL (W : List Nat) : Option (List Nat) := do
  let t1 ← tmL W 0xffff00000000ffc0000000000fffc000000000000000000f0000000000000000
      0x400000004000000000000000000000000000000004000000000000100010000 0x30000003ff0000000000000000003ffc0f00000000000000000000ffff
  let t2 ← tmL W 0xffff0000000000000000000000000000000000000000ffc000ff00000000
        0x100000001000000000000000400000000001000000000000 0xffffc000000000000000000000000000000003fff0000000000030000
  let t3 ← tmL W 0xf0000ff00000000003fff0000ffff000300000000000000000000
          0x40000000400000000000040001000000000000000010000000000 0x3fff0000000000000000000003c00000000ffffffc0000
  let t4 ← tmL W 0xfff0000000ff03fff00000000000000000000000003f000000000000
            0x10000000100000004000000000000000000004000100 0x3fc00000000ffc0000fff0000000000000000003ff00000000000
  let t5 ← tmL W 0x3f0000fc0000000000ffff0000fffcfff00000000000000000
            0x1000040000000000000000400000000040000000000000000001
            0x3fffc000000000000000003ffff000000003f0fffc00000000000000000000
  let s4 ← addO t4 t5
  let s3 ← addO t3 s4
  let s2 ← addO t2 s3
  addO t1 s2

def tgrpL (W : List Nat) : Option (List Nat) := do
  let t1 ← tmL W 0xff00fc00f000c000000000000000000000000000000000000000000000000000
      0x4000000000000000000100000000000000000004000000000000000000100 0x3000000000000000f000000000000003f00000000000000ff
  let t2 ← tmL W 0x3ff0fff3fffffff00000000000000000000000000000000000000000000
      0x10000000000000000000400000000000000000010000040000 0x3fffc000000000003fff0000000000003ffc0000000000003ff00
  addO t1 t2

/-- The window word: cells of the calldata words at src and src + 2. -/
def wvL : Option (List Nat) := addO (andL (cdL 0) MB) (andL (cdL 2) MA)

def sel (s : Nat) : Nat := if s = 0 then 0 else if s = 1 then 8 else 4

/-- The expected cells of a window: lane l, slot s, bit t holds bit t of field l + sel s of the window (the
    window starts at bit 8 of the input, the byte after src). -/
def GE : List Nat := (List.range 256).map fun i =>
  if i % 64 < 54 then 8 + 18 * (i / 64 + sel (i % 64 / 18)) + i % 64 % 18 + 3 else 0

/-- The expected cells of the tail window (src − 1 is the base, so the window starts at bit 16). -/
def TE : List Nat := (List.range 256).map fun i => if i % 64 < 18 then 16 + 18 * (i / 64) + i % 64 + 3 else 0

theorem grp_check : wvL.bind grpL = some GE := by decide +kernel

theorem tgrp_check : wvL.bind tgrpL = some TE := by decide +kernel

end L23d
