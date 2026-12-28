/- SPDX-License-Identifier: MIT -/
import MLDSA.Fips204

set_option autoImplicit false

/-!
# L16a: the S layout of ML-DSA-44 (sring 1.0.1, keyspecific2 aa1686a) — specification

Everything here is a transcription of `sring/smath.py`, `sring/fwd.py` (`zdft8`, `body`), `sring/slab.py`
(`program`, `constants`) and `sring/inv.py` (`transforms`, `untwist_consts`), on `Nat`.

* **Math level** (`Elt`, `smul`, `rho`, `forward`, `inverse`, `junction`, `fromNtt`, `POINT`): the ring
  S = Z_q[Z]/(Z^4 + 1); an element is the function of its four lanes `u < 4` (values reduced mod q).
* **Word level** (`word`, `plantWord`, `mulmod`, `add256`, `sub256`, `phaseU`, `zdft8`, `fwdE`, `slabOut`,
  `invY`, `invN`): the exact integer computations of the kernels, as `gen.run` interprets the abstract
  instructions (ADD/SUB modulo 2^256, MULMOD modulo 2^224 + 1, the phase `((U & HI) * q) & LOU`).

The bytecode lots prove that the bytecode computes the word-level functions; L16a proves that the
word-level functions compute the math level, and that the math level is FIPS 204 (nist-lean's `NTT`,
`MultiplyNTT`, `NTTinv`).
-/

namespace L16c.S16a

/-! ## Constants (smath.py) -/

def q : Nat := 8380417
def psi : Nat := 1753
def B : Nat := 2 ^ 56
def NP : Nat := 2 ^ 224 + 1
def W256 : Nat := 2 ^ 256
def ONES : Nat := 1 + B + B ^ 2 + B ^ 3
/-- Bits 23 to 55 of each lane (`smath.HIGH`, resident `HI`). -/
def HIGH : Nat := (B - 2 ^ 23) * ONES
/-- Bits 0 to 22 of each lane (`smath.LOW`). -/
def LOW : Nat := (2 ^ 23 - 1) * ONES
/-- `LOW << 56` (resident `LOU`): the residues one lane up. -/
def LOU : Nat := LOW * B
/-- q^-1 mod 2^56. -/
def QINV : Nat := 2885530886873089
/-- 2^-56 mod 2^224 + 1 (`fwd.BINV`). -/
def BINV : Nat := NP - B ^ 3
/-- 64^-1 mod q. -/
def inv64 : Nat := 8249473
def GAMMA1 : Nat := 2 ^ 17
def GAMMA2 : Nat := (q - 1) / 88
/-- `fwd.A_IN`: lanes of a forward input are at most q + gamma1. -/
def A_IN : Nat := q + GAMMA1

/-- Sum of `f i` for `i < n`. -/
def sumN : Nat → (Nat → Nat) → Nat
  | 0, _ => 0
  | n + 1, f => sumN n f + f n

/-- The 8-bit reversal (`smath.brv8`). -/
def brv8 (i : Nat) : Nat :=
  (List.range 8).foldl (fun acc b => acc + (i / 2 ^ b % 2) * 2 ^ (7 - b)) 0

/-- `smath.R`: psi^(2j + 1), the roots of X^256 + 1. -/
def R (j : Nat) : Nat := psi ^ (2 * j + 1) % q
/-- `smath.EPS`: the values of Z = X^64 at the four roots of Z^4 + 1. -/
def EPS (k : Nat) : Nat := R k ^ 64 % q

/-- `smath.VINV[k][u]`: lane u of the element of S with value 1 at EPS k and 0 at the others. -/
def VINV (k u : Nat) : Nat :=
  ([[6285313, 1154726, 2988160, 5343911], [6285313, 5343911, 5392257, 1154726],
    [6285313, 7225691, 2988160, 3036506], [6285313, 3036506, 5392257, 7225691]].getD k []).getD u 0

/-! ## The ring S -/

/-- An element of S: its lanes `u < 4` (coefficients of Z^u). -/
abbrev Elt := Nat → Nat

/-- The value of an element at Z = EPS k (`smath.values`). -/
def sval (a : Elt) (k : Nat) : Nat :=
  (a 0 + a 1 * EPS k + a 2 * EPS k ^ 2 + a 3 * EPS k ^ 3) % q

/-- `smath.from_values`. -/
def fromValues (v : Nat → Nat) : Elt := fun u =>
  (v 0 * VINV 0 u + v 1 * VINV 1 u + v 2 * VINV 2 u + v 3 * VINV 3 u) % q

/-- Product in S (`smath.smul`): lane u takes a_i b_j for i + j = u and minus a_i b_j for i + j = u + 4. -/
def smulI (a b : Elt) (u : Nat) : Int :=
  ((List.range 4).foldl (fun acc i =>
    if i ≤ u then acc + (a i : Int) * (b (u - i) : Int) else acc - (a i : Int) * (b (u + 4 - i) : Int)) 0)

def smul (a b : Elt) : Elt := fun u => (smulI a b u % (q : Int)).toNat

/-- `smath.sscale`. -/
def sscale (a : Elt) (w : Nat) : Elt := fun u => a u * w % q
/-- Minus an element (`sscale a (q - 1)`). -/
def sneg (a : Elt) : Elt := fun u => a u * (q - 1) % q
/-- `smath.ssum` of `f 0, ..., f (n - 1)`. -/
def ssum (n : Nat) (f : Nat → Elt) : Elt := fun u => sumN n (fun i => f i u) % q

/-- `smath.rho e` = rho^e, rho = from_values(R[0..3]); exponents modulo 512. -/
def rho (e : Nat) : Elt := fromValues fun k => R k ^ (e % 512) % q
/-- rho^e for an integer exponent (`smath.rho` with a negative argument). -/
def rhoI (e : Int) : Elt := rho (e % 512).toNat

/-! ## The transforms (smath.forward, inverse, junction, from_ntt) -/

/-- `smath.words`: word v holds coefficients v, v + 64, v + 128, v + 192. -/
def words (p : Nat → Nat) (v : Nat) : Elt := fun u => p (v + 64 * u)

/-- `smath.forward`: E_n = P(rho^(8 n + 1)) = sum over v of P_v rho^((8 n + 1) v). -/
def forward (p : Nat → Nat) (n : Nat) : Elt :=
  ssum 64 fun v => smul (words p v) (rho ((8 * n + 1) * v))

/-- `smath.inverse`, coefficient j = v + 64 u of the polynomial. -/
def inverse (e : Nat → Elt) (j : Nat) : Nat :=
  ssum 64 (fun n => smul (e n) (rhoI (-(((8 * n + 1) * (j % 64) : Nat) : Int)))) (j / 64) * inv64 % q

/-- `smath.junction`: D_(n0,u) = sum over n1 of E_(n0 + 8 n1) Z^(-n1 u), at index n0 + 8 u. -/
def junction (e : Nat → Elt) (idx : Nat) : Elt :=
  ssum 8 fun n1 => smul (e (idx % 8 + 8 * n1)) (rhoI (-((64 * n1 * (idx / 8) : Nat) : Int)))

/-- `smath.POINT[n][k]`: the FIPS 204 NTT index of the value of point n at EPS k. -/
def POINT (n k : Nat) : Nat := brv8 (((2 * k + 1) * (8 * n + 1) % 512 - 1) / 2)

/-- `smath.from_ntt`: the 64 elements of S of a polynomial given by its NTT. -/
def fromNtt (v : Nat → Nat) (n : Nat) : Elt := fromValues fun k => v (POINT n k)

/-- The second half of the inverse, from the junction words (`inv.py` docstring):
w_(u + 8 k) = rho^-u Y^-k / 64 * sum over n0 of D_(n0,u) Y^(-n0 u) Z^(-n0 k), as the element of word
v = u + 8 k (lanes: coefficients v + 64 u'). Here `invTw u n0` = rho^-((8 n0 + 1) u) / 64 is the twiddle,
the transform has roots Z^-(n0 k) and the untwist is Y^-k = rho^(-8 k). -/
def invTw (u n0 : Nat) : Elt := sscale (rhoI (-(((8 * n0 + 1) * u : Nat) : Int))) inv64
def invPre (D : Nat → Elt) (v : Nat) : Elt :=
  ssum 8 fun n0 => smul (smul (D (n0 + 8 * (v % 8))) (invTw (v % 8) n0)) (rhoI (-((64 * n0 * (v / 8) : Nat) : Int)))
def invWord (D : Nat → Elt) (v : Nat) : Elt := smul (invPre D v) (rhoI (-((8 * (v / 8) : Nat) : Int)))

/-! ## FIPS 204 (nist-lean) -/

/-- Entry i of nist-lean's NTT of the polynomial with coefficients p 0, ..., p 255. -/
def nttOf (p : Nat → Nat) (i : Nat) : Nat :=
  ((MLDSA.FIPS204.NTT (MLDSA.FIPS204.poly fun j => (p j : Int))).getD i 0).toNat

/-- Coefficient j of nist-lean's NTT⁻¹ of the vector v 0, ..., v 255. -/
def nttInvOf (v : Nat → Nat) (j : Nat) : Nat :=
  ((MLDSA.FIPS204.NTTinv (MLDSA.FIPS204.poly fun i => (v i : Int))).getD j 0).toNat

/-! ## Words -/

/-- Four lanes of 56 bits (`smath.word`). -/
def word (a : Elt) : Nat := a 0 + a 1 * B + a 2 * B ^ 2 + a 3 * B ^ 3
/-- Lane u of a word (`smath.unword`). -/
def lane (w u : Nat) : Nat := w / B ^ u % B

/-- `smath.plant(w)[0]`: b = -w 2^56 mod q. -/
def plantB (w : Nat) : Nat := (q - w % q) % q * B % q
/-- `smath.plant(w)[1]`: the Plantard multiplier c = b q^-1 mod 2^56. -/
def plantC (w : Nat) : Nat := plantB w * QINV % B
/-- `smath.plant_word(a)[1]`: the word of the multipliers of an element. -/
def plantWord (a : Elt) : Nat := word fun u => plantC (a u)

def mulmod (a b : Nat) : Nat := a * b % NP
def add256 (a b : Nat) : Nat := (a + b) % W256
/-- `SUB` with a - b (a is the top operand). -/
def sub256 (a b : Nat) : Nat := (a + (W256 - b % W256)) % W256
/-- The phase of the kernels (`gen.run`, `phaseu`): residues one lane up. -/
def phaseU (x : Nat) : Nat := ((x &&& HIGH) * q) % W256 &&& LOU

/-- MULMOD multipliers of Z, Z^2, Z^3 (residents Z1, Z2, Z3). -/
def Zr (j : Nat) : Nat := B ^ j

/-- `fwd.zdft8`, the eight sums before their phase. `x j` is the word of input j (inputs 5, 6, 7 hold
minus their value). Output k of the forward transform is the sum of x_j Z^(j k); with `inv`, of
x_j Z^(-j k). The operations and their order are those of `zdft8` (`bin` ADD/SUB, `rotbin`, `smul`). -/
def zdft8 (inv : Bool) (x : Nat → Nat) (k : Nat) : Nat :=
  let m0 := sub256 (x 0) (x 4)
  let p0 := add256 (x 0) (x 4)
  let r2 := mulmod (add256 (x 2) (x 6)) (Zr 2)
  let a2 := add256 m0 r2
  let a3 := sub256 m0 r2
  let p2 := sub256 (x 2) (x 6)
  let a0 := add256 p0 p2
  let a1 := sub256 p0 p2
  let p1 := sub256 (x 1) (x 5)
  let m1 := add256 (x 1) (x 5)
  let r3 := mulmod (add256 (x 3) (x 7)) (Zr 2)
  let s2 := mulmod (add256 m1 r3) (Zr 1)
  let b3 := sub256 m1 r3
  let s3 := mulmod b3 (Zr 3)
  let p3 := sub256 (x 3) (x 7)
  let b0 := add256 p1 p3
  let b1 := sub256 p1 p3
  let s1 := mulmod b1 (Zr 2)
  -- pair(k, a, b): output k is a + b, output k + 4 is a - b (inverse: (8 - k) % 8 and (4 - k) % 8)
  let k' := if inv then (8 - k) % 8 else k
  match k' with
  | 0 => add256 a0 b0
  | 4 => sub256 a0 b0
  | 1 => add256 a2 s2
  | 5 => sub256 a2 s2
  | 2 => add256 a1 s1
  | 6 => sub256 a1 s1
  | 3 => add256 a3 s3
  | _ => sub256 a3 s3

/-- Inputs of a transform whose products are negated (`fwd.NEG`). -/
def isNeg (a : Nat) : Bool := a == 5 || a == 6 || a == 7
/-- `fwd.lifted`: the lane bias K (a lane value, times ONES) on input 0, the lift L on input 1. -/
def lifted (j K L x : Nat) : Nat :=
  if j = 0 then add256 x (K * ONES) else if j = 1 then add256 x L else x

/-! ## Forward kernel (fwd.body) -/

/-- `fwd.SHIFT`: lane bit of the field in the words of class v0. -/
def SHIFT (c : Nat) : Nat := [32, 18, 4, 38, 8, 34, 20, 6].getD c 0
/-- `fwd.xword`: input word v of the 256 fields. -/
def xword (f : Nat → Nat) (v : Nat) : Nat :=
  f v * 2 ^ SHIFT (v % 8) + f (v + 64) * 2 ^ (56 + SHIFT (v % 8)) +
    f (v + 128) * 2 ^ (112 + SHIFT (v % 8)) + f (v + 192) * 2 ^ (168 + SHIFT (v % 8))
/-- 2^-s modulo 2^224 + 1. -/
def inv2pow (s : Nat) : Nat := ((NP + 1) / 2) ^ s % NP
/-- Twist multiplier of input word v: minus rho^v (rho^v for v1 in NEG), divided by 2^SHIFT. -/
def fwdTwist (v : Nat) : Nat :=
  plantWord (if isNeg (v / 8) then rho v else sneg (rho v)) * inv2pow (SHIFT (v % 8)) % NP
/-- Twiddle multiplier Y^(k b) (negated for b in NEG), times 2^-56 (the residues are one lane up). -/
def fwdTwiddle (k b : Nat) : Nat :=
  plantWord (if isNeg b then sneg (rho (8 * k * b)) else rho (8 * k * b)) * BINV % NP
def K1 : Nat := 329702446
def K2 : Nat := 317864342
def LIFT1 : Nat := 2
/-- Input a of the transform of class b in pass 1. -/
def fwdIn1 (X : Nat → Nat) (b a : Nat) : Nat :=
  lifted a K1 (LIFT1 * NP) (mulmod (X (8 * a + b)) (fwdTwist (8 * a + b)))
/-- Input b of the transform of index k in pass 2: g_(k,b) Y^(k b), made where g is phased. -/
def fwdT2 (X : Nat → Nat) (k b : Nat) : Nat :=
  lifted b K2 (LIFT1 * NP) (mulmod (phaseU (zdft8 false (fwdIn1 X b) k)) (fwdTwiddle k b))
/-- Output word E_n of the forward kernel (residues one lane up). -/
def fwdE (X : Nat → Nat) (n : Nat) : Nat := phaseU (zdft8 false (fun b => fwdT2 X (n % 8) b) (n / 8))

/-! ## Key contract (slab.py, inline and compact forms compute the same words) -/

/-- Multiplier of the key entry (point n, row i, column j) for an element `el` of S
(`slab.constants`): negated for n1 = n / 8 in NEG, times 2^-56. -/
def slabConst (el : Elt) (n : Nat) : Nat :=
  plantWord (if isNeg (n / 8) then sneg el else el) * BINV % NP
def SK : Nat := 1935884208
def SLIFT : Nat := 10
/-- Sum R of row i at point n0 + 8 k, `E j n` the forward output words, `C n i j` the 1280 constants. -/
def slabIn (E : Nat → Nat → Nat) (C : Nat → Nat → Nat → Nat) (n0 i k : Nat) : Nat :=
  let n := n0 + 8 * k
  let s := add256 (add256 (add256 (add256 (mulmod (E 0 n) (C n i 0)) (mulmod (E 1 n) (C n i 1)))
    (mulmod (E 2 n) (C n i 2))) (mulmod (E 3 n) (C n i 3))) (mulmod (E 4 n) (C n i 4))
  lifted k SK (SLIFT * NP) s
/-- Word `idx = 8 u + n0` of row i returned by the key contract. -/
def slabOut (E : Nat → Nat → Nat) (C : Nat → Nat → Nat → Nat) (i idx : Nat) : Nat :=
  phaseU (zdft8 true (slabIn E C (idx % 8) i) (idx / 8))

/-! ## Inverse kernel (inv.transforms, untwist) -/

/-- Twiddle multiplier of junction word 8 u + n0: rho^-u Y^(-n0 u) / 64 (negated for n0 in NEG), times 2^-56. -/
def invTwid (u n0 : Nat) : Nat :=
  plantWord (sscale (rhoI (-(((8 * n0 + 1) * u : Nat) : Int))) (if isNeg n0 then q - inv64 else inv64)) * BINV % NP
def K3 : Nat := 325559590
def invIn (D : Nat → Nat) (u n0 : Nat) : Nat :=
  lifted n0 K3 (LIFT1 * NP) (mulmod (D (8 * u + n0)) (invTwid u n0))
/-- Phased word y_v, v = u + 8 k (residues one lane up). -/
def invY (D : Nat → Nat) (v : Nat) : Nat := phaseU (zdft8 true (invIn D (v % 8)) (v / 8))
/-- `inv.UT[k]`: multiplier of Y^-k = rho^(-8 k), times 2^-56. -/
def UT (k : Nat) : Nat := plantWord (rhoI (-((8 * k : Nat) : Int))) * BINV % NP
/-- N_v = MULMOD(y_v, UT[k]), not reduced (input of the extraction). -/
def invN (D : Nat → Nat) (v : Nat) : Nat := mulmod (invY D v) (UT (v / 8))
/-- `inv.DELTA`. -/
def DELTA : Nat := 26959946650118617174752326765342612656307072350652216751124392231925
/-- Half-step index of a coefficient r < q: f with r in (f gamma2, (f + 1) gamma2], 87 for r = 0. -/
def halfStep (r : Nat) : Nat := if r = 0 then 87 else (r - 1) / GAMMA2
/-- What the extraction reads in lane t of N_v: floor(88 (lane & ~127) / 2^56) (`inv.extract`). -/
def extractLane (N t : Nat) : Nat := lane ((N + DELTA) % W256) t / 2 ^ 7 * 2 ^ 7 * 88 / B

end L16c.S16a
