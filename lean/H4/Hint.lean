/- SPDX-License-Identifier: MIT
   The 600 bytes of the hint and the 3 x 1600 bits of the three states: one bijection, hence one hint for
   three given states. -/
import H4.Bits
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA.KS.Host

/-- Lane i of the state k = 1, 2, 3 that a hint gives. -/
def hintLane (H : List Nat) (k i : Nat) : Nat := bitsN (fun z => (H.getD (hb i k z).1 0).testBit (hb i k z).2) 64

theorem hintLane_lt (H : List Nat) (k i : Nat) : hintLane H k i < 2^64 := bitsN_lt _ _

theorem hintLane_testBit (H : List Nat) (k i z : Nat) (hz : z < 64) :
    (hintLane H k i).testBit z = (H.getD (hb i k z).1 0).testBit (hb i k z).2 := bitsN_testBit _ _ _ hz

/-- Lane, state and bit held by bit t of byte b. -/
def hi (b t : Nat) : Nat × Nat × Nat :=
  if b < 576 then
    let q := b / 96
    let j := b % 96 / 32
    let p := 8 * (31 - b % 32) + t
    if p % 4 = 0 then (4 * q + 3, j + 1, p / 4) else (4 * q + j, p % 4, p / 4)
  else
    let p := 8 * (599 - b) + t
    if p % 4 = 0 then (24, p / 64 + 1, p % 64 / 4) else (24, p % 4, p / 4 + 16)

/-- The hint for three states. -/
def encHint (S : Nat → State) : List Nat :=
  (List.range 600).map fun b => bitsN (fun t => (S (hi b t).2.1 (hi b t).1).testBit (hi b t).2.2) 8

def hbTest : Bool := (List.range 25).all fun i => [1, 2, 3].all fun k => (List.range 64).all fun z =>
  Nat.blt (hb i k z).1 600 && Nat.blt (hb i k z).2 8 && Nat.beq (hi (hb i k z).1 (hb i k z).2).1 i &&
    Nat.beq (hi (hb i k z).1 (hb i k z).2).2.1 k && Nat.beq (hi (hb i k z).1 (hb i k z).2).2.2 z

def hiTest : Bool := (List.range 600).all fun b => (List.range 8).all fun t =>
  Nat.blt (hi b t).1 25 && Nat.ble 1 (hi b t).2.1 && Nat.ble (hi b t).2.1 3 && Nat.blt (hi b t).2.2 64 &&
    Nat.beq (hb (hi b t).1 (hi b t).2.1 (hi b t).2.2).1 b && Nat.beq (hb (hi b t).1 (hi b t).2.1 (hi b t).2.2).2 t

theorem hbTest_ok : hbTest = true := by decide +kernel
theorem hiTest_ok : hiTest = true := by decide +kernel

theorem hb_spec (i k z : Nat) (h : i < 25) (hk : 1 ≤ k ∧ k ≤ 3) (hz : z < 64) :
    (hb i k z).1 < 600 ∧ (hb i k z).2 < 8 ∧ hi (hb i k z).1 (hb i k z).2 = (i, k, z) := by
  have := hbTest_ok
  simp only [hbTest, List.all_eq_true, List.mem_range, Bool.and_eq_true, Nat.blt_eq, Nat.beq_eq] at this
  obtain ⟨⟨⟨⟨a, b⟩, c⟩, d⟩, e⟩ := this i h k (by simp; omega) z hz
  exact ⟨a, b, Prod.ext c (Prod.ext d e)⟩

theorem hi_spec (b t : Nat) (h : b < 600) (ht : t < 8) :
    (hi b t).1 < 25 ∧ (1 ≤ (hi b t).2.1 ∧ (hi b t).2.1 ≤ 3) ∧ (hi b t).2.2 < 64 ∧
      hb (hi b t).1 (hi b t).2.1 (hi b t).2.2 = (b, t) := by
  have := hiTest_ok
  simp only [hiTest, List.all_eq_true, List.mem_range, Bool.and_eq_true, Nat.blt_eq, Nat.beq_eq, Nat.ble_eq] at this
  obtain ⟨⟨⟨⟨⟨a, a1⟩, a2⟩, c⟩, d⟩, e⟩ := this b h t ht
  exact ⟨a, ⟨a1, a2⟩, c, Prod.ext d e⟩

theorem encHint_length (S : Nat → State) : (encHint S).length = 600 := by simp [encHint]

theorem encHint_lt (S : Nat → State) : ∀ v ∈ encHint S, v < 256 := by
  intro v hv
  obtain ⟨b, _, rfl⟩ := List.mem_map.mp hv
  exact bitsN_lt _ 8

/-- The hint made from three states gives them back. -/
theorem hintLane_enc (S : Nat → State) (k i : Nat) (hk : 1 ≤ k ∧ k ≤ 3) (h : i < 25) (hS : S k i < 2^64) :
    hintLane (encHint S) k i = S k i := by
  apply lane_ext _ _ (hintLane_lt _ _ _) hS
  intro z hz
  obtain ⟨a, b, c⟩ := hb_spec i k z h hk hz
  rw [hintLane_testBit _ _ _ _ hz, encHint, getD_range_map 600 _ _ a, bitsN_testBit _ _ _ b, c]

/-- Two hints for the same states are the same bytes. -/
theorem hint_unique (H : List Nat) (hl : H.length = 600) (hv : ∀ v ∈ H, v < 256) (S : Nat → State)
    (h : ∀ k, 1 ≤ k ∧ k ≤ 3 → ∀ i, i < 25 → hintLane H k i = S k i) : H = encHint S := by
  apply List.ext_getElem (by rw [hl, encHint_length])
  intro b h1 h2
  have e1 : H[b] = H.getD b 0 := by rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h1]; rfl
  have e2 : (encHint S)[b] = (encHint S).getD b 0 := by rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]; rfl
  have hb6 : b < 600 := by omega
  rw [e1, e2]
  apply Nat.eq_of_testBit_eq
  intro t
  by_cases ht : t < 8
  · obtain ⟨a, k, c, d⟩ := hi_spec b t hb6 ht
    rw [encHint, getD_range_map 600 _ _ hb6, bitsN_testBit _ _ _ ht, ← h _ k _ a, hintLane_testBit _ _ _ _ c, d]
  · rw [Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (getD_lt H hv b) (Nat.pow_le_pow_right (n := 2) (i := 8) (by decide) (by omega))),
      Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le (getD_lt _ (encHint_lt S) b) (Nat.pow_le_pow_right (n := 2) (i := 8) (by decide) (by omega)))]

/-- The three states of the hint are S 1, S 2, S 3 if and only if the hint is the one made from them. -/
theorem hint_iff (H : List Nat) (hl : H.length = 600) (hv : ∀ v ∈ H, v < 256) (S : Nat → State)
    (hS : ∀ k i, i < 25 → S k i < 2^64) :
    (SEq (hintLane H 1) (S 1) ∧ SEq (hintLane H 2) (S 2) ∧ SEq (hintLane H 3) (S 3)) ↔ H = encHint S := by
  constructor
  · rintro ⟨a, b, c⟩
    apply hint_unique H hl hv
    intro k hk i hi
    have : k = 1 ∨ k = 2 ∨ k = 3 := by omega
    rcases this with rfl | rfl | rfl
    · exact a i hi
    · exact b i hi
    · exact c i hi
  · rintro rfl
    exact ⟨fun i hi => hintLane_enc S 1 i (by decide) hi (hS _ _ hi), fun i hi => hintLane_enc S 2 i (by decide) hi (hS _ _ hi),
      fun i hi => hintLane_enc S 3 i (by decide) hi (hS _ _ hi)⟩

end MLDSA.KS.H4
