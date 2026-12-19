/- SPDX-License-Identifier: MIT -/
import MLDSA.Hint

/-!
Last inverse octet of pythonref/ntt_mont/model_ntt_dot.py, section 6.
After expanding the shared products we have eight signed linear forms.
The bounds on the butterfly operands are hypotheses. The carry bound
is inductive from zero, including any negative borrow, for any number of
base-2^64 digits. No assumption on the phase rounding error is needed.
This covers the arithmetic, independently of memory layout and scheduling.
-/

namespace MLDSA.Phase

inductive Out where
  | o0 | o1 | o2 | o3 | o4 | o5 | o6 | o7
  deriving DecidableEq

abbrev Four := Int × Int × Int × Int
def B : Int := 18446744073709551616

def dot (w x : Four) : Int :=
  w.1 * x.1 + w.2.1 * x.2.1 + w.2.2.1 * x.2.2.1 + w.2.2.2 * x.2.2.2

/-- Exact inverse weights before reduction, from the first seven
nontrivial entries of the inverse twiddle table and 256⁻¹ mod q. -/
def inverse (o : Out) : Four :=
  let n : Int := 8347681
  let s := n * 3572223
  let a : Int := 4618904
  let b : Int := 4614810
  let odd := fun (i j k l : Int) =>
    (3201430 * i, 3145678 * j, 2883726 * k, 3201494 * l)
  match o with
  | .o0 => (n, 0, 0, 0)
  | .o1 => odd n n n n
  | .o2 => (n * a, n * b, 0, 0)
  | .o3 => odd (n*a) (-n*a) (n*b) (-n*b)
  | .o4 => (s, 0, 0, 0)
  | .o5 => odd s s (-s) (-s)
  | .o6 => (s * a, -s * b, 0, 0)
  | .o7 => odd (s*a) (-s*a) (-s*b) (s*b)

def weights : Out → Four
  | .o0 => (8347681, 0, 0, 0)
  | .o1 => (3482522, 1649088, 3743169, 1387418)
  | .o2 => (3422587, 3357099, 0, 0)
  | .o3 => (3743169, 6992999, 4897895, 1649088)
  | .o4 => (46690, 0, 0, 0)
  | .o5 => (1649088, 4897895, 6992999, 3743169)
  | .o6 => (3357099, 3422587, 0, 0)
  | .o7 => (1387418, 3743169, 1649088, 3482522)

def coeffs : Out → Four
  | .o0 => (18374686488269954055, 0, 0, 0)
  | .o1 => (7665631920829612073, 3629927280590636129, 8239360949179892673, 3053946452695368105)
  | .o2 => (7533704642502318577, 7389554252861911528, 0, 0)
  | .o3 => (8239360949179892673, 15392797621014183512, 10781112152879939544, 3629927280590636129)
  | .o4 => (102772747561547232, 0, 0, 0)
  | .o5 => (3629927280590636129, 10781112152879939544, 15392797621014183512, 8239360949179892673)
  | .o6 => (7389554252861911528, 7533704642502318576, 0, 0)
  | .o7 => (3053946452695368105, 8239360949179892673, 3629927280590636129, 7665631920829612073)

theorem weights_eq (o : Out) :
    let w := inverse o
    weights o = (w.1 % q, w.2.1 % q, w.2.2.1 % q, w.2.2.2 % q) := by
  cases o <;> decide

/-- Product constants are rounded up except for the second multiplier
of output six, where shared multiplication gives the floor. -/
theorem coeffs_eq (o : Out) :
    let w := weights o
    let up := fun (v : Int) => (v * B + q - 1) / q
    coeffs o = (up w.1, if o = .o6 then w.2.1 * B / q else up w.2.1,
      up w.2.2.1, up w.2.2.2) := by
  cases o <;> decide

/-- Factored products from gen_matrix65.py. For 0 and 4 the input is
the sum or difference, for 2 and 6 it is (r0,r1), and for the odd
outputs it is (d0,d1,d2,d3), with the generator's q lifts included.
Products are in ℤ. Reduction modulo 2^256 is delayed until the output. -/
def factored (o : Out) (x : Four) : Int :=
  let a : Int := 0x525C176120194411
  let b : Int := 0x1FFBFFBFF7FE7FB0
  let c : Int := 0x7FA4B82EC240328
  let d : Int := 0x3FFFFF7FDFF90
  let e : Int := 0x63421CC0ABF17B07
  let f : Int := 0x3FFBFF7FE7FAFEF0
  let sy := (x.1 + x.2.1) * 0x668CF871024FB1E8
  let p0 := x.1 + x.2.2.2
  let p1 := x.2.1 + x.2.2.1
  let d0 := x.1 - x.2.2.2
  let d1 := x.2.1 - x.2.2.1
  let y0 := p0 * (a-c) + p1 * a
  let y1 := d0 * (b+d) - d1 * b
  let z0 := p0 * a + p1 * (a+e)
  let z1 := d1 * (f-b) + d0 * b
  match o with
  | .o0 => x.1 * 0xFF00000200801C07
  | .o1 => y0 + y1
  | .o2 => sy + x.1 * 0x200200400C02809
  | .o3 => z0 + z1
  | .o4 => x.1 * 0x16D1F44F6FF35E0
  | .o5 => z0 - z1
  | .o6 => sy + x.2.1 * 0x200200400C02808
  | .o7 => y0 - y1

theorem factored_eq (o : Out) (x : Four) :
    factored o x = dot (coeffs o) x := by
  cases o <;> simp [factored, coeffs, dot] <;> omega

theorem exact_eq (o : Out) (x : Four) :
    dot (weights o) x % q = dot (inverse o) x % q := by
  cases o <;> simp [weights, inverse, dot, q] <;> omega

def width : Out → Int
  | .o0 | .o4 => 32
  | .o2 | .o6 => 16
  | _ => 8

def Inputs (o : Out) (x : Four) : Prop :=
  let b : Int := if o = .o0 then 32 else 80
  let d := width o * q
  b * q - d ≤ x.1 ∧ x.1 ≤ b * q + d ∧
  -d ≤ x.2.1 ∧ x.2.1 ≤ d ∧ -d ≤ x.2.2.1 ∧ x.2.2.1 ≤ d ∧
  -d ≤ x.2.2.2 ∧ x.2.2.2 ≤ d

def interval : Out → Int × Int
  | .o0 => (-1, 534251585)
  | .o1 => (0, 360699337)
  | .o2 => (0, 382281937)
  | .o3 => (0, 437718729)
  | .o4 => (0, 5229281)
  | .o5 => (-6338169, 270192249)
  | .o6 => (0, 377042897)
  | .o7 => (0, 193091017)

def Carry (o : Out) (k : Int) : Prop := (interval o).1 ≤ k ∧ k ≤ (interval o).2

theorem carry_zero (o : Out) : Carry o 0 := by
  cases o <;> simp [Carry, interval]

def raw (o : Out) (x : Four) (k : Int) := dot (coeffs o) x + k

set_option maxHeartbeats 3000000 in
theorem step (o : Out) (x : Four) (k : Int) (hx : Inputs o x) (hk : Carry o k) :
    Carry o (raw o x k / B) ∧
    -(1073741824 * (q : Int)) ≤ q * raw o x k - B * dot (weights o) x ∧
    q * raw o x k - B * dot (weights o) x ≤ 1073741824 * (q : Int) := by
  cases o <;>
    simp [q, B, raw, dot, weights, coeffs, Inputs, width, Carry, interval] at * <;>
    omega

def residue (s : Int) := (s % q).toNat

/-- Error relative to the canonical phase, with the multiple of B removed. -/
def error (s u : Int) := u - B * (s / q) - (residue s : Int) * B / q

theorem error_bound (o : Out) (x : Four) (k : Int) (hx : Inputs o x) (hk : Carry o k) :
    let e := error (dot (weights o) x) (raw o x k)
    (-1073741824 ≤ e ∧ e ≤ 1073741824) := by
  obtain ⟨_, lo, hi⟩ := step o x k hx hk
  simp only [error, residue, B, q] at *
  omega

/-- Optional extra one-bit carry from adding the bias to a packed word. -/
def effectiveError (s u : Int) (bit : Bool) := error s u + bit.toNat

def phaseError (o : Out) (x : Four) (k : Int) (bit : Bool)
    (hx : Inputs o x) (hk : Carry o k) :
    {e : Int // -1073741824 ≤ e ∧ e ≤ 1073741825} :=
  ⟨effectiveError (dot (weights o) x) (raw o x k) bit, by
    have h := error_bound o x k hx hk
    unfold effectiveError
    cases bit <;> simp [Bool.toNat] <;> omega⟩

def fromDigit (p : Level) (d : Int) (h : Bool) : Nat :=
  let lane := d.toNat
  let cell := if p.m = 44 then (lane / 4294967296 * 88) / 4294967296
              else lane / 576460752303423488
  correctCell p.m cell h

def fromRaw (p : Level) (u : Int) (bit h : Bool) : Nat :=
  fromDigit p ((u + bit.toNat + 18446744065119617024) % B) h

private theorem fromRaw_eq (p : Level) (s u : Int) (bit h : Bool) :
    fromRaw p u bit h =
      hintPhaseWithError p (residue s) h (effectiveError s u bit) := by
  have he : (residue s : Int) * B / q + effectiveError s u bit + 18446744065119617024 =
      u + bit.toNat + 18446744065119617024 + B * (-(s / q)) := by
    unfold effectiveError error B
    omega
  unfold fromRaw fromDigit hintPhaseWithError phaseCell
  unfold B at *
  rw [he, Int.add_mul_emod_self_left]

theorem useHint_eq (p : Level) (o : Out) (x : Four) (k : Int) (bit h : Bool)
    (hx : Inputs o x) (hk : Carry o k) :
    fromRaw p (raw o x k) bit h = hintNoble p (residue (dot (weights o) x)) h := by
  rw [fromRaw_eq]
  have he := (phaseError o x k bit hx hk).property
  exact hint_eq_with_error p _ h _ (by unfold residue q; omega) he.1 he.2

/-- Four parallel signed operand streams in base B, low lane first. -/
def pack : List Four → Four
  | [] => (0, 0, 0, 0)
  | x :: xs =>
    let t := pack xs
    (x.1 + B * t.1, x.2.1 + B * t.2.1, x.2.2.1 + B * t.2.2.1,
      x.2.2.2 + B * t.2.2.2)

def bias : Nat → Int
  | 0 => 0
  | n+1 => 18446744065119617024 + B * bias n

def digit (word : Int) : Nat → Int
  | 0 => word % B
  | n+1 => digit (word / B) n

def biased (o : Out) (xs : List Four) : Int :=
  dot (coeffs o) (pack xs) + bias xs.length

private theorem biased_cons (o : Out) (x : Four) (xs : List Four) :
    biased o (x :: xs) = dot (coeffs o) x + 18446744065119617024 + B * biased o xs := by
  simp only [biased, List.length_cons, pack, bias, dot, Int.mul_add]
  cases o <;> simp [coeffs, B] <;> omega

private theorem next (u t : Int) (bit : Bool) :
    ∃ b : Bool, (u + bit.toNat + 18446744065119617024 + B * t) / B =
      t + u / B + b.toNat := by
  by_cases h : u % B + bit.toNat + 18446744065119617024 < B
  · exact ⟨false, by cases bit <;> simp [B, Bool.toNat] at * <;> omega⟩
  · exact ⟨true, by cases bit <;> simp [B, Bool.toNat] at * <;> omega⟩

private theorem digits_eq (p : Level) (o : Out) (xs : List Four)
    (k : Int) (bit h : Bool) (i : Nat) (hi : i < xs.length)
    (hx : ∀ x ∈ xs, Inputs o x) (hk : Carry o k) :
    fromDigit p (digit (biased o xs + k + bit.toNat) i) h =
    hintNoble p (residue (dot (weights o) xs[i])) h := by
  induction xs generalizing k bit i with
  | nil => simp at hi
  | cons x xs ih =>
    have hx0 := hx x (by simp)
    have he : biased o (x :: xs) + k + bit.toNat =
        raw o x k + bit.toNat + 18446744065119617024 + B * biased o xs := by
      rw [biased_cons]
      unfold raw
      omega
    rw [he]
    cases i with
    | zero =>
      rw [digit, Int.add_mul_emod_self_left]
      exact useHint_eq p o x k bit h hx0 hk
    | succ i =>
      obtain ⟨b, hb⟩ := next (raw o x k) (biased o xs) bit
      rw [digit, hb]
      exact ih _ b i (by simpa using hi) (fun y hy => hx y (by simp [hy]))
        (step o x k hx0 hk).1

private theorem digit_mod (u : Int) (i : Nat) (hi : i < 4) :
    digit (u % (2^256)) i = digit u i := by
  have hc : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 := by omega
  rcases hc with rfl | rfl | rfl | rfl <;> simp [digit, B] <;> omega

/-- All four digits after a single dot product of packed inputs,
packed bias addition and reduction to 256 bits. -/
theorem packed_eq (p : Level) (o : Out) (xs : List Four) (h : Bool)
    (i : Nat) (hi : i < xs.length) (hl : xs.length = 4) (hx : ∀ x ∈ xs, Inputs o x) :
    fromDigit p (digit (biased o xs % (2^256)) i) h =
    hintNoble p (residue (dot (weights o) xs[i])) h := by
  rw [digit_mod _ i (by omega)]
  simpa using digits_eq p o xs 0 false h i hi hx (carry_zero o)

/-- From concrete shared multipliers to the exact inverse weights. -/
theorem factored_packed_eq (p : Level) (o : Out) (xs : List Four) (h : Bool)
    (i : Nat) (hi : i < xs.length) (hl : xs.length = 4) (hx : ∀ x ∈ xs, Inputs o x) :
    fromDigit p (digit ((factored o (pack xs) + bias 4) % (2^256)) i) h =
    hintNoble p (residue (dot (inverse o) xs[i])) h := by
  rw [factored_eq]
  have he := packed_eq p o xs h i hi hl hx
  unfold biased residue at he
  rw [hl, exact_eq] at he
  exact he

abbrev Octet := Fin 8 → Int

/-- Assume the inputs after stripping column-dependent q offsets are in
[0,8q]. The first operand carries the 80q offset during the butterflies.
It cancels explicitly for the all-positive output. -/
def Bounded (v : Octet) : Prop := ∀ j, 0 ≤ v j ∧ v j ≤ 8 * (q : Int)

def operands (o : Out) (v : Octet) (lift : Int) : Four :=
  let s0 := v 0 + lift + v 1
  let s1 := v 2 + v 3
  let s2 := v 4 + v 5
  let s3 := v 6 + v 7
  match o with
  | .o0 => (s0 + s1 + (s2 + s3) - lift, 0, 0, 0)
  | .o4 => (s0 + s1 - (s2 + s3), 0, 0, 0)
  | .o2 | .o6 => (s0 - s1, s2 - s3, 0, 0)
  | _ => (v 0 + lift - v 1, v 2 - v 3, v 4 - v 5, v 6 - v 7)

def lifted (o : Out) (v : Octet) := operands o v (80 * (q : Int))

theorem inputs_of_bounded (o : Out) (v : Octet) (hv : Bounded v) : Inputs o (lifted o v) := by
  have h0 := hv 0
  have h1 := hv 1
  have h2 := hv 2
  have h3 := hv 3
  have h4 := hv 4
  have h5 := hv 5
  have h6 := hv 6
  have h7 := hv 7
  cases o <;> simp [Inputs, lifted, operands, width, q] at * <;> omega

theorem lift_eq (o : Out) (v : Octet) :
    residue (dot (inverse o) (lifted o v)) = residue (dot (inverse o) (operands o v 0)) := by
  let w := inverse o
  have he : dot w (lifted o v) =
      dot w (operands o v 0) + q * (if o = .o0 then 0 else w.1 * 80) := by
    cases o <;> simp [lifted, operands, w, inverse, dot, q] <;> omega
  unfold residue
  rw [he, Int.add_mul_emod_self_left]

/-- Four parallel octets, starting before the last three butterfly layers.
The reference has no 80q offset. -/
theorem octet_eq (p : Level) (o : Out) (vs : List Octet) (h : Bool)
    (i : Nat) (hi : i < vs.length) (hl : vs.length = 4) (hv : ∀ v ∈ vs, Bounded v) :
    fromDigit p (digit ((factored o (pack (vs.map (lifted o))) + bias 4) % (2^256)) i) h =
    hintNoble p (residue (dot (inverse o) (operands o vs[i] 0))) h := by
  rw [factored_packed_eq p o _ h i (by simpa using hi) (by simpa using hl) (by
    intro x hx
    obtain ⟨v, hmem, rfl⟩ := List.mem_map.mp hx
    exact inputs_of_bounded o v (hv v hmem)), List.getElem_map, lift_eq]

end MLDSA.Phase
