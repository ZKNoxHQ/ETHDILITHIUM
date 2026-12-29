/- SPDX-License-Identifier: MIT
   L19f: replay program `ethreplay` (tests/eth/check_eth.py). It reads lines on its standard input and fails on the
   first line whose expected answer the Lean specification does not give.

       kec:input:digest                                       Keccak-256 (L19f/Keccak.lean) against pycryptodome
       prng:input:len:output                                   EthMLDSA.read (= `_h` of Keccak256PRNG)
       blob:pk:blob                                            keyBlob of expandNoble .l44 at the Keccak PRNG
                                                               against `pk_for_eth` + abi.encode of the reference
       eth:expected:pk:message:signature:context              EthMLDSA.Verify .l44 (ETH ML-DSA-44) against
                                                               pythonref `Dilithium2.verify(…, _xof=Keccak256PRNG,
                                                               _xof2=Keccak256PRNG)`; expected is 1, 0 or "raise"
-/
import L19f.Keccak
import L19f.Key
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

/-- Blocks of the streams: 48 blocks (1536 bytes) for RejNTTPoly, 16 (512 bytes) for SampleInBall. -/
def nG : Nat := 48
def nH : Nat := 16

def checkLine (line : String) : IO Unit := do
  match line.splitOn ":" with
  | ["kec", x, d] =>
    let x ← readHex x
    let d ← readHex d
    unless keccak kec256 x == d do throw (IO.userError s!"keccak differs: {line}")
  | ["prng", x, n, o] =>
    let x ← readHex x
    let o ← readHex o
    unless read kec256 x n.toNat! == o do throw (IO.userError s!"prng differs: {line}")
  | ["blob", pk, b] =>
    let pk ← readHex pk
    let b ← readHex b
    let some key := expandNoble .l44 (xof kec256 nG nH) pk | throw (IO.userError "expansion did not end")
    unless keyBlob key == b.map UInt8.toNat do throw (IO.userError s!"key blob differs: {(line.take 80).toString}")
  | ["eth", e, pk, m, s, c] =>
    let pk ← readHex pk
    let m ← readHex m
    let s ← readHex s
    let c ← readHex c
    let got := Verify .l44 kec256 nG nH pk m s c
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
  IO.println s!"ethreplay: {n} lines agree"
  return 0
