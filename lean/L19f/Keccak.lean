/- SPDX-License-Identifier: MIT
   L19f: a concrete Keccak-256 (Ethereum's KECCAK256: KECCAK[512] with pad10*1, no SHA-3 domain bits), on the
   fast sponge of MLDSA/Shake.lean (same permutation, padding byte 0x01 instead of SHAKE's 0x1f). It is only used
   to replay test vectors of the ETH variant (L19f/Replay.lean, tests/eth/check_eth.py, which also compares it with
   pycryptodome's keccak on random inputs); no theorem depends on it: the specification and the EVM model take
   Keccak-256 as the parameter `kec`. -/
import L19f.Spec
set_option autoImplicit false

namespace L19f.EthMLDSA
open MLDSA

/-- The state before the last permutation: message, then 0x01 and the final 0x80 of pad10*1. -/
def paddedK (rate : Nat) (bytes : List UInt8) : Array UInt64 :=
  let last := Shake.absorb rate bytes (Array.replicate 25 (0 : UInt64)) 0
  Shake.inject (Shake.inject last.1 last.2 0x01) (rate - 1) 0x80

/-- Keccak-256 of a byte string (32 bytes). -/
def keccak256Bytes (bytes : List UInt8) : List UInt8 := Shake.squeeze 136 32 (paddedK 136 bytes) #[]

/-- KECCAK256 as the EVM model's `kec`: bytes (numbers < 256) to the big-endian word. -/
def kec256 (x : List Nat) : Nat :=
  (keccak256Bytes (x.map UInt8.ofNat)).foldl (fun a b => 256 * a + b.toNat) 0

end L19f.EthMLDSA
