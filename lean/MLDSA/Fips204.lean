/- SPDX-License-Identifier: MIT -/
import MLDSA.Key
import MLDSA.Fips202

/-!
# FIPS 204, ML-DSA.Verify

Transcription of the verification half of NIST FIPS 204, Module-Lattice-Based
Digital Signature Standard (13 August 2024). Every definition names the
algorithm of the standard that it transcribes, and the comments at the end
of the lines are the line numbers of that algorithm. Nothing in this file
refers to Noble, to the EVM or to the expanded key: it is the reference of
`MLDSA/Nist.lean`.

Conventions.

* The parameter sets ML-DSA-44, ML-DSA-65 and ML-DSA-87 are the three values
  of `Level`. `table1` checks `Params.lean` against Table 1.
* A polynomial of R, R_q or T_q is the array of its 256 integer coefficients:
  `poly f` has the coefficients f 0, ..., f 255 and `coeff a j` is coefficient
  j. A vector is a list of polynomials.
* H is SHAKE256 and G is SHAKE128. They are the fields of `Xof`: `hash` is
  H(str, ℓ), `ball seed` is the output stream of H behind SampleInBall and
  `matrix seed` the output stream of G behind RejNTTPoly. The incremental
  calls Init, Absorb and Squeeze read such a stream from its start. The
  algorithms take the XOFs as a parameter; `shake` at the end of the file is
  the XOF of the standard, from the transcription of FIPS 202 in `Fips202.lean`.
* A stream is a finite list of bytes. Appendix C lets an implementation bound
  the XOF output of RejNTTPoly and SampleInBall, with limits no lower than
  894 and 221 bytes (Table 3). A Squeeze past the end of the stream is that
  bound being hit. It makes the algorithm return `none`, which is never a
  verdict on the signature.
* Messages are byte strings. The standard writes M as a bit string and
  concatenates bits in Algorithms 3 and 8; on whole bytes this is the
  concatenation of the bytes.
-/

namespace MLDSA.FIPS204

/-! ## Parameters (Section 4, Table 1) -/

/-- d, the number of bits dropped from t. -/
def d : Nat := 13

/-- ζ, a 512th root of unity in Z_q. -/
def zeta : Nat := 1753

/-- λ, the collision strength of c̃. -/
def lambda : Level → Nat | .l44 => 128 | .l65 => 192 | .l87 => 256

/-- η, the private key range. Verification uses it only through β = τ·η. -/
def eta : Level → Nat | .l44 => 2 | .l65 => 4 | .l87 => 2

/-- bitlen a, the bit length of a positive integer (Section 2.3), for a < 2^32. -/
def bitlen (a : Nat) : Nat := ((List.range 32).filter fun i => 2 ^ i ≤ a).length

/-- Table 1, for the fields of `Level` that verification reads. -/
theorem table1 (p : Level) :
    q = 2 ^ 23 - 2 ^ 13 + 1 ∧
    p.tau = (match p with | .l44 => 39 | .l65 => 49 | .l87 => 60) ∧
    p.gamma1 = (match p with | .l44 => 2 ^ 17 | _ => 2 ^ 19) ∧
    p.gamma2 = (match p with | .l44 => (q - 1) / 88 | _ => (q - 1) / 32) ∧
    (p.k, p.l) = (match p with | .l44 => (4, 4) | .l65 => (6, 5) | .l87 => (8, 7)) ∧
    p.beta = p.tau * eta p ∧
    p.omega = (match p with | .l44 => 80 | .l65 => 55 | .l87 => 75) := by
  cases p <;> decide

/-- The polynomial with coefficients f 0, ..., f 255. -/
def poly (f : Nat → Int) : Array Int := Array.ofFn fun j : Fin 256 => f j

/-- Coefficient j of a polynomial. -/
def coeff (a : Array Int) (j : Nat) : Int := a.getD j 0

/-! ## Conversions (Section 7.1) -/

/-- Algorithm 9, IntegerToBits(x, α): the α low bits of x, least significant first. -/
def IntegerToBits : Nat → Nat → List Bool
  | _, 0 => []
  | x, α + 1 => decide (x % 2 = 1) :: IntegerToBits (x / 2) α    -- 3, 4

/-- Algorithm 10, BitsToInteger(y, α). The loop reads y[α-1] first. -/
def BitsToInteger (y : List Bool) (α : Nat) : Nat :=
  (y.take α).foldr (fun b x => 2 * x + b.toNat) 0                -- 1-4

/-- Algorithm 11, IntegerToBytes(x, α). -/
def IntegerToBytes : Nat → Nat → Bytes
  | _, 0 => []
  | x, α + 1 => UInt8.ofNat (x % 256) :: IntegerToBytes (x / 256) α    -- 3, 4

/-- Algorithm 12, BitsToBytes(y): byte ⌊i/8⌋ receives y[i]·2^(i mod 8). -/
def BitsToBytes (y : List Bool) : Bytes :=
  (List.range ((y.length + 7) / 8)).map fun n =>
    UInt8.ofNat (BitsToInteger (y.drop (8 * n)) 8)               -- 2-4

/-- Algorithm 13, BytesToBits(z). -/
def BytesToBits (z : Bytes) : List Bool :=
  z.flatMap fun b => IntegerToBits b.toNat 8                     -- 2-7

/-- Algorithm 14, CoeffFromThreeBytes(b0, b1, b2). `none` is ⊥. -/
def CoeffFromThreeBytes (b0 b1 b2 : UInt8) : Option Nat :=
  let b2' := if b2.toNat > 127 then b2.toNat - 128 else b2.toNat    -- 1-4
  let z := 2 ^ 16 * b2' + 2 ^ 8 * b1.toNat + b0.toNat               -- 5
  if z < q then some z else none                                    -- 6-8

/-! ## Encodings (Section 7.1 and 7.2) -/

/-- Algorithm 16, SimpleBitPack(w, b), for coefficients in [0, b]. -/
def SimpleBitPack (w : Array Int) (b : Nat) : Bytes :=
  BitsToBytes ((List.range 256).flatMap fun i =>
    IntegerToBits (coeff w i).toNat (bitlen b))                  -- 1-5

/-- Algorithm 18, SimpleBitUnpack(v, b). -/
def SimpleBitUnpack (v : Bytes) (b : Nat) : Array Int :=
  let c := bitlen b                                              -- 1
  let z := BytesToBits v                                         -- 2
  poly fun i => BitsToInteger (z.drop (i * c)) c                 -- 3-5

/-- Algorithm 19, BitUnpack(v, a, b). -/
def BitUnpack (v : Bytes) (a b : Nat) : Array Int :=
  let c := bitlen (a + b)                                        -- 1
  let z := BytesToBits v                                         -- 2
  poly fun i => (b : Int) - BitsToInteger (z.drop (i * c)) c     -- 3-5

/-- y[i] as an integer. -/
def byteAt (y : Bytes) (i : Nat) : Nat := (y.getD i 0).toNat

/-- Algorithm 21, lines 7 to 14: the while loop of one polynomial, entered
with `Index` and run `n` times. `none` is ⊥. -/
def hintWhile (y : Bytes) (First : Nat) (row : Nat → Bool) (Index : Nat) :
    Nat → Option (Nat → Bool)
  | 0 => some row
  | n + 1 =>
    if Index > First ∧ byteAt y (Index - 1) ≥ byteAt y Index then none    -- 8-11
    else
      let position := byteAt y Index
      hintWhile y First
        (fun j => if j = position then true else row j)                   -- 12
        (Index + 1) n                                                     -- 13

/-- Algorithm 21, lines 3 to 15, for the `n` polynomials from `i` on.
Returns the polynomials and the final value of Index. -/
def hintFor (p : Level) (y : Bytes) :
    Nat → Nat → Nat → Option (List (Nat → Bool) × Nat)
  | _, 0, Index => some ([], Index)
  | i, n + 1, Index =>
    let stop := byteAt y (p.omega + i)
    if stop < Index ∨ stop > p.omega then none                            -- 4
    else
      match hintWhile y Index (fun _ => false) Index (stop - Index) with  -- 6-14
      | none => none
      | some row =>
        match hintFor p y (i + 1) n stop with
        | none => none
        | some (rows, last) => some (row :: rows, last)

/-- Algorithm 21, HintBitUnpack(y). `none` is ⊥. -/
def HintBitUnpack (p : Level) (y : Bytes) : Option (List (Nat → Bool)) :=
  match hintFor p y 0 p.k 0 with                                          -- 1-15
  | none => none
  | some (h, Index) =>
    if ((y.take p.omega).drop Index).all (· == 0) then some h else none   -- 16-20

/-- Algorithm 23, pkDecode(pk). -/
def pkDecode (p : Level) (pk : Bytes) : Bytes × List (Array Int) :=
  let n := 32 * (bitlen (q - 1) - d)
  let rho := pk.take 32                                                   -- 1
  let t1 := (List.range p.k).map fun i =>
    SimpleBitUnpack ((pk.drop (32 + i * n)).take n)
      (2 ^ (bitlen (q - 1) - d) - 1)                                      -- 2-4
  (rho, t1)

/-- Algorithm 27, sigDecode(σ). -/
def sigDecode (p : Level) (sigma : Bytes) :
    Bytes × List (Array Int) × Option (List (Nat → Bool)) :=
  let n := 32 * (1 + bitlen (p.gamma1 - 1))
  let cTilde := sigma.take (lambda p / 4)                                 -- 1
  let z := (List.range p.l).map fun i =>
    BitUnpack ((sigma.drop (lambda p / 4 + i * n)).take n)
      (p.gamma1 - 1) p.gamma1                                             -- 2-4
  let y := (sigma.drop (lambda p / 4 + p.l * n)).take (p.omega + p.k)     -- 1
  (cTilde, z, HintBitUnpack p y)                                          -- 5

/-- Algorithm 28, w1Encode(w1). -/
def w1Encode (p : Level) (w1 : List (Array Int)) : Bytes :=
  (List.range p.k).flatMap fun i =>
    SimpleBitPack (w1.getD i #[]) ((q - 1) / (2 * p.gamma2) - 1)          -- 2-4

/-! ## Sampling (Section 7.3) -/

/-- Algorithm 29, lines 7 to 10: Squeeze one byte j, again while j > i. -/
def squeezeIndex (i : Nat) : Bytes → Option (Nat × Bytes)
  | [] => none
  | b :: ctx => if b.toNat > i then squeezeIndex i ctx else some (b.toNat, ctx)

/-- Algorithm 29, lines 6 to 13, for `n` values of i. -/
def ballFor (h : List Bool) (tau : Nat) :
    Nat → Nat → Bytes → Array Int → Option (Array Int)
  | 0, _, _, c => some c
  | n + 1, i, ctx, c =>
    match squeezeIndex i ctx with                                         -- 7-10
    | none => none
    | some (j, ctx) =>
      let c := c.setIfInBounds i (coeff c j)                              -- 11
      let c := c.setIfInBounds j
        (if h.getD (i + tau - 256) false then -1 else 1)                  -- 12
      ballFor h tau n (i + 1) ctx c

/-- Algorithm 29, SampleInBall(ρ). -/
def SampleInBall (p : Level) (H : Xof) (rho : Bytes) : Option (Array Int) :=
  let ctx := H.ball rho                                                   -- 2, 3
  if ctx.length < 8 then none
  else
    let s := ctx.take 8                                                   -- 4
    let h := BytesToBits s                                                -- 5
    ballFor h p.tau p.tau (256 - p.tau) (ctx.drop 8) (poly fun _ => 0)    -- 1, 6-13

/-- Algorithm 30, lines 4 to 10: the while loop, `n` coefficients to go. -/
def rejWhile : Nat → Bytes → Option (List Nat)
  | 0, _ => some []
  | n + 1, s0 :: s1 :: s2 :: ctx =>                                       -- 5
    match CoeffFromThreeBytes s0 s1 s2 with                               -- 6
    | some a => (rejWhile n ctx).map (a :: ·)                             -- 7-9
    | none => rejWhile (n + 1) ctx
  | _ + 1, _ => none

/-- Algorithm 30, RejNTTPoly(ρ). -/
def RejNTTPoly (H : Xof) (rho : Bytes) : Option (List Nat) :=
  rejWhile 256 (H.matrix rho)                                             -- 1-3

/-- Algorithm 32, ExpandA(ρ). -/
def ExpandA (p : Level) (H : Xof) (rho : Bytes) : Option (List (List (List Nat))) :=
  (List.range p.k).mapM fun r =>                                          -- 1
    (List.range p.l).mapM fun s =>                                        -- 2
      RejNTTPoly H (rho ++ IntegerToBytes s 1 ++ IntegerToBytes r 1)      -- 3, 4

/-! ## Hints (Section 7.4) -/

/-- m mod± α (Section 2.3): the representative in (-⌈α/2⌉, ⌊α/2⌋]. -/
def modpm (m : Int) (α : Nat) : Int :=
  let r := m % (α : Int)
  if r > ((α / 2 : Nat) : Int) then r - α else r

/-- ‖w‖∞ for w in Z_q (Section 2.3). -/
def normZq (w : Int) : Nat := (modpm w q).natAbs

/-- ‖z‖∞ < bound, for a vector z of ℓ polynomials. -/
def normBelow (p : Level) (z : List (Array Int)) (bound : Nat) : Bool :=
  (List.range p.l).all fun i => (List.range 256).all fun j =>
    decide (normZq (coeff (z.getD i #[]) j) < bound)

/-- Algorithm 36, Decompose(r). -/
def Decompose (p : Level) (r : Int) : Int × Int :=
  let rp := r % (q : Int)                                                 -- 1
  let r0 := modpm rp (2 * p.gamma2)                                       -- 2
  if rp - r0 = (q : Int) - 1 then (0, r0 - 1)                             -- 3-5
  else ((rp - r0) / (2 * p.gamma2 : Nat), r0)                             -- 6

/-- Algorithm 40, UseHint(h, r). -/
def UseHint (p : Level) (h : Bool) (r : Int) : Int :=
  let m : Int := ((q - 1) / (2 * p.gamma2) : Nat)                         -- 1
  let (r1, r0) := Decompose p r                                           -- 2
  if h ∧ r0 > 0 then (r1 + 1) % m                                         -- 3
  else if h ∧ r0 ≤ 0 then (r1 - 1) % m                                    -- 4
  else r1                                                                 -- 5

/-! ## NTT (Section 7.5 and Appendix B) -/

/-- Algorithm 43, BitRev8(m). -/
def BitRev8 (m : Nat) : Nat :=
  let b := IntegerToBits m 8                                              -- 1
  let bRev := (List.range 8).map fun i => b.getD (7 - i) false            -- 2-5
  BitsToInteger bRev 8                                                    -- 6

/-- zetas[k] = ζ^BitRev8(k) mod q, the table of Appendix B for k = 1 to 255. -/
def zetas (k : Nat) : Nat := zeta ^ BitRev8 k % q

/-- Algorithm 41, lines 11 to 15: the loop on j. -/
def nttFor (z : Int) (len start : Nat) (w : Array Int) : Array Int :=
  (List.range len).foldl (fun w o =>
    let j := start + o
    let t := (z * w.getD (j + len) 0) % (q : Int)                         -- 12
    let w := w.setIfInBounds (j + len) ((w.getD j 0 - t) % (q : Int))     -- 13
    w.setIfInBounds j ((w.getD j 0 + t) % (q : Int))) w                   -- 14

/-- Algorithm 41, lines 8 to 17: `while start < 256`, run `n` times. -/
def nttWhile (len : Nat) : Nat → Nat → Nat × Array Int → Nat × Array Int
  | 0, _, state => state
  | n + 1, start, (m, w) =>
    let m := m + 1                                                        -- 9
    let z := (zetas m : Int)                                              -- 10
    nttWhile len n (start + 2 * len) (m, nttFor z len start w)            -- 11-16

/-- Algorithm 41, NTT(w). The coefficients of w are read in Z_q: the standard
writes those of z and c as signed integers. `len` takes the values 128, 64,
..., 1 and `start` the 128/len multiples of 2·len below 256. -/
def NTT (w : Array Int) : Array Int :=
  let wHat := poly fun j => coeff w j % (q : Int)                         -- 1-3
  let out := [128, 64, 32, 16, 8, 4, 2, 1].foldl                          -- 4, 5, 6, 18
    (fun state len => nttWhile len (128 / len) 0 state) (0, wHat)         -- 7, 8
  out.2                                                                   -- 20

/-- Algorithm 42, lines 11 to 16: the loop on j. -/
def invFor (z : Int) (len start : Nat) (w : Array Int) : Array Int :=
  (List.range len).foldl (fun w o =>
    let j := start + o
    let t := w.getD j 0                                                   -- 12
    let w := w.setIfInBounds j ((t + w.getD (j + len) 0) % (q : Int))     -- 13
    let w := w.setIfInBounds (j + len) ((t - w.getD (j + len) 0) % (q : Int))   -- 14
    w.setIfInBounds (j + len) ((z * w.getD (j + len) 0) % (q : Int))) w   -- 15

/-- Algorithm 42, lines 8 to 18: `while start < 256`, run `n` times. -/
def invWhile (len : Nat) : Nat → Nat → Nat × Array Int → Nat × Array Int
  | 0, _, state => state
  | n + 1, start, (m, w) =>
    let m := m - 1                                                        -- 9
    let z := -(zetas m : Int)                                             -- 10
    invWhile len n (start + 2 * len) (m, invFor z len start w)            -- 11-17

/-- Algorithm 42, NTT⁻¹(ŵ). `len` takes the values 1, 2, ..., 128. -/
def NTTinv (wHat : Array Int) : Array Int :=
  let w := poly fun j => coeff wHat j                                     -- 1-3
  let out := [1, 2, 4, 8, 16, 32, 64, 128].foldl                          -- 4, 5, 6, 19
    (fun state len => invWhile len (128 / len) 0 state) (256, w)          -- 7, 8
  let f : Int := 8347681                                                  -- 21
  poly fun j => (f * coeff out.2 j) % (q : Int)                           -- 22-24

/-- Algorithm 44, AddNTT. -/
def AddNTT (a b : Array Int) : Array Int :=
  poly fun i => (coeff a i + coeff b i) % (q : Int)

/-- Algorithm 45, MultiplyNTT. -/
def MultiplyNTT (a b : Array Int) : Array Int :=
  poly fun i => (coeff a i * coeff b i) % (q : Int)

/-- The difference of two elements of T_q (line 9 of Algorithm 8). -/
def SubNTT (a b : Array Int) : Array Int :=
  poly fun i => (coeff a i - coeff b i) % (q : Int)

/-- Â[r, s] as an element of T_q. -/
def entry (A : List (List (List Nat))) (r s : Nat) : Array Int :=
  let a := (A.getD r []).getD s []
  poly fun j => (a.getD j 0 : Nat)

/-- Algorithm 48, MatrixVectorNTT(M̂, v̂). -/
def MatrixVectorNTT (p : Level) (M : Nat → Nat → Array Int) (v : List (Array Int)) :
    List (Array Int) :=
  (List.range p.k).map fun i =>                                           -- 2
    (List.range p.l).foldl (fun acc j =>                                  -- 3
      AddNTT acc (MultiplyNTT (M i j) (v.getD j #[]))) (poly fun _ => 0)  -- 1, 4

/-! ## Verification (Sections 5.3 and 6.3) -/

/-- The length of an encoded public key (Table 2 and Algorithm 22). -/
def pkLength (p : Level) : Nat := 32 + 32 * p.k * (bitlen (q - 1) - d)

/-- The length of an encoded signature (Table 2 and Algorithm 26). -/
def sigLength (p : Level) : Nat :=
  lambda p / 4 + p.l * 32 * (1 + bitlen (p.gamma1 - 1)) + p.omega + p.k

/-- Table 2: the sizes of public keys and signatures, in bytes. -/
theorem table2 (p : Level) :
    (pkLength p, sigLength p) =
      (match p with | .l44 => (1312, 2420) | .l65 => (1952, 3309) | .l87 => (2592, 4627)) := by
  cases p <;> decide

/-- Algorithm 8, ML-DSA.Verify_internal(pk, M', σ). By Section 3.6.2 an input
pk or σ of another length gives false. -/
def Verify_internal (p : Level) (H : Xof) (pk M' sigma : Bytes) : Option Bool :=
  if pk.length ≠ pkLength p ∨ sigma.length ≠ sigLength p then some false
  else
    let (rho, t1) := pkDecode p pk                                        -- 1
    let (cTilde, z, h) := sigDecode p sigma                               -- 2
    match h with
    | none => some false                                                  -- 3
    | some h =>
      match ExpandA p H rho with                                          -- 5
      | none => none
      | some AHat =>
        let tr := H.hash pk 64                                            -- 6
        let mu := H.hash (tr ++ M') 64                                    -- 7
        match SampleInBall p H cTilde with                                -- 8
        | none => none
        | some c =>
          let zHat := z.map NTT
          let cHat := NTT c
          let tHat := t1.map fun t => NTT (poly fun n => coeff t n * 2 ^ d)
          let Az := MatrixVectorNTT p (entry AHat) zHat
          -- NTT(c) ∘ NTT(t1·2^d) is ScalarVectorNTT (Algorithm 47), entry by entry
          let w'Approx := (List.range p.k).map fun i =>
            NTTinv (SubNTT (Az.getD i #[])
              (MultiplyNTT cHat (tHat.getD i #[])))                       -- 9
          let w1' := (List.range p.k).map fun i =>
            let hint := h.getD i (fun _ => false)
            let w := w'Approx.getD i #[]
            poly fun n => UseHint p (hint n) (coeff w n)                  -- 10
          let cTilde' := H.hash (mu ++ w1Encode p w1') (lambda p / 4)     -- 12
          some (normBelow p z (p.gamma1 - p.beta) && decide (cTilde = cTilde'))    -- 13

/-- Algorithm 3, ML-DSA.Verify(pk, M, σ, ctx). `none` is ⊥ on line 2, or an
XOF bound hit in Algorithm 8. -/
def Verify (p : Level) (H : Xof) (pk M sigma ctx : Bytes) : Option Bool :=
  if ctx.length > 255 then none                                           -- 1-3
  else
    let M' := IntegerToBytes 0 1 ++ IntegerToBytes ctx.length 1 ++ ctx ++ M    -- 5
    Verify_internal p H pk M' sigma                                       -- 6

/-! ## The XOFs of the standard (Section 3.7) -/

/-- H(str, ℓ) = SHAKE256(str, 8ℓ). FIPS 202 works on bit strings: the input
goes through BytesToBits and the output through BitsToBytes. -/
def H (str : Bytes) (ℓ : Nat) : Bytes :=
  BitsToBytes (FIPS202.SHAKE256 (BytesToBits str) (8 * ℓ))

/-- G(str, ℓ) = SHAKE128(str, 8ℓ). -/
def G (str : Bytes) (ℓ : Nat) : Bytes :=
  BitsToBytes (FIPS202.SHAKE128 (BytesToBits str) (8 * ℓ))

/-- The XOFs of the standard with their output cut after `blocksG` blocks of
SHAKE128 behind RejNTTPoly and `blocksH` blocks of SHAKE256 behind SampleInBall.
Successive calls of Squeeze give the bytes of one long output in order. -/
def shake (blocksG blocksH : Nat) : Xof where
  matrix seed := G seed (168 * blocksG)
  ball seed := H seed (136 * blocksH)
  hash := H

/-- ML-DSA.Verify with XOFs that are not bounded. The standard gives the
verdict `b` when Algorithm 3 returns `b` once the loops of RejNTTPoly and of
SampleInBall have ended, that is with some finite amount of XOF output. -/
def Verdict (p : Level) (pk M sigma ctx : Bytes) (b : Bool) : Prop :=
  ∃ blocksG blocksH, Verify p (shake blocksG blocksH) pk M sigma ctx = some b

end MLDSA.FIPS204
