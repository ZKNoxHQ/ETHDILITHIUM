/- SPDX-License-Identifier: MIT -/
import MLDSA.Shake

/-- Test-only stdin driver. Each line contains strength, output byte
    length, then unsigned decimal input bytes. -/
def main : IO Unit := do
  let stdin ← IO.getStdin
  repeat
    let line ← stdin.getLine
    if line.isEmpty then break
    let strength :: size :: bytes := (line.trimAscii.toString.splitOn " ").map String.toNat!
      | throw (IO.userError "incomplete SHAKE test input")
    let xof ← match strength with
      | 128 => pure MLDSA.shake128
      | 256 => pure MLDSA.shake256
      | _ => throw (IO.userError "unexpected SHAKE strength")
    let digest := xof (bytes.map (·.toUInt8)) size
    IO.println (String.intercalate " " (digest.map (fun b => toString b.toNat)))
