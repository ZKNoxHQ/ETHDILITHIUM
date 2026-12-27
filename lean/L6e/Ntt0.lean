/- SPDX-License-Identifier: MIT
   L6e: the abstract run of one turn of the loop over t1 in mode 1 (nttFwWire inlined, pc 6947 to the
   loop head 6932) and the checks on its final state (definitions; decided in NttCheck.lean).

   Initial abstract state `a0`:
   * 64 input variables, one per group of 5 bytes of the polynomial of t1 in calldata; lane i of
     variable n is 8192 · (field i of the group n), in [0, 8192 · 1023], meaning the unit PB^n;
   * the stack (16 words from the top): 0x140, the destination d (sym 1), the counter i (sym 2), two
     opaque words (sym 3, sym 4), the calldata pointer cp (sym 0), 0xb60, nine opaque words (sym 7..15);
   * memory: the 80 words of the table _TW_WIRE at 0x160.

   Final checks (`finalOK`): the stack is `stk1` (d + 1056, i + 1, cp + 320, the rest unchanged); the
   word at d is 32; the word at d + 32 + 32 m holds eight 32-bit slots, slot j a residue
   (Σ_l e_l · f(lane l) + ec) mod q whose coefficients are those of output 8 m + j of Noble's forward
   NTT (`slotDotOK`, against `gtab 6` and the last two stages, `tco`). -/
import L6e.Code
import MLDSA.KS.Fwd.Stages

set_option autoImplicit false

namespace L6e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Wire MLDSA.KS.Fwd

/-- Opaque words sym s, sym (s+1), …: `n` of them. -/
def symsFrom : Nat → Nat → List AW
  | _, 0 => []
  | s, n + 1 => .sym s 0 :: symsFrom (s + 1) n

def inVarW (n : Nat) : Var := ⟨0, 8192 * 1023, PB ^ n, 1, 0⟩

def stk0 : List AW :=
  [.const 0x140, .sym 1 0, .sym 2 0, .sym 3 0, .sym 4 0, .sym 0 0, .const 0xb60] ++ symsFrom 7 9

def stk1 : List AW :=
  [.const 0x140, .sym 1 1056, .sym 2 1, .sym 3 0, .sym 4 0, .sym 0 320, .const 0xb60] ++ symsFrom 7 9

def tabMem : List (Nat × AW) := (List.range 80).map fun j => (0x160 + 32 * j, .const (twWords.getD j 0))

def a0 : AT := ⟨(List.range 64).map inVarW, stk0, tabMem, []⟩

/-- The coefficient of V l in output r of the last two stages of quartet n (`fy0` … `fy3`). -/
def tco (r l n : Nat) : Int :=
  let c6 : Int := ((w6 n : Nat) : Int)
  let ca : Int := ((wa n : Nat) : Int)
  let cb : Int := ((wb n : Nat) : Int)
  match r, l with
  | 0, 0 => 1 | 0, 1 => ca | 0, 2 => c6 | 0, 3 => c6 * ca
  | 1, 0 => 1 | 1, 1 => -ca | 1, 2 => c6 | 1, 3 => -(c6 * ca)
  | 2, 0 => 1 | 2, 1 => cb | 2, 2 => -c6 | 2, 3 => -(c6 * cb)
  | 3, 0 => 1 | 3, 1 => -cb | 3, 2 => -c6 | 3, 3 => c6 * cb
  | _, _ => 0

/-- Slot of output r of quartet n: with σ = e0 mod q, σ · (meaning of f) is row n of the six first
    stages digit by digit, e_l ≡ tco r l n · σ, and the constant part vanishes modulo q. -/
def slotDotOK (Γ : List Var) (n r : Nat) (d : Dot) : Bool :=
  let M := meanP Γ d.f.t
  let σ := (d.e0 % 8380417).toNat
  let k := d.f.c + M.2.2
  scopedT Γ.length d.f.t && decide (M.2.1 < PB) && congP 64 σ M.1 ((gtab 6).getD n 0) &&
    decide ((d.e0 - tco r 0 n * σ) % 8380417 = 0) && decide ((d.e1 - tco r 1 n * σ) % 8380417 = 0) &&
    decide ((d.e2 - tco r 2 n * σ) % 8380417 = 0) && decide ((d.e3 - tco r 3 n * σ) % 8380417 = 0) &&
    decide ((d.e0 * k + d.e1 * k + d.e2 * k + d.e3 * k + d.ec) % 8380417 = 0)

def slotOK (Γ : List Var) (m : Nat) (S : List (Option Dot)) (j : Nat) : Bool :=
  match S[j]? with
  | some (some d) => slotDotOK Γ ((8 * m + j) / 4) ((8 * m + j) % 4) d
  | _ => false

def wordOK (s : AT) (m : Nat) : Bool :=
  match s.smem.lookup (32 + 32 * m) with
  | some (.pk S) => decide (S.length = 8) && (List.range 8).all (slotOK s.vars m S)
  | _ => false

def finalOK (s : AT) : Bool :=
  decide (s.stack = stk1) && decide (s.smem.lookup 0 = some (.const 32)) && (List.range 32).all (wordOK s)

def FUEL : Nat := 4096

def nttOK : Bool :=
  match aexec nttBlocks 6932 FUEL 6947 a0 with
  | some s => finalOK s
  | none => false

end L6e
