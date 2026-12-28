/- SPDX-License-Identifier: MIT -/
import MLDSA.Fips204

/-!
Bit strings of FIPS 204 against the integer codecs of `Codec.lean`.
A bit string is read as the integer whose binary digits it lists, least
significant first. The conversions of Section 7.1 then become divisions
and remainders, which is how the Noble model reads its fields.
-/
namespace MLDSA.FIPS204

/-- The integer with these binary digits, least significant first. -/
def bitsNat : List Bool → Nat
  | [] => 0
  | b :: bs => b.toNat + 2 * bitsNat bs

theorem bitsNat_lt (a : List Bool) : bitsNat a < 2 ^ a.length := by
  induction a with
  | nil => simp [bitsNat]
  | cons b bs ih =>
    have hb : b.toNat ≤ 1 := by cases b <;> simp
    rw [bitsNat, List.length_cons, Nat.pow_succ]
    omega

theorem bitsNat_append (a b : List Bool) :
    bitsNat (a ++ b) = bitsNat a + 2 ^ a.length * bitsNat b := by
  induction a with
  | nil => simp [bitsNat]
  | cons x xs ih =>
    rw [List.cons_append, bitsNat, ih, bitsNat, List.length_cons, Nat.pow_succ,
      Nat.mul_add, Nat.add_assoc, Nat.mul_comm (2 ^ xs.length) 2, Nat.mul_assoc]

theorem bitsNat_take (y : List Bool) (n : Nat) : bitsNat (y.take n) = bitsNat y % 2 ^ n := by
  induction n generalizing y with
  | zero => simp [bitsNat, Nat.mod_one]
  | succ n ih =>
    cases y with
    | nil => simp [bitsNat]
    | cons b bs =>
      have hb : b.toNat ≤ 1 := by cases b <;> simp
      rw [List.take_succ_cons, bitsNat, ih, bitsNat, Nat.pow_succ, Nat.mul_comm (2 ^ n) 2,
        Nat.mod_mul (a := 2) (b := 2 ^ n)]
      have h1 : (b.toNat + 2 * bitsNat bs) % 2 = b.toNat := by omega
      have h2 : (b.toNat + 2 * bitsNat bs) / 2 = bitsNat bs := by omega
      rw [h1, h2]

theorem bitsNat_drop (y : List Bool) (n : Nat) : bitsNat (y.drop n) = bitsNat y / 2 ^ n := by
  induction n generalizing y with
  | zero => simp
  | succ n ih =>
    cases y with
    | nil => simp [bitsNat]
    | cons b bs =>
      have hb : b.toNat ≤ 1 := by cases b <;> simp
      rw [List.drop_succ_cons, ih, bitsNat, Nat.pow_succ, Nat.mul_comm (2 ^ n) 2,
        ← Nat.div_div_eq_div_mul]
      congr 1
      omega

theorem BitsToInteger_eq (y : List Bool) (α : Nat) :
    BitsToInteger y α = bitsNat (y.take α) := by
  unfold BitsToInteger
  generalize y.take α = l
  induction l with
  | nil => rfl
  | cons b bs ih => rw [List.foldr_cons, ih, bitsNat, Nat.add_comm]

theorem IntegerToBits_length (x α : Nat) : (IntegerToBits x α).length = α := by
  induction α generalizing x with
  | zero => rfl
  | succ α ih => simp [IntegerToBits, ih]

theorem bitsNat_IntegerToBits (x α : Nat) : bitsNat (IntegerToBits x α) = x % 2 ^ α := by
  induction α generalizing x with
  | zero => simp [IntegerToBits, bitsNat, Nat.mod_one]
  | succ α ih =>
    rw [IntegerToBits, bitsNat, ih, Nat.pow_succ, Nat.mul_comm (2 ^ α) 2,
      Nat.mod_mul (a := 2) (b := 2 ^ α)]
    have h : (decide (x % 2 = 1)).toNat = x % 2 := by
      have hx : x % 2 = 0 ∨ x % 2 = 1 := by omega
      rcases hx with hx | hx <;> simp [hx]
    rw [h]

theorem BytesToBits_length (z : Bytes) : (BytesToBits z).length = 8 * z.length := by
  induction z with
  | nil => rfl
  | cons b bs ih =>
    simp only [BytesToBits, List.flatMap_cons, List.length_append, IntegerToBits_length,
      List.length_cons] at *
    omega

theorem bitsNat_BytesToBits (z : Bytes) : bitsNat (BytesToBits z) = little z := by
  induction z with
  | nil => rfl
  | cons b bs ih =>
    have hb := b.toNat_lt
    simp only [BytesToBits, List.flatMap_cons] at *
    rw [bitsNat_append, bitsNat_IntegerToBits, IntegerToBits_length, ih, little]
    omega

/-- Field i of width c in a bit string is a quotient and a remainder. -/
theorem field_bits (z : List Bool) (i c : Nat) :
    BitsToInteger (z.drop (i * c)) c = fieldN c (bitsNat z) i := by
  rw [BitsToInteger_eq, bitsNat_take, bitsNat_drop, fieldN, Nat.mul_comm]

theorem little_take (bs : Bytes) (n : Nat) : little (bs.take n) = little bs % 256 ^ n := by
  induction n generalizing bs with
  | zero => simp [little, Nat.mod_one]
  | succ n ih =>
    cases bs with
    | nil => simp [little]
    | cons b rest =>
      have hb := b.toNat_lt
      rw [List.take_succ_cons, little, ih, little, Nat.pow_succ, Nat.mul_comm (256 ^ n) 256,
        Nat.mod_mul (a := 256) (b := 256 ^ n)]
      have h1 : (256 * little rest + b.toNat) % 256 = b.toNat := by omega
      have h2 : (256 * little rest + b.toNat) / 256 = little rest := by omega
      rw [h1, h2, Nat.add_comm]

theorem little_drop (bs : Bytes) (n : Nat) : little (bs.drop n) = little bs / 256 ^ n := by
  induction n generalizing bs with
  | zero => simp
  | succ n ih =>
    cases bs with
    | nil => simp [little]
    | cons b rest =>
      have hb := b.toNat_lt
      rw [List.drop_succ_cons, ih, little, Nat.pow_succ, Nat.mul_comm (256 ^ n) 256,
        ← Nat.div_div_eq_div_mul]
      congr 1
      omega

/-- A field that lies below bit N is not changed by a reduction modulo 2^N. -/
theorem mod_div_mod (x a b n : Nat) (h : a + b ≤ n) :
    (x % 2 ^ n) / 2 ^ a % 2 ^ b = x / 2 ^ a % 2 ^ b := by
  have hn : n = a + (n - a) := by omega
  rw [hn, Nat.pow_add, Nat.mod_mul_right_div_self,
    Nat.mod_mod_of_dvd _ (Nat.pow_dvd_pow 2 (by omega : b ≤ n - a))]

/-- Field k of chunk j, for chunks of 256 fields of w bits (32·w bytes). -/
theorem field_chunk (bs : Bytes) (w j k : Nat) (hk : k < 256) :
    fieldN w (little ((bs.drop (j * (32 * w))).take (32 * w))) k =
      fieldN w (little bs) (256 * j + k) := by
  have e1 : (256 : Nat) ^ (32 * w) = 2 ^ (256 * w) := by
    rw [show (256 : Nat) = 2 ^ 8 from rfl, ← Nat.pow_mul]
    congr 1
    omega
  have e2 : (256 : Nat) ^ (j * (32 * w)) = 2 ^ (w * (256 * j)) := by
    rw [show (256 : Nat) = 2 ^ 8 from rfl, ← Nat.pow_mul]
    congr 1
    show 8 * (j * (32 * w)) = w * (256 * j)
    rw [show (256 : Nat) = 8 * 32 from rfl]
    ac_rfl
  have hfit : w * k + w ≤ 256 * w := by
    have := Nat.mul_le_mul_left w (by omega : k + 1 ≤ 256)
    rw [Nat.mul_add, Nat.mul_one, Nat.mul_comm w 256] at this
    exact this
  rw [fieldN, fieldN, little_take, little_drop, e1, e2, mod_div_mod _ _ _ _ hfit,
    Nat.div_div_eq_div_mul, ← Nat.pow_add, ← Nat.mul_add]

theorem ofNat_mod (x : Nat) : UInt8.ofNat (x % 256) = UInt8.ofNat x := by
  apply UInt8.toNat_inj.mp
  rw [UInt8.toNat_ofNat', UInt8.toNat_ofNat']
  omega

theorem IntegerToBytes_one (x : Nat) : IntegerToBytes x 1 = [UInt8.ofNat x] := by
  simp [IntegerToBytes, ofNat_mod]

/-- The packed fields of `Codec.lean` are the concatenated bit strings. -/
theorem bitsNat_fields (xs : List Nat) (c : Nat) :
    bitsNat (xs.flatMap fun x => IntegerToBits x c) = packN c xs := by
  induction xs with
  | nil => rfl
  | cons x xs ih =>
    rw [List.flatMap_cons, bitsNat_append, bitsNat_IntegerToBits, IntegerToBits_length, ih]
    rfl

theorem fields_length (xs : List Nat) (c : Nat) :
    (xs.flatMap fun x => IntegerToBits x c).length = xs.length * c := by
  induction xs with
  | nil => simp
  | cons x xs ih =>
    rw [List.flatMap_cons, List.length_append, IntegerToBits_length, ih, List.length_cons,
      Nat.succ_mul, Nat.add_comm]

/-- BitsToBytes on a whole number of bytes writes the integer little endian. -/
theorem BitsToBytes_eq (y : List Bool) (n : Nat) (hy : y.length = 8 * n) :
    BitsToBytes y = emitLE n (bitsNat y) := by
  unfold BitsToBytes emitLE
  rw [hy, show (8 * n + 7) / 8 = n by omega]
  apply List.map_congr_left
  intro i _
  rw [BitsToInteger_eq, bitsNat_take, bitsNat_drop, Nat.shiftRight_eq_div_pow,
    show (2 : Nat) ^ 8 = 256 from rfl, ofNat_mod]

end MLDSA.FIPS204
