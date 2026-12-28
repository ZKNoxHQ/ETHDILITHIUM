/-!
# What the documents share

Strings of bits and bytes, the two orders in which documents number bits and bytes, and the few
operations that every document uses. A string of any length is a `List`. A string whose length the text
fixes is a `Vector`, which can stand wherever a list is expected. An `n`-bit number is a `BitVec n`.
-/
namespace Standards

abbrev Bits := List Bool
abbrev Byte := BitVec 8
abbrev Bytes := List Byte

variable {α : Type} {n : Nat}

/-- The bits are written `0` and `1`. -/
scoped instance : OfNat Bool 0 := ⟨false⟩
scoped instance : OfNat Bool 1 := ⟨true⟩

scoped instance : CoeOut (Vector α n) (List α) := ⟨Vector.toList⟩

/-- `0^s`. -/
abbrev zeros (s : Nat) : Vector Bool s := .replicate s 0

/-- `X ^^^ Y`, the exclusive or of two strings of one length. -/
scoped instance : XorOp (Vector Bool n) := ⟨Vector.zipWith (· ^^ ·)⟩
scoped instance : XorOp (Vector Byte n) := ⟨Vector.zipWith (· ^^^ ·)⟩

/-- Proves a bound on an index or a length from the hypotheses in scope. -/
macro "bound" : tactic =>
  `(tactic| first | assumption | omega | (simp +zetaDelta; done) | (simp +zetaDelta at *; omega) | grind)

/-- The result of an algorithm with a loop that the text does not bound, where `none` means that it never ends. -/
abbrev IfEnds := Option

/-- An output of a random bit generator, where `none` is its failure. -/
abbrev RBG (n : Nat) := Option (Vector Byte n)

/-! ## Integers -/

/-- `m mod n`: the `r` with `0 ≤ r < n` such that `m - r` is a multiple of `n`, for any integer `m`. -/
def mod (m : Int) (n : Nat) [NeZero n] : Fin n :=
  ⟨(m % n).toNat, by have := NeZero.ne n; have := Int.emod_lt_of_pos m (b := n); omega⟩

@[inherit_doc] scoped infixl:70 " mod " => mod

/-- `⌈m / n⌉`. -/
def ceilDiv (m n : Nat) [NeZero n] : Nat := (m + (n - 1)) / n

theorem le_ceilDiv_mul (m n : Nat) [NeZero n] : m ≤ ceilDiv m n * n := by
  have := Nat.lt_div_mul_add (a := m + (n - 1)) (Nat.pos_of_neZero n); unfold ceilDiv; omega

theorem ceilDiv_le {m n k : Nat} [NeZero n] (h : m ≤ k * n) : ceilDiv m n ≤ k := by
  have := Nat.pos_of_neZero n
  exact Nat.le_of_lt_succ ((Nat.div_lt_iff_lt_mul this).2 (by rw [Nat.succ_mul]; omega))

/-- The integers from `a` to `b`, both included, and none if `b < a`. A loop that indexes with its
variable runs over `List.finRange n` instead, whose elements carry their bound. -/
def fromTo (a b : Int) : List Int := (List.range (b + 1 - a).toNat).map fun i : Nat => a + i

/-- The natural numbers from `a` to `b`, both included, each with its bounds, for loops that index with them. -/
def between (a b : Nat) : List {i : Nat // a ≤ i ∧ i ≤ b} :=
  (List.finRange (b + 1 - a)).map fun i => ⟨a + i.val, by omega⟩

/-! ## Parts of strings -/

/-- The first `s` elements of a string that has at least `s`. -/
def first (s : Nat) (X : List α) (h : s ≤ X.length := by bound) : Vector α s :=
  ⟨(X.take s).toArray, by simp [h]⟩

/-- Block `i` of `X`, cut into blocks of length `r`. What follows the last whole block is in no block. -/
def block (r : Nat) (X : List α) (i : Fin (X.length / r)) : Vector α r :=
  first r (X.drop (r * i)) (by
    have := Nat.mul_le_mul_left r i.isLt; have := Nat.mul_div_le X.length r
    simp [Nat.mul_succ] at *; omega)

/-! ## Numbers, bits and bytes

`Msb` and `BE` put the most significant bit or byte first, `Lsb` and `LE` the least significant. A number
is given as a `BitVec`, so that the caller shows whether it fits (`BitVec.ofNatLT`) or is reduced
(`BitVec.ofNat`). -/

def natOfBitsLsb (X : Bits) : Nat := X.foldr (fun b n => b.toNat + 2 * n) 0
def natOfBitsMsb (X : Bits) : Nat := natOfBitsLsb X.reverse
def natOfBytesLE (X : Bytes) : Nat := X.foldr (fun b n => b.toNat + 256 * n) 0
def natOfBytesBE (X : Bytes) : Nat := natOfBytesLE X.reverse

def bitsLsb (x : BitVec n) : Vector Bool n := .ofFn fun i => x[i]
def bitsMsb (x : BitVec n) : Vector Bool n := (bitsLsb x).reverse
def bytesLE (x : BitVec (8 * n)) : Vector Byte n := .ofFn fun i => x.extractLsb' (8 * i) 8
def bytesBE (x : BitVec (8 * n)) : Vector Byte n := (bytesLE x).reverse

def bitsOfBytesLsb (X : Bytes) : Bits := X.flatMap fun b => bitsLsb b
def bitsOfBytesMsb (X : Bytes) : Bits := X.flatMap fun b => bitsMsb b

@[simp] theorem length_bitsOfBytesLsb (X : Bytes) : (bitsOfBytesLsb X).length = 8 * X.length := by
  induction X <;> simp_all [bitsOfBytesLsb] <;> omega
@[simp] theorem length_bitsOfBytesMsb (X : Bytes) : (bitsOfBytesMsb X).length = 8 * X.length := by
  induction X <;> simp_all [bitsOfBytesMsb] <;> omega

def bytesOfBitsLsb (X : Vector Bool (8 * n)) : Vector Byte n :=
  .ofFn fun i => .ofNat 8 (natOfBitsLsb (Vector.ofFn fun j : Fin 8 => X[8 * i.val + j]))
def bytesOfBitsMsb (X : Vector Bool (8 * n)) : Vector Byte n :=
  .ofFn fun i => .ofNat 8 (natOfBitsMsb (Vector.ofFn fun j : Fin 8 => X[8 * i.val + j]))

/-! ## Hash functions -/

/-- A hash function on bytes, as the documents that build on one take it: blocks of `B` bytes, outputs of `L`
bytes, and messages of fewer than `max` bytes. A function without a limit gives a `Hash` for every `max`. -/
structure Hash where
  B : Nat
  L : Nat
  max : Nat
  hash : (M : Bytes) → (h : M.length < max := by bound) → Vector Byte L
  sizes : 0 < L ∧ L ≤ B ∧ B + L < max

instance : CoeFun Hash fun H => (M : Bytes) → M.length < H.max → Vector Byte H.L := ⟨@Hash.hash⟩

/-- A hash function on bits, applied to bytes. -/
abbrev Hash.ofBitsLsb (B L max : Nat) (H : (M : Bits) → M.length < 8 * max → Vector Bool (8 * L))
    (sizes : 0 < L ∧ L ≤ B ∧ B + L < max := by decide) : Hash :=
  ⟨B, L, max, fun M h => bytesOfBitsLsb (H (bitsOfBytesLsb M) (by bound)), sizes⟩
abbrev Hash.ofBitsMsb (B L max : Nat) (H : (M : Bits) → M.length < 8 * max → Vector Bool (8 * L))
    (sizes : 0 < L ∧ L ≤ B ∧ B + L < max := by decide) : Hash :=
  ⟨B, L, max, fun M h => bytesOfBitsMsb (H (bitsOfBytesMsb M) (by bound)), sizes⟩

end Standards
