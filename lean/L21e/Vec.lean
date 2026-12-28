/- SPDX-License-Identifier: MIT
   L21e: the level-independent pieces of the closed wire headlines: the zero digest, the transports of the
   witnesses (`partialPlan`, `derivedPlan`, `mode1DPlan`; with L6f's `mode1Plan` and `explicitPlan`), their validity
   for every budget x ≥ 1 (`valid_of_one`), and `hdef` for the empty signature (`hdef_empty`, `hwallet_empty`;
   FIPS 204 rejects it, `fips_empty`). -/
import L21e.World
import L6f.Witness
import MLDSA.KS.Wire.Fips

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L21e
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-! ### Level-independent pieces -/

/-- The zero digest. -/
def dig0 : Digest := ⟨List.replicate 32 0, rfl⟩

/-- Mode 0, polynomial 0 of Â derived from one block, the others explicit. -/
def partialPlan : MLDSA.Wire.Plan := ⟨false, fun f => if f = 0 then some 1 else none⟩
/-- Mode 0, every polynomial of Â derived from one block. -/
def derivedPlan : MLDSA.Wire.Plan := ⟨false, fun _ => some 1⟩
/-- Mode 1, polynomial 0 of Â derived from one block, the others explicit. -/
def mode1DPlan : MLDSA.Wire.Plan := ⟨true, fun f => if f = 0 then some 1 else none⟩

/-- A transport whose derived polynomials take one block is valid for every budget x ≥ 1. -/
theorem valid_of_one (p : Level) (x y : Nat) (hx : 1 ≤ x) (rho : Bytes) (plan : MLDSA.Wire.Plan)
    (h : ∀ f b, plan.blocks f = some b → b = 1) : plan.Valid p (fips x y) rho :=
  ⟨fun f b hb => by rw [h f b hb]; decide, fun f b hb => by
    rw [h f b hb]
    intro hc
    have hl := hc.2
    unfold MLDSA.Wire.streamOf at hl
    rw [show (fips x y).matrix (rho ++ [UInt8.ofNat (f % p.l), UInt8.ofNat (f / p.l)]) =
      shake128 (rho ++ [UInt8.ofNat (f % p.l), UInt8.ofNat (f / p.l)]) (168 * x) from rfl, shake128_length] at hl
    omega⟩

theorem partial_one (f b : Nat) (h : partialPlan.blocks f = some b) : b = 1 := by
  unfold partialPlan at h
  dsimp only at h
  split at h
  · exact (Option.some.inj h).symm
  · exact absurd h (by simp)

theorem derived_one (f b : Nat) (h : derivedPlan.blocks f = some b) : b = 1 :=
  (Option.some.inj h).symm

theorem mode1D_one (f b : Nat) (h : mode1DPlan.blocks f = some b) : b = 1 := by
  unfold mode1DPlan at h
  dsimp only at h
  split at h
  · exact (Option.some.inj h).symm
  · exact absurd h (by simp)

theorem mode1_one (f b : Nat) (h : L6f.mode1Plan.blocks f = some b) : b = 1 := nomatch h

theorem explicit_one (f b : Nat) (h : explicitPlan.blocks f = some b) : b = 1 := nomatch h

/-- nist-lean's verifier rejects the empty signature (by its length) once the key expands. -/
theorem noble_empty (p : Level) (x y : Nat) (pk : Bytes) (key : Key) (digest : Digest) (hpk : pk.length = p.pkBytes)
    (hk : expandFront p (fips x y) pk = some key) :
    verifyNoble p (fips x y) pk digest.val [] [] = some false := by
  rw [expand_eq] at hk
  unfold verifyNoble
  rw [hpk, hk]
  cases p <;> rfl

/-- `hdef` from the expanded key, for the empty signature. -/
theorem hdef_empty (p : Level) (x y : Nat) (pk : Bytes) (key : Key) (digest : Digest) (hpk : pk.length = p.pkBytes)
    (hk : expandFront p (fips x y) pk = some key) :
    (verifyNoble p (fips x y) pk digest.val [] []).isSome = true := by
  rw [noble_empty p x y pk key digest hpk hk]
  rfl

/-- FIPS 204 does not accept the empty signature. -/
theorem fips_empty (p : Level) (x y : Nat) (pk : Bytes) (key : Key) (digest : Digest) (hpk : pk.length = p.pkBytes)
    (hk : expandFront p (fips x y) pk = some key) :
    FIPS204.Verify p (FIPS204.shake x y) pk digest.val [] [] ≠ some true := by
  intro h
  rw [← nist_accept p x y pk digest.val [] [] ideal 0 0, serialized_fips, noble_empty p x y pk key digest hpk hk] at h
  exact absurd h (by decide)

/-- `hdef` of the soundness forms (`walletCall` answers on the expanded key). -/
theorem hwallet_empty (p : Level) (x y : Nat) (pk : Bytes) (key : Key) (digest : Digest) (err : PhaseError)
    (a b : Nat) (hpk : pk.length = p.pkBytes) (hk : expandFront p (fips x y) pk = some key) :
    (walletCall p (fips x y) (serialize key) digest [] err a b).isSome = true := by
  rw [wallet_call_eq p x y pk digest [] key err a b hpk hk, Option.isSome_map]
  exact hdef_empty p x y pk key digest hpk hk

end L21e
