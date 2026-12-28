/- SPDX-License-Identifier: MIT
   Executable checks for the key-specific ML-DSA-65 rows.
   One request per line on stdin, one answer per line on stdout:
     image:<pk>              six row runtimes compiled by the Lean generator
     exec:<code>:<calldata>  returned bytes of the Lean EVM model, or FAIL
     spec:<pk>:<i>:<z>:<c>   2,072 bytes predicted by row_exec_layout
     slabimage:<pk>:<units>  key contracts compiled by the Lean generator (slabCode)
     slabspec:<pk>:<z>:<c>   6 · 64 row words predicted by slab_word and slab_quartet
     exec3:<code>:<calldata>:<address>
                             the frame model (Evm3.runN3, memory zero, empty stack, no other
                             contract): RET or REV with the bytes, or FAIL
     shakep:<input>:<n>      the first n bytes (n at most 136) of the sponge specification of the host
                             (Host.shakeP) with the permutation Host.keccakF
     keccak:<state>          Host.keccakF on the 25 lanes of a state of 800 bytes (one lane per 32-byte
                             word), in the same layout
     tape:<input>:<n>        the challenge tape of the host (Host.tapeN) for H the first 136 bytes of
                             Host.shakeP Host.keccakF, the permutation Host.keccakF and n more blocks
   z holds 5 · 256 and c 256 big-endian 32-bit coefficients. -/
import MLDSA.KS.RowCode
import MLDSA.KS.Q.SlabSpec
import MLDSA.Concrete
import MLDSA.KS.Evm3
import MLDSA.KS.Host.Keccak
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Row

private def hexDigit (c : UInt8) : Nat :=
  let v := c.toNat
  if 48 ≤ v && v ≤ 57 then v - 48 else if 97 ≤ v && v ≤ 102 then v - 87 else 16

private def readHex (s : String) : IO (Array UInt8) := do
  let bs := s.toUTF8
  if bs.size % 2 != 0 then throw (IO.userError "odd hex length")
  let mut out := #[]
  for i in [:bs.size / 2] do
    let a := hexDigit bs[2*i]!
    let b := hexDigit bs[2*i+1]!
    if a ≥ 16 || b ≥ 16 then throw (IO.userError "invalid hex")
    out := out.push (UInt8.ofNat (16*a+b))
  return out

private def hexOf (l : List Nat) : String :=
  let d := "0123456789abcdef".toList
  String.mk (l.flatMap fun b => [d.getD (b / 16 % 16) '0', d.getD (b % 16) '0'])

private def words (b : Array UInt8) (n : Nat) : Array Nat :=
  Array.ofFn fun i : Fin n => (List.range 4).foldl (fun acc j => acc * 256 + (b[4*i.val+j]!).toNat) 0

/-- Valid jump destinations: the JUMPDEST bytes outside the immediate data of a PUSH. -/
private def jumpdests (c : Array UInt8) : Array Bool := Id.run do
  let mut out := Array.replicate c.size false
  let mut i := 0
  while i < c.size do
    let o := c[i]!.toNat
    if o == 0x5b then out := out.set! i true
    i := i + 1 + (if 0x60 ≤ o && o ≤ 0x7f then o - 0x5f else 0)
  return out

def answer (s : String) : IO String := do
  match s.splitOn ":" with
  | ["image", k] =>
    let pk ← readHex k
    let some key := expandFront .l65 (fips 6 3) pk.toList | throw (IO.userError "matrix tape")
    return " ".intercalate ((List.range 6).map fun i =>
      hexOf ((rowImage (rowA key i) (rowT key i)).map UInt8.toNat))
  | ["exec", code, data] =>
    let c ← readHex code
    let d ← readHex data
    let cd : Nat → UInt8 := fun a => d.getD a 0
    match exec c.toList cd with
    | .returned out => return hexOf out
    | _ => return "FAIL"
  | ["spec", k, i, zs, cs] =>
    let pk ← readHex k
    let some key := expandFront .l65 (fips 6 3) pk.toList | throw (IO.userError "matrix tape")
    let zw := words (← readHex zs) 1280
    let cw := words (← readHex cs) 256
    let z : Vec := Array.ofFn fun j : Fin 5 => Array.ofFn fun k : Fin 256 => zw[256*j.val + k.val]!
    let o := quartetOut key z cw i.toNat!
    return hexOf ((List.range 2072).map (outByte o))
  | ["slabimage", k, units] =>
    let pk ← readHex k
    let some key := expandFront .l65 (fips 6 3) pk.toList | throw (IO.userError "matrix tape")
    let u := units.toNat!
    return " ".intercalate ((List.range (4 / u)).map fun c => hexOf ((Slab.slabCode key u c).map UInt8.toNat))
  | ["slabspec", k, zs, cs] =>
    let pk ← readHex k
    let some key := expandFront .l65 (fips 6 3) pk.toList | throw (IO.userError "matrix tape")
    let zw := words (← readHex zs) 1280
    let cw := words (← readHex cs) 256
    let z : Vec := Array.ofFn fun j : Fin 5 => Array.ofFn fun k : Fin 256 => zw[256*j.val + k.val]!
    return hexOf ((List.range 6).flatMap fun i => (List.range 64).flatMap fun n =>
      let o := quartetOut key z cw i n
      let w := Inv.pk o.1 o.2.2.1 o.2.1 o.2.2.2
      (List.range 32).map fun j => w / 256 ^ (31 - j) % 256)
  | ["exec3", code, data, self] =>
    let c ← readHex code
    let d ← readHex data
    let a ← readHex self
    let jd := jumpdests c
    let E : Evm3.Env3 :=
      { toEnv := { code := fun i => (c.getD i 0).toNat, jd := fun i => jd.getD i false, cd := fun i => d.getD i 0,
                   gas := 0, call := fun _ _ => none },
        cdsize := d.size, self := a.foldl (fun acc b => acc * 256 + b.toNat) 0 }
    match (Evm3.runN3 E 1000000 (.run ⟨0, [], fun _ => 0, 0⟩, 0)).1 with
    | .ret out => return "RET " ++ hexOf out
    | .rev out => return "REV " ++ hexOf out
    | _ => return "FAIL"
  | ["shakep", input, n] =>
    let d ← readHex input
    -- Host.shakeL Host.keccakL is Host.shakeP Host.keccakF (Host.shakeP_list)
    return hexOf (Host.shakeL Host.keccakL (d.toList.map UInt8.toNat) n.toNat!)
  | ["keccak", state] =>
    let d ← readHex state
    let S : List Nat := (List.range 25).map fun i =>
      (List.range 32).foldl (fun acc j => acc * 256 + (d.getD (32 * i + j) 0).toNat) 0
    let T := Host.keccakL S
    -- Host.encState (Host.keccakF (fun i => S.getD i 0))
    return hexOf ((List.range 800).map fun x => Dec.bt (x % 32) (T.getD (x / 32) 0))
  | ["tape", input, n] =>
    let d ← readHex input
    -- Host.tapeL Host.keccakL H is Host.tapeN H Host.keccakF (Host.tapeN_list)
    return hexOf (Host.tapeL Host.keccakL (fun ct => Host.shakeL Host.keccakL ct 136) n.toNat!
      (d.toList.map UInt8.toNat))
  | _ => throw (IO.userError "unknown request")

def main : IO Unit := do
  let stdin ← IO.getStdin
  let stdout ← IO.getStdout
  repeat
    let s ← stdin.getLine
    if s.isEmpty then break
    stdout.putStrLn (← answer s.trimAscii.toString)
    stdout.flush
