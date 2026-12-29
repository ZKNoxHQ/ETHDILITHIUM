/- SPDX-License-Identifier: MIT
   L23c: the count test, the padding test and the row parameters of `_parseHintCalldata44`, against the
   DFQ44X2 hint decoder's predicates (L5e: `CountsOK44`, `PadOK44`, `dlt44`, `RowOK44`, `rowMask44`), which
   `L5e.hints44_noble` ties to Noble's/FIPS 204 hint decoding `hintsNoble .l44`.

   The parser reads the hint section at st = so + 2336 (signature at calldata offset so). The L5e predicates
   are stated on a calldata whose index bytes are at 32 and counts at 112: here `cdS cd b` with
   b = st - 32 = so + 2304 (`cdS cd b i = cd (b + i)`).

   `counts_test`: the word tested at pc 4494 is zero iff `CountsOK44`. `pad_test`: the padding word is zero
   iff `PadOK44` (when the last count is at most 80). `row_*`: the row offsets and sizes passed to the helper.
   `sig_indices`, `sig_counts`: Noble's slices of the signature are the L5e slices of `cdS`. -/
import L5e.Hint44Spec
import L23c.Mask
set_option autoImplicit false

namespace L23c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.HintRows MLDSA.KS.L5e
open MLDSA.KS.Hint (Dw dw_eq or_zero pow256 cdword_low_zero cdword_lt ones_shl slice slice_drop slice_take
  slice_length RowInc orRange)
open MLDSA.KS.Dec (bt cdword_bt bt_lt)

/-- The calldata seen from b. -/
def cdS (cd : Nat → UInt8) (b : Nat) : Nat → UInt8 := fun i => cd (b + i)

theorem cdword_cdS (cd : Nat → UInt8) (b c : Nat) : cdword (cdS cd b) c = cdword cd (b + c) := by
  simp only [cdword, wordAt, cdS, Nat.add_assoc]

theorem orRange_cdS (cd : Nat → UInt8) (b : Nat) : ∀ n a, orRange (cdS cd b) a n = orRange cd (b + a) n := by
  intro n
  induction n with
  | zero => intro a; rfl
  | succ n ih => intro a; simp only [orRange, ih (a + 1), cdS, Nat.add_assoc]

theorem rowInc_cdS (cd : Nat → UInt8) (b a c : Nat) : RowInc (cdS cd b) a c ↔ RowInc cd (b + a) (b + c) := by
  constructor
  · intro h t h1 h2
    have := h (t - b) (by omega) (by omega)
    simp only [cdS] at this
    rw [show b + (t - b) = t by omega, show b + (t - b + 1) = t + 1 by omega] at this
    exact this
  · intro h t h1 h2
    have := h (b + t) (by omega) (by omega)
    simp only [cdS]
    rw [show b + (t + 1) = b + t + 1 by omega]
    exact this

theorem slice_range (cd : Nat → UInt8) : ∀ n a, (List.range n).map (fun i => cd (a + i)) = slice cd a n := by
  intro n
  induction n with
  | zero => intro a; rfl
  | succ n ih =>
    intro a
    rw [List.range_succ_eq_map, List.map_cons, List.map_map, Nat.add_zero, slice, ← ih (a + 1)]
    congr 1
    apply List.map_congr_left
    intro i _
    simp only [Function.comp, Nat.add_assoc, Nat.add_comm 1 i]

theorem slice_cdS (cd : Nat → UInt8) (b : Nat) : ∀ n a, slice (cdS cd b) a n = slice cd (b + a) n := by
  intro n
  induction n with
  | zero => intro a; rfl
  | succ n ih => intro a; rw [slice, slice, ih, Nat.add_assoc]; rfl

/-- Noble's index slice of the signature at so. -/
theorem sig_indices (cd : Nat → UInt8) (so : Nat) :
    indices .l44 ((List.range 2420).map fun i => cd (so + i)) = idxOf44 (cdS cd (so + 2304)) := by
  rw [slice_range cd 2420 so]
  show ((slice cd so 2420).drop 2336).take 80 = slice (cdS cd (so + 2304)) 32 80
  rw [slice_drop, slice_take _ _ _ _ (by decide), slice_cdS, Nat.add_assoc]

/-- Noble's count slice of the signature at so. -/
theorem sig_counts (cd : Nat → UInt8) (so : Nat) :
    counts .l44 ((List.range 2420).map fun i => cd (so + i)) = cntOf44 (cdS cd (so + 2304)) := by
  rw [slice_range cd 2420 so]
  show (slice cd so 2420).drop 2416 = slice (cdS cd (so + 2304)) 112 4
  rw [slice_drop, slice_cdS, Nat.add_assoc]

/-! The counts. -/

theorem cw_C (cd : Nat → UInt8) (b : Nat) : wshr 224 (cdword cd (b + 112)) = Cw44 (cdS cd b) := by
  rw [Cw44, cdword_cdS]

theorem shr232 (x : Nat) : wshr 232 x = wshr 8 (wshr 224 x) := by
  show (if 232 < 256 then x / 2^232 else 0) = (if 8 < 256 then (if 224 < 256 then x / 2^224 else 0) / 2^8 else 0)
  rw [if_pos (by decide), if_pos (by decide), if_pos (by decide), Nat.div_div_eq_div_mul]

theorem and_g8 (x : Nat) (hx : x < 2 ^ 32) : wand x 0x8080808080808080 = wand 0x80808080 x := by
  show x &&& 0x8080808080808080 = 0x80808080 &&& x
  have e : x = x &&& (2 ^ 32 - 1) := by rw [Nat.and_two_pow_sub_one_eq_mod, Nat.mod_eq_of_lt hx]
  rw [e, Nat.and_assoc, show (2 ^ 32 - 1 : Nat) &&& 0x8080808080808080 = 0x80808080 by decide, Nat.and_comm,
    ← e]

theorem cnt_lt32 (cd : Nat → UInt8) : Cw44 cd < 2 ^ 32 := by
  have hc := cw44_eq cd
  have l0 := cnt44_lt cd 0; have l1 := cnt44_lt cd 1; have l2 := cnt44_lt cd 2; have l3 := cnt44_lt cd 3
  omega

theorem dw_lt32 (C : Nat) (h : C < 2 ^ 32) : Dw C < 2 ^ 32 := by
  rw [dw_eq C (by omega)]; omega

/-- The word tested at pc 4494 is zero exactly when the counts are well formed. -/
theorem counts_test (cd : Nat → UInt8) (b : Nat) :
    wor (wand (wor (wshr 224 (cdword cd (b + 112))) (wsub (wshr 224 (cdword cd (b + 112)))
      (wshr 232 (cdword cd (b + 112))))) 0x8080808080808080)
      (if 80 < wand (wshr 224 (cdword cd (b + 112))) 255 then 1 else 0) = 0 ↔ CountsOK44 (cdS cd b) := by
  rw [shr232, cw_C, show wsub (Cw44 (cdS cd b)) (wshr 8 (Cw44 (cdS cd b))) = Dw (Cw44 (cdS cd b)) from rfl]
  have hC := cnt_lt32 (cdS cd b)
  have hD := dw_lt32 _ hC
  rw [and_g8 (wor _ _) (Nat.or_lt_two_pow hC hD), wand255]
  have b3 := cw44_bytes (cdS cd b) 3 (by decide)
  rw [show 28 + 3 = 31 from rfl] at b3
  rw [b3]
  show (wand 0x80808080 (wor (Cw44 (cdS cd b)) (Dw (Cw44 (cdS cd b))))) ||| _ = 0 ↔ _
  rw [or_zero, f1_zero44]
  unfold CountsOK44
  constructor
  · rintro ⟨⟨a, b, c, _⟩, h⟩
    refine ⟨a, b, c, Nat.le_of_not_lt fun hc => ?_⟩
    rw [if_pos hc] at h; exact absurd h (by decide)
  · rintro ⟨a, b, c, d⟩
    exact ⟨⟨a, b, c, by omega⟩, by rw [if_neg (by omega)]⟩

/-! The padding. -/

theorem and7f8 (y : Nat) : y &&& 0x7f8 = 8 * (y / 8 % 256) := by
  apply Nat.eq_of_testBit_eq
  intro k
  rw [Nat.testBit_and, show 8 * (y / 8 % 256) = (y / 2 ^ 3 % 2 ^ 8) <<< 3 by rw [Nat.shiftLeft_eq]; omega,
    Nat.testBit_shiftLeft, Nat.testBit_mod_two_pow, ← Nat.shiftRight_eq_div_pow, Nat.testBit_shiftRight]
  have c : (0x7f8 : Nat).testBit k = decide (3 ≤ k ∧ k < 11) := by
    by_cases hk : k < 12
    · have : ∀ k : Fin 12, (0x7f8 : Nat).testBit k.val = decide (3 ≤ k.val ∧ k.val < 11) := by decide
      exact this ⟨k, hk⟩
    · rw [Nat.testBit_lt_two_pow (show (0x7f8 : Nat) < 2 ^ k from
        Nat.lt_of_lt_of_le (by decide : (0x7f8 : Nat) < 2 ^ 12) (Nat.pow_le_pow_right (by decide) (by omega)))]
      simp; omega
  rw [c]
  by_cases h1 : 3 ≤ k
  · by_cases h2 : k < 11
    · simp [h1, h2, show 3 + (k - 3) = k by omega]; intro _; omega
    · simp [h1, h2]; intro _; omega
  · simp [h1]

theorem b_eq (cd : Nat → UInt8) (b : Nat) :
    wand (wshr 221 (cdword cd (b + 112))) 0x7f8 = wshl 3 (cnt44 (cdS cd b) 3) := by
  have b3 := cw44_bytes (cdS cd b) 3 (by decide)
  rw [show 28 + 3 = 31 from rfl, ← wand255, ← cw_C] at b3
  rw [← b3, shl3_eq _ (by rw [wand255]; exact bt_lt _ _)]
  show (if 221 < 256 then _ / 2 ^ 221 else 0) &&& 0x7f8 = 8 * ((if 224 < 256 then _ / 2 ^ 224 else 0) &&& 255)
  rw [if_pos (by decide), if_pos (by decide), and7f8, show (255 : Nat) = 2 ^ 8 - 1 from rfl,
    Nat.and_two_pow_sub_one_eq_mod, Nat.div_div_eq_div_mul]

theorem mid_eq (cd : Nat → UInt8) (c : Nat) (hc : c < 256) :
    wshl (wshl 3 (wmul (if 32 < c then 1 else 0)
      (wadd c 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0))) (cdword cd 64) = 0 ↔
      ∀ t, c ≤ 32 + t → t < 32 → (cd (64 + t)).toNat = 0 := by
  by_cases h : 32 < c
  · rw [if_pos h]
    have e : wshl 3 (wmul 1 (wadd c 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0)) =
        8 * (c - 32) := by
      show (if 3 < 256 then ((1 * ((c + 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0) % 2^256))
        % 2^256 * 2^3) % 2^256 else 0) = _
      rw [if_pos (by decide)]; omega
    rw [e, pad_shl cd 64 (c - 32)]
    constructor
    · intro h t h1 h2; exact h t (by omega) h2
    · intro h t h1 h2; exact h t (by omega) h2
  · rw [if_neg h]
    have e : wshl 3 (wmul 0 (wadd c 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0)) = 8 * 0 := by
      show (if 3 < 256 then ((0 * _) % 2^256 * 2^3) % 2^256 else 0) = 0
      rw [if_pos (by decide), Nat.zero_mul]
    rw [e, pad_shl cd 64 0]
    constructor
    · intro h t h1 h2; exact h t (by omega) h2
    · intro h t h1 h2; exact h t (by omega) h2

/-- The padding word computed at pc 4504..4636 is zero exactly when the index bytes from the last count on
    are zero. -/
theorem pad_test (cd : Nat → UInt8) (b : Nat) (h80 : cnt44 (cdS cd b) 3 ≤ 80) :
    wor (wshl (wand (wshr 221 (cdword cd (b + 112))) 0x7f8) (cdword cd (b + 32)))
      (wor (wshl (wshl 3 (wmul (if 32 < wand (wshr 224 (cdword cd (b + 112))) 255 then 1 else 0)
        (wadd (wand (wshr 224 (cdword cd (b + 112))) 255)
          0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0))) (cdword cd (b + 64)))
        (wand (2^256 - 1 - (wshl (wsub 640 (wand (wshr 221 (cdword cd (b + 112))) 0x7f8))
          0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff)) (cdword cd (b + 80)))) = 0 ↔
      PadOK44 (cdS cd b) := by
  have b3 := cw44_bytes (cdS cd b) 3 (by decide)
  rw [show 28 + 3 = 31 from rfl, ← wand255, ← cw_C] at b3
  rw [b_eq, b3, ← cdword_cdS, ← cdword_cdS, ← cdword_cdS]
  generalize cdS cd b = c' at *
  have l3 := cnt44_lt c' 3
  have wz : ∀ a b : Nat, wor a b = 0 ↔ a = 0 ∧ b = 0 := fun a b => or_zero a b
  rw [wz, wz, pad_lo44 c' _ l3, mid_eq c' _ l3,
    show wand (2^256 - 1 - (wshl (wsub 640 (wshl 3 (cnt44 c' 3)))
      0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff)) (cdword c' 80) =
      wand (cdword c' 80) (2 ^ 256 - 1 - wshl (wsub 640 (wshl 3 (cnt44 c' 3))) (2 ^ 256 - 1 - 0)) from
      Nat.and_comm _ _, pad_hi44 c' _ h80]
  unfold PadOK44
  constructor
  · rintro ⟨p3, p2, p1⟩ t h1 h2
    by_cases ht : t < 64
    · have := p3 (t - 32) (by omega) (by omega)
      rw [show 32 + (t - 32) = t by omega] at this
      exact this
    · by_cases ht2 : t < 96
      · have := p2 (t - 64) (by omega) (by omega)
        rw [show 64 + (t - 64) = t by omega] at this
        exact this
      · have := p1 (t - 80) (by omega) (by omega)
        rw [show 80 + (t - 80) = t by omega] at this
        exact this
  · intro hp
    exact ⟨fun t h1 h2 => hp (32 + t) (by omega) (by omega), fun t h1 h2 => hp (64 + t) (by omega) (by omega),
      fun t h1 h2 => hp (80 + t) (by omega) (by omega)⟩

/-! The rows. -/

theorem cnt_bt (cd : Nat → UInt8) (b i : Nat) (hi : i < 4) :
    bt i (cdword cd (b + 112)) = cnt44 (cdS cd b) i := by
  rw [← cdword_cdS, cdword_bt _ _ _ (by omega)]; rfl

theorem dw_bt (cd : Nat → UInt8) (b : Nat) (h : CountsOK44 (cdS cd b)) :
    bt 28 (wsub (wshr 224 (cdword cd (b + 112))) (wshr 232 (cdword cd (b + 112)))) = dlt44 (cdS cd b) 0 ∧
    bt 29 (wsub (wshr 224 (cdword cd (b + 112))) (wshr 232 (cdword cd (b + 112)))) = dlt44 (cdS cd b) 1 ∧
    bt 30 (wsub (wshr 224 (cdword cd (b + 112))) (wshr 232 (cdword cd (b + 112)))) = dlt44 (cdS cd b) 2 ∧
    wand (wsub (wshr 224 (cdword cd (b + 112))) (wshr 232 (cdword cd (b + 112)))) 255 = dlt44 (cdS cd b) 3 := by
  rw [shr232, cw_C, show wsub (Cw44 (cdS cd b)) (wshr 8 (Cw44 (cdS cd b))) = Dw (Cw44 (cdS cd b)) from rfl, wand255]
  exact ⟨dw44_bytes _ h 0 (by decide), dw44_bytes _ h 1 (by decide), dw44_bytes _ h 2 (by decide),
    dw44_bytes _ h 3 (by decide)⟩

/-- The mask and the order test of row i through the shifted calldata. -/
theorem row_cdS (cd : Nat → UInt8) (b i : Nat) (h : CountsOK44 (cdS cd b)) (hi : i < 4) :
    orRange cd (b + cnt44 (cdS cd b) i + 32 - dlt44 (cdS cd b) i) (dlt44 (cdS cd b) i) = rowMask44 (cdS cd b) i ∧
    (RowInc cd (b + cnt44 (cdS cd b) i + 32 - dlt44 (cdS cd b) i) (b + cnt44 (cdS cd b) i + 32) ↔
      RowOK44 (cdS cd b) i) := by
  have hd := (dlt44_le _ h i hi).2
  have ra : rowA44 (cdS cd b) i = 32 + (cnt44 (cdS cd b) i - dlt44 (cdS cd b) i) := rfl
  unfold rowMask44 RowOK44
  rw [ra, orRange_cdS, rowInc_cdS, show b + (32 + (cnt44 (cdS cd b) i - dlt44 (cdS cd b) i)) =
    b + cnt44 (cdS cd b) i + 32 - dlt44 (cdS cd b) i by omega, show b + (32 + cnt44 (cdS cd b) i) =
    b + cnt44 (cdS cd b) i + 32 by omega]
  exact ⟨rfl, Iff.rfl⟩

end L23c
