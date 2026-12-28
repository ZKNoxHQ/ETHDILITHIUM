/- SPDX-License-Identifier: MIT -/
import MLDSA.Interface

/-!
# The wire front end

Model of `src/ZKNOX_mldsa_wire.sol` (DECISIONS.md ADR-019): the contract that
rebuilds the expanded key of a verifier from a shorter wire key and calls the
verifier with it.

    wire key = mode (1) | mask (M) | [rho (32)] | tr (64) | t1 | A

The model reads the key from its first byte to its last, as the contract
does, and returns the logical content of the expanded key: the polynomials
of Â, the polynomials NTT(t1·2^13) and tr. `expand` is their serialization,
the `pk` argument of the verifier.

What the model does not contain, as for the verifier in `Verify.lean`: the
EVM instructions, the routing of the 23-bit and 10-bit fields into 32-bit
lanes, the Montgomery arithmetic of the transform of t1, the Keccak helper
and memory. The model states what these compute. `tests/check_wire.py`
replays the deployed bytecode against it.

The contract is deployed with the verifiers of its three levels. A level
without a verifier is refused by the contract and is not modelled.
-/

namespace MLDSA.Wire

/-- Why a key is not expanded. -/
inductive Fault where
  /-- The contract reverts with `BadWireKey()`. -/
  | badKey
  /-- The finite SHAKE128 stream of the model ends before the blocks that the
  key asks for. The contract has no such limit: this is never an answer of
  the contract. -/
  | stream
deriving DecidableEq, Repr

/-- A reader of the key: a value and the bytes that follow it. -/
abbrev Parser (α : Type) := Bytes → Except Fault (α × Bytes)

/-- Continue with the value read and the rest of the key. -/
@[inline] def andThen {α β : Type} (x : Except Fault (α × Bytes))
    (f : α → Bytes → Except Fault β) : Except Fault β :=
  match x with
  | .error e => .error e
  | .ok (a, rest) => f a rest

/-- The next n bytes. A key that ends before them is refused. -/
def take (n : Nat) : Parser Bytes := fun bs =>
  if n ≤ bs.length then .ok (bs.take n, bs.drop n) else .error .badKey

/-- The fields of one group: a big-endian integer, least significant field first. -/
def group (width count : Nat) (g : Bytes) : List Nat :=
  (List.range count).map fun t => fieldN width (big g) t

/-- `groups` groups of `count` fields of `width` bits, on `size` bytes each. -/
def fields (width count size groups : Nat) (bs : Bytes) : List Nat :=
  (List.range groups).flatMap fun m => group width count ((bs.drop (size * m)).take size)

/-- `words` words of eight 23-bit fields: a group of 23 bytes holds
coefficients 8m to 8m+7. -/
def fields23 (words : Nat) (bs : Bytes) : List Nat := fields 23 8 23 words bs

/-- A polynomial of t1 in 10-bit fields: a group of 5 bytes holds
coefficients 4n to 4n+3. -/
def fields10 (bs : Bytes) : List Nat := fields 10 4 5 64 bs

/-- A polynomial in 23-bit fields, 736 bytes. The fields are not compared with q. -/
def poly23 : Parser (List Nat) := fun bs =>
  andThen (take 736 bs) fun chunk rest => .ok (fields23 32 chunk, rest)

/-- A polynomial of t1 in the 10-bit form of the FIPS 204 key, 320 bytes:
the canonical coefficients of NTT(t1·2^13). -/
def polyT1 : Parser (List Nat) := fun bs =>
  andThen (take 320 bs) fun chunk rest =>
    let c := fields10 chunk
    .ok ((transformE false fun k => c.getD k 0 * 8192).toList, rest)

/-- A polynomial of Â derived from its first SHAKE128 blocks. One byte b ≥ 1,
then the words that the first b blocks of RejNTTPoly(rho, col, row) do not
fill. With n coefficients accepted in these blocks, 256 at most, the words
0 to ⌊n/8⌋ - 1 are theirs and the others follow as 23-bit fields. -/
def derived (H : Xof) (rho : Bytes) (row col : Nat) : Parser (List Nat) := fun bs =>
  andThen (take 1 bs) fun count rest =>
    let b := (count.getD 0 0).toNat
    if b = 0 then .error .badKey
    else
      let stream := H.matrix (rho ++ [UInt8.ofNat col, UInt8.ofNat row])
      let accepted := (candidates (stream.take (168 * b))).take 256
      if accepted.length < 256 ∧ stream.length < 168 * b then .error .stream
      else
        let words := accepted.length / 8
        andThen (take (23 * (32 - words)) rest) fun chunk rest =>
          .ok (accepted.take (8 * words) ++ fields23 (32 - words) chunk, rest)

/-- Polynomial f = row·ℓ + col of Â: explicit when bit f of the mask is set. -/
def polyA (H : Xof) (rho : Bytes) (p : Level) (mask f : Nat) : Parser (List Nat) :=
  if mask / 2 ^ f % 2 = 1 then poly23 else derived H rho (f / p.l) (f % p.l)

/-- n values in a row, read by `parse f`, ..., `parse (f + n - 1)`. -/
def many {α : Type} (parse : Nat → Parser α) : Nat → Nat → Parser (List α)
  | _, 0 => fun bs => .ok ([], bs)
  | f, n + 1 => fun bs =>
    andThen (parse f bs) fun x rest =>
      andThen (many parse (f + 1) n rest) fun xs rest => .ok (x :: xs, rest)

/-- The level in bits 6 and 7 of the mode. -/
def levelOf : Nat → Option Level
  | 1 => some .l44
  | 2 => some .l65
  | 3 => some .l87
  | _ => none

/-- Mode and mask. -/
structure Head where
  p : Level
  /-- bit 0 of the mode: t1 is the 10-bit t1 of the FIPS 204 key -/
  fipsT1 : Bool
  /-- one bit per polynomial of Â -/
  mask : Nat

/-- The mode byte and the mask: M = ⌈k·ℓ/8⌉ bytes, a big-endian integer.
Bits 1 to 5 of the mode are zero and the mask names polynomials of Â only. -/
def header : Parser Head := fun bs =>
  andThen (take 1 bs) fun first rest =>
    let mode := (first.getD 0 0).toNat
    match levelOf (mode / 64) with
    | none => .error .badKey
    | some p =>
      if mode % 64 > 1 then .error .badKey
      else
        andThen (take ((p.k * p.l + 7) / 8) rest) fun maskBytes rest =>
          let mask := big maskBytes
          if mask ≥ 2 ^ (p.k * p.l) then .error .badKey
          else .ok (⟨p, decide (mode % 64 = 1), mask⟩, rest)

/-- rho is present if and only if some bit of the mask is clear. -/
def seed (p : Level) (mask : Nat) : Parser Bytes := fun bs =>
  if mask = 2 ^ (p.k * p.l) - 1 then .ok ([], bs) else take 32 bs

/-- The k rows of ℓ polynomials of Â, from its k·ℓ polynomials in order. -/
def rows (p : Level) (polys : List (List Nat)) : List (List (List Nat)) :=
  (List.range p.k).map fun i => (List.range p.l).map fun j => polys.getD (i * p.l + j) []

/-- The matrix of a key, from lists of coefficients. -/
def toMatrix (A : List (List (List Nat))) : Array (Array (Array Nat)) :=
  (A.map fun row => (row.map List.toArray).toArray).toArray

/-- The level of a wire key and the content of its expanded key. The key
must end with its last polynomial. -/
def decode (H : Xof) (wire : Bytes) : Except Fault (Level × Key) :=
  andThen (header wire) fun head rest =>
    andThen (seed head.p head.mask rest) fun rho rest =>
      andThen (take 64 rest) fun tr rest =>
        andThen (many (fun _ => if head.fipsT1 then polyT1 else poly23) 0 head.p.k rest)
          fun t rest =>
          andThen (many (polyA H rho head.p head.mask) 0 (head.p.k * head.p.l) rest)
            fun a rest =>
            if rest.length = 0 then
              .ok (head.p, ⟨toMatrix (rows head.p a), (t.map List.toArray).toArray, tr⟩)
            else .error .badKey

/-- `expandKey(bytes)`: the `pk` argument of the verifier of the level. -/
def expand (H : Xof) (wire : Bytes) : Except Fault (Level × Bytes) :=
  match decode H wire with
  | .error e => .error e
  | .ok (p, key) => .ok (p, serialize key)

/-- `verify(bytes,bytes32,bytes)`: the answer of the verifier of the level of
the key to `verify(pk, hash, signature)` on the rebuilt expanded key, and
that expanded key. The contract returns the first word of the answer and
the keccak256 of the expanded key. -/
def verify (H : Xof) (wire : Bytes) (digest : Digest) (sig : Bytes)
    (err : PhaseError) (padA padB : Nat) : Except Fault (Option Reply × Bytes) :=
  match decode H wire with
  | .error e => .error e
  | .ok (p, key) =>
    .ok (walletCall p H (serialize key) digest sig err padA padB, serialize key)

end MLDSA.Wire
