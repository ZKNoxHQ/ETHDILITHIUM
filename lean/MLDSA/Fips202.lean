/- SPDX-License-Identifier: MIT -/
import Std

/-!
# FIPS 202, SHAKE128 and SHAKE256

Transcription of the parts of NIST FIPS 202, SHA-3 Standard: Permutation-Based
Hash and Extendable-Output Functions (August 2015), that define SHAKE128 and
SHAKE256: the state arrays of Section 3.1, the five step mappings and
KECCAK-p of Sections 3.2 to 3.4, the sponge construction of Section 4, the
padding of Section 5.1, KECCAK[c] of Section 5.2 and the two XOFs of
Section 6.2. Every definition names what it transcribes, and the comments at
the end of the lines are the step numbers of the algorithm. Nothing in this
file refers to the model of `Shake.lean`, to bytes or to 64-bit words: it is
the reference of `MLDSA/Nist/Sponge.lean`.

Conventions.

* A string is a list of bits. X[i] is `X.getD i false`.
* Only the width b = 1600 of KECCAK[c] is transcribed, so w = 64 and l = 6.
* A state array A is stored as its string of Section 3.1.3. `bit A x y z` is
  A[x, y, z] by the formula of Section 3.1.2, and `state f` is the state array
  with A[x, y, z] = f x y z, written out as its lanes and planes.
* `mod` is the mathematical residue: `imod m n` is m mod n in 0, ..., n - 1
  for an integer m.
* The loop of steps 8 to 10 of Algorithm 8 runs until d bits are out. Each
  pass adds r bits, so d + 1 passes are enough: this is the first argument of
  `squeezeLoop`.
-/

namespace MLDSA.FIPS202

/-! ## State arrays (Section 3.1) -/

/-- The width of the permutation KECCAK-p[1600, 24] (Table 1). -/
def b : Nat := 1600

/-- w = b/25, the lane size (Table 1). -/
def w : Nat := 64

/-- l = log2(b/25) (Table 1). -/
def l : Nat := 6

/-- m mod n, for an integer m and a positive integer n. -/
def imod (m : Int) (n : Nat) : Nat := (m % (n : Int)).toNat

/-- A state array, stored as its string S. -/
abbrev State := Array Bool

/-- Section 3.1.2: A[x, y, z] = S[w(5y + x) + z]. -/
def bit (A : State) (x y z : Nat) : Bool := A.getD (w * (5 * y + x) + z) false

/-- Section 3.1.3: Lane(i, j) = A[i, j, 0] || A[i, j, 1] || ... || A[i, j, w-1]. -/
def Lane (f : Nat → Nat → Nat → Bool) (i j : Nat) : List Bool :=
  (List.range w).map fun z => f i j z

/-- Section 3.1.3: Plane(j) = Lane(0, j) || Lane(1, j) || ... || Lane(4, j). -/
def Plane (f : Nat → Nat → Nat → Bool) (j : Nat) : List Bool :=
  (List.range 5).flatMap fun i => Lane f i j

/-- Section 3.1.3: S = Plane(0) || Plane(1) || ... || Plane(4), for the state
array with A[x, y, z] = f x y z. -/
def state (f : Nat → Nat → Nat → Bool) : State :=
  ((List.range 5).flatMap fun j => Plane f j).toArray

/-! ## Step mappings (Section 3.2) -/

/-- Algorithm 1, θ(A). -/
def theta (A : State) : State :=
  let C := fun (x z : Nat) =>
    xor (xor (xor (xor (bit A x 0 z) (bit A x 1 z)) (bit A x 2 z)) (bit A x 3 z)) (bit A x 4 z)   -- 1
  let D := fun (x z : Nat) =>
    xor (C (imod ((x : Int) - 1) 5) z) (C ((x + 1) % 5) (imod ((z : Int) - 1) w))              -- 2
  state fun x y z => xor (bit A x y z) (D x z)                                                  -- 3

/-- Algorithm 2, ρ(A). The fold carries A′ and (x, y). -/
def rho (A : State) : State :=
  let A0 := state fun x y z => if x = 0 ∧ y = 0 then bit A 0 0 z else false     -- 1
  let last := (List.range 24).foldl (fun (s : State × Nat × Nat) t =>           -- 3
    let (A', x, y) := s
    (state fun i j z =>
        if i = x ∧ j = y then
          bit A x y (imod ((z : Int) - (((t + 1) * (t + 2) / 2 : Nat) : Int)) w)   -- a
        else bit A' i j z,
      y, (2 * x + 3 * y) % 5))                                                  -- b
    (A0, 1, 0)                                                                  -- 2
  last.1                                                                        -- 4

/-- Algorithm 3, π(A). -/
def pi (A : State) : State :=
  state fun x y z => bit A ((x + 3 * y) % 5) x z                               -- 1

/-- Algorithm 4, χ(A). The product is the AND of two bits. -/
def chi (A : State) : State :=
  state fun x y z =>
    xor (bit A x y z) (xor (bit A ((x + 1) % 5) y z) true && bit A ((x + 2) % 5) y z)   -- 1

/-- Algorithm 5, rc(t). -/
def rc (t : Nat) : Bool :=
  if t % 255 = 0 then true                                                      -- 1
  else
    let R := (List.range (t % 255)).foldl (fun (R : List Bool) _ =>             -- 3
      let R := false :: R                                                       -- a
      let R := R.set 0 (xor (R.getD 0 false) (R.getD 8 false))                  -- b
      let R := R.set 4 (xor (R.getD 4 false) (R.getD 8 false))                  -- c
      let R := R.set 5 (xor (R.getD 5 false) (R.getD 8 false))                  -- d
      let R := R.set 6 (xor (R.getD 6 false) (R.getD 8 false))                  -- e
      R.take 8)                                                                 -- f
      [true, false, false, false, false, false, false, false]                   -- 2
    R.getD 0 false                                                              -- 4

/-- Algorithm 6, lines 2 and 3: the bit z of RC for the round index ir. -/
def RC (ir z : Nat) : Bool :=
  (List.range (l + 1)).any fun j => decide (z = 2 ^ j - 1) && rc (j + 7 * ir)

/-- Algorithm 6, ι(A, ir). -/
def iota (A : State) (ir : Nat) : State :=
  state fun x y z =>
    if x = 0 ∧ y = 0 then xor (bit A 0 0 z) (RC ir z)                           -- 4
    else bit A x y z                                                            -- 1

/-! ## KECCAK-p (Section 3.3) -/

/-- Rnd(A, ir) = ι(χ(π(ρ(θ(A)))), ir). -/
def Rnd (A : State) (ir : Nat) : State := iota (chi (pi (rho (theta A)))) ir

/-- Algorithm 7, KECCAK-p[1600, nr](S). -/
def KeccakP (nr : Nat) (S : List Bool) : List Bool :=
  let A := state fun x y z => S.getD (w * (5 * y + x) + z) false                -- 1
  let A := (List.range nr).foldl (fun A i => Rnd A (12 + 2 * l - nr + i)) A     -- 2
  A.toList                                                                      -- 3, 4

/-! ## Sponge construction (Section 4) and padding (Section 5.1) -/

/-- Algorithm 9, pad10*1(x, m). -/
def pad101 (x m : Nat) : List Bool :=
  let j := imod (-(m : Int) - 2) x                                              -- 1
  [true] ++ List.replicate j false ++ [true]                                    -- 2

/-- Algorithm 8, steps 8 to 10, at most `fuel` times. -/
def squeezeLoop (f : List Bool → List Bool) (r d : Nat) :
    Nat → List Bool → List Bool → List Bool
  | 0, _, Z => Z.take d
  | fuel + 1, S, Z =>
    let Z := Z ++ S.take r                                                      -- 8
    if d ≤ Z.length then Z.take d                                               -- 9
    else squeezeLoop f r d fuel (f S) Z                                         -- 10

/-- Algorithm 8, SPONGE[f, pad, r](N, d), for b = 1600. -/
def Sponge (f : List Bool → List Bool) (pad : Nat → Nat → List Bool) (r : Nat)
    (N : List Bool) (d : Nat) : List Bool :=
  let P := N ++ pad r N.length                                                  -- 1
  let n := P.length / r                                                         -- 2
  let c := b - r                                                                -- 3
  let S := (List.range n).foldl (fun S i =>                                     -- 6
    f (List.zipWith xor S ((P.drop (i * r)).take r ++ List.replicate c false)))    -- 4
    (List.replicate b false)                                                    -- 5
  squeezeLoop f r d (d + 1) S []                                                -- 7-10

/-! ## KECCAK[c] and the SHA-3 XOFs (Sections 5.2 and 6.2) -/

/-- KECCAK[c](N, d) = SPONGE[KECCAK-p[1600, 24], pad10*1, 1600 - c](N, d). -/
def Keccak (c : Nat) (N : List Bool) (d : Nat) : List Bool :=
  Sponge (KeccakP 24) pad101 (1600 - c) N d

/-- SHAKE128(M, d) = KECCAK[256](M || 1111, d). -/
def SHAKE128 (M : List Bool) (d : Nat) : List Bool :=
  Keccak 256 (M ++ [true, true, true, true]) d

/-- SHAKE256(M, d) = KECCAK[512](M || 1111, d). -/
def SHAKE256 (M : List Bool) (d : Nat) : List Bool :=
  Keccak 512 (M ++ [true, true, true, true]) d

end MLDSA.FIPS202
