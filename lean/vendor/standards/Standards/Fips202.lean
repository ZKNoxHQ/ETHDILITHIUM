import Standards.Basic

/-!
# FIPS 202, SHA-3 Standard (August 2015)

In the notation of 2.3, `0^s` is `zeros s`, `len(X)` is `X.length`, `⊕` is `^^` on bits and `^^^` on
strings, and `||` is `++`. Expressions under `mod` are computed in the integers.
-/
namespace Standards.Fips202

/-- 2.3: `Trunc_s(X)`. -/
abbrev Trunc (s : Nat) (X : Bits) (h : s ≤ X.length := by bound) : Vector Bool s := first s X h

/-! ## 3 KECCAK-p permutations -/

variable {b : Nat}

/-- 3: the widths `b`. -/
class Width (b : Nat) : Prop where
  mem : b ∈ [25, 50, 100, 200, 400, 800, 1600]

instance : Width 25 := ⟨by decide⟩
instance : Width 50 := ⟨by decide⟩
instance : Width 100 := ⟨by decide⟩
instance : Width 200 := ⟨by decide⟩
instance : Width 400 := ⟨by decide⟩
instance : Width 800 := ⟨by decide⟩
instance : Width 1600 := ⟨by decide⟩

/-- 3.1: `w = b/25` and `l = log2(b/25)`. -/
abbrev w (b : Nat) : Nat := b / 25
abbrev l (b : Nat) : Nat := (b / 25).log2

/-- Table 1, as far as the indices below need it. -/
theorem table1 (b : Nat) [Width b] : b = 25 * w b ∧ w b = 2 ^ l b := by
  have := Width.mem (b := b); simp only [List.mem_cons, List.not_mem_nil, or_false] at this
  rcases this with h | h | h | h | h | h | h <;> subst h <;> decide

instance [Width b] : NeZero (w b) := ⟨by have := Width.mem (b := b); simp [w] at *; omega⟩

/-- 3.1: a 5-by-5-by-w array of bits. -/
abbrev StateArray (b : Nat) := Vector (Vector (Vector Bool (w b)) 5) 5

/-- 3.1: `A[x, y, z]`. -/
scoped macro:max A:term noWs "[" x:term ", " y:term ", " z:term "]" : term =>
  `($A[($x : Fin 5)][($y : Fin 5)][($z : Fin (w _))])

/-- 3.1: the array with `A[x, y, z] = f x y z` for all triples. -/
def array (f : Fin 5 → Fin 5 → Fin (w b) → Bool) : StateArray b :=
  .ofFn fun x => .ofFn fun y => .ofFn fun z => f x y z

/-- 3.1: the array `A` after `A[x, y, z] = f z` for all `z`. -/
def setLane (A : StateArray b) (x y : Fin 5) (f : Fin (w b) → Bool) : StateArray b :=
  A.set x (A[x].set y (.ofFn f))

variable [Width b]

/-- 3.1.2. -/
def toStateArray (S : Vector Bool b) : StateArray b :=
  array fun x y z => S[w b * (5 * y + x) + z]'(by
    have := Nat.mul_le_mul_left (w b) (show 5 * y.val + x ≤ 24 by omega); have := table1 b; omega)

/-- 3.1.3. -/
def Lane (A : StateArray b) (i j : Fin 5) : Vector Bool (w b) := .ofFn fun z => A[i, j, z]

/-- 3.1.3. -/
def Plane (A : StateArray b) (j : Fin 5) : Vector Bool (w b + w b + w b + w b + w b) :=
  Lane A 0 j ++ Lane A 1 j ++ Lane A 2 j ++ Lane A 3 j ++ Lane A 4 j

/-- 3.1.3: the string `S`. -/
def toBitString (A : StateArray b) : Vector Bool b :=
  (Plane A 0 ++ Plane A 1 ++ Plane A 2 ++ Plane A 3 ++ Plane A 4).cast (by have := table1 b; omega)

/-- Algorithm 1. -/
def θ (A : StateArray b) : StateArray b :=
  -- 1.
  let C (x : Fin 5) (z : Fin (w b)) := A[x, 0, z] ^^ A[x, 1, z] ^^ A[x, 2, z] ^^ A[x, 3, z] ^^ A[x, 4, z]
  -- 2.
  let D (x : Fin 5) (z : Fin (w b)) := C ((x - 1) mod 5) z ^^ C ((x + 1) mod 5) ((z - 1) mod w b)
  -- 3.
  array fun x y z => A[x, y, z] ^^ D x z

/-- Algorithm 2. Bits of `A′` are 0 until a step sets them. -/
def ρ (A : StateArray b) : StateArray b := Id.run do
  let mut A' : StateArray b := array fun _ _ _ => 0
  -- 1.
  A' := setLane A' 0 0 fun z => A[0, 0, z]
  -- 2.
  let mut (x, y) : Fin 5 × Fin 5 := (1, 0)
  -- 3.
  for t in fromTo 0 23 do
    -- 3a.
    A' := setLane A' x y fun z => A[x, y, (z - (t + 1) * (t + 2) / 2) mod w b]
    -- 3b.
    (x, y) := (y, (2 * x + 3 * y) mod 5)
  -- 4.
  return A'

/-- Algorithm 3. -/
def π (A : StateArray b) : StateArray b :=
  -- 1., 2.
  array fun x y z => A[(x + 3 * y) mod 5, x, z]

/-- Algorithm 4. -/
def χ (A : StateArray b) : StateArray b :=
  -- 1., 2.
  array fun x y z => A[x, y, z] ^^ ((A[(x + 1) mod 5, y, z] ^^ 1) && A[(x + 2) mod 5, y, z])

/-- Algorithm 5. -/
def rc (t : Int) : Bool := Id.run do
  -- 1.
  if t mod 255 = 0 then return 1
  -- 2.
  let mut R : Vector Bool 8 := #v[1, 0, 0, 0, 0, 0, 0, 0]
  -- 3.
  for _ in fromTo 1 (t mod 255) do
    -- 3a.
    let mut R' := zeros 1 ++ R
    -- 3b., 3c., 3d., 3e.
    R' := R'.set 0 (R'[0] ^^ R'[8])
    R' := R'.set 4 (R'[4] ^^ R'[8])
    R' := R'.set 5 (R'[5] ^^ R'[8])
    R' := R'.set 6 (R'[6] ^^ R'[8])
    -- 3f.
    R := Trunc 8 R'
  -- 4.
  return R[0]

/-- Algorithm 6. -/
def ι (A : StateArray b) (ir : Int) : StateArray b := Id.run do
  -- 1.
  let mut A' := A
  -- 2.
  let mut RC := zeros (w b)
  -- 3.
  for j in List.finRange (l b + 1) do
    RC := RC.set (2 ^ j.val - 1) (rc (j + 7 * ir)) (by
      have := Nat.pow_le_pow_right (n := 2) (by omega) (show j ≤ l b by omega)
      have := Nat.two_pow_pos j; have := table1 b; omega)
  -- 4.
  A' := setLane A' 0 0 fun z => A'[0, 0, z] ^^ RC[z]
  -- 5.
  return A'

/-- 3.3. -/
def Rnd (A : StateArray b) (ir : Int) : StateArray b := ι (χ (π (ρ (θ A)))) ir

/-- Algorithm 7: `KECCAK-p[b, nr](S)`. -/
def KECCAK_p (b : Nat) [Width b] (nr : Nat) (S : Vector Bool b) : Vector Bool b := Id.run do
  -- 1.
  let mut A := toStateArray S
  -- 2.
  for ir in fromTo (12 + 2 * l b - nr) (12 + 2 * l b - 1) do
    A := Rnd A ir
  -- 3., 4.
  return toBitString A

/-- 3.4: `KECCAK-f[b]`. -/
def KECCAK_f (b : Nat) [Width b] : Vector Bool b → Vector Bool b := KECCAK_p b (12 + 2 * l b)

/-! ## 4 Sponge construction -/

/-- 4: the type of `pad`, and the property that makes it a padding rule. -/
abbrev Pad := (x : Nat) → [NeZero x] → (m : Nat) → Bits

class Pad.IsRule (pad : Pad) : Prop where
  multiple : ∀ x [NeZero x] m, 0 < m + (pad x m).length ∧ x ∣ m + (pad x m).length

/-- Algorithm 8, entered at step 8. The loop ends because `Z` grows. -/
def squeeze {b : Nat} (f : Vector Bool b → Vector Bool b) (r d : Nat) (hr : 0 < r ∧ r < b)
    (S : Vector Bool b) (Z : Bits) : Vector Bool d :=
  -- 8.
  let Z' := Z ++ Trunc r S
  -- 9.
  if h : d ≤ Z'.length then Trunc d Z'
  -- 10.
  else squeeze f r d hr (f S) Z'
termination_by d - Z.length
decreasing_by bound

/-- Algorithm 8: `SPONGE[f, pad, r](N, d)`. -/
def SPONGE {b : Nat} (f : Vector Bool b → Vector Bool b) (pad : Pad) [pad.IsRule] (r : Nat) (N : Bits)
    (d : Nat) (hr : 0 < r ∧ r < b := by bound) : Vector Bool d := Id.run do
  have : NeZero r := ⟨by omega⟩
  -- 1.
  let P := N ++ pad r N.length
  -- 2.
  let n := P.length / r
  -- 3.
  let c := b - r
  -- 4.
  let P (i : Fin n) := block r P i
  -- 5.
  let mut S := zeros b
  -- 6.
  for i in List.finRange n do
    S := f (S ^^^ (P i ++ zeros c).cast (by omega))
  -- 7.
  let Z : Bits := []
  -- 8., 9., 10.
  return squeeze f r d hr S Z

/-! ## 5 KECCAK -/

/-- Algorithm 9: `pad10*1(x, m)`. -/
def pad10s1 : Pad := fun x _ m =>
  -- 1.
  let j := (-m - 2) mod x
  -- 2.
  [1] ++ (zeros j).toList ++ [1]

/-- Algorithm 9: `m + len(P)` is a positive multiple of `x`. -/
instance pad10s1_isRule : pad10s1.IsRule := ⟨fun x _ m => by
  have := Int.emod_nonneg (-m - 2) (show (x : Int) ≠ 0 by have := NeZero.ne x; omega)
  have := Int.emod_def (-m - 2) x
  refine ⟨by simp [pad10s1]; omega, Int.natCast_dvd_natCast.1 ⟨-((-m - 2) / x), ?_⟩⟩
  simp [pad10s1, Standards.mod, Int.mul_neg]; omega⟩

/-- 5.2: the family KECCAK, with `b = r + c`. -/
def KECCAK_family (r c : Nat) [Width (r + c)] (N : Bits) (d : Nat) (h : 0 < r ∧ 0 < c := by bound) :
    Vector Bool d :=
  SPONGE (KECCAK_p (r + c) (12 + 2 * l (r + c))) pad10s1 r N d

/-- 5.2: `KECCAK[c](N, d)`. -/
def KECCAK (c : Nat) (N : Bits) (d : Nat) (h : 0 < c ∧ c < 1600 := by bound) : Vector Bool d :=
  SPONGE (KECCAK_p 1600 24) pad10s1 (1600 - c) N d

/-! ## 6 SHA-3 function specifications -/

/-- 6.1. -/
def SHA3_224 (M : Bits) : Vector Bool 224 := KECCAK 448 (M ++ [0, 1]) 224
def SHA3_256 (M : Bits) : Vector Bool 256 := KECCAK 512 (M ++ [0, 1]) 256
def SHA3_384 (M : Bits) : Vector Bool 384 := KECCAK 768 (M ++ [0, 1]) 384
def SHA3_512 (M : Bits) : Vector Bool 512 := KECCAK 1024 (M ++ [0, 1]) 512

/-- 6.2. -/
def SHAKE128 (M : Bits) (d : Nat) : Vector Bool d := KECCAK 256 (M ++ [1, 1, 1, 1]) d
def SHAKE256 (M : Bits) (d : Nat) : Vector Bool d := KECCAK 512 (M ++ [1, 1, 1, 1]) d

/-- 6.3. -/
def RawSHAKE128 (J : Bits) (d : Nat) : Vector Bool d := KECCAK 256 (J ++ [1, 1]) d
def RawSHAKE256 (J : Bits) (d : Nat) : Vector Bool d := KECCAK 512 (J ++ [1, 1]) d

/-- 6.3: the alternate definitions. -/
def Alternate.SHAKE128 (M : Bits) (d : Nat) : Vector Bool d := RawSHAKE128 (M ++ [1, 1]) d
def Alternate.SHAKE256 (M : Bits) (d : Nat) : Vector Bool d := RawSHAKE256 (M ++ [1, 1]) d

/-! ## 7 Conformance -/

/-- Table 3: the input block size `B` of HMAC, in bytes. -/
def SHA3_224.B : Nat := 144
def SHA3_256.B : Nat := 136
def SHA3_384.B : Nat := 104
def SHA3_512.B : Nat := 72

/-- Table 3: the hash functions on fewer than `max` bytes, as HMAC takes them. The bits of a byte are read as
in B.1, the least significant first. -/
abbrev SHA3_224.bytes (max : Nat) (h : B + 28 < max := by decide) : Hash :=
  .ofBitsLsb B 28 max (fun M _ => SHA3_224 M) ⟨by decide, by decide, h⟩
abbrev SHA3_256.bytes (max : Nat) (h : B + 32 < max := by decide) : Hash :=
  .ofBitsLsb B 32 max (fun M _ => SHA3_256 M) ⟨by decide, by decide, h⟩
abbrev SHA3_384.bytes (max : Nat) (h : B + 48 < max := by decide) : Hash :=
  .ofBitsLsb B 48 max (fun M _ => SHA3_384 M) ⟨by decide, by decide, h⟩
abbrev SHA3_512.bytes (max : Nat) (h : B + 64 < max := by decide) : Hash :=
  .ofBitsLsb B 64 max (fun M _ => SHA3_512 M) ⟨by decide, by decide, h⟩

/-! ## B Examples -/

/-- B: a hexadecimal digit. -/
abbrev Digit := Fin 16

/-- Algorithm 10. -/
def h2b {m : Nat} (H : Vector Digit (2 * m)) (n : Nat := 8 * m) (hn : n ≤ 8 * m := by bound) :
    Vector Bool n :=
  -- 1., 2a.
  let h (i : Fin m) : Nat := 16 * H[2 * i.val] + H[2 * i.val + 1]
  -- 2b.
  let b (i : Fin m) (j : Nat) : Bool := (h i).testBit j
  -- 3.
  let T : Vector Bool (8 * m) := .ofFn fun k => b ⟨k / 8, by omega⟩ (k % 8)
  -- 4.
  Trunc n T

/-- Algorithm 11. -/
def b2h (S : Bits) : Vector Digit (2 * ceilDiv S.length 8) :=
  -- 1.
  let n := S.length
  -- 2.
  let T := S ++ zeros (-n mod 8)
  let m := ceilDiv n 8
  -- 3.
  let b (i : Fin m) (j : Fin 8) : Nat := (T[8 * i.val + j]'(by
    have := i.isLt; simp [T, m, ceilDiv, Standards.mod] at *; omega)).toNat
  -- 4a.
  let h (i : Fin m) : Nat := b i 7 * 2 ^ 7 + b i 6 * 2 ^ 6 + b i 5 * 2 ^ 5 + b i 4 * 2 ^ 4
    + b i 3 * 2 ^ 3 + b i 2 * 2 ^ 2 + b i 1 * 2 ^ 1 + b i 0 * 2 ^ 0
  -- 4b., 5.
  .ofFn fun k => if k.val % 2 = 0 then (h ⟨k / 2, by bound⟩ / 16) mod 16 else h ⟨k / 2, by bound⟩ mod 16

end Standards.Fips202
