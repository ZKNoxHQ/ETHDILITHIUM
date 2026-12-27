/- SPDX-License-Identifier: MIT
   L12f: the symbolic memory templates of the generic helper against concrete memories.

   A valuation `ρA A` reads atom 64 L + b as bit b of `A L`. A run `chunkS L` at an aligned bit position says that
   the 64 memory bits there are the bits of `A L`, highest first; `laneW l` at word 32 l says that the word is
   `A l` (a clean lane). Chunks of the memory itself are named with `chunkAt M b = wordAt M b / 2^192` (the 8 bytes
   at b, big-endian). -/
import L12f.Core170

set_option autoImplicit false

namespace L12f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Helper MLDSA.KS.Host

/-- The 8 bytes of memory at b, big-endian. -/
def chunkAt (M : Nat → Nat) (b : Nat) : Nat := wordAt M b / 2 ^ 192

theorem chunk_cells (A : Nat → Nat) (bit : Nat → Bool) (q L : Nat) (hq : q % 64 = 0) (hL : L < 64) :
    (∀ j, j < 64 → cellOK (posV (ρA A) (q + j)) (bit (q + j)) (some (.lin (2 ^ (64 * L + 63)) false))) ↔
      ∀ t, t < 64 → bit (q + t) = (A L).testBit (63 - t) := by
  constructor
  · intro h t ht
    have := h t ht
    simp only [cellOK, evalF, Bool.xor_false] at this
    rw [posV_eq, par_atom A _ L 63 (by decide) hL] at this
    rw [← this]
    congr 1
    omega
  · intro h t ht
    simp only [cellOK, evalF, Bool.xor_false]
    rw [posV_eq, par_atom A _ L 63 (by decide) hL, h t ht]
    congr 1
    omega

theorem chunk_iff (A : Nat → Nat) (bit : Nat → Bool) (q L : Nat) (hq : q % 64 = 0) (hL : L < 64) :
    SegsOK (ρA A) bit q [chunkS L] ↔ ∀ t, t < 64 → bit (q + t) = (A L).testBit (63 - t) := by
  simp only [chunkS, SegsOK, and_true]
  exact chunk_cells A bit q L hq hL

theorem bitM_wordAt (M : Nat → Nat) (hM : ∀ a, M a < 256) (a p : Nat) (hp : p < 256) :
    bitM M (8 * a + p) = (wordAt M a).testBit (255 - p) := by
  rw [← wbit_wordAt M hM a p hp]
  rfl

theorem chunkAt_bit (M : Nat → Nat) (hM : ∀ a, M a < 256) (a t : Nat) (ht : t < 64) :
    (chunkAt M a).testBit (63 - t) = bitM M (8 * a + t) := by
  unfold chunkAt
  rw [Nat.testBit_div_two_pow, bitM_wordAt M hM a t (by omega)]
  congr 1
  omega

theorem chunkAt_lt (M : Nat → Nat) (hM : ∀ a, M a < 256) (a : Nat) : chunkAt M a < 2 ^ 64 := by
  unfold chunkAt
  have := Rec.wordAt_lt M a hM
  apply Nat.div_lt_of_lt_mul
  rw [← Nat.pow_add]
  exact this

theorem word_of_bits (M : Nat → Nat) (hM : ∀ a, M a < 256) (a x : Nat) (hx : x < 2 ^ 256)
    (h : ∀ p, p < 256 → bitM M (8 * a + p) = x.testBit (255 - p)) : wordAt M a = x := by
  apply Nat.eq_of_testBit_eq
  intro i
  by_cases hi : i < 256
  · have := h (255 - i) (by omega)
    rw [bitM_wordAt M hM a _ (by omega), show 255 - (255 - i) = i by omega] at this
    exact this
  · rw [testBit_hi _ 256 _ (Rec.wordAt_lt M a hM) (by omega), testBit_hi _ 256 _ hx (by omega)]

theorem byte_of_bits (M M' : Nat → Nat) (hM : ∀ a, M a < 256) (hM' : ∀ a, M' a < 256) (x : Nat)
    (h : ∀ k, k < 8 → bitM M' (8 * x + k) = bitM M (8 * x + k)) : M' x = M x := by
  apply Nat.eq_of_testBit_eq
  intro i
  by_cases hi : i < 8
  · have := h (7 - i) (by omega)
    unfold bitM at this
    rw [show (8 * x + (7 - i)) / 8 = x by omega, show 7 - (8 * x + (7 - i)) % 8 = i by omega] at this
    exact this
  · rw [testBit_hi _ 8 _ (hM' x) (by omega), testBit_hi _ 8 _ (hM x) (by omega)]

theorem laneW_eq (l : Nat) : laneW l = (192, c0) :: [chunkS l] := rfl

theorem laneW_iff (A : Nat → Nat) (bit : Nat → Bool) (l : Nat) (hl : l < 64) :
    SegsOK (ρA A) bit (256 * l) (laneW l) ↔
      (∀ j, j < 192 → bit (256 * l + j) = false) ∧ ∀ t, t < 64 → bit (256 * l + 192 + t) = (A l).testBit (63 - t) := by
  rw [laneW_eq]
  show (∀ j, j < 192 → cellOK _ _ c0) ∧ SegsOK _ _ _ [chunkS l] ↔ _
  rw [chunk_iff A bit _ l (by omega) hl]
  simp only [cellOK_c0]

/-- A clean word: the word at 32 l is `A l`. -/
theorem laneW_mem (A : Nat → Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256) (l : Nat) (hl : l < 64) (hA : A l < 2 ^ 64) :
    SegsOK (ρA A) (bitM M) (256 * l) (laneW l) ↔ wordAt M (32 * l) = A l := by
  rw [laneW_iff A _ l hl]
  constructor
  · rintro ⟨h1, h2⟩
    apply word_of_bits M hM _ _ (Nat.lt_of_lt_of_le hA (Nat.pow_le_pow_right (by decide) (by decide)))
    intro p hp
    rw [show 8 * (32 * l) = 256 * l by omega]
    by_cases hp' : p < 192
    · rw [h1 p hp', testBit_hi _ 64 _ hA (by omega)]
    · have := h2 (p - 192) (by omega)
      rw [show 256 * l + 192 + (p - 192) = 256 * l + p by omega, show 63 - (p - 192) = 255 - p by omega] at this
      exact this
  · intro h
    refine ⟨fun j hj => ?_, fun t ht => ?_⟩
    · rw [show 256 * l + j = 8 * (32 * l) + j by omega, bitM_wordAt M hM _ j (by omega), h,
        testBit_hi _ 64 _ hA (by omega)]
    · rw [show 256 * l + 192 + t = 8 * (32 * l) + (192 + t) by omega, bitM_wordAt M hM _ _ (by omega), h]
      congr 1
      omega

/-! Lists of words. -/

theorem wlen_flatF (f : Nat → List Seg) (hf : ∀ l, wlen (f l) = 256) :
    ∀ n, wlen ((List.range n).flatMap f) = 256 * n
  | 0 => rfl
  | n + 1 => by
    rw [List.range_succ, List.flatMap_append, wlen_append, wlen_flatF f hf n]
    simp only [List.flatMap_cons, List.flatMap_nil, List.append_nil, hf]
    omega

theorem flat_iff (ρ : Nat → Bool) (bit : Nat → Bool) (f : Nat → List Seg) (hf : ∀ l, wlen (f l) = 256) :
    ∀ n, SegsOK ρ bit 0 ((List.range n).flatMap f) ↔ ∀ l, l < n → SegsOK ρ bit (256 * l) (f l)
  | 0 => by simp [SegsOK]
  | n + 1 => by
    rw [List.range_succ, List.flatMap_append, segsOK_append, flat_iff ρ bit f hf n, wlen_flatF f hf n]
    simp only [List.flatMap_cons, List.flatMap_nil, List.append_nil, Nat.zero_add]
    constructor
    · rintro ⟨h1, h2⟩ l hl
      by_cases e : l = n
      · subst e; exact h2
      · exact h1 l (by omega)
    · intro h
      exact ⟨fun l hl => h l (by omega), h n (by omega)⟩

theorem wlen_laneW' (l : Nat) : wlen (laneW l) = 256 := rfl

/-! The memory at BODY and after the rounds. -/

theorem wlen_offS : wlen offS = 256 := rfl

theorem offS_iff (A : Nat → Nat) (bit : Nat → Bool) (q : Nat) (hq : q % 64 = 0) :
    SegsOK (ρA A) bit q offS ↔ ∀ j, j < 4 → ∀ t, t < 64 → bit (q + 64 * j + t) = (A (60 + j)).testBit (63 - t) := by
  have e : offS = [chunkS 60, chunkS 61, chunkS 62, chunkS 63] := rfl
  rw [e]
  simp only [chunkS, SegsOK, and_true]
  rw [chunk_cells A bit _ 60 hq (by decide), chunk_cells A bit _ 61 (by omega) (by decide),
    chunk_cells A bit _ 62 (by omega) (by decide), chunk_cells A bit _ 63 (by omega) (by decide)]
  constructor
  · rintro ⟨h0, h1, h2, h3⟩ j hj t ht
    match j, hj with
    | 0, _ => exact h0 t ht
    | 1, _ => rw [show q + 64 * 1 + t = q + 64 + t by omega]; exact h1 t ht
    | 2, _ => rw [show q + 64 * 2 + t = q + 64 + 64 + t by omega]; exact h2 t ht
    | 3, _ => rw [show q + 64 * 3 + t = q + 64 + 64 + 64 + t by omega]; exact h3 t ht
  · intro h
    refine ⟨fun t ht => ?_, fun t ht => ?_, fun t ht => ?_, fun t ht => ?_⟩
    · have := h 0 (by decide) t ht; rwa [show q + 64 * 0 + t = q + t by omega] at this
    · have := h 1 (by decide) t ht; rwa [show q + 64 * 1 + t = q + 64 + t by omega] at this
    · have := h 2 (by decide) t ht; rwa [show q + 64 * 2 + t = q + 64 + 64 + t by omega] at this
    · have := h 3 (by decide) t ht; rwa [show q + 64 * 3 + t = q + 64 + 64 + 64 + t by omega] at this

/-- The offset word of the valuation: lanes 60 to 63 are the chunks of the memory at [1024, 1056). -/
def OffOf (A : Nat → Nat) (M : Nat → Nat) : Prop := ∀ j, j < 4 → A (60 + j) = chunkAt M (1024 + 8 * j)

theorem offS_mem (A : Nat → Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256) (ho : OffOf A M) :
    SegsOK (ρA A) (bitM M) 8192 offS := by
  rw [offS_iff A _ _ (by decide)]
  intro j hj t ht
  rw [ho j hj, chunkAt_bit M hM _ t ht]
  congr 1
  omega

/-- A memory that matches the offset chunks of `A` agrees with `M0` on [1024, 1056). -/
theorem offS_keep (A : Nat → Nat) (M M0 : Nat → Nat) (hM : ∀ a, M a < 256) (hM0 : ∀ a, M0 a < 256)
    (ho : OffOf A M0) (h : SegsOK (ρA A) (bitM M) 8192 offS) : ∀ x, 1024 ≤ x → x < 1056 → M x = M0 x := by
  rw [offS_iff A _ _ (by decide)] at h
  intro x h1 h2
  apply byte_of_bits M0 M hM0 hM x
  intro k hk
  have := h ((x - 1024) / 8) (by omega) (8 * ((x - 1024) % 8) + k) (by omega)
  rw [ho _ (by omega), chunkAt_bit M0 hM0 _ _ (by omega)] at this
  rw [show 8192 + 64 * ((x - 1024) / 8) + (8 * ((x - 1024) % 8) + k) = 8 * x + k by omega,
    show 8 * (1024 + 8 * ((x - 1024) / 8)) + (8 * ((x - 1024) % 8) + k) = 8 * x + k by omega] at this
  exact this

theorem memClean_split (ρ : Nat → Bool) (bit : Nat → Bool) :
    SegsOK ρ bit 0 memClean ↔ (∀ l, l < 25 → SegsOK ρ bit (256 * l) (laneW l)) ∧ SegsOK ρ bit 8192 offS := by
  unfold memClean
  rw [segsOK_append, segsOK_append, flat_iff ρ bit laneW wlen_laneW' 25, wlen_append, wlen_flatF laneW wlen_laneW' 25]
  simp only [SegsOK, cellOK, implies_true, and_true]
  rfl

/-- **The memory at BODY**: clean lanes `A l` at words 0 to 24, the offset chunks. -/
theorem memClean_of (A : Nat → Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (hl : ∀ l, l < 25 → wordAt M (32 * l) = A l ∧ A l < 2 ^ 64) (ho : OffOf A M) : MemOK (ρA A) M memClean :=
  ⟨hM, (memClean_split _ _).2 ⟨fun l h => (laneW_mem A M hM l (by omega) (hl l h).2).2 (hl l h).1,
    offS_mem A M hM ho⟩⟩

/-- **The memory after the rounds**: the lanes, and the offset kept. -/
theorem memClean_out (A : Nat → Nat) (M M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (hA : ∀ l, l < 25 → A l < 2 ^ 64)
    (ho : OffOf A M0) (h : MemOK (ρA A) M memClean) :
    (∀ l, l < 25 → wordAt M (32 * l) = A l) ∧ ∀ x, 1024 ≤ x → x < 1056 → M x = M0 x := by
  obtain ⟨h1, h2⟩ := (memClean_split _ _).1 h.2
  exact ⟨fun l hl => (laneW_mem A M h.1 l (by omega) (hA l hl)).1 (h1 l hl), offS_keep A M M0 h.1 hM0 ho h2⟩

end L12f
