/- SPDX-License-Identifier: MIT
   The sources of Exp.lean read as lanes: transcript block, hint, blocks of mu || w1, seed. -/
import H4.Hint
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Host

/-- The 25 words at `A` hold four states, interleaved. -/
def St4 (m : Nat → Nat) (A : Nat) (F : Nat → State) : Prop :=
  ∀ i, i < 25 → ∀ k, k < 4 → X4.lane4 (wordAt m (A + 32 * i)) k = F k i

/-- A block of bytes as a state: 17 lanes, then zeros. -/
def blkS (B : List Nat) : State := fun i => if i < 17 then laneOf B i else 0

theorem xorBlock_zero (B : List Nat) : xorBlock (fun _ => 0) B = blkS B := by
  funext i; unfold xorBlock blkS; split
  · exact Nat.zero_xor _
  · rfl

theorem xorBlock_eq (S : State) (B : List Nat) (i : Nat) : xorBlock S B i = S i ^^^ blkS B i := by
  unfold xorBlock blkS; split
  · rfl
  · exact (Nat.xor_zero _).symm

theorem blkS_lt (B : List Nat) (hB : ∀ v ∈ B, v < 256) (i : Nat) : blkS B i < 2^64 := by
  unfold blkS; split
  · exact laneOf_lt B hB i
  · decide

theorem xor_lt64 (a b : Nat) (ha : a < 2^64) (hb : b < 2^64) : a ^^^ b < 2^64 := Nat.xor_lt_two_pow ha hb

theorem padBlock_getD (B : List Nat) (j : Nat) (hj : j < 136) : (padBlock B).getD j 0 =
    (if j < B.length then B.getD j 0 else if j = B.length then 0x1f else 0) ^^^ (if j = 135 then 0x80 else 0) := by
  unfold padBlock; rw [getD_range_map 136 _ _ hj]

theorem padBlock_lt (B : List Nat) (hB : ∀ v ∈ B, v < 256) : ∀ v ∈ padBlock B, v < 256 := by
  intro v hv
  obtain ⟨j, _, rfl⟩ := List.mem_map.mp hv
  apply Nat.xor_lt_two_pow (n := 8)
  · split
    · exact getD_lt B hB _
    · split <;> decide
  · split <;> decide

theorem blk_lt (M : List Nat) (hM : ∀ v ∈ M, v < 256) (b : Nat) : ∀ v ∈ blk M b, v < 256 := by
  unfold blk; split
  · exact fun v hv => hM v (List.mem_of_mem_drop (List.mem_of_mem_take hv))
  · exact padBlock_lt _ fun v hv => hM v (List.mem_of_mem_drop hv)

theorem stI_lt (M : List Nat) (hM : ∀ v ∈ M, v < 256) (b i : Nat) : stI keccakF M b i < 2^64 := by
  match b with
  | 0 => exact Nat.two_pow_pos 64
  | 1 =>
    show xorBlock (fun _ => 0) _ i < _
    rw [xorBlock_zero]; exact blkS_lt _ (blk_lt M hM 1) i
  | b + 2 =>
    show xorBlock (keccakF (stI keccakF M (b + 1))) _ i < _
    rw [xorBlock_eq]
    exact xor_lt64 _ _ (keccakF_lt _ _) (blkS_lt _ (blk_lt M hM _) i)

theorem b1f (t : Nat) (ht : t < 8) : (0x1f : Nat).testBit t = decide (t < 5) := by
  have : ∀ t, t < 8 → (0x1f : Nat).testBit t = decide (t < 5) := by decide
  exact this t ht
theorem b80 (t : Nat) (ht : t < 8) : (0x80 : Nat).testBit t = decide (t = 7) := by
  have : ∀ t, t < 8 → (0x80 : Nat).testBit t = decide (t = 7) := by decide
  exact this t ht

theorem xorS_nil (cd : Nat → UInt8) (m0 : Nat → Nat) : xorS cd m0 [] = false := rfl
theorem xorS_ones (cd : Nat → UInt8) (m0 : Nat → Nat) : xorS cd m0 [0] = true := by rw [xorS_one]; rfl

/-- The padding sources are the padding bytes: 0x1f in byte 0 of the lane, 0x80 in byte 7. -/
theorem pad_bit (cd : Nat → UInt8) (m0 : Nat → Nat) (f l : Bool) (z : Nat) (hz : z < 64) :
    xorS cd m0 (pad f l z) = ((if f = true ∧ z / 8 = 0 then 0x1f else 0) ^^^
      (if l = true ∧ z / 8 = 7 then 0x80 else 0) : Nat).testBit (z % 8) := by
  have hm : z % 8 < 8 := Nat.mod_lt _ (by decide)
  unfold pad
  rw [xorS_append, Nat.testBit_xor]
  congr 1
  · by_cases h : z < 5
    · cases f
      · simp [xorS_nil]
      · simp only [h, decide_true, Bool.and_self, if_true, true_and]
        rw [xorS_ones, if_pos (by omega), b1f _ hm, decide_eq_true (by omega)]
    · simp only [h, decide_false, Bool.and_false, Bool.false_eq_true, if_false, xorS_nil]
      split
      · rw [b1f _ hm, decide_eq_false (by omega)]
      · rw [Nat.zero_testBit]
  · by_cases h : z = 63
    · subst h; cases l <;> simp [xorS_nil, xorS_ones]
      decide
    · simp only [h, decide_false, Bool.and_false, Bool.false_eq_true, if_false, xorS_nil]
      split
      · rw [b80 _ hm, decide_eq_false (by omega)]
      · rw [Nat.zero_testBit]

/-- The block that holds a whole transcript, its suffix and zeros. -/
def BufAt (m : Nat → Nat) (U : Nat) (T : List Nat) : Prop :=
  ∀ x, x < 128 → m (U + x) = if x < T.length then T.getD x 0 else if x = T.length then 0x1f else 0

theorem trB_bit (cd : Nat → UInt8) (m0 : Nat → Nat) (l : Lay) (T : List Nat) (hT : ∀ v ∈ T, v < 256)
    (ht : T.length < 128) (hU : BufAt m0 l.U T) (i z : Nat) (hz : z < 64) :
    xorS cd m0 (trB l i z) = (blkS (padBlock T) i).testBit z := by
  have hm : z % 8 < 8 := Nat.mod_lt _ (by decide)
  unfold trB blkS
  by_cases h : i < 16
  · rw [if_pos h, if_pos (by omega), xorS_one, srcV_mem _ _ _ _ hm, laneOf_testBit _ (padBlock_lt T hT) i z hz,
      padBlock_getD T _ (by omega), Nat.add_assoc, hU _ (by omega), if_neg (show ¬ 8 * i + z / 8 = 135 by omega), Nat.xor_zero]
  · rw [if_neg h]
    by_cases h2 : i = 16
    · subst h2
      rw [if_pos rfl, if_pos (by omega), laneOf_testBit _ (padBlock_lt T hT) 16 z hz, padBlock_getD T _ (by omega),
        if_neg (show ¬ 8 * 16 + z / 8 < T.length by omega), if_neg (show ¬ 8 * 16 + z / 8 = T.length by omega),
        pad_bit _ _ _ _ _ hz]
      simp only [Bool.false_eq_true, false_and, if_false, true_and]
      congr 3
      exact propext (by omega)
    · rw [if_neg h2, if_neg (by omega), xorS_nil, Nat.zero_testBit]

/-- The seed: 64 bytes of calldata, padded. -/
theorem seedB_bit (cd : Nat → UInt8) (m0 : Nat → Nat) (l : Lay) (s : List Nat) (hs : ∀ v ∈ s, v < 256)
    (hl : s.length = 64) (hc : ∀ x, x < 64 → (cd (l.seed + x)).toNat = s.getD x 0) (i z : Nat) (hz : z < 64) :
    xorS cd m0 (seedB l i z) = (blkS (padBlock s) i).testBit z := by
  have hm : z % 8 < 8 := Nat.mod_lt _ (by decide)
  unfold seedB blkS
  by_cases h : i < 8
  · rw [if_pos h, if_pos (by omega), xorS_one, srcV_cd _ _ _ _ hm, laneOf_testBit _ (padBlock_lt s hs) i z hz,
      padBlock_getD s _ (by omega), Nat.add_assoc, hc _ (by omega), if_neg (show ¬ 8 * i + z / 8 = 135 by omega), Nat.xor_zero,
      if_pos (by omega)]
  · rw [if_neg h]
    by_cases h2 : i < 17
    · rw [if_pos h2, if_pos h2, laneOf_testBit _ (padBlock_lt s hs) i z hz, padBlock_getD s _ (by omega),
        if_neg (by omega), pad_bit _ _ _ _ _ hz]
      simp only [beq_iff_eq]
      congr 3
      · exact propext (by omega)
      · exact propext (by omega)
    · rw [if_neg h2, if_neg h2, xorS_nil, Nat.zero_testBit]

/-- The hint read in the calldata. -/
theorem hCd_bit (cd : Nat → UInt8) (m0 : Nat → Nat) (l : Lay) (H : List Nat)
    (hc : ∀ x, x < 600 → (cd (l.hint + x)).toNat = H.getD x 0) (i k z : Nat) (hi : i < 25) (hk : 1 ≤ k ∧ k ≤ 3)
    (hz : z < 64) : xorS cd m0 (hCd l i k z) = (hintLane H k i).testBit z := by
  obtain ⟨a, b, _⟩ := hb_spec i k z hi hk hz
  unfold hCd
  rw [xorS_one, srcV_cd _ _ _ _ b, hintLane_testBit _ _ _ _ hz, hc _ a]

/-- The words kept in memory by an earlier pass. -/
def KeptAt (m : Nat → Nat) (l : Lay) (H : List Nat) : Prop :=
  ∀ i, i < 25 → (i % 4 = 3 ∨ i = 24) → ∀ k, 1 ≤ k ∧ k ≤ 3 → ∀ z, z < 64 →
    (wordAt m (slot l i)).testBit (4 * z + k) = (hintLane H k i).testBit z

theorem hKept_bit (cd : Nat → UInt8) (m0 : Nat → Nat) (hm : ∀ x, m0 x < 256) (l : Lay) (H : List Nat)
    (hc : ∀ x, x < 600 → (cd (l.hint + x)).toNat = H.getD x 0) (hK : KeptAt m0 l H) (i k z : Nat) (hi : i < 25)
    (hk : 1 ≤ k ∧ k ≤ 3) (hz : z < 64) : xorS cd m0 (hKept l i k z) = (hintLane H k i).testBit z := by
  unfold hKept
  split
  · rename_i h
    rw [xorS_one, srcV_memW _ _ hm _ _ (by omega), hK i hi h k hk z hz]
  · exact hCd_bit cd m0 l H hc i k z hi hk hz

theorem sA_bit (cd : Nat → UInt8) (m0 : Nat → Nat) (hm : ∀ x, m0 x < 256) (l : Lay) (F : Nat → State)
    (hF : St4 m0 l.A F) (i k z : Nat) (hi : i < 25) (hk : k < 4) (hz : z < 64) :
    xorS cd m0 (sA l i k z) = (F k i).testBit z := by
  unfold sA
  rw [xorS_one, srcV_memW _ _ hm _ _ (by omega), ← hF i hi k hk, X4.lane4_bit _ _ _ hz]

/-- The blocks of mu || w1. In block 1 the lanes of mu are left out. -/
theorem msg_bit (cd : Nat → UInt8) (m0 : Nat → Nat) (l : Lay) (mu w : List Nat) (hmu : mu.length = 64)
    (hw : w.length + 64 = 8 * l.lanes) (hn : l.blocks = l.lanes / 17 + 1) (hwb : ∀ v ∈ mu ++ w, v < 256)
    (hc : ∀ x, x < w.length → (cd (l.w1 + x)).toNat = w.getD x 0) (b i z : Nat) (hb : 1 ≤ b ∧ b ≤ l.blocks)
    (hz : z < 64) (h1 : ¬ (b = 1 ∧ i < 8)) :
    xorS cd m0 (msg l b i z) = (blkS (blk (mu ++ w) b) i).testBit z := by
  have hm : z % 8 < 8 := Nat.mod_lt _ (by decide)
  have hML : (mu ++ w).length = 8 * l.lanes := by rw [List.length_append]; omega
  have gd : ∀ x, 64 ≤ x → (mu ++ w).getD x 0 = w.getD (x - 64) 0 := by
    intro x hx
    rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega), hmu, List.getD_eq_getElem?_getD]
  unfold msg blkS
  by_cases h17 : i < 17
  · rw [if_pos h17, if_pos h17, laneOf_testBit _ (blk_lt _ hwb b) i z hz]
    simp only []
    rw [if_neg (by omega)]
    have key : ∀ x, x < 136 → ((mu ++ w).drop (136 * (b - 1))).getD x 0 = (mu ++ w).getD (136 * (b - 1) + x) 0 := by
      intro x _
      rw [List.getD_eq_getElem?_getD, List.getElem?_drop, List.getD_eq_getElem?_getD]
    unfold blk
    by_cases hf : 136 * b ≤ (mu ++ w).length
    · rw [if_pos hf, if_pos (by omega), xorS_one, srcV_cd _ _ _ _ hm]
      rw [List.getD_eq_getElem?_getD, List.getElem?_take_of_lt (by omega), ← List.getD_eq_getElem?_getD, key _ (by omega),
        gd _ (by omega), show l.w1 + 8 * (17 * (b - 1) + i - 8) + z / 8 = l.w1 + (136 * (b - 1) + (8 * i + z / 8) - 64) by omega,
        hc _ (by omega)]
    · rw [if_neg hf, padBlock_getD _ _ (by omega), List.length_drop, key _ (by omega), hML]
      have hbb : b = l.blocks := by omega
      by_cases hin : 17 * (b - 1) + i < l.lanes
      · rw [if_pos hin, xorS_one, srcV_cd _ _ _ _ hm, if_pos (by omega), if_neg (show ¬ 8 * i + z / 8 = 135 by omega), Nat.xor_zero,
          gd _ (by omega), show l.w1 + 8 * (17 * (b - 1) + i - 8) + z / 8 = l.w1 + (136 * (b - 1) + (8 * i + z / 8) - 64) by omega,
          hc _ (by omega)]
      · rw [if_neg hin, if_neg (by omega), pad_bit _ _ _ _ _ hz]
        simp only [beq_iff_eq]
        congr 3
        · exact propext (by omega)
        · exact propext (by omega)
  · rw [if_neg h17, if_neg h17, xorS_nil, Nat.zero_testBit]

end MLDSA.KS.H4
