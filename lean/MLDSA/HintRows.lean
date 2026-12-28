/- SPDX-License-Identifier: MIT -/
import MLDSA.Params

/-!
Byte-level HintBitUnpack equivalence for Noble 0.5.4 and the ML-DSA verifiers.

The input is the two contiguous slices of the signature's hint field.
The result is a list of row membership predicates indexed by coefficient.
Indices are unsigned bytes, so each successfully formed mask fits 256 bits.
The Lean model works on slices, without modeling memory offsets, gas or
the instructions for loading bytes from calldata.
-/

namespace MLDSA

namespace HintRows

abbrev Row := Nat → Bool
abbrev Rows := List Row

/-- Noble writes 1 at each accepted index. A lower bound of 0 denotes the
first byte, and a bound of j+1 implements the strict test after index j. -/
def dense (lower : Nat) (bits : Row) : List UInt8 → Option Row
  | [] => some bits
  | i :: xs =>
    if lower ≤ i.toNat then
      dense (i.toNat + 1) (fun j => if i.toNat = j then true else bits j) xs
    else none

/-- The mask accumulator uses a one-hot shift for each index. -/
def packed (mask : Nat) : List UInt8 → Option Nat
  | [] => some mask
  | i :: xs =>
    if mask < 2 ^ i.toNat then packed (mask ||| 2 ^ i.toNat) xs else none

theorem packed_width (xs : List UInt8) (m out : Nat) (hm : m < 2 ^ 256)
    (ok : packed m xs = some out) : out < 2 ^ 256 := by
  induction xs generalizing m with
  | nil => simp [packed] at ok; exact ok ▸ hm
  | cons i xs ih =>
    rw [packed] at ok
    split at ok
    · exact ih _ (Nat.or_lt_two_pow hm (Nat.pow_lt_pow_of_lt (by decide) i.toNat_lt)) ok
    · contradiction

private theorem update (m i : Nat) (hm : m < 2 ^ i) :
    ∀ j, i + 1 ≤ j ↔ m ||| 2 ^ i < 2 ^ j := by
  intro j
  constructor
  · intro h
    have lt : 2 ^ i < 2 ^ j := Nat.pow_lt_pow_of_lt (by decide) h
    exact Nat.or_lt_two_pow (Nat.lt_trans hm lt) lt
  · intro h
    by_cases hji : j ≤ i
    · have hbit := Nat.testBit_lt_two_pow
        (Nat.lt_of_lt_of_le h (Nat.pow_le_pow_right (by decide) hji))
      simp [Nat.testBit_or] at hbit
    · omega

/-- The kernel compares each group boundary with the whole previous mask.
Inside a group, adjacent one-hot comparisons suffice. Its first comparison
against zero in the first quartet is a tautology. -/
def grouped (mask : Nat) : List UInt8 → Option Nat
  | [] => some mask
  | [i] => if mask < 2 ^ i.toNat then some (mask ||| 2 ^ i.toNat) else none
  | a :: b :: c :: d :: rest =>
    let x := 2 ^ a.toNat
    let y := 2 ^ b.toNat
    let z := 2 ^ c.toNat
    let w := 2 ^ d.toNat
    if mask < x ∧ x < y ∧ y < z ∧ z < w then
      grouped (mask ||| ((x ||| y) ||| (z ||| w))) rest
    else none
  | a :: b :: rest =>
    let x := 2 ^ a.toNat
    let y := 2 ^ b.toNat
    if mask < x ∧ x < y then grouped (mask ||| (x ||| y)) rest else none

private theorem next (m i : Nat) (hm : m < 2 ^ i) (j : Nat) :
    m ||| 2 ^ i < 2 ^ j ↔ 2 ^ i < 2 ^ j := by
  rw [← update m i hm, Nat.pow_lt_pow_iff_right (by decide)]
  rfl

private theorem packed_two (m : Nat) (a b : UInt8) (xs : List UInt8) :
    packed m (a :: b :: xs) =
      if m < 2 ^ a.toNat ∧ 2 ^ a.toNat < 2 ^ b.toNat then
        packed (m ||| (2 ^ a.toNat ||| 2 ^ b.toNat)) xs
      else none := by
  by_cases ha : m < 2 ^ a.toNat
  · simp [packed, ha, next m a.toNat ha, Nat.or_assoc]
  · simp [packed, ha]

private theorem packed_four (m : Nat) (a b c d : UInt8) (xs : List UInt8) :
    packed m (a :: b :: c :: d :: xs) =
      if m < 2 ^ a.toNat ∧ 2 ^ a.toNat < 2 ^ b.toNat ∧
        2 ^ b.toNat < 2 ^ c.toNat ∧ 2 ^ c.toNat < 2 ^ d.toNat then
        packed (m ||| ((2 ^ a.toNat ||| 2 ^ b.toNat) ||| (2 ^ c.toNat ||| 2 ^ d.toNat))) xs
      else none := by
  rw [packed_two]
  by_cases hab : m < 2 ^ a.toNat ∧ 2 ^ a.toNat < 2 ^ b.toNat
  · have hb := (next m a.toNat hab.1 b.toNat).mpr hab.2
    rw [if_pos hab, packed_two]
    simp [← Nat.or_assoc, hab.1, hab.2, next _ _ hb]
  · rw [if_neg hab, if_neg (fun h => hab ⟨h.1, h.2.1⟩)]

theorem grouped_eq (m : Nat) (xs : List UInt8) : grouped m xs = packed m xs := by
  induction m, xs using grouped.induct with
  | case1 => rfl
  | case2 m i h => simp [grouped, packed, h]
  | case3 m i h => simp [grouped, packed, h]
  | case4 m a b c d xs x y z w h ih =>
    rw [grouped, packed_four, if_pos h, if_pos h, ih]
  | case5 m a b c d xs x y z w h =>
    rw [grouped, packed_four, if_neg h, if_neg h]
  | case6 m a b xs len x y h ih =>
    rw [grouped, packed_two, if_pos h, if_pos h, ih]
    exact len
  | case7 m a b xs len x y h =>
    rw [grouped, packed_two, if_neg h, if_neg h]
    exact len

/-- Induction invariant on the preceding index and OR of the one-hot bits. -/
private theorem unpack (xs : List UInt8) (m lower : Nat)
    (inv : ∀ j, lower ≤ j ↔ m < 2 ^ j) :
    (packed m xs).map Nat.testBit = dense lower m.testBit xs := by
  induction xs generalizing lower m with
  | nil => rfl
  | cons i xs ih =>
    simp only [packed, dense, inv]
    split
    · rename_i h
      rw [ih _ _ (update m _ h)]
      have setBit : Nat.testBit (m ||| 2 ^ i.toNat) =
          fun j => if i.toNat = j then true else m.testBit j := by
        funext j
        by_cases hij : i.toNat = j <;> simp [Nat.testBit_or, Nat.testBit_two_pow, hij]
      rw [setBit]
    · rfl

theorem row_eq (xs : List UInt8) :
    (packed 0 xs).map Nat.testBit = dense 0 (fun _ => false) xs := by
  have inv : ∀ j, 0 ≤ j ↔ 0 < 2 ^ j := fun j => iff_of_true (Nat.zero_le _) (Nat.two_pow_pos j)
  simpa only [show Nat.testBit 0 = (fun _ => false) from funext Nat.zero_testBit]
    using unpack xs 0 0 inv

/-- Noble requires each end offset to stay within the index area. -/
def nobleCounts (cap start : Nat) : List UInt8 → Bool
  | [] => decide (start ≤ cap)
  | b :: bs => decide (start ≤ b.toNat ∧ b.toNat ≤ cap) && nobleCounts cap b.toNat bs

/-- The EVM checks all guard bits in 128 + next − previous and only checks
the final weight against the cap. A high bit in an input count rejects. -/
def guardCounts (cap start : Nat) : List UInt8 → Bool
  | [] => decide (start ≤ cap)
  | b :: bs =>
    decide (b.toNat < 128 ∧ 128 ≤ 128 + b.toNat - start) && guardCounts cap b.toNat bs

private theorem within (cap start : Nat) (bs : List UInt8)
    (ok : nobleCounts cap start bs = true) : start ≤ cap := by
  cases bs <;> simp [nobleCounts] at ok <;> omega

theorem counts_eq (cap start : Nat) (bs : List UInt8) (hcap : cap < 128) :
    guardCounts cap start bs = nobleCounts cap start bs := by
  induction bs generalizing start with
  | nil => rfl
  | cons b bs ih =>
    rw [guardCounts, nobleCounts, ih]
    by_cases h : nobleCounts cap b.toNat bs = true
    · have hbound := within _ _ _ h
      simp only [h, Bool.and_true]
      apply Bool.eq_iff_iff.mpr
      simp only [decide_eq_true_eq]
      omega
    · simp [Bool.eq_false_iff.mpr h]

private theorem and_byte (w g b : Nat) (hb : b < 256) :
    (256 * w + b) &&& (256 * g + 128) = 256 * (w &&& g) + (b &&& 128) := by
  have top : ((256 * w + b) &&& (256 * g + 128)) / 256 = w &&& g := by
    rw [show 256 = 2^8 from rfl, Nat.and_div_two_pow]
    simp only [show (2:Nat)^8 = 256 from rfl]
    rw [show (256 * w + b)/256 = w by omega, show (256 * g + 128)/256 = g by omega]
  have low : ((256 * w + b) &&& (256 * g + 128)) % 256 = b &&& 128 := by
    rw [show 256 = 2^8 from rfl, Nat.and_mod_two_pow]
    simp only [show (2:Nat)^8 = 256 from rfl]
    rw [show (256 * w + b)%256 = b by omega, show (256 * g + 128)%256 = 128 by omega]
  omega

private theorem or_byte (w g b : Nat) (hb : b < 256) :
    (256 * w + b) ||| (256 * g + 128) = 256 * (w ||| g) + (b ||| 128) := by
  have top : ((256 * w + b) ||| (256 * g + 128)) / 256 = w ||| g := by
    rw [show 256 = 2^8 from rfl, Nat.or_div_two_pow]
    simp only [show (2:Nat)^8 = 256 from rfl]
    rw [show (256 * w + b)/256 = w by omega, show (256 * g + 128)/256 = g by omega]
  have low : ((256 * w + b) ||| (256 * g + 128)) % 256 = b ||| 128 := by
    rw [show 256 = 2^8 from rfl, Nat.or_mod_two_pow]
    simp only [show (2:Nat)^8 = 256 from rfl]
    rw [show (256 * w + b)%256 = b by omega, show (256 * g + 128)%256 = 128 by omega]
  omega

set_option maxRecDepth 4096 in
private theorem bit7 (b : Nat) (hb : b < 256) :
    b &&& 128 = if b < 128 then 0 else 128 := by
  have test : ∀ i : Fin 256, i.val &&& 128 = if i.val < 128 then 0 else 128 := by decide
  exact test ⟨b,hb⟩

private theorem set7 (b : Nat) (hb : b < 128) : b ||| 128 = 128 + b := by
  have test : ∀ i : Fin 128, i.val ||| 128 = 128 + i.val := by decide
  exact test ⟨b,hb⟩

/-- All input guard bits are clear and all difference guard bits are set.
This is the positive form of checking (word OR NOT difference) AND guard = 0.
The subtraction cannot underflow since word OR guard ≥ word ≥ word/256. -/
def wordOK (word guard : Nat) : Prop :=
  word &&& guard = 0 ∧ ((word ||| guard) - word / 256) &&& guard = guard

private theorem low_byte (w g : Nat) (hg : g % 256 = 128 ∨ w = 0)
    (ok : w &&& g = 0) : w % 256 < 128 := by
  rcases hg with h | h
  · have t : w % 256 &&& g % 256 = 0 := by
      rw [show 256 = 2^8 from rfl, ← Nat.and_mod_two_pow, ok]
    rw [h, bit7 _ (by omega)] at t
    split at t <;> omega
  · omega

/-- A new low byte cannot borrow from its more significant neighbour after
the high input bit check. The new guard captures exactly this adjacent pair. -/
private theorem word_append (w g b : Nat) (hb : b < 256)
    (hg : g % 256 = 128 ∨ w = 0) :
    wordOK (256*w+b) (256*g+128) ↔
      wordOK w g ∧ (b < 128 ∧ 128 ≤ 128 + b - w % 256) := by
  unfold wordOK
  rw [and_byte w g b hb, bit7 b hb]
  by_cases clean : w &&& g = 0
  · have prev := low_byte w g hg clean
    by_cases small : b < 128
    · have hbor : w ≤ w ||| g := Nat.left_le_or
      have diff : (256 * w + b ||| 256 * g + 128) - (256 * w + b) / 256 =
          256 * ((w ||| g) - w / 256) + (128 + b - w % 256) := by
        rw [or_byte w g b hb, set7 b small]
        omega
      rw [diff, and_byte _ _ _ (by omega), bit7 _ (by omega)]
      split <;> split <;> omega
    · simp [small]
  · have pos : 0 < w &&& g := Nat.pos_of_ne_zero clean
    omega

/-- Read the big-endian cumulative counts and high-bit mask into single
words. Appending prepends no new condition, all tests run on the final word.
The leading four zero bytes in the 44 kernel carry four extra guards. -/
def packWords (word guard : Nat) : List UInt8 → Nat × Nat
  | [] => (word, guard)
  | b :: bs => packWords (256 * word + b.toNat) (256 * guard + 128) bs

def wordCounts (cap w g : Nat) (bs : List UInt8) : Bool :=
  let pair := packWords w g bs
  decide (pair.1 &&& pair.2 = 0 ∧
    ((pair.1 ||| pair.2) - pair.1 / 256) &&& pair.2 = pair.2 ∧ pair.1 % 256 ≤ cap)

theorem wordCounts_iff (cap w g : Nat) (bs : List UInt8) (hg : g % 256 = 128 ∨ w = 0) :
    wordCounts cap w g bs = true ↔ wordOK w g ∧ guardCounts cap (w % 256) bs = true := by
  induction bs generalizing w g with
  | nil =>
    unfold wordCounts
    rw [decide_eq_true_iff]
    simp [packWords, wordOK, guardCounts, and_assoc]
  | cons b bs ih =>
    change wordCounts cap (256 * w + b.toNat) (256 * g + 128) bs = true ↔ _
    have hb : b.toNat < 256 := b.toNat_lt
    rw [ih _ _ (by left; omega), word_append w g _ hb hg,
        show (256 * w + b.toNat) % 256 = b.toNat by omega]
    simp [guardCounts, and_assoc]


private def guardPrefix (p : Level) : Nat := if p.m = 44 then 0x80808080 else 0

private theorem pack_bound (w g t : Nat) (bs : List UInt8)
    (hw : w < t) (hg : g < t) :
    (packWords w g bs).1 < t * 256 ^ bs.length ∧
    (packWords w g bs).2 < t * 256 ^ bs.length := by
  induction bs generalizing w g t with
  | nil => simp [packWords, hw, hg]
  | cons b bs ih =>
    have hb : b.toNat < 256 := b.toNat_lt
    rw [packWords, List.length_cons, Nat.pow_succ, Nat.mul_comm (256 ^ bs.length),
      ← Nat.mul_assoc]
    exact ih _ _ _ (by omega) (by omega)

theorem counts_width (p : Level) (bs : List UInt8) (hlen : bs.length = p.k) :
    (packWords 0 (guardPrefix p) bs).1 < 2 ^ 64 ∧
    (packWords 0 (guardPrefix p) bs).2 < 2 ^ 64 := by
  let t := if p.m = 44 then 2^32 else 1
  have le : t * 256 ^ bs.length ≤ 2 ^ 64 := by
    rw [hlen]
    cases p <;> decide
  have bound := pack_bound 0 (guardPrefix p) t bs
    (by cases p <;> decide) (by cases p <;> decide)
  exact ⟨Nat.lt_of_lt_of_le bound.1 le, Nat.lt_of_lt_of_le bound.2 le⟩

private theorem bad_bit (w d g : Nat) (hg : g < 2 ^ 256) :
    (w ||| ((2 ^ 256 - 1) ^^^ d)) &&& g = 0 ↔
      w &&& g = 0 ∧ d &&& g = g := by
  have bad (i : Nat) (a : (w ||| ((2 ^ 256 - 1) ^^^ d)) &&& g = 0) :
      (w &&& g).testBit i = false ∧ (d &&& g).testBit i = g.testBit i := by
    have e := congrArg (fun z : Nat => z.testBit i) a
    by_cases h : i < 256
    · simp only [Nat.testBit_and, Nat.testBit_or, Nat.testBit_xor,
        Nat.testBit_two_pow_sub_one, Nat.zero_testBit, h, decide_true] at e ⊢
      cases hw : w.testBit i <;> cases hd : d.testBit i <;> cases hb : g.testBit i <;>
        simp [hw, hd, hb] at e ⊢
    · have hbit := Nat.testBit_lt_two_pow
        (Nat.lt_of_lt_of_le hg (Nat.pow_le_pow_right (by decide) (Nat.le_of_not_gt h)))
      simp [hbit]
  constructor
  · intro h
    exact ⟨Nat.eq_of_testBit_eq (fun i => (bad i h).1.trans (Nat.zero_testBit i).symm),
      Nat.eq_of_testBit_eq (fun i => (bad i h).2)⟩
  · rintro ⟨hw,hd⟩
    apply Nat.eq_of_testBit_eq
    intro i
    have aw := congrArg (fun z : Nat => z.testBit i) hw
    have ad := congrArg (fun z : Nat => z.testBit i) hd
    by_cases h : i < 256
    · simp only [Nat.testBit_and, Nat.testBit_or, Nat.testBit_xor,
        Nat.testBit_two_pow_sub_one, Nat.zero_testBit, h, decide_true] at aw ad ⊢
      cases hb : g.testBit i <;> simp [hb] at aw ad ⊢
      simp [aw, ad]
    · have hbit := Nat.testBit_lt_two_pow
        (Nat.lt_of_lt_of_le hg (Nat.pow_le_pow_right (by decide) (Nat.le_of_not_gt h)))
      simp [hbit]

/-- Word formula with EVM SHR, OR, NOT and AND. -/
def evmCounts (p : Level) (bs : List UInt8) : Bool :=
  let (w, g) := packWords 0 (guardPrefix p) bs
  let diff := (w ||| g) - (w >>> 8)
  decide ((w ||| ((2 ^ 256 - 1) ^^^ diff)) &&& g = 0 ∧ w % 256 ≤ p.omega)

theorem evmCounts_eq (p : Level) (bs : List UInt8) (hlen : bs.length = p.k) :
    evmCounts p bs = nobleCounts p.omega 0 bs := by
  have hg := Nat.lt_trans (counts_width p bs hlen).2
    (show (2 : Nat) ^ 64 < 2 ^ 256 by decide)
  apply Bool.eq_iff_iff.mpr
  have equiv : evmCounts p bs = true ↔ wordCounts p.omega 0 (guardPrefix p) bs = true := by
    simp only [evmCounts, wordCounts, decide_eq_true_eq, Nat.shiftRight_eq_div_pow,
      show (2 : Nat)^8 = 256 from rfl, bad_bit _ _ _ hg, and_assoc]
  rw [equiv, wordCounts_iff _ _ _ _ (Or.inr rfl), counts_eq _ _ _ (by cases p <;> decide)]
  simp [wordOK]

/-- Number of unused bytes is not known in advance. Noble inspects every
byte at and beyond weight. -/
def padding (bytes : List UInt8) (weight : Nat) : Bool :=
  (bytes.drop weight).all (· == 0)

/-- Inspect a 32-byte window after shifting away the used prefix.
As with SHL by 256 or more, the remainder is empty after 32 bytes. -/
def window (bytes : List UInt8) (weight start : Nat) : Bool :=
  (((bytes.drop start).take 32).drop (weight - start)).all (· == 0)

def windows (p : Level) (bytes : List UInt8) (weight : Nat) : Bool :=
  window bytes weight 0 &&
  (if p.omega = 55 then true else window bytes weight 32) &&
  window bytes weight (p.omega - 32)

private theorem all_zero (xs : List UInt8) :
    xs.all (· == 0) = true ↔ ∀ i (hi : i < xs.length), xs[i] = 0 := by
  simp only [List.all_eq_true, beq_iff_eq]
  constructor
  · exact fun h i hi => h xs[i] (List.getElem_mem hi)
  · intro h x hx
    obtain ⟨i, hi, rfl⟩ := List.mem_iff_getElem.mp hx
    exact h i hi

private theorem window_spec (bytes : List UInt8) (weight start : Nat) :
    window bytes weight start = true ↔
      ∀ i (hi : i < bytes.length), weight ≤ i → start ≤ i → i < start + 32 → bytes[i] = 0 := by
  rw [window, all_zero]
  constructor
  · intro h i hi hw hs he
    have aux := h (i - start - (weight - start)) (by simp only [List.length_drop, List.length_take]; omega)
    rw [List.getElem_drop, List.getElem_take, List.getElem_drop] at aux
    simpa only [show start + (weight - start + (i - start - (weight - start))) = i by omega] using aux
  · intro h j hj
    rw [List.getElem_drop, List.getElem_take, List.getElem_drop]
    simp only [List.length_drop, List.length_take] at hj
    apply h <;> omega

theorem padding_eq (p : Level) (bytes : List UInt8) (weight : Nat)
    (hw : bytes.length = p.omega) : windows p bytes weight = padding bytes weight := by
  have cap : p.omega = 55 ∨ p.omega = 75 ∨ p.omega = 80 := by cases p <;> decide
  apply Bool.eq_iff_iff.mpr
  rw [windows, Bool.and_eq_true, Bool.and_eq_true, padding, all_zero, window_spec, window_spec]
  constructor
  · rintro ⟨⟨h0, h1⟩, h2⟩ i hi
    rw [List.getElem_drop]
    rw [List.length_drop] at hi
    by_cases h : weight + i < 32
    · apply h0 <;> omega
    by_cases g : p.omega - 32 ≤ weight + i
    · apply h2 <;> omega
    rw [if_neg (by omega), window_spec] at h1
    apply h1 <;> omega
  · intro h
    have every (start : Nat) : window bytes weight start = true := by
      rw [window_spec]
      intro i hi hw' _ _
      have aux := h (i - weight) (by rw [List.length_drop]; omega)
      rw [List.getElem_drop] at aux
      simpa only [show weight + (i - weight) = i by omega] using aux
    exact ⟨⟨(window_spec _ _ _).mp (every 0), by split; rfl; apply every⟩,
      (window_spec _ _ _).mp (every _)⟩

/-- Decode exactly the bytes from the previous cumulative count (inclusive)
to the current count (exclusive). A repeated count means an empty row. -/
def slices (decode : List UInt8 → Option Row) (indices : List UInt8)
    (start : Nat) : List UInt8 → Option Rows
  | [] => some []
  | b :: bs => do
    let row ← decode ((indices.drop start).take (b.toNat - start))
    let rest ← slices decode indices b.toNat bs
    return row :: rest

def weight (counts : List UInt8) : Nat := (counts.getLastD 0).toNat

end HintRows

open HintRows

/-- Noble's per-row count and strict index checks and final zero-tail test.
Since decoding is pure, all count checks can precede the row writes. -/
def hintsNoble (p : Level) (indices counts : List UInt8) : Option (List (Nat → Bool)) :=
  if indices.length = p.omega ∧ counts.length = p.k then
    if nobleCounts p.omega 0 counts && padding indices (weight counts) then
      slices (dense 0 (fun _ => false)) indices 0 counts
    else none
  else none

/-- One-hot parser on a list of the header bytes and the index field.
This is the bytewise interpretation of the guard-bit tests,
overlapping padding windows and unrolled mask comparisons. -/
def hintsEvm (p : Level) (indices counts : List UInt8) : Option (List (Nat → Bool)) :=
  if indices.length = p.omega ∧ counts.length = p.k then
    if evmCounts p counts && windows p indices (weight counts) then
      slices (fun row => (grouped 0 row).map Nat.testBit) indices 0 counts
    else none
  else none

/-- Equality includes the rejection result on every malformed input. -/
theorem hints_eq (p : Level) (indices counts : List UInt8) :
    hintsEvm p indices counts = hintsNoble p indices counts := by
  unfold hintsEvm hintsNoble
  split
  · rename_i h
    rw [evmCounts_eq _ _ h.2, padding_eq _ _ _ h.1]
    simp only [grouped_eq, row_eq]
  · rfl

end MLDSA
