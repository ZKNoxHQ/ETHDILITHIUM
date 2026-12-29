/- SPDX-License-Identifier: MIT
   L19b: what the context entry of a generic verifier must answer.

   nist-lean's `fipsCall p H blob msg sig ctx err a b` (MLDSA/Interface.lean) is the reply of
   `verify(bytes pk, bytes m, bytes signature, bytes ctx)` on the expanded-key blob: `.invalidSignatureLength`,
   then `.badPubKeyBlob` (`shape`), then `.contextTooLong` (|ctx| > 255), else the verdict of FIPS 204 Alg. 3
   (μ = H(tr ‖ 0 ‖ |ctx| ‖ ctx ‖ M)). On the EVM the three exceptional replies are reverts and the verdict is the
   ABI word of the bool (`replyCtx`).

   `VerifierCtxV E v p x y err a b`: the call of E to v on `verifyCtxInput` answers `(fipsCall …).bind replyCtx`
   for every blob with key fields below 2^23 (`KeyBound`, as `VerifierCallV`) whenever `fipsCall` has an answer at
   the SHAKE budget (x, y). The analogue of L12g's `VerifierCallV` for the digest entry. -/
import L19b.Input
import L12g.Budget
set_option autoImplicit false

namespace L19b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12b

/-- The return data of the context entry on an answer of `fipsCall`: the ABI word of the bool; the three
    exceptional answers revert. -/
def replyCtx : Reply → Option (List Nat)
  | .verdict b => some (wordBytes (if b then 1 else 0))
  | _ => none

/-- **The context entry of the verifier at v, on the inputs where `fipsCall` answers.** -/
structure VerifierCtxV (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob msg sig ctx : Bytes), blob.length < 2^32 → msg.length < 2^31 → sig.length < 2^32 →
    ctx.length < 2^32 → KeyBound p blob → (fipsCall p (fips x y) blob msg sig ctx err a b).isSome = true →
    E.toEnv.call v (verifyCtxInput (blob.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat)) = (fipsCall p (fips x y) blob msg sig ctx err a b).bind replyCtx

/-! ### `fipsCall` on the early answers -/

theorem fips_sig (p : Level) (H : Xof) (blob msg sig ctx : Bytes) (err : PhaseError) (a b : Nat)
    (hs : sig.length ≠ p.sigBytes) : fipsCall p H blob msg sig ctx err a b = some .invalidSignatureLength := by
  unfold fipsCall; rw [if_pos hs]

theorem fips_shape (p : Level) (H : Xof) (blob msg sig ctx : Bytes) (err : PhaseError) (a b : Nat)
    (hs : sig.length = p.sigBytes) (hsh : shape p blob = false) :
    fipsCall p H blob msg sig ctx err a b = some .badPubKeyBlob := by
  unfold fipsCall; rw [if_neg (by omega), if_pos hsh]

theorem fips_long (p : Level) (H : Xof) (blob msg sig ctx : Bytes) (err : PhaseError) (a b : Nat)
    (hs : sig.length = p.sigBytes) (hsh : shape p blob = true) (hc : 255 < ctx.length) :
    fipsCall p H blob msg sig ctx err a b = some .contextTooLong := by
  unfold fipsCall; rw [if_neg (by omega), if_neg (by rw [hsh]; decide), if_pos hc]

/-- **`fipsCall` on malformed hints or an out-of-range response** answers the verdict false. -/
theorem fips_early (p : Level) (H : Xof) (blob msg sig ctx : Bytes) (err : PhaseError) (a b : Nat)
    (hs : sig.length = p.sigBytes) (hsh : shape p blob = true) (hc : ctx.length ≤ 255)
    (hbad : hintsNoble p (indices p sig) (counts p sig) = none ∨ goodN p (fields p sig) = false) :
    fipsCall p H blob msg sig ctx err a b = some (.verdict false) := by
  unfold fipsCall publicCore
  rw [if_neg (by omega), if_neg (by rw [hsh]; decide), if_neg (by omega), if_pos hsh]
  unfold coreWith
  rw [← hints_eq] at hbad
  have hn : goodPacked p (fields p sig) = goodN p (fields p sig) := by
    rw [packed_evm_eq, good_eq]
  rcases hbad with h | h
  · simp [hs, h]
  · cases hh : hintsEvm p (indices p sig) (counts p sig) with
    | none => simp [hs, hh]
    | some hR => simp [hs, hh, hn, h]

/-- The reply of `fipsCall` with a verdict. -/
theorem fips_verdict (p : Level) (H : Xof) (blob msg sig ctx : Bytes) (err : PhaseError) (a b : Nat)
    (hs : sig.length = p.sigBytes) (hsh : shape p blob = true) (hc : ctx.length ≤ 255) :
    fipsCall p H blob msg sig ctx err a b = (publicCore p H blob msg sig ctx err a b).map Reply.verdict := by
  unfold fipsCall
  rw [if_neg (by omega), if_neg (by rw [hsh]; decide), if_neg (by omega)]

end L19b
