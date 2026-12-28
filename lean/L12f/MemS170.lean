/- SPDX-License-Identifier: MIT
   L12f: the templates of ABSORB and SQUEEZE against concrete memories.

   * `memAbsIn_of`: the memory before ABSORB, with lanes 25 to 44 of the valuation the chunks of [864, 1024);
   * `memAbsOut_out`: after ABSORB, word l (l < 17) is lane l XOR `le64` of the rate buffer at 864 + 8 l
     (the lane of the block, first byte lowest), words 17 to 24 are kept, and so is the offset word;
   * `memSqOut_out`: after SQUEEZE, byte j of [864, 1000) is byte j % 8 of lane j / 8. -/
import L12f.Mem170

set_option autoImplicit false

namespace L12f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Helper MLDSA.KS.Host MLDSA.KS.Q

theorem chunks_iff (A : Nat → Nat) (bit : Nat → Bool) (q L0 : Nat) (hq : q % 64 = 0) :
    ∀ n, L0 + n ≤ 64 → (SegsOK (ρA A) bit q ((List.range n).map fun i => chunkS (L0 + i)) ↔
      ∀ i, i < n → ∀ t, t < 64 → bit (q + 64 * i + t) = (A (L0 + i)).testBit (63 - t))
  | 0, _ => by simp [SegsOK]
  | n + 1, hn => by
    rw [List.range_succ, List.map_append, segsOK_append, chunks_iff A bit q L0 hq n (by omega)]
    have hw : wlen ((List.range n).map fun i => chunkS (L0 + i)) = 64 * n := by
      clear hn; induction n with
      | zero => rfl
      | succ n ih => rw [List.range_succ, List.map_append, wlen_append, ih]; simp [chunkS, wlen]; omega
    rw [hw]
    simp only [List.map_cons, List.map_nil]
    rw [chunk_iff A bit _ _ (by omega) (by omega)]
    constructor
    · rintro ⟨h1, h2⟩ i hi t ht
      by_cases e : i = n
      · subst e; exact h2 t ht
      · exact h1 i (by omega) t ht
    · intro h
      exact ⟨fun i hi t ht => h i (by omega) t ht, fun t ht => h n (by omega) t ht⟩

/-- Bit e of a lane read first byte lowest is bit `gRev e` of the same 8 bytes read big-endian. -/
theorem chunkAt_gRev (M : Nat → Nat) (hM : ∀ a, M a < 256) (a e : Nat) (he : e < 64) :
    (chunkAt M a).testBit (gRev e) = (le64 M a).testBit e := by
  have h := chunkAt_bit M hM a (8 * (e / 8) + 7 - e % 8) (by omega)
  rw [show 63 - (8 * (e / 8) + 7 - e % 8) = gRev e by unfold gRev; omega] at h
  rw [h]
  unfold le64
  rw [MLDSA.KS.Bits.testBit_wordN 8 (fun t => M (a + 7 - t)) 0 e (fun j _ => hM _), if_pos (by omega)]
  unfold bitM
  congr 2
  · omega
  · omega

theorem gRev_lt (e : Nat) (he : e < 64) : gRev e < 64 := by unfold gRev; omega

/-! Before ABSORB. -/

theorem memAbsIn_split (ρ : Nat → Bool) (bit : Nat → Bool) :
    SegsOK ρ bit 0 memAbsIn ↔ (∀ l, l < 25 → SegsOK ρ bit (256 * l) (laneW l)) ∧
      SegsOK ρ bit 6912 ((List.range 20).map fun i => chunkS (25 + i)) ∧ SegsOK ρ bit 8192 offS := by
  unfold memAbsIn
  rw [segsOK_append, segsOK_append, segsOK_append, flat_iff ρ bit laneW wlen_laneW' 25, wlen_append, wlen_append,
    wlen_flatF laneW wlen_laneW' 25]
  simp only [SegsOK, cellOK, implies_true, and_true]
  rw [and_assoc]
  rfl

/-- The chunks of the memory as lanes 25 to 44. -/
def BufOf (A : Nat → Nat) (M : Nat → Nat) : Prop := ∀ i, i < 20 → A (25 + i) = chunkAt M (864 + 8 * i)

theorem memAbsIn_of (A : Nat → Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (hl : ∀ l, l < 25 → wordAt M (32 * l) = A l ∧ A l < 2 ^ 64) (hb : BufOf A M) (ho : OffOf A M) :
    MemOK (ρA A) M memAbsIn := by
  refine ⟨hM, (memAbsIn_split _ _).2 ⟨fun l h => (laneW_mem A M hM l (by omega) (hl l h).2).2 (hl l h).1, ?_,
    offS_mem A M hM ho⟩⟩
  rw [chunks_iff A _ _ 25 (by decide) 20 (by decide)]
  intro i hi t ht
  rw [hb i hi, chunkAt_bit M hM _ t ht]
  congr 1
  omega

/-! After ABSORB. -/

theorem wlen_absW (l : Nat) : wlen (absW l) = 256 := by
  unfold absW
  split
  · rw [wlen_cons, wlen_units]; simp
  · rfl

theorem units_iff (ρ : Nat → Bool) (bit : Nat → Bool) (g : Nat → Cell) (q n : Nat) :
    SegsOK ρ bit q ((List.range n).map fun j => (1, g j)) ↔ ∀ j, j < n → cellOK (posV ρ (q + j)) (bit (q + j)) (g j) := by
  rw [segsOK_iff, wlen_units, List.length_range]
  constructor
  · intro h j hj
    have := h j hj
    rwa [cellAt_units g _ j (by simpa using hj), List.getElem_range] at this
  · intro h j hj
    rw [cellAt_units g _ j (by simpa using hj), List.getElem_range]
    exact h j hj

theorem absW_iff (A : Nat → Nat) (bit : Nat → Bool) (l : Nat) (hl : l < 17) :
    SegsOK (ρA A) bit (256 * l) (absW l) ↔ (∀ j, j < 192 → bit (256 * l + j) = false) ∧
      ∀ j, j < 64 → bit (256 * l + 192 + j) = ((A l).testBit (63 - j) ^^ (A (25 + l)).testBit (gRev (63 - j))) := by
  unfold absW
  rw [if_pos hl]
  show (∀ j, j < 192 → cellOK _ _ c0) ∧ SegsOK _ _ _ _ ↔ _
  rw [units_iff]
  simp only [cellOK_c0]
  apply and_congr Iff.rfl
  apply forall_congr'
  intro j
  apply imp_congr_right
  intro hj
  simp only [cellOK, evalF, Bool.xor_false, par_xor]
  rw [posV_eq, par_atom A _ l 63 (by decide) (by omega),
    par_atom A _ (25 + l) _ (Nat.mod_lt _ (by decide)) (by omega)]
  have h1 : (63 + (64 - (256 * l + 192 + j) % 64)) % 64 = 63 - j := by omega
  have h2 : ((gRev (63 - j) + j) % 64 + (64 - (256 * l + 192 + j) % 64)) % 64 = gRev (63 - j) := by
    have := gRev_lt (63 - j) (by omega); omega
  rw [h1, h2]
  exact eq_comm

theorem memAbsOut_split (ρ : Nat → Bool) (bit : Nat → Bool) :
    SegsOK ρ bit 0 memAbsOut ↔ (∀ l, l < 25 → SegsOK ρ bit (256 * l) (absW l)) ∧ SegsOK ρ bit 8192 offS := by
  unfold memAbsOut
  rw [segsOK_append, segsOK_append, flat_iff ρ bit absW wlen_absW 25, wlen_append, wlen_flatF absW wlen_absW 25]
  simp only [SegsOK, cellOK, implies_true, and_true]
  rfl

/-- **After ABSORB**: the words of the lanes, and the offset word kept. -/
theorem memAbsOut_out (A : Nat → Nat) (M M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (hA : ∀ l, l < 25 → A l < 2 ^ 64)
    (hb : BufOf A M0) (ho : OffOf A M0) (h : MemOK (ρA A) M memAbsOut) :
    (∀ l, l < 25 → wordAt M (32 * l) = if l < 17 then A l ^^^ le64 M0 (864 + 8 * l) else A l) ∧
      ∀ x, 1024 ≤ x → x < 1056 → M x = M0 x := by
  obtain ⟨h1, h2⟩ := (memAbsOut_split _ _).1 h.2
  refine ⟨fun l hl => ?_, offS_keep A M M0 h.1 hM0 ho h2⟩
  have hw := h1 l hl
  split
  · next h17 =>
    rw [absW_iff A _ l h17] at hw
    have hx : A l ^^^ le64 M0 (864 + 8 * l) < 2 ^ 64 := Nat.xor_lt_two_pow (hA l hl) (le64_lt M0 _ hM0)
    apply word_of_bits M h.1 _ _ (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) (by decide)))
    intro p hp
    rw [show 8 * (32 * l) = 256 * l by omega]
    by_cases hp' : p < 192
    · rw [hw.1 p hp', testBit_hi _ 64 _ hx (by omega)]
    · have := hw.2 (p - 192) (by omega)
      rw [show 256 * l + 192 + (p - 192) = 256 * l + p by omega, show 63 - (p - 192) = 255 - p by omega,
        hb l (by omega), chunkAt_gRev M0 hM0 _ _ (by omega)] at this
      rw [this, Nat.testBit_xor]
  · next h17 =>
    have e : absW l = laneW l := by unfold absW; rw [if_neg h17]
    rw [e] at hw
    exact (laneW_mem A M h.1 l (by omega) (hA l hl)).1 hw

/-! After SQUEEZE. -/

theorem wlen_sqW (l : Nat) : wlen (sqW l) = 64 := by unfold sqW; rw [wlen_units]; simp

theorem sqW_iff (A : Nat → Nat) (bit : Nat → Bool) (q l : Nat) (hq : q % 64 = 0) (hl : l < 64) :
    SegsOK (ρA A) bit q (sqW l) ↔ ∀ j, j < 64 → bit (q + j) = (A l).testBit (gRev (63 - j)) := by
  unfold sqW
  rw [units_iff]
  apply forall_congr'
  intro j
  apply imp_congr_right
  intro hj
  simp only [cellOK, evalF, Bool.xor_false]
  rw [posV_eq, par_atom A _ l _ (Nat.mod_lt _ (by decide)) hl]
  have h2 : ((gRev (63 - j) + j) % 64 + (64 - (q + j) % 64)) % 64 = gRev (63 - j) := by
    have := gRev_lt (63 - j) (by omega); omega
  rw [h2]
  exact eq_comm

theorem sqs_iff (A : Nat → Nat) (bit : Nat → Bool) (q : Nat) (hq : q % 64 = 0) :
    ∀ n, n ≤ 64 → (SegsOK (ρA A) bit q ((List.range n).flatMap sqW) ↔
      ∀ l, l < n → ∀ j, j < 64 → bit (q + 64 * l + j) = (A l).testBit (gRev (63 - j)))
  | 0, _ => by simp [SegsOK]
  | n + 1, hn => by
    rw [List.range_succ, List.flatMap_append, segsOK_append, sqs_iff A bit q hq n (by omega)]
    have hw : wlen ((List.range n).flatMap sqW) = 64 * n := by
      clear hn; induction n with
      | zero => rfl
      | succ n ih =>
        rw [List.range_succ, List.flatMap_append, wlen_append, ih]
        simp only [List.flatMap_cons, List.flatMap_nil, List.append_nil, wlen_sqW]; omega
    rw [hw]
    simp only [List.flatMap_cons, List.flatMap_nil, List.append_nil]
    rw [sqW_iff A bit _ n (by omega) (by omega)]
    constructor
    · rintro ⟨h1, h2⟩ l hl j hj
      by_cases e : l = n
      · subst e; exact h2 j hj
      · exact h1 l (by omega) j hj
    · intro h
      exact ⟨fun l hl j hj => h l (by omega) j hj, fun j hj => h n (by omega) j hj⟩

theorem memSqOut_split (ρ : Nat → Bool) (bit : Nat → Bool) (h : SegsOK ρ bit 0 memSqOut) :
    SegsOK ρ bit 6912 ((List.range 17).flatMap sqW) := by
  unfold memSqOut at h
  rw [segsOK_append, segsOK_append, segsOK_append, segsOK_append, wlen_append, wlen_append,
    wlen_flatF laneW wlen_laneW' 25] at h
  exact h.1.1.2

/-- **After SQUEEZE**: [864, 1000) holds the first 136 bytes of the lanes, first byte lowest. -/
theorem memSqOut_out (A : Nat → Nat) (M : Nat → Nat) (hA : ∀ l, l < 17 → A l < 2 ^ 64) (h : MemOK (ρA A) M memSqOut) :
    readMem M 864 136 = squeeze A 136 := by
  have hs := (sqs_iff A _ 6912 (by decide) 17 (by decide)).1 (memSqOut_split _ _ h.2)
  unfold readMem squeeze
  apply List.map_congr_left
  intro x hx
  rw [List.mem_range] at hx
  apply byte_of_bits (fun _ => A (x / 8) / 256 ^ (x % 8) % 256) M (fun _ => Nat.mod_lt _ (by decide)) h.1 (864 + x)
  intro k hk
  have := hs (x / 8) (by omega) (8 * (x % 8) + k) (by omega)
  rw [show 6912 + 64 * (x / 8) + (8 * (x % 8) + k) = 8 * (864 + x) + k by omega] at this
  rw [this]
  unfold bitM
  rw [show (8 * (864 + x) + k) / 8 = 864 + x by omega, show 7 - (8 * (864 + x) + k) % 8 = 7 - k by omega]
  rw [show (256 : Nat) = 2 ^ 8 from rfl, Nat.testBit_mod_two_pow, ← Nat.pow_mul, Nat.testBit_div_two_pow]
  simp only [decide_eq_true (show 7 - k < 8 by omega), Bool.true_and]
  congr 1
  unfold gRev
  omega

end L12f
