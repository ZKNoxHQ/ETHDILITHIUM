import Standards.Fips180.Fast
import Standards.Fips202.Functions
import Standards.Pseudocode

/-!
# FIPS 204, Module-Lattice-Based Digital Signature Standard (August 2024)

The sections are in the order 2, 3.7, 4, 7, 6, 5, A, so that each function is defined before it is called. In the
notation of 2.3, `a || b` is `a ++ b`, `⌊x / y⌋` is `x / y`, and `⊥` is `none`. The letters b, t, v and M with a
hat are written `bh`, `th`, `vh` and `Mh`, c and w with a tilde are `ctilde` and `wtilde`, and λ is `lam`.
Polynomials and vectors are added, subtracted and negated with Lean's operations on vectors, entry by entry. An
array that the text fills without an initial value starts as zeros. An algorithm that draws random bytes takes
them as an argument of type `RBG`.
-/
namespace Standards.Fips204

/-! ## 2 Symbols and notation -/

/-- 2.3. -/
abbrev q : Nat := 8380417

/-- 2.3: `𝔹^ℓ`. -/
abbrev 𝔹 (ℓ : Nat) := Vector Byte ℓ

/-- 2.3: `ℤ_m`. -/
abbrev Z (m : Nat) := Fin m

/-- 2.3: the coefficients of elements of `R`, `R_q` and `R_2`, and the entries of elements of `T_q`. -/
abbrev R := Vector Int 256
abbrev Rq := Vector (Z q) 256
abbrev R₂ := Vector Bool 256
abbrev Tq := Vector (Z q) 256

/-- 2.3: `[a, b]`. -/
abbrev Range (a b : Int) := {x : Int // a ≤ x ∧ x ≤ b}

/-- 2.3: the coefficients of `w` are all in `[a, b]`. -/
abbrev Within (a b : Int) (w : R) : Prop := ∀ i : Fin 256, a ≤ w[i] ∧ w[i] ≤ b

/-- 2.3. -/
def bitlen (a : Nat) : Nat := a.log2 + 1

/-- 2.3: `m mod± α`. -/
def modPM (m : Int) (α : Nat) [NeZero α] : Int :=
  let r := (m mod α).val
  if r ≤ α / 2 then r else r - α

@[inherit_doc] scoped infixl:70 " mod± " => modPM

theorem modPM_spec (m : Int) (α : Nat) [NeZero α] :
    -α < 2 * (m mod± α) ∧ 2 * (m mod± α) ≤ α ∧ (α : Int) ∣ m - m mod± α := by
  have := Int.emod_nonneg m (b := α) (by simpa using NeZero.ne α)
  have := Int.emod_lt_of_pos m (b := α) (by simpa using Nat.pos_of_neZero α)
  have := Int.dvd_sub_self_of_emod_eq (a := m) (b := α) rfl
  simp only [modPM, Standards.mod, Int.toNat_of_nonneg, *]
  split
  · exact ⟨by omega, by omega, Int.dvd_neg.1 (by rwa [Int.neg_sub])⟩
  · refine ⟨by omega, by omega, ?_⟩
    rw [show m - (m % α - α) = α - (m % α - m) by omega]; exact Int.dvd_sub (Int.dvd_refl _) this

/-- 2.3: the infinity norm. -/
class InfinityNorm (S : Type) where
  /-- `‖w‖∞`. -/
  norm : S → Nat

@[inherit_doc] scoped notation "‖" w "‖∞" => InfinityNorm.norm w

instance : InfinityNorm Int := ⟨Int.natAbs⟩
instance : InfinityNorm (Z q) := ⟨fun w => ‖w.val mod± q‖∞⟩
instance {S : Type} {m : Nat} [InfinityNorm S] : InfinityNorm (Vector S m) :=
  ⟨fun w => (w.map (‖·‖∞)).foldl max 0⟩

/-- 2.3: the type cast of a string to `S^a × S^b`. -/
def split {S : Type} {n : Nat} (a b : Nat) (y : Vector S n) (h : n = a + b := by bound) : Vector S a × Vector S b :=
  (slice y 0 a, slice y a n)

theorem parts_lt {m r : Nat} (i : Fin m) (j : Fin r) : i * r + j < m * r :=
  Nat.lt_of_lt_of_le (Nat.add_lt_add_left j.isLt _) (Nat.succ_mul .. ▸ Nat.mul_le_mul_right r i.isLt)

/-- 2.3: the type cast of a string to `(S^r)^m`. -/
def parts {S : Type} (m r : Nat) (y : Vector S (m * r)) : Vector (Vector S r) m :=
  .ofFn fun i => .ofFn fun j => y[i.val * r + j]'(parts_lt i j)

/-- 2.4.1: the type cast from `R` to `R_q`, and from `R^m` to `R_q^m`. -/
def R.cast (w : R) : Rq := w.map (· mod q)
def cast {m : Nat} (w : Vector R m) : Vector Rq m := w.map R.cast

/-! ## 3.7 Use of symmetric cryptography

The functions of FIPS 202 are the parameter `F`, whose default is the text of FIPS 202. -/

section
variable [F : Fips202.Functions]

/-- 3.7: the functions of FIPS 202 with byte strings as outputs. The length `d` of an output is given in bits. -/
def SHAKE128 (str : Bits) (d : Nat) {ℓ : Nat} (h : d = 8 * ℓ := by bound) : 𝔹 ℓ :=
  bytesOfBitsLsb ((F.SHAKE128 str d).cast h)
def SHAKE256 (str : Bits) (d : Nat) {ℓ : Nat} (h : d = 8 * ℓ := by bound) : 𝔹 ℓ :=
  bytesOfBitsLsb ((F.SHAKE256 str d).cast h)

/-- 3.7: H on a bit string, and H and G on byte strings. -/
def H.bits (str : Bits) (ℓ : Nat) : 𝔹 ℓ := SHAKE256 str (8 * ℓ)
def H (str : Bytes) (ℓ : Nat) : 𝔹 ℓ := SHAKE256 (bitsOfBytesLsb str) (8 * ℓ)
def G (str : Bytes) (ℓ : Nat) : 𝔹 ℓ := SHAKE128 (bitsOfBytesLsb str) (8 * ℓ)

/-- 3.7: the type of H and G. -/
abbrev XOF := Bytes → (ℓ : Nat) → 𝔹 ℓ

/-- 3.7: a context of `X` in the absorbing phase holds what has been absorbed. -/
structure Absorbing (X : XOF) where
  str : Bytes

/-- 3.7: a context in the squeezing phase also holds the number of bytes extracted. -/
structure Squeezing (X : XOF) extends Absorbing X where
  extracted : Nat

instance {X : XOF} : Coe (Absorbing X) (Squeezing X) := ⟨fun ctx => ⟨ctx, 0⟩⟩

/-- 3.7: the incremental interface, defined by its equivalence to a single call. -/
def Init (X : XOF) : Absorbing X := ⟨[]⟩
def Absorb (X : XOF) (ctx : Absorbing X) (str : Bytes) : Absorbing X := ⟨ctx.str ++ str⟩
def Squeeze (X : XOF) (ctx : Squeezing X) (ℓ : Nat) : Squeezing X × 𝔹 ℓ :=
  ({ctx with extracted := ctx.extracted + ℓ}, (split ctx.extracted ℓ (X ctx.str (ctx.extracted + ℓ))).2)

/-- 3.7: the wrappers. -/
def H.Init := Fips204.Init H
def G.Init := Fips204.Init G
def H.Absorb := Fips204.Absorb H
def G.Absorb := Fips204.Absorb G
def H.Squeeze := Fips204.Squeeze H
def G.Squeeze := Fips204.Squeeze G
end

/-! ## 4 Parameter sets -/

/-- Table 1: the parameters that are the same in all sets. -/
abbrev ζ : Nat := 1753
abbrev d : Nat := 13

/-- Table 1: the other parameters, with the ranges that the algorithms rely on. -/
class ParameterSet where
  (τ lam γ₁ γ₂ k ℓ η ω : Nat)
  range : τ ≤ 64 ∧ 4 ∣ lam ∧ (γ₁ = 2 ^ 17 ∨ γ₁ = 2 ^ 19) ∧ (γ₂ = (q - 1) / 88 ∨ γ₂ = (q - 1) / 32) ∧
    (η = 2 ∨ η = 4) ∧ 0 < ω ∧ ω < 256 := by decide

export ParameterSet (τ lam γ₁ γ₂ k ℓ η ω)

/-- Table 1. -/
@[reducible] def ML_DSA_44 : ParameterSet :=
  {τ := 39, lam := 128, γ₁ := 2 ^ 17, γ₂ := (q - 1) / 88, k := 4, ℓ := 4, η := 2, ω := 80}
@[reducible] def ML_DSA_65 : ParameterSet :=
  {τ := 49, lam := 192, γ₁ := 2 ^ 19, γ₂ := (q - 1) / 32, k := 6, ℓ := 5, η := 4, ω := 55}
@[reducible] def ML_DSA_87 : ParameterSet :=
  {τ := 60, lam := 256, γ₁ := 2 ^ 19, γ₂ := (q - 1) / 32, k := 8, ℓ := 7, η := 2, ω := 75}

/-- 3.6.1: the required strength of the random bit generator for `ξ`, in bits. -/
def ML_DSA_44.strength : Nat := 128
def ML_DSA_65.strength : Nat := 192
def ML_DSA_87.strength : Nat := 256

variable [P : ParameterSet]

/-- Table 1. -/
def β : Nat := τ * η

instance : NeZero (2 * γ₂) := ⟨by have := P.range; simp only [q] at this; omega⟩
instance : NeZero ((q - 1) / (2 * γ₂)) := ⟨by rcases P.range.2.2.2.1 with h | h <;> rw [h] <;> decide⟩
instance : Zero (Range (-η) η) := ⟨0, by omega⟩

theorem bitlen_γ₁ : bitlen (γ₁ - 1 + γ₁) = 1 + bitlen (γ₁ - 1) := by
  rcases P.range.2.2.1 with h | h <;> rw [h] <;> decide +kernel

/-- 5: the keys and signatures of Algorithms 1 to 8. -/
abbrev PublicKey := 𝔹 (32 + 32 * k * (bitlen (q - 1) - d))
abbrev PrivateKey := 𝔹 (32 + 32 + 64 + 32 * ((ℓ + k) * bitlen (2 * η) + d * k))
abbrev Signature := 𝔹 (lam / 4 + ℓ * 32 * (1 + bitlen (γ₁ - 1)) + ω + k)

/-! ## 7.1 Conversion between data types -/

section
omit P

/-- Algorithm 9. -/
def IntegerToBits (x α : Nat) : Vector Bool α := Id.run do
  let mut y := zeros α
  -- 1.
  let mut x' := x
  -- 2., 5.
  for i in List.finRange α do
    -- 3.
    y := y.set i (x' % 2 = 1)
    -- 4.
    x' := x' / 2
  -- 6.
  return y

/-- Algorithm 10. -/
def BitsToInteger {α : Nat} (y : Vector Bool α) : Nat := Id.run do
  -- 1.
  let mut x := 0
  -- 2., 4.
  for ⟨i, _⟩ in between 1 α do
    -- 3.
    x := 2 * x + y[α - i].toNat
  -- 5.
  return x

/-- Algorithm 11. -/
def IntegerToBytes (x α : Nat) : 𝔹 α := Id.run do
  let mut y : 𝔹 α := 0
  -- 1.
  let mut x' := x
  -- 2., 5.
  for i in List.finRange α do
    -- 3.
    y := y.set i (.ofFin (x' mod 256))
    -- 4.
    x' := x' / 256
  -- 6.
  return y

/-- Algorithm 12. -/
def BitsToBytes {α : Nat} (y : Vector Bool α) : 𝔹 (ceilDiv α 8) := Id.run do
  -- 1.
  let mut z : 𝔹 (ceilDiv α 8) := 0
  -- 2., 4.
  for i in List.finRange α do
    have : i / 8 < ceilDiv α 8 := by unfold ceilDiv; omega
    -- 3.
    z := z.set (i / 8) (z[i.val / 8] + (y[i].toNat * 2 ^ (i.val % 8) : Nat))
  -- 5.
  return z

/-- Algorithm 13. -/
def BytesToBits (z : Bytes) : Vector Bool (8 * z.length) := Id.run do
  let α := z.length
  let mut y := zeros (8 * α)
  -- 1.
  let mut z' := first α z
  -- 2., 7.
  for i in List.finRange α do
    -- 3., 6.
    for j in List.finRange 8 do
      -- 4.
      y := y.set (8 * i + j) (z'[i] % 2 = 1)
      -- 5.
      z' := z'.set i (z'[i] / 2)
  -- 8.
  return y

/-- Algorithm 14. -/
def CoeffFromThreeBytes (b₀ b₁ b₂ : Byte) : Option (Z q) := Id.run do
  -- 1.
  let mut b₂' := b₂.toNat
  -- 2., 4.
  if b₂' > 127 then
    -- 3.
    b₂' := b₂' - 128
  -- 5.
  let z := 2 ^ 16 * b₂' + 2 ^ 8 * b₁.toNat + b₀.toNat
  -- 6.
  if h : z < q then return some ⟨z, h⟩
  -- 7., 8.
  else return none
end

/-- Algorithm 15. -/
def CoeffFromHalfByte (b : Fin 16) : Option (Range (-η) η) :=
  -- 1.
  if h : η = 2 ∧ b < 15 then some ⟨2 - b.val % 5, by omega⟩
  -- 2., 6.
  else
    -- 3.
    if h : η = 4 ∧ b < 9 then some ⟨4 - b.val, by omega⟩
    -- 4., 5.
    else none

section
omit P

/-- Algorithm 16. -/
def SimpleBitPack (w : R) (b : Nat) (_ : Within 0 b w := by bound) : 𝔹 (32 * bitlen b) :=
  -- 1., 2., 3., 4.
  let z := w.flatMap fun wᵢ => IntegerToBits wᵢ.toNat (bitlen b)
  -- 5.
  (BitsToBytes z).cast (by unfold ceilDiv; omega)

/-- Algorithm 17. -/
def BitPack (w : R) (a b : Nat) (_ : Within (-a) b w := by bound) : 𝔹 (32 * bitlen (a + b)) :=
  -- 1., 2., 3., 4.
  let z := w.flatMap fun wᵢ => IntegerToBits (b - wᵢ).toNat (bitlen (a + b))
  -- 5.
  (BitsToBytes z).cast (by unfold ceilDiv; omega)

theorem bit_lt {c : Nat} (v : 𝔹 (32 * c)) (i : Fin 256) (j : Fin c) : i * c + j < 8 * v.toList.length := by
  have := parts_lt i j; rw [Vector.length_toList]; omega

/-- Algorithm 18. -/
def SimpleBitUnpack (b : Nat) (v : 𝔹 (32 * bitlen b)) : R :=
  -- 1.
  let c := bitlen b
  -- 2.
  let z := BytesToBits v
  -- 3., 4., 5., 6.
  .ofFn fun i => BitsToInteger (.ofFn fun j : Fin c => z[i.val * c + j]'(bit_lt v i j))

/-- Algorithm 19. -/
def BitUnpack (a b : Nat) (v : 𝔹 (32 * bitlen (a + b))) : R :=
  -- 1.
  let c := bitlen (a + b)
  -- 2.
  let z := BytesToBits v
  -- 3., 4., 5., 6.
  .ofFn fun i => b - BitsToInteger (.ofFn fun j : Fin c => z[i.val * c + j]'(bit_lt v i j))

/-- 7.1: the total number of coefficients that are equal to 1. -/
def ones {k : Nat} (h : Vector R₂ k) : Nat := (h.map (·.count 1)).sum
end

/-- Algorithm 20. -/
def HintBitPack (h : Vector R₂ k) (_ : ones h ≤ ω := by bound) : 𝔹 (ω + k) := Id.run do
  -- 1.
  let mut y : 𝔹 (ω + k) := 0
  -- 2.
  let mut Index := 0
  -- 3., 11.
  for i in List.finRange k do
    -- 4., 9.
    for j in List.finRange 256 do
      -- 5., 8.
      if h[i][j] ≠ 0 then
        -- 6.
        y := y.setIfInBounds Index (.ofFin j)
        -- 7.
        Index := Index + 1
    -- 10.
    y := y.set (ω + i) (.ofNat 8 Index)
  -- 12.
  return y

/-- Algorithm 21, steps 7 to 14. The loop ends because `Index` grows. -/
def HintBitUnpack.while (y : 𝔹 (ω + k)) (i : Fin k) (hy : y[ω + i.val].toNat ≤ ω) (First : Nat)
    (h : Vector R₂ k) (Index : Nat) : Option (Vector R₂ k × Nat) :=
  -- 7., 14.
  if _ : Index < y[ω + i.val].toNat then
    -- 8., 9., 10., 11.
    if Index > First ∧ y[Index - 1].toNat ≥ y[Index].toNat then none else
    -- 12.
    let h := h.set i (h[i].set y[Index].toNat 1)
    -- 13.
    HintBitUnpack.while y i hy First h (Index + 1)
  else some (h, Index)
termination_by y[ω + i.val].toNat - Index

/-- Algorithm 21. -/
def HintBitUnpack (y : 𝔹 (ω + k)) : Option (Vector R₂ k) := do
  have := P.range
  -- 1.
  let mut h : Vector R₂ k := 0
  -- 2.
  let mut Index := 0
  -- 3., 15.
  for i in List.finRange k do
    -- 4., 5.
    if hy : y[ω + i.val].toNat < Index ∨ y[ω + i.val].toNat > ω then none else
    -- 6.
    let First := Index
    (h, Index) ← HintBitUnpack.while y i (by omega) First h Index
  -- 16., 19.
  for ⟨i, _⟩ in between Index (ω - 1) do
    -- 17., 18.
    if y[i] ≠ 0 then none
  -- 20.
  return h

/-! ## 7.2 Encodings of ML-DSA keys and signatures -/

/-- Algorithm 22. -/
def pkEncode (ρ : 𝔹 32) (t₁ : Vector R k)
    (h : ∀ i : Fin k, Within 0 (2 ^ (bitlen (q - 1) - d) - 1 : Nat) t₁[i] := by bound) : PublicKey :=
  -- 1., 2., 3., 4., 5.
  (ρ ++ (Vector.ofFn fun i => SimpleBitPack t₁[i] (2 ^ (bitlen (q - 1) - d) - 1) (h i)).flatten).cast
    (by show 32 + k * 320 = 32 + 32 * k * 10; omega)

/-- Algorithm 23. -/
def pkDecode (pk : PublicKey) : 𝔹 32 × Vector R k :=
  -- 1.
  let (ρ, z) := split 32 (k * (32 * (bitlen (q - 1) - d))) pk
  let z := parts k _ z
  -- 2., 3., 4.
  let t₁ := .ofFn fun i => SimpleBitUnpack (2 ^ (bitlen (q - 1) - d) - 1) z[i]
  -- 5.
  (ρ, t₁)

theorem sk_length : 32 + 32 + 64 + 32 * ((ℓ + k) * bitlen (2 * η) + d * k) =
    32 + 32 + 64 + ℓ * (32 * bitlen (η + η)) + k * (32 * bitlen (η + η)) + k * (32 * d) := by
  rw [← Nat.two_mul]; grind

/-- Algorithm 24. -/
def skEncode (ρ K : 𝔹 32) (tr : 𝔹 64) (s₁ : Vector R ℓ) (s₂ t₀ : Vector R k)
    (h : (∀ i : Fin ℓ, Within (-η) η s₁[i]) ∧ (∀ i : Fin k, Within (-η) η s₂[i]) ∧
      ∀ i : Fin k, Within (-2 ^ (d - 1) + 1) (2 ^ (d - 1)) t₀[i] := by bound) : PrivateKey :=
  -- 1.
  let sk := ρ ++ K ++ tr
  -- 2., 3., 4.
  let sk := sk ++ (Vector.ofFn fun i => BitPack s₁[i] η η (h.1 i)).flatten
  -- 5., 6., 7.
  let sk := sk ++ (Vector.ofFn fun i => BitPack s₂[i] η η (h.2.1 i)).flatten
  -- 8., 9., 10.
  let sk := sk ++ (Vector.ofFn fun i => BitPack t₀[i] (2 ^ (d - 1) - 1) (2 ^ (d - 1)) (h.2.2 i)).flatten
  -- 11.
  sk.cast sk_length.symm

/-- Algorithm 25. -/
def skDecode (sk : PrivateKey) : 𝔹 32 × 𝔹 32 × 𝔹 64 × Vector R ℓ × Vector R k × Vector R k :=
  -- 1.
  let (sk, w) := split _ (k * (32 * d)) sk sk_length
  let (sk, z) := split _ (k * (32 * bitlen (η + η))) sk rfl
  let (sk, y) := split _ (ℓ * (32 * bitlen (η + η))) sk rfl
  let (sk, tr) := split (32 + 32) 64 sk
  let (ρ, K) := split 32 32 sk
  let (y, z, w) := (parts ℓ _ y, parts k _ z, parts k _ w)
  -- 2., 3., 4.
  let s₁ := .ofFn fun i => BitUnpack η η y[i]
  -- 5., 6., 7.
  let s₂ := .ofFn fun i => BitUnpack η η z[i]
  -- 8., 9., 10.
  let t₀ := .ofFn fun i => BitUnpack (2 ^ (d - 1) - 1) (2 ^ (d - 1)) w[i]
  -- 11.
  (ρ, K, tr, s₁, s₂, t₀)

theorem σ_length : lam / 4 + ℓ * 32 * (1 + bitlen (γ₁ - 1)) + ω + k =
    lam / 4 + ℓ * (32 * bitlen (γ₁ - 1 + γ₁)) + (ω + k) := by
  rw [bitlen_γ₁]; grind

/-- Algorithm 26. -/
def sigEncode (ctilde : 𝔹 (lam / 4)) (z : Vector R ℓ) (h : Vector R₂ k)
    (hz : (∀ i : Fin ℓ, Within (-(γ₁ - 1 : Nat)) γ₁ z[i]) ∧ ones h ≤ ω := by bound) : Signature :=
  -- 1.
  let σ := ctilde
  -- 2., 3., 4.
  let σ := σ ++ (Vector.ofFn fun i => BitPack z[i] (γ₁ - 1) γ₁ (hz.1 i)).flatten
  -- 5.
  let σ := σ ++ HintBitPack h hz.2
  -- 6.
  σ.cast σ_length.symm

/-- Algorithm 27. -/
def sigDecode (σ : Signature) : 𝔹 (lam / 4) × Vector R ℓ × Option (Vector R₂ k) :=
  -- 1.
  let (σ, y) := split _ (ω + k) σ σ_length
  let (ctilde, x) := split (lam / 4) (ℓ * (32 * bitlen (γ₁ - 1 + γ₁))) σ
  let x := parts ℓ _ x
  -- 2., 3., 4.
  let z := .ofFn fun i => BitUnpack (γ₁ - 1) γ₁ x[i]
  -- 5.
  let h := HintBitUnpack y
  -- 6.
  (ctilde, z, h)

/-- Algorithm 28. -/
def w1Encode (w₁ : Vector R k) (h : ∀ i : Fin k, Within 0 ((q - 1) / (2 * γ₂) - 1 : Nat) w₁[i] := by bound) :
    𝔹 (32 * k * bitlen ((q - 1) / (2 * γ₂) - 1)) :=
  -- 1., 2., 3., 4.
  let wtilde₁ := (Vector.ofFn fun i => SimpleBitPack w₁[i] ((q - 1) / (2 * γ₂) - 1) (h i)).flatten
  -- 5.
  wtilde₁.cast (by grind)

/-! ## 7.3 Pseudorandom sampling -/

section
variable [F : Fips202.Functions]

omit P in
/-- Algorithm 29, steps 8 to 10. -/
def SampleInBall.while (i : Nat) (ctx : Squeezing H) (j : 𝔹 1) : IfEnds (Squeezing H × 𝔹 1) :=
  -- 8., 10.
  if j[0].toNat > i then
    -- 9.
    let (ctx, j) := H.Squeeze ctx 1
    SampleInBall.while i ctx j
  else some (ctx, j)
partial_fixpoint

/-- Algorithm 29. -/
def SampleInBall (ρ : 𝔹 (lam / 4)) : IfEnds R := do
  have := P.range
  -- 1.
  let mut c : R := 0
  -- 2.
  let ctx := H.Init
  -- 3.
  let ctx := H.Absorb ctx ρ
  -- 4.
  let mut (ctx, s) := H.Squeeze ctx 8
  -- 5.
  let h : Vector Bool 64 := (BytesToBits s).cast (by simp)
  -- 6., 13.
  for ⟨i, _⟩ in between (256 - τ) 255 do
    -- 7.
    let (next, j) := H.Squeeze ctx 1
    let (next, j) ← SampleInBall.while i next j
    ctx := next
    -- 11.
    c := c.set i c[j[0].toNat]
    -- 12.
    c := c.set j[0].toNat ((-1) ^ h[i + τ - 256].toNat)
  -- 14.
  return c

section
omit P

/-- Algorithm 30, entered at step 4. -/
def RejNTTPoly.while (ctx : Squeezing G) (â : Tq) (j : Nat) : IfEnds Tq :=
  -- 4., 10.
  if hj : j < 256 then
    -- 5.
    let (ctx, s) := G.Squeeze ctx 3
    -- 6., 7., 8., 9.
    let (â, j) := if let some z := CoeffFromThreeBytes s[0] s[1] s[2] then (â.set j z, j + 1) else (â, j)
    RejNTTPoly.while ctx â j
  -- 11.
  else some â
partial_fixpoint

/-- Algorithm 30. -/
def RejNTTPoly (ρ : 𝔹 34) : IfEnds Tq :=
  -- 1.
  let j := 0
  -- 2.
  let ctx := G.Init
  -- 3.
  let ctx := G.Absorb ctx ρ
  RejNTTPoly.while ctx 0 j
end

/-- 7.3: an element of `R` with coefficients in `[-η, η]`. -/
abbrev Bounded := Vector (Range (-η) η) 256

/-- 7.3: a vector of such elements in `R^m`. -/
def Bounded.val {m : Nat} (s : Vector Bounded m) : Vector R m := s.map (·.map (·.val))

/-- Algorithm 31, entered at step 4. -/
def RejBoundedPoly.while (ctx : Squeezing H) (a : Bounded) (j : Nat) : IfEnds Bounded :=
  -- 4., 16.
  if hj : j < 256 then
    -- 5.
    let (ctx, z) := H.Squeeze ctx 1
    -- 6.
    let z₀ := CoeffFromHalfByte (z[0].toNat mod 16)
    -- 7.
    let z₁ := CoeffFromHalfByte ⟨z[0].toNat / 16, by omega⟩
    -- 8., 9., 10., 11.
    let (a, j) := if let some z₀ := z₀ then (a.set j z₀, j + 1) else (a, j)
    -- 12., 13., 14., 15.
    let (a, j) := if let some z₁ := z₁ then if hj : j < 256 then (a.set j z₁, j + 1) else (a, j) else (a, j)
    RejBoundedPoly.while ctx a j
  -- 17.
  else some a
partial_fixpoint

/-- Algorithm 31. -/
def RejBoundedPoly (ρ : 𝔹 66) : IfEnds Bounded :=
  -- 1.
  let j := 0
  -- 2.
  let ctx := H.Init
  -- 3.
  let ctx := H.Absorb ctx ρ
  RejBoundedPoly.while ctx 0 j

/-- Algorithm 32. -/
def ExpandA (ρ : 𝔹 32) : IfEnds (Vector (Vector Tq ℓ) k) := do
  let mut Â : Vector (Vector Tq ℓ) k := 0
  -- 1., 6.
  for r in List.finRange k do
    -- 2., 5.
    for s in List.finRange ℓ do
      -- 3.
      let ρ' := ρ ++ IntegerToBytes s 1 ++ IntegerToBytes r 1
      -- 4.
      Â := Â.set r (Â[r].set s (← RejNTTPoly ρ'))
  -- 7.
  return Â

/-- Algorithm 33. -/
def ExpandS (ρ : 𝔹 64) : IfEnds (Vector Bounded ℓ × Vector Bounded k) := do
  let mut s₁ : Vector Bounded ℓ := 0
  let mut s₂ : Vector Bounded k := 0
  -- 1., 3.
  for r in List.finRange ℓ do
    -- 2.
    s₁ := s₁.set r (← RejBoundedPoly (ρ ++ IntegerToBytes r 2))
  -- 4., 6.
  for r in List.finRange k do
    -- 5.
    s₂ := s₂.set r (← RejBoundedPoly (ρ ++ IntegerToBytes (r + ℓ) 2))
  -- 7.
  return (s₁, s₂)

/-- Algorithm 34. -/
def ExpandMask (ρ : 𝔹 64) (μ : Nat) : Vector R ℓ :=
  -- 1.
  let c := 1 + bitlen (γ₁ - 1)
  -- 2., 6., 7.
  .ofFn fun r =>
    -- 3.
    let ρ' := ρ ++ IntegerToBytes (μ + r) 2
    -- 4.
    let v := H ρ' (32 * c)
    -- 5.
    BitUnpack (γ₁ - 1) γ₁ (v.cast (by rw [bitlen_γ₁]))
end

/-! ## 7.4 High-order and low-order bits and hints -/

omit P in
/-- Algorithm 35. -/
def Power2Round (r : Z q) : Int × Int :=
  -- 1.
  let r' : Int := (r.val mod q).val
  -- 2.
  let r₀ := r' mod± 2 ^ d
  -- 3.
  ((r' - r₀) / 2 ^ d, r₀)

/-- Algorithm 36. -/
def Decompose (r : Z q) : Int × Int :=
  -- 1.
  let r' : Int := (r.val mod q).val
  -- 2.
  let r₀ := r' mod± (2 * γ₂)
  -- 3., 4., 5.
  if r' - r₀ = q - 1 then (0, r₀ - 1)
  -- 6., 7., 8.
  else ((r' - r₀) / (2 * γ₂), r₀)

/-- Algorithm 37. -/
def HighBits (r : Z q) : Int :=
  -- 1.
  let (r₁, _) := Decompose r
  -- 2.
  r₁

/-- Algorithm 38. -/
def LowBits (r : Z q) : Int :=
  -- 1.
  let (_, r₀) := Decompose r
  -- 2.
  r₀

/-- Algorithm 39. -/
def MakeHint (z r : Z q) : Bool :=
  -- 1.
  let r₁ := HighBits r
  -- 2.
  let v₁ := HighBits (r + z)
  -- 3.
  r₁ ≠ v₁

/-- Algorithm 40. -/
def UseHint (h : Bool) (r : Z q) : Int :=
  -- 1.
  let m := (q - 1) / (2 * γ₂)
  -- 2.
  let (r₁, r₀) := Decompose r
  -- 3.
  if h = 1 ∧ r₀ > 0 then ((r₁ + 1) mod m).val else
  -- 4.
  if h = 1 ∧ r₀ ≤ 0 then ((r₁ - 1) mod m).val else
  -- 5.
  r₁

/-- 7.4: the functions applied to the coefficients of the polynomials in vectors. -/
def Power2Round.vec (r : Vector Rq k) : Vector R k × Vector R k :=
  (.ofFn fun i => .ofFn fun j => (Power2Round r[i][j]).1, .ofFn fun i => .ofFn fun j => (Power2Round r[i][j]).2)
def Decompose.vec (r : Vector Rq k) : Vector R k × Vector R k :=
  (.ofFn fun i => .ofFn fun j => (Decompose r[i][j]).1, .ofFn fun i => .ofFn fun j => (Decompose r[i][j]).2)
def HighBits.vec (r : Vector Rq k) : Vector R k := .ofFn fun i => .ofFn fun j => HighBits r[i][j]
def LowBits.vec (r : Vector Rq k) : Vector R k := .ofFn fun i => .ofFn fun j => LowBits r[i][j]
def MakeHint.vec (z r : Vector Rq k) : Vector R₂ k := .ofFn fun i => .ofFn fun j => MakeHint z[i][j] r[i][j]
def UseHint.vec (h : Vector R₂ k) (r : Vector Rq k) : Vector R k :=
  .ofFn fun i => .ofFn fun j => UseHint h[i][j] r[i][j]

omit P in
theorem Power2Round_range (r : Z q) : (0 ≤ (Power2Round r).1 ∧ (Power2Round r).1 ≤ 1023) ∧
    -4095 ≤ (Power2Round r).2 ∧ (Power2Round r).2 ≤ 4096 := by
  have := r.isLt
  have := modPM_spec (r.val mod q).val (2 ^ d)
  simp only [Power2Round, Standards.mod, q, d] at *; omega

theorem HighBits_range (r : Z q) : 0 ≤ HighBits r ∧ HighBits r ≤ ((q - 1) / (2 * γ₂) - 1 : Nat) := by
  have := r.isLt
  rcases P.range.2.2.2.1 with h | h <;>
    simp only [HighBits, Decompose, modPM, Standards.mod, q, h] at * <;> split <;> split <;> omega

theorem UseHint_range (h : Bool) (r : Z q) : 0 ≤ UseHint h r ∧ UseHint h r ≤ ((q - 1) / (2 * γ₂) - 1 : Nat) := by
  have := HighBits_range r
  have lt (x : Int) := (x mod ((q - 1) / (2 * γ₂))).isLt
  simp only [UseHint, HighBits] at *; split <;> (try split) <;> grind

/-! ## 7.5 NTT and its inverse -/

section
omit P

/-- Algorithm 43. -/
def BitRev8 (m : Fin 256) : Nat :=
  -- 1.
  let b := IntegerToBits m 8
  -- 2., 3., 4., 5.
  let brev : Vector Bool 8 := .ofFn fun i => b[7 - i.val]
  -- 6., 7.
  BitsToInteger brev

/-- 7.5. -/
def zetas : Vector (Z q) 256 := .ofFn fun k => ζ ^ BitRev8 k mod q

/-- The loop at step 8 of Algorithms 41 and 42 ends. -/
theorem starts_end {len : Nat} (h : len ∈ [1, 2, 4, 8, 16, 32, 64, 128]) : 2 * len ∣ 0 ∧
    ∀ i, 2 * len ∣ i → i < 256 → 2 * len ∣ i + 2 * len ∧ 256 - (i + 2 * len) < 256 - i :=
  ⟨Nat.dvd_zero _, fun _ h _ => ⟨Nat.dvd_add h (Nat.dvd_refl _), by simp at *; omega⟩⟩

/-- The entries `j` and `j + len` in Algorithms 41 and 42 are within the array. -/
theorem butterfly_lt {len start j : Nat} (h : len ∈ [1, 2, 4, 8, 16, 32, 64, 128])
    (hs : 2 * len ∣ start ∧ start < 256) (hj : j ≤ start + len - 1) : j + len < 256 := by
  simp only [List.mem_cons, List.not_mem_nil, or_false] at h
  rcases h with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega

/-- Algorithm 41. -/
def NTT (w : Rq) : Tq := Id.run do
  -- 1., 2., 3.
  let mut ŵ := w
  -- 4.
  let mut m : Fin 256 := 0
  -- 5., 6., 18., 19.
  for hl : len in loop 128 (· ≥ 1) (· / 2) (·) (· ∈ [0, 1, 2, 4, 8, 16, 32, 64, 128]) (by decide) do
    have hl : len ∈ [1, 2, 4, 8, 16, 32, 64, 128] := by have := loop_cond hl; simp at *; omega
    -- 7., 8., 16., 17.
    for hs : start in loop 0 (· < 256) (· + 2 * len) (256 - ·) (2 * len ∣ ·) (starts_end hl) do
      -- 9.
      m := m + 1
      -- 10.
      let z := zetas[m]
      -- 11., 15.
      for ⟨j, hj⟩ in between start (start + len - 1) do
        have : j + len < 256 := butterfly_lt hl (loop_cond hs :) hj.2
        -- 12.
        let t := z * ŵ[j + len]
        -- 13.
        ŵ := ŵ.set (j + len) (ŵ[j] - t)
        -- 14.
        ŵ := ŵ.set j (ŵ[j] + t)
  -- 20.
  return ŵ

/-- Algorithm 42. -/
def NTTinv (ŵ : Tq) : Rq := Id.run do
  -- 1., 2., 3.
  let mut w := ŵ
  -- 4.
  let mut m : Fin 256 := 256 mod 256
  -- 5., 6., 19., 20.
  for hl : len in loop 1 (· < 256) (2 * ·) (256 - ·) (· ∈ [1, 2, 4, 8, 16, 32, 64, 128, 256]) (by decide) do
    have hl : len ∈ [1, 2, 4, 8, 16, 32, 64, 128] := by have := loop_cond hl; simp at *; omega
    -- 7., 8., 17., 18.
    for hs : start in loop 0 (· < 256) (· + 2 * len) (256 - ·) (2 * len ∣ ·) (starts_end hl) do
      -- 9.
      m := m - 1
      -- 10.
      let z := -zetas[m]
      -- 11., 16.
      for ⟨j, hj⟩ in between start (start + len - 1) do
        have : j + len < 256 := butterfly_lt hl (loop_cond hs :) hj.2
        -- 12.
        let t := w[j]
        -- 13.
        w := w.set j (t + w[j + len])
        -- 14.
        w := w.set (j + len) (t - w[j + len])
        -- 15.
        w := w.set (j + len) (z * w[j + len])
  -- 21.
  let f : Z q := 8347681
  -- 22., 23., 24., 25.
  return w.map (f * ·)

/-! ## 7.6 Arithmetic under NTT -/

/-- Algorithm 44. -/
def AddNTT (â bh : Tq) : Tq :=
  -- 1., 2., 3., 4.
  .ofFn fun i => â[i] + bh[i]

/-- Algorithm 45. -/
def MultiplyNTT (â bh : Tq) : Tq :=
  -- 1., 2., 3., 4.
  .ofFn fun i => â[i] * bh[i]

/-- Algorithm 46. -/
def AddVectorNTT {ℓ : Nat} (vh ŵ : Vector Tq ℓ) : Vector Tq ℓ :=
  -- 1., 2., 3., 4.
  .ofFn fun i => AddNTT vh[i] ŵ[i]

/-- Algorithm 47. -/
def ScalarVectorNTT {ℓ : Nat} (ĉ : Tq) (vh : Vector Tq ℓ) : Vector Tq ℓ :=
  -- 1., 2., 3., 4.
  .ofFn fun i => MultiplyNTT ĉ vh[i]

/-- Algorithm 48. -/
def MatrixVectorNTT {k ℓ : Nat} (Mh : Vector (Vector Tq ℓ) k) (vh : Vector Tq ℓ) : Vector Tq k := Id.run do
  -- 1.
  let mut ŵ : Vector Tq k := 0
  -- 2., 6.
  for i in List.finRange k do
    -- 3., 5.
    for j in List.finRange ℓ do
      -- 4.
      ŵ := ŵ.set i (AddNTT ŵ[i] (MultiplyNTT Mh[i][j] vh[j]))
  -- 7.
  return ŵ
end

/-! ## 6 Internal functions -/

omit P in
theorem le_norm {S : Type} {m : Nat} [InfinityNorm S] (w : Vector S m) (i : Fin m) : ‖w[i]‖∞ ≤ ‖w‖∞ := by
  have (l : List Nat) (a : Nat) : a ≤ l.foldl max a ∧ ∀ x ∈ l, x ≤ l.foldl max a := by
    induction l generalizing a <;> grind
  exact Nat.le_trans ((this (w.map (‖·‖∞)).toList 0).2 _ (by simp; exact ⟨_, w.getElem_mem i.isLt, rfl⟩))
    (Nat.le_of_eq (Vector.foldl_toList _))

variable [F : Fips202.Functions]

/-- Algorithm 6. -/
def ML_DSA.KeyGen_internal (ξ : 𝔹 32) : IfEnds (PublicKey × PrivateKey) := do
  -- 1., 2.
  let (ρ, rest) := split 32 96 (H (ξ ++ IntegerToBytes k 1 ++ IntegerToBytes ℓ 1) 128)
  let (ρ', K) := split 64 32 rest
  -- 3.
  let Â ← ExpandA ρ
  -- 4.
  let s ← ExpandS ρ'
  let s₁ := Bounded.val s.1
  let s₂ := Bounded.val s.2
  -- 5.
  let t := (MatrixVectorNTT Â ((cast s₁).map NTT)).map NTTinv + cast s₂
  -- 6., 7.
  let t₁ := (Power2Round.vec t).1
  let t₀ := (Power2Round.vec t).2
  -- 8.
  let pk := pkEncode ρ t₁ fun i j => by
    simp only [t₁, Power2Round.vec, Fin.getElem_fin, Vector.getElem_ofFn]; exact (Power2Round_range _).1
  -- 9.
  let tr := H pk 64
  -- 10.
  let sk := skEncode ρ K tr s₁ s₂ t₀ ⟨fun i j => by simpa [s₁, Bounded.val] using s.1[i][j].2,
    fun i j => by simpa [s₂, Bounded.val] using s.2[i][j].2,
    fun i j => by simpa [t₀, Power2Round.vec] using (Power2Round_range _).2⟩
  -- 11.
  return (pk, sk)

/-- 6.2: a commitment hash with a response and a hint that have passed the validity checks. -/
structure Accepted where
  ctilde : 𝔹 (lam / 4)
  z : Vector Rq ℓ
  h : Vector R₂ k
  valid : ‖z‖∞ < γ₁ - β ∧ ones h ≤ ω

section
variable (ŝ₁ : Vector Tq ℓ) (ŝ₂ th₀ : Vector Tq k) (Â : Vector (Vector Tq ℓ) k) (μ ρ'' : 𝔹 64)

/-- Algorithm 7, steps 11 to 30. -/
def ML_DSA.Sign_internal.attempt (κ : Nat) : IfEnds (Option Accepted) := do
  -- 11.
  let y := cast (ExpandMask ρ'' κ)
  -- 12.
  let w := (MatrixVectorNTT Â (y.map NTT)).map NTTinv
  -- 13., 14.
  let w₁ := HighBits.vec w
  -- 15.
  let ctilde := H (μ ++ w1Encode w₁ fun i j => by simpa [w₁, HighBits.vec] using HighBits_range _) (lam / 4)
  -- 16.
  let c := (← SampleInBall ctilde).cast
  -- 17.
  let ĉ := NTT c
  -- 18.
  let cs₁ := (ScalarVectorNTT ĉ ŝ₁).map NTTinv
  -- 19.
  let cs₂ := (ScalarVectorNTT ĉ ŝ₂).map NTTinv
  -- 20.
  let z := y + cs₁
  -- 21., 22.
  let r₀ := LowBits.vec (w - cs₂)
  -- 23.
  if h₁ : ‖z‖∞ ≥ γ₁ - β ∨ ‖r₀‖∞ ≥ γ₂ - β then return none
  -- 24., 30.
  else
    -- 25.
    let ct₀ := (ScalarVectorNTT ĉ th₀).map NTTinv
    -- 26., 27.
    let h := MakeHint.vec (-ct₀) (w - cs₂ + ct₀)
    -- 28., 29.
    if h₂ : ‖ct₀‖∞ ≥ γ₂ ∨ ones h > ω then return none
    else return some ⟨ctilde, z, h, by omega⟩

/-- Algorithm 7, steps 10 to 32. -/
def ML_DSA.Sign_internal.while (κ : Nat) (zh : Option Accepted) : IfEnds Accepted :=
  match zh with
  -- 10., 32.
  | none => do
    let zh ← attempt ŝ₁ ŝ₂ th₀ Â μ ρ'' κ
    -- 31.
    Sign_internal.while (κ + ℓ) zh
  | some zh => some zh
partial_fixpoint
end

/-- Algorithm 7 with `μ` as an input, as the comment at step 6 allows. -/
def ML_DSA.Sign_μ (sk : PrivateKey) (μ : 𝔹 64) (rnd : 𝔹 32) : IfEnds Signature := do
  -- 1.
  let (ρ, K, _, s₁, s₂, t₀) := skDecode sk
  -- 2.
  let ŝ₁ := (cast s₁).map NTT
  -- 3.
  let ŝ₂ := (cast s₂).map NTT
  -- 4.
  let th₀ := (cast t₀).map NTT
  -- 5.
  let Â ← ExpandA ρ
  -- 7.
  let ρ'' := H (K ++ rnd ++ μ) 64
  -- 8.
  let κ := 0
  -- 9.
  let zh := none
  let ⟨ctilde, z, h, valid⟩ ← Sign_internal.while ŝ₁ ŝ₂ th₀ Â μ ρ'' κ zh
  -- 33.
  let σ := sigEncode ctilde (z.map (·.map (·.val mod± q))) h ⟨fun i j => by
    have : (z[i][j].val mod± q).natAbs ≤ _ := Nat.le_trans (le_norm z[i] j) (le_norm z i)
    simp at this ⊢; omega, valid.2⟩
  -- 34.
  return σ

/-- Algorithm 7. -/
def ML_DSA.Sign_internal (sk : PrivateKey) (M' : Bits) (rnd : 𝔹 32) : IfEnds Signature :=
  let (_, _, tr, _) := skDecode sk
  -- 6.
  let μ := H.bits (BytesToBits tr ++ M') 64
  Sign_μ sk μ rnd

/-- Algorithm 8 with `μ` as an input, as the comment at step 7 allows. -/
def ML_DSA.Verify_μ (pk : PublicKey) (μ : 𝔹 64) (σ : Signature) : IfEnds Bool := do
  -- 1.
  let (ρ, t₁) := pkDecode pk
  -- 2.
  let (ctilde, z, h) := sigDecode σ
  -- 3., 4.
  let some h := h | return false
  -- 5.
  let Â ← ExpandA ρ
  -- 8.
  let c := (← SampleInBall ctilde).cast
  -- 9.
  let w'Approx := (MatrixVectorNTT Â ((cast z).map NTT) -
    ScalarVectorNTT (NTT c) ((cast (t₁.map (·.map (· * 2 ^ d)))).map NTT)).map NTTinv
  -- 10., 11.
  let w₁' := UseHint.vec h w'Approx
  -- 12.
  let ctilde' := H (μ ++ w1Encode w₁' fun i j => by simpa [w₁', UseHint.vec] using UseHint_range ..) (lam / 4)
  -- 13.
  return ‖z‖∞ < γ₁ - β ∧ ctilde = ctilde'

/-- Algorithm 8. -/
def ML_DSA.Verify_internal (pk : PublicKey) (M' : Bits) (σ : Signature) : IfEnds Bool :=
  -- 6.
  let tr := H pk 64
  -- 7.
  let μ := H.bits (BytesToBits tr ++ M') 64
  Verify_μ pk μ σ

/-! ## 5 External functions -/

/-- Algorithm 1. -/
def ML_DSA.KeyGen
    -- 1.
    (ξ : RBG 32) : IfEnds (Option (PublicKey × PrivateKey)) := do
  -- 2., 3., 4.
  let some ξ := ξ | return none
  -- 5.
  return some (← KeyGen_internal ξ)

omit P in
/-- 3.4: what the deterministic variant substitutes for `rnd` at step 5 of Algorithms 2 and 4. -/
def deterministic : RBG 32 := some (.replicate 32 0)

/-- Algorithm 2. -/
def ML_DSA.Sign (sk : PrivateKey) (M : Bits) (ctx : Bytes)
    -- 5.
    (rnd : RBG 32) : IfEnds (Option Signature) := do
  -- 1., 2., 3., 4.
  if ctx.length > 255 then return none
  -- 6., 7., 8., 9.
  let some rnd := rnd | return none
  -- 10.
  let M' : Bits := BytesToBits (IntegerToBytes 0 1 ++ IntegerToBytes ctx.length 1 ++ ctx) ++ M
  -- 11.
  let σ ← Sign_internal sk M' rnd
  -- 12.
  return some σ

/-- Algorithm 3. -/
def ML_DSA.Verify (pk : PublicKey) (M : Bits) (σ : Signature) (ctx : Bytes) : IfEnds Bool := do
  -- 1., 2., 3., 4.
  if ctx.length > 255 then return false
  -- 5.
  let M' : Bits := BytesToBits (IntegerToBytes 0 1 ++ IntegerToBytes ctx.length 1 ++ ctx) ++ M
  -- 6.
  Verify_internal pk M' σ

section
omit P

/-- 5.4.1: the three pre-hash functions that are shown, or another function with the DER encoding of its OID, its
order of bits and its domain. -/
inductive PreHash
  | SHA_256 | SHA_512 | SHAKE128
  | other (OID : Bytes) (bits : Bytes → Bits) (Accepts : Bits → Prop) (PH : (M : Bits) → Accepts M → Bytes)

/-- 5.4.1: the messages that the function accepts (FIPS 180-4, 1). -/
@[simp] def PreHash.Accepts : PreHash → Bits → Prop
  | .SHA_256, M => M.length < 2 ^ 64
  | .SHA_512, M => M.length < 2 ^ 128
  | .SHAKE128, _ => True
  | .other _ _ Accepts _, M => Accepts M

/-- 3.7: a byte string as the bit string that the function takes. -/
def PreHash.bits : PreHash → Bytes → Bits
  | .SHA_256 | .SHA_512 => bitsOfBytesMsb
  | .SHAKE128 => bitsOfBytesLsb
  | .other _ bits _ _ => bits

/-- Algorithm 4, steps 10 to 22, which give `OID` and `PH_M`. -/
def PreHash.switch (PH : PreHash) (M : Bits) (h : PH.Accepts M) : Bytes × Bytes :=
  -- 10., 22.
  match PH, h with
  -- 11., 12., 13.
  | .SHA_256, h => ([0x06, 0x09, 0x60, 0x86, 0x48, 0x01, 0x65, 0x03, 0x04, 0x02, 0x01],
    (bytesOfBitsMsb (n := 32) (Fips180.SHA256 M h)).toList)
  -- 14., 15., 16.
  | .SHA_512, h => ([0x06, 0x09, 0x60, 0x86, 0x48, 0x01, 0x65, 0x03, 0x04, 0x02, 0x03],
    (bytesOfBitsMsb (n := 64) (Fips180.SHA512 M h)).toList)
  -- 17., 18., 19.
  | .SHAKE128, _ => ([0x06, 0x09, 0x60, 0x86, 0x48, 0x01, 0x65, 0x03, 0x04, 0x02, 0x0B],
    (Fips204.SHAKE128 M 256 (ℓ := 32)).toList)
  -- 20., 21.
  | .other OID _ _ PH, h => (OID, PH M h)
end

/-- Algorithm 4. -/
def HashML_DSA.Sign (sk : PrivateKey) (M : Bits) (ctx : Bytes) (PH : PreHash)
    -- 5.
    (rnd : RBG 32) (h : PH.Accepts M := by bound) : IfEnds (Option Signature) := do
  -- 1., 2., 3., 4.
  if ctx.length > 255 then return none
  -- 6., 7., 8., 9.
  let some rnd := rnd | return none
  let (OID, PH_M) := PH.switch M h
  -- 23.
  let M' := BytesToBits (IntegerToBytes 1 1 ++ IntegerToBytes ctx.length 1 ++ ctx ++ OID ++ PH_M)
  -- 24.
  let σ ← ML_DSA.Sign_internal sk M' rnd
  -- 25.
  return some σ

/-- Algorithm 5. -/
def HashML_DSA.Verify (pk : PublicKey) (M : Bits) (σ : Signature) (ctx : Bytes) (PH : PreHash)
    (h : PH.Accepts M := by bound) : IfEnds Bool := do
  -- 1., 2., 3., 4.
  if ctx.length > 255 then return false
  -- 5., 6., 7., 8., 9., 10., 11., 12., 13., 14., 15., 16., 17.
  let (OID, PH_M) := PH.switch M h
  -- 18.
  let M' := BytesToBits (IntegerToBytes 1 1 ++ IntegerToBytes ctx.length 1 ++ ctx ++ OID ++ PH_M)
  -- 19.
  ML_DSA.Verify_internal pk M' σ

/-- 3.6.2: a verification function on inputs of any length. -/
def LengthChecked (Verify : PublicKey → Signature → IfEnds Bool) (pk σ : Bytes) : IfEnds Bool :=
  if h : pk.length = 32 + 32 * k * (bitlen (q - 1) - d) ∧
      σ.length = lam / 4 + ℓ * 32 * (1 + bitlen (γ₁ - 1)) + ω + k then
    Verify (first _ pk) (first _ σ)
  else some false

/-! ## A Montgomery multiplication -/

omit P in
/-- Algorithm 49. -/
def MontgomeryReduce (a : Int) (_ : -2 ^ 31 * q ≤ a ∧ a ≤ 2 ^ 31 * q := by bound) : Int :=
  -- 1.
  let QINV := 58728449
  -- 2.
  let t : Int := (((a mod 2 ^ 32).val * QINV) mod 2 ^ 32).val
  -- 3.
  let r := (a - t * q) / 2 ^ 32
  -- 4.
  r

omit P in
/-- A, as NIST's potential update describes it: `a` is below `2^31 q`, and `t` is the signed representative. -/
def MontgomeryReduce.signed (a : Int) (_ : -2 ^ 31 * q ≤ a ∧ a < 2 ^ 31 * q := by bound) : Int :=
  let QINV := 58728449
  let t := (BitVec.ofFin (w := 32) (((a mod 2 ^ 32).val * QINV) mod 2 ^ 32)).toInt
  (a - t * q) / 2 ^ 32

end Standards.Fips204
