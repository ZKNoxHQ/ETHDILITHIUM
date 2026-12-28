/- SPDX-License-Identifier: MIT
   L19f: the key blob of ZKNOX_ethdilithium, the bytes that `setKey` stores with SSTORE2 and that
   `readPubKeyPacked` reads back (src/ZKNOX_dilithium_core_packed.sol): the expanded key of `pk_for_eth`
   (pythonref `Dilithium.pk_for_eth`: Â, tr, NTT(t1·2^d)), encoded as in test/ethdilithium.t.sol and
   pythonref/dilithium_py/generate_ethdilithium_test_vectors.py:

       abi.encode(abi.encode(uint256[][][] aHat), bytes tr, abi.encode(uint256[][] t1))

   with each polynomial compacted to 32 words (`compact_256(32)`: coefficient 8w + j in bits 32j of word w).

   `keyBlob key` is that encoding of the Noble key `key` (`MLDSA.Key`: `a` = Â, `t` = NTT(t1·2^d), `tr`), and
   `expandNoble .l44 (EthMLDSA.xof kec nG nH) pk` is `pk_for_eth(pk)` at the Keccak PRNG. The replay
   (tests/eth/check_eth.py, `blob` lines) checks `keyBlob` of the Lean expansion against the bytes of the
   Python reference; `readPubKeyPacked` itself (the run of the contract over these bytes) is not proved here.
   The key registration hypothesis of the headline (L19f/Target.lean) is: the pointer's code is
   `0x00 ‖ keyBlob key` with `expandNoble .l44 (xof kec nG nH) pk = some key`. -/
import L19f.Spec
import MLDSA.KS.Wire.Mem
set_option autoImplicit false

namespace L19f.EthMLDSA
open MLDSA MLDSA.KS.Wire

/-- `compact_256(32)` of a polynomial: 32 words, eight 32-bit lanes each. -/
def compact (a : Array Nat) : List Nat :=
  (List.range 32).map fun w => (List.range 8).foldl (fun acc j => acc + a.getD (8 * w + j) 0 * 2 ^ (32 * j)) 0

/-- The ABI encoding (tail part) of `uint256[]`. -/
def encWords (ws : List Nat) : List Nat := wbytes ws.length ++ ws.flatMap wbytes

/-- The ABI encoding (tail part) of a dynamic array of dynamic items, given their encodings. -/
def encDyn (items : List (List Nat)) : List Nat :=
  let offs := (List.range items.length).map fun k =>
    32 * items.length + ((items.take k).map List.length).sum
  wbytes items.length ++ offs.flatMap wbytes ++ items.flatten

/-- `abi.encode(x)` of one dynamic value whose tail encoding is `e`. -/
def enc1 (e : List Nat) : List Nat := wbytes 32 ++ e

/-- The encoding of a `bytes` value (length word, then the bytes padded to 32). -/
def encBytes (b : List Nat) : List Nat := wbytes b.length ++ b ++ List.replicate ((32 - b.length % 32) % 32) 0

/-- `abi.encode(bytes x, bytes y, bytes z)`. -/
def enc3 (x y z : List Nat) : List Nat :=
  let ex := encBytes x
  let ey := encBytes y
  wbytes 96 ++ wbytes (96 + ex.length) ++ wbytes (96 + ex.length + ey.length) ++ ex ++ ey ++ encBytes z

/-- The key blob of an expanded ML-DSA-44 key. -/
def keyBlob (key : Key) : List Nat :=
  let aHat := enc1 (encDyn ((List.range 4).map fun i =>
    encDyn ((List.range 4).map fun j => encWords (compact ((key.a.getD i #[]).getD j #[])))))
  let t1 := enc1 (encDyn ((List.range 4).map fun i => encWords (compact (key.t.getD i #[]))))
  enc3 aHat (key.tr.map UInt8.toNat) t1

end L19f.EthMLDSA
