/- SPDX-License-Identifier: MIT
   L22e: the residues of `nttInvPhaseTailTb` as linear expressions modulo q (`MLDSA.KS.Inv.LE`) in the 64 inputs of
   one lane, and the comparison with the closed forms of Noble's last six inverse stages (`compL`, KS.Inv.Noble0).

   ZKNOX's layout is the natural one: lane l of row word n is position 4n + l. The first loop runs, per block k
   (words 8k .. 8k+7, positions 32k .. 32k+31), the inverse stages 2, 3, 4 lane by lane, with lazy sums and the
   recovered products `rec` (KS.Inv.Recover) for the differences, lifted by 2q, 4q, 8q; the second loop runs, per
   column c (word c of each block), stages 5, 6, 7 and the scaling by 256⁻¹ in MLDSA.Phase's factored form. -/
import MLDSA.KS.Inv.Noble
import L22e.IvRoots
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv

section
open LE

/-- The octet of the first loop, slot c, inputs `var (ix i)`, roots R (see `ivR`). -/
def zoctE (R : Nat → Nat) (ix : Nat → Nat) (c : Nat) : LE :=
  let X := fun i => var (ix i)
  let v1 := LE.res (R 0) 0 (sub (add (lit 16760834) (X 0)) (X 1)) (lit 0)
  let v3 := LE.res (R 1) 0 (sub (add (lit 16760834) (X 2)) (X 3)) (lit 0)
  let v6 := LE.res (R 2) 0 (sub (add (lit 16760834) (X 4)) (X 5)) (lit 0)
  let v9 := LE.res (R 3) 0 (sub (add (lit 16760834) (X 6)) (X 7)) (lit 0)
  let s01 := add (X 0) (X 1)
  let s23 := add (X 2) (X 3)
  let s45 := add (X 4) (X 5)
  let s67 := add (X 6) (X 7)
  let v4 := LE.res (R 5) 0 (add (sub s01 s23) (lit 33521668)) (lit 0)
  let v10 := LE.res (R 6) 0 (add (lit 33521668) (sub s45 s67)) (lit 0)
  let v5 := LE.res (R 5) 0 (add (lit 33521668) (sub v1 v3)) (lit 0)
  let v11 := LE.res (R 6) 0 (add (lit 33521668) (sub v6 v9)) (lit 0)
  match c with
  | 0 => add (add s01 s23) (add s45 s67)
  | 1 => add (add v1 v3) (add v6 v9)
  | 2 => add v4 v10
  | 3 => add v5 v11
  | 4 => LE.res (R 4) 0 (add (lit 67043336) (sub (add s01 s23) (add s45 s67))) (lit 0)
  | 5 => LE.res (R 4) 0 (add (sub (add v1 v3) (add v6 v9)) (lit 67043336)) (lit 0)
  | 6 => LE.res (R 4) 0 (add (sub v4 v10) (lit 67043336)) (lit 0)
  | 7 => LE.res (R 4) 0 (add (lit 67043336) (sub v5 v11)) (lit 0)
  | _ => lit 0

/-- Slot c of block j after the first loop. -/
def zblkE (j c : Nat) : LE := zoctE (ivR j) (fun k => 8 * j + k) c

/-- The residue of word (c, j) of a lane: MLDSA.Phase's exact inverse weights on the unlifted operands. -/
def zsE (c j : Nat) : LE := dotE (Phase.inverse (outOf j)) (operandsE (outOf j) (fun jj => zblkE jj c))

end

/-- Position k against 256⁻¹ times Noble's last six stages. -/
def ivChkK (k : Nat) : Bool :=
  let e := zsE (k % 32 / 4) (k / 32)
  e.ok && decide (e.cst % 8380417 = 0) &&
    (vadd e.lin (vscale (-8347681) (compL F0 k))).all (fun a => decide (a % 8380417 = 0))

def ivChkRange (a b : Nat) : Bool := (List.range b).all fun i => ivChkK (a + i)

end L22e
