/- SPDX-License-Identifier: MIT
   L20c: the context entry `verify(bytes,bytes,bytes,bytes)` of the generic ML-DSA-65 verifier ZKNOX_dilithium65,
   closed. L19b's accept-domain hypothesis `CtxAccept65` is proved from the world model `VerifierModel65S … img170`
   (the accepting run `frame_acceptC`, with the free pointer P = 226 + |ctx| + |m| symbolic and the 800-byte
   transcript path), so `VerifierCtxV E v .l65` depends only on the world model.

   * `ctx_core`: nist-lean's `fipsCall .l65` on the accept domain (the verdict of FIPS 204 Alg. 3 on SampleInBall's c).
   * `ctxAccept65`: `CtxAccept65` from `VerifierModel65S`.
   * `verifierCtx65`: `VerifierCtxV E v .l65 x y err a b` from `VerifierModel65S` alone.
   * `verifierCtx65_closed`: the same in L12g's witness world `worldS img170 v`, no hypothesis.
   * `verifierCtx65_fips`: on the expanded key of pk (`KeyBound`, the SHAKE budget `fipsCall … isSome`), the entry
     returns the ABI word 1 iff `FIPS204.Verify .l65 (FIPS204.shake x y) pk m sig ctx = some true`. -/
import L20c.Frame
import L12g.Witness

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g
open L19b L19b.C65 L12h

/-- nist-lean's answer on the accepting inputs of the context entry. -/
theorem ctx_core (x y : Nat) (err : PhaseError) (a b : Nat) (blob msg sig ctx : Bytes)
    (hs : sig.length = 3309) (hsh : shape .l65 blob = true) (hc : ctx.length ≤ 255) (hR : Rows)
    (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hR) (hg : goodN .l65 (fields .l65 sig) = true) :
    fipsCall .l65 (fips x y) blob msg sig ctx err a b =
      ((sampleEvm .l65 (signs (shake256 (sig.take 48) (136 * y))) (draws (shake256 (sig.take 48) (136 * y)))).map
        fun c => Reply.verdict (decide (sig.take 48 = shake256 (shake256 (msgE (decodeBlob .l65 blob).tr ctx msg) 64 ++
          wE .l65 (decodeBlob .l65 blob) (fields .l65 sig) hR c err) 48))) := by
  rw [fips_verdict .l65 (fips x y) blob msg sig ctx err a b (by rw [hs]; rfl) hsh hc]
  unfold publicCore
  rw [if_pos hsh]
  unfold coreWith
  rw [← hints_eq] at hn
  have hct : Level.l65.ct = 48 := rfl
  have hsb : Level.l65.sigBytes = 3309 := rfl
  have hn' : goodPacked .l65 (fields .l65 sig) = true := by rw [packed_evm_eq, good_eq]; exact hg
  cases hc : sampleEvm .l65 (signs (shake256 (sig.take 48) (136 * y))) (draws (shake256 (sig.take 48) (136 * y))) with
  | none => simp [hs, hn, hn', fips, hct, hsb, hc]
  | some c => simp [hs, hn, hn', fips, hct, hsb, hc, exactCheck_eq]

theorem replyCtx_dec (P : Prop) [Decidable P] :
    replyCtx (Reply.verdict (decide P)) = some (wordBytes (if P then 1 else 0)) := by
  by_cases h : P
  · rw [if_pos h, decide_eq_true h]; rfl
  · rw [if_neg h, decide_eq_false h]; rfl

/-- **`CtxAccept65` from the world model** (L19b's accept-domain hypothesis, discharged). -/
theorem ctxAccept65 (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) : CtxAccept65 E v x y err a b := by
  refine ⟨fun blob msg sig ctx hb hm hs hc hsh hk hw hhs hg => ?_⟩
  obtain ⟨hR, hn⟩ := Option.isSome_iff_exists.mp hhs
  rw [ctx_core x y err a b blob msg sig ctx hs hsh hc hR hn hg] at hw ⊢
  cases hcS : sampleEvm .l65 (signs (shake256 (sig.take 48) (136 * y))) (draws (shake256 (sig.take 48) (136 * y))) with
  | none => rw [hcS] at hw; simp at hw
  | some c =>
    simp only [Option.map_some, Option.bind_some]
    rw [replyCtx_dec]
    have hI := vc_short (blob.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat) (ctx.map UInt8.toNat)
      (by rw [List.length_map]; exact hb) (by rw [List.length_map]; omega) (by rw [List.length_map]; omega)
      (by rw [List.length_map]; omega)
    exact call_of_endS M _ hI (.ret _) trivial
      (fun F Fr SC => frame_acceptC F hp hh fw mx blob msg sig ctx Fr SC (shape_len blob hsh) hm hc hs hsh hk hR hn hg
        y c hcS err)

/-- **`VerifierCtxV` for ML-DSA-65, from the world model alone**: the context entry of the generic verifier answers
    `(fipsCall .l65 (fips x y) blob m sig ctx err a b).bind replyCtx` on every input with `KeyBound` where `fipsCall`
    answers. -/
theorem verifierCtx65 (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) : L19b.VerifierCtxV E v .l65 x y err a b :=
  verifierCtx65_of_accept E v hp hh fw mx _ M x y err a b (ctxAccept65 E v hp hh fw mx M x y err a b)

/-- **Closed non-vacuity**: in L12g's witness world, whose verifier frames run the generic runtime with the pinned
    helper image `img170`, the context entry satisfies `VerifierCtxV` with no hypothesis. -/
theorem verifierCtx65_closed (v x y : Nat) (err : PhaseError) (a b : Nat) :
    L19b.VerifierCtxV (worldS L12f.img170 v) v .l65 x y err a b :=
  verifierCtx65 _ v 1 0 2 3 (verifierModel65S_nonvacuous L12f.img170 v) x y err a b

/-- `CtxAccept65` in the witness world, from the bytecode (not from the reference answer table). -/
theorem ctxAccept65_closedS (v x y : Nat) (err : PhaseError) (a b : Nat) :
    CtxAccept65 (worldS L12f.img170 v) v x y err a b :=
  ctxAccept65 _ v 1 0 2 3 (verifierModel65S_nonvacuous L12f.img170 v) x y err a b

/-- **FIPS 204 form**: on the expanded key of pk, with `KeyBound` and the SHAKE budget (`fipsCall` answers), the
    context entry returns the ABI word 1 iff FIPS 204 `ML-DSA.Verify(pk, M, σ, ctx)` accepts. -/
theorem verifierCtx65_fips (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel65S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) (pk msg sig ctx : Bytes) (key : Key)
    (hpk : pk.length = Level.l65.pkBytes) (he : expandFront .l65 (fips x y) pk = some key)
    (hb : (serialize key).length < 2^32) (hm : msg.length < 2^31) (hs : sig.length < 2^32) (hc : ctx.length < 2^32)
    (hk : KeyBound .l65 (serialize key))
    (hdef : (fipsCall .l65 (fips x y) (serialize key) msg sig ctx err a b).isSome = true) :
    E.toEnv.call v (verifyCtxInput ((serialize key).map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat)) = some (wordBytes 1) ↔
      FIPS204.Verify .l65 (FIPS204.shake x y) pk msg sig ctx = some true := by
  rw [(verifierCtx65 E v hp hh fw mx M x y err a b).spec _ msg sig ctx hb hm hs hc hk hdef,
    ← nist_fips_call .l65 x y pk msg sig ctx key err a b hpk he]
  cases hr : fipsCall .l65 (fips x y) (serialize key) msg sig ctx err a b with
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

end L20c
