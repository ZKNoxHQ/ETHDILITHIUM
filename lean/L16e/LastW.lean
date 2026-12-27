/- SPDX-License-Identifier: MIT
   L16e: the wirings of the last stage of s_inv (sring/inv.py `last`) and their kernel checks.

   Group g (< 16) of the last stage reads the extracted words E_{4g} .. E_{4g+3}. In the word G = (ΣE) >> 24 the
   half-step index of coefficient k = coefOf g b sits in byte b (a field byte: b = 7 t + 4 + s, t, s < 4), and in
   the word H the hint bit of the same coefficient sits in bit 0 of that byte. After the arithmetic of the bytes
   (`Xc`), the three masked products, the mask VMASK and the merge of two groups give the eight words VP_p; the 32
   stores put bits 1 .. 6 of the byte of coefficient k at bits 6 k .. 6 k + 5 of the 192 output bytes. -/
import L16e.Wire
import L16c.InvRun
set_option autoImplicit false

namespace L16e
open MLDSA.KS L16c

def slot (i : Nat) : Nat := SLOTs.getD i 0

/-- Field bytes of a group word. -/
def isF (b : Nat) : Bool := decide (4 ≤ b ∧ b ≤ 28 ∧ (b - 4) % 7 < 4)

/-- The coefficient whose field is byte b of group g. -/
def coefOf (g b : Nat) : Nat := 4 * g + slot ((b - 4) % 7) + 64 * ((b - 4) / 7)

/-- Bytes of an extracted word E_v with slot s: byte 7 (t + 1) + s holds lane t. -/
def isE (s b : Nat) : Bool := decide (7 + s ≤ b ∧ (b - 7 - s) % 7 = 0 ∧ (b - 7 - s) / 7 < 4)

def pat (P : Nat → Nat → Bt) : Wr := (List.range 256).map fun p => P (p / 8) (p % 8)

/-- Wiring of E_v: atom 8 (v + 64 t) + i is bit i of the field of coefficient v + 64 t. -/
def eW (v : Nat) : Wr :=
  pat fun b i => if isE (slotOf v) b && decide (i < 7) then .a (8 * (v + 64 * ((b - 7 - slotOf v) / 7)) + i) else .z

/-- Expected wiring of G (and of Xc): the seven low bits of each field byte. -/
def gW (g : Nat) : Wr := pat fun b i => if isF b && decide (i < 7) then .a (8 * coefOf g b + i) else .z

/-- Expected wiring of H: bit 0 of each field byte is the hint bit (atom 4096 + k) of its coefficient. -/
def hW (g : Nat) : Wr := pat fun b i => if isF b && decide (i = 0) then .a (4096 + coefOf g b) else .z

def idM : Wr := (List.range 256).map fun p => .a (4096 + p)

def GW (g : Nat) : Wr := shrW 24 (addW (addW (addW (eW (4 * g)) (eW (4 * g + 1))) (eW (4 * g + 2))) (eW (4 * g + 3)))
def srcW (g : Nat) : Wr := if g = 0 then idM else shrW (4 * g) idM
def HW (g : Nat) : Wr := andC (rv 14) (mulW SPREADc (andC (rv 13) (mulW R1c (andC (rv 12) (srcW g)))))

def chkG : Bool := (List.range 16).all fun g => GW g == gW g
def chkH : Bool := (List.range 16).all fun g => HW g == hW g

theorem chkG_ok : chkG = true := by decide +kernel
theorem chkH_ok : chkH = true := by decide +kernel

/-! The packing. -/

def rW (i g : Nat) : Wr := mulW (PMULTs.getD i 0) (andC (rv (21 + i)) (gW g))
def VW (g : Nat) : Wr := andC (rv 16) (addW (addW (rW 0 g) (rW 1 g)) (rW 2 g))
def VPW (p : Nat) : Wr := addW (VW (2 * p)) (shrW 24 (VW (2 * p + 1)))
def SW (n : Nat) : Wr := if n / 8 < 3 then shlW (168 - 56 * (n / 8)) (VPW (n % 8)) else VPW (n % 8)

/-- Store n (at 6 n) gives bytes 6 n .. 6 n + 5: byte e of it is byte 31 - e of the word. Bit i of output byte
    d = 6 n + e is bit (8 d + i) mod 6 + 1 of the field of coefficient (8 d + i) / 6. -/
def chkStore (n : Nat) (w : Wr) : Bool :=
  (List.range 6).all fun e => (List.range 8).all fun i =>
    w.getD (8 * (31 - e) + i) .z == .a (8 * ((8 * (6 * n + e) + i) / 6) + (8 * (6 * n + e) + i) % 6 + 1)

def chkS : Bool := (List.range 32).all fun n => chkStore n (SW n)

theorem chkS_ok : chkS = true := by decide +kernel

end L16e
