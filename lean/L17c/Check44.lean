/- SPDX-License-Identifier: MIT
   L17c: the constants of the ML-DSA-44 phase tail and the finite checks of one octet.

   The twelve registers pushed by the phase tail (bytes 20132..20465 of tests/generic/matrix44.hex; the split of
   `mphase44` into these pushes is checked against the image in L17c/Phase44.lean) are named here. The octet theorem
   `octet_bits`: for any eight values v_k in [1, 88] packed as `fld v`, bit 8(31 − b) + j of the word that one octet
   stores (b < 6, j < 8: big-endian byte b, bit j) is bit (8b + j) mod 6 of `cc (v ((8b + j) / 6))`, the corrected
   six-bit w1 value of coefficient (8b + j) / 6 (`cc` is the 44 branch of nist-lean's `correctCell` after its
   increment). The proof splits the three products by `topwin`; the per-field windows, their low parts and the bit
   tables are finite checks over v in [1, 88] (`decide`). -/
import L17c.Win44
import MLDSA.Hint
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

def LO32 : Nat := 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff
def HI7 : Nat := 0x7f000000000000007f000000000000007f000000000000007f00000000
def LO7 : Nat := 0x7f000000000000007f000000000000007f000000000000007f00
def MASK0 : Nat := 0x7e00007e00000000060000060000000060000060000000007e00007e00
def MULT0 : Nat := 0x800000000000000000000800000000200000000000000000000200
def MASK1 : Nat := 0x78000078000000001e00001e000000000000000000
def MULT1 : Nat := 0x8000000000000000020000000000000000000
def WRAP : Nat := 0x580000000000000001800400000000000016000000000000000160
def F128 : Nat := 0x8000008000000000800000800000000080000080000000008000008000
def F40 : Nat := 0x2800002800000000280000280000000028000028000000002800002800
def FLAGS : Nat := 0x100000100000000010000010000000001000001000000000100000100
def SPR : Nat := 0x20000002000000008000000800000000400000040000000100000010

def MX0 : List Nat := [0x2c00000000b00000000000000000000b00000000000, 0xc000000000000000000000000000000000000000000, 0x8000000000000000000008000000000000000000000000000, 0x0, 0x2c00000000b00000000000000000000b00000, 0xc000000000000000000000000000000000000, 0x8000000000000000000008000000000000000000000, 0x0]
def MX1 : List Nat := [0x0, 0x0, 0x3c0000000000000000000000000000000000000000000, 0x0, 0x0, 0x0, 0x3c0000000000000000000000000000000000000, 0x0]
def MXC : List Nat := [0xc0020000000000000b0000000000000000b00000000000, 0xb0000000000000000000000000000000000000000000, 0xb0000000000000000b000000000000000000000000000, 0x0, 0xc0020000000000000b0000000000000000b00000, 0xb0000000000000000000000000000000000000, 0xb0000000000000000b000000000000000000000, 0x0]
def FMl : List Nat := [0x3f0000000000, 0xc00f00000000, 0xf003000000, 0xfc000000, 0x3f0000, 0xc00f00, 0xf003, 0xfc]
def mu0l : List Nat := [126, 6, 96, 126, 126, 6, 96, 126]
def mu1l : List Nat := [0, 120, 30, 0, 0, 120, 30, 0]


def mu0 (k : Nat) : Nat := mu0l.getD k 0
def mu1 (k : Nat) : Nat := mu1l.getD k 0
def FM (k : Nat) : Nat := FMl.getD k 0

/-- The corrected w1 value of an incremented cell v in [1, 88] (nist-lean `correctCell` 44, after `+ 1`). -/
def cc (v : Nat) : Nat := (v ^^^ ((((v + 40) &&& 128) * 11) >>> 4)) >>> 1

theorem cc_correct (cell : Nat) (h : Bool) : correctCell 44 cell h = cc ((cell ^^^ h.toNat) + 1) := by
  unfold correctCell cc; simp

/-! ### Field forms of the registers -/

theorem byt_mu0 : Byt mu0 := by unfold Byt; decide
theorem byt_mu1 : Byt mu1 := by unfold Byt; decide
theorem mask0_fld : MASK0 = fld mu0 := by decide +kernel
theorem mask1_fld : MASK1 = fld mu1 := by decide +kernel
theorem f40_fld : F40 = fld (fun _ => 40) := by decide +kernel
theorem f128_fld : F128 = fld (fun _ => 128) := by decide +kernel
theorem flags_fld : FLAGS = fld (fun _ => 1) := by decide +kernel

/-- The hint spread: bit k of the hint byte at the low bit of field k. -/
theorem spread_fld : ∀ b, b < 256 → wand FLAGS (wmul SPR b) = fld (fun k => b / 2^k % 2) := by decide +kernel

theorem fm_disj' : ∀ i, i < 8 → ∀ j, j < 8 → i = j ∨ FM i &&& FM j = 0 := by decide +kernel

theorem fm_disj : ∀ i j, i < 8 → j < 8 → i ≠ j → FM i &&& FM j = 0 := fun i j hi hj hij =>
  (fm_disj' i hi j hj).resolve_left hij

/-! ### Finite checks over v in [1, 88] -/

theorem low0 : ∀ k, k < 8 → ∀ v, v < 89 → 1 ≤ v → tm MULT0 k (mu0 k &&& v) % 2^208 ≤ MX0.getD k 0 := by
  decide +kernel
theorem low1 : ∀ k, k < 8 → ∀ v, v < 89 → 1 ≤ v → tm MULT1 k (mu1 k &&& v) % 2^208 ≤ MX1.getD k 0 := by
  decide +kernel
theorem lowc : ∀ k, k < 8 → ∀ v, v < 89 → 1 ≤ v → tm WRAP k (128 &&& (40 + v)) % 2^208 ≤ MXC.getD k 0 := by
  decide +kernel
theorem mx_sum : S8 (fun k => MX0.getD k 0) < 2^208 ∧ S8 (fun k => MX1.getD k 0) < 2^208 ∧
    S8 (fun k => MXC.getD k 0) < 2^208 := by decide +kernel

theorem sup0 : ∀ k, k < 8 → ∀ v, v < 89 → 1 ≤ v → hw MULT0 k (mu0 k &&& v) &&& FM k = hw MULT0 k (mu0 k &&& v) := by
  decide +kernel
theorem sup1 : ∀ k, k < 8 → ∀ v, v < 89 → 1 ≤ v → hw MULT1 k (mu1 k &&& v) &&& FM k = hw MULT1 k (mu1 k &&& v) := by
  decide +kernel
theorem supc : ∀ k, k < 8 → ∀ v, v < 89 → 1 ≤ v →
    hw WRAP k (128 &&& (40 + v)) &&& FM k = hw WRAP k (128 &&& (40 + v)) := by
  decide +kernel

theorem fm_bit : ∀ b, b < 6 → ∀ j, j < 8 → (FM ((8 * b + j) / 6)).testBit (8 * (5 - b) + j) = true := by
  decide +kernel

/-- **The bit table**: the three windows of field k = (8b + j)/6 XOR to the w1 bits of `cc v`. -/
theorem table : ∀ b, b < 6 → ∀ j, j < 8 → ∀ v, v < 89 → 1 ≤ v →
    (hw MULT1 ((8 * b + j) / 6) (mu1 ((8 * b + j) / 6) &&& v) ^^^ hw WRAP ((8 * b + j) / 6) (128 &&& (40 + v)) ^^^
      hw MULT0 ((8 * b + j) / 6) (mu0 ((8 * b + j) / 6) &&& v)).testBit (8 * (5 - b) + j) =
    (cc v).testBit ((8 * b + j) % 6) := by
  decide +kernel

end L17c
