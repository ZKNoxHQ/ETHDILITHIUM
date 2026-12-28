/- SPDX-License-Identifier: MIT -/
import MLDSA.Public
open MLDSA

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

def check (s : String) : IO Unit := do
  let level :: expected :: k :: m :: sig :: ctx :: fields' := s.splitOn ":"
    | throw (IO.userError "missing fields")
  let p ← match level with
    | "44" => pure Level.l44
    | "65" => pure Level.l65
    | "87" => pure Level.l87
    | _ => throw (IO.userError "invalid ML-DSA level")
  let pk ← readHex k
  let msg ← readHex m
  let signature ← readHex sig
  let context ← readHex ctx
  let H := fips 6 3
  let target := some (expected == "1")
  -- No result, including exhausted tapes, can silently pass as rejection.
  let a := verifyNoble p H pk msg signature context
  if let [blob] := fields' then
    -- Cross-language replay. Check every extended byte before reusing the
    -- key value. public_core_eq justifies this replacement on expanded keys.
    let some key := expandFront p H pk | throw (IO.userError "incomplete key expansion")
    let expanded ← readHex blob
    unless serialize key == expanded do throw (IO.userError s!"{level} extended key")
    let packed := coreWith goodPacked p H key msg signature context ideal 0 (2^128-1)
    unless a == target && packed == target do
      throw (IO.userError s!"{level} expected {target}, compact {a}, packed {packed}")
    return
  let b := verifyAdapted p H pk msg signature context ideal 0 (2^128-1)
  unless a == target && b == target do
    throw (IO.userError s!"{level} expected {target}, compact {a}, expanded {b}")
  if fields'.isEmpty then return
  let [blob, c, mu, w1, c2] := fields' | throw (IO.userError "trace shape")
  let actualBlob ← readHex blob
  unless publicCore p H actualBlob msg signature context ideal 0 (2^128-1) == target do
    throw (IO.userError s!"{level} byte-oriented model mismatch")
  let some key := expandFront p H pk | throw (IO.userError "matrix tape")
  let some h := hintsEvm p (indices p signature) (counts p signature)
    | throw (IO.userError "hint decoder")
  let ct := signature.take p.ct
  let tape := H.ball ct
  let some poly := sampleEvm p (signs tape) (draws tape) | throw (IO.userError "ball tape")
  let u := H.hash (msgE key.tr context msg) 64
  let w := wE p key (fields p signature) h poly ideal
  let wLow := wE p key (fields p signature) h poly (fun _ _ => ⟨-1073741824, by decide⟩)
  let wHigh := wE p key (fields p signature) h poly (fun _ _ => ⟨1073741825, by decide⟩)
  unless wLow == w && wHigh == w do throw (IO.userError "phase endpoints")
  for (label, result, want) in [
      ("expanded bytes", serialize key, blob),
      ("sample", (List.range 256).flatMap (fun i => emitLE 4 (poly i)), c),
      ("mu", u, mu), ("w1", w, w1), ("c2", H.hash (u ++ w) p.ct, c2)] do
    let expectedBytes ← readHex want
    unless result == expectedBytes do throw (IO.userError s!"{level}: {label} mismatch")

def main : IO Unit := do
  let stdin ← IO.getStdin
  let mut n := 0
  repeat
    let s ← stdin.getLine
    if s.isEmpty then break
    n := n+1
    try check s.trimAscii.toString catch e => throw (IO.userError s!"input {n}, {e}")
  if n == 0 then throw (IO.userError "no vectors")
  IO.println s!"{n} checks passed in both executable Lean models"
