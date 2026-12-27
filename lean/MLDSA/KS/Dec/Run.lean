/- SPDX-License-Identifier: MIT
   The response decoder of the forward kernel as one segment.

   dec_run: from the fifteen constants to the mask of the range check, the
   decoder stores the 64 words `sval cd n` at 32(n + 1) and leaves the
   masked flags `wand MASKF (accE cd)` on the stack, with the memory size
   2080. dec_code: its instructions assemble to bytes [9, 3816) of
   fast/forward.hex. -/
import MLDSA.KS.Dec.Data
import MLDSA.KS.Inv.InlineInv

namespace MLDSA.KS.Dec
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Inv (eqNL eqNL_eq)

/-- The routed word of block b < 21. -/
def Yw (cd : Nat → UInt8) (b : Nat) : Nat :=
  yOf C1 C4 C5 C6 C7 C8 C9 C10 C11 C12 C13 (cdword cd (30 * b + 2)) (cdword cd (30 * b))

/-- The word of the last block. -/
def yL (cd : Nat → UInt8) : Nat := yLast C11 (cdword cd 634)

/-- The lane constant of word n: 8q + 2^19 for the first row of eight words,
    2049q + 2^19 for the next two rows, q + 2^19 after them, with DELTA on words 32 and 33. -/
def Kw (n : Nat) : Nat := if n < 8 then C15 else if n < 24 then KA else if n = 32 ∨ n = 33 then KD else KB

/-- The word stored at 32(n + 1). -/
def sval (cd : Nat → UInt8) (n : Nat) : Nat :=
  if n = 63 then wsub KB (yL cd)
  else if n % 3 = 0 then stA (Kw n) C14 (Yw cd (n / 3))
  else if n % 3 = 1 then stB (Kw n) C14 (Yw cd (n / 3))
  else stC (Kw n) C14 (Yw cd (n / 3))

def decStores (cd : Nat → UInt8) : List (Nat × Nat) := (List.range 64).map fun n => (32 * (n + 1), sval cd n)

/-- The flags of blocks 0 to b. -/
def accF (cd : Nat → UInt8) : Nat → Nat
  | 0 => chk C2 C3 (Yw cd 0)
  | b+1 => wor (chk C2 C3 (Yw cd (b+1))) (accF cd b)

def accE (cd : Nat → UInt8) : Nat := wor (chkL (yL cd)) (accF cd 20)

set_option maxRecDepth 100000 in
theorem dec_run (E : Env3) (T : List Nat) (mem : Nat → Nat) :
    run1 E decOps (.running ⟨T, mem⟩, 0) =
      (.running ⟨wand MASKF (accE E.toEnv.cd) :: KB :: C14 :: C13 :: C12 :: C11 :: C10 :: C9 :: C8 :: C7 :: C6 ::
        C5 :: C4 :: C3 :: C2 :: C1 :: T, mstoreAll mem (decStores E.toEnv.cd)⟩, 2080) := by
  unfold decOps
  simp only [run1_append]
  rw [consts_run, blk0, blk1, blk2, blk3, blk4, blk5, blk6, blk7, blk8, blk9, blk10, blk11, blk12, blk13, blk14,
    blk15, blk16, blk17, blk18, blk19, blk20, blk21, tail_run]
  rfl

set_option maxRecDepth 1000000 in
theorem dec_code : eqNL ((assemble decOps).map UInt8.toNat) decB = true ∧ seg3OK decOps = true ∧
    decB.length = 3807 := by decide +kernel

end MLDSA.KS.Dec
