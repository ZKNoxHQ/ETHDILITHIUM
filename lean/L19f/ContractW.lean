/- SPDX-License-Identifier: MIT
   L19f: non-vacuity of the hypotheses of `contract_spec` (L19f/Contract.lean): with the Keccak function that
   answers 0 everywhere (every stream is zero bytes, so RejNTTPoly accepts every triple and SampleInBall every
   draw), the zero 1312-byte key expands (24 blocks of matrix stream) and the zero signature's SampleInBall ends
   in 2 blocks; `contract_spec` then fires. (The real Keccak-256 is a parameter of every statement; the replay
   tests/eth/check_eth.py runs the same functions on the concrete Keccak-256.) -/
import L19f.Contract
set_option autoImplicit false

namespace L19f.EthMLDSA.W
open MLDSA

def kec0 : List Nat → Nat := fun _ => 0
def pk0 : Bytes := List.replicate 1312 0
def sig0 : Bytes := List.replicate 2420 0

theorem expandA0 : (FIPS204.ExpandA .l44 (xof kec0 24 2) (FIPS204.pkDecode .l44 pk0).1).isSome = true := by
  decide +kernel

theorem ball0 : (FIPS204.SampleInBall .l44 (xof kec0 24 2) (FIPS204.sigDecode .l44 sig0).1).isSome = true := by
  decide +kernel

theorem enough0 : FIPS204.Enough .l44 (xof kec0 24 2) pk0 sig0 := ⟨expandA0, ball0⟩

theorem key0 : ∃ key, expandNoble .l44 (xof kec0 24 2) pk0 = some key := by
  rw [FIPS204.expandNoble_eq]
  have h : (FIPS204.ExpandA .l44 (xof kec0 24 2) (pk0.take 32)).isSome = true := expandA0
  obtain ⟨A, hA⟩ := Option.isSome_iff_exists.mp h
  exact ⟨_, by rw [hA]; rfl⟩

/-- `contract_spec` fires: its hypotheses hold together. -/
theorem contract_spec_fires (M ctx : Bytes) (hctx : ctx.length ≤ 255) :
    ∃ key, Verify .l44 kec0 24 2 pk0 M sig0 ctx = contractCore kec0 2 key (mPrime ctx M) sig0 := by
  obtain ⟨key, hk⟩ := key0
  exact ⟨key, contract_spec kec0 24 2 pk0 M sig0 ctx key (by decide) hctx hk enough0⟩

end L19f.EthMLDSA.W
