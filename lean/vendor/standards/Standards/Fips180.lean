import Standards.Basic

/-!
# FIPS 180-4, Secure Hash Standard (August 2015)

The edition of March 2012 differs only in the clause on applicability and the erratum to 4.1.1. In the
notation of 2.2.2, `∧`, `∨`, `⊕`, `¬`, `<<` and `>>` are `&&&`, `|||`, `^^^`, `~~~`, `<<<` and `>>>`. Blocks are
counted from 0.
-/
namespace Standards.Fips180

/-! ## 3 Notation and conventions -/

/-- 3.1, item 2: a `w`-bit word. `bitsMsb` gives its string of bits. -/
abbrev Word (w : Nat) := BitVec w

variable {w : Nat}

/-- 3.1, item 2: the word that a string of `w` bits is. -/
def word (X : Vector Bool w) : Word w := .ofNat w (natOfBitsMsb X)

/-- 3.1, item 4: a message block, as sixteen words. -/
abbrev Block (w : Nat) := Vector (Word w) 16

/-- 3.2, items 3 to 5. -/
def SHR (n : Nat) (x : Word w) (_h : n < w := by bound) : Word w := x >>> n
def ROTR (n : Nat) (x : Word w) (_h : n < w := by bound) : Word w := (x >>> n) ||| (x <<< (w - n))
def ROTL (n : Nat) (x : Word w) (_h : n < w := by bound) : Word w := (x <<< n) ||| (x >>> (w - n))

/-! ## 4 Functions and constants -/

/-- Equations 4.1 to 4.3, 4.8 and 4.9, for both sizes of word. -/
def Ch (x y z : Word w) : Word w := (x &&& y) ^^^ (~~~x &&& z)
def Parity (x y z : Word w) : Word w := x ^^^ y ^^^ z
def Maj (x y z : Word w) : Word w := (x &&& y) ^^^ (x &&& z) ^^^ (y &&& z)

/-- Equation 4.1. -/
def SHA1.f (t : Fin 80) (x y z : Word 32) : Word 32 :=
  if t.val ≤ 19 then Ch x y z
  else if t.val ≤ 39 then Parity x y z
  else if t.val ≤ 59 then Maj x y z
  else Parity x y z

/-- Equations 4.4 to 4.7. -/
def SHA256.Sigma0 (x : Word 32) : Word 32 := ROTR 2 x ^^^ ROTR 13 x ^^^ ROTR 22 x
def SHA256.Sigma1 (x : Word 32) : Word 32 := ROTR 6 x ^^^ ROTR 11 x ^^^ ROTR 25 x
def SHA256.σ0 (x : Word 32) : Word 32 := ROTR 7 x ^^^ ROTR 18 x ^^^ SHR 3 x
def SHA256.σ1 (x : Word 32) : Word 32 := ROTR 17 x ^^^ ROTR 19 x ^^^ SHR 10 x

/-- Equations 4.10 to 4.13. -/
def SHA512.Sigma0 (x : Word 64) : Word 64 := ROTR 28 x ^^^ ROTR 34 x ^^^ ROTR 39 x
def SHA512.Sigma1 (x : Word 64) : Word 64 := ROTR 14 x ^^^ ROTR 18 x ^^^ ROTR 41 x
def SHA512.σ0 (x : Word 64) : Word 64 := ROTR 1 x ^^^ ROTR 8 x ^^^ SHR 7 x
def SHA512.σ1 (x : Word 64) : Word 64 := ROTR 19 x ^^^ ROTR 61 x ^^^ SHR 6 x

/-- Equation 4.14. -/
def SHA1.K (t : Fin 80) : Word 32 :=
  if t.val ≤ 19 then 0x5a827999
  else if t.val ≤ 39 then 0x6ed9eba1
  else if t.val ≤ 59 then 0x8f1bbcdc
  else 0xca62c1d6

/-- 4.2.2. -/
def SHA256.K : Vector (Word 32) 64 := #v[
  0x428a2f98, 0x71374491, 0xb5c0fbcf, 0xe9b5dba5, 0x3956c25b, 0x59f111f1, 0x923f82a4, 0xab1c5ed5,
  0xd807aa98, 0x12835b01, 0x243185be, 0x550c7dc3, 0x72be5d74, 0x80deb1fe, 0x9bdc06a7, 0xc19bf174,
  0xe49b69c1, 0xefbe4786, 0x0fc19dc6, 0x240ca1cc, 0x2de92c6f, 0x4a7484aa, 0x5cb0a9dc, 0x76f988da,
  0x983e5152, 0xa831c66d, 0xb00327c8, 0xbf597fc7, 0xc6e00bf3, 0xd5a79147, 0x06ca6351, 0x14292967,
  0x27b70a85, 0x2e1b2138, 0x4d2c6dfc, 0x53380d13, 0x650a7354, 0x766a0abb, 0x81c2c92e, 0x92722c85,
  0xa2bfe8a1, 0xa81a664b, 0xc24b8b70, 0xc76c51a3, 0xd192e819, 0xd6990624, 0xf40e3585, 0x106aa070,
  0x19a4c116, 0x1e376c08, 0x2748774c, 0x34b0bcb5, 0x391c0cb3, 0x4ed8aa4a, 0x5b9cca4f, 0x682e6ff3,
  0x748f82ee, 0x78a5636f, 0x84c87814, 0x8cc70208, 0x90befffa, 0xa4506ceb, 0xbef9a3f7, 0xc67178f2]

/-- 4.2.3. -/
def SHA512.K : Vector (Word 64) 80 := #v[
  0x428a2f98d728ae22, 0x7137449123ef65cd, 0xb5c0fbcfec4d3b2f, 0xe9b5dba58189dbbc,
  0x3956c25bf348b538, 0x59f111f1b605d019, 0x923f82a4af194f9b, 0xab1c5ed5da6d8118,
  0xd807aa98a3030242, 0x12835b0145706fbe, 0x243185be4ee4b28c, 0x550c7dc3d5ffb4e2,
  0x72be5d74f27b896f, 0x80deb1fe3b1696b1, 0x9bdc06a725c71235, 0xc19bf174cf692694,
  0xe49b69c19ef14ad2, 0xefbe4786384f25e3, 0x0fc19dc68b8cd5b5, 0x240ca1cc77ac9c65,
  0x2de92c6f592b0275, 0x4a7484aa6ea6e483, 0x5cb0a9dcbd41fbd4, 0x76f988da831153b5,
  0x983e5152ee66dfab, 0xa831c66d2db43210, 0xb00327c898fb213f, 0xbf597fc7beef0ee4,
  0xc6e00bf33da88fc2, 0xd5a79147930aa725, 0x06ca6351e003826f, 0x142929670a0e6e70,
  0x27b70a8546d22ffc, 0x2e1b21385c26c926, 0x4d2c6dfc5ac42aed, 0x53380d139d95b3df,
  0x650a73548baf63de, 0x766a0abb3c77b2a8, 0x81c2c92e47edaee6, 0x92722c851482353b,
  0xa2bfe8a14cf10364, 0xa81a664bbc423001, 0xc24b8b70d0f89791, 0xc76c51a30654be30,
  0xd192e819d6ef5218, 0xd69906245565a910, 0xf40e35855771202a, 0x106aa07032bbd1b8,
  0x19a4c116b8d2d0c8, 0x1e376c085141ab53, 0x2748774cdf8eeb99, 0x34b0bcb5e19b48a8,
  0x391c0cb3c5c95a63, 0x4ed8aa4ae3418acb, 0x5b9cca4f7763e373, 0x682e6ff3d6b2b8a3,
  0x748f82ee5defb2fc, 0x78a5636f43172f60, 0x84c87814a1f0ab72, 0x8cc702081a6439ec,
  0x90befffa23631e28, 0xa4506cebde82bde9, 0xbef9a3f7b2c67915, 0xc67178f2e372532b,
  0xca273eceea26619c, 0xd186b8c721c0c207, 0xeada7dd6cde0eb1e, 0xf57d4f7fee6ed178,
  0x06f067aa72176fba, 0x0a637dc5a2c898a6, 0x113f9804bef90dae, 0x1b710b35131c471b,
  0x28db77f523047d84, 0x32caab7b40c72493, 0x3c9ebe0a15c9bebc, 0x431d67c49c100d4c,
  0x4cc5d4becb3e42b6, 0x597f299cfc657e2a, 0x5fcb6fab3ad6faec, 0x6c44198c4a475817]

/-! ## 5 Preprocessing -/

/-- 5.1.1. -/
def pad512 (M : Bits) (h : M.length < 2 ^ 64 := by bound) : Bits :=
  let ℓ := M.length
  let k := (448 - (ℓ + 1)) mod 512
  M ++ [1] ++ (zeros k).toList ++ (bitsMsb (n := 64) (.ofNatLT ℓ h)).toList

/-- 5.1.2. -/
def pad1024 (M : Bits) (h : M.length < 2 ^ 128 := by bound) : Bits :=
  let ℓ := M.length
  let k := (896 - (ℓ + 1)) mod 1024
  M ++ [1] ++ (zeros k).toList ++ (bitsMsb (n := 128) (.ofNatLT ℓ h)).toList

/-- 5.2.1. -/
def parse512 (P : Bits) : Vector (Block 32) (P.length / 512) :=
  .ofFn fun i =>
    let Mi := block 512 P i
    .ofFn fun j => word (block 32 Mi ⟨j, by bound⟩)

/-- 5.2.2. -/
def parse1024 (P : Bits) : Vector (Block 64) (P.length / 1024) :=
  .ofFn fun i =>
    let Mi := block 1024 P i
    .ofFn fun j => word (block 64 Mi ⟨j, by bound⟩)

/-- 5.3.1. -/
def SHA1.H0 : Vector (Word 32) 5 := #v[
  0x67452301, 0xefcdab89, 0x98badcfe, 0x10325476, 0xc3d2e1f0]

/-- 5.3.2. -/
def SHA224.H0 : Vector (Word 32) 8 := #v[
  0xc1059ed8, 0x367cd507, 0x3070dd17, 0xf70e5939, 0xffc00b31, 0x68581511, 0x64f98fa7, 0xbefa4fa4]

/-- 5.3.3. -/
def SHA256.H0 : Vector (Word 32) 8 := #v[
  0x6a09e667, 0xbb67ae85, 0x3c6ef372, 0xa54ff53a, 0x510e527f, 0x9b05688c, 0x1f83d9ab, 0x5be0cd19]

/-- 5.3.4. -/
def SHA384.H0 : Vector (Word 64) 8 := #v[
  0xcbbb9d5dc1059ed8, 0x629a292a367cd507, 0x9159015a3070dd17, 0x152fecd8f70e5939,
  0x67332667ffc00b31, 0x8eb44a8768581511, 0xdb0c2e0d64f98fa7, 0x47b5481dbefa4fa4]

/-- 5.3.5. -/
def SHA512.H0 : Vector (Word 64) 8 := #v[
  0x6a09e667f3bcc908, 0xbb67ae8584caa73b, 0x3c6ef372fe94f82b, 0xa54ff53a5f1d36f1,
  0x510e527fade682d1, 0x9b05688c2b3e6c1f, 0x1f83d9abfb41bd6b, 0x5be0cd19137e2179]

/-- 5.3.6.1. The IV generation function of 5.3.6 follows 6.4, which it calls. -/
def SHA512_224.H0 : Vector (Word 64) 8 := #v[
  0x8C3D37C819544DA2, 0x73E1996689DCD4D6, 0x1DFAB7AE32FF9C82, 0x679DD514582F9FCF,
  0x0F6D2B697BD44DA8, 0x77E36F7304C48942, 0x3F9D85A86A1D36C8, 0x1112E6AD91D692A1]

/-- 5.3.6.2. -/
def SHA512_256.H0 : Vector (Word 64) 8 := #v[
  0x22312194FC2BF72C, 0x9F555FA3C84C64C2, 0x2393B86B6F53B151, 0x963877195940EABD,
  0x96283EE2A88EFFE3, 0xBE5E1E2553863992, 0x2B0199FC2C85B8AA, 0x0EB72DDC81C52CA2]

/-! ## 6 Secure hash algorithms -/

/-- 6.1.2, step 1: the first `t` words of the message schedule. -/
def SHA1.schedule (M : Block 32) : (t : Nat) → Vector (Word 32) t
  | 0 => #v[]
  | t + 1 =>
    let W := schedule M t
    W.push (if h : t ≤ 15 then M[t] else ROTL 1 (W[t - 3] ^^^ W[t - 8] ^^^ W[t - 14] ^^^ W[t - 16]))

/-- 6.1.2: `H^(i)` from `H = H^(i-1)` and `M = M^(i)`. -/
def SHA1.processBlock (H : Vector (Word 32) 5) (M : Block 32) : Vector (Word 32) 5 := Id.run do
  -- 1.
  let W := schedule M 80
  -- 2.
  let mut a := H[0]
  let mut b := H[1]
  let mut c := H[2]
  let mut d := H[3]
  let mut e := H[4]
  -- 3.
  for t in List.finRange 80 do
    let T := ROTL 5 a + f t b c d + e + K t + W[t]
    e := d
    d := c
    c := ROTL 30 b
    b := a
    a := T
  -- 4.
  return #v[a + H[0], b + H[1], c + H[2], d + H[3], e + H[4]]

/-- 6.1.2: `H^(N)` from `H^(0)` and the blocks. -/
def SHA1.hashComputation {N : Nat} (H0 : Vector (Word 32) 5) (M : Vector (Block 32) N) :
    Vector (Word 32) 5 := Id.run do
  let mut H := H0
  for i in List.finRange N do
    H := processBlock H M[i]
  return H

/-- 6.1.1, and the digest of 6.1.2. -/
def SHA1 (M : Bits) (h : M.length < 2 ^ 64 := by bound) : Vector Bool 160 :=
  -- 1., 2.
  let H := SHA1.hashComputation SHA1.H0 (parse512 (pad512 M))
  bitsMsb H[0] ++ bitsMsb H[1] ++ bitsMsb H[2] ++ bitsMsb H[3] ++
    bitsMsb H[4]

namespace Alternate
open SHA1 (f K H0)

/-- 6.1.3: `MASK`, and `n ∧ MASK` as an index of one of sixteen words. -/
def MASK : Nat := 0x0000000f
def masked (n : Nat) : Fin 16 := ⟨n &&& MASK, Nat.lt_succ_of_le Nat.and_le_right⟩

/-- 6.1.3: `H^(i)` from `H = H^(i-1)` and `M = M^(i)`. -/
def processBlock (H : Vector (Word 32) 5) (M : Block 32) : Vector (Word 32) 5 := Id.run do
  -- 1.
  let mut W := M
  -- 2.
  let mut a := H[0]
  let mut b := H[1]
  let mut c := H[2]
  let mut d := H[3]
  let mut e := H[4]
  -- 3.
  for t in List.finRange 80 do
    let s := masked t
    if t.val ≥ 16 then
      W := W.set s (ROTL 1 (W[masked (s + 13)] ^^^ W[masked (s + 8)] ^^^ W[masked (s + 2)] ^^^ W[s]))
    let T := ROTL 5 a + f t b c d + e + K t + W[s]
    e := d
    d := c
    c := ROTL 30 b
    b := a
    a := T
  -- 4.
  return #v[a + H[0], b + H[1], c + H[2], d + H[3], e + H[4]]

/-- 6.1.3: `H^(N)` from `H^(0)` and the blocks. -/
def hashComputation {N : Nat} (H0 : Vector (Word 32) 5) (M : Vector (Block 32) N) :
    Vector (Word 32) 5 := Id.run do
  let mut H := H0
  for i in List.finRange N do
    H := processBlock H M[i]
  return H

/-- 6.1.3: the digest. -/
def SHA1 (M : Bits) (h : M.length < 2 ^ 64 := by bound) : Vector Bool 160 :=
  let H := hashComputation H0 (parse512 (pad512 M))
  bitsMsb H[0] ++ bitsMsb H[1] ++ bitsMsb H[2] ++ bitsMsb H[3] ++
    bitsMsb H[4]

end Alternate

/-- 6.2.2, step 1: the first `t` words of the message schedule. -/
def SHA256.schedule (M : Block 32) : (t : Nat) → Vector (Word 32) t
  | 0 => #v[]
  | t + 1 =>
    let W := schedule M t
    W.push (if h : t ≤ 15 then M[t] else σ1 W[t - 2] + W[t - 7] + σ0 W[t - 15] + W[t - 16])

/-- 6.2.2: `H^(i)` from `H = H^(i-1)` and `M = M^(i)`. -/
def SHA256.processBlock (H : Vector (Word 32) 8) (M : Block 32) : Vector (Word 32) 8 := Id.run do
  -- 1.
  let W := schedule M 64
  -- 2.
  let mut a := H[0]
  let mut b := H[1]
  let mut c := H[2]
  let mut d := H[3]
  let mut e := H[4]
  let mut f := H[5]
  let mut g := H[6]
  let mut h := H[7]
  -- 3.
  for t in List.finRange 64 do
    let T1 := h + Sigma1 e + Ch e f g + K[t] + W[t]
    let T2 := Sigma0 a + Maj a b c
    h := g
    g := f
    f := e
    e := d + T1
    d := c
    c := b
    b := a
    a := T1 + T2
  -- 4.
  return #v[a + H[0], b + H[1], c + H[2], d + H[3], e + H[4], f + H[5], g + H[6], h + H[7]]

/-- 6.2.2: `H^(N)` from `H^(0)` and the blocks. -/
def SHA256.hashComputation {N : Nat} (H0 : Vector (Word 32) 8) (M : Vector (Block 32) N) :
    Vector (Word 32) 8 := Id.run do
  let mut H := H0
  for i in List.finRange N do
    H := processBlock H M[i]
  return H

/-- 6.2.1, and the digest of 6.2.2. -/
def SHA256 (M : Bits) (h : M.length < 2 ^ 64 := by bound) : Vector Bool 256 :=
  -- 1., 2.
  let H := SHA256.hashComputation SHA256.H0 (parse512 (pad512 M))
  bitsMsb H[0] ++ bitsMsb H[1] ++ bitsMsb H[2] ++ bitsMsb H[3] ++
    bitsMsb H[4] ++ bitsMsb H[5] ++ bitsMsb H[6] ++ bitsMsb H[7]

/-- 6.3. -/
def SHA224 (M : Bits) (h : M.length < 2 ^ 64 := by bound) : Vector Bool 224 :=
  -- 1.
  let H := SHA256.hashComputation SHA224.H0 (parse512 (pad512 M))
  -- 2.
  bitsMsb H[0] ++ bitsMsb H[1] ++ bitsMsb H[2] ++ bitsMsb H[3] ++
    bitsMsb H[4] ++ bitsMsb H[5] ++ bitsMsb H[6]

/-- 6.4.2, step 1: the first `t` words of the message schedule. -/
def SHA512.schedule (M : Block 64) : (t : Nat) → Vector (Word 64) t
  | 0 => #v[]
  | t + 1 =>
    let W := schedule M t
    W.push (if h : t ≤ 15 then M[t] else σ1 W[t - 2] + W[t - 7] + σ0 W[t - 15] + W[t - 16])

/-- 6.4.2: `H^(i)` from `H = H^(i-1)` and `M = M^(i)`. -/
def SHA512.processBlock (H : Vector (Word 64) 8) (M : Block 64) : Vector (Word 64) 8 := Id.run do
  -- 1.
  let W := schedule M 80
  -- 2.
  let mut a := H[0]
  let mut b := H[1]
  let mut c := H[2]
  let mut d := H[3]
  let mut e := H[4]
  let mut f := H[5]
  let mut g := H[6]
  let mut h := H[7]
  -- 3.
  for t in List.finRange 80 do
    let T1 := h + Sigma1 e + Ch e f g + K[t] + W[t]
    let T2 := Sigma0 a + Maj a b c
    h := g
    g := f
    f := e
    e := d + T1
    d := c
    c := b
    b := a
    a := T1 + T2
  -- 4.
  return #v[a + H[0], b + H[1], c + H[2], d + H[3], e + H[4], f + H[5], g + H[6], h + H[7]]

/-- 6.4.2: `H^(N)` from `H^(0)` and the blocks. -/
def SHA512.hashComputation {N : Nat} (H0 : Vector (Word 64) 8) (M : Vector (Block 64) N) :
    Vector (Word 64) 8 := Id.run do
  let mut H := H0
  for i in List.finRange N do
    H := processBlock H M[i]
  return H

/-- 6.4.2: the digest `H_0^(N) || … || H_7^(N)`, which 6.6 and 6.7 truncate. -/
def SHA512.digest (H : Vector (Word 64) 8) : Vector Bool 512 :=
  bitsMsb H[0] ++ bitsMsb H[1] ++ bitsMsb H[2] ++ bitsMsb H[3] ++
    bitsMsb H[4] ++ bitsMsb H[5] ++ bitsMsb H[6] ++ bitsMsb H[7]

/-- 6.4.1. -/
def SHA512 (M : Bits) (h : M.length < 2 ^ 128 := by bound) : Vector Bool 512 :=
  -- 1., 2.
  SHA512.digest (SHA512.hashComputation SHA512.H0 (parse1024 (pad1024 M)))

/-- 6.5. -/
def SHA384 (M : Bits) (h : M.length < 2 ^ 128 := by bound) : Vector Bool 384 :=
  -- 1.
  let H := SHA512.hashComputation SHA384.H0 (parse1024 (pad1024 M))
  -- 2.
  bitsMsb H[0] ++ bitsMsb H[1] ++ bitsMsb H[2] ++ bitsMsb H[3] ++
    bitsMsb H[4] ++ bitsMsb H[5]

/-- 6.6. -/
def SHA512_224 (M : Bits) (h : M.length < 2 ^ 128 := by bound) : Vector Bool 224 :=
  -- 1.
  let H := SHA512.hashComputation SHA512_224.H0 (parse1024 (pad1024 M))
  -- 2.
  first 224 (SHA512.digest H)

/-- 6.7. -/
def SHA512_256 (M : Bits) (h : M.length < 2 ^ 128 := by bound) : Vector Bool 256 :=
  -- 1.
  let H := SHA512.hashComputation SHA512_256.H0 (parse1024 (pad1024 M))
  -- 2.
  first 256 (SHA512.digest H)

/-! ## 5.3.6 SHA-512/t -/

/-- 5.3.6: the values of `t`. -/
class Truncation (t : Nat) : Prop where
  mem : 0 < t ∧ t < 512 ∧ t ≠ 384

/-- 5.3.6: `t` in decimal, without a leading zero, and the ASCII string “SHA-512/t”. -/
def SHA512_t.decimal (t : Nat) : List Char :=
  if t < 10 then [t.digitChar] else decimal (t / 10) ++ [(t % 10).digitChar]
def SHA512_t.name (t : Nat) : Bytes := ("SHA-512/".toList ++ decimal t).map fun c => .ofNat 8 c.toNat

theorem SHA512_t.length_name (t : Nat) [Truncation t] : (name t).length ≤ 11 :=
  (by decide +kernel : ∀ t < 512, (name t).length ≤ 11) t Truncation.mem.2.1

/-- 5.3.6: the SHA-512/t IV generation function. -/
def SHA512_t.H0 (t : Nat) [Truncation t] : Vector (Word 64) 8 :=
  let H0' := SHA512.H0
  let H0'' := H0'.map (· ^^^ 0xa5a5a5a5a5a5a5a5)
  SHA512.hashComputation H0'' (parse1024 (pad1024 (bitsOfBytesMsb (name t))
    (by have := length_name t; rw [length_bitsOfBytesMsb]; omega)))

/-- 5.3.6: SHA-512/t. -/
def SHA512_t (t : Nat) [Truncation t] (M : Bits) (h : M.length < 2 ^ 128 := by bound) : Vector Bool t :=
  first t (SHA512.digest (SHA512.hashComputation (SHA512_t.H0 t) (parse1024 (pad1024 M))))
    (by have := Truncation.mem (t := t); bound)

/-! ## The functions on bytes -/

/-- Figure 1: block size, digest size and message size, in bytes. The bits of a byte are read as in the
examples of 5.1, the most significant first. -/
abbrev SHA1.bytes : Hash := .ofBitsMsb 64 20 (2 ^ 61) @SHA1
abbrev SHA224.bytes : Hash := .ofBitsMsb 64 28 (2 ^ 61) @SHA224
abbrev SHA256.bytes : Hash := .ofBitsMsb 64 32 (2 ^ 61) @SHA256
abbrev SHA384.bytes : Hash := .ofBitsMsb 128 48 (2 ^ 125) @SHA384
abbrev SHA512.bytes : Hash := .ofBitsMsb 128 64 (2 ^ 125) @SHA512
abbrev SHA512_224.bytes : Hash := .ofBitsMsb 128 28 (2 ^ 125) @SHA512_224
abbrev SHA512_256.bytes : Hash := .ofBitsMsb 128 32 (2 ^ 125) @SHA512_256

end Standards.Fips180
