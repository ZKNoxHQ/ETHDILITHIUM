/- SPDX-License-Identifier: MIT -/
import MLDSA.Params

/-!
Response coefficients of ML-DSA-44, 65 and 87.

The scalar reference follows `smod` in Noble 0.5.4's `_crystals.ts` and
`ZCoder` / `polyChknorm` in `ml-dsa.ts`. Lean's Euclidean remainder already
normalizes JavaScript's possibly negative remainder modulo q. The EVM
stores the lazy representative q + gamma1 - f in a 64-bit lane.
-/

namespace MLDSA

private def centerQ (z : Int) : Int :=
  let v := z % (q : Int)
  if v > (q : Int) / 2 then v - (q : Int) else v

def zNoble (p : Level) (x : Nat) : Int := centerQ ((p.gamma1 : Int) - x)

def zLane (p : Level) (x : Nat) : Nat := q + p.gamma1 - x

def zGoodNoble (p : Level) (x : Nat) : Bool :=
  decide ((centerQ (zNoble p x)).natAbs < p.gamma1 - p.beta)

def zGoodEvm (p : Level) (x : Nat) : Bool :=
  decide (p.beta + 1 ≤ x ∧ x ≤ 2 * p.gamma1 - (p.beta + 1))

private theorem centerQ_small (a : Int) (lo : -524288 ≤ a) (hi : a ≤ 524288) :
    centerQ a = a := by
  simp only [centerQ]
  split <;> simp only [q] at * <;> omega

theorem z_decode (p : Level) (x : Nat) (hx : x < 2 * p.gamma1) :
    zNoble p x = (p.gamma1 : Int) - x := by
  apply centerQ_small <;> cases p <;> simp [Level.gamma1] at * <;> omega

theorem z_lane_bounds (p : Level) (x : Nat) (hx : x < 2 * p.gamma1) :
    0 < zLane p x ∧ zLane p x < 2 * q := by
  cases p <;> simp [zLane, q, Level.gamma1] at * <;> omega

theorem z_eq (p : Level) (x : Nat) (hx : x < 2 * p.gamma1) :
    (zLane p x : Int) % (q : Int) = zNoble p x % (q : Int) := by
  rw [z_decode p x hx]
  cases p <;> simp [zLane, q, Level.gamma1] at * <;> omega

theorem zGood_eq (p : Level) (x : Nat) (hx : x < 2 * p.gamma1) :
    zGoodEvm p x = zGoodNoble p x := by
  unfold zGoodEvm zGoodNoble
  rw [z_decode p x hx, centerQ_small]
  · apply Bool.eq_iff_iff.mpr
    simp only [decide_eq_true_eq]
    cases p <;> simp [Level.gamma1, Level.beta] at * <;> omega
  · cases p <;> simp [Level.gamma1] at * <;> omega
  · cases p <;> simp [Level.gamma1] at * <;> omega

/-! Each group in `_unpackZRotCalldata{44,65,87}` has four 64-bit lanes.
A lane contains three *unsigned* fields already routed into their slots.
The 44 decoder places coefficient i+8 before i+4. The norm is invariant
under that permutation. In the last group of each polynomial only the first
field of each lane is live. This section proves the test on routed fields.
The sparse products which route the bits are independent of this proof. -/
namespace Response

structure Lane (p : Level) (tail : Bool) where
  x : Nat
  y : Nat
  z : Nat
  hx : x < 2 * p.gamma1
  hy : y < 2 * p.gamma1
  hz : z < 2 * p.gamma1
  padding : tail = true → y = 0 ∧ z = 0

def unit (p : Level) : Int := 2 * (p.gamma1 : Int)
def upper (p : Level) : Int :=
  let u := unit p
  (u - (p.beta + 1 : Nat)) * (1 + u + u^2)

def lower (p : Level) (tail : Bool) : Int :=
  let u := unit p
  upper p - u - u^2 + u^3 + if tail then ((p.beta + 2 : Nat) : Int) * (u + u^2) else 0

def value {p : Level} {tail : Bool} (l : Lane p tail) : Int :=
  let u := unit p
  l.x + u * l.y + u^2 * l.z

def valid {p : Level} {tail : Bool} (l : Lane p tail) : Prop :=
  zGoodNoble p l.x = true ∧ (tail = true ∨ (zGoodNoble p l.y = true ∧ zGoodNoble p l.z = true))

/-- The mask tests the three XOR bits at offsets w, 2w, 3w for u = 2^w.
Division by u shifts right by w. Modulo 2 selects the low bit. -/
def guardBits (u s t : Int) : Prop :=
  (s / u) % 2 = (t / u) % 2 ∧
  (s / u / u) % 2 = (t / u / u) % 2 ∧
  (s / u / u / u) % 2 = (t / u / u / u) % 2

set_option maxHeartbeats 8000000 in
theorem lane_norm (p : Level) (tail : Bool) (l : Lane p tail) :
    guardBits (unit p) (lower p tail + value l) (upper p - value l) ↔ valid l := by
  unfold valid
  rw [← zGood_eq p l.x l.hx, ← zGood_eq p l.y l.hy, ← zGood_eq p l.z l.hz]
  have hx := l.hx; have hy := l.hy; have hz := l.hz; have pad := l.padding
  simp only [zGoodEvm, decide_eq_true_eq] at *
  cases tail <;> cases p <;>
    simp [zGoodEvm, guardBits, upper, lower, value, unit, Level.gamma1, Level.beta] at * <;> omega

theorem lane_bounds (p : Level) (tail : Bool) (l : Lane p tail) (h : valid l) :
    0 ≤ lower p tail + value l ∧ lower p tail + value l < 2^64 ∧
    0 ≤ upper p - value l ∧ upper p - value l < 2^64 := by
  unfold valid at h
  rw [← zGood_eq p l.x l.hx, ← zGood_eq p l.y l.hy, ← zGood_eq p l.z l.hz] at h
  have hx := l.hx; have hy := l.hy; have hz := l.hz; have pad := l.padding
  simp only [zGoodEvm, decide_eq_true_eq] at *
  cases tail <;> cases p <;>
    simp [zGoodEvm, upper, lower, value, unit, Level.gamma1, Level.beta] at * <;> omega

/-- Bits above the 64-bit lane are irrelevant even if the subtraction
    borrows. We track signed integers, including any multiple of 2^256
    added by EVM wraparound, and only inspect low bits. -/
theorem guard_high (p : Level) (s t a b : Int) :
    guardBits (unit p) (s + 2^64 * a) (t + 2^64 * b) ↔ guardBits (unit p) s t := by
  have hn : unit p ≠ 0 := by cases p <;> decide
  have hp (x : Int) : ∃ k, (2:Int)^64 * x = unit p * (unit p * (unit p * (2*k))) := by
    cases p
    · exact ⟨512*x, by simp [unit, Level.gamma1]; omega⟩
    · exact ⟨8*x, by simp [unit, Level.gamma1]; omega⟩
    · exact ⟨8*x, by simp [unit, Level.gamma1]; omega⟩
  have he (x y : Int) : (x + unit p * y) % 2 = x % 2 := by
    unfold unit
    rw [Int.mul_assoc, Int.add_mul_emod_self_left]
  obtain ⟨r, hr⟩ := hp a
  obtain ⟨w, hw⟩ := hp b
  rw [hr, hw]
  simp only [guardBits, Int.add_mul_ediv_left _ _ hn, Int.add_mul_emod_self_left, he]

def checks (p : Level) : Nat → Int → Int → Prop
  | 0, _, _ => True
  | i+1, s, t => guardBits (unit p) s t ∧ checks p i (s / 2^64) (t / 2^64)

def pack (xs : List Int) : Int := xs.foldr (fun x acc => x + 2^64 * acc) 0

def checkWord {p : Level} {tail : Bool} (xs : List (Lane p tail)) : Prop :=
  checks p xs.length (pack (xs.map (fun _ => lower p tail)) + pack (xs.map value))
    (pack (xs.map (fun _ => upper p)) - pack (xs.map value))

/-- The mask on the entire packed word equals the conjunction of all
Noble norm checks. In particular this covers a four-lane EVM group.
At the first failed field the XOR bit records failure. When the current
lane is valid, neither carry nor borrow affects the next lane. -/
theorem packed_norm (p : Level) (tail : Bool) (xs : List (Lane p tail)) :
    checkWord xs ↔ ∀ l ∈ xs, valid l := by
  unfold checkWord
  induction xs with
  | nil => simp [checks]
  | cons l xs ih =>
    let s := pack (xs.map (fun _ => lower p tail)) + pack (xs.map value)
    let t := pack (xs.map (fun _ => upper p)) - pack (xs.map value)
    change checks p (xs.length + 1)
      ((lower p tail + 2^64 * pack (xs.map (fun _ => lower p tail))) +
        (value l + 2^64 * pack (xs.map value)))
      ((upper p + 2^64 * pack (xs.map (fun _ => upper p))) -
        (value l + 2^64 * pack (xs.map value))) ↔ _
    have add (a b c d : Int) :
        (a + 2^64*b) + (c + 2^64*d) = (a+c) + 2^64*(b+d) := by omega
    have sub (a b c d : Int) :
        (a + 2^64*b) - (c + 2^64*d) = (a-c) + 2^64*(b-d) := by omega
    rw [add, sub, checks, guard_high, lane_norm, List.forall_mem_cons]
    apply and_congr_right
    intro ok
    obtain ⟨sl, sh, tl, th⟩ := lane_bounds p tail l ok
    rw [Int.add_mul_ediv_left _ s (by decide), Int.add_mul_ediv_left _ t (by decide),
        Int.ediv_eq_zero_of_lt sl sh, Int.ediv_eq_zero_of_lt tl th, Int.zero_add, Int.zero_add]
    exact ih

/-- The mask ignores any bits above the last lane. In particular EVM
    arithmetic modulo 2^256 matches the integer model for four lanes. -/
theorem checks_high (p : Level) (n : Nat) (s t a b : Int) :
    checks p n (s + (2^64)^n * a) (t + (2^64)^n * b) ↔ checks p n s t := by
  induction n generalizing s t with
  | zero => simp [checks]
  | succ i ih =>
    rw [Int.pow_succ', Int.mul_assoc, Int.mul_assoc, checks, guard_high,
      Int.add_mul_ediv_left _ _ (by decide), Int.add_mul_ediv_left _ _ (by decide), checks, ih]

theorem checks_wrap (p : Level) (s t : Int) :
    checks p 4 (s % 2^256) (t % 2^256) ↔ checks p 4 s t := by
  have E (x : Int) : x % 2^256 = x + (2^64)^4 * (-(x / 2^256)) := by
    rw [Int.emod_def, Int.mul_neg, ← Int.sub_eq_add_neg]
    rw [show (2:Int)^256 = (2^64)^4 by simp]
  rw [E, E t, checks_high]

/-- The mask of w, 2w and 3w guard bits in each lane. -/
def mask (p : Level) : Nat → Nat
  | 0 => 0
  | n+1 =>
    let w := p.zBits
    (2^w ||| 2^(w+w) ||| 2^(w+w+w)) ||| (mask p n <<< 64)

theorem mask_constant (p : Level) :
    mask p 4 =
      if p = .l44 then 0x40001000040000004000100004000000400010000400000040001000040000
      else 0x1000010000100000100001000010000010000100001000001000010000100000 := by
  cases p <;> decide

private def agrees (m a b : Nat) : Prop :=
  ∀ i, m.testBit i = true → a.testBit i = b.testBit i

private theorem agrees_iff (m a b : Nat) :
    ((a ^^^ b) &&& m) = 0 ↔ agrees m a b := by
  constructor
  · intro h i hi
    have hh := congrArg (fun x : Nat => x.testBit i) h
    simp only [Nat.testBit_and, Nat.testBit_xor, hi] at hh
    cases ea : a.testBit i <;> cases eb : b.testBit i <;> simp_all
  · intro h
    apply Nat.eq_of_testBit_eq
    intro i
    rw [Nat.testBit_and, Nat.testBit_xor]
    cases hi : m.testBit i with
    | false => simp
    | true => simp [h i hi]

private theorem agrees_or (ma mb a b : Nat) :
    agrees (ma ||| mb) a b ↔ agrees ma a b ∧ agrees mb a b := by
  simp only [agrees, Nat.testBit_or, Bool.or_eq_true]
  constructor
  · intro h
    exact ⟨fun i hi => h i (.inl hi), fun i hi => h i (.inr hi)⟩
  · rintro ⟨ha,hb⟩ i (h|h)
    · exact ha i h
    · exact hb i h

private theorem agrees_single (j a b : Nat) :
    agrees (2^j) a b ↔ (a / 2^j) % 2 = (b / 2^j) % 2 := by
  have E : agrees (2^j) a b ↔ a.testBit j = b.testBit j := by
    unfold agrees
    simp [Nat.testBit_two_pow]
  rw [E, Nat.testBit_eq_decide_div_mod_eq, Nat.testBit_eq_decide_div_mod_eq]
  simp only [decide_eq_decide]
  omega

private theorem agrees_next (m a b : Nat) :
    agrees (m <<< 64) a b ↔ agrees m (a / 2^64) (b / 2^64) := by
  simp only [agrees, Nat.testBit_shiftLeft, Bool.and_eq_true, decide_eq_true_eq,
    Nat.testBit_div_two_pow]
  constructor
  · intro h i hi
    exact h (i + 64) ⟨by omega, by simpa using hi⟩
  · rintro h i ⟨ge, bit⟩
    simpa [Nat.sub_add_cancel ge] using h (i - 64) bit

private theorem agree_lanes (p : Level) (n a b : Nat) :
    agrees (mask p n) a b ↔ checks p n a b := by
  induction n generalizing a b with
  | zero => simp [mask, checks, agrees]
  | succ i ih =>
    rw [checks, mask]
    simp only [agrees_or, agrees_single, agrees_next, ih]
    have hu : unit p = (↑(2 ^ p.zBits : Nat) : Int) := by cases p <;> decide
    rw [guardBits, hu]
    have mod2 (x : Nat) : (x : Int) % 2 = ↑(x % 2 : Nat) := rfl
    have shift (x : Nat) : (x : Int) / 2^64 = ↑(x / 2^64 : Nat) := by
      simp [Int.natCast_ediv]
    simp only [← Int.natCast_ediv, mod2, shift, Int.ofNat_inj, Nat.div_div_eq_div_mul,
      Nat.pow_add, and_assoc]

/-- Word-level EVM ADD and SUB modulo 2^256 followed by XOR, AND, ISZERO.
All four lanes are checked with the actual constant mask, including at the
tail where each of the four 64-bit lanes carries a single response field. -/
theorem evm_mask_norm (p : Level) (tail : Bool) (xs : List (Lane p tail)) (len : xs.length = 4) :
    let s := pack (xs.map (fun _ => lower p tail)) + pack (xs.map value)
    let t := pack (xs.map (fun _ => upper p)) - pack (xs.map value)
    (((s % 2^256).toNat ^^^ (t % 2^256).toNat) &&& mask p 4) = 0 ↔
      ∀ l ∈ xs, valid l := by
  dsimp only
  rw [agrees_iff, agree_lanes, Int.toNat_of_nonneg (Int.emod_nonneg _ (by simp)),
    Int.toNat_of_nonneg (Int.emod_nonneg _ (by simp)), checks_wrap, ← packed_norm]
  unfold checkWord
  rw [len]

structure Group (p : Level) where
  tail : Bool
  lanes : List (Lane p tail)
  len : lanes.length = 4

def badWord {p : Level} (g : Group p) : Nat :=
  let v := pack (g.lanes.map value)
  let s := pack (g.lanes.map (fun _ => lower p g.tail)) + v
  let t := pack (g.lanes.map (fun _ => upper p)) - v
  (s % 2^256).toNat ^^^ (t % 2^256).toNat

private theorem or_zero (a b : Nat) : (a ||| b) = 0 ↔ a = 0 ∧ b = 0 := by
  constructor
  · intro h
    have H (i : Nat) := congrArg (fun x : Nat => Nat.testBit x i) h
    constructor <;> apply Nat.eq_of_testBit_eq <;> intro i <;>
      have t := H i <;> simp only [Nat.testBit_or] at t <;>
      cases ha : a.testBit i <;> cases hb : b.testBit i <;> simp_all
  · rintro ⟨rfl,rfl⟩
    rfl

/-- All 21 complete groups and the final padded group per polynomial can
    share one OR accumulator, with a single AND and ISZERO at the end. -/
theorem accumulated_norm (p : Level) (groups : List (Group p)) :
    ((groups.map badWord).foldl (· ||| ·) 0 &&& mask p 4) = 0 ↔
      ∀ g ∈ groups, ∀ l ∈ g.lanes, valid l := by
  suffices H : ∀ acc : Nat,
      ((groups.map badWord).foldl (· ||| ·) acc &&& mask p 4) = 0 ↔
        (acc &&& mask p 4) = 0 ∧ ∀ g ∈ groups, ∀ l ∈ g.lanes, valid l by
    simpa using H 0
  induction groups with
  | nil => simp
  | cons g groups ih =>
    intro acc
    have step : (badWord g &&& mask p 4) = 0 ↔ ∀ l ∈ g.lanes, valid l :=
      evm_mask_norm p g.tail g.lanes g.len
    rw [List.map_cons, List.foldl_cons, ih, Nat.and_comm (acc ||| badWord g),
      Nat.and_or_distrib_left, or_zero, Nat.and_comm _ acc, Nat.and_comm _ (badWord g),
      step, and_assoc, List.forall_mem_cons]

/-- The mask and biases correspond to the literals of the three generated
    calldata decoders. In order, full additive bias, tail additive bias,
    and the common minuend. -/
theorem bias_constants (p : Level) :
    (pack (List.replicate 4 (lower p false)),
     pack (List.replicate 4 (lower p true)),
     pack (List.replicate 4 (upper p))) =
    match p with
    | .l44 =>
       (0x7ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1007ffb0ffec3ffb1,
        0x8000100003ffb1008000100003ffb1008000100003ffb1008000100003ffb1,
        0x3ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1003ffb1ffec7ffb1)
    | .l65 =>
       (0x1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b1fff3afff3afff3b,
        0x20000100000fff3b20000100000fff3b20000100000fff3b20000100000fff3b,
        0xfff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b0fff3bfff3bfff3b)
    | .l87 =>
       (0x1fff86fff86fff871fff86fff86fff871fff86fff86fff871fff86fff86fff87,
        0x20000100000fff8720000100000fff8720000100000fff8720000100000fff87,
        0xfff87fff87fff870fff87fff87fff870fff87fff87fff870fff87fff87fff87) := by
  cases p <;> decide

/-- The selected w-bit slot of a 64-bit lane is unaffected by any higher
    lane. The loader for 44 uses shifts 0, 36, 18 and that for 65 and 87
    uses 0, 20, 40. -/
theorem lane_slices (p : Level) (tail : Bool) (l : Lane p tail) (above : Nat) :
    let word := (value l).toNat + 2^64 * above
    let field := fun off => (word >>> off) &&& (2^p.zBits - 1)
    field 0 = l.x ∧ field p.zBits = l.y ∧ field (2 * p.zBits) = l.z := by
  have hx := l.hx
  have hy := l.hy
  have hz := l.hz
  cases p <;>
    simp only [Nat.and_two_pow_sub_one_eq_mod, Nat.shiftRight_eq_div_pow] <;>
    simp [value, unit, Level.gamma1, Level.zBits] at * <;> omega

/-- Subtracting a packed unsigned field word from the replicated
    q + gamma1 gives exactly the concatenation of the lazy representatives. -/
theorem packed_zlane (p : Level) (fields : List Nat)
    (bounds : ∀ f ∈ fields, f < 2 * p.gamma1) :
    pack (fields.map (fun _ => (q : Int) + p.gamma1)) - pack (fields.map (fun x : Nat => (x : Int))) =
      pack (fields.map (fun f => (zLane p f : Int))) := by
  induction fields with
  | nil => simp [pack]
  | cons f fs ih =>
    rw [List.forall_mem_cons] at bounds
    have e : (zLane p f : Int) = (q : Int) + p.gamma1 - f := by
      have h := z_lane_bounds p f bounds.1
      unfold zLane at *
      omega
    specialize ih bounds.2
    simp only [List.map_cons, pack, List.foldr_cons] at *
    rw [e]
    omega

end Response
end MLDSA
