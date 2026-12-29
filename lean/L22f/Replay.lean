/- SPDX-License-Identifier: MIT
   L22f: replay program `legreplay` (tools/l22f_deploy.py --replay). It reads lines on its standard input and fails
   on the first line whose expected answer the Lean specification does not give.

       blob:pk:blob                       `keyBlob` (L19f/Key.lean) of the SHAKE expansion `expandNoble .l44` of pk
                                          against the blob that setKey received (KAT file, pythonref)
       fips:expected:pk:message:signature:context
                                          FIPS 204 ML-DSA-44 (nist-lean `FIPS204.Verify .l44`, SHAKE) against the
                                          answer of the deployed contract in pyrevm; expected is 1, 0 or "raise"
                                          (the contract reverted on |ctx| > 255)

   The XOF is `MLDSA.fips nG nH` (byte-level SHAKE of MLDSA/Shake.lean), equal to the standard's
   `FIPS204.shake nG nH` (`MLDSA.fips_standard`). -/
import L19f.Key
import MLDSA.Nist
set_option autoImplicit false

open MLDSA L19f.EthMLDSA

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

/-- Blocks of the streams: 48 blocks of SHAKE128 for RejNTTPoly, 16 of SHAKE256 for SampleInBall. -/
def lnG : Nat := 48
def lnH : Nat := 16

def checkLine (line : String) : IO Unit := do
  match line.splitOn ":" with
  | ["blob", pk, b] =>
    let pk ← readHex pk
    let b ← readHex b
    let some key := expandNoble .l44 (fips lnG lnH) pk | throw (IO.userError "expansion did not end")
    unless keyBlob key == b.map UInt8.toNat do throw (IO.userError s!"key blob differs: {(line.take 80).toString}")
  | ["fips", e, pk, m, s, c] =>
    let pk ← readHex pk
    let m ← readHex m
    let s ← readHex s
    let c ← readHex c
    let got := FIPS204.Verify .l44 (fips lnG lnH) pk m s c
    let want : Option Bool := if e == "1" then some true else if e == "0" then some false else none
    unless got == want do throw (IO.userError s!"verify differs (want {e}, got {got}): {(line.take 80).toString}")
  | _ => throw (IO.userError s!"bad line {(line.take 40).toString}")

partial def loop (stdin : IO.FS.Stream) (n : Nat) : IO Nat := do
  let line ← stdin.getLine
  if line.isEmpty then return n
  let line := line.trimAscii.toString
  if line.isEmpty then loop stdin n
  else
    checkLine line
    loop stdin (n + 1)

def main : IO UInt32 := do
  let n ← loop (← IO.getStdin) 0
  IO.println s!"legreplay: {n} lines agree"
  return 0
