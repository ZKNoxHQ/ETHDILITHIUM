/- SPDX-License-Identifier: MIT
   L6c: the converse direction of `many_polyA`. When the model of Wire.lean reads the polynomials of A
   from calldata bytes without an error, every derived polynomial has a nonzero count byte and the
   polynomials end where the walk of the bytecode (`ptrAt`) ends (`many_polyA_inv`). -/
import L6c.Model

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem cdBytes_drop (cd : Nat → UInt8) (a L n : Nat) : (Wire.cdBytes cd a L).drop n = Wire.cdBytes cd (a + n) (L - n) := by
  apply List.ext_getElem
  · simp [Wire.cdBytes]
  · intro i h1 h2
    simp only [Wire.cdBytes, List.getElem_drop, List.getElem_map, List.getElem_range]
    rw [Nat.add_assoc]

theorem cdBytes_take (cd : Nat → UInt8) (a L n : Nat) (h : n ≤ L) : (Wire.cdBytes cd a L).take n = Wire.cdBytes cd a n := by
  apply List.ext_getElem
  · simp [Wire.cdBytes]; omega
  · intro i h1 h2
    simp [Wire.cdBytes]

theorem take_inv (cd : Nat → UInt8) (a L n : Nat) (c r : Bytes) (h : Wire.take n (Wire.cdBytes cd a L) = .ok (c, r)) :
    n ≤ L ∧ c = Wire.cdBytes cd a n ∧ r = Wire.cdBytes cd (a + n) (L - n) := by
  unfold Wire.take at h
  rw [Wire.cdBytes_length] at h
  split at h
  · rename_i hn
    injection h with h
    injection h with h1 h2
    exact ⟨hn, by rw [← h1, cdBytes_take _ _ _ _ hn], by rw [← h2, cdBytes_drop]⟩
  · cases h

theorem polyA_inv (a c : Nat) (ha : 255 ≤ a) (rho : Bytes) (hρ : rho.length = 32) (cd : Nat → UInt8)
    (p : Level) (mask f ptr L : Nat) (x : List Nat) (r : Bytes) (h1 : f % p.l < 256) (h2 : f / p.l < 256)
    (h : Wire.polyA (fips a c) rho p mask f (Wire.cdBytes cd ptr L) = .ok (x, r)) :
    (mbit mask f = false → (cd ptr).toNat ≠ 0) ∧ nextP cd (tplLanes rho) p.l (mbit mask) f ptr ≤ ptr + L ∧
      r = Wire.cdBytes cd (nextP cd (tplLanes rho) p.l (mbit mask) f ptr) (ptr + L - nextP cd (tplLanes rho) p.l (mbit mask) f ptr) := by
  rw [nextP_len]
  unfold Wire.polyA at h
  by_cases hm : mask / 2 ^ f % 2 = 1
  · have hb : mbit mask f = true := decide_eq_true hm
    rw [if_pos hm] at h
    unfold Wire.poly23 at h
    cases ht : Wire.take 736 (Wire.cdBytes cd ptr L) with
    | error e => rw [ht] at h; cases h
    | ok v =>
      obtain ⟨c', r'⟩ := v
      rw [ht] at h
      simp only [Wire.andThen] at h
      injection h with h
      injection h with _ hr
      obtain ⟨hn, _, hr'⟩ := take_inv cd ptr L 736 c' r' ht
      rw [if_pos hb]
      refine ⟨fun hf => (by rw [hb] at hf; cases hf), by omega, ?_⟩
      rw [← hr, hr', show ptr + L - (ptr + 736) = L - 736 by omega]
  · have hb : mbit mask f = false := by unfold mbit; simpa using hm
    rw [if_neg hm] at h
    unfold Wire.derived at h
    cases ht : Wire.take 1 (Wire.cdBytes cd ptr L) with
    | error e => rw [ht] at h; cases h
    | ok v =>
      obtain ⟨c1, r1⟩ := v
      rw [ht] at h
      obtain ⟨hn1, hc1, hr1⟩ := take_inv cd ptr L 1 c1 r1 ht
      simp only [Wire.andThen] at h
      rw [hc1] at h
      have hc : (Wire.cdBytes cd ptr 1).getD 0 0 = cd ptr := by simp [Wire.cdBytes]
      rw [hc] at h
      by_cases hz : (cd ptr).toNat = 0
      · rw [if_pos hz] at h; cases h
      rw [if_neg hz] at h
      have hm' : (fips a c).matrix (rho ++ [UInt8.ofNat (f % p.l), UInt8.ofNat (f / p.l)]) =
          shake128 (rho ++ [UInt8.ofNat (f % p.l), UInt8.ofNat (f / p.l)]) (168 * a) := rfl
      simp only [hm', accAt_eq rho hρ a ha cd p.l f ptr h1 h2, shake128_length] at h
      have hbl : (cd ptr).toNat ≤ a := Nat.le_trans (Nat.le_of_lt_succ (UInt8.toNat_lt _)) ha
      rw [if_neg (by omega)] at h
      cases ht2 : Wire.take (23 * (32 - (accAt cd rho p.l f ptr).length / 8)) r1 with
      | error e => rw [ht2] at h; cases h
      | ok v2 =>
        obtain ⟨c2, r2⟩ := v2
        rw [ht2] at h
        injection h with h
        injection h with _ hr
        rw [hr1] at ht2
        obtain ⟨hn2, _, hr2⟩ := take_inv cd (ptr + 1) (L - 1) _ c2 r2 ht2
        rw [if_neg (by rw [hb]; decide)]
        refine ⟨fun _ => hz, by omega, ?_⟩
        rw [← hr, hr2]
        congr 1
        · omega
        · omega

theorem many_polyA_inv (a c : Nat) (ha : 255 ≤ a) (rho : Bytes) (hρ : rho.length = 32) (cd : Nat → UInt8)
    (p : Level) (mask : Nat) :
    ∀ (m f ptr L : Nat) (xs : List (List Nat)) (rest : Bytes),
      (∀ j, j < m → (f + j) % p.l < 256 ∧ (f + j) / p.l < 256) →
      Wire.many (Wire.polyA (fips a c) rho p mask) f m (Wire.cdBytes cd ptr L) = .ok (xs, rest) →
      (∀ j, j < m → mbit mask (f + j) = false →
        (cd (ptrAt cd (tplLanes rho) p.l (mbit mask) f ptr j)).toNat ≠ 0) ∧
      ptrAt cd (tplLanes rho) p.l (mbit mask) f ptr m ≤ ptr + L ∧
      rest = Wire.cdBytes cd (ptrAt cd (tplLanes rho) p.l (mbit mask) f ptr m)
        (ptr + L - ptrAt cd (tplLanes rho) p.l (mbit mask) f ptr m) := by
  intro m
  induction m with
  | zero =>
    intro f ptr L xs rest _ h
    simp only [Wire.many] at h
    injection h with h
    injection h with _ hr
    refine ⟨fun j hj => absurd hj (by omega), by simp [ptrAt], ?_⟩
    simp only [ptrAt]
    rw [← hr, show ptr + L - ptr = L by omega]
  | succ m ih =>
    intro f ptr L xs rest hfl h
    simp only [Wire.many] at h
    cases hp : Wire.polyA (fips a c) rho p mask f (Wire.cdBytes cd ptr L) with
    | error e => rw [hp] at h; cases h
    | ok v =>
      obtain ⟨x, r1⟩ := v
      rw [hp] at h
      simp only [Wire.andThen] at h
      have hf0 := hfl 0 (by omega)
      rw [Nat.add_zero] at hf0
      obtain ⟨hc, hle, hr1⟩ := polyA_inv a c ha rho hρ cd p mask f ptr L x r1 hf0.1 hf0.2 hp
      cases hq : Wire.many (Wire.polyA (fips a c) rho p mask) (f + 1) m r1 with
      | error e => rw [hq] at h; cases h
      | ok w =>
        obtain ⟨xs', rest'⟩ := w
        rw [hq] at h
        simp only [Wire.andThen] at h
        injection h with h
        injection h with _ hr
        rw [hr1] at hq
        obtain ⟨hc', hle', hr'⟩ := ih (f + 1) _ _ xs' rest'
          (fun j hj => by rw [show f + 1 + j = f + (j + 1) by omega]; exact hfl (j + 1) (by omega)) hq
        refine ⟨?_, ?_, ?_⟩
        · intro j hj hb
          cases j with
          | zero => exact hc (by simpa using hb)
          | succ j =>
            have := hc' j (by omega) (by rw [show f + 1 + j = f + (j + 1) by omega]; exact hb)
            simpa [ptrAt] using this
        · simp only [ptrAt]; omega
        · simp only [ptrAt]
          rw [← hr, hr']
          congr 1
          omega

end L6c
