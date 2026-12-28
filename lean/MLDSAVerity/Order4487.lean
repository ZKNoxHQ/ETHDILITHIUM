-- SPDX-License-Identifier: MIT
-- Copyright (C) 2026 - ZKNOX
import L8Swar

/-! Packed arithmetic used by the Solidity and fused hint decoders.
    Adapted from Order.lean for four and eight rows, up to 32 live bytes.
    Run with Lean 4.36.0 via 'lean verity/Order4487.lean'. -/
namespace MLDSA4487.Hints

abbrev Word := BitVec 256
abbrev Byte := BitVec 8

def byteAt (x : Word) (i : Nat) : Byte := x.extractLsb' (8*i) 8

def countsOK (x : Word) (k : Nat) (omega : Byte) : Bool :=
  BitVec.ule (byteAt x 0) omega &&
    (List.range (k-1)).all fun i => BitVec.ule (byteAt x (i+1)) (byteAt x i)

def exactWidths (x d : Word) (k : Nat) : Bool :=
  (List.range k).all fun i => byteAt d i == byteAt x i - byteAt x (i+1)

def packedCounts (w : Word) (k : Nat) (omega : Byte) : Prop :=
  let x := w >>> (256-8*k)
  let d := x - (x >>> 8)
  (((((x ||| d) &&& 0x8080808080808080) == 0) && BitVec.ule (byteAt x 0) omega) = countsOK x k omega) ∧
    (countsOK x k omega = true → exactWidths x d k = true)

set_option maxHeartbeats 6000000

theorem counts_gen (w : Word) (k : Nat) (ω : Byte) (hk : 1 ≤ k ∧ k ≤ 8) (hω : ω.toNat < 128)
    (hX : (w >>> (256-8*k)).toNat < 256^k) : packedCounts w k ω := by
  unfold packedCounts
  intro x d
  have g := L8.counts_glue x k 8 ω.toNat hk.2 (by decide) hX hω 0x8080808080808080
    (by decide +kernel)
  have bi : ∀ i, (byteAt x i).toNat = L8.byte x.toNat i := L8.byte_extract x
  have hv : countsOK x k ω = true ↔ (L8.byte x.toNat 0 ≤ ω.toNat ∧
      ∀ j, j + 1 < k → L8.byte x.toNat (j+1) ≤ L8.byte x.toNat j) := by
    simp only [countsOK, Bool.and_eq_true, List.all_eq_true, List.mem_range, BitVec.ule,
      decide_eq_true_eq, bi]
    exact ⟨fun ⟨a, b⟩ => ⟨a, fun j hj => b j (by omega)⟩, fun ⟨a, b⟩ => ⟨a, fun j hj => b j (by omega)⟩⟩
  refine ⟨?_, ?_⟩
  · apply Bool.eq_iff_iff.mpr
    rw [hv, Bool.and_eq_true, beq_iff_eq, BitVec.ule, decide_eq_true_eq, bi]
    exact g.1
  · intro h
    have dg := g.2 (hv.mp h)
    simp only [exactWidths, List.all_eq_true, List.mem_range, beq_iff_eq]
    intro i hi
    apply BitVec.eq_of_toNat_eq
    rw [BitVec.toNat_sub, bi, bi]
    show (byteAt (x - (x >>> 8)) i).toNat = _
    rw [show (byteAt (x - (x >>> 8)) i).toNat = _ from L8.byte_extract _ i, dg i]
    have := Nat.mod_lt (x.toNat / 256 ^ (i+1)) (by decide : 0 < 256)
    simp only [L8.byte] at *
    omega

theorem counts44 (w : Word) : packedCounts w 4 80 := by
  refine counts_gen w 4 80 (by decide) (by decide) ?_
  simp only [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]
  have := w.isLt
  exact Nat.div_lt_of_lt_mul (by omega)

theorem counts87 (w : Word) : packedCounts w 8 75 := by
  refine counts_gen w 8 75 (by decide) (by decide) ?_
  simp only [BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]
  have := w.isLt
  exact Nat.div_lt_of_lt_mul (by omega)

def ones : Word := 0x0101010101010101010101010101010101010101010101010101010101010101

def bits (n : Byte) : Word := n.zeroExtend 256 <<< 3

def mask (n : Byte) : Word := ~~~((~~~(0 : Word)) <<< bits n)

def packedOrder (n : Byte) (x : Word) : Bool :=
  let y := x >>> 8
  let d := x - y - ones
  ((~~~(x ^^^ (y ^^^ d))) &&& (mask n &&& (ones-1))) == 0

def strict (n : Byte) (x : Word) : Bool :=
  (List.range 31).all fun i =>
    BitVec.ule n (BitVec.ofNat 8 (i+1)) || BitVec.ult (byteAt x (i+1)) (byteAt x i)

theorem eq_zero_iff_bits {w : Nat} (z : BitVec w) : z = 0 ↔ ∀ k < w, z.getLsbD k = false := by
  constructor
  · intro h k _; rw [h]; exact BitVec.getLsbD_zero
  · intro h; apply BitVec.eq_of_getLsbD_eq; intro k hk; rw [h k hk]; exact BitVec.getLsbD_zero.symm

theorem bits_toNat0 (n : Byte) : (bits n).toNat = 8 * n.toNat := by
  simp only [bits, BitVec.toNat_shiftLeft, BitVec.truncate_eq_setWidth, BitVec.toNat_setWidth]
  have : n.toNat < 2^8 := n.isLt
  rw [Nat.mod_eq_of_lt (by omega), Nat.shiftLeft_eq, Nat.mod_eq_of_lt (by omega)]
  omega

theorem bits_toNat (n : Byte) (h : n ≤ 32) : (bits n).toNat = 8 * n.toNat ∧ n.toNat ≤ 32 := by
  have hn : n.toNat ≤ 32 := by rw [BitVec.le_def] at h; exact h
  refine ⟨?_, hn⟩
  simp only [bits, BitVec.toNat_shiftLeft, BitVec.truncate_eq_setWidth, BitVec.toNat_setWidth]
  have : n.toNat < 2^8 := n.isLt
  rw [Nat.mod_eq_of_lt (by omega), Nat.shiftLeft_eq, Nat.mod_eq_of_lt (by omega)]
  omega

theorem mask_getLsbD (n : Byte) (h : n ≤ 32) (k : Nat) (hk : k < 256) :
    (mask n).getLsbD k = decide (k < 8 * n.toNat) := by
  simp only [mask, BitVec.shiftLeft_eq', (bits_toNat n h).1, BitVec.getLsbD_not, BitVec.getLsbD_shiftLeft,
    hk, decide_true, Bool.true_and]
  by_cases h' : k < 8 * n.toNat <;> simp [h'] <;> omega

theorem ones_eq : ones = BitVec.ofNat 256 (L8.ones 32) := by decide +kernel

theorem strict_iff (n : Byte) (x : Word) (hN : n.toNat ≤ 32) :
    strict n x = true ↔ ∀ j, j + 1 < n.toNat → L8.byte x.toNat (j+1) < L8.byte x.toNat j := by
  simp only [strict, List.all_eq_true, List.mem_range, Bool.or_eq_true, BitVec.ule, BitVec.toNat_ofNat,
    byteAt, L8.ult_extract_byte, decide_eq_true_eq]
  have := n.isLt
  constructor
  · intro h j hj
    rcases h j (by omega) with h1 | h1
    · rw [Nat.mod_eq_of_lt (by omega)] at h1; omega
    · exact h1
  · intro h j hj
    by_cases hj' : j + 1 < n.toNat
    · exact Or.inr (h j hj')
    · left; rw [Nat.mod_eq_of_lt (by omega)]; omega

theorem onesm1 : ∀ k < 256, (BitVec.ofNat 256 (L8.ones 32) - 1).getLsbD k = true ↔ (k % 8 = 0 ∧ 1 ≤ k / 8) := by
  decide +kernel

theorem hU32 : ∀ i ≤ 32, L8.ones 32 % 256^i = L8.ones i := by decide +kernel

theorem order (n : Byte) (w : Word) (h : n ≤ 32) : packedOrder n w = strict n w := by
  have hN := (bits_toNat n h).2
  apply Bool.eq_iff_iff.mpr
  rw [strict_iff n w hN, packedOrder, ones_eq, beq_iff_eq, L8.and_eq_zero_iff']
  refine L8.swar_strict' w _ _ hN (by decide) (fun i hi => hU32 i (by omega)) _ ?_
  intro k hk
  rw [BitVec.getLsbD_and, Bool.and_eq_true, mask_getLsbD n h k hk, onesm1 k hk, decide_eq_true_eq]
  omega

def padded (n : Byte) (x : Word) : Word :=
  (x &&& mask n) ||| (((x &&& 255) * ones) <<< bits n)

theorem pad (n : Byte) (x : Word) (h : n ≤ 32) :
    (List.range 32).all (fun i =>
      byteAt (padded n x) i ==
        (if BitVec.ult (BitVec.ofNat 8 i) n then byteAt x i else byteAt x 0)) = true := by
  have hb := bits_toNat n h
  have e : padded n x = (x &&& ~~~((~~~(0#256)) <<< (8 * n.toNat))) |||
      (((x &&& 255#256) * BitVec.ofNat 256 (L8.ones 32)) <<< (8 * n.toNat)) := by
    simp only [padded, mask, ones_eq, BitVec.shiftLeft_eq', hb.1]
    rfl
  rw [List.all_eq_true]
  intro i hi
  rw [List.mem_range] at hi
  rw [beq_iff_eq]
  have hu : BitVec.ult (BitVec.ofNat 8 i) n = decide (i < n.toNat) := by
    simp only [BitVec.ult, BitVec.toNat_ofNat]; rw [Nat.mod_eq_of_lt (by omega)]
  rw [hu]
  apply BitVec.eq_of_getLsbD_eq
  intro j hj
  simp only [byteAt, BitVec.getLsbD_extractLsb']
  rw [e, L8.pad_getLsbD _ _ _ _ (by decide) (by omega)]
  by_cases h' : i < n.toNat
  · have : 8*i + j < 8*n.toNat := by omega
    simp [h', this, hj]
  · have : ¬ (8*i + j < 8*n.toNat) := by omega
    have h2 : 8*i + j - 8*n.toNat < 8*32 := by omega
    have h3 : (8*i + j - 8*n.toNat) % 8 = j := by omega
    simp [h', this, h2, h3, hj]

#print axioms counts44
#print axioms counts87
#print axioms order
#print axioms pad

/-- The fused decoder discards the unused bytes of the ordering
    comparison with a shift, instead of an explicit mask. -/
def fusedOrder (n : Byte) (x : Word) : Bool :=
  let y := x >>> 8
  let d := x - y - ones
  (((~~~(x ^^^ (y ^^^ d))) &&& (ones-1)) <<< (256 - bits n)) == 0

theorem fused_order (n : Byte) (w : Word) (h : n ≤ 32) : fusedOrder n w = strict n w := by
  have hb := bits_toNat n h
  have hs : (256 - bits n).toNat = 256 - 8 * n.toNat := by
    rw [BitVec.toNat_sub, hb.1]; simp; omega
  apply Bool.eq_iff_iff.mpr
  rw [strict_iff n w hb.2, fusedOrder, ones_eq, beq_iff_eq, BitVec.shiftLeft_eq', hs, L8.shl_eq_zero_iff]
  rw [← L8.swar_strict' w _ n.toNat hb.2 (by decide) (fun i hi => hU32 i (by omega))
    (fun k => k + (256 - 8 * n.toNat) < 256 ∧ (BitVec.ofNat 256 (L8.ones 32) - 1).getLsbD k = true)
    (fun k hk => by rw [onesm1 k hk]; omega)]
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

/-- The last omega bytes are the index array in calldata order.
    Inspect three overlapping words, ignoring the first n indices. -/
def fusedPadding (omega : Nat) (n : Byte) (x : BitVec 640) : Prop :=
  let head := x.extractLsb' ((omega-32)*8) 256
  let middle := x.extractLsb' ((omega-64)*8) 256
  let tail := x.extractLsb' 0 256
  let s := bits n
  let t := (s - 256) * (if s > 255 then 1 else 0)
  let rest := BitVec.ofNat 256 (8*omega) - s
  let padding := (head <<< s) ||| (middle <<< t) ||| (tail &&& ~~~((~~~(0 : Word)) <<< rest))
  (padding == 0) = ((x &&& ~~~((~~~(0 : BitVec 640)) <<< rest)) == 0)

theorem padding_gen (ω : Nat) (n : Byte) (x : BitVec 640) (hω : 64 ≤ ω ∧ ω ≤ 80) (h : n.toNat ≤ ω) :
    fusedPadding ω n x := by
  unfold fusedPadding
  dsimp only
  have hs := bits_toNat0 n
  have hn := n.isLt
  have ht : ((bits n - 256) * (if bits n > 255 then 1 else 0)).toNat =
      if 255 < 8 * n.toNat then 8 * n.toNat - 256 else 0 := by
    by_cases c : 255 < 8 * n.toNat
    · have c' : bits n > 255 := by rw [GT.gt, BitVec.lt_def, hs]; exact c
      rw [if_pos c', if_pos c]; simp only [BitVec.toNat_mul, BitVec.toNat_sub, hs]; simp; omega
    · have c' : ¬ (bits n > 255) := by rw [GT.gt, BitVec.lt_def, hs]; exact c
      rw [if_neg c', if_neg c]; simp
  have hr : (BitVec.ofNat 256 (8*ω) - bits n).toNat = 8*ω - 8*n.toNat := by
    rw [BitVec.toNat_sub, hs, BitVec.toNat_ofNat]
    rw [Nat.mod_eq_of_lt (by omega : 8*ω < 2^256)]; omega
  apply Bool.eq_iff_iff.mpr
  rw [beq_iff_eq, beq_iff_eq, eq_zero_iff_bits, eq_zero_iff_bits]
  simp only [BitVec.shiftLeft_eq', hs, ht, hr, BitVec.getLsbD_or, BitVec.getLsbD_and, BitVec.getLsbD_not,
    BitVec.getLsbD_shiftLeft, BitVec.getLsbD_extractLsb', Bool.not_false, Bool.and_true, Nat.zero_add]
  have z0 : ∀ i, BitVec.getLsbD (0 : BitVec 640) i = false := fun i => BitVec.getLsbD_zero
  have z1 : ∀ i, BitVec.getLsbD (0 : BitVec 256) i = false := fun i => BitVec.getLsbD_zero
  simp only [z0, z1, Bool.not_false, Bool.and_true]
  generalize hT : (if 255 < 8 * n.toNat then 8 * n.toNat - 256 else 0) = T
  have hT' : (255 < 8 * n.toNat ∧ T = 8 * n.toNat - 256) ∨ (8 * n.toNat ≤ 255 ∧ T = 0) := by
    by_cases c : 255 < 8 * n.toNat
    · rw [if_pos c] at hT; omega
    · rw [if_neg c] at hT; omega
  clear hT ht hr hs
  generalize n.toNat = N at *
  -- x bits below the live end
  have side : (∀ k < 640, (x.getLsbD k && (decide (k < 640) && !(decide (k < 640) &&
      !decide (k < 8 * ω - 8 * N) && decide (k - (8 * ω - 8 * N) < 640)))) = false) ↔
      ∀ j < 8 * ω - 8 * N, x.getLsbD j = false := by
    constructor
    · intro H j hj
      have := H j (by omega)
      simp only [hj, decide_true, Bool.not_true, Bool.false_and, Bool.and_false, Bool.not_false,
        Bool.and_true, show j < 640 by omega] at this
      exact this
    · intro H k hk
      by_cases hkr : k < 8 * ω - 8 * N
      · simp [H k hkr]
      · simp [hkr, hk, show k - (8 * ω - 8 * N) < 640 by omega]
  rw [side]
  constructor
  · intro H j hj
    by_cases ha : j < 256
    · have := (Bool.or_eq_false_iff.mp (H j ha)).2
      simp [ha, hj] at this
      exact this
    by_cases hb : 8 * ω - 256 ≤ j
    · have hk : j - (8 * ω - 256) + 8 * N < 256 := by omega
      have := (Bool.or_eq_false_iff.mp (Bool.or_eq_false_iff.mp (H _ hk)).1).1
      rw [show (ω - 32) * 8 + (j - (8 * ω - 256) + 8 * N - 8 * N) = j by omega] at this
      simp [hk, show ¬ (j - (8 * ω - 256) + 8 * N < 8 * N) by omega,
        show j - (8 * ω - 256) + 8 * N - 8 * N < 256 by omega] at this
      exact this (by omega)
    · have hk : j - (8 * ω - 512) + T < 256 := by omega
      have := (Bool.or_eq_false_iff.mp (Bool.or_eq_false_iff.mp (H _ hk)).1).2
      rw [show (ω - 64) * 8 + (j - (8 * ω - 512) + T - T) = j by omega] at this
      simp [hk, show ¬ (j - (8 * ω - 512) + T < T) by omega,
        show j - (8 * ω - 512) + T - T < 256 by omega] at this
      exact this (by omega)
  · intro H k hk
    rw [Bool.or_eq_false_iff, Bool.or_eq_false_iff]
    refine ⟨⟨?_, ?_⟩, ?_⟩
    · by_cases c : k < 8 * N
      · simp [c]
      · have := H ((ω - 32) * 8 + (k - 8 * N)) (by omega)
        simp [this]
    · by_cases c : k < T
      · simp [c]
      · have := H ((ω - 64) * 8 + (k - T)) (by omega)
        simp [this]
    · by_cases c : k < 8 * ω - 8 * N
      · simp [H k c]
      · simp [c, hk, show k - (8 * ω - 8 * N) < 256 by omega]

theorem padding44 (n : Byte) (x : BitVec 640) (h : n ≤ 80) : fusedPadding 80 n x :=
  padding_gen 80 n x (by decide) (by rw [BitVec.le_def] at h; exact h)

theorem padding87 (n : Byte) (x : BitVec 640) (h : n ≤ 75) : fusedPadding 75 n x :=
  padding_gen 75 n x (by decide) (by rw [BitVec.le_def] at h; exact h)

#print axioms fused_order
#print axioms padding44
#print axioms padding87
end MLDSA4487.Hints
