/- SPDX-License-Identifier: MIT
   Arithmetic refinement of the matrix product on canonical ML-DSA coefficients.

   In Noble 0.5.4 ml-dsa.ts, verification accumulates MultiplyNTTs results
   with polyAdd, then polySub subtracts c · NTT(t1 << D). The EVM row
   generator gen_matrix65.py starts from DOFFE, subtracts the challenge
   product and accumulates the other products without per-column reductions.
   The final mod q below observes the residue of each raw lane. The kernel
   fuses this reduction with the first inverse layers.

   Both models start from already decoded lanes. The EVM instruction ordering,
   table loads and compiled bytecode are checked separately by differential tests.
-/
import MLDSA.Params

namespace MLDSA

private def sumProducts : List (Nat × Nat) → Nat
  | [] => 0
  | (a, b) :: xs => a * b + sumProducts xs

private def nobleAdd (acc : Nat) (ab : Nat × Nat) : Nat :=
  (acc + (ab.1 * ab.2) % q) % q

/-- Each column is reduced before addition. The last subtraction uses
    the nonnegative residue of the signed difference. -/
def dotNoble (terms : List (Nat × Nat)) (c t : Nat) : Nat :=
  ((↑(terms.foldl nobleAdd 0) : Int) - ((c * t) % q : Nat)) % (q : Int) |>.toNat

/-- The wanted-lane offset in the Solidity constant _DOFFE. -/
def dotOffset : Nat := q * 2^23

/-- Unbounded integer interpretation before observing the field residue.
    See packedDot_eq for the concrete no-wrap refinement on valid inputs. -/
def dotEvm (terms : List (Nat × Nat)) (c t : Nat) : Nat :=
  ((dotOffset : Int) - (↑(c * t) : Int) + ↑(sumProducts terms)) % (q : Int) |>.toNat

private theorem eager_acc (xs : List (Nat × Nat)) (a : Nat) (ha : a < q) :
    xs.foldl nobleAdd a = (a + sumProducts xs) % q := by
  induction xs generalizing a with
  | nil => simp [sumProducts, Nat.mod_eq_of_lt ha]
  | cons x xs ih =>
    rcases x with ⟨u, v⟩
    rw [List.foldl_cons, ih (nobleAdd a (u, v)) (by exact Nat.mod_lt _ (by decide : 0 < q))]
    simp only [nobleAdd, sumProducts, Nat.mod_add_mod]
    rw [← Nat.mod_add_mod (a + (u * v) % q), Nat.add_mod_mod,
        Nat.mod_add_mod, Nat.add_assoc]

/-- The two reduction policies agree for any number of columns. -/
theorem dot_eq (terms : List (Nat × Nat)) (c t : Nat) :
    dotEvm terms c t = dotNoble terms c t := by
  unfold dotEvm dotNoble
  rw [eager_acc terms 0 (by decide), Nat.zero_add, Int.natCast_emod, Int.natCast_emod]
  congr 1
  unfold dotOffset q
  omega

/-- One step in the bit-reversed negacyclic transform. The inverse schedule
    supplies q − ζ. The inverse scaling by 256⁻¹ is applied by the caller. -/
structure Butterfly where
  i : Nat
  j : Nat
  twiddle : Nat
  inverse : Bool
  deriving Repr, DecidableEq

private abbrev modQ : Int := (q : Int)

/-- FFTCore with inverted butterflies, as used in Noble. Its inverse
    step multiplies (b − a) by the original ζ. -/
private def noblePair (s : Butterfly) (a b : Int) : Int × Int :=
  let w := (s.twiddle : Int)
  if s.inverse then
    ((b + a) % modQ, ((b - a) % modQ * (modQ - w)) % modQ)
  else
    let t := (b * w) % modQ
    ((a + t) % modQ, (a - t) % modQ)

/-- Integer arithmetic before the field reduction, at a logical butterfly.
    A sign change on the inverse twiddle lets us subtract b from a. -/
private def lazyPair (s : Butterfly) (a b : Int) : Int × Int :=
  let w := (s.twiddle : Int)
  if s.inverse then (a + b, (a - b) * w)
  else (a + b * w, a - b * w)

private theorem inverse_sign (a b w : Int) :
    ((b - a) % modQ * (modQ - w)) % modQ = ((a - b) * w) % modQ := by
  have hid : (b - a) * (modQ - w) = (a - b) * w + (b - a) * modQ := by
    simp only [Int.mul_sub, Int.sub_mul]
    omega
  calc
    _ = ((b - a) * (modQ - w)) % modQ := by
      rw [Int.mul_emod, Int.emod_emod, ← Int.mul_emod]
    _ = _ := by rw [hid, Int.mul_comm (b - a) modQ, Int.add_mul_emod_self_left]

private theorem pair_eq (s : Butterfly) (x y a b : Int)
    (hx : x % modQ = a % modQ) (hy : y % modQ = b % modQ) :
    (lazyPair s x y).1 % modQ = (noblePair s a b).1 % modQ ∧
    (lazyPair s x y).2 % modQ = (noblePair s a b).2 % modQ := by
  cases hs : s.inverse <;> simp only [noblePair, lazyPair, hs, Bool.false_eq_true,
    if_false, if_true, Int.emod_emod]
  · have hm : (y * (s.twiddle : Int)) % modQ = (b * (s.twiddle : Int)) % modQ := by
      rw [Int.mul_emod, hy, ← Int.mul_emod]
    constructor
    · rw [Int.add_emod, hx, hm, ← Int.add_emod, Int.add_emod_emod]
    · rw [Int.sub_emod, hx, hm, ← Int.sub_emod]
      unfold modQ q
      omega
  · constructor
    · rw [Int.add_emod, hx, hy, ← Int.add_emod, Int.add_comm]
    · rw [inverse_sign, Int.mul_emod, Int.sub_emod, hx, hy, ← Int.sub_emod,
          ← Int.mul_emod]

private def updatePair (pair : Butterfly → Int → Int → Int × Int)
    (v : Array Int) (s : Butterfly) : Array Int :=
  let z := pair s (v.getD s.i 0) (v.getD s.j 0)
  (v.setIfInBounds s.i z.1).setIfInBounds s.j z.2

private def vectorEq (x a : Array Int) : Prop :=
  x.size = a.size ∧ ∀ i, x.getD i 0 % modQ = a.getD i 0 % modQ

private theorem update_eq (x a : Array Int) (h : vectorEq x a) (i : Nat)
    (y b : Int) (he : y % modQ = b % modQ) :
    vectorEq (x.setIfInBounds i y) (a.setIfInBounds i b) := by
  constructor
  · simpa only [Array.size_setIfInBounds] using h.1
  · intro j
    simp only [Array.getD_eq_getD_getElem?, Array.getElem?_setIfInBounds, h.1]
    split
    · split
      · exact he
      · rfl
    · simpa only [Array.getD_eq_getD_getElem?] using h.2 j

private theorem schedule_eq (steps : List Butterfly) (x a : Array Int) (h : vectorEq x a) :
    vectorEq (steps.foldl (updatePair lazyPair) x)
             (steps.foldl (updatePair noblePair) a) := by
  induction steps generalizing x a with
  | nil => exact h
  | cons s rest ih =>
    rw [List.foldl_cons, List.foldl_cons]
    apply ih
    have e := pair_eq s _ _ _ _ (h.2 s.i) (h.2 s.j)
    exact update_eq _ _ (update_eq x a h s.i _ _ e.1) s.j _ _ e.2

private def nttStart (schedule : List Butterfly) (v : Nat → Nat) : Array Int :=
  let n := schedule.foldl (fun size s => max size (max s.i s.j + 1)) 256
  Array.ofFn (fun i : Fin n => (v i : Int))

def nttNobleArray (schedule : List Butterfly) (v : Nat → Nat) : Array Int :=
  schedule.foldl (updatePair noblePair) (nttStart schedule v)

def nttEvmArray (schedule : List Butterfly) (v : Nat → Nat) : Array Int :=
  schedule.foldl (updatePair lazyPair) (nttStart schedule v)

@[noinline] def nttRead (r : Array Int) (k : Nat) : Nat :=
  (r.getD k 0 % modQ).toNat

@[inline] def nttNoble (schedule : List Butterfly) (v : Nat → Nat) : Nat → Nat :=
  nttRead (nttNobleArray schedule v)

@[inline] def nttEvm (schedule : List Butterfly) (v : Nat → Nat) : Nat → Nat :=
  nttRead (nttEvmArray schedule v)

/-- Equivalent inputs may use different nonnegative representatives. -/
theorem ntt_residue_eq (schedule : List Butterfly) (v w : Nat → Nat)
    (h : ∀ i, v i % q = w i % q) : nttEvm schedule v = nttNoble schedule w := by
  have he : vectorEq (nttStart schedule v) (nttStart schedule w) := by
    constructor
    · simp only [nttStart, Array.size_ofFn]
    · intro i
      simp only [nttStart, Array.getD_eq_getD_getElem?, Array.getElem?_ofFn]
      split
      · exact (Int.natCast_emod (v i) q).symm.trans
          ((congrArg Int.ofNat (h i)).trans (Int.natCast_emod (w i) q))
      · rfl
  funext k
  exact congrArg Int.toNat ((schedule_eq schedule _ _ he).2 k)

/-- The arithmetic refinement is uniform in the schedule. Proving that a
    particular bytecode image implements that schedule requires an additional
    argument about its packed operations and twiddle constants. -/
theorem ntt_eq (schedule : List Butterfly) (v : Nat → Nat) :
    nttEvm schedule v = nttNoble schedule v := by
  exact ntt_residue_eq schedule v v (fun _ => rfl)

theorem inverse_scale : (256 * 8347681) % q = 1 := by decide

/-! Packed matrix lanes. The generator aligns a pair of A coefficients
    and a pair of ẑ coefficients at bit offsets 0 and 64. One MUL forms
    two matching products separated by a discarded cross term. -/

/-- The two pairs of coefficients at positions 0 and 2, or 1 and 3. -/
structure DotPair where
  lo : Nat × Nat
  hi : Nat × Nat

def DotPair.canonical (x : DotPair) : Prop :=
  x.lo.1 < q ∧ x.lo.2 < q ∧ x.hi.1 < q ∧ x.hi.2 < q

private abbrev radix : Nat := 2^64

def DotPair.product (x : DotPair) : Nat :=
  (x.lo.1 + radix * x.hi.1) * (x.lo.2 + radix * x.hi.2)

private def crossTerm (x : DotPair) : Nat :=
  x.lo.1 * x.hi.2 + x.hi.1 * x.lo.2

private def packed3 (a b c : Nat) : Nat := a + radix * b + (radix * radix) * c

private theorem product_split (x : DotPair) :
    x.product = packed3 (x.lo.1*x.lo.2) (crossTerm x) (x.hi.1*x.hi.2) := by
  unfold DotPair.product packed3 crossTerm
  simp only [Nat.add_mul, Nat.mul_add]
  ac_rfl

private def packedSum : List DotPair → Nat
  | [] => 0
  | x :: xs => x.product + packedSum xs

private def crossSum : List DotPair → Nat
  | [] => 0
  | x :: xs => crossTerm x + crossSum xs

private theorem sum_split (xs : List DotPair) :
    packedSum xs = packed3 (sumProducts (xs.map DotPair.lo)) (crossSum xs)
                           (sumProducts (xs.map DotPair.hi)) := by
  induction xs with
  | nil => simp [packedSum, packed3, sumProducts, crossSum]
  | cons x xs ih =>
    rw [packedSum, product_split, ih, crossSum]
    simp only [List.map_cons, sumProducts, packed3, Nat.mul_add]
    ac_rfl

private abbrev prodMax : Nat := (q-1)*(q-1)
private theorem product_bounds (x : DotPair) (h : x.canonical) :
    x.lo.1*x.lo.2 ≤ prodMax ∧ x.hi.1*x.hi.2 ≤ prodMax ∧ crossTerm x ≤ 2*prodMax := by
  obtain ⟨hl,hr,hu,hv⟩ := h
  have b : ∀ a b : Nat, a < q → b < q → a*b ≤ prodMax := by
    intro a b ha hb
    exact Nat.mul_le_mul (by omega : a ≤ q-1) (by omega : b ≤ q-1)
  exact ⟨b _ _ hl hr, b _ _ hu hv,
    by rw [Nat.two_mul]; exact Nat.add_le_add (b _ _ hl hv) (b _ _ hu hr)⟩

private theorem sum_bounds (xs : List DotPair) (h : ∀ x ∈ xs, x.canonical) :
    sumProducts (xs.map DotPair.lo) ≤ xs.length * prodMax ∧
    sumProducts (xs.map DotPair.hi) ≤ xs.length * prodMax ∧
    crossSum xs ≤ xs.length * (2*prodMax) := by
  induction xs with
  | nil => simp [sumProducts, crossSum]
  | cons x xs ih =>
    obtain ⟨h0,h1,h2⟩ := product_bounds x (h x (by simp))
    obtain ⟨e0,e1,e2⟩ := ih (fun y hy => h y (by simp [hy]))
    simp only [List.map_cons, sumProducts, crossSum, List.length_cons, Nat.succ_mul]
    exact ⟨by rw [Nat.add_comm]; exact Nat.add_le_add e0 h0,
      by rw [Nat.add_comm]; exact Nat.add_le_add e1 h1,
      by rw [Nat.add_comm]; exact Nat.add_le_add e2 h2⟩

private def dotRaw (terms : List (Nat × Nat)) (c t : Nat) :=
  dotOffset - c*t + sumProducts terms

private def crossRaw (xs : List DotPair) (z : DotPair) :=
  2^48 - crossTerm z + crossSum xs

/-- Literal _DOFFE is the three-lane offset used by the generated EVM code. -/
def packedDotOffset : Nat :=
  0x000000000000000000003ff000800000000100000000000000003ff000800000

private theorem offset_spec : packedDotOffset = packed3 dotOffset (2^48) dotOffset := by
  decide

/-- The subtracted product fits entirely beneath the offset in each lane. -/
theorem packed_sub_fits (z : DotPair) (hz : z.canonical) :
    z.lo.1 * z.lo.2 ≤ dotOffset ∧ z.hi.1 * z.hi.2 ≤ dotOffset ∧
    crossTerm z ≤ 2^48 ∧ z.product ≤ packedDotOffset := by
  obtain ⟨h0,h1,h2⟩ := product_bounds z hz
  rw [product_split, offset_spec]
  unfold packed3 radix dotOffset prodMax q at *
  omega

/-- Every partial accumulation is covered, for each number of columns up to
    seven. Wanted lanes fit below the subtraction bias of the first inverse
    layer. The cross lane cannot propagate into the high wanted lane. -/
theorem packed_bounds (p : Level) (xs : List DotPair) (z : DotPair)
    (hlen : xs.length ≤ p.l) (hxs : ∀ x ∈ xs, x.canonical) :
    dotRaw (xs.map DotPair.lo) z.lo.1 z.lo.2 < q * 2^26 ∧
    dotRaw (xs.map DotPair.hi) z.hi.1 z.hi.2 < q * 2^26 ∧
    crossRaw xs z < 2^51 := by
  have hl := (p.widths).2.2.1
  obtain ⟨h0,h1,h2⟩ := sum_bounds xs hxs
  unfold dotRaw crossRaw dotOffset
  unfold prodMax q at *
  omega

private def packedStep (acc : Nat) (x : DotPair) : Nat :=
  (acc + (x.product % 2^256)) % 2^256

/-- Each multiplication, subtraction and addition uses EVM word arithmetic. -/
def packedDot (xs : List DotPair) (z : DotPair) : Nat :=
  let init := (packedDotOffset + 2^256 - (z.product % 2^256)) % 2^256
  xs.foldl packedStep init

private theorem packed_fold (xs : List DotPair) (init : Nat) (hi : init < 2^256) :
    xs.foldl packedStep init = (init + packedSum xs) % 2^256 := by
  induction xs generalizing init with
  | nil => simp [packedSum, Nat.mod_eq_of_lt hi]
  | cons x xs ih =>
    rw [List.foldl_cons, ih _ (show packedStep init x < 2^256 from Nat.mod_lt _ (by decide))]
    unfold packedStep
    rw [packedSum, Nat.mod_add_mod, ← Nat.mod_add_mod (init + x.product % 2^256),
        Nat.add_mod_mod, Nat.mod_add_mod, Nat.add_assoc]

private theorem packed_no_wrap (p : Level) (xs : List DotPair) (z : DotPair)
    (hlen : xs.length ≤ p.l) (hxs : ∀ x ∈ xs, x.canonical) (hz : z.canonical) :
    packedDotOffset - z.product + packedSum xs < 2^256 ∧
    packedDot xs z = packed3 (dotRaw (xs.map DotPair.lo) z.lo.1 z.lo.2)
      (crossRaw xs z) (dotRaw (xs.map DotPair.hi) z.hi.1 z.hi.2) := by
  obtain ⟨h0,h1,h2,h3⟩ := packed_sub_fits z hz
  obtain ⟨e0,e1,e2⟩ := packed_bounds p xs z hlen hxs
  have he : packedDotOffset - z.product + packedSum xs =
      packed3 (dotRaw (xs.map DotPair.lo) z.lo.1 z.lo.2) (crossRaw xs z)
        (dotRaw (xs.map DotPair.hi) z.hi.1 z.hi.2) := by
    rw [offset_spec, product_split, sum_split]
    unfold packed3 radix dotRaw crossRaw
    omega
  have fits : packedDotOffset - z.product + packedSum xs < 2^256 := by
    rw [he]
    unfold packed3 radix q at *
    omega
  have hi : packedDotOffset - z.product < 2^256 := by omega
  have hinit : (packedDotOffset + 2^256 - z.product % 2^256) % 2^256 =
      packedDotOffset - z.product := by omega
  unfold packedDot
  rw [hinit, packed_fold _ _ hi, Nat.mod_eq_of_lt fits]
  exact ⟨fits, he⟩

private theorem dotRaw_eq (terms : List (Nat × Nat)) (c t : Nat) (h : c * t ≤ dotOffset) :
    dotRaw terms c t % q = dotNoble terms c t := by
  rw [← dot_eq]
  unfold dotEvm dotRaw
  rw [← Int.ofNat_sub h, ← Int.natCast_add, ← Int.natCast_emod, Int.toNat_natCast]

/-- Masking the two retained 64-bit coefficients at 0 and 128 bits and
    reducing them recovers the two independent Noble matrix products. -/
theorem packedDot_eq (p : Level) (xs : List DotPair) (z : DotPair)
    (hlen : xs.length ≤ p.l) (hxs : ∀ x ∈ xs, x.canonical) (hz : z.canonical) :
    (packedDot xs z % 2^64) % q = dotNoble (xs.map DotPair.lo) z.lo.1 z.lo.2 ∧
    (packedDot xs z / 2^128 % 2^64) % q = dotNoble (xs.map DotPair.hi) z.hi.1 z.hi.2 := by
  obtain ⟨h0,h1,_⟩ := packed_sub_fits z hz
  obtain ⟨e0,e1,e2⟩ := packed_bounds p xs z hlen hxs
  rw [(packed_no_wrap p xs z hlen hxs hz).2, ← dotRaw_eq _ _ _ h0, ← dotRaw_eq _ _ _ h1]
  unfold packed3 radix
  unfold q at e0 e1
  constructor <;> congr 1 <;> omega

/-! Public interface to the butterflies of the Noble model, used by the
    FIPS 204 refinement of `MLDSA/Nist`. -/

/-- One butterfly of the Noble schedule on an integer array. -/
def nobleStep (v : Array Int) (s : Butterfly) : Array Int := updatePair noblePair v s

theorem nobleStep_forward (v : Array Int) (s : Butterfly) (h : s.inverse = false) :
    nobleStep v s =
      (v.setIfInBounds s.i
        ((v.getD s.i 0 + (v.getD s.j 0 * (s.twiddle : Int)) % (q : Int)) % (q : Int))).setIfInBounds
        s.j ((v.getD s.i 0 - (v.getD s.j 0 * (s.twiddle : Int)) % (q : Int)) % (q : Int)) := by
  simp only [nobleStep, updatePair, noblePair, h, Bool.false_eq_true, if_false]

theorem nobleStep_inverse (v : Array Int) (s : Butterfly) (h : s.inverse = true) :
    nobleStep v s =
      (v.setIfInBounds s.i ((v.getD s.j 0 + v.getD s.i 0) % (q : Int))).setIfInBounds s.j
        (((v.getD s.j 0 - v.getD s.i 0) % (q : Int) * ((q : Int) - (s.twiddle : Int)))
          % (q : Int)) := by
  simp only [nobleStep, updatePair, noblePair, h, if_true]

theorem nttNobleArray_def (sch : List Butterfly) (v : Nat → Nat) :
    nttNobleArray sch v = sch.foldl nobleStep
      (Array.ofFn (fun i : Fin (sch.foldl (fun size s => max size (max s.i s.j + 1)) 256) =>
        (v i : Int))) := rfl

theorem dotNoble_def (terms : List (Nat × Nat)) (c t : Nat) :
    dotNoble terms c t =
      ((((terms.foldl (fun acc ab => (acc + (ab.1 * ab.2) % q) % q) 0 : Nat) : Int)
        - ((c * t) % q : Nat)) % (q : Int)).toNat := rfl

end MLDSA

/-! Public interface to the lazy schedule, used by the key-specific refinement. -/
namespace MLDSA

/-- One lazy butterfly on an integer array. -/
def lazyStep (v : Array Int) (s : Butterfly) : Array Int := updatePair lazyPair v s

theorem nttEvmArray_def (sch : List Butterfly) (v : Nat → Nat) :
    nttEvmArray sch v = sch.foldl lazyStep
      (Array.ofFn (fun i : Fin (sch.foldl (fun size s => max size (max s.i s.j + 1)) 256) =>
        (v i : Int))) := rfl

theorem lazyStep_size (v : Array Int) (s : Butterfly) : (lazyStep v s).size = v.size := by
  simp [lazyStep, updatePair]

theorem lazyStep_get (v : Array Int) (s : Butterfly) (k : Nat) (hi : s.i < v.size)
    (hj : s.j < v.size) (hinv : s.inverse = true) :
    (lazyStep v s).getD k 0 =
      if s.j = k then (v.getD s.i 0 - v.getD s.j 0) * (s.twiddle : Int)
      else if s.i = k then v.getD s.i 0 + v.getD s.j 0 else v.getD k 0 := by
  simp only [lazyStep, updatePair, lazyPair, hinv, if_true, Array.getD_eq_getD_getElem?,
    Array.getElem?_setIfInBounds, Array.size_setIfInBounds, hi, hj]
  by_cases a : s.j = k
  · simp [a]
  · by_cases b : s.i = k <;> simp [a, b]

theorem lazyStep_get_fwd (v : Array Int) (s : Butterfly) (k : Nat) (hi : s.i < v.size)
    (hj : s.j < v.size) (hinv : s.inverse = false) :
    (lazyStep v s).getD k 0 =
      if s.j = k then v.getD s.i 0 - v.getD s.j 0 * (s.twiddle : Int)
      else if s.i = k then v.getD s.i 0 + v.getD s.j 0 * (s.twiddle : Int) else v.getD k 0 := by
  simp only [lazyStep, updatePair, lazyPair, hinv, Bool.false_eq_true, if_false,
    Array.getD_eq_getD_getElem?, Array.getElem?_setIfInBounds, Array.size_setIfInBounds, hi, hj]
  by_cases a : s.j = k
  · simp [a]
  · by_cases b : s.i = k <;> simp [a, b]

theorem nttEvmArray_def' (sch : List Butterfly) (v : Nat → Nat) :
    nttEvmArray sch v = sch.foldl lazyStep
      (Array.ofFn (fun i : Fin (sch.foldl (fun size s => max size (max s.i s.j + 1)) 256) =>
        (v i : Int))) := rfl

theorem fold_residue (steps : List Butterfly) (x a : Array Int) (hs : x.size = a.size)
    (h : ∀ i, x.getD i 0 % (q : Int) = a.getD i 0 % (q : Int)) (i : Nat) :
    (steps.foldl lazyStep x).getD i 0 % (q : Int) = (steps.foldl lazyStep a).getD i 0 % (q : Int) :=
  ((schedule_eq steps x a ⟨hs, h⟩).2 i).trans
    ((schedule_eq steps a a ⟨rfl, fun _ => rfl⟩).2 i).symm

/-- The matrix product with its challenge term, for five columns. -/
theorem dotEvm_cong (a z : Nat → Nat) (c t : Nat) :
    ((dotEvm ((List.range 5).map fun j => (a j, z j)) c t : Nat) : Int) % (q : Int) =
      (((a 0*z 0 + a 1*z 1 + a 2*z 2 + a 3*z 3 + a 4*z 4 : Nat) : Int) - (t : Int) * c) % (q : Int) := by
  unfold dotEvm
  simp only [List.range, List.range.loop, List.map, sumProducts]
  rw [Int.toNat_of_nonneg (Int.emod_nonneg _ (by decide)), Int.emod_emod_of_dvd _ (Int.dvd_refl _)]
  unfold dotOffset q
  simp only [Int.natCast_add, Int.natCast_mul, Int.natCast_pow, Int.natCast_zero]
  rw [Int.mul_comm (c : Int) (t : Int)]
  omega

end MLDSA

namespace MLDSA
theorem nttRead_lt (r : Array Int) (k : Nat) : nttRead r k < q := by
  unfold nttRead modQ
  have h := Int.emod_lt_of_pos (r.getD k 0) (show (0 : Int) < (q : Int) by decide)
  have h0 := Int.emod_nonneg (r.getD k 0) (show (q : Int) ≠ 0 by decide)
  omega
end MLDSA
