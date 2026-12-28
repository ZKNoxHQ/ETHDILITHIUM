/- SPDX-License-Identifier: MIT
   L12h: arithmetic on big-endian words for the matrix kernel's input.

   * `dme_eq`: the mask DME of the matrix kernel keeps bits 0..31 and 64..95 of a word.
   * `w32_split`: a 32-byte word read at a is its high 20 bytes, then three 4-byte fields at a+20, a+24, a+28.
   * `wand_dme_word`: DME of a word = the field at a+28 + the field at a+20 · 2^64.
   * `word_mod192`: a word mod 2^192 is its low 24 bytes.
   * `field_word`: field c (32 bits, c < 8) of a 32-byte word is the 4-byte field at a + 28 - 4c.
   * `cdword_cdOfL`: a calldata word of `cdOfL L` reads the bytes of L (mod 256). -/
import L12g.Front

set_option autoImplicit false

namespace L12h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q L12b

theorem dme_eq (x : Nat) : wand DME x = x % 2^32 + (x / 2^64 % 2^32) * 2^64 := by
  unfold wand
  rw [Nat.and_comm]
  apply Nat.eq_of_testBit_eq
  intro i
  have hD : DME = 2^64 * (2^32 - 1) + (2^32 - 1) := by decide
  have hlt : x % 2^32 < 2^64 := Nat.lt_of_lt_of_le (Nat.mod_lt _ (by decide)) (by decide)
  rw [Nat.testBit_and, hD, Nat.testBit_two_pow_mul_add _ (by decide), Nat.add_comm, Nat.mul_comm,
    Nat.testBit_two_pow_mul_add _ hlt]
  by_cases h : i < 64
  · simp only [h, if_true, Nat.testBit_two_pow_sub_one, Nat.testBit_mod_two_pow]
    cases x.testBit i <;> simp
  · simp only [h, if_false, Nat.testBit_two_pow_sub_one, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow,
      Nat.sub_add_cancel (Nat.le_of_not_lt h)]
    cases x.testBit i <;> simp

theorem p256 (k : Nat) : (256 : Nat) ^ k = 2 ^ (8 * k) := by
  rw [Nat.pow_mul]

theorem w32_split (g : Nat → Nat) (a : Nat) :
    wordN 32 g a = wordN 20 g a * 2^96 + (wordN 4 g (a + 20) * 2^64 + wordN 4 g (a + 24) * 2^32 + wordN 4 g (a + 28)) := by
  have e1 := wordN_add 20 12 g a
  have e2 := wordN_add 4 8 g (a + 20)
  have e3 := wordN_add 4 4 g (a + 20 + 4)
  rw [show a + 20 + 4 = a + 24 by omega, show a + 24 + 4 = a + 28 by omega] at e3
  rw [show (20 + 12 : Nat) = 32 by rfl] at e1
  rw [show (4 + 8 : Nat) = 12 by rfl] at e2
  rw [show (4 + 4 : Nat) = 8 by rfl] at e3
  rw [e1, e2, e3, p256, p256, p256]
  simp only [show 8 * 12 = 96 by rfl, show 8 * 8 = 64 by rfl, show 8 * 4 = 32 by rfl]
  omega

theorem wordN_lt' (k : Nat) (g : Nat → Nat) (a : Nat) (h : ∀ i, i < k → g (a + i) < 256) : wordN k g a < 2 ^ (8 * k) := by
  rw [← p256]; exact wordN_lt k g a h

theorem wand_dme_word (g : Nat → Nat) (a : Nat) (h : ∀ i, i < 32 → g (a + i) < 256) :
    wand DME (wordN 32 g a) = wordN 4 g (a + 28) + wordN 4 g (a + 20) * 2^64 := by
  have h20 := wordN_lt' 4 g (a + 20) (fun i hi => by have := h (20 + i) (by omega); rwa [← Nat.add_assoc] at this)
  have h24 := wordN_lt' 4 g (a + 24) (fun i hi => by have := h (24 + i) (by omega); rwa [← Nat.add_assoc] at this)
  have h28 := wordN_lt' 4 g (a + 28) (fun i hi => by have := h (28 + i) (by omega); rwa [← Nat.add_assoc] at this)
  simp only [show 8 * 4 = 32 by rfl] at h20 h24 h28
  rw [dme_eq, w32_split]
  generalize wordN 20 g a = A at *
  generalize wordN 4 g (a + 20) = B at *
  generalize wordN 4 g (a + 24) = C at *
  generalize wordN 4 g (a + 28) = D at *
  omega

theorem word_mod192 (g : Nat → Nat) (a : Nat) (h : ∀ i, i < 32 → g (a + i) < 256) :
    wordN 32 g a % 2^192 = wordN 24 g (a + 8) := by
  have e := wordN_add 8 24 g a
  have hl := wordN_lt' 24 g (a + 8) (fun i hi => by have := h (8 + i) (by omega); rwa [← Nat.add_assoc] at this)
  rw [show (8 + 24 : Nat) = 32 by rfl, p256] at e
  simp only [show 8 * 24 = 192 by rfl] at e hl
  rw [e, Nat.mul_add_mod_self_right, Nat.mod_eq_of_lt hl]

/-- Three fields: the middle 4 bytes of a word split as a | 4 | b bytes. -/
theorem wordN_mid (g : Nat → Nat) (o a b : Nat) :
    wordN (a + 4 + b) g o = (wordN a g o * 2^32 + wordN 4 g (o + a)) * 2^(8 * b) + wordN b g (o + a + 4) := by
  rw [wordN_add (a + 4) b, wordN_add a 4, p256, p256]
  rfl

theorem field_mid (g : Nat → Nat) (o a b : Nat) (h : ∀ i, i < a + 4 + b → g (o + i) < 256) :
    (wordN (a + 4 + b) g o / 2^(8 * b)) % 2^32 = wordN 4 g (o + a) := by
  have hq := wordN_lt' 4 g (o + a) (fun i hi => by have := h (a + i) (by omega); rwa [← Nat.add_assoc] at this)
  have hr := wordN_lt' b g (o + a + 4) (fun i hi => by
    have := h (a + 4 + i) (by omega); rwa [show o + (a + 4 + i) = o + a + 4 + i by omega] at this)
  simp only [show 8 * 4 = 32 by rfl] at hq
  rw [wordN_mid, Nat.mul_comm _ (2 ^ (8 * b)), Nat.mul_add_div (Nat.two_pow_pos _), Nat.div_eq_of_lt hr,
    Nat.add_zero, Nat.mul_comm, Nat.mul_add_mod, Nat.mod_eq_of_lt hq]

/-- Field c (c < 8, 32 bits, `fieldE 32`) of a 32-byte big-endian word: the 4 bytes at a + 28 - 4c. -/
theorem field_word (g : Nat → Nat) (o c : Nat) (hc : c < 8) (h : ∀ i, i < 32 → g (o + i) < 256) :
    fieldE 32 (wordN 32 g o) c = wordN 4 g (o + (28 - 4 * c)) := by
  unfold fieldE
  rw [Nat.shiftRight_eq_div_pow, Nat.and_two_pow_sub_one_eq_mod]
  have e : (32 : Nat) = (28 - 4 * c) + 4 + 4 * c := by omega
  have := field_mid g o (28 - 4 * c) (4 * c) (fun i hi => h i (by omega))
  rw [← e, show 8 * (4 * c) = 32 * c by omega] at this
  exact this

theorem cdword_cdOfL (L : List Nat) (a : Nat) : cdword (cdOfL L) a = wordN 32 (fun x => L.getD x 0 % 256) a := by
  show wordN 32 (fun x => (cdOfL L x).toNat) a = _
  apply wordN_congr
  intro i _
  show (UInt8.ofNat (L.getD (a + i) 0)).toNat = _
  simp [UInt8.toNat_ofNat']

theorem wordN_congr' (k : Nat) (f g : Nat → Nat) (a b : Nat) (h : ∀ t, t < k → f (a + t) = g (b + t)) :
    wordN k f a = wordN k g b := by
  induction k with
  | zero => rfl
  | succ k ih => rw [wordN_succ, wordN_succ, ih (fun t ht => h t (by omega)), h k (by omega)]

end L12h
