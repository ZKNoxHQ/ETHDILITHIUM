/- SPDX-License-Identifier: MIT
   W4: the abstract run of one turn of the loop over t1 in mode 1 (pc 14134 to the loop head 14119) and the checks on
   its final state. The checks on the coefficients (`wordOK`) are those of L6e/Ntt0.lean.

   Initial abstract state `a0`:
   * 64 input variables, one per group of 5 bytes of the polynomial of t1 in calldata;
   * the stack (13 words from the top): 0x220, the destination d (sym 1), the counter i (sym 2), an opaque word (sym 3),
     the calldata pointer cp (sym 0), eight opaque words (sym 4..11);
   * memory: the 80 words of the table of the transform at 0x240, and the work area 0xc40 at 0x140. -/
import W4.N.Code
import L6e.Ntt

set_option autoImplicit false

namespace W4.N
open L6e MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Wire MLDSA.KS.Fwd

def stk0 : List AW := [.const 0x220, .sym 1 0, .sym 2 0, .sym 3 0, .sym 0 0] ++ symsFrom 4 8

def stk1 : List AW := [.const 0x220, .sym 1 1056, .sym 2 1, .sym 3 0, .sym 0 320] ++ symsFrom 4 8

def tabMem : List (Nat × AW) :=
  (0x140, .const 0xc40) :: (List.range 80).map fun j => (0x240 + 32 * j, .const (twWords.getD j 0))

def a0 : AT := ⟨(List.range 64).map inVarW, stk0, tabMem, []⟩

def finalOK (s : AT) : Bool :=
  decide (s.stack = stk1) && decide (s.smem.lookup 0 = some (.const 32)) && (List.range 32).all (wordOK s)

def nttOK : Bool :=
  match aexec nttBlocks 14119 FUEL 14134 a0 with
  | some s => finalOK s
  | none => false

set_option maxRecDepth 1000000 in
theorem nttOK_true : nttOK = true := by decide +kernel

end W4.N
