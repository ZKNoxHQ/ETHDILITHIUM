/- SPDX-License-Identifier: MIT
   What a pass leaves, as states; the digest; the word `differ`. -/
import H4.Buf
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

/-- From the bits of the goals of a pass to the states. -/
theorem st4_of (cd : Nat → UInt8) (m0 m' : Nat → Nat) (l : Lay) (f : Nat → Nat → Nat → List Nat) (F : Nat → State)
    (hg : ∀ g ∈ lanesG l f, ∀ p, p < 256 → (wordAt m' g.a).testBit p = xorS cd m0 (g.e p))
    (hF : ∀ i, i < 25 → ∀ k, k < 4 → F k i < 2^64)
    (h : ∀ i, i < 25 → ∀ k, k < 4 → ∀ z, z < 64 → xorS cd m0 (f i k z) = (F k i).testBit z) : St4 m' l.A F := by
  intro i hi k hk
  apply lane_ext _ _ (X4.lane4_lt _ _) (hF i hi k hk)
  intro z hz
  rw [X4.lane4_bit _ _ _ hz, hg ⟨l.A + 32 * i, wordE (f i)⟩ (List.mem_map.mpr ⟨i, List.mem_range.mpr hi, rfl⟩) _ (by omega)]
  show xorS cd m0 (f i ((4 * z + k) % 4) ((4 * z + k) / 4)) = _
  rw [show (4 * z + k) % 4 = k by omega, show (4 * z + k) / 4 = z by omega, h i hi k hk z hz]

theorem kept_of (cd : Nat → UInt8) (m0 m' : Nat → Nat) (l : Lay) (H : List Nat)
    (hg : ∀ g ∈ keptG l, ∀ p, p < 256 → (wordAt m' g.a).testBit p = xorS cd m0 (g.e p))
    (hc : ∀ x, x < 600 → (cd (l.hint + x)).toNat = H.getD x 0) : KeptAt m' l H := by
  intro i hi h k hk z hz
  have hm : i ∈ [3, 7, 11, 15, 19, 23, 24] := by
    have : ∀ i, i < 25 → (i % 4 = 3 ∨ i = 24) → i ∈ [3, 7, 11, 15, 19, 23, 24] := by decide
    exact this i hi h
  rw [hg _ (List.mem_map.mpr ⟨i, hm, rfl⟩) _ (by omega)]
  show xorS cd m0 (if (4 * z + k) % 4 = 0 then [] else hCd l i ((4 * z + k) % 4) ((4 * z + k) / 4)) = _
  rw [show (4 * z + k) % 4 = k by omega, show (4 * z + k) / 4 = z by omega, if_neg (by omega)]
  exact hCd_bit cd m0 l H hc i k z hi hk hz

theorem kept_frame (m m' : Nat → Nat) (l : Lay) (H : List Nat) (h : KeptAt m l H)
    (hf : ∀ x, l.K ≤ x → x < l.K + 256 → m' x = m x) : KeptAt m' l H := by
  intro i hi hs k hk z hz
  rw [← h i hi hs k hk z hz]
  congr 1
  apply Rec.wordAt_congr
  intro t ht
  apply hf <;> (unfold slot; split <;> omega)

/-- The bytes that a state gives, up to a whole rate. -/
def rate (S : State) : List Nat := squeeze S 136

theorem squeeze_getD (S : State) (n j : Nat) (h : j < n) : (squeeze S n).getD j 0 = S (j / 8) / 256 ^ (j % 8) % 256 := by
  unfold squeeze; rw [getD_range_map n _ j h]

theorem squeeze_lt (S : State) (n : Nat) : ∀ v ∈ squeeze S n, v < 256 := by
  intro v hv
  obtain ⟨j, _, rfl⟩ := List.mem_map.mp hv
  exact Nat.mod_lt _ (by decide)

theorem squeeze_length (S : State) (n : Nat) : (squeeze S n).length = n := by simp [squeeze]

theorem squeeze_bit (S : State) (n j t : Nat) (h : j < n) (ht : t < 8) :
    ((squeeze S n).getD j 0).testBit t = (S (j / 8)).testBit (8 * (j % 8) + t) := by
  rw [squeeze_getD S n j h, show (256 : Nat) = 2^8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  simp [ht, Nat.add_comm]

/-- The first lanes of the squeezed bytes are the ones of the state. -/
theorem laneOf_squeeze (S : State) (hS : ∀ i, S i < 2^64) (n i : Nat) (h : 8 * i + 8 ≤ n) : laneOf (squeeze S n) i = S i := by
  apply lane_ext _ _ (laneOf_lt _ (squeeze_lt S n) i) (hS i)
  intro z hz
  rw [laneOf_testBit _ (squeeze_lt S n) i z hz, squeeze_bit S n _ _ (by omega) (Nat.mod_lt _ (by decide)),
    show (8 * i + z / 8) / 8 = i by omega, show 8 * ((8 * i + z / 8) % 8) + z % 8 = z by omega]

/-- Bytes of a word whose bits are known. -/
theorem byte_ext (m : Nat → Nat) (hm : ∀ x, m x < 256) (a y v : Nat) (hy : y < 32) (hv : v < 256)
    (h : ∀ t, t < 8 → (wordAt m a).testBit (8 * (31 - y) + t) = v.testBit t) : m (a + y) = v := by
  apply Nat.eq_of_testBit_eq
  intro t
  by_cases ht : t < 8
  · rw [← h t ht, wordAt_testBit m hm a _ (by omega), show a + 31 - (8 * (31 - y) + t) / 8 = a + y by omega,
      show (8 * (31 - y) + t) % 8 = t by omega]
  · have hp : 2^8 ≤ 2^t := Nat.pow_le_pow_right (by decide) (by omega)
    rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (hm _) hp), Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hv hp)]

/-- 32 bytes of the output. -/
theorem out_of (cd : Nat → UInt8) (m0 m' : Nat → Nat) (hm0 : ∀ x, m0 x < 256) (hm : ∀ x, m' x < 256) (l : Lay)
    (F : Nat → State) (hF : St4 m0 l.A F) (a g n : Nat) (hn : n ≤ 17)
    (hg : ∀ p, p < 256 → (wordAt m' (outG l a g n).a).testBit p = xorS cd m0 ((outG l a g n).e p)) :
    ∀ y, y < 32 → m' (a + y) = if g + y / 8 < n then (squeeze (F 3) 136).getD (8 * g + y) 0 else 0 := by
  intro y hy
  apply byte_ext m' hm a y _ hy
  · split
    · exact getD_lt _ (squeeze_lt _ _) _
    · decide
  intro t ht
  have := hg (8 * (31 - y) + t) (by omega)
  rw [show (outG l a g n).a = a from rfl] at this
  rw [this]
  show xorS cd m0 (if g + (31 - (8 * (31 - y) + t) / 8) / 8 < n then _ else _) = _
  rw [show 31 - (8 * (31 - y) + t) / 8 = y by omega, show (8 * (31 - y) + t) % 8 = t by omega]
  split
  · rw [sA_bit cd m0 hm0 l F hF _ 3 _ (by omega) (by decide) (by omega), squeeze_bit _ _ _ _ (by omega) ht,
      show (8 * g + y) / 8 = g + y / 8 by omega, show (8 * g + y) % 8 = y % 8 by omega]
  · rw [xorS_nil, Nat.zero_testBit]

/-- All the sums of two states vanish if and only if the states are equal. -/
theorem seq_iff (S S' : State) (h1 : ∀ i, i < 25 → S i < 2^64) (h2 : ∀ i, i < 25 → S' i < 2^64) :
    (∀ i, i < 25 → ∀ z, z < 64 → Bool.xor ((S i).testBit z) ((S' i).testBit z) = false) ↔ SEq S S' := by
  constructor
  · intro h i hi
    apply lane_ext _ _ (h1 i hi) (h2 i hi)
    intro z hz
    have := h i hi z hz
    cases h3 : (S i).testBit z <;> cases h4 : (S' i).testBit z <;> simp [h3, h4] at this ⊢
  · intro h i hi z _
    rw [h i hi, Bool.xor_self]

end MLDSA.KS.H4
