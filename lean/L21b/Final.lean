/- SPDX-License-Identifier: MIT
   L21b: the context entry `verify(bytes,bytes,bytes,bytes)` of the generic ML-DSA-44 verifier ZKNOX_dilithium,
   closed. L20d proved everything but the 800-byte transcript path `L20d.Mu800`; `mu800_44` (L21b/Mu800.lean)
   proves it for all immutables, so L19b's accept-domain hypothesis `CtxAccept44` and `VerifierCtxV E v .l44`
   depend only on the world model `L17e.VerifierModel44S … img170`.

   * `ctxAccept44`: `CtxAccept44` from `VerifierModel44S`.
   * `verifierCtx44`: `VerifierCtxV E v .l44 x y err a b` from `VerifierModel44S` alone.
   * `verifierCtx44_closed`: the same in L17e's witness world `worldS44 img170 v`, no hypothesis.
   * `verifierCtx44_fips`: on the expanded key of pk (`KeyBound`, the SHAKE budget `fipsCall … isSome`), the entry
     returns the ABI word 1 iff `FIPS204.Verify .l44 (FIPS204.shake x y) pk m sig ctx = some true`. -/
import L21b.Mu800
import L20d.Final

set_option autoImplicit false

namespace L21b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b
open L19b (verifyCtxInput replyCtx VerifierCtxV)

/-- **`CtxAccept44` from the world model.** -/
theorem ctxAccept44 (E : Env3) (v hp hh fw mx : Nat) (M : L17e.VerifierModel44S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) : L19b.C44.CtxAccept44 E v x y err a b :=
  L20d.ctxAccept44_of E v hp hh fw mx M (mu800_44 hp hh fw mx) x y err a b

/-- **ML-DSA-44, context entry**: `VerifierCtxV` from the world model alone. -/
theorem verifierCtx44 (E : Env3) (v hp hh fw mx : Nat) (M : L17e.VerifierModel44S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCtxV E v .l44 x y err a b :=
  L20d.verifierCtx44_mu E v hp hh fw mx M (mu800_44 hp hh fw mx) x y err a b

/-- **Closed composition**: in L17e's witness world, whose verifier frames run the generic ML-DSA-44 runtime with
    the pinned helper image `img170`, `VerifierCtxV` for ML-DSA-44 holds with no hypothesis. -/
theorem verifierCtx44_closed (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCtxV (L17e.worldS44 L12f.img170 v) v .l44 x y err a b :=
  L20d.verifierCtx44_closed_of_mu800 (mu800_44 1 0 2 3) v x y err a b

/-- **FIPS 204 form**: on the expanded key of pk, the context entry returns the ABI word 1 iff FIPS 204's
    ML-DSA.Verify (Alg. 3, pure, with context) accepts. -/
theorem verifierCtx44_fips (E : Env3) (v hp hh fw mx : Nat) (M : L17e.VerifierModel44S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) (pk msg sig ctx : Bytes) (key : Key)
    (hpk : pk.length = Level.l44.pkBytes) (he : expandFront .l44 (fips x y) pk = some key)
    (hb : (serialize key).length < 2^32) (hm : msg.length < 2^31) (hs : sig.length < 2^32) (hc : ctx.length < 2^32)
    (hk : KeyBound .l44 (serialize key))
    (hdef : (fipsCall .l44 (fips x y) (serialize key) msg sig ctx err a b).isSome = true) :
    E.toEnv.call v (verifyCtxInput ((serialize key).map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat)) = some (wordBytes 1) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk msg sig ctx = some true := by
  rw [(verifierCtx44 E v hp hh fw mx M x y err a b).spec _ msg sig ctx hb hm hs hc hk hdef,
    ← nist_fips_call .l44 x y pk msg sig ctx key err a b hpk he]
  cases hr : fipsCall .l44 (fips x y) (serialize key) msg sig ctx err a b with
  | none => rw [hr] at hdef; exact absurd hdef (by decide)
  | some r =>
    cases r with
    | verdict t =>
      cases t
      · simp only [Option.bind_some, replyCtx, Option.some.injEq, Reply.verdict.injEq]
        exact ⟨fun h => absurd h (by decide), fun h => absurd h (by decide)⟩
      · simp [replyCtx]
    | code w => simp [replyCtx]
    | invalidSignatureLength => simp [replyCtx]
    | contextTooLong => simp [replyCtx]
    | badPubKeyBlob => simp [replyCtx]

/-- `verifierCtx44_fips` in the witness world, with no world hypothesis. -/
theorem verifierCtx44_fips_closed (v x y : Nat) (err : PhaseError) (a b : Nat) (pk msg sig ctx : Bytes) (key : Key)
    (hpk : pk.length = Level.l44.pkBytes) (he : expandFront .l44 (fips x y) pk = some key)
    (hb : (serialize key).length < 2^32) (hm : msg.length < 2^31) (hs : sig.length < 2^32) (hc : ctx.length < 2^32)
    (hk : KeyBound .l44 (serialize key))
    (hdef : (fipsCall .l44 (fips x y) (serialize key) msg sig ctx err a b).isSome = true) :
    (L17e.worldS44 L12f.img170 v).toEnv.call v (verifyCtxInput ((serialize key).map UInt8.toNat)
      (msg.map UInt8.toNat) (sig.map UInt8.toNat) (ctx.map UInt8.toNat)) = some (wordBytes 1) ↔
      FIPS204.Verify .l44 (FIPS204.shake x y) pk msg sig ctx = some true :=
  verifierCtx44_fips _ v 1 0 2 3 (L17e.verifierModel44S_nonvacuous L12f.img170 v) x y err a b pk msg sig ctx key hpk
    he hb hm hs hc hk hdef

end L21b
