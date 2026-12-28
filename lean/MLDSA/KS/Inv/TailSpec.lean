/- SPDX-License-Identifier: MIT
   The hint and w1 stage of the inverse kernel: what the tail returns.

   `tail_spec`: from the state reached after the eight columns (the 62 words
   in memory, two on the stack), the tail returns 128 bytes. Byte b holds the
   w1 values of coefficients 2b and 2b+1, low nibble first. The w1 value of
   coefficient k = 32j + 4c + rho l is `correctCell 16` of bits 59..63 of lane
   l of the column word (c, j), with bit k of the hint mask read at 2072.
   The proof runs the tail on abstract bits (Bits.lean) in two phases: the
   permutation of the mask, then everything else with the permuted mask as
   fresh input bits. -/
import MLDSA.KS.Inv.TailCheckP

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Bits

/-! Generic facts. -/

theorem lt_two_pow_of (v k t : Nat) (hv : v < 2^k) (ht : k ≤ t) : v < 2^t :=
  Nat.lt_of_lt_of_le hv (Nat.pow_le_pow_right (by decide) ht)

theorem varW_length (w : Nat) : (varW w).length = 256 := by simp [varW]

theorem varW_ag (σ : Nat → Bool) (w x : Nat) (hx : x < 2^256)
    (hσ : ∀ i, i < 256 → σ (256 * w + i) = x.testBit i) : WAg σ (varW w) x := by
  refine ⟨varW_length w, ?_⟩
  apply Nat.eq_of_testBit_eq
  intro i
  rw [bv_testBit]
  by_cases hi : i < 256
  · rw [getD_eq _ _ (by simp [varW, hi])]
    simp [varW, BE.eval, hσ i hi]
  · rw [getD_out _ _ (by simp [varW]; omega)]
    simp only [ff, BE.eval]
    exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hx (Nat.pow_le_pow_right (by decide) (by omega)))

theorem bv_congr (σ σ' : Nat → Bool) (w : AW) (h : ∀ e ∈ w, ∀ n ∈ e.vars, σ n = σ' n) : bv σ w = bv σ' w := by
  induction w with
  | nil => rfl
  | cons e w ih =>
    simp only [bv]
    rw [BE.eval_congr σ σ' e (h e List.mem_cons_self), ih (fun e' he' => h e' (List.mem_cons_of_mem _ he'))]

/-! Parity of a set of mask bits. -/

def pfold (f : Nat → Bool) (L : List Nat) (a : Bool) : Bool := L.foldl (fun acc i => Bool.xor acc (f i)) a

theorem pfold_xor (f g : Nat → Bool) (L : List Nat) (a b : Bool) :
    pfold (fun i => Bool.xor (f i) (g i)) L (Bool.xor a b) = Bool.xor (pfold f L a) (pfold g L b) := by
  induction L generalizing a b with
  | nil => rfl
  | cons i L ih =>
    simp only [pfold, List.foldl_cons] at *
    rw [← ih]
    congr 1
    cases a <;> cases b <;> cases f i <;> cases g i <;> rfl

def xorPar (σ : Nat → Bool) (m : Nat) : Bool := pfold (fun i => m.testBit i && σ (16384 + i)) (List.range 256) false

theorem xorPar_xor (σ : Nat → Bool) (x y : Nat) : xorPar σ (x ^^^ y) = Bool.xor (xorPar σ x) (xorPar σ y) := by
  unfold xorPar
  rw [← pfold_xor]
  have e : (fun i => (x ^^^ y).testBit i && σ (16384 + i)) =
      (fun i => Bool.xor (x.testBit i && σ (16384 + i)) (y.testBit i && σ (16384 + i))) := by
    funext i
    rw [Nat.testBit_xor]
    cases x.testBit i <;> cases y.testBit i <;> cases σ (16384 + i) <;> rfl
  rw [e]; rfl

theorem pfold_single (h : Nat → Bool) (p n : Nat) :
    pfold (fun i => decide (i = p) && h i) (List.range n) false = (decide (p < n) && h p) := by
  induction n with
  | zero => simp [pfold]
  | succ n ih =>
    simp only [pfold] at *
    rw [List.range_succ, List.foldl_append, ih, List.foldl_cons, List.foldl_nil]
    by_cases hp : p < n
    · have : ¬ n = p := by omega
      simp [hp, this, show p < n + 1 by omega]
    · by_cases hn : n = p
      · subst hn; simp
      · simp [hp, hn, show ¬ p < n + 1 by omega]

theorem xorPar_pow (σ : Nat → Bool) (p : Nat) (hp : p < 256) : xorPar σ (2^p) = σ (16384 + p) := by
  unfold xorPar
  have e : (fun i => (2^p).testBit i && σ (16384 + i)) = (fun i => decide (i = p) && σ (16384 + i)) := by
    funext i; rw [Nat.testBit_two_pow]
    by_cases h : i = p
    · subst h; simp
    · simp [h, Ne.symm h]
  rw [e, pfold_single]
  simp [hp]

theorem xorPar_zero (σ : Nat → Bool) : xorPar σ 0 = false := by
  have h := xorPar_xor σ 0 0
  rw [Nat.zero_xor] at h
  revert h
  cases xorPar σ 0 <;> simp

theorem xorMask_sound (σ : Nat → Bool) (e : BE) (m : Nat) (h : xorMask e = some m) : e.eval σ = xorPar σ m := by
  induction e generalizing m with
  | lit b =>
    cases b with
    | false => simp [xorMask] at h; subst h; simp [BE.eval, xorPar_zero]
    | true => simp [xorMask] at h
  | var n =>
    by_cases hn : 16384 ≤ n ∧ n < 16640
    · have hm : m = 2 ^ (n - 16384) := by
        unfold xorMask at h; rw [if_pos hn] at h; exact (Option.some.inj h).symm
      rw [hm, xorPar_pow σ _ (by omega)]
      show σ n = σ (16384 + (n - 16384))
      rw [show 16384 + (n - 16384) = n by omega]
    · unfold xorMask at h; rw [if_neg hn] at h; exact absurd h (by simp)
  | xor a b iha ihb =>
    simp only [xorMask] at h
    split at h
    · rename_i x y hx hy
      simp at h; subst h
      simp only [BE.eval]
      rw [iha x hx, ihb y hy, xorPar_xor]
    · simp at h
  | and a b _ _ => simp [xorMask] at h
  | or a b _ _ => simp [xorMask] at h

/-! Truth tables over six variables. -/

def idx (σ : Nat → Bool) : List Nat → Nat
  | [] => 0
  | v :: vs => (σ v).toNat + 2 * idx σ vs

theorem idx_lt (σ : Nat → Bool) (vs : List Nat) : idx σ vs < 2^vs.length := by
  induction vs with
  | nil => simp [idx]
  | cons v vs ih =>
    simp only [idx, List.length_cons, Nat.pow_succ]
    have := toNat_le (σ v)
    omega

theorem idx_testBit (σ : Nat → Bool) (vs : List Nat) (i : Nat) (h : i < vs.length) :
    (idx σ vs).testBit i = σ vs[i] := by
  induction vs generalizing i with
  | nil => simp at h
  | cons v vs ih =>
    have := toNat_le (σ v)
    cases i with
    | zero =>
      simp only [idx, Nat.testBit_zero, List.getElem_cons_zero]
      cases σ v
      · simp only [Bool.toNat_false, Nat.zero_add, Nat.mul_mod_right]; decide
      · simp only [Bool.toNat_true]
        have : (1 + 2 * idx σ vs) % 2 = 1 := by omega
        simp [this]
    | succ i =>
      rw [Nat.testBit_succ, List.getElem_cons_succ, ← ih i (by simpa using h)]
      congr 1
      simp only [idx]
      omega

theorem pos_spec (vs : List Nat) (n i : Nat) (h : pos vs n = some i) : ∃ hi : i < vs.length, vs[i] = n := by
  induction vs generalizing i with
  | nil => simp [pos] at h
  | cons v vs ih =>
    simp only [pos] at h
    split at h
    · rename_i hv; simp at h; subst h; exact ⟨by simp, by simpa using hv⟩
    · cases hp : pos vs n with
      | none => simp [hp] at h
      | some j =>
        simp [hp] at h; subst h
        obtain ⟨hj, hjv⟩ := ih j hp
        exact ⟨by simp; omega, by simpa using hjv⟩

theorem evalTT_sound (σ : Nat → Bool) (vs : List Nat) (hl : vs.length = 6) (e : BE) (T : Nat)
    (h : evalTT vs e = some T) : e.eval σ = T.testBit (idx σ vs) := by
  have hidx : idx σ vs < 64 := by have := idx_lt σ vs; rw [hl] at this; exact this
  induction e generalizing T with
  | lit b =>
    simp only [evalTT, Option.some.injEq] at h; subst h
    cases b
    · simp [BE.eval]
    · simp only [BE.eval, if_true]
      rw [Nat.testBit_two_pow_sub_one]; simp [hidx]
  | var n =>
    simp only [evalTT] at h
    cases hp : pos vs n with
    | none => simp [hp] at h
    | some i =>
      simp [hp] at h; subst h
      obtain ⟨hi, hv⟩ := pos_spec vs n i hp
      rw [pat6_bit i (by omega) _ hidx, idx_testBit σ vs i hi, hv]; rfl
  | xor a b iha ihb =>
    simp only [evalTT] at h
    split at h
    · rename_i x y hx hy; simp at h; subst h
      simp only [BE.eval]; rw [iha x hx, ihb y hy, Nat.testBit_xor]
    · simp at h
  | and a b iha ihb =>
    simp only [evalTT] at h
    split at h
    · rename_i x y hx hy; simp at h; subst h
      simp only [BE.eval]; rw [iha x hx, ihb y hy, Nat.testBit_and]
    · simp at h
  | or a b iha ihb =>
    simp only [evalTT] at h
    split at h
    · rename_i x y hx hy; simp at h; subst h
      simp only [BE.eval]; rw [iha x hx, ihb y hy, Nat.testBit_or]
    · simp at h

/-! Inputs of the tail. -/

/-- Input word w: 8c + j for a column word, 64 the mask, 65 and 66 the dead stack words. -/
def inWordT (y : Nat → Nat → Nat) (mask : Nat) (w : Nat) : Nat :=
  if w < 64 then colWord (uu y) (w / 8) (w % 8)
  else if w = 64 then mask
  else if w = 65 then W4 (uu y 1 0)
  else W4 (uu y 1 4)

def sig1 (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (n : Nat) : Bool :=
  if n < 256 * 67 then (inWordT y mask (n / 256)).testBit (n % 256)
  else if 2^20 ≤ n then (M ((n - 2^20) / 8)).testBit ((n - 2^20) % 8)
  else false

theorem inWordT_lt (y : Nat → Nat → Nat) (mask w : Nat) (hm : mask < 2^256) : inWordT y mask w < 2^256 := by
  unfold inWordT
  split
  · exact ipk_lt _ _ _ _
  · split
    · exact hm
    · split <;> exact ipk_lt _ _ _ _

theorem sig1_block (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (w i : Nat) (hw : w < 67) (hi : i < 256) :
    sig1 y mask M (256 * w + i) = (inWordT y mask w).testBit i := by
  unfold sig1
  rw [if_pos (by omega), show (256 * w + i) / 256 = w by omega, show (256 * w + i) % 256 = i by omega]

theorem sig1_byte (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (x t : Nat) (ht : t < 8) :
    sig1 y mask M (2^20 + 8 * x + t) = (M x).testBit t := by
  unfold sig1
  rw [if_neg (by omega), if_pos (by omega), show (2^20 + 8 * x + t - 2^20) / 8 = x by omega,
    show (2^20 + 8 * x + t - 2^20) % 8 = t by omega]

theorem inWordT_col (y : Nat → Nat → Nat) (mask c j : Nat) (hc : c < 8) (hj : j < 8) :
    inWordT y mask (8 * c + j) = colWord (uu y) c j := by
  unfold inWordT
  rw [if_pos (by omega), show (8 * c + j) / 8 = c by omega, show (8 * c + j) % 8 = j by omega]

/-- Value of a byte of eight formulas. -/
theorem bv8 (σ : Nat → Bool) (f : Nat → BE) (v : Nat) (hv : v < 256)
    (h : ∀ t, t < 8 → (f t).eval σ = v.testBit t) : bv σ ((List.range 8).map f) = v := by
  apply Nat.eq_of_testBit_eq
  intro t
  rw [bv_testBit]
  by_cases ht : t < 8
  · rw [getD_eq _ _ (by simp [ht])]; simp [h t ht]
  · rw [getD_out _ _ (by simp; omega)]
    simp only [ff, BE.eval]
    exact (Nat.testBit_lt_two_pow (lt_two_pow_of v 8 t hv (by omega))).symm

theorem byte_of_word (f : Nat → Nat) (a b : Nat) (hf : ∀ i, i < 32 → f (a + i) < 256) (hb : b < 32) :
    f (a + b) = wordN 32 f a / 256 ^ (31 - b) % 256 := by
  apply Nat.eq_of_testBit_eq
  intro t
  rw [show (256 : Nat) = 2^8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow,
    testBit_wordN 32 f a _ hf]
  by_cases ht : t < 8
  · rw [if_pos (by omega)]
    simp only [ht, decide_true, Bool.true_and]
    rw [show a + 32 - 1 - (t + 8 * (31 - b)) / 8 = a + b by omega, show (t + 8 * (31 - b)) % 8 = t by omega]
  · simp only [ht, decide_false, Bool.false_and]
    exact Nat.testBit_lt_two_pow (lt_two_pow_of _ 8 t (hf b hb) (by omega))

theorem memCols_lt (y : Nat → Nat → Nat) (m0 : Nat → Nat) (h : ∀ a, m0 a < 256) (a : Nat) : memCols y m0 a < 256 := by
  unfold memCols mem0 memOct
  repeat (first | apply mstoreAll_lt | exact h)

theorem stack0_ag (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (hm : mask < 2^256) :
    SAg (sig1 y mask M) stack0A (tailStack y) := by
  have blk (w : Nat) (hw : w < 67) (x : Nat) (hx : inWordT y mask w = x) : WAg (sig1 y mask M) (varW w) x := by
    subst hx
    exact varW_ag _ w _ (inWordT_lt y mask w hm) (fun i hi => sig1_block y mask M w i hw hi)
  refine ⟨blk 19 (by decide) _ (inWordT_col y mask 2 3 (by decide) (by decide)),
    blk 21 (by decide) _ (inWordT_col y mask 2 5 (by decide) (by decide)),
    ⟨ofNatW_length 0, (bv_ofNatW _ 0 (by decide)).symm⟩, blk 65 (by decide) _ (by simp [inWordT]),
    blk 66 (by decide) _ (by simp [inWordT]), trivial⟩

theorem mem0_ag (y : Nat → Nat → Nat) (mask : Nat) (m0 : Nat → Nat) (hm0 : ∀ a, m0 a < 256) :
    MAg (sig1 y mask (memCols y m0)) mem0A (memCols y m0) := by
  intro x
  have unk : (unknownByte x).length = 8 ∧ memCols y m0 x = bv (sig1 y mask (memCols y m0)) (unknownByte x) := by
    refine ⟨by simp [unknownByte], ?_⟩
    unfold unknownByte
    rw [bv8 _ _ (memCols y m0 x) (memCols_lt y m0 hm0 x)]
    intro t ht
    simp only [BE.eval]
    rw [sig1_byte _ _ _ _ _ ht]
  unfold mem0A
  split
  · rename_i hx
    simp only []
    split
    · rename_i hin
      have hj : (x - 24) / 256 < 8 := by omega
      have hc : (x - 24) % 256 / 32 < 8 := by omega
      refine ⟨by simp, ?_⟩
      generalize hJ : (x - 24) / 256 = j at *
      generalize hC : (x - 24) % 256 / 32 = c at *
      generalize hB : (x - 24) % 32 = b at *
      have hxa : x = slotAddr j c + b := by unfold slotAddr; omega
      have hnot : ¬ (c = 2 ∧ (j = 3 ∨ j = 5)) := by
        unfold inMem at hin; intro h; rcases h with ⟨rfl, rfl | rfl⟩ <;> simp at hin
      have hw := memCols_get y m0 c j hc hj hnot
      have hb : b < 32 := by omega
      rw [hxa, byte_of_word (memCols y m0) (slotAddr j c) b (fun i _ => memCols_lt y m0 hm0 _) hb, ← wordAt_eq, hw]
      symm
      apply bv8 _ _ _ (Nat.mod_lt _ (by decide))
      intro t ht
      simp only [BE.eval]
      rw [show 256 * (8 * c + j) + 8 * (31 - b) + t = 256 * (8 * c + j) + (8 * (31 - b) + t) by omega,
        sig1_block _ _ _ _ _ (by omega) (by omega), inWordT_col y mask c j hc hj]
      rw [show (256 : Nat) = 2^8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
      simp only [ht, decide_true, Bool.true_and]
      rw [show t + 8 * (31 - b) = 8 * (31 - b) + t by omega]
    · exact unk
  · exact unk

/-! The two phases. -/

theorem postInit_eq : postInit = .run ⟨varW 67 :: preStk.tail, mem0A⟩ := by
  unfold postInit; rw [preA_eq]

theorem mem0A_vars (x : Nat) : ∀ e ∈ mem0A x, ∀ n ∈ e.vars, n < 256 * 67 ∨ 256 * 68 ≤ n := by
  intro e he n hn
  unfold mem0A unknownByte at he
  split at he
  · dsimp only at he
    split at he
    · simp only [List.mem_map, List.mem_range] at he
      obtain ⟨t, ht, rfl⟩ := he
      simp only [BE.vars, List.mem_singleton] at hn
      left; omega
    · simp only [List.mem_map, List.mem_range] at he
      obtain ⟨t, ht, rfl⟩ := he
      simp only [BE.vars, List.mem_singleton] at hn
      right; omega
  · simp only [List.mem_map, List.mem_range] at he
    obtain ⟨t, ht, rfl⟩ := he
    simp only [BE.vars, List.mem_singleton] at hn
    right; omega

def sig2 (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (P : Nat) (n : Nat) : Bool :=
  if 256 * 67 ≤ n ∧ n < 256 * 68 then P.testBit (n - 256 * 67) else sig1 y mask M n

theorem sig2_out (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (P n : Nat) (h : n < 256 * 67 ∨ 256 * 68 ≤ n) :
    sig2 y mask M P n = sig1 y mask M n := by
  unfold sig2; rw [if_neg (by omega)]

theorem sig2_P (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (P i : Nat) (hi : i < 256) :
    sig2 y mask M P (256 * 67 + i) = P.testBit i := by
  unfold sig2
  rw [if_pos (by omega), show 256 * 67 + i - 256 * 67 = i by omega]

theorem SAg_congr (σ σ' : Nat → Bool) : ∀ (ws : List AW) (xs : List Nat), SAg σ ws xs →
    (∀ w ∈ ws, ∀ e ∈ w, ∀ n ∈ e.vars, σ n = σ' n) → SAg σ' ws xs
  | [], [], _, _ => trivial
  | w :: ws, x :: xs, ⟨hw, hr⟩, h => ⟨⟨hw.1, by rw [hw.2]; exact bv_congr σ σ' w (h w List.mem_cons_self)⟩,
      SAg_congr σ σ' ws xs hr (fun w' hw' => h w' (List.mem_cons_of_mem _ hw'))⟩
  | [], _ :: _, h, _ => h.elim
  | _ :: _, [], h, _ => h.elim

theorem chunkOK : ∀ c, c < 16 → bytesOK (8 * c) 8 = true
  | 0, _ => bytesOK_0
  | 1, _ => bytesOK_1
  | 2, _ => bytesOK_2
  | 3, _ => bytesOK_3
  | 4, _ => bytesOK_4
  | 5, _ => bytesOK_5
  | 6, _ => bytesOK_6
  | 7, _ => bytesOK_7
  | 8, _ => bytesOK_8
  | 9, _ => bytesOK_9
  | 10, _ => bytesOK_10
  | 11, _ => bytesOK_11
  | 12, _ => bytesOK_12
  | 13, _ => bytesOK_13
  | 14, _ => bytesOK_14
  | 15, _ => bytesOK_15
  | c + 16, h => absurd h (by omega)

theorem chunk_facts (c : Nat) (h : bytesOK (8 * c) 8 = true) : ∃ out, postA = .ret out ∧ out.length = 128 ∧
    ∀ d, d < 8 → (out.getD (8 * c + d) []).length = 8 ∧ ∀ t, t < 8 →
      evalTT (vars6 (2 * (8 * c + d) + t / 4)) ((out.getD (8 * c + d) []).getD t ff) = some (expTT (t % 4)) := by
  unfold bytesOK at h
  split at h
  · rename_i out hout
    simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at h
    obtain ⟨hl, hall⟩ := h
    exact ⟨out, hout, hl, fun d hd => ⟨(hall d hd).1, fun t ht => (hall d hd).2 t ht⟩⟩
  · simp at h

/-! The returned bytes. -/

/-- Cell of coefficient k: bits 59..63 of lane rho (k mod 4) of the word of column (k mod 32)/4, index k/32. -/
def cellOf (y : Nat → Nat → Nat) (k : Nat) : Nat :=
  colWord (uu y) (k % 32 / 4) (k / 32) / 2 ^ (64 * rho (k % 4) + 59) % 32

/-- w1 value of coefficient k with hint bit k of the mask. -/
def nibK (y : Nat → Nat → Nat) (mask k : Nat) : Nat := correctCell 16 (cellOf y k) (mask.testBit k)

def w1Byte (y : Nat → Nat → Nat) (mask b : Nat) : Nat := nibK y mask (2 * b) + 16 * nibK y mask (2 * b + 1)

theorem nibK_lt (y : Nat → Nat → Nat) (mask k : Nat) : nibK y mask k < 16 := by
  unfold nibK correctCell; simp only [show (16 : Nat) ≠ 44 by decide, if_false]
  exact Nat.lt_of_le_of_lt (Nat.and_le_right) (by decide)

theorem rho_lt (r : Nat) : rho r < 4 := by
  unfold rho
  match r with
  | 0 => decide
  | 1 => decide
  | 2 => decide
  | 3 => decide
  | r + 4 => simp

theorem cell_bits (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (k : Nat) (hk : k < 256) (a : Nat)
    (ha : ∀ u, u < 5 → a.testBit u = sig1 y mask M (cellVar k u)) : a % 32 = cellOf y k := by
  apply Nat.eq_of_testBit_eq
  intro u
  have e1 : (a % 32).testBit u = (decide (u < 5) && a.testBit u) := Nat.testBit_mod_two_pow a 5 u
  have e2 : (cellOf y k).testBit u = (decide (u < 5) &&
      (colWord (uu y) (k % 32 / 4) (k / 32)).testBit (u + (64 * rho (k % 4) + 59))) := by
    unfold cellOf
    show ((colWord (uu y) (k % 32 / 4) (k / 32) / 2 ^ (64 * rho (k % 4) + 59)) % 2^5).testBit u = _
    rw [Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  rw [e1, e2]
  by_cases hu : u < 5
  · simp only [hu, decide_true, Bool.true_and]
    have hl := rho_lt (k % 4)
    rw [ha u hu]
    unfold cellVar
    rw [show 256 * (8 * (k % 32 / 4) + k / 32) + 64 * rho (k % 4) + 59 + u =
      256 * (8 * (k % 32 / 4) + k / 32) + (64 * rho (k % 4) + 59 + u) by omega,
      sig1_block _ _ _ _ _ (by omega) (by omega), inWordT_col _ _ _ _ (by omega) (by omega)]
    rw [show u + (64 * rho (k % 4) + 59) = 64 * rho (k % 4) + 59 + u by omega]
  · simp [hu]

theorem cdword_lt' (cd : Nat → UInt8) (off : Nat) : cdword cd off < 2^256 := by
  have := wordN_lt 32 (fun a => (cd a).toNat) off (fun i _ => (cd (off + i)).toNat_lt)
  exact Nat.lt_of_lt_of_le this (by decide)

theorem nib_bit (y : Nat → Nat → Nat) (mask b t : Nat) (ht : t < 8) :
    (w1Byte y mask b).testBit t = (nibK y mask (2 * b + t / 4)).testBit (t % 4) := by
  unfold w1Byte
  rw [Nat.add_comm, show (16 : Nat) = 2^4 from rfl, Nat.testBit_two_pow_mul_add _ (nibK_lt y mask (2 * b))]
  by_cases h4 : t < 4
  · rw [if_pos h4, show t / 4 = 0 by omega, show t % 4 = t by omega, Nat.add_zero]
  · rw [if_neg h4, show t / 4 = 1 by omega, show t % 4 = t - 4 by omega]

theorem getElem_getD {α : Type} (l : List α) (i : Nat) (h : i < l.length) (d : α) : l[i] = l.getD i d := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h]; rfl

/-- The returned bytes, from the per-byte checks. -/
theorem out_bytes (y : Nat → Nat → Nat) (mask : Nat) (M : Nat → Nat) (x : Nat) (out : List (List BE))
    (hpost : postA = .ret out) (hl128 : out.length = 128)
    (xbit : ∀ i, i < 256 → x.testBit i = mask.testBit (piOf i)) :
    out.map (bv (sig2 y mask M x)) = (List.range 128).map fun b => w1Byte y mask b := by
  apply List.ext_getElem
  · simp [hl128]
  · intro b h1 h2
    simp only [List.getElem_map, List.getElem_range]
    have hb : b < 128 := by simpa using h2
    obtain ⟨out', hpost', -, hfacts⟩ := chunk_facts (b / 8) (chunkOK (b / 8) (by omega))
    have hoo : out' = out := by
      have e := hpost'.symm.trans hpost
      cases e; rfl
    subst hoo
    obtain ⟨hl8, hbits⟩ := hfacts (b % 8) (Nat.mod_lt _ (by decide))
    rw [show 8 * (b / 8) + b % 8 = b by omega] at hl8 hbits
    rw [getElem_getD out' b (by rw [hl128]; exact hb) []]
    apply Nat.eq_of_testBit_eq
    intro t
    rw [bv_testBit]
    by_cases ht : t < 8
    · have hk : 2 * b + t / 4 < 256 := by omega
      have hv6 : (vars6 (2 * b + t / 4)).length = 6 := rfl
      rw [evalTT_sound (sig2 y mask M x) _ hv6 _ _ (hbits t ht)]
      have hidx := idx_lt (sig2 y mask M x) (vars6 (2 * b + t / 4))
      rw [hv6] at hidx
      rw [expTT_bit (t % 4) (by omega) _ hidx]
      have hcell := cell_bits y mask M (2 * b + t / 4) hk (idx (sig2 y mask M x) (vars6 (2 * b + t / 4)))
        (fun u hu => by
          rw [idx_testBit _ _ u (by rw [hv6]; omega)]
          have hvu : (vars6 (2 * b + t / 4))[u]'(by rw [hv6]; omega) = cellVar (2 * b + t / 4) u := by
            match u, hu with
            | 0, _ => rfl
            | 1, _ => rfl
            | 2, _ => rfl
            | 3, _ => rfl
            | 4, _ => rfl
          rw [hvu]
          apply sig2_out
          left; unfold cellVar; have := rho_lt ((2 * b + t / 4) % 4); omega)
      have hhint : (idx (sig2 y mask M x) (vars6 (2 * b + t / 4))).testBit 5 = mask.testBit (2 * b + t / 4) := by
        rw [idx_testBit _ _ 5 (by rw [hv6]; omega)]
        show sig2 y mask M x (256 * 67 + psiOf (2 * b + t / 4)) = _
        rw [sig2_P y mask M x _ (psi_lt _ hk), xbit _ (psi_lt _ hk), pi_psi _ hk]
      rw [hcell, hhint, nib_bit y mask b t ht]
      rfl
    · rw [getD_out _ _ (by omega)]
      simp only [ff, BE.eval]
      have : w1Byte y mask b < 256 := by
        unfold w1Byte; have := nibK_lt y mask (2*b); have := nibK_lt y mask (2*b+1); omega
      exact (Nat.testBit_lt_two_pow (lt_two_pow_of _ 8 t this (by omega))).symm

set_option maxRecDepth 100000 in
theorem tail_spec (y : Nat → Nat → Nat) (m0 : Nat → Nat) (hm0 : ∀ a, m0 a < 256) (cd : Nat → UInt8) :
    run cd tailOps (.running ⟨tailStack y, memCols y m0⟩) =
      .returned ((List.range 128).map fun b => w1Byte y (cdword cd 2072) b) := by
  have hmask : cdword cd 2072 < 2^256 := cdword_lt' cd 2072
  generalize hMk : cdword cd 2072 = mask at *
  have hmem := mem0_ag y mask m0 hm0
  generalize memCols y m0 = M at hmem ⊢
  let σ1 := sig1 y mask M
  have hcd1 : ∀ n w, cdA0 n = some w → WAg σ1 w (cdword cd n) := by
    intro n w h
    unfold cdA0 at h
    split at h
    · rename_i hn; subst hn; simp at h; subst h
      rw [hMk]
      exact varW_ag σ1 64 mask hmask (fun i hi => by
        show sig1 y mask M (256 * 64 + i) = _
        rw [sig1_block y mask M 64 i (by decide) hi]; simp [inWordT])
    · simp at h
  have a0 : RAg σ1 (.run ⟨stack0A, mem0A⟩) (.running ⟨tailStack y, M⟩) := by
    show SAg σ1 stack0A (tailStack y) ∧ MAg σ1 mem0A M
    exact ⟨stack0_ag y mask M hmask, hmem⟩
  -- phase 1
  have r1 := arun_sound σ1 cd cdA0 hcd1 tailPre (.run ⟨stack0A, mem0A⟩) (.running ⟨tailStack y, M⟩) a0
  obtain ⟨st, hst⟩ : ∃ st, run cd tailPre (.running ⟨tailStack y, M⟩) = .running ⟨st, M⟩ := ⟨_, rfl⟩
  have e1 : arun cdA0 tailPre (.run ⟨stack0A, mem0A⟩) = preA := rfl
  rw [e1, preA_eq, hst] at r1
  obtain ⟨hs1, -⟩ := r1
  have hpre := preOK_true
  unfold preOK at hpre
  rw [preA_eq] at hpre
  simp only [Bool.and_eq_true, beq_iff_eq, List.all_eq_true, List.mem_range] at hpre
  obtain ⟨⟨hlen, hnoP⟩, hhl, hxor⟩ := hpre
  cases hps : preStk with
  | nil => rw [hps] at hlen; simp at hlen
  | cons h tl =>
    rw [hps] at hs1 hnoP hhl hxor
    cases st with
    | nil => exact hs1.elim
    | cons x rest =>
      obtain ⟨hx, hrest⟩ := hs1
      have xbit : ∀ i, i < 256 → x.testBit i = mask.testBit (piOf i) := by
        intro i hi
        rw [hx.2, bv_testBit]
        simp only [List.headD_cons] at hxor
        rw [xorMask_sound σ1 _ _ (hxor i hi), xorPar_pow σ1 _ (pi_lt i hi)]
        show sig1 y mask M (16384 + piOf i) = _
        rw [show 16384 + piOf i = 256 * 64 + piOf i by omega, sig1_block y mask M 64 _ (by decide) (pi_lt i hi)]
        simp [inWordT]
      have hxlt : x < 2^256 := by rw [hx.2, ← hx.1]; exact bv_lt σ1 h
      -- phase 2
      let σ2 := sig2 y mask M x
      have hcd2 : ∀ n w, cdA0 n = some w → WAg σ2 w (cdword cd n) := by
        intro n w hw
        have h1 := hcd1 n w hw
        unfold cdA0 at hw
        split at hw
        · simp at hw; subst hw
          refine ⟨h1.1, ?_⟩
          rw [h1.2]
          apply bv_congr
          intro e he v hv
          simp only [varW, List.mem_map, List.mem_range] at he
          obtain ⟨i, hi, rfl⟩ := he
          simp only [BE.vars, List.mem_singleton] at hv
          subst hv
          exact (sig2_out y mask M x _ (by omega)).symm
        · simp at hw
      have hP : WAg σ2 (varW 67) x := varW_ag σ2 67 x hxlt (fun i hi => sig2_P y mask M x i hi)
      have hT : SAg σ2 tl rest := by
        apply SAg_congr σ1 σ2 tl rest hrest
        intro w hw e he n hn
        have := hnoP w hw
        simp only [noP, List.all_eq_true, Bool.or_eq_true, decide_eq_true_eq] at this
        exact (sig2_out y mask M x n (this e he n hn)).symm
      have hM2 : MAg σ2 mem0A M := by
        intro z
        refine ⟨(hmem z).1, ?_⟩
        rw [(hmem z).2]
        exact bv_congr _ _ _ (fun e he n hn => (sig2_out y mask M x n (mem0A_vars z e he n hn)).symm)
      have a2 : RAg σ2 postInit (.running ⟨x :: rest, M⟩) := by
        rw [postInit_eq, hps]
        exact ⟨⟨hP, hT⟩, hM2⟩
      have r2 := arun_sound σ2 cd cdA0 hcd2 tailPost _ _ a2
      obtain ⟨out, hpost, hl128, -⟩ := chunk_facts 0 (chunkOK 0 (by decide))
      have e2 : arun cdA0 tailPost postInit = postA := rfl
      rw [e2, hpost] at r2
      have split : tailOps = tailPre ++ tailPost := (List.take_append_drop 46 tailOps).symm
      rw [split, run_append, hst]
      revert r2
      generalize run cd tailPost (.running ⟨x :: rest, M⟩) = R
      intro r2
      cases R with
      | running _ => exact r2.elim
      | failed => exact r2.elim
      | returned o =>
        simp only [RAg] at r2
        subst r2
        congr 1
        exact out_bytes y mask M x out hpost hl128 xbit

end MLDSA.KS.Inv
