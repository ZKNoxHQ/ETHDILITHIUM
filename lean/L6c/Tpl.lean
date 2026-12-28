/- SPDX-License-Identifier: MIT
   L6c: the state that derive starts from is the padded SHAKE128 state of rho, column, row.

   The template has lanes 0 to 3 from the 32 bytes of rho (little endian), lane 20 = 2^63 (the final bit
   of pad10*1), and derive sets lane 4 to column + 256 row + 0x1f·2^16; FIPS 202 pads the 34 bytes
   rho ‖ col ‖ row of one block of 168 bytes with 0x1f after the message and 0x80 in the last byte. -/
import L6c.DTurn

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Host

/-- The lanes of the template of rho. -/
def tplLanes (rho : Bytes) : Nat → Nat := fun i =>
  if i < 4 then le64 (fun x => (rho.getD x 0).toNat) (8 * i) else if i = 20 then 2^63 else 0

theorem tplLanes_lt (rho : Bytes) (i : Nat) : tplLanes rho i < 2^64 := by
  unfold tplLanes
  split
  · exact le64_lt _ _ (fun x => UInt8.toNat_lt _)
  · split <;> decide

theorem inject_eq (a : Array UInt64) (i : Nat) (b : UInt8) : Shake.inject a i b = kInject a i b :=
  (kInject_eq a i b).symm

theorem injAll_size : ∀ (a : Array UInt64) (bs : List UInt8) (pos : Nat), (L11.injAll a bs pos).size = a.size
  | _, [], _ => rfl
  | a, b :: bs, pos => by rw [L11.injAll, injAll_size, inject_size]

/-- Byte u of lane w after bytes are XORed in from position pos. -/
theorem byteL_injAll : ∀ (bs : List UInt8) (a : Array UInt64) (pos : Nat), a.size = 25 → pos + bs.length ≤ 200 →
    ∀ w u, u < 8 → byteL (fnA (L11.injAll a bs pos) w) u = byteL (fnA a w) u ^^^
      (if pos ≤ 8 * w + u ∧ 8 * w + u < pos + bs.length then (bs.getD (8 * w + u - pos) 0).toNat else 0)
  | [], a, pos, _, _, w, u, _ => by
    rw [L11.injAll, if_neg (by simp), Nat.xor_zero]
  | b :: bs, a, pos, ha, hl, w, u, hu => by
    rw [L11.injAll, byteL_injAll bs _ (pos + 1) (by rw [inject_size]; exact ha) (by simp at hl; omega) w u hu,
      inject_eq, byteL_inject a pos b (by rw [ha]; simp at hl; omega) w u hu, Nat.xor_assoc]
    congr 1
    simp only [List.length_cons]
    by_cases h1 : 8 * w + u = pos
    · rw [if_pos ⟨by omega, by omega⟩, if_neg (by omega), if_pos ⟨by omega, by omega⟩, Nat.xor_zero, h1, Nat.sub_self]
      rfl
    · rw [if_neg (by omega), Nat.zero_xor]
      by_cases h2 : pos + 1 ≤ 8 * w + u ∧ 8 * w + u < pos + 1 + bs.length
      · rw [if_pos h2, if_pos ⟨by omega, by omega⟩, show 8 * w + u - pos = (8 * w + u - (pos + 1)) + 1 by omega,
          List.getD_cons_succ]
      · rw [if_neg h2, if_neg (by omega)]

theorem fnA_zero (w : Nat) : fnA (Array.replicate 25 (0 : UInt64)) w = 0 := by
  unfold fnA
  rw [Array.getD_eq_getD_getElem?]
  by_cases h : w < 25
  · rw [Array.getElem?_replicate, if_pos h]; rfl
  · rw [Array.getElem?_replicate, if_neg h]; rfl

theorem byteL_zero (u : Nat) : byteL 0 u = 0 := by unfold byteL; simp

theorem byteL_lt (x u : Nat) : byteL x u < 256 := Nat.mod_lt _ (by decide)

theorem byteL_lane4 (f l u : Nat) (h1 : f % l < 256) (h2 : f / l < 256) (hu : u < 8) :
    byteL (lane4 f l) u = if u = 0 then f % l else if u = 1 then f / l else if u = 2 then 0x1f else 0 := by
  unfold byteL lane4
  rcases u8cases u hu with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
  simp only [Nat.reduceEqDiff, if_true, if_false, reduceIte] <;> omega

theorem byteL_top (u : Nat) (hu : u < 8) : byteL (2^63) u = if u = 7 then 0x80 else 0 := by
  unfold byteL
  rcases u8cases u hu with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> decide

/-- **The template with lane 4 is the padded state** of rho ‖ col ‖ row. -/
theorem padded_lanes (rho : Bytes) (hρ : rho.length = 32) (f l : Nat) (h1 : f % l < 256) (h2 : f / l < 256)
    (w : Nat) (hw : w < 25) :
    fnA (Shake.padded 168 (rho ++ [UInt8.ofNat (f % l), UInt8.ofNat (f / l)])) w =
      lane4St (tplLanes rho) (lane4 f l) w := by
  have hlen : (rho ++ [UInt8.ofNat (f % l), UInt8.ofNat (f / l)]).length = 34 := by simp [hρ]
  unfold Shake.padded
  rw [L11.absorb_last 168 _ _ (by omega), hlen]
  simp only
  have hs : (L11.injAll (Array.replicate 25 (0 : UInt64)) (rho ++ [UInt8.ofNat (f % l), UInt8.ofNat (f / l)]) 0).size
      = 25 := by rw [injAll_size]; simp
  have hT : lane4St (tplLanes rho) (lane4 f l) w < 2^64 := by
    unfold lane4St; split
    · exact lane4_lt f l h1 h2
    · exact tplLanes_lt rho w
  apply byteL_inj _ _ (fnA_lt _ _) hT
  intro u hu
  rw [inject_eq, inject_eq, byteL_inject _ 167 0x80 (by rw [kInject_size, hs]; decide) w u hu,
    byteL_inject _ 34 0x1f (by rw [hs]; decide) w u hu,
    byteL_injAll _ _ 0 (by simp) (by rw [hlen]; decide) w u hu, fnA_zero, byteL_zero, Nat.zero_xor, hlen]
  have hrho : ∀ x, x < 32 → ((rho ++ [UInt8.ofNat (f % l), UInt8.ofNat (f / l)]).getD x 0) = rho.getD x 0 := by
    intro x hx
    rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD]
  unfold lane4St tplLanes
  by_cases h4 : w = 4
  · subst h4
    rw [if_pos rfl, byteL_lane4 f l u h1 h2 hu]
    rcases u8cases u hu with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    simp [List.getD_eq_getElem?_getD, hρ, UInt8.toNat_ofNat', Nat.mod_eq_of_lt h1,
      Nat.mod_eq_of_lt h2]
  · rw [if_neg h4]
    by_cases hw4 : w < 4
    · rw [if_pos hw4, byteL_le64 _ (fun x => UInt8.toNat_lt _) _ u hu, if_pos ⟨by omega, by omega⟩, Nat.sub_zero,
        hrho _ (by omega), if_neg (by omega), if_neg (by omega), Nat.xor_zero, Nat.xor_zero]
    · rw [if_neg hw4, if_neg (by omega), if_neg (by omega), Nat.zero_xor]
      by_cases h20 : w = 20
      · subst h20
        rw [if_pos rfl, byteL_top u hu]
        by_cases h7 : u = 7
        · rw [if_pos ⟨rfl, by omega⟩, if_pos h7]; rfl
        · rw [if_neg (by omega), if_neg h7]; rfl
      · rw [if_neg h20, if_neg (by omega), byteL_zero]; rfl

/-- Equal lanes give equal blocks. -/
theorem blocksF_congr (T T' : Nat → Nat) (h : ∀ i, i < 25 → T i = T' i) (b : Nat) :
    blocksF keccakF T b = blocksF keccakF T' b := by
  cases b with
  | zero => rfl
  | succ b => rw [blocksF, blocksF, keccakF_congr T T' h]

end L6c
