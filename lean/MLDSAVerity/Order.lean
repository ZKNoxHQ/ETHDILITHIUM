-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import L8Swar

/-! Local arithmetic lemma for the specialized hint rows.
    The row is the low n bytes of x, in big-endian order. Arbitrary
    preceding bytes do not affect any observed bit. -/

namespace MLDSA65
def packedOK (n : Nat) (x : BitVec 256) : Bool :=
  let u := BitVec.ofNat 256 ((256^n - 1) / 255)
  let m := u - 1
  let y := x >>> 8
  let d := x - y - u
  ((~~~(x ^^^ (y ^^^ d))) &&& m) == 0

def adjacent (x : BitVec 256) (i : Nat) : Bool :=
  BitVec.ult (x.extractLsb' (8*(i+1)) 8) (x.extractLsb' (8*i) 8)

def strict (n : Nat) (x : BitVec 256) : Bool :=
  (List.range (n-1)).all (adjacent x)

theorem strict_iff (n : Nat) (x : BitVec 256) :
    strict n x = true ↔ ∀ j, j + 1 < n → L8.byte x.toNat (j+1) < L8.byte x.toNat j := by
  simp only [strict, List.all_eq_true, List.mem_range, adjacent, L8.ult_extract_byte, decide_eq_true_eq]
  exact ⟨fun h j hj => h j (by omega), fun h j hj => h j (by omega)⟩

theorem packedOK_eq (n : Nat) (x : BitVec 256) (hn : n ≤ 32) (hUlt : (256^n - 1) / 255 < 2^256)
    (hU : ∀ i ≤ n, (256^n - 1) / 255 % 256^i = L8.ones i)
    (hm : ∀ k < 256, ((BitVec.ofNat 256 ((256^n - 1) / 255) - 1).getLsbD k = true ↔
      (k % 8 = 0 ∧ 1 ≤ k / 8 ∧ k / 8 < n))) :
    packedOK n x = strict n x := by
  apply Bool.eq_iff_iff.mpr
  rw [strict_iff, packedOK, beq_iff_eq, L8.and_eq_zero_iff']
  exact L8.swar_strict' x _ n hn hUlt hU _ hm

set_option maxHeartbeats 2000000
theorem validSizes (w : BitVec 256) :
    ([5,6,7,8,9,10,11,12,13] : List Nat).all (fun n =>
      let x := w
      packedOK n x == strict n x) = true := by
  simp only [List.all_cons, List.all_nil, Bool.and_true, Bool.and_eq_true, beq_iff_eq]
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩ <;>
    exact packedOK_eq _ w (by decide) (by decide +kernel) (by decide +kernel) (by decide +kernel)

/-! Each byte of the right-aligned cumulative counters gives the end of
    one row. Byte zero here is the low byte, the final cumulative weight.
    Decode all widths at once and check that all original and decoded
    bytes have their top bit clear. -/
def counter (x : BitVec 256) (i : Nat) := x.extractLsb' (8*i) 8

def validCounts (x : BitVec 256) : Bool :=
  BitVec.ule (counter x 0) 55 &&
    (List.range 5).all fun i => BitVec.ule (counter x (i+1)) (counter x i)

def exactWidths (x d : BitVec 256) : Bool :=
  (List.range 6).all fun i => counter d i == counter x i - counter x (i+1)

set_option maxHeartbeats 3000000
theorem widths_ok (w : BitVec 256) :
    let x := w >>> 208
    let d := x - (x >>> 8)
    (((((x ||| d) &&& 0x808080808080) == 0) && BitVec.ule (counter x 0) 55) = validCounts x) ∧
      (validCounts x = true → exactWidths x d = true) := by
  intro x d
  have hX : x.toNat < 256^6 := by
    simp only [x, BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]
    have := w.isLt
    exact Nat.div_lt_of_lt_mul (by omega)
  have g := L8.counts_glue x 6 6 55 (by decide) (by decide) hX (by decide) 0x808080808080
    (by decide +kernel)
  have b0 : (counter x 0).toNat = L8.byte x.toNat 0 := L8.byte_extract x 0
  have bi : ∀ i, (counter x i).toNat = L8.byte x.toNat i := L8.byte_extract x
  have hv : validCounts x = true ↔ (L8.byte x.toNat 0 ≤ 55 ∧
      ∀ j, j + 1 < 6 → L8.byte x.toNat (j+1) ≤ L8.byte x.toNat j) := by
    simp only [validCounts, Bool.and_eq_true, List.all_eq_true, List.mem_range, BitVec.ule,
      decide_eq_true_eq, b0, bi]
    exact ⟨fun ⟨a, b⟩ => ⟨a, fun j hj => b j (by omega)⟩, fun ⟨a, b⟩ => ⟨a, fun j hj => b j (by omega)⟩⟩
  refine ⟨?_, ?_⟩
  · apply Bool.eq_iff_iff.mpr
    rw [hv, Bool.and_eq_true, beq_iff_eq, BitVec.ule, decide_eq_true_eq, b0]
    exact g.1
  · intro h
    have dg := g.2 (hv.mp h)
    simp only [exactWidths, List.all_eq_true, List.mem_range, beq_iff_eq]
    intro i hi
    apply BitVec.eq_of_toNat_eq
    rw [BitVec.toNat_sub, bi, bi]
    show (counter (x - (x >>> 8)) i).toNat = _
    rw [show (counter (x - (x >>> 8)) i).toNat = _ from L8.byte_extract _ i, dg i]
    have := Nat.mod_lt (x.toNat / 256 ^ (i+1)) (by decide : 0 < 256)
    simp only [L8.byte] at *
    omega
end MLDSA65

namespace MLDSA65
/-- The fallback uses seventeen copies of 1 in the subtraction. Restrict
    the observed carry bits to the live row before testing for zero. -/
def maskedOrder (n : Nat) (x : BitVec 256) : Bool :=
  let u := (0x101010101010101010101010101010101 : BitVec 256)
  let m := ~~~((~~~(0 : BitVec 256)) <<< (8*n))
  let y := x >>> 8
  let d := x - y - u
  ((~~~(x ^^^ (y ^^^ d))) &&& (m &&& (u-1))) == 0

def pad17 (n : Nat) (x : BitVec 256) : BitVec 256 :=
  let u := (0x101010101010101010101010101010101 : BitVec 256)
  let m := ~~~((~~~(0 : BitVec 256)) <<< (8*n))
  (x &&& m) ||| (((x &&& 255) * u) <<< (8*n))

set_option maxHeartbeats 6000000 in
theorem fallbackOrder (w : BitVec 256) :
    ([12,13,14,15,16,17] : List Nat).all (fun n =>
      maskedOrder n w == strict n w) = true := by
  have key : ∀ n, n ≤ 17 →
      (∀ k < 256, ((~~~((~~~(0 : BitVec 256)) <<< (8*n))) &&& (BitVec.ofNat 256 (L8.ones 17) - 1)).getLsbD k = true ↔
        (k % 8 = 0 ∧ 1 ≤ k / 8 ∧ k / 8 < n)) → maskedOrder n w = strict n w := by
    intro n hn hm
    apply Bool.eq_iff_iff.mpr
    rw [strict_iff, maskedOrder]
    rw [show (0x101010101010101010101010101010101 : BitVec 256) = BitVec.ofNat 256 (L8.ones 17) by
      decide +kernel, beq_iff_eq, L8.and_eq_zero_iff']
    refine L8.swar_strict' w _ n (by omega) (by decide) ?_ _ hm
    intro i hi
    have : ∀ i ≤ 17, L8.ones 17 % 256^i = L8.ones i := by decide +kernel
    exact this i (by omega)
  simp only [List.all_cons, List.all_nil, Bool.and_true, Bool.and_eq_true, beq_iff_eq]
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩ <;> exact key _ (by decide) (by decide +kernel)

/- Each extra byte selected by the fallback is the last live index,
    and all original bytes are preserved. Repeated bits are idempotent under OR. -/
set_option maxHeartbeats 6000000 in
theorem fallbackPad (w : BitVec 256) :
    ([12,13,14,15,16,17] : List Nat).all (fun n =>
      (List.range 17).all (fun i =>
        (pad17 n w).extractLsb' (8*i) 8 == w.extractLsb' (if i < n then 8*i else 0) 8)) = true := by
  have e : ∀ n, pad17 n w = (w &&& ~~~((~~~(0#256)) <<< (8*n))) |||
      (((w &&& 255#256) * BitVec.ofNat 256 (L8.ones 17)) <<< (8*n)) := by
    intro n
    simp only [pad17]
    rw [show (0x101010101010101010101010101010101 : BitVec 256) = BitVec.ofNat 256 (L8.ones 17) by
      decide +kernel]
    rfl
  have key : ∀ n, n ≤ 17 → ∀ i < 17,
      (pad17 n w).extractLsb' (8*i) 8 = w.extractLsb' (if i < n then 8*i else 0) 8 := by
    intro n hn i hi
    apply BitVec.eq_of_getLsbD_eq
    intro j hj
    simp only [BitVec.getLsbD_extractLsb', hj, decide_true, Bool.true_and]
    rw [e, L8.pad_getLsbD _ _ _ _ (by decide) (by omega)]
    by_cases h : i < n
    · have : 8*i + j < 8*n := by omega
      simp [h, this]
    · have : ¬ (8*i + j < 8*n) := by omega
      have h2 : 8*i + j - 8*n < 8*17 := by omega
      have h3 : (8*i + j - 8*n) % 8 = j := by omega
      simp [h, this, h2, h3]
  simp only [List.all_cons, List.all_nil, Bool.and_true, Bool.and_eq_true, beq_iff_eq, List.all_eq_true,
    List.mem_range]
  refine ⟨?_, ?_, ?_, ?_, ?_, ?_⟩ <;> exact fun i hi => key _ (by decide) i hi

#print axioms fallbackOrder
#print axioms fallbackPad
end MLDSA65

namespace MLDSA65
/-- The fused decoder uses the full-word borrow test and discards all
    except the n low bytes by shifting into the high end of a word. -/
def fusedOrder (n : Nat) (x : BitVec 256) : Bool :=
  let u := (0x0101010101010101010101010101010101010101010101010101010101010101 : BitVec 256)
  let y := x >>> 8
  let d := x - y - u
  (((~~~(x ^^^ (y ^^^ d))) &&& (u-1)) <<< (256 - n*8)) == 0

set_option maxHeartbeats 32000000 in
set_option maxRecDepth 8192 in
theorem fusedOrder_ok (w : BitVec 256) :
    (List.range 32).all (fun n => fusedOrder n w == strict n w) = true := by
  have hU : ∀ i ≤ 32, L8.ones 32 % 256^i = L8.ones i := by decide +kernel
  have hm : ∀ n < 32, ∀ k < 256, (k + (256 - n*8) < 256 ∧
      (BitVec.ofNat 256 (L8.ones 32) - 1).getLsbD k = true) ↔ (k % 8 = 0 ∧ 1 ≤ k / 8 ∧ k / 8 < n) := by
    decide +kernel
  rw [List.all_eq_true]
  intro n hn
  rw [List.mem_range] at hn
  rw [beq_iff_eq]
  apply Bool.eq_iff_iff.mpr
  rw [strict_iff, fusedOrder]
  rw [show (0x0101010101010101010101010101010101010101010101010101010101010101 : BitVec 256) =
    BitVec.ofNat 256 (L8.ones 32) by decide +kernel, beq_iff_eq, L8.shl_eq_zero_iff]
  rw [← L8.swar_strict' w _ n (by omega) (by decide) (fun i hi => hU i (by omega)) _ (hm n hn)]
  constructor
  · intro h k hk ⟨h1, h2⟩
    have := h k hk h1
    rw [BitVec.getLsbD_and, h2, Bool.and_true] at this
    exact this
  · intro h k hk h1
    rw [BitVec.getLsbD_and]
    cases h2 : (BitVec.ofNat 256 (L8.ones 32) - 1).getLsbD k
    · exact Bool.and_false _
    · rw [h k hk ⟨h1, h2⟩]; rfl

#print axioms fusedOrder_ok
end MLDSA65
