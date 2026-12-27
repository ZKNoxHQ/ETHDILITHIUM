/- SPDX-License-Identifier: MIT
   The 44 response decoder as one segment.

   dec44_run: from the fourteen constants to the mask of the range check,
   the decoder stores the 64 words `sval44 cd n` at 32(n + 1) and leaves the
   masked flags `wand MASK44 (accE44 cd)` on the stack, with the memory size
   2080. dec44_code: its instructions assemble to dec44B, which is the slice
   [10, 4213) of kern44A (runtime [1019, 5222) of DFQ44X2, L5c). -/
import L5e.Dec44Data
import L5c.Raw44

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Inv (eqNL eqNL_eq)

/-- The routed word of block b < 21. -/
def Yw44 (cd : Nat → UInt8) (b : Nat) : Nat :=
  y44 E3 E4 E5 E6 E7 E8 E9 E10 E11 E12 (cdword cd (27 * b + 2)) (cdword cd (27 * b))

/-- The word of the last block. -/
def yL44 (cd : Nat → UInt8) : Nat := yLast44 E12 (cdword cd 573)

/-- The lane constant of word n: 8q + 2^17, 2049q + 2^17, then q + 2^17 (DELTA on words 32 and 33). -/
def Kw44 (n : Nat) : Nat := if n < 8 then E14 else if n < 24 then KA44 else if n = 32 ∨ n = 33 then KD44 else KB44

/-- The word stored at 32(n + 1). -/
def sval44 (cd : Nat → UInt8) (n : Nat) : Nat :=
  if n = 63 then wsub KB44 (yL44 cd)
  else if n % 3 = 0 then st44A (Kw44 n) E13 (Yw44 cd (n / 3))
  else if n % 3 = 1 then st44B (Kw44 n) E13 (Yw44 cd (n / 3))
  else st44C (Kw44 n) E13 (Yw44 cd (n / 3))

def decStores44 (cd : Nat → UInt8) : List (Nat × Nat) := (List.range 64).map fun n => (32 * (n + 1), sval44 cd n)

/-- The flags of blocks 0 to b. -/
def accF44 (cd : Nat → UInt8) : Nat → Nat
  | 0 => chk44 E1 E2 (Yw44 cd 0)
  | b+1 => wor (chk44 E1 E2 (Yw44 cd (b+1))) (accF44 cd b)

def accE44 (cd : Nat → UInt8) : Nat := wor (chkL44 (yL44 cd)) (accF44 cd 20)

/-- The constants left on the stack by the decoder. -/
def dec44Stk (S : List Nat) : List Nat :=
  KB44 :: E13 :: E12 :: E11 :: E10 :: E9 :: E8 :: E7 :: E6 :: E5 :: E4 :: E3 :: E2 :: E1 :: S

set_option maxRecDepth 100000 in
theorem dec44_run (E : Env3) (T : List Nat) (mem : Nat → Nat) :
    run1 E dec44Ops (.running ⟨T, mem⟩, 0) =
      (.running ⟨wand MASK44 (accE44 E.toEnv.cd) :: dec44Stk T, mstoreAll mem (decStores44 E.toEnv.cd)⟩, 2080) := by
  unfold dec44Ops
  simp only [run1_append]
  rw [consts44_run, blk44_0, blk44_1, blk44_2, blk44_3, blk44_4, blk44_5, blk44_6, blk44_7, blk44_8, blk44_9,
    blk44_10, blk44_11, blk44_12, blk44_13, blk44_14, blk44_15, blk44_16, blk44_17, blk44_18, blk44_19, blk44_20,
    blk44_21, tail44_run]
  rfl

end MLDSA.KS.L5e
