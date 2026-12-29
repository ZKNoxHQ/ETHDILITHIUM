/- SPDX-License-Identifier: MIT
   The straight segments of the hinted helpers, with what each of them must leave (hinted/helper.py).

   A pass stops at the first instruction of the four-way permutation; the next segment starts behind its
   return. A helper is given by its constants `K` and its labels; the checks are in Chk*.lean. -/
import H4.Exp
set_option autoImplicit false

namespace MLDSA.KS.H4

def natsV (K : List V) : List Nat := K.map fun v => match v with | .c n => n | _ => 0

/-- Levels 44 and 65: w1 at 0, hint at 768, memory of the class Memory65. -/
def L65 : Lay := ⟨768, 0, 0, 1760, 1600, 0, 104, 7⟩

/-- Level 87, pass 1: seed at 32, hint at 96. -/
def L87a : Lay := ⟨96, 0, 160, 1920, 1760, 32, 136, 9⟩

/-- Level 87, passes 2 and 3: w1 at 32, hint at 1056. -/
def L87b : Lay := ⟨1056, 32, 160, 1920, 1760, 0, 136, 9⟩

/-! Levels 44 and 65. -/

/-- Pass 1 enters: the transcript block, I_2, I_4, I_6. -/
def g65a (i k z : Nat) : List Nat := if k = 0 then trB L65 i z else hCd L65 i k z

/-- Pass 2 enters: the first block with mu, the odd blocks on the states that left pass 1. -/
def g65b (i k z : Nat) : List Nat := (if k = 0 ∧ 8 ≤ i then [] else sA L65 i k z) ++ msg L65 (2 * k + 1) i z

/-- The difference of state k with the hint k + 1. -/
def g65d (i k z : Nat) : List Nat :=
  if k = 3 then [] else hKept L65 i (k + 1) z ++ sA L65 i k z ++ msg L65 (2 * k + 2) i z

/-- The transcript block enters state 0 whole. `long`: more than 127 bytes, which stops before the chain. -/
def s65a (pc stop back : Nat) (K : List Nat) : Sg :=
  { pc := pc, st := K, br := [false], stop := stop, st' := back :: K, hyp := [(.lt 1495, false)],
    goals := lanesG L65 g65a ++ keptG L65, ors := [], rng := [(0, 800), (1760, 2016)] }

/-- From the entry to the copy of the transcript. -/
def s65e (stop : Nat) (K : List Nat) : Sg :=
  { pc := 0, st := [], br := [false, false], stop := stop, st' := K, hyp := [(.lt 1495, false), (.gt 1434, false)],
    goals := [], ors := [], rng := [] }

def s65b (pc stop back : Nat) (K : List Nat) : Sg :=
  { pc := pc, st := K, br := [], stop := stop, st' := back :: K, hyp := [], goals := lanesG L65 g65b, ors := [],
    rng := [(0, 800)] }

def s65c (pc stop : Nat) (K : List Nat) : Sg :=
  { pc := pc, st := K, br := [], stop := stop, st' := 800 :: 96 :: K, hyp := [],
    goals := [outG L65 800 0 6, outG L65 832 4 6], ors := [{ a := 864, n := 25, e := fun i => wordE (g65d i) }], rng := [(800, 896)] }

/-! Level 87. -/

/-- Pass 1 enters: the transcript block, I_3, I_6, the seed of SampleInBall. -/
def g87a (i k z : Nat) : List Nat :=
  if k = 0 then trB L87a i z else if k = 3 then seedB L87a i z else hCd L87a i k z

/-- Pass 2 enters: the first block with mu, blocks 4 and 7; state 3 is what the caller left. -/
def g87b (i k z : Nat) : List Nat :=
  (if k = 0 ∧ 8 ≤ i then [] else [sCdW (1656 + 32 * i) (4 * z + k)]) ++ if k = 3 then [] else msg L87b (3 * k + 1) i z

/-- Pass 3 enters: blocks 2, 5, 8 and I_9. -/
def g87c (i k z : Nat) : List Nat := if k = 3 then hCd L87b i 3 z else sA L87b i k z ++ msg L87b (3 * k + 2) i z

def g87d (i k z : Nat) : List Nat :=
  if k = 3 then [] else hKept L87b i (k + 1) z ++ sA L87b i k z ++ msg L87b (3 * k + 3) i z

def s87a (pc stop back : Nat) (K : List Nat) : Sg :=
  { pc := pc, st := K, br := [false], stop := stop, st' := back :: K, hyp := [(.lt 823, false)],
    goals := lanesG L87a g87a ++ keptG L87a, ors := [], rng := [(160, 960), (1920, 2176)] }

/-- Pass 1 from its entry to the copy of the transcript. -/
def s87f (pc stop : Nat) (K : List Nat) : Sg :=
  { pc := pc, st := [], br := [false], stop := stop, st' := K, hyp := [(.lt 823, false)], goals := [], ors := [], rng := [] }

/-- The size of the calldata is not 64. -/
def s87g (stop : Nat) : Sg :=
  { pc := 0, st := [], br := [false], stop := stop, st' := [], hyp := [(.eq 64, false)], goals := [], ors := [], rng := [] }

/-- The first block of the stream of SampleInBall, before pass 1 returns. -/
def s87s (pc stop size : Nat) (K : List Nat) : Sg :=
  { pc := pc, st := K, br := [], stop := stop, st' := 0 :: size :: K, hyp := [],
    goals := (List.range 5).map fun t => outG L87a (32 * t) (4 * t) 17, ors := [], rng := [(0, 160)] }

def s87b (pc stop back : Nat) (K : List Nat) : Sg :=
  { pc := pc, st := [2], br := [], stop := stop, st' := back :: K, hyp := [], goals := lanesG L87b g87b, ors := [],
    rng := [(160, 960)] }

def s87c (pc stop back : Nat) (K : List Nat) : Sg :=
  { pc := pc, st := K, br := [], stop := stop, st' := back :: K, hyp := [], goals := lanesG L87b g87c ++ keptG L87b,
    ors := [], rng := [(160, 960), (1920, 2176)] }

def s87d (pc stop : Nat) (K : List Nat) : Sg :=
  { pc := pc, st := K, br := [], stop := stop, st' := 0 :: 96 :: K, hyp := [],
    goals := [outG L87b 0 0 8, outG L87b 32 4 8], ors := [{ a := 64, n := 25, e := fun i => wordE (g87d i) }], rng := [(0, 96)] }

/-- The 64 bytes c~ alone: only ten lanes are written, the memory is zero elsewhere. -/
def s87e (stop back : Nat) (K : List Nat) : Sg :=
  { pc := 0, st := [], br := [true], stop := stop, st' := back :: K, hyp := [(.eq 64, true)],
    goals := [0, 1, 2, 3, 4, 5, 6, 7, 8, 16].map fun i =>
      ⟨160 + 32 * i, wordE fun k z => if k = 3 then seedB { L87a with seed := 0 } i z else []⟩,
    ors := [], rng := [(160, 448), (672, 704)] }

end MLDSA.KS.H4
