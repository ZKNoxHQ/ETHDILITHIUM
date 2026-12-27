-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import Response65
import Order

namespace MLDSA65
open Verity.Core

private def word (x : BitVec 256) : Uint256 := ⟨x.toNat, x.isLt⟩

private theorem wsub (x y : BitVec 256) :
    Uint256.sub (word x) (word y) = word (x-y) := by
  apply Uint256.ext
  have hx := x.isLt
  have hy := y.isLt
  unfold Uint256.sub
  split <;> rename_i h <;> simp only [word, Uint256.ofNat, BitVec.toNat_sub,
    Uint256.modulus, UINT256_MODULUS] at h ⊢
  · rw [show 2^256 - y.toNat + x.toNat = x.toNat - y.toNat + 2^256 by omega,
        Nat.add_mod_right]
  · congr 1
    omega

private theorem wand (x y : BitVec 256) :
    bitAnd (word x) (word y) = word (x &&& y) := by
  apply Uint256.ext
  change (x.toNat &&& y.toNat) % 2^256 = (x &&& y).toNat
  rw [← BitVec.toNat_and, Nat.mod_eq_of_lt (x &&& y).isLt]

private theorem wxor (x y : BitVec 256) :
    bitXor (word x) (word y) = word (x ^^^ y) := by
  apply Uint256.ext
  change (x.toNat ^^^ y.toNat) % 2^256 = (x ^^^ y).toNat
  rw [← BitVec.toNat_xor, Nat.mod_eq_of_lt (x ^^^ y).isLt]

private theorem wnot (x : BitVec 256) :
    bitNot (word x) = word (~~~x) := by
  apply Uint256.ext
  change (2^256 - 1 - x.toNat) % 2^256 = (~~~x).toNat
  rw [← BitVec.toNat_not, Nat.mod_eq_of_lt (~~~x).isLt]

private theorem weq (x y : BitVec 256) : (word x == word y) = (y == x) := by
  apply Bool.eq_iff_iff.mpr
  rw [beq_iff_eq, beq_iff_eq]
  constructor
  · intro h
    exact BitVec.eq_of_toNat_eq (congrArg Uint256.val h.symm)
  · intro h
    exact congrArg word h.symm

/-- At the arguments constructed by the row dispatcher, the executable
    Verity predicate accepts exactly the strictly increasing byte suffixes. -/
theorem ordered_correct (w : BitVec 256) (n : Nat)
    (hn : n ∈ [5,6,7,8,9,10,11,12,13]) (s : Verity.ContractState) :
    let x := w
    let u := BitVec.ofNat 256 ((256^n - 1) / 255)
    Response65.ordered (word x) (word (x >>> 8)) (word u) (word (u-1)) s =
      .success (strict n x) s := by
  intro x u
  have h : packedOK n x = strict n x :=
    beq_iff_eq.mp (List.all_eq_true.mp (validSizes w) n hn)
  rw [← h]
  change Verity.ContractResult.success
    (word 0 == bitAnd (word (u-1)) (bitNot
      (bitXor (word x) (bitXor (word (x >>> 8))
        (Uint256.sub (Uint256.sub (word x) (word (x >>> 8))) (word u)))))) s = _
  rw [wsub, wsub, wxor, wxor, wnot, wand, weq, BitVec.and_comm (u-1)]
  rfl

private theorem wor (x y : BitVec 256) :
    bitOr (word x) (word y) = word (x ||| y) := by
  apply Uint256.ext
  change (x.toNat ||| y.toNat) % 2^256 = (x ||| y).toNat
  rw [← BitVec.toNat_or, Nat.mod_eq_of_lt (x ||| y).isLt]

private theorem wshr (x : BitVec 256) :
    Uint256.shr 8 (word x) = word (x >>> 8) := by
  apply Uint256.ext
  change (x.toNat >>> 8) % 2^256 = (x >>> 8).toNat
  rw [← BitVec.toNat_ushiftRight, Nat.mod_eq_of_lt (x >>> 8).isLt]

/-- At the calldata load and mask used in the dispatcher, both executable
    functions implement the cumulative check and all six decoded widths. -/
theorem counts_correct (w : BitVec 256) (s : Verity.ContractState) :
    let x := w >>> 208
    let d := x - (x >>> 8)
    let bad := (x ||| d) &&& 0x808080808080
    Response65.widths (word x) s = .success (word d) s ∧
    Response65.countsInvalid (word x) (word d) s = .success (word bad) s ∧
    (((bad == 0) && BitVec.ule (counter x 0) 55) = validCounts x) ∧
    (validCounts x = true → exactWidths x d = true) := by
  intro x d bad
  refine ⟨?_, ?_, widths_ok w⟩
  · change Verity.ContractResult.success (Uint256.sub (word x) (Uint256.shr 8 (word x))) s = _
    rw [wshr, wsub]
  · change Verity.ContractResult.success
      (bitAnd (bitOr (word x) (word d)) (word 0x808080808080)) s = _
    rw [wor, wand]

/-- For any input and any bias, folding the addition into the unpacking
    constant preserves the Verity result and state modulo 2^256. -/
theorem unpackForward4_correct (v bias : Uint256) (s : Verity.ContractState) :
    let base : Uint256 := 0x000000000087e001000000000087e001000000000087e001000000000087e001
    Response65.unpackForward4 v (base + bias) s =
      (do let z ← Response65.unpack4 v
          pure (z + bias) : Verity.Contract Uint256) s := by
  intro base
  let x := bitAnd v 0x00000000000fffff00000000000fffff00000000000fffff00000000000fffff
  change Verity.ContractResult.success ((base + bias) - x) s =
    Verity.ContractResult.success ((base - x) + bias) s
  apply congrArg (fun y => Verity.ContractResult.success y s)
  apply Uint256.add_right_cancel (c := x)
  rw [Uint256.sub_add_cancel_left, Uint256.add_comm (base - x) bias,
      Uint256.add_assoc, Uint256.sub_add_cancel_left, Uint256.add_comm]

-- Exact constants selected by packedWindow for the three ranges of words.
theorem packedLifts :
    [0, 7, 2048].all (fun (k : Nat) =>
      let lanes := (2^256-1) / (2^64-1)
      ((k+1)*8380417 + 2^19)*lanes ==
        0x000000000087e001000000000087e001000000000087e001000000000087e001 + k*8380417*lanes) = true := by
  decide

#print axioms packedLifts
#print axioms unpackForward4_correct
#print axioms counts_correct
#print axioms ordered_correct
end MLDSA65
