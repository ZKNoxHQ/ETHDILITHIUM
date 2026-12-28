/- SPDX-License-Identifier: MIT
   The 128 bytes written by the inlined inverse kernel are Noble's w1
   encoding (w1Encode with 4-bit coefficients) of UseHint applied to the
   scaled inverse NTT of the row, coefficient by coefficient. -/
import MLDSA.KS.Inv.InlineInv

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

theorem packN4_cons2 (x z : Nat) (rest : List Nat) :
    packN 4 (x :: z :: rest) = (x % 16 + 16 * (z % 16)) + 256 * packN 4 rest := by
  simp only [packN, List.foldr_cons]
  omega

theorem packN_byte : ∀ (b : Nat) (a : List Nat), 2 * b + 1 < a.length →
    (packN 4 a >>> (8 * b)) % 256 = a.getD (2 * b) 0 % 16 + 16 * (a.getD (2 * b + 1) 0 % 16)
  | b, [], h => by simp at h
  | b, [_], h => by simp at h
  | 0, x :: z :: rest, _ => by
    rw [packN4_cons2, Nat.mul_zero, Nat.shiftRight_zero]
    simp only [List.getD_cons_zero, Nat.mul_zero, Nat.zero_add, List.getD_cons_succ]
    omega
  | b + 1, x :: z :: rest, h => by
    rw [packN4_cons2, Nat.shiftRight_eq_div_pow, show 8 * (b + 1) = 8 + 8 * b by omega, Nat.pow_add,
      ← Nat.div_div_eq_div_mul, show (x % 16 + 16 * (z % 16) + 256 * packN 4 rest) / 2 ^ 8 = packN 4 rest by omega,
      ← Nat.shiftRight_eq_div_pow, packN_byte b rest (by simp at h; omega)]
    simp only [show 2 * (b + 1) = 2 * b + 1 + 1 by omega, List.getD_cons_succ]

/-- Noble's w1 coefficients of the row whose word n holds lanes y n 0..3. -/
def w1Coeffs (y : Nat → Nat → Nat) (mask : Nat) : List Nat :=
  (List.range 256).map fun k => hintNoble .l65 (invScaled (vOf y) k) (mask.testBit k)

theorem w1_noble (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417) (mask : Nat) :
    (List.range 128).map (fun b => UInt8.ofNat (w1Byte y mask b)) = emitLE 128 (packN 4 (w1Coeffs y mask)) := by
  unfold emitLE
  apply List.map_congr_left
  intro b hb
  rw [List.mem_range] at hb
  have hlen : (w1Coeffs y mask).length = 256 := by simp [w1Coeffs]
  have e := packN_byte b (w1Coeffs y mask) (by omega)
  have g (k : Nat) (hk : k < 256) : (w1Coeffs y mask).getD k 0 = nibK y mask k := by
    rw [nibK_noble y hy mask k hk]
    simp [w1Coeffs, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hk]
  rw [g _ (by omega), g _ (by omega), Nat.mod_eq_of_lt (nibK_lt _ _ _), Nat.mod_eq_of_lt (nibK_lt _ _ _)] at e
  apply UInt8.toNat.inj
  rw [u8, u8, e]
  unfold w1Byte
  have := nibK_lt y mask (2 * b); have := nibK_lt y mask (2 * b + 1)
  omega

/-- Noble's w1 bytes of the row, as numbers. -/
def w1Bytes (y : Nat → Nat → Nat) (mask : Nat) : List Nat :=
  (emitLE 128 (packN 4 (w1Coeffs y mask))).map UInt8.toNat

/-- The inlined kernel on a row: Noble's w1 bytes at [0, 128). -/
theorem inl_row (zs : Nat) (hz : 2040 ≤ zs) (cd' : Nat → UInt8) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417)
    (hrow : ∀ n, n < 64 → wordAt M (rowsZ zs n) = pk (y n 0) (y n 1) (y n 2) (y n 3)) (S : List Nat) :
    ∃ st mem', st.length = 7 ∧ run cd' (inlZ zs) (.running ⟨S, M⟩) = .running ⟨st ++ S, mem'⟩ ∧
      Fixed M mem' ∧ (∀ a, mem' a < 256) ∧
      (List.range 128).map (fun b => mem' b) = w1Bytes y (wordAt M 2072) := by
  obtain ⟨st, mem', hl, hr, hf, hby, hb⟩ := inl_inverse zs hz cd' M hM y hy hrow S
  refine ⟨st, mem', hl, hr, hf, hby, ?_⟩
  unfold w1Bytes
  rw [← w1_noble y hy, List.map_map]
  apply List.map_congr_left
  intro b h
  have hb' := hb b (List.mem_range.mp h)
  simp only [Function.comp, u8]
  rw [hb']
  have := nibK_lt y (wordAt M 2072) (2 * b); have := nibK_lt y (wordAt M 2072) (2 * b + 1)
  unfold w1Byte
  omega

/-- The shared inverse kernel of DFX (fast/inverse.hex) on its calldata
    windows: the 128 returned bytes are Noble's w1 encoding of UseHint of the
    scaled inverse NTT of the row, with the hint bits of the word at 2072. -/
theorem inv_exec_noble (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) :
    exec invImage cd = .returned ((List.range 128).map fun b => w1Byte y (cdword cd 2072) b) ∧
      (List.range 128).map (fun b => UInt8.ofNat (w1Byte y (cdword cd 2072) b)) =
        emitLE 128 (packN 4 (w1Coeffs y (cdword cd 2072))) :=
  ⟨(inv_exec cd y h).trans (tail_spec y (fun _ => 0) (fun _ => Nat.zero_lt_succ _) cd), w1_noble y h.lt _⟩

end MLDSA.KS.Inv
