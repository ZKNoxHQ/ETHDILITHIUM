/- SPDX-License-Identifier: MIT -/
import MLDSA.Codec
import MLDSA.Matrix

namespace MLDSA

/-- Finite XOF tapes permit an executable model with explicit exhaustion.
The refinement theorem is independent of every choice of tape. -/
structure Xof where
  matrix : Bytes → Bytes
  ball : Bytes → Bytes
  hash : Bytes → Nat → Bytes

def rev8 (k : Nat) : Nat :=
  (List.range 8).foldl (fun r i => r*2 + (k >>> i) % 2) 0

def zeta (k : Nat) : Nat := 1753 ^ rev8 k % q

/-- Eight stages, 128 pairs per stage. Noble uses invertButterflies=true,
brp=false. The inverse takes the groups in descending root order. -/
def schedule (inverse : Bool) : List Butterfly :=
  (List.range 8).flatMap fun stage =>
    let groups := 2 ^ (if inverse then 7-stage else stage)
    let half := 128 / groups
    (List.range groups).flatMap fun group =>
      let k := if inverse then 2*groups - 1 - group else groups + group
      let w := if inverse then q - zeta k else zeta k
      (List.range half).map fun offset =>
        let i := 2*half*group + offset
        ⟨i, i+half, w, inverse⟩

def toCoeffs (v : Poly) : Array Nat := Array.ofFn (fun i : Fin 256 => v i)
def transformN (inv : Bool) (v : Poly) : Array Nat :=
  let a := nttNobleArray (schedule inv) v
  toCoeffs (nttRead a)
def transformE (inv : Bool) (v : Poly) : Array Nat :=
  let a := nttEvmArray (schedule inv) v
  toCoeffs (nttRead a)

theorem transform_eq (inv : Bool) (v : Poly) : transformE inv v = transformN inv v :=
  congrArg toCoeffs (ntt_eq (schedule inv) v)

/-- RejNTTPoly on three-byte XOF candidates. Incomplete final groups are ignored. -/
def candidates : Bytes → List Nat
  | b0 :: b1 :: b2 :: bs =>
    let v := (b0.toNat + 256*b1.toNat + 65536*b2.toNat) % 8388608
    if v < q then v :: candidates bs else candidates bs
  | _ => []

def expandA (H : Xof) (rho : Bytes) (i j : Nat) : Option (Array Nat) :=
  let v := (candidates (H.matrix (rho ++ [UInt8.ofNat j, UInt8.ofNat i]))).take 256
  if v.length = 256 then some v.toArray else none

/-- Cutting the tape after any number of triples preserves rejection order. -/
theorem split_triples (n : Nat) (bs : Bytes) :
    candidates (bs.take (3*n)) ++ candidates (bs.drop (3*n)) = candidates bs := by
  induction n generalizing bs with
  | zero => simp [candidates]
  | succ n ih =>
    rw [Nat.mul_succ]
    match bs with
    | [] => simp [candidates]
    | [_] => simp [candidates]
    | [_,_] => simp [candidates]
    | a :: b :: c :: rest =>
      simp only [List.take_succ_cons, List.drop_succ_cons, candidates]
      split <;> simp [ih]

/-- At most one refill per byte is sufficient for any positive batch size.
A short last block is allowed in the finite-prefix model. -/
def chunks (width : Nat) : Nat → Bytes → List Nat
  | 0, _ => []
  | _+1, [] => []
  | n+1, bs => candidates (bs.take (3*width)) ++ chunks width n (bs.drop (3*width))

theorem chunks_eq (width fuel : Nat) (bs : Bytes) (hw : 0 < width) (hl : bs.length ≤ fuel) :
    chunks width fuel bs = candidates bs := by
  induction fuel generalizing bs with
  | zero =>
    have : bs = [] := List.eq_nil_of_length_eq_zero (by omega)
    simp [this, chunks, candidates]
  | succ n ih =>
    cases bs with
    | nil => simp [chunks, candidates]
    | cons a rest =>
      rw [chunks, ih _ (by simp only [List.length_drop, List.length_cons]; simp only [List.length_cons] at hl; omega)]
      exact split_triples width _
      simp

def expandBatched (width : Nat) (H : Xof) (rho : Bytes) (i j : Nat) : Option (Array Nat) :=
  let tape := H.matrix (rho ++ [UInt8.ofNat j, UInt8.ofNat i])
  let v := (chunks width tape.length tape).take 256
  if v.length = 256 then some v.toArray else none

theorem batch_key_eq (width : Nat) (hw : 0 < width) : expandBatched width = expandA := by
  funext H rho i j
  simp only [expandBatched, expandA, chunks_eq width _ _ hw (Nat.le_refl _)]

/-- Logical values loaded from the expanded key, in row-major order. -/
structure Key where
  a : Array (Array (Array Nat))
  t : Array (Array Nat)
  tr : Bytes

def shifted (pk : Bytes) (i : Nat) : Poly :=
  let x := little ((pk.drop (32 + 320*i)).take 320)
  fun k => fieldN 10 x k * 8192

/-- Expansion leaves the matrix in the NTT domain. The two paths apply
the t1 shift and transform on the frontend and in the verifier respectively. -/
def expandWith (reader : Xof → Bytes → Nat → Nat → Option (Array Nat))
    (trans : Bool → Poly → Array Nat) (p : Level)
    (H : Xof) (pk : Bytes) : Option Key := do
  let rho := pk.take 32
  let a ← (List.range p.k).mapM fun i => do
    let row ← (List.range p.l).mapM (reader H rho i)
    pure row.toArray
  let t := (List.range p.k).map fun i => trans false (shifted pk i)
  return ⟨a.toArray, t.toArray, H.hash pk 64⟩

/-- JS frontend reads 192 bytes (64 triples) per refill. -/
def expandFront := expandWith (expandBatched 64) transformE
/-- Noble reads 168 bytes (56 triples) per SHAKE128 block. -/
def expandNoble := expandWith (expandBatched 56) transformN

theorem expand_eq (p : Level) (H : Xof) (pk : Bytes) :
    expandFront p H pk = expandNoble p H pk := by
  have he : transformE = transformN := by funext inv v; exact transform_eq inv v
  rw [expandFront, expandNoble, batch_key_eq 64 (by decide), batch_key_eq 56 (by decide), he]

def wordBE (n : Nat) : Bytes := (emitLE 32 n).reverse
def serializePoly (a : Array Nat) : Bytes :=
  wordBE 32 ++ (List.range 32).flatMap fun i =>
    wordBE (packE 32 ((List.range 8).map fun j => a.getD (8*i+j) 0))

/-- The order differs from standard pkEncode. Each eight-coefficient group
occupies a big-endian word with its first coefficient in the low 32 bits. -/
def serialize (key : Key) : Bytes :=
  (key.a.toList.flatMap fun row => row.toList.flatMap serializePoly) ++
  key.t.toList.flatMap serializePoly ++ wordBE 64 ++ key.tr

theorem key_read (a : Array Nat) (i j : Nat) (hj : j < 8) :
    fieldE 32 (packE 32 ((List.range 8).map fun k => a.getD (8*i+k) 0)) j =
      (a.getD (8*i+j) 0) % 2^32 := by
  rw [field_eq, pack_eq, pack_read _ _ j (by simpa using hj)]
  simp

end MLDSA
