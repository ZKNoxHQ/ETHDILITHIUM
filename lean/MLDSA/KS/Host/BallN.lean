/- SPDX-License-Identifier: MIT
   The challenge of ML-DSA-65 on a tape of several blocks.

   When the first 128 candidates of the tape do not supply the 49 draws of SampleInBall, the host of
   DFQ65X2 draws the challenge again from the start of the tape and reads further blocks of 136 bytes
   through its own sponge (`_refillBall`). This file states the tape that the host reads and the draws
   as a fold over its bytes, which is how the loop of the host runs.

   blocks, tapeN: the answer of the helper on c̃, then n blocks of the sponge of the permutation P.
   xofT, xofN: the XOF of the base model with this tape for the challenge.
   fy: one candidate byte on the state (index of the draw, sign number, packed polynomial).
   noble_fy: when the sampler of the base model succeeds, the fold reaches the index 256 with its result.
   sample_fy: the same from `sampleNoble`.
   sample_prefix, sample_first: a tape whose first block supplies the draws gives the challenge of this
   block alone. -/
import MLDSA.KS.Host.Sponge
import MLDSA.KS.Host.Model

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2
open MLDSA.Ball (Signed Packed Result noble insertN insertE insert_eq lane)
open MLDSA.KS.Dec (accepted)

/-! The tape. -/

/-- n blocks of output after the state S: each one is read after one more permutation. -/
def blocks (P : (Nat → Nat) → Nat → Nat) : Nat → (Nat → Nat) → List Nat
  | 0, _ => []
  | n + 1, S => squeeze (P S) 136 ++ blocks P n (P S)

/-- The tape of the challenge that the host reads: the answer of the helper on c̃, 136 bytes, then n
    blocks of the sponge of P on c̃. With P the permutation Keccak-f[1600] and H the first 136 bytes of
    SHAKE256, these are the first 136 (n + 1) bytes of SHAKE256 of c̃. -/
def tapeN (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat) (ct : List Nat) : List Nat :=
  H ct ++ blocks P n (absorb P ct)

/-- The XOF of the helper with n more blocks of tape for the challenge. -/
def xofN (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat) : Xof := xofT H (tapeN H P n)

theorem squeeze_length (S : Nat → Nat) (n : Nat) : (squeeze S n).length = n := by simp [squeeze]

theorem squeeze_lt (S : Nat → Nat) (n : Nat) : ∀ v ∈ squeeze S n, v < 256 := by
  intro v hv
  unfold squeeze at hv
  obtain ⟨j, _, rfl⟩ := List.mem_map.mp hv
  exact Nat.mod_lt _ (by decide)

theorem squeeze_getD (S : Nat → Nat) (n j : Nat) (hj : j < n) :
    (squeeze S n).getD j 0 = S (j / 8) / 256 ^ (j % 8) % 256 := by
  unfold squeeze
  exact getD_range_map n _ j hj

theorem blocks_lt (P : (Nat → Nat) → Nat → Nat) : ∀ (n : Nat) (S : Nat → Nat), ∀ v ∈ blocks P n S, v < 256 := by
  intro n
  induction n with
  | zero => intro S v hv; cases hv
  | succ n ih =>
    intro S v hv
    rcases List.mem_append.mp hv with h | h
    · exact squeeze_lt _ _ v h
    · exact ih _ v h

theorem tapeN_lt (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat) (ct : List Nat)
    (hH : ∀ v ∈ H ct, v < 256) : ∀ v ∈ tapeN H P n ct, v < 256 := by
  intro v hv
  rcases List.mem_append.mp hv with h | h
  · exact hH v h
  · exact blocks_lt P n _ v h

theorem tapeN_zero (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (ct : List Nat) : tapeN H P 0 ct = H ct :=
  List.append_nil _

/-! The draws as a fold. -/

/-- One candidate byte x on the state (index i of the draw, sign number, packed polynomial): once the
    index is 256 nothing changes; a candidate above the index is skipped; otherwise lane i takes the
    lane of the candidate, which takes the sign. -/
def fy (st : Nat × Nat × Packed) (x : Nat) : Nat × Nat × Packed :=
  if st.1 = 256 then st else if x ≤ st.1 then (st.1 + 1, st.2.1 / 2, insertE st.1 x st.2.1 st.2.2) else st

theorem fy_done (xs : List Nat) (s : Nat) (e : Packed) : xs.foldl fy (256, s, e) = (256, s, e) := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    rw [List.foldl_cons, show fy (256, s, e) x = (256, s, e) from if_pos rfl]
    exact ih

theorem fy_acc (i s : Nat) (e : Packed) (x : Nat) (hi : i ≠ 256) (hx : x ≤ i) :
    fy (i, s, e) x = (i + 1, s / 2, insertE i x s e) := by
  show (if i = 256 then _ else if x ≤ i then _ else _) = _
  rw [if_neg hi, if_pos hx]

theorem fy_rej (i s : Nat) (e : Packed) (x : Nat) (hi : i ≠ 256) (hx : ¬ x ≤ i) : fy (i, s, e) x = (i, s, e) := by
  show (if i = 256 then _ else if x ≤ i then _ else _) = _
  rw [if_neg hi, if_neg hx]

/-- The index of the draw never exceeds 256 and never decreases. -/
theorem fy_le (xs : List Nat) : ∀ (i s : Nat) (e : Packed), i ≤ 256 → (xs.foldl fy (i, s, e)).1 ≤ 256 := by
  induction xs with
  | nil => intro i s e h; exact h
  | cons x xs ih =>
    intro i s e h
    rw [List.foldl_cons]
    by_cases hi : i = 256
    · subst hi
      rw [show fy (256, s, e) x = (256, s, e) from if_pos rfl]
      exact ih _ _ _ h
    · by_cases hx : x ≤ i
      · rw [fy_acc i s e x hi hx]; exact ih _ _ _ (by omega)
      · rw [fy_rej i s e x hi hx]; exact ih _ _ _ h

/-- The sampler of the base model as this fold: when it succeeds the index reaches 256, with its sign
    number and its polynomial. -/
theorem noble_fy : ∀ (xs : List Nat) (n i s : Nat) (p : Signed) (r : Result Signed), i + n = 256 →
    noble n i s p xs = some r → xs.foldl fy (i, s, Ball.pack p) = (256, r.1, Ball.pack r.2.1) := by
  intro xs
  induction xs with
  | nil =>
    intro n i s p r hin h
    cases n with
    | zero =>
      have e : r = (s, p, []) := (Option.some.inj h).symm
      rw [e, show i = 256 by omega]
      rfl
    | succ n => cases h
  | cons x xs ih =>
    intro n i s p r hin h
    cases n with
    | zero =>
      have e : r = (s, p, x :: xs) := (Option.some.inj h).symm
      rw [e, show i = 256 by omega]
      exact fy_done _ _ _
    | succ n =>
      have hi : i ≠ 256 := by omega
      rw [List.foldl_cons]
      have h' : (if x ≤ i then noble n (i + 1) (s / 2) (insertN i x s p) xs else noble (n + 1) i s p xs) = some r := h
      by_cases hx : x ≤ i
      · rw [if_pos hx] at h'
        rw [fy_acc i s _ x hi hx, insert_eq]
        exact ih n (i + 1) (s / 2) _ r (by omega) h'
      · rw [if_neg hx] at h'
        rw [fy_rej i s _ x hi hx]
        exact ih (n + 1) i s p r hin h'

/-- More tape after a tape that supplies the draws changes nothing but the rest. -/
theorem noble_append (ys : List Nat) : ∀ (xs : List Nat) (n i s : Nat) (p : Signed) (r : Result Signed),
    noble n i s p xs = some r → noble n i s p (xs ++ ys) = some (r.1, r.2.1, r.2.2 ++ ys) := by
  intro xs
  induction xs with
  | nil =>
    intro n i s p r h
    cases n with
    | zero =>
      have e : r = (s, p, []) := (Option.some.inj h).symm
      rw [e]
      cases ys <;> rfl
    | succ n => cases h
  | cons x xs ih =>
    intro n i s p r h
    cases n with
    | zero =>
      have e : r = (s, p, x :: xs) := (Option.some.inj h).symm
      rw [e]
      rfl
    | succ n =>
      have h' : (if x ≤ i then noble n (i + 1) (s / 2) (insertN i x s p) xs else noble (n + 1) i s p xs) = some r := h
      show (if x ≤ i then noble n (i + 1) (s / 2) (insertN i x s p) (xs ++ ys) else noble (n + 1) i s p (xs ++ ys)) = _
      by_cases hx : x ≤ i
      · rw [if_pos hx] at h' ⊢
        exact ih n _ _ _ r h'
      · rw [if_neg hx] at h' ⊢
        exact ih (n + 1) _ _ _ r h'

/-- A tape whose filter supplies n accepted bytes makes the sampler succeed. -/
theorem noble_some : ∀ (xs : List Nat) (n i s : Nat) (p : Signed), (accepted n i xs).length = n →
    ∃ r, noble n i s p xs = some r := by
  intro xs
  induction xs with
  | nil =>
    intro n i s p h
    cases n with
    | zero => exact ⟨_, rfl⟩
    | succ n => cases h
  | cons x xs ih =>
    intro n i s p h
    cases n with
    | zero => exact ⟨_, rfl⟩
    | succ n =>
      rw [Rec.accepted_cons] at h
      show ∃ r, (if x ≤ i then noble n (i + 1) (s / 2) (insertN i x s p) xs else noble (n + 1) i s p xs) = some r
      by_cases hx : x ≤ i
      · rw [if_pos hx] at h ⊢
        exact ih n _ _ _ (by simpa using h)
      · rw [if_neg hx] at h ⊢
        exact ih (n + 1) _ _ _ h

/-- The challenge of a tape that supplies the draws is the challenge of any longer tape. -/
theorem sample_prefix (sg : Nat) (xs ys : List Nat) (c : Nat → Nat) (h : sampleNoble .l65 sg xs = some c) :
    sampleNoble .l65 sg (xs ++ ys) = some c := by
  unfold sampleNoble Ball.runN at h ⊢
  rw [List.map_append]
  cases hn : noble Level.l65.tau (256 - Level.l65.tau) sg Ball.zero (xs.map (· % 256)) with
  | none => rw [hn] at h; cases h
  | some r =>
    rw [hn] at h
    rw [noble_append _ _ _ _ _ _ r hn]
    exact h

/-- When the first block supplies the draws, the challenge of the whole tape is the challenge of the
    first block. -/
theorem sample_first (sg : Nat) (xs ys : List Nat) (hx : ∀ v ∈ xs, v < 256) (c : Nat → Nat)
    (hno : (accepted 49 207 xs).length = 49) (h : sampleNoble .l65 sg (xs ++ ys) = some c) :
    sampleNoble .l65 sg xs = some c := by
  obtain ⟨r, hr⟩ := noble_some xs 49 207 sg Ball.zero hno
  have h1 : sampleNoble .l65 sg xs = some fun k => Ball.repr (r.2.1 k) := by
    unfold sampleNoble Ball.runN
    rw [Rec.map_mod xs hx]
    show (noble 49 207 sg Ball.zero xs).map _ = _
    rw [hr]
    rfl
  rw [sample_prefix sg xs ys _ h1] at h
  rw [h1]
  exact h

/-- Lane k of the packed polynomial is coefficient k xor 3. -/
theorem lane_quad : ∀ k, k < 256 → lane k = 4 * (k / 4) + (3 - k % 4) := by decide +kernel

theorem lane_lt : ∀ k, k < 256 → lane k < 256 := by decide +kernel

/-- The challenge of the base model on a tape of bytes: the fold over the tape, from the index 207 and
    the zero polynomial, ends at the index 256 with the challenge in packed lanes. -/
theorem sample_fy (sg : Nat) (T : List Nat) (hT : ∀ v ∈ T, v < 256) (c : Nat → Nat)
    (h : sampleNoble .l65 sg T = some c) :
    ∃ s', T.foldl fy (207, sg, fun _ => 0) = (256, s', fun k => c (lane k)) := by
  unfold sampleNoble Ball.runN at h
  rw [Rec.map_mod T hT] at h
  cases hn : noble Level.l65.tau (256 - Level.l65.tau) sg Ball.zero T with
  | none => rw [hn] at h; cases h
  | some r =>
    rw [hn] at h
    have e : c = fun k => Ball.repr (r.2.1 k) := (Option.some.inj h).symm
    have f := noble_fy T 49 207 sg Ball.zero r rfl hn
    refine ⟨r.1, ?_⟩
    rw [e]
    exact f

/-- The coefficients of the challenge are residues. -/
theorem sample_lt (sg : Nat) (T : List Nat) (c : Nat → Nat) (h : sampleNoble .l65 sg T = some c) (k : Nat) :
    c k < 8380417 := by
  unfold sampleNoble Ball.runN at h
  cases hn : noble Level.l65.tau (256 - Level.l65.tau) sg Ball.zero (T.map (· % 256)) with
  | none => rw [hn] at h; cases h
  | some r =>
    rw [hn] at h
    have e : c = fun k => Ball.repr (r.2.1 k) := (Option.some.inj h).symm
    rw [e]
    show ((r.2.1 k) % (MLDSA.q : Int)).toNat < 8380417
    have h1 := Int.emod_nonneg (r.2.1 k) (show (MLDSA.q : Int) ≠ 0 by decide)
    have h2 := Int.emod_lt_of_pos (r.2.1 k) (show (0 : Int) < MLDSA.q by decide)
    have : (MLDSA.q : Int) = 8380417 := rfl
    omega

end MLDSA.KS.Host
