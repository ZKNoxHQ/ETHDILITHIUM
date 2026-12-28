/- SPDX-License-Identifier: MIT
   The order check of the hint decoder of the forward kernel.

   The decoder loads the indices of one row at the end of a 32-byte word w
   and tests that they increase strictly with one subtraction: with
   K = 0x0101...0100 (`KH`), it forms
     X = (K + ((w >> 8) - w)) xor (w >> 8) xor w
   and rejects when (X and K) << (256 - 8n) is not zero, n being the number
   of indices. Byte i of w counted from the least significant one is
   `lb w i`; the indices in signature order are lb w (n-1), ..., lb w 0.

   bit_carry: bit m of a sum, in terms of its parts below bit m.
   flag_iff: bit 8j of X is the carry of K + (w >> 8) - w into byte j.
   flags_dec: these bits are all zero for 1 ≤ i ≤ j exactly when
   lb w (i+1) < lb w i for all i < j (`Dec w j`).
   g_zero: the value tested by the decoder is zero exactly when the last n
   bytes of w increase strictly. -/
import MLDSA.KS.Arith

namespace MLDSA.KS.Hint
open MLDSA.KS

/-- (2^256 - 1 - 93) / 255: bit 0 of every byte but the least significant one. -/
def KH : Nat := (2^256 - 1 - 93) / 255

theorem kh_low : KH % 256 = 0 := by decide

set_option maxRecDepth 100000 in
theorem kh_bit_all : (List.range 256).all (fun t => KH.testBit t == decide (t % 8 = 0 ∧ 8 ≤ t)) = true := by
  decide +kernel

theorem kh_bit (t : Nat) (ht : t < 256) : KH.testBit t = decide (t % 8 = 0 ∧ 8 ≤ t) :=
  beq_iff_eq.mp (List.all_eq_true.mp kh_bit_all t (List.mem_range.mpr ht))

theorem kh_byte_all : (List.range 32).all (fun j => j == 0 || KH / 256^j % 256 == 1) = true := by
  decide +kernel

theorem kh_byte (j : Nat) (h1 : 1 ≤ j) (h2 : j < 32) : KH / 256^j % 256 = 1 := by
  have := List.all_eq_true.mp kh_byte_all j (List.mem_range.mpr h2)
  rw [Bool.or_eq_true] at this
  rcases this with h | h
  · exact absurd (beq_iff_eq.mp h) (by omega)
  · exact beq_iff_eq.mp h

theorem xbit (y u v m : Nat) :
    ((y ^^^ u ^^^ v).testBit m = true) ↔ (y / 2^m % 2 + u / 2^m % 2 + v / 2^m % 2) % 2 = 1 := by
  rw [Nat.testBit_xor, Nat.testBit_xor, Nat.testBit_eq_decide_div_mod_eq, Nat.testBit_eq_decide_div_mod_eq, Nat.testBit_eq_decide_div_mod_eq]
  have a := Nat.mod_two_eq_zero_or_one (y / 2^m)
  have b := Nat.mod_two_eq_zero_or_one (u / 2^m)
  have c := Nat.mod_two_eq_zero_or_one (v / 2^m)
  rcases a with a | a <;> rcases b with b | b <;> rcases c with c | c <;> simp [a, b, c]

/-- Bit m of K + U - V modulo P·2Q (P = 2^m), xored with the bits m of U and V, when bit m of K is
    set: it is set exactly when the parts below bit m neither borrow nor carry. -/
theorem bit_carry (P Q K U V : Nat) (hP : 0 < P) (hV : V < P * (2 * Q)) (hk : K / P % 2 = 1) :
    ((((K + U + (P * (2 * Q) - V)) % (P * (2 * Q))) / P % 2 + U / P % 2 + V / P % 2) % 2 = 1) ↔
      (V % P ≤ K % P + U % P ∧ K % P + U % P < V % P + P) := by
  have dK := Nat.div_add_mod K P
  have dU := Nat.div_add_mod U P
  have dV := Nat.div_add_mod V P
  have lK := Nat.mod_lt K hP
  have lU := Nat.mod_lt U hP
  have lV := Nat.mod_lt V hP
  have hvq : V / P < 2 * Q := Nat.div_lt_of_lt_mul hV
  generalize K / P = kq at *
  generalize K % P = kl at *
  generalize U / P = uq at *
  generalize U % P = ul at *
  generalize V / P = vq at *
  generalize V % P = vl at *
  have d1 : P * (kq + uq + 2 * Q - vq - 1 + vq + 1) = P * (kq + uq + 2 * Q - vq - 1) + P * vq + P := by
    rw [Nat.mul_add, Nat.mul_add, Nat.mul_one]
  have d2 : P * (kq + uq + 2 * Q) = P * kq + P * uq + P * (2 * Q) := by
    rw [Nat.mul_add, Nat.mul_add]
  rw [show kq + uq + 2 * Q - vq - 1 + vq + 1 = kq + uq + 2 * Q by omega] at d1
  have key : K + U + (P * (2 * Q) - V) = P * (kq + uq + 2 * Q - vq - 1) + (P + kl + ul - vl) := by omega
  rw [key, Nat.mod_mul_right_div_self, Nat.mul_add_div hP]
  have par : ((kq + uq + 2 * Q - vq - 1 + (P + kl + ul - vl) / P) % (2 * Q)) % 2 =
      (kq + uq + 2 * Q - vq - 1 + (P + kl + ul - vl) / P) % 2 := Nat.mod_mul_right_mod _ 2 Q
  rw [par]
  by_cases c1 : P + kl + ul - vl < P
  · rw [Nat.div_eq_of_lt c1]; omega
  · by_cases c2 : P + kl + ul - vl < 2 * P
    · rw [Nat.div_eq_of_lt_le (k := 1) (by omega) (by omega)]; omega
    · rw [Nat.div_eq_of_lt_le (k := 2) (by omega) (by omega)]; omega

/-- The word whose bits 8j flag an index that does not exceed the previous one. -/
def XW (w : Nat) : Nat := wxor (wxor (wadd KH (wsub (wshr 8 w) w)) (wshr 8 w)) w

theorem pow256 (j : Nat) : (2 : Nat)^(8 * j) = 256^j := by rw [Nat.pow_mul]

theorem flag_iff (w j : Nat) (hw : w < 2^256) (h1 : 1 ≤ j) (h2 : j ≤ 31) :
    ((XW w).testBit (8 * j) = true) ↔
      (w % 256^j ≤ KH % 256^j + w / 256 % 256^j ∧ KH % 256^j + w / 256 % 256^j < w % 256^j + 256^j) := by
  have hP : (0 : Nat) < 256^j := Nat.pow_pos (by decide)
  have hmod : (2 : Nat)^256 = 256^j * (2 * 2^(255 - 8 * j)) := by
    rw [← pow256, ← Nat.pow_succ', ← Nat.pow_add]; congr 1; omega
  have hk : KH / 256^j % 2 = 1 := by have := kh_byte j h1 (by omega); omega
  have key := bit_carry (256^j) (2^(255 - 8 * j)) KH (w / 256) w hP (by rw [← hmod]; exact hw) hk
  rw [← key, ← hmod]
  show ((wadd KH (wsub (wshr 8 w) w)) ^^^ (wshr 8 w) ^^^ w).testBit (8 * j) = true ↔ _
  rw [xbit, pow256]
  have hY : wadd KH (wsub (wshr 8 w) w) = (KH + w / 256 + (2^256 - w)) % 2^256 := by
    show (KH + (w / 2^8 + (2^256 - w % 2^256)) % 2^256) % 2^256 = _
    rw [Nat.mod_eq_of_lt hw, Nat.add_mod_mod, Nat.add_assoc KH (w / 256) (2^256 - w)]
  rw [hY]
  rfl

/-- Byte i of w, from the least significant one. -/
def lb (w i : Nat) : Nat := w / 256^i % 256

/-- lb w j < lb w (j-1) < ... < lb w 0. -/
def Dec (w j : Nat) : Prop := ∀ i, i < j → lb w (i + 1) < lb w i

theorem mod_succ (x j : Nat) : x % 256^(j + 1) = x % 256^j + 256^j * (x / 256^j % 256) := by
  rw [Nat.pow_succ, Nat.mod_mul]

theorem step_abs (P a b x y : Nat) (hab : a < b) (hb : b < P) (hx : x < 256) :
    (¬ (b + P * y ≤ a + P * (x + 1) ∧ a + P * (x + 1) < b + P * y + P * 256) ↔ x < y) ∧
    (x < y → a + P * (x + 1) < b + P * y) := by
  have m1 : x < y → P * (x + 1) ≤ P * y := fun h => Nat.mul_le_mul_left P h
  have m2 : y ≤ x → P * y + P ≤ P * (x + 1) := fun h => by
    have := Nat.mul_le_mul_left P (Nat.succ_le_succ h)
    rw [Nat.mul_succ] at this
    exact this
  have m3 : P * (x + 1) ≤ P * 256 := Nat.mul_le_mul_left P (by omega)
  by_cases h : x < y
  · have := m1 h
    exact ⟨⟨fun _ => h, fun _ hc => by omega⟩, fun _ => by omega⟩
  · have := m2 (by omega)
    exact ⟨⟨fun hc => absurd ⟨by omega, by omega⟩ hc, fun h' => absurd h' h⟩, fun h' => absurd h' h⟩

theorem step (w j : Nat) (hw : w < 2^256) (h1 : 1 ≤ j) (h2 : j + 1 ≤ 31)
    (hinv : KH % 256^j + w / 256 % 256^j < w % 256^j) :
    (((XW w).testBit (8 * (j + 1)) = false) ↔ lb w (j + 1) < lb w j) ∧
    (lb w (j + 1) < lb w j → KH % 256^(j + 1) + w / 256 % 256^(j + 1) < w % 256^(j + 1)) := by
  have hP : (0 : Nat) < 256^j := Nat.pow_pos (by decide)
  have f := flag_iff w (j + 1) hw (by omega) h2
  have e1 := mod_succ w j
  have e2 := mod_succ KH j
  have e3 := mod_succ (w / 256) j
  rw [kh_byte j h1 (by omega)] at e2
  rw [show w / 256 / 256^j = w / 256^(j + 1) by rw [Nat.div_div_eq_div_mul, Nat.pow_succ']] at e3
  have e4 : (256 : Nat)^(j + 1) = 256^j * 256 := by rw [Nat.pow_succ]
  have sa := step_abs (256^j) (KH % 256^j + w / 256 % 256^j) (w % 256^j) (lb w (j + 1)) (lb w j) hinv
    (Nat.mod_lt _ hP) (Nat.mod_lt _ (by decide))
  have ms := Nat.mul_succ (256^j) (lb w (j + 1))
  unfold lb at sa ms ⊢
  rw [e1, e2, e3] at f ⊢
  generalize w / 256^(j + 1) % 256 = x at *
  generalize w / 256^j % 256 = y at *
  generalize (256 : Nat)^(j + 1) = T at *
  generalize (256 : Nat)^j = P at *
  generalize KH % P = kl at *
  generalize w / 256 % P = ul at *
  generalize w % P = b at *
  generalize P * x = px at *
  generalize P * y = py at *
  generalize P * (x + 1) = px1 at *
  constructor
  · rw [← Bool.not_eq_true, f, ← sa.1]
    constructor
    · intro h hc; exact h ⟨by omega, by omega⟩
    · intro h hc; exact h ⟨by omega, by omega⟩
  · intro hxy
    have := sa.2 hxy
    omega

theorem flags_dec (w : Nat) (hw : w < 2^256) : ∀ j, j ≤ 31 →
    ((∀ i, 1 ≤ i → i ≤ j → (XW w).testBit (8 * i) = false) ↔ Dec w j) ∧
    (1 ≤ j → Dec w j → KH % 256^j + w / 256 % 256^j < w % 256^j) := by
  intro j
  induction j with
  | zero =>
    intro _
    exact ⟨⟨fun _ i hi => absurd hi (by omega), fun _ i h1 h2 => absurd h1 (by omega)⟩, fun h => absurd h (by omega)⟩
  | succ j ih =>
    intro hj
    obtain ⟨ih1, ih2⟩ := ih (by omega)
    by_cases hj0 : j = 0
    · subst hj0
      have f := flag_iff w 1 hw (by omega) (by omega)
      rw [Nat.pow_one, kh_low] at f
      have d1 : Dec w 1 ↔ w / 256 % 256 < w % 256 := by
        constructor
        · intro h; have := h 0 (by omega); simpa [lb] using this
        · intro h i hi
          have : i = 0 := by omega
          subst this; simpa [lb] using h
      have nf : ((XW w).testBit (8 * 1) = false) ↔ w / 256 % 256 < w % 256 := by
        rw [← Bool.not_eq_true, f]
        constructor
        · intro h; exact Nat.lt_of_not_le (fun hc => h ⟨by omega, by omega⟩)
        · intro h hc; omega
      refine ⟨⟨fun h => d1.mpr (nf.mp (h 1 (by omega) (by omega))), fun h i hi1 hi2 => ?_⟩, fun _ h => ?_⟩
      · have : i = 1 := by omega
        subst this; exact nf.mpr (d1.mp h)
      · rw [Nat.zero_add, Nat.pow_one, kh_low]; have := d1.mp h; omega
    · have dsucc : Dec w (j + 1) ↔ Dec w j ∧ lb w (j + 1) < lb w j := by
        constructor
        · intro h; exact ⟨fun i hi => h i (by omega), h j (by omega)⟩
        · intro ⟨h1, h2⟩ i hi
          by_cases e : i = j
          · subst e; exact h2
          · exact h1 i (by omega)
      refine ⟨⟨fun h => ?_, fun h i hi1 hi2 => ?_⟩, fun _ h => ?_⟩
      · have dj := ih1.mp (fun i hi1 hi2 => h i hi1 (by omega))
        have st := step w j hw (by omega) hj (ih2 (by omega) dj)
        exact dsucc.mpr ⟨dj, st.1.mp (h (j + 1) (by omega) (by omega))⟩
      · obtain ⟨dj, hl⟩ := dsucc.mp h
        by_cases e : i = j + 1
        · subst e
          exact (step w j hw (by omega) hj (ih2 (by omega) dj)).1.mpr hl
        · exact ih1.mpr dj i hi1 (by omega)
      · obtain ⟨dj, hl⟩ := dsucc.mp h
        exact (step w j hw (by omega) hj (ih2 (by omega) dj)).2 hl

theorem mod_pow_zero (x r : Nat) : x % 2^r = 0 ↔ ∀ t, t < r → x.testBit t = false := by
  constructor
  · intro h t ht
    have := Nat.testBit_mod_two_pow x r t
    rw [h, Nat.zero_testBit] at this
    simpa [ht] using this.symm
  · intro h
    apply Nat.eq_of_testBit_eq
    intro t
    rw [Nat.testBit_mod_two_pow, Nat.zero_testBit]
    by_cases ht : t < r
    · simp [ht, h t ht]
    · simp [ht]

/-- The value tested by the decoder for a word w and the shift 8n. -/
def G (w s : Nat) : Nat := wshl (wsub 256 s) (wand KH (XW w))

/-- The test passes exactly when the last n bytes of w increase strictly. -/
theorem g_zero (w n : Nat) (hw : w < 2^256) (hn : n ≤ 32) : G w (8 * n) = 0 ↔ Dec w (n - 1) := by
  by_cases h0 : n = 0
  · subst h0
    exact ⟨fun _ i hi => absurd hi (by omega), fun _ => rfl⟩
  · have hs : wsub 256 (8 * n) = 256 - 8 * n := by
      show (256 + (2^256 - (8 * n) % 2^256)) % 2^256 = _
      omega
    have e : (2 : Nat)^256 = 2^(8 * n) * 2^(256 - 8 * n) := by
      rw [← Nat.pow_add]; congr 1; omega
    have hpos : (0 : Nat) < 2^(256 - 8 * n) := Nat.pow_pos (by decide)
    have g : G w (8 * n) = (wand KH (XW w) % 2^(8 * n)) * 2^(256 - 8 * n) := by
      unfold G
      rw [hs]
      show (if 256 - 8 * n < 256 then (wand KH (XW w) * 2^(256 - 8 * n)) % 2^256 else 0) = _
      rw [if_pos (by omega), e, Nat.mul_mod_mul_right]
    have z : G w (8 * n) = 0 ↔ wand KH (XW w) % 2^(8 * n) = 0 := by
      rw [g]
      constructor
      · intro h
        rcases Nat.mul_eq_zero.mp h with h | h
        · exact h
        · omega
      · intro h; rw [h, Nat.zero_mul]
    rw [z, mod_pow_zero, ← (flags_dec w hw (n - 1) (by omega)).1]
    constructor
    · intro h i hi1 hi2
      have := h (8 * i) (by omega)
      rw [show wand KH (XW w) = KH &&& XW w from rfl, Nat.testBit_and, kh_bit _ (by omega)] at this
      have d : decide (8 * i % 8 = 0 ∧ 8 ≤ 8 * i) = true := decide_eq_true ⟨by omega, by omega⟩
      rw [d, Bool.true_and] at this
      exact this
    · intro h t ht
      rw [show wand KH (XW w) = KH &&& XW w from rfl, Nat.testBit_and, kh_bit t (by omega)]
      by_cases c : t % 8 = 0 ∧ 8 ≤ t
      · have := h (t / 8) (by omega) (by omega)
        rw [show 8 * (t / 8) = t by omega] at this
        rw [this, Bool.and_false]
      · rw [decide_eq_false c, Bool.false_and]

end MLDSA.KS.Hint
