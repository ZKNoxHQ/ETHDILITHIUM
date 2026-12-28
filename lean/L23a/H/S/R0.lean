/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/S/R0.lean to the helper V20.
   L2b: entering and leaving the rounds on the sponge path.

   Before the rounds (`r0_entry`): a symbolic state whose seven state words are, after a change of
   valuation, the atom template of lanes S, whose next word is the constant L (the return label), with
   the nine cached constants below and the memory template `memLo` on [0, 288), gives the template
   `inStateS 0` under the valuation of the lanes of S, of the label L and of memory [288, 544) as it is
   (`gOf L mem`). After the rounds (`label_val`, `frame_bits`): the label is still L and memory
   [288, 544) holds the same bits. -/
import L23a.H.S.ChainS
import L23a.H.S.Reval
import L23a.H.S.ProgS
import L23a.H.Perm

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- Lanes 25 to 56: memory [288, 544) in blocks of 8 bytes; lanes 57 to 60: the label L. -/
def gOf (L : Nat) (mem : Nat → Nat) : Nat → Nat :=
  fun s => if s < 57 then wordAt mem (288 + 8 * (s - 25)) / 2 ^ 192 else L / 2 ^ (64 * (60 - s)) % 2 ^ 64

/-- The check before the rounds. -/
def r0Check (σ : Nat → Option (Nat × Bool)) (L : Nat) (s : SState) : Bool :=
  match s.stack with
  | w0 :: w1 :: w2 :: w3 :: w4 :: w5 :: w6 :: lbl :: cs =>
    revalWs σ [w0, w1, w2, w3, w4, w5, w6] (stateK atomF 0 (rotK 0) ordIn) && lbl.val? == some L &&
      wordsLe cs (cvals.reverse.map constW) && leS 8192 s.mem memLo
  | _ => false

/-- The state after the rounds, with the label as a constant. -/
def finStateL (L : Nat) : SState :=
  ⟨stateK atomF 0 (rotK 24) [0, 4, 1, 2, 3, 5, 6] ++ constW L :: cvals.reverse.map constW, memS⟩

/-! Blocks of 64 bits. -/

theorem chunk_bit (A : Nat → Nat) (q L j : Nat) (hq : q % 64 = 0) (hL : L < 64) (hj : j < 64) :
    evalF (posV (ρA A) (q + j)) (.lin (2 ^ (64 * L + 63)) false) = (A L).testBit (63 - j) := by
  rw [atomAt_eval _ _ _ (by unfold NB; omega)]
  unfold atomAt ρA
  have h1 : (64 * L + 63) / 64 = L := by omega
  have h2 : (64 * L + 63) % 64 = 63 := by omega
  have h3 : (q + j) % 64 = j := by omega
  rw [h1, h2, h3, show (63 + (64 - j)) % 64 = 63 - j by omega, show (64 * L + (63 - j)) / 64 = L by omega,
    show (64 * L + (63 - j)) % 64 = 63 - j by omega]

theorem chunks_iff (A : Nat → Nat) (bit : Nat → Bool) :
    ∀ (k L0 q : Nat), q % 64 = 0 → L0 + k ≤ 64 →
      (SegsOK (ρA A) bit q ((List.range k).map fun i => chunkS (L0 + i)) ↔
        ∀ i j, i < k → j < 64 → bit (q + 64 * i + j) = (A (L0 + i)).testBit (63 - j))
  | 0, L0, q, _, _ => by simp [SegsOK]
  | k + 1, L0, q, hq, hk => by
    rw [List.range_succ_eq_map, List.map_cons, List.map_map]
    have e : ((fun i => chunkS (L0 + i)) ∘ Nat.succ) = fun i => chunkS ((L0 + 1) + i) := by
      funext i; simp only [Function.comp]; congr 1; omega
    rw [e]
    have ih := chunks_iff A bit k (L0 + 1) (q + 64) (by omega) (by omega)
    simp only [chunkS, SegsOK, cellOK] at ih ⊢
    rw [ih]
    constructor
    · rintro ⟨h1, h2⟩ i j hi hj
      cases i with
      | zero =>
        have := h1 j hj
        rw [chunk_bit A q (L0 + 0) j hq (by omega) hj] at this
        rw [Nat.mul_zero, Nat.add_zero, Nat.add_zero]; exact this.symm
      | succ i =>
        have := h2 i j (by omega) hj
        rw [show q + 64 + 64 * i + j = q + 64 * (i + 1) + j by omega, show L0 + 1 + i = L0 + (i + 1) by omega] at this
        exact this
    · intro h
      refine ⟨fun j hj => ?_, fun i j hi hj => ?_⟩
      · rw [chunk_bit A q (L0 + 0) j hq (by omega) hj]
        have := h 0 j (by omega) hj
        rw [Nat.mul_zero, Nat.add_zero, Nat.add_zero] at this; exact this.symm
      · have := h (i + 1) j (by omega) hj
        rw [show q + 64 * (i + 1) + j = q + 64 + 64 * i + j by omega, show L0 + (i + 1) = L0 + 1 + i by omega] at this
        exact this

theorem wlen_chunks (k L0 : Nat) : wlen ((List.range k).map fun i => chunkS (L0 + i)) = 64 * k := by
  induction k with
  | zero => rfl
  | succ k ih => rw [List.range_succ, List.map_append, wlen_append, ih]; simp [chunkS, wlen]; omega

theorem label_bits (L i j : Nat) (hi : i < 4) (hj : j < 64) :
    wbit L (64 * i + j) = (L / 2 ^ (64 * (3 - i)) % 2 ^ 64).testBit (63 - j) := by
  unfold wbit
  rw [Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  simp only [show 63 - j < 64 by omega, decide_true, Bool.true_and]
  congr 1; omega

theorem label_ok (A : Nat → Nat) (L : Nat) (hL : L < 2 ^ 256) (hA : ∀ i, i < 4 → A (57 + i) = L / 2 ^ (64 * (3 - i)) % 2 ^ 64) :
    WordOK (ρA A) L labelW := by
  refine ⟨hL, wlen_chunks 4 57, (chunks_iff A (wbit L) 4 57 0 rfl (by decide)).2 fun i j hi hj => ?_⟩
  rw [Nat.zero_add, hA i hi, label_bits L i j hi hj]

theorem label_val (A : Nat → Nat) (L x : Nat) (hL : L < 2 ^ 256)
    (hA : ∀ i, i < 4 → A (57 + i) = L / 2 ^ (64 * (3 - i)) % 2 ^ 64) (hx : WordOK (ρA A) x labelW) : x = L := by
  have hb := (chunks_iff A (wbit x) 4 57 0 rfl (by decide)).1 hx.2.2
  apply Nat.eq_of_testBit_eq
  intro p
  by_cases hp : p < 256
  · have := hb ((255 - p) / 64) ((255 - p) % 64) (by omega) (by omega)
    rw [Nat.zero_add, hA _ (by omega), ← label_bits L _ _ (by omega) (by omega)] at this
    unfold wbit at this
    rw [show 255 - (64 * ((255 - p) / 64) + (255 - p) % 64) = p by omega] at this
    exact this
  · rw [testBit_hi x 256 p hx.1 (by omega), testBit_hi L 256 p hL (by omega)]

theorem frame_bits (mem : Nat → Nat) (hm : ∀ a, mem a < 256) (c j : Nat) (hj : j < 64) :
    bitM mem (2304 + 64 * c + j) = (wordAt mem (288 + 8 * c) / 2 ^ 192).testBit (63 - j) := by
  rw [Nat.testBit_div_two_pow, show 63 - j + 192 = 255 - j by omega,
    show 2304 + 64 * c + j = 8 * (288 + 8 * c) + j by omega, ← wbit_wordAt mem hm _ j (by omega)]
  rfl

theorem frame_ok (A : Nat → Nat) (mem : Nat → Nat) (hm : ∀ a, mem a < 256)
    (hA : ∀ c, c < 32 → A (25 + c) = wordAt mem (288 + 8 * c) / 2 ^ 192) : SegsOK (ρA A) (bitM mem) 2304 frameS :=
  (chunks_iff A (bitM mem) 32 25 2304 rfl (by decide)).2 fun i j hi hj => by
    rw [hA i hi]; exact frame_bits mem hm i j hj

/-- After the rounds, memory [288, 544) is as before. -/
theorem frame_same (A : Nat → Nat) (mem mem' : Nat → Nat) (hm : ∀ a, mem a < 256)
    (hA : ∀ c, c < 32 → A (25 + c) = wordAt mem (288 + 8 * c) / 2 ^ 192) (h : MemOK (ρA A) mem' memS) :
    ∀ a, 288 ≤ a → a < 544 → mem' a = mem a := by
  have h2 := (segsOK_append _ _ _ _ 0).1 h.2
  have hb := (chunks_iff A (bitM mem') 32 25 2304 rfl (by decide)).1 (by have := h2.2; exact this)
  intro a ha1 ha2
  apply Nat.eq_of_testBit_eq
  intro b
  by_cases hb8 : b < 8
  · have := hb ((a - 288) / 8) ((8 * a + 7 - b) - 2304 - 64 * ((a - 288) / 8)) (by omega) (by omega)
    rw [hA _ (by omega), ← frame_bits mem hm _ _ (by omega)] at this
    rw [show 2304 + 64 * ((a - 288) / 8) + (8 * a + 7 - b - 2304 - 64 * ((a - 288) / 8)) = 8 * a + (7 - b) by omega] at this
    unfold bitM at this
    rw [show (8 * a + (7 - b)) / 8 = a by omega, show 7 - (8 * a + (7 - b)) % 8 = b by omega] at this
    exact this
  · rw [testBit_hi _ 8 _ (h.1 a) (by omega), testBit_hi _ 8 _ (hm a) (by omega)]

theorem wordsOK_append (ρ : Nat → Bool) : ∀ (xs ys : List Nat) (ws vs : List Word), WordsOK ρ xs ws → WordsOK ρ ys vs →
    WordsOK ρ (xs ++ ys) (ws ++ vs)
  | [], _, [], _, _, h => h
  | x :: xs, ys, w :: ws, vs, ⟨h1, h2⟩, h => ⟨h1, wordsOK_append ρ xs ys ws vs h2 h⟩
  | [], _, _ :: _, _, h, _ | _ :: _, _, [], _, h, _ => by simp [WordsOK] at h

theorem memLo_free : memLo.all (fun s => cst3 s.2) = true := by decide

theorem gOf_label (L : Nat) (mem : Nat → Nat) (A : Array UInt64) (i : Nat) (hi : i < 4) :
    extL A (gOf L mem) (57 + i) = L / 2 ^ (64 * (3 - i)) % 2 ^ 64 := by
  rw [extL_hi _ _ _ (by omega)]
  unfold gOf
  rw [if_neg (by omega), show 60 - (57 + i) = 3 - i by omega]

theorem gOf_frame (L : Nat) (mem : Nat → Nat) (A : Array UInt64) (c : Nat) (hc : c < 32) :
    extL A (gOf L mem) (25 + c) = wordAt mem (288 + 8 * c) / 2 ^ 192 := by
  rw [extL_hi _ _ _ (by omega)]
  unfold gOf
  rw [if_pos (by omega), show 25 + c - 25 = c by omega]

/-- **Before the rounds.** -/
theorem r0_entry (ρ : Nat → Bool) (σ : Nat → Option (Nat × Bool)) (S : Nat → Nat) (hS : ∀ i, i < 25 → S i < 2 ^ 64)
    (hσ : ∀ α p, σ α = some p → α < 1600 ∧ ρA S α = (par ρ p.1 ^^ p.2)) (L : Nat) (hL : L < 2 ^ 256)
    (st : List Nat) (mem : Nat → Nat) (s : SState) (hs : StOK ρ st mem s) (h : r0Check σ L s = true) :
    StOK (ρA (extL (a0Of S) (gOf L mem))) st mem (inStateS 0) := by
  obtain ⟨S', M⟩ := s
  obtain ⟨hst, hmem⟩ := hs
  simp only at hst hmem
  unfold r0Check at h
  simp only at h
  split at h
  · next _ w0 w1 w2 w3 w4 w5 w6 lbl cs =>
    simp only [Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨⟨h1, h2⟩, h3⟩, h4⟩ := h
    obtain ⟨x0, s0, rfl, k0, g0⟩ := wordsOK_cons ρ st _ _ hst
    obtain ⟨x1, s1, rfl, k1, g1⟩ := wordsOK_cons ρ s0 _ _ g0
    obtain ⟨x2, s2, rfl, k2, g2⟩ := wordsOK_cons ρ s1 _ _ g1
    obtain ⟨x3, s3, rfl, k3, g3⟩ := wordsOK_cons ρ s2 _ _ g2
    obtain ⟨x4, s4, rfl, k4, g4⟩ := wordsOK_cons ρ s3 _ _ g3
    obtain ⟨x5, s5, rfl, k5, g5⟩ := wordsOK_cons ρ s4 _ _ g4
    obtain ⟨x6, s6, rfl, k6, g6⟩ := wordsOK_cons ρ s5 _ _ g5
    obtain ⟨xl, xs, rfl, kl, gl⟩ := wordsOK_cons ρ s6 _ _ g6
    have hσ' : ∀ α p, σ α = some p → ρA (extL (a0Of S) (gOf L mem)) α = (par ρ p.1 ^^ p.2) := by
      intro α p hp
      obtain ⟨hα, e⟩ := hσ α p hp
      rw [← e]
      unfold ρA
      rw [extL_lo _ _ _ (by omega)]
      exact congrArg (fun v => Nat.testBit v (α % 64)) (lanes_a0 S hS _ (by omega))
    have w7 := revalWs_ok ρ _ σ hσ' [x0, x1, x2, x3, x4, x5, x6] [w0, w1, w2, w3, w4, w5, w6] _
      ⟨k0, k1, k2, k3, k4, k5, k6, trivial⟩ h1
    have hxl : xl = L := val_eq ρ xl L lbl kl h2
    subst hxl
    have wl : WordOK (ρA (extL (a0Of S) (gOf xl mem))) xl labelW := label_ok _ xl hL (fun i hi => gOf_label xl mem _ i hi)
    have wc := words_free ρ (ρA (extL (a0Of S) (gOf xl mem))) xs _ (by decide) (wordsLe_ok ρ xs cs _ gl h3)
    refine ⟨wordsOK_append _ [x0, x1, x2, x3, x4, x5, x6] (xl :: xs) _ lowStackS w7 ⟨wl, wc⟩, hmem.1, ?_⟩
    refine (segsOK_append _ _ memLo frameS 0).2 ⟨segs_free ρ _ _ memLo 0 memLo_free (leS_ok ρ _ 8192 M memLo 0 h4 hmem.2), ?_⟩
    exact frame_ok _ mem hmem.1 (fun c hc => gOf_frame xl mem _ c hc)
  · cases h

end MLDSA.KS.Helper.V
