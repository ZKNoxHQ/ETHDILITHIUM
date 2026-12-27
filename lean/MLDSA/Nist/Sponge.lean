/- SPDX-License-Identifier: MIT -/
import MLDSA.Nist.Keccak

/-!
# SHAKE128 and SHAKE256 of FIPS 202 and the sponge of `Shake.lean`

`Shake.lean` absorbs and squeezes bytes on 25 words of 64 bits. FIPS 202
works on strings of bits. A string is followed here through the number of
which it is the binary expansion, least significant bit first (`bitsNat`):
the XOR of two strings is the XOR of the numbers, a truncation is a residue
modulo a power of two, and the state of 25 lanes `a` is the number `val a`.

The results are `shake128_eq` and `shake256_eq`: the two functions of the
model are G and H of FIPS 204, that is SHAKE128 and SHAKE256 of FIPS 202
between BytesToBits and BitsToBytes.
-/

namespace MLDSA.FIPS202

open MLDSA.FIPS204 (bitsNat bitsNat_lt bitsNat_append bitsNat_take bitsNat_drop bit_getD
  IntegerToBits BytesToBits BitsToBytes IntegerToBits_length bitsNat_IntegerToBits
  BytesToBits_length bitsNat_BytesToBits)

/-! ### Strings as numbers -/

theorem bitsNat_testBit (l : List Bool) (k : Nat) : (bitsNat l).testBit k = l.getD k false := by
  rw [Nat.testBit_eq_decide_div_mod_eq, bit_getD]

theorem getD_beyond {α : Type} (l : List α) (k : Nat) (d : α) (h : l.length ≤ k) :
    l.getD k d = d := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none h]
  rfl

/-- Two strings of the same length with the same number are equal. -/
theorem bitsNat_inj : ∀ (l l' : List Bool), l.length = l'.length → bitsNat l = bitsNat l' → l = l'
  | [], [], _, _ => rfl
  | [], _ :: _, h, _ => by simp at h
  | _ :: _, [], h, _ => by simp at h
  | b :: l, b' :: l', h, hv => by
    simp only [bitsNat] at hv
    simp only [List.length_cons, Nat.add_right_cancel_iff] at h
    have hb : b = b' := by cases b <;> cases b' <;> simp at hv ⊢ <;> omega
    subst hb
    rw [bitsNat_inj l l' h (by omega)]

theorem IntegerToBits_bitsNat : ∀ (l : List Bool), IntegerToBits (bitsNat l) l.length = l
  | [] => rfl
  | b :: l => by
    have h1 : (b.toNat + 2 * bitsNat l) % 2 = b.toNat := by cases b <;> simp <;> omega
    have h2 : (b.toNat + 2 * bitsNat l) / 2 = bitsNat l := by cases b <;> simp <;> omega
    simp only [bitsNat, List.length_cons, IntegerToBits, h1, h2, IntegerToBits_bitsNat l]
    cases b <;> rfl

theorem bitsNat_replicate (n : Nat) : bitsNat (List.replicate n false) = 0 := by
  induction n with
  | zero => rfl
  | succ n ih => simp [List.replicate_succ, bitsNat, ih]

/-- The number of the bitwise XOR of two strings of the same length. -/
theorem bitsNat_xor : ∀ (l l' : List Bool), l.length = l'.length →
    bitsNat (List.zipWith xor l l') = bitsNat l ^^^ bitsNat l'
  | [], [], _ => rfl
  | [], _ :: _, h => by simp at h
  | _ :: _, [], h => by simp at h
  | b :: l, b' :: l', h => by
    simp only [List.length_cons, Nat.add_right_cancel_iff] at h
    simp only [List.zipWith_cons_cons, bitsNat, bitsNat_xor l l' h]
    apply Nat.eq_of_testBit_eq
    intro i
    rw [Nat.testBit_xor]
    have key (c : Bool) (x : Nat) : (c.toNat + 2 * x).testBit i =
        if i = 0 then c else x.testBit (i - 1) := by
      have := Nat.testBit_two_pow_mul_add (i := 1) x (b := c.toNat) (by cases c <;> decide) i
      rw [Nat.pow_one, Nat.add_comm] at this
      rw [this]
      by_cases hi : i = 0
      · subst hi
        cases c <;> rfl
      · rw [if_neg hi, if_neg (by omega)]
    rw [key, key, key]
    by_cases hi : i = 0
    · simp [hi]
    · simp [hi, Nat.testBit_xor]

/-! ### The 25 lanes as a number -/

/-- The number of the string of 25 lanes. -/
def val (a : Array UInt64) : Nat := bitsNat (str a)

theorem val_lt (a : Array UInt64) : val a < 2 ^ 1600 := by
  have := bitsNat_lt (str a)
  rwa [str_length] at this

theorem str_getD (a : Array UInt64) (k : Nat) (hk : k < 1600) :
    (str a).getD k false = (a.getD (k / 64) 0).toNat.testBit (k % 64) := by
  have h := bit_bitsOf a (k / 64 % 5) (k / 320) (k % 64) (Nat.mod_lt _ (by decide)) (by omega)
    (Nat.mod_lt _ (by decide))
  unfold bit at h
  rw [show w * (5 * (k / 320) + k / 64 % 5) + k % 64 = k by simp only [w]; omega,
    show k / 64 % 5 + 5 * (k / 320) = k / 64 by omega] at h
  rw [← h]
  unfold str
  rw [List.getD_eq_getElem?_getD, Array.getElem?_toList, Array.getD_eq_getD_getElem?]

theorem val_testBit (a : Array UInt64) (k : Nat) :
    (val a).testBit k = (decide (k < 1600) && (a.getD (k / 64) 0).toNat.testBit (k % 64)) := by
  unfold val
  rw [bitsNat_testBit]
  by_cases hk : k < 1600
  · rw [str_getD a k hk]
    simp [hk]
  · rw [getD_beyond _ _ _ (by rw [str_length]; omega)]
    simp [hk]

theorem str_val (a : Array UInt64) : IntegerToBits (val a) 1600 = str a := by
  have := IntegerToBits_bitsNat (str a)
  rwa [str_length] at this

/-- KECCAK-p[1600, 24] on numbers. Irreducible: no proof below computes it. -/
@[irreducible] def keccakN (v : Nat) : Nat := bitsNat (KeccakP 24 (IntegerToBits v 1600))

theorem keccakN_def (v : Nat) : keccakN v = bitsNat (KeccakP 24 (IntegerToBits v 1600)) := by
  unfold keccakN
  rfl

theorem val_permute (a : Array UInt64) : val (Shake.permute a) = keccakN (val a) := by
  rw [keccakN_def, str_val, permute_eq]
  rfl

/-! ### Bytes in and out of the 25 lanes -/

theorem byte_high (b : UInt8) (j : Nat) (hj : 8 ≤ j) : b.toNat.testBit j = false := by
  apply Nat.testBit_lt_two_pow
  calc b.toNat < 2 ^ 8 := b.toNat_lt
    _ ≤ 2 ^ j := Nat.pow_le_pow_right (by decide) hj

theorem getD_setIfInBounds (a : Array UInt64) (i j : Nat) (v : UInt64) (hi : i < a.size) :
    (a.setIfInBounds i v).getD j 0 = if i = j then v else a.getD j 0 := by
  rw [Array.getD_eq_getD_getElem?, Array.getElem?_setIfInBounds, Array.getD_eq_getD_getElem?]
  by_cases h : i = j
  · rw [if_pos h, if_pos hi, if_pos h]
    rfl
  · rw [if_neg h, if_neg h]

theorem shift_toNat (s : Nat) (hs : s < 64) : (s.toUInt64).toNat % 64 = s := by
  show (UInt64.ofNat s).toNat % 64 = s
  rw [UInt64.toNat_ofNat']
  omega

/-- XOR of a byte into the state at byte position i. -/
theorem val_inject (a : Array UInt64) (i : Nat) (b : UInt8) (ha : a.size = 25) (hi : i < 200) :
    val (Shake.inject a i b) = val a ^^^ (b.toNat <<< (8 * i)) := by
  apply Nat.eq_of_testBit_eq
  intro k
  rw [Nat.testBit_xor, val_testBit, val_testBit, Nat.testBit_shiftLeft]
  unfold Shake.inject
  rw [getD_setIfInBounds a _ _ _ (by omega)]
  by_cases hk : k < 1600
  · by_cases hw : i / 8 = k / 64
    · rw [if_pos hw, tb_xor, UInt64.toNat_shiftLeft, shift_toNat _ (by omega),
        UInt8.toNat_toUInt64, Nat.testBit_mod_two_pow, Nat.testBit_shiftLeft, hw]
      by_cases hs : 8 * (i % 8) ≤ k % 64
      · have e : k % 64 - 8 * (i % 8) = k - 8 * i := by omega
        have h1 : 8 * i ≤ k := by omega
        simp [hk, hs, h1, e, Nat.mod_lt k (show 0 < 64 by decide)]
      · have h1 : ¬8 * i ≤ k := by omega
        simp [hk, hs, h1]
    · rw [if_neg hw]
      by_cases h1 : 8 * i ≤ k
      · have h2 : b.toNat.testBit (k - 8 * i) = false := byte_high b _ (by omega)
        simp [hk, h2]
      · simp [hk, h1]
  · have h2 : b.toNat.testBit (k - 8 * i) = false := byte_high b _ (by omega)
    simp [hk, h2]

theorem size_inject (a : Array UInt64) (i : Nat) (b : UInt8) : (Shake.inject a i b).size = a.size := by
  unfold Shake.inject
  rw [Array.size_setIfInBounds]

theorem size_round (a : Array UInt64) (c : UInt64) : (Shake.round a c).size = 25 := by
  unfold Shake.round
  rw [Array.size_ofFn]

theorem size_permute (a : Array UInt64) : (Shake.permute a).size = 25 := by
  unfold Shake.permute
  rw [← Array.foldl_toList]
  have keep : ∀ (l : List UInt64) (b : Array UInt64), b.size = 25 → (l.foldl Shake.round b).size = 25 := by
    intro l
    induction l with
    | nil => intro b h; exact h
    | cons c l ih => intro b _; rw [List.foldl_cons]; exact ih _ (size_round b c)
  cases h : Shake.rc.toList with
  | nil => exact absurd h (by decide)
  | cons c l => rw [List.foldl_cons]; exact keep l _ (size_round a c)

/-- The byte read by the squeezing phase at byte position o. -/
def byteOf (a : Array UInt64) (o : Nat) : UInt8 :=
  (a.getD (o / 8) 0 >>> (8 * (o % 8)).toUInt64).toUInt8

theorem byteOf_val (a : Array UInt64) (o : Nat) (ho : o < 200) :
    byteOf a o = UInt8.ofNat (val a >>> (8 * o)) := by
  apply UInt8.toNat_inj.mp
  unfold byteOf
  rw [UInt64.toNat_toUInt8, UInt64.toNat_shiftRight, shift_toNat _ (by omega), UInt8.toNat_ofNat']
  apply Nat.eq_of_testBit_eq
  intro t
  rw [Nat.testBit_mod_two_pow, Nat.testBit_mod_two_pow, Nat.testBit_shiftRight,
    Nat.testBit_shiftRight, val_testBit]
  by_cases ht : t < 8
  · have e1 : (8 * o + t) / 64 = o / 8 := by omega
    have e2 : (8 * o + t) % 64 = 8 * (o % 8) + t := by omega
    have e3 : 8 * o + t < 1600 := by omega
    simp [ht, e1, e2, e3]
  · simp [ht]

/-! ### Absorbing: the loop of the model on numbers -/

/-- `Shake.absorb` on the number of the state. -/
def absorbN (f : Nat → Nat) (rate : Nat) : List UInt8 → Nat → Nat → Nat × Nat
  | [], v, pos => (v, pos)
  | b :: bytes, v, pos =>
    if pos + 1 == rate then absorbN f rate bytes (f (v ^^^ (b.toNat <<< (8 * pos)))) 0
    else absorbN f rate bytes (v ^^^ (b.toNat <<< (8 * pos))) (pos + 1)

theorem absorb_val (rate : Nat) (hr : rate ≤ 200) :
    ∀ (bytes : List UInt8) (a : Array UInt64) (pos : Nat), a.size = 25 → pos < rate →
      (Shake.absorb rate bytes a pos).1.size = 25 ∧ (Shake.absorb rate bytes a pos).2 < rate ∧
        absorbN keccakN rate bytes (val a) pos =
          (val (Shake.absorb rate bytes a pos).1, (Shake.absorb rate bytes a pos).2)
  | [], a, pos, ha, hp => ⟨ha, hp, rfl⟩
  | b :: bytes, a, pos, ha, hp => by
    rw [Shake.absorb, absorbN]
    by_cases h : (pos + 1 == rate) = true
    · rw [if_pos h, if_pos h]
      have ih := absorb_val rate hr bytes (Shake.permute (Shake.inject a pos b)) 0
        (size_permute _) (by omega)
      rw [val_permute, val_inject a pos b ha (by omega)] at ih
      exact ih
    · rw [if_neg h, if_neg h]
      have hne : pos + 1 ≠ rate := fun e => h (beq_iff_eq.mpr e)
      have ih := absorb_val rate hr bytes (Shake.inject a pos b) (pos + 1)
        (by rw [size_inject]; exact ha) (by omega)
      rw [val_inject a pos b ha (by omega)] at ih
      exact ih

/-- A number below 2^k and a number shifted by k have no bit in common. -/
theorem xor_low (a c k : Nat) (ha : a < 2 ^ k) : a ^^^ (c <<< k) = 2 ^ k * c + a := by
  apply Nat.eq_of_testBit_eq
  intro j
  rw [Nat.testBit_xor, Nat.testBit_shiftLeft, Nat.testBit_two_pow_mul_add c ha j]
  by_cases hj : j < k
  · simp [hj, show ¬k ≤ j by omega]
  · have hz : a.testBit j = false :=
      Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le ha (Nat.pow_le_pow_right (by decide) (by omega)))
    simp [hj, hz, show k ≤ j by omega]

theorem shift_cons (b : UInt8) (x p : Nat) :
    (b.toNat <<< (8 * p)) ^^^ (x <<< (8 * (p + 1))) = (256 * x + b.toNat) <<< (8 * p) := by
  have h : 256 * x + b.toNat = b.toNat ^^^ (x <<< 8) := by
    rw [xor_low _ _ _ b.toNat_lt]
  rw [h, Nat.shiftLeft_xor_distrib, show 8 * (p + 1) = 8 + 8 * p by omega, Nat.shiftLeft_add]

/-- Bytes that do not reach the end of the block are only XORed in. -/
theorem absorbN_partial (f : Nat → Nat) (rate : Nat) : ∀ (l : List UInt8) (v pos : Nat),
    pos + l.length < rate →
    absorbN f rate l v pos = (v ^^^ (little l <<< (8 * pos)), pos + l.length)
  | [], v, pos, _ => by simp [absorbN, little]
  | b :: l, v, pos, h => by
    simp only [List.length_cons] at h
    have hne : ¬(pos + 1 == rate) = true := fun e => by have := beq_iff_eq.mp e; omega
    rw [absorbN, if_neg hne, absorbN_partial f rate l _ (pos + 1) (by omega), Nat.xor_assoc,
      shift_cons]
    simp only [little, List.length_cons]
    congr 1
    omega

/-- Bytes that end the block are XORed in, and the permutation follows. -/
theorem absorbN_block (f : Nat → Nat) (rate : Nat) : ∀ (l rest : List UInt8) (v pos : Nat),
    l ≠ [] → pos + l.length = rate →
    absorbN f rate (l ++ rest) v pos = absorbN f rate rest (f (v ^^^ (little l <<< (8 * pos)))) 0
  | [], _, _, _, h, _ => absurd rfl h
  | [b], rest, v, pos, _, h => by
    simp only [List.length_cons, List.length_nil] at h
    have he : (pos + 1 == rate) = true := beq_iff_eq.mpr (by omega)
    rw [List.singleton_append, absorbN, if_pos he]
    simp [little]
  | b :: b' :: l, rest, v, pos, _, h => by
    simp only [List.length_cons] at h
    have hne : ¬(pos + 1 == rate) = true := fun e => by have := beq_iff_eq.mp e; omega
    rw [List.cons_append, absorbN, if_neg hne,
      absorbN_block f rate (b' :: l) rest _ (pos + 1) (by simp) (by simp only [List.length_cons]; omega),
      Nat.xor_assoc, shift_cons]
    rfl

/-- The last block of the absorbing phase as a number: the rest of the
message, then the bits 1111 of SHAKE and 1 0...0 1 of pad10*1. -/
def lastN (rate : Nat) (T : List UInt8) : Nat :=
  little T ^^^ (31 <<< (8 * T.length)) ^^^ (128 <<< (8 * (rate - 1)))

/-- The absorbing phase on numbers: `k` full blocks of the message, then the
last block. -/
def absorbSpec (f : Nat → Nat) (rate : Nat) : Nat → List UInt8 → Nat → Nat
  | 0, M, v => f (v ^^^ lastN rate M)
  | k + 1, M, v => absorbSpec f rate k (M.drop rate) (f (v ^^^ little (M.take rate)))

theorem absorbSpec_zero (f : Nat → Nat) (rate : Nat) (M : List UInt8) (v : Nat) :
    absorbSpec f rate 0 M v = f (v ^^^ lastN rate M) := rfl

theorem absorbSpec_succ (f : Nat → Nat) (rate k : Nat) (M : List UInt8) (v : Nat) :
    absorbSpec f rate (k + 1) M v =
      absorbSpec f rate k (M.drop rate) (f (v ^^^ little (M.take rate))) := rfl

theorem absorbN_spec (f : Nat → Nat) (rate : Nat) (hr : 0 < rate) :
    ∀ (k : Nat) (M : List UInt8) (v : Nat), M.length / rate = k →
      f ((absorbN f rate M v 0).1 ^^^ (31 <<< (8 * (absorbN f rate M v 0).2)) ^^^
        (128 <<< (8 * (rate - 1)))) = absorbSpec f rate k M v
  | 0, M, v, h => by
    have hl : M.length < rate := by
      apply Decidable.byContradiction
      intro hge
      rw [Nat.div_eq_sub_div hr (Nat.le_of_not_lt hge)] at h
      exact absurd h (Nat.succ_ne_zero _)
    rw [absorbN_partial f rate M v 0 (by omega)]
    simp only [absorbSpec, lastN, Nat.mul_zero, Nat.shiftLeft_zero, Nat.zero_add, Nat.xor_assoc]
  | k + 1, M, v, h => by
    have hl : rate ≤ M.length := by
      apply Decidable.byContradiction
      intro hlt
      rw [Nat.div_eq_of_lt (Nat.lt_of_not_le hlt)] at h
      exact absurd h.symm (Nat.succ_ne_zero _)
    have hk : (M.drop rate).length / rate = k := by
      rw [Nat.div_eq_sub_div hr hl] at h
      rw [List.length_drop]
      exact Nat.succ.inj h
    have htl : (M.take rate).length = rate := by
      rw [List.length_take]
      omega
    have hne : M.take rate ≠ [] := by
      intro e
      rw [e] at htl
      simp at htl
      omega
    have hb := absorbN_block f rate (M.take rate) (M.drop rate) v 0 hne (by omega)
    rw [List.take_append_drop] at hb
    rw [hb, absorbSpec]
    have ih := absorbN_spec f rate hr k (M.drop rate) (f (v ^^^ little (M.take rate))) hk
    simp only [Nat.mul_zero, Nat.shiftLeft_zero] at ih ⊢
    exact ih

/-- **The absorbing phase of the model, on numbers.** The state returned by
`padded` is the one before the last permutation. -/
theorem padded_spec (rate : Nat) (hr0 : 0 < rate) (hr : rate ≤ 200) (M : List UInt8) :
    keccakN (val (Shake.padded rate M)) = absorbSpec keccakN rate (M.length / rate) M 0 := by
  have h0 : (Array.replicate 25 (0 : UInt64)).size = 25 := by simp
  have hv0 : val (Array.replicate 25 (0 : UInt64)) = 0 := by
    apply Nat.eq_of_testBit_eq
    intro k
    rw [val_testBit]
    have : (Array.replicate 25 (0 : UInt64)).getD (k / 64) 0 = 0 := by
      rw [Array.getD_eq_getD_getElem?, Array.getElem?_replicate]
      split <;> rfl
    rw [this]
    simp
  obtain ⟨hs, hp, hn⟩ := absorb_val rate hr M _ 0 h0 hr0
  have key := absorbN_spec keccakN rate hr0 (M.length / rate) M
    (val (Array.replicate 25 (0 : UInt64))) rfl
  rw [hn, hv0] at key
  rw [← key]
  unfold Shake.padded
  dsimp only
  rw [val_inject _ _ _ (by rw [size_inject]; exact hs) (by omega), val_inject _ _ _ hs (by omega)]
  rfl

/-! ### Absorbing: Algorithm 8 on numbers -/

theorem keccakP_length (S : List Bool) : (KeccakP 24 S).length = 1600 := by
  unfold KeccakP
  dsimp only
  rw [Array.length_toList, show List.range 24 = List.range 23 ++ [23] from List.range_succ,
    List.foldl_append, List.foldl_cons, List.foldl_nil]
  unfold Rnd iota
  exact state_size _

/-- Step 6 of Algorithm 8 for the first n blocks of P, from the state S. -/
def absorbF (F : List Bool → List Bool) (r : Nat) (P : List Bool) (n : Nat) (S : List Bool) :
    List Bool :=
  (List.range n).foldl (fun S i =>
    F (List.zipWith xor S ((P.drop (i * r)).take r ++ List.replicate (b - r) false))) S

theorem sponge_def (F : List Bool → List Bool) (pad : Nat → Nat → List Bool) (r : Nat)
    (N : List Bool) (d : Nat) :
    Sponge F pad r N d = squeezeLoop F r d (d + 1)
      (absorbF F r (N ++ pad r N.length) ((N ++ pad r N.length).length / r)
        (List.replicate b false)) [] := rfl

theorem absorbF_succ (F : List Bool → List Bool) (r : Nat) (P : List Bool) (n : Nat)
    (S : List Bool) :
    absorbF F r P (n + 1) S = absorbF F r (P.drop r) n
      (F (List.zipWith xor S (P.take r ++ List.replicate (b - r) false))) := by
  unfold absorbF
  rw [List.range_succ_eq_map, List.foldl_cons, List.foldl_map]
  simp only [Nat.zero_mul, List.drop_zero]
  congr 1
  funext S i
  rw [List.drop_drop, Nat.succ_mul, Nat.add_comm]

set_option exponentiation.threshold 1600 in
theorem xor_block (S blk : List Bool) (r : Nat) (hS : S.length = 1600) (hb : blk.length = r)
    (hr : r ≤ 1600) :
    List.zipWith xor S (blk ++ List.replicate (b - r) false) =
      IntegerToBits (bitsNat S ^^^ bitsNat blk) 1600 := by
  have hlen : S.length = (blk ++ List.replicate (b - r) false).length := by
    rw [List.length_append, List.length_replicate, hS, hb]
    simp only [b]
    omega
  have hblk : bitsNat blk < 2 ^ 1600 :=
    Nat.lt_of_lt_of_le (bitsNat_lt blk) (Nat.pow_le_pow_right (by decide) (hb ▸ hr))
  have hSlt : bitsNat S < 2 ^ 1600 := by
    have := bitsNat_lt S
    rwa [hS] at this
  apply bitsNat_inj
  · rw [List.length_zipWith, ← hlen, IntegerToBits_length, hS]
    simp
  · rw [bitsNat_xor _ _ hlen, bitsNat_append, bitsNat_replicate, Nat.mul_zero, Nat.add_zero,
      bitsNat_IntegerToBits, Nat.mod_eq_of_lt (Nat.xor_lt_two_pow hSlt hblk)]

/-- One block of the absorbing phase, on numbers. -/
theorem absorb_step (S blk : List Bool) (r : Nat) (hS : S.length = 1600) (hb : blk.length = r)
    (hr : r ≤ 1600) :
    bitsNat (KeccakP 24 (List.zipWith xor S (blk ++ List.replicate (b - r) false))) =
      keccakN (bitsNat S ^^^ bitsNat blk) := by
  rw [xor_block S blk r hS hb hr, keccakN_def]

/-- P of step 1 of Algorithm 8, for SHAKE on a message of whole bytes: the
message, the suffix 1111 and the padding. -/
def padP (rate : Nat) (M : List UInt8) : List Bool :=
  (BytesToBits M ++ [true, true, true, true]) ++
    pad101 (8 * rate) (BytesToBits M ++ [true, true, true, true]).length

theorem pad101_length (x m : Nat) : (pad101 x m).length = imod (-(m : Int) - 2) x + 2 := by
  simp [pad101]

theorem padP_length (rate : Nat) (hr : rate = 168 ∨ rate = 136) (M : List UInt8) :
    (padP rate M).length = 8 * rate * (M.length / rate + 1) := by
  unfold padP
  rw [List.length_append, pad101_length, List.length_append, BytesToBits_length]
  simp only [List.length_cons, List.length_nil, imod]
  rcases hr with rfl | rfl <;> omega

theorem little_lt (M : List UInt8) : little M < 2 ^ (8 * M.length) := by
  have := bitsNat_lt (BytesToBits M)
  rwa [bitsNat_BytesToBits, BytesToBits_length] at this

theorem bitsNat_pad101 (x m : Nat) :
    bitsNat (pad101 x m) = 1 + 2 ^ (imod (-(m : Int) - 2) x + 1) := by
  unfold pad101
  dsimp only
  rw [bitsNat_append, bitsNat_append, bitsNat_replicate]
  simp only [List.length_append, List.length_cons, List.length_nil, List.length_replicate, bitsNat,
    Bool.toNat_true]
  rw [Nat.add_comm 1 (imod _ _)]
  omega

/-- The only block of a short message is the last block of the model. -/
theorem padP_last (rate : Nat) (hr : rate = 168 ∨ rate = 136) (M : List UInt8)
    (hl : M.length < rate) : bitsNat (padP rate M) = lastN rate M := by
  have hL := little_lt M
  have hlenN : (BytesToBits M ++ [true, true, true, true]).length = 8 * M.length + 4 := by
    rw [List.length_append, BytesToBits_length]
    rfl
  have hN : bitsNat (BytesToBits M ++ [true, true, true, true]) =
      little M + 2 ^ (8 * M.length) * 15 := by
    rw [bitsNat_append, bitsNat_BytesToBits, BytesToBits_length]
    rfl
  have ex : 8 * M.length + 4 + (imod (-((8 * M.length + 4 : Nat) : Int) - 2) (8 * rate) + 1) =
      8 * rate - 1 := by
    unfold imod
    rcases hr with rfl | rfl <;> omega
  have e1 : 2 ^ (8 * M.length + 4) *
      (1 + 2 ^ (imod (-((8 * M.length + 4 : Nat) : Int) - 2) (8 * rate) + 1)) =
      2 ^ (8 * M.length) * 16 + 2 ^ (8 * rate - 1) := by
    rw [Nat.mul_add, Nat.mul_one, ← Nat.pow_add, ex, Nat.pow_add]
  have h128 : (128 : Nat) <<< (8 * (rate - 1)) = 1 <<< (8 * rate - 1) := by
    rw [show (128 : Nat) = 1 <<< 7 by rfl, ← Nat.shiftLeft_add]
    congr 1
    rcases hr with rfl | rfl <;> omega
  have hlow : 2 ^ (8 * M.length) * 31 + little M < 2 ^ (8 * rate - 1) := by
    have h1 : 2 ^ (8 * M.length) * 31 + little M < 2 ^ (8 * M.length) * 32 := by omega
    have h2 : 2 ^ (8 * M.length) * 32 = 2 ^ (8 * M.length + 5) := by rw [Nat.pow_add]
    have h3 : 2 ^ (8 * M.length + 5) ≤ 2 ^ (8 * rate - 1) :=
      Nat.pow_le_pow_right (by decide) (by omega)
    omega
  unfold lastN
  rw [xor_low _ _ _ hL, h128, xor_low _ _ _ hlow]
  unfold padP
  rw [hlenN, bitsNat_append, hlenN, bitsNat_pad101, hN, e1]
  omega

theorem BytesToBits_split (M : List UInt8) (n : Nat) :
    BytesToBits M = BytesToBits (M.take n) ++ BytesToBits (M.drop n) := by
  unfold BytesToBits
  rw [← List.flatMap_append, List.take_append_drop]

/-- The first block of a long message is its first `rate` bytes, and the
other blocks are those of the rest of the message. -/
theorem padP_split (rate : Nat) (hr : rate = 168 ∨ rate = 136) (M : List UInt8)
    (hl : rate ≤ M.length) :
    (padP rate M).take (8 * rate) = BytesToBits (M.take rate) ∧
      (padP rate M).drop (8 * rate) = padP rate (M.drop rate) := by
  have hA : (BytesToBits (M.take rate)).length = 8 * rate := by
    rw [BytesToBits_length, List.length_take]
    omega
  have hpad : pad101 (8 * rate) (BytesToBits M ++ [true, true, true, true]).length =
      pad101 (8 * rate) (BytesToBits (M.drop rate) ++ [true, true, true, true]).length := by
    unfold pad101
    dsimp only
    rw [List.length_append, List.length_append, BytesToBits_length, BytesToBits_length,
      List.length_drop]
    simp only [List.length_cons, List.length_nil, imod]
    congr 3
    rcases hr with rfl | rfl <;> omega
  unfold padP
  rw [hpad, BytesToBits_split M rate, List.append_assoc, List.append_assoc]
  constructor
  · rw [List.take_append_of_le_length (by omega), ← hA, List.take_length]
  · rw [List.drop_append_of_le_length (by omega), ← hA, List.drop_length, List.nil_append,
      List.append_assoc]

/-- **The absorbing phase of Algorithm 8, on numbers.** -/
theorem absorbF_spec (rate : Nat) (hr : rate = 168 ∨ rate = 136) :
    ∀ (k : Nat) (M : List UInt8) (S : List Bool), S.length = 1600 → M.length / rate = k →
      (absorbF (KeccakP 24) (8 * rate) (padP rate M) (k + 1) S).length = 1600 ∧
        bitsNat (absorbF (KeccakP 24) (8 * rate) (padP rate M) (k + 1) S) =
          absorbSpec keccakN rate k M (bitsNat S)
  | 0, M, S, hS, hk => by
    have hr0 : 0 < rate := by rcases hr with rfl | rfl <;> decide
    have hr1 : 8 * rate ≤ 1600 := by rcases hr with rfl | rfl <;> decide
    have hl : M.length < rate := by
      apply Decidable.byContradiction
      intro hge
      rw [Nat.div_eq_sub_div hr0 (Nat.le_of_not_lt hge)] at hk
      exact absurd hk (Nat.succ_ne_zero _)
    have hP : (padP rate M).length = 8 * rate := by
      rw [padP_length rate hr M, Nat.div_eq_of_lt hl, Nat.zero_add, Nat.mul_one]
    have htake : (padP rate M).take (8 * rate) = padP rate M := by
      rw [← hP, List.take_length]
    have hzero (X : List Bool) : absorbF (KeccakP 24) (8 * rate)
        ((padP rate M).drop (8 * rate)) 0 X = X := rfl
    rw [absorbF_succ, htake, hzero, absorbSpec_zero]
    refine ⟨keccakP_length _, ?_⟩
    rw [absorb_step S (padP rate M) (8 * rate) hS hP hr1, padP_last rate hr M hl]
  | k + 1, M, S, hS, hk => by
    have hr0 : 0 < rate := by rcases hr with rfl | rfl <;> decide
    have hr1 : 8 * rate ≤ 1600 := by rcases hr with rfl | rfl <;> decide
    have hl : rate ≤ M.length := by
      apply Decidable.byContradiction
      intro hlt
      rw [Nat.div_eq_of_lt (Nat.lt_of_not_le hlt)] at hk
      exact absurd hk.symm (Nat.succ_ne_zero _)
    have hk' : (M.drop rate).length / rate = k := by
      rw [Nat.div_eq_sub_div hr0 hl] at hk
      rw [List.length_drop]
      exact Nat.succ.inj hk
    have hA : (BytesToBits (M.take rate)).length = 8 * rate := by
      rw [BytesToBits_length, List.length_take]
      omega
    obtain ⟨h1, h2⟩ := padP_split rate hr M hl
    rw [absorbF_succ, h1, h2]
    have ih := absorbF_spec rate hr k (M.drop rate)
      (KeccakP 24 (List.zipWith xor S
        (BytesToBits (M.take rate) ++ List.replicate (b - 8 * rate) false)))
      (keccakP_length _) hk'
    rw [absorb_step S _ (8 * rate) hS hA hr1, bitsNat_BytesToBits] at ih
    rw [absorbSpec_succ]
    exact ih

/-! ### Squeezing -/

/-- The blocks of r bits written by `fuel` passes of step 8 of Algorithm 8. -/
def blocks (F : List Bool → List Bool) (r : Nat) : Nat → List Bool → List Bool
  | 0, _ => []
  | k + 1, S => S.take r ++ blocks F r k (F S)

/-- F applied k times. -/
def iter (F : List Bool → List Bool) : Nat → List Bool → List Bool
  | 0, S => S
  | k + 1, S => iter F k (F S)

theorem iter_zero (F : List Bool → List Bool) (S : List Bool) : iter F 0 S = S := by
  rw [iter]

theorem iter_succ (F : List Bool → List Bool) (k : Nat) (S : List Bool) :
    iter F (k + 1) S = iter F k (F S) := by
  rw [iter]

theorem blocks_length (F : List Bool → List Bool) (r : Nat) (hr : r ≤ 1600)
    (hF : ∀ S, (F S).length = 1600) : ∀ (fuel : Nat) (S : List Bool), S.length = 1600 →
      (blocks F r fuel S).length = fuel * r
  | 0, _, _ => by simp [blocks]
  | fuel + 1, S, hS => by
    rw [blocks, List.length_append, blocks_length F r hr hF fuel (F S) (hF S), List.length_take,
      hS, Nat.min_eq_left hr, Nat.succ_mul, Nat.add_comm]

/-- Steps 8 to 10 of Algorithm 8: the output is the start of the blocks. -/
theorem squeezeLoop_eq (F : List Bool → List Bool) (r d : Nat) (hr : r ≤ 1600)
    (hF : ∀ S, (F S).length = 1600) : ∀ (fuel : Nat) (S Z : List Bool), S.length = 1600 →
      d ≤ Z.length + fuel * r → squeezeLoop F r d fuel S Z = (Z ++ blocks F r fuel S).take d
  | 0, S, Z, _, h => by
    rw [squeezeLoop, blocks, List.append_nil]
  | fuel + 1, S, Z, hS, h => by
    have hlen : (Z ++ S.take r).length = Z.length + r := by
      rw [List.length_append, List.length_take, hS, Nat.min_eq_left hr]
    rw [squeezeLoop, blocks]
    by_cases hd : d ≤ (Z ++ S.take r).length
    · rw [if_pos hd, ← List.append_assoc, List.take_append_of_le_length hd]
    · rw [if_neg hd, squeezeLoop_eq F r d hr hF fuel (F S) (Z ++ S.take r) (hF S)
        (by rw [hlen]; rw [Nat.succ_mul] at h; omega), List.append_assoc]

theorem blocks_getD (F : List Bool → List Bool) (r : Nat) (hr0 : 0 < r) (hr : r ≤ 1600)
    (hF : ∀ S, (F S).length = 1600) : ∀ (fuel : Nat) (S : List Bool) (i : Nat),
      S.length = 1600 → i < fuel * r →
      (blocks F r fuel S).getD i false = (iter F (i / r) S).getD (i % r) false
  | 0, _, i, _, h => by
    rw [Nat.zero_mul] at h
    omega
  | fuel + 1, S, i, hS, h => by
    have hlen : (S.take r).length = r := by rw [List.length_take, hS, Nat.min_eq_left hr]
    rw [blocks]
    by_cases hi : i < r
    · rw [getD_append_left _ _ _ _ (by omega), Nat.div_eq_of_lt hi, Nat.mod_eq_of_lt hi, iter_zero,
        List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_take_of_lt hi]
    · have e1 : i / r = (i - r) / r + 1 := Nat.div_eq_sub_div hr0 (by omega)
      have e2 : i % r = (i - r) % r := Nat.mod_eq_sub_mod (by omega)
      rw [getD_append_right _ _ _ _ (by omega), hlen,
        blocks_getD F r hr0 hr hF fuel (F S) (i - r) (hF S)
          (by rw [Nat.succ_mul] at h; omega), e1, e2, iter_succ]

/-- The permutation of the model applied k times. -/
def iterP : Nat → Array UInt64 → Array UInt64
  | 0, a => a
  | k + 1, a => iterP k (Shake.permute a)

theorem iterP_zero (a : Array UInt64) : iterP 0 a = a := by
  rw [iterP]

theorem iterP_succ (k : Nat) (a : Array UInt64) : iterP (k + 1) a = iterP k (Shake.permute a) := by
  rw [iterP]

theorem iterP_permute : ∀ (k : Nat) (a : Array UInt64),
    Shake.permute (iterP k a) = iterP (k + 1) a
  | 0, a => by rw [iterP_zero, iterP_succ, iterP_zero]
  | k + 1, a => by
    rw [iterP_succ, iterP_permute k, iterP_succ (k + 1)]

theorem iter_str : ∀ (k : Nat) (a : Array UInt64),
    iter (KeccakP 24) k (str a) = str (iterP k a)
  | 0, a => by rw [iter_zero, iterP_zero]
  | k + 1, a => by
    rw [iter_succ, iterP_succ, permute_eq, iter_str k]

/-- The squeezing phase of the model: byte j comes from the state after
⌊j / rate⌋ + 1 permutations. -/
theorem squeeze_eq (rate : Nat) (hr : rate = 168 ∨ rate = 136) (Q : Array UInt64) :
    ∀ (n : Nat) (state : Array UInt64) (out : Array UInt8),
      state = iterP ((out.size + rate - 1) / rate) Q →
      Shake.squeeze rate n state out = out.toList ++ (List.range n).map fun j =>
        byteOf (iterP ((out.size + j) / rate + 1) Q) ((out.size + j) % rate)
  | 0, _, out, _ => by simp [Shake.squeeze]
  | n + 1, state, out, h => by
    have hnext : (if out.size % rate == 0 then Shake.permute state else state) =
        iterP (out.size / rate + 1) Q := by
      subst h
      by_cases h0 : out.size % rate = 0
      · rw [if_pos (beq_iff_eq.mpr h0), iterP_permute]
        congr 1
        rcases hr with rfl | rfl <;> omega
      · rw [if_neg (fun e => h0 (beq_iff_eq.mp e))]
        congr 1
        rcases hr with rfl | rfl <;> omega
    rw [Shake.squeeze]
    rw [hnext, squeeze_eq rate hr Q n _ (out.push _) (by
      rw [Array.size_push]
      congr 1
      rcases hr with rfl | rfl <;> omega)]
    rw [Array.toList_push, List.append_assoc, List.range_succ_eq_map, List.map_cons, List.map_map,
      Array.size_push, List.singleton_append, Nat.add_zero]
    refine congrArg (out.toList ++ ·) ?_
    rw [List.cons.injEq]
    refine ⟨?_, ?_⟩
    · unfold byteOf
      rfl
    · apply List.map_congr_left
      intro j _
      show byteOf (iterP ((out.size + 1 + j) / rate + 1) Q) ((out.size + 1 + j) % rate) =
        byteOf (iterP ((out.size + (j + 1)) / rate + 1) Q) ((out.size + (j + 1)) % rate)
      rw [show out.size + 1 + j = out.size + (j + 1) by omega]

/-! ### SHAKE128 and SHAKE256 -/

theorem size_padded (rate : Nat) (hr0 : 0 < rate) (hr : rate ≤ 200) (M : List UInt8) :
    (Shake.padded rate M).size = 25 := by
  unfold Shake.padded
  dsimp only
  rw [size_inject, size_inject]
  exact (absorb_val rate hr M _ 0 (by simp) hr0).1

/-- **The sponge of the model is SPONGE[KECCAK-p[1600, 24], pad10*1, 8·rate]
on the message followed by 1111**, for the two rates of SHAKE. -/
theorem sponge_eq (rate : Nat) (hr : rate = 168 ∨ rate = 136) (M : List UInt8) (n : Nat) :
    Shake.sponge rate M n = BitsToBytes
      (Sponge (KeccakP 24) pad101 (8 * rate) (BytesToBits M ++ [true, true, true, true]) (8 * n)) := by
  have hr0 : 0 < rate := by rcases hr with rfl | rfl <;> decide
  have hr2 : rate ≤ 200 := by rcases hr with rfl | rfl <;> decide
  have hr1 : 8 * rate ≤ 1600 := by omega
  have hF : ∀ S, (KeccakP 24 S).length = 1600 := keccakP_length
  -- the state after the absorbing phase
  have hcount : (padP rate M).length / (8 * rate) = M.length / rate + 1 := by
    rw [padP_length rate hr M, Nat.mul_div_cancel_left _ (by omega)]
  obtain ⟨hlen, hnum⟩ := absorbF_spec rate hr (M.length / rate) M (List.replicate b false)
    (by rw [List.length_replicate]; rfl) rfl
  have hS : absorbF (KeccakP 24) (8 * rate) (padP rate M) (M.length / rate + 1)
      (List.replicate b false) = str (Shake.permute (Shake.padded rate M)) := by
    apply bitsNat_inj
    · rw [hlen, str_length]
    · rw [hnum, bitsNat_replicate, ← padded_spec rate hr0 hr2 M, ← val_permute]
      rfl
  -- the output string
  have hZ : Sponge (KeccakP 24) pad101 (8 * rate) (BytesToBits M ++ [true, true, true, true])
      (8 * n) = (blocks (KeccakP 24) (8 * rate) (8 * n + 1)
        (str (Shake.permute (Shake.padded rate M)))).take (8 * n) := by
    rw [sponge_def]
    show squeezeLoop _ _ _ _ (absorbF _ _ (padP rate M) ((padP rate M).length / (8 * rate)) _) [] = _
    rw [hcount, hS, squeezeLoop_eq _ _ _ hr1 hF _ _ _ (str_length _)
      (by simp only [List.length_nil, Nat.zero_add]
          calc 8 * n ≤ (8 * n + 1) * 1 := by omega
            _ ≤ (8 * n + 1) * (8 * rate) := Nat.mul_le_mul_left _ (by omega)),
      List.nil_append]
  have hblen : (blocks (KeccakP 24) (8 * rate) (8 * n + 1)
      (str (Shake.permute (Shake.padded rate M)))).length = (8 * n + 1) * (8 * rate) :=
    blocks_length _ _ hr1 hF _ _ (str_length _)
  have hbig : 8 * n ≤ (8 * n + 1) * (8 * rate) :=
    calc 8 * n ≤ (8 * n + 1) * 1 := by omega
      _ ≤ (8 * n + 1) * (8 * rate) := Nat.mul_le_mul_left _ (by omega)
  have hZlen : (Sponge (KeccakP 24) pad101 (8 * rate)
      (BytesToBits M ++ [true, true, true, true]) (8 * n)).length = 8 * n := by
    rw [hZ, List.length_take, hblen, Nat.min_eq_left hbig]
  rw [FIPS204.BitsToBytes_eq _ n hZlen]
  unfold Shake.sponge emitLE
  rw [squeeze_eq rate hr (Shake.padded rate M) n _ #[] (by
    rw [show (#[] : Array UInt8).size = 0 from rfl,
      show (0 + rate - 1) / rate = 0 by rcases hr with rfl | rfl <;> decide, iterP_zero])]
  show [] ++ _ = _
  rw [List.nil_append]
  apply List.map_congr_left
  intro k hk
  have hk := List.mem_range.mp hk
  show byteOf (iterP ((0 + k) / rate + 1) (Shake.padded rate M)) ((0 + k) % rate) = _
  rw [Nat.zero_add, byteOf_val _ _ (by have := Nat.mod_lt k hr0; omega), ← FIPS204.ofNat_mod,
    ← FIPS204.ofNat_mod (_ >>> (8 * k))]
  refine congrArg UInt8.ofNat ?_
  apply Nat.eq_of_testBit_eq
  intro t
  rw [show (256 : Nat) = 2 ^ 8 by rfl, Nat.testBit_mod_two_pow, Nat.testBit_mod_two_pow,
    Nat.testBit_shiftRight, Nat.testBit_shiftRight]
  by_cases ht : t < 8
  · have e1 : (8 * k + t) / (8 * rate) = k / rate := by rcases hr with rfl | rfl <;> omega
    have e2 : (8 * k + t) % (8 * rate) = 8 * (k % rate) + t := by
      rcases hr with rfl | rfl <;> omega
    have hlt : 8 * k + t < 8 * n := by omega
    rw [bitsNat_testBit, hZ, List.getD_eq_getElem?_getD, List.getElem?_take_of_lt hlt,
      ← List.getD_eq_getElem?_getD,
      blocks_getD _ _ (by omega) hr1 hF _ _ _ (str_length _) (by omega), e1, e2, iter_str,
      ← bitsNat_testBit, ← iterP_succ]
    unfold val
    rw [Nat.add_comm (8 * (k % rate)) t]
  · simp [ht]

end MLDSA.FIPS202

namespace MLDSA

/-- **SHAKE128 of the model is G of FIPS 204**, that is SHAKE128 of FIPS 202
between BytesToBits and BitsToBytes. -/
theorem shake128_eq (str : Bytes) (ℓ : Nat) : shake128 str ℓ = FIPS204.G str ℓ :=
  FIPS202.sponge_eq 168 (Or.inl rfl) str ℓ

/-- **SHAKE256 of the model is H of FIPS 204.** -/
theorem shake256_eq (str : Bytes) (ℓ : Nat) : shake256 str ℓ = FIPS204.H str ℓ :=
  FIPS202.sponge_eq 136 (Or.inr rfl) str ℓ

end MLDSA
