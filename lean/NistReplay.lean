/- SPDX-License-Identifier: MIT -/
import MLDSA.Public
import MLDSA.Fips204
import MLDSA.WireKey
open MLDSA

/-!
Replay program `nist`. It reads lines on its standard input and stops with an
error on the first line whose expected answer the Lean models do not give.

    ext:level:expected:pk:message:signature:context     Algorithm 3 and both models of the verifier
    int:level:expected:pk:message:signature:             Algorithm 8 on M' = message
    expand:blocks:wire:answer                            expandKey of the wire front end
    verify:blocks:wire:hash:signature:answer             verify of the wire front end
    encode:blocks:level:pk:form:counts:wire              the encoder of wire keys
    shake:strength:bytes:message:expected                SHAKE128 or SHAKE256 of FIPS 202

`tests/check_nist.py` writes the first two kinds, `tests/check_wire.py` the
next three and `tests/check_fips202.py` the last one.
-/

private def hexDigit (c : UInt8) : Nat :=
  let v := c.toNat
  if 48 ≤ v && v ≤ 57 then v - 48
  else if 97 ≤ v && v ≤ 102 then v - 87
  else 16

private def readHex (s : String) : IO Bytes := do
  let bs := s.toUTF8
  if bs.size % 2 != 0 then throw (IO.userError "odd hex length")
  let mut out := #[]
  for i in [:bs.size / 2] do
    let a := hexDigit bs[2*i]!
    let b := hexDigit bs[2*i+1]!
    if a ≥ 16 || b ≥ 16 then throw (IO.userError "invalid hex")
    out := out.push (UInt8.ofNat (16*a+b))
  return out.toList

private def readLevel (level : String) : IO Level :=
  match level with
  | "44" => pure Level.l44
  | "65" => pure Level.l65
  | "87" => pure Level.l87
  | _ => throw (IO.userError "invalid ML-DSA level")

/-- `encode:blocks:level:pk:form:counts:wire`: the wire key that
bench/mldsa/tx/wire.py writes for a public key. `form` is 1 for the 10-bit
t1, `counts` lists the SHAKE128 blocks of each polynomial of Â, 0 for an
explicit one. The Lean encoder must write the same bytes. -/
def checkEncode (blocks level k form counts wire : String) : IO Unit := do
  let p ← readLevel level
  let pk ← readHex k
  let want ← readHex wire
  let H := fips blocks.toNat! 3
  let some key := expandFront p H pk | throw (IO.userError "incomplete key expansion")
  let list := (counts.splitOn ",").map String.toNat!
  let plan : Wire.Plan := ⟨form == "1", fun f => if list.getD f 0 = 0 then none else some (list.getD f 0)⟩
  unless Wire.encode p H pk key plan == want do
    throw (IO.userError "the Lean encoder and wire.py write different keys")

/-- `expand:blocks:wire:answer`: expandKey of the front end. `answer` is the
expanded key that the contract returns, or `revert` for BadWireKey. -/
def checkExpand (blocks wire answer : String) : IO Unit := do
  let key ← readHex wire
  let H := fips blocks.toNat! 3
  match Wire.expand H key, answer with
  | .error .badKey, "revert" => pure ()
  | .ok (_, blob), hex =>
    if hex == "revert" then throw (IO.userError "the model expands a key that the contract refuses")
    let want ← readHex hex
    unless blob == want do throw (IO.userError "expanded key differs from the contract")
  | .error .badKey, _ => throw (IO.userError "the model refuses a key that the contract expands")
  | .error .stream, _ => throw (IO.userError "SHAKE128 budget too small for this key")

/-- `verify:blocks:wire:hash:signature:answer`: verify of the front end.
`answer` is the first return word of the contract (`1` for the magic value,
`0` for 0xffffffff) or `revert`. -/
def checkVerify (blocks wire hash sig answer : String) : IO Unit := do
  let key ← readHex wire
  let digest ← readHex hash
  let signature ← readHex sig
  let H := fips blocks.toNat! 3
  if h : digest.length = 32 then
    let got := Wire.verify H key ⟨digest, h⟩ signature ideal 0 (2^128-1)
    let seen : String := match got with
      | .error .badKey => "revert"
      | .error .stream => "stream"
      | .ok (some reply, _) =>
        if reply == walletCode true then "1"
        else if reply == walletCode false then "0" else "other"
      | .ok (none, _) => "none"
    unless seen == answer do
      throw (IO.userError s!"front end answers {answer}, the model {seen}")
  else throw (IO.userError "the hash has 32 bytes")

/-- `shake:strength:bytes:message:expected`: G or H of FIPS 204, that is the
transcription of SHAKE128 or SHAKE256 of FIPS 202 bit by bit, on a message
and an output length in bytes. `expected` is the answer of another
implementation. The SHAKE of the models must give the same bytes. -/
def checkShake (strength bytes message expected : String) : IO Unit := do
  let msg ← readHex message
  let want ← readHex expected
  let n := bytes.toNat!
  let (standard, model) ← match strength with
    | "128" => pure (FIPS204.G msg n, shake128 msg n)
    | "256" => pure (FIPS204.H msg n, shake256 msg n)
    | _ => throw (IO.userError "invalid SHAKE strength")
  unless standard == want do
    throw (IO.userError s!"SHAKE{strength} of the transcription of FIPS 202 differs from the expected output")
  unless model == want do
    throw (IO.userError s!"SHAKE{strength} of the models differs from the expected output")

/-- One line `kind:level:expected:pk:message:signature:context`.
`ext` runs Algorithm 3 and the two models of the verifier on the same input.
`int` runs Algorithm 8 on M' = message. -/
def check (s : String) : IO Unit := do
  match s.splitOn ":" with
  | ["expand", blocks, wire, answer] => return ← checkExpand blocks wire answer
  | ["verify", blocks, wire, hash, sig, answer] => return ← checkVerify blocks wire hash sig answer
  | ["encode", blocks, level, k, form, counts, wire] =>
    return ← checkEncode blocks level k form counts wire
  | ["shake", strength, bytes, message, expected] =>
    return ← checkShake strength bytes message expected
  | _ => pure ()
  let [kind, level, expected, k, m, sig, ctx] := s.splitOn ":"
    | throw (IO.userError "seven fields expected")
  let p ← readLevel level
  let pk ← readHex k
  let msg ← readHex m
  let signature ← readHex sig
  let context ← readHex ctx
  -- 1008 bytes of SHAKE128 and 408 of SHAKE256: above the limits of Table 3.
  let H := fips 6 3
  let target := some (expected == "1")
  match kind with
  | "int" =>
    let a := FIPS204.Verify_internal p H pk msg signature
    unless a == target do
      throw (IO.userError s!"{level} Algorithm 8: expected {target}, got {a}")
  | "ext" =>
    let a := FIPS204.Verify p H pk msg signature context
    let b := verifyNoble p H pk msg signature context
    let c := verifySerialized p H pk msg signature context ideal 0 (2^128-1)
    unless a == target && b == target && c == target do
      throw (IO.userError s!"{level} expected {target}, FIPS 204 {a}, Noble {b}, verifier {c}")
  | _ => throw (IO.userError "invalid kind")

def main : IO Unit := do
  let stdin ← IO.getStdin
  let mut n := 0
  repeat
    let s ← stdin.getLine
    if s.isEmpty then break
    n := n+1
    try check s.trimAscii.toString catch e => throw (IO.userError s!"input {n}, {e}")
  if n == 0 then throw (IO.userError "no vectors")
  IO.println s!"{n} lines agree with the Lean models"
