/- SPDX-License-Identifier: MIT
   L17c: the phase tail `mphase44` of the generic ML-DSA-44 matrix kernel (bytes 20132..22346 of
   tests/generic/matrix44.hex, L17a) as a program, and its run in the BYTE-aware model.

   * `mphase44_split` (kernel-checked against L17a's image): `mphase44` is the header `phHdr` (the twelve registers
     of Check44 and CALLDATALOAD 0x3c28, the hint word of the row), 31 octets `pblk i` of one template (gen_matrix65.py
     level 44: BYTE 31 − i of the hint word, the two unaligned MLOADs at 20 + 64 i and 52 + 64 i, cells, hint XOR,
     increment, wrap correction, two packing products, MSTORE at 6 i) and the last octet `pLast` (registers consumed,
     MSTORE at 186, RETURN(0, 192)).
   * `hdr_run`, `pblk_run`, `pLast_run`: their runs (`runB`), with the stored words `blkW` and `lastW`. -/
import L17c.ByteRun
import L17c.Octet44
import L17a.Inv44
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-- Minimal PUSH width of a value below 2^16. -/
def pw (v : Nat) : Nat := if v = 0 then 0 else if v < 256 then 1 else 2

/-- The header: the twelve registers and the hint word (calldata 0x3c28). -/
def phHdr : List Op :=
  [.push 28 LO32, .push 29 HI7, .push 26 LO7, .push 29 MASK0, .push 27 MULT0, .push 21 MASK1, .push 19 MULT1,
   .push 27 WRAP, .push 29 F128, .push 29 F40, .push 29 FLAGS, .push 28 SPR, .push 2 0x3c28, .cdl]

/-- Octet i < 31. -/
def pblk (i : Nat) : List Op :=
  [.dup 1, .push 1 (31 - i), .other 26, .dup 3, .mul, .dup 4, .and,
   .push (pw (20 + 64 * i)) (20 + 64 * i), .mload, .dup 15, .and, .push 1 88, .mul, .dup 14, .and,
   .push (pw (52 + 64 * i)) (52 + 64 * i), .mload, .dup 16, .and, .push 1 88, .mul, .push 1 24, .shr, .dup 14, .and,
   .add, .xor, .dup 4, .add,
   .dup 1, .dup 6, .add, .dup 7, .and, .dup 8, .mul,
   .dup 2, .dup 13, .and, .dup 12, .mul,
   .swap 2, .dup 11, .and, .dup 10, .mul,
   .xor, .xor, .push (pw (6 * i)) (6 * i), .mstore]

/-- The last octet and the RETURN. -/
def pLast : List Op :=
  [.push 0 0, .other 26, .mul, .dup 2, .and,
   .push 2 2004, .mload, .dup 13, .and, .push 1 88, .mul, .dup 12, .and,
   .push 2 2036, .mload, .dup 14, .and, .push 1 88, .mul, .push 1 24, .shr, .dup 12, .and,
   .add, .xor, .add,
   .dup 1, .dup 9, .and, .dup 8, .mul,
   .dup 2, .dup 8, .and, .dup 7, .mul,
   .xor, .swap 5, .pop, .add, .and, .mul, .xor, .push 1 186, .mstore,
   .push 1 192, .push 0 0, .ret]

/-- **The phase tail of the ML-DSA-44 matrix kernel, op for op** (kernel-checked against the image). -/
theorem mphase44_split : L17a.mphase44 = phHdr ++ ((List.range 31).flatMap pblk ++ pLast) := by decide +kernel

/-! ### Runs -/

/-- The registers below the hint word. -/
def regs44 : List Nat := [SPR, FLAGS, F40, F128, WRAP, MULT1, MASK1, MULT0, MASK0, LO7, HI7, LO32]

theorem hdr_run (cd : Nat → UInt8) (st : List Nat) (M : Nat → Nat) :
    runB cd phHdr (.running ⟨st, M⟩) = .running ⟨cdword cd 0x3c28 :: (regs44 ++ st), M⟩ := rfl

/-- The incremented cells of octet i (as a word), from the memory M and the hint word h. -/
def blkV (M : Nat → Nat) (h i : Nat) : Nat :=
  wadd FLAGS (wxor (wadd (wand LO7 (wshr 24 (wmul 88 (wand LO32 (wordAt M (52 + 64 * i))))))
    (wand HI7 (wmul 88 (wand LO32 (wordAt M (20 + 64 * i)))))) (wand FLAGS (wmul SPR (byteOf (31 - i) h))))

/-- The word stored by octet i. -/
def blkW (M : Nat → Nat) (h i : Nat) : Nat := octW (blkV M h i)

theorem pblk_run (cd : Nat → UInt8) (i h : Nat) (st : List Nat) (M : Nat → Nat) :
    runB cd (pblk i) (.running ⟨h :: (regs44 ++ st), M⟩) =
      .running ⟨h :: (regs44 ++ st), mstore M (6 * i) (blkW M h i)⟩ := rfl

/-- The incremented cells of the last octet as the code computes them. -/
def lastV (M : Nat → Nat) (h : Nat) : Nat :=
  wadd (wxor (wadd (wand LO7 (wshr 24 (wmul 88 (wand LO32 (wordAt M 2036)))))
    (wand HI7 (wmul 88 (wand LO32 (wordAt M 2004))))) (wand FLAGS (wmul (byteOf 0 h) SPR))) FLAGS

/-- The word stored by the last octet, as the code computes it. -/
def lastW (M : Nat → Nat) (h : Nat) : Nat :=
  wxor (wmul (wand (wadd (lastV M h) F40) F128) WRAP)
    (wxor (wmul MULT1 (wand MASK1 (lastV M h))) (wmul MULT0 (wand MASK0 (lastV M h))))

theorem pLast_run (cd : Nat → UInt8) (h : Nat) (st : List Nat) (M : Nat → Nat) :
    runB cd pLast (.running ⟨h :: (regs44 ++ st), M⟩) =
      .returned ((List.range 192).map fun a => mstore M 186 (lastW M h) (0 + a)) := rfl

theorem wadd_comm' (a b : Nat) : wadd a b = wadd b a := by unfold wadd; rw [Nat.add_comm]
theorem wmul_comm' (a b : Nat) : wmul a b = wmul b a := by unfold wmul; rw [Nat.mul_comm]
theorem wand_comm' (a b : Nat) : wand a b = wand b a := by unfold wand; rw [Nat.and_comm]

/-- The last octet computes the template's word for i = 31. -/
theorem lastW_eq (M : Nat → Nat) (h : Nat) : lastW M h = blkW M h 31 := by
  have ev : lastV M h = blkV M h 31 := by
    unfold lastV blkV
    rw [wadd_comm' _ FLAGS, wmul_comm' (byteOf 0 h) SPR]
  unfold lastW blkW octW
  rw [ev, wadd_comm' (blkV M h 31) F40, wand_comm' _ F128, wmul_comm' _ WRAP]
  unfold wxor
  rw [Nat.xor_comm, Nat.xor_assoc, Nat.xor_assoc, Nat.xor_comm (wmul MULT0 _), ← Nat.xor_assoc, Nat.xor_comm _ (wmul WRAP _),
    Nat.xor_assoc]

end L17c
