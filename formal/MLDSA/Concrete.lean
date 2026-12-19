/- SPDX-License-Identifier: MIT -/
import MLDSA.Verify
import MLDSA.Shake

namespace MLDSA

/-- Finite prefixes of SHAKE for executable comparisons. Prefix exhaustion
is explicit. No statistical assumption about a sufficient length is made. -/
def fips (blocksA blocksC : Nat) : Xof where
  matrix seed := shake128 seed (168 * blocksA)
  ball seed := shake256 seed (136 * blocksC)
  hash msg len := shake256 msg len

theorem verify_fips (p : Level) (blocksA blocksC : Nat)
    (pk msg sig ctx : Bytes) (err : PhaseError) (padA padB : Nat) :
    verifyAdapted p (fips blocksA blocksC) pk msg sig ctx err padA padB =
    verifyNoble p (fips blocksA blocksC) pk msg sig ctx :=
  verify_eq p _ pk msg sig ctx err padA padB

/-- If the finite compact-key computation returns a decision, the matching
expanded key exists and gives the identical decision on the EVM model. -/
theorem verifier_of_noble (p : Level) (H : Xof) (pk msg sig ctx : Bytes)
    (err : PhaseError) (padA padB : Nat) (decision : Bool)
    (valid : verifyNoble p H pk msg sig ctx = some decision) :
    ∃ key, expandFront p H pk = some key ∧
      coreEvm p H key msg sig ctx err padA padB = some decision := by
  rw [← verify_eq p H pk msg sig ctx err padA padB] at valid
  unfold verifyAdapted at valid
  split at valid
  · contradiction
  · cases h : expandFront p H pk with
    | none => rw [h] at valid; contradiction
    | some key => exact ⟨key, rfl, by rw [h] at valid; exact valid⟩

end MLDSA
