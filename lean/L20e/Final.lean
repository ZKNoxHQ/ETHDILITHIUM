/- SPDX-License-Identifier: MIT
   L20e, final statements: the accept path of the context entry `verify(bytes pk, bytes m, bytes signature,
   bytes ctx)` (selector 0x067874cf) of the generic ML-DSA-87 verifier ZKNOX_dilithium87, with the free pointer
   P = 226 + |ctx| + |m| symbolic, in L17f's world model `VerifierModel87S` (helper image `L12f.img170`).

   * `ctxAccept87`: L19b's accept-domain hypothesis `CtxAccept87` holds in every world of the model: on the inputs
     whose transcript is not 800 bytes long (`ctx_call87`, the helper computes μ) and on those whose transcript
     is 800 bytes long (|ctx| + |m| = 734, P = 960, `ctx_call800`: the verifier's own sponge computes μ).
   * `verifierCtx87`: `VerifierCtxV E v .l87` from `VerifierModel87S` alone.
   * `verifierCtx87_closed`: the same in L17f's witness world `worldS87 img170 v` (immutables 1 0 2 3), with no
     hypothesis. -/
import L20e.A800
import L17f.Witness

set_option autoImplicit false

namespace L20e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12b L19b
open L17f (VerifierModel87S)

/-- **`CtxAccept87` from the world model.** -/
theorem ctxAccept87 (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel87S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) : C87.CtxAccept87 E v x y err a b :=
  ⟨fun blob msg sig ctx hb hm hs hc hsh hk hw hn hg => by
    by_cases h : ctx.length + msg.length = 734
    · exact ctx_call800 E v hp hh fw mx M x y err a b blob msg sig ctx hb hm hs hc hsh hk hw hn hg h
    · exact ctx_call87 E v hp hh fw mx M x y err a b blob msg sig ctx hb hm hs hc hsh hk hw hn hg h⟩

/-- **ML-DSA-87, context entry**: `VerifierCtxV` from the world model alone. -/
theorem verifierCtx87 (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel87S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCtxV E v .l87 x y err a b :=
  C87.verifierCtx87_of_accept E v hp hh fw mx _ M x y err a b (ctxAccept87 E v hp hh fw mx M x y err a b)

/-- **Closed composition**: in L17f's witness world, whose verifier frames run the generic ML-DSA-87 runtime with
    the pinned helper image `img170`, `VerifierCtxV` for ML-DSA-87 holds with no hypothesis. -/
theorem verifierCtx87_closed (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCtxV (L17f.worldS87 L12f.img170 v) v .l87 x y err a b :=
  verifierCtx87 _ v 1 0 2 3 (L17f.verifierModel87S_nonvacuous L12f.img170 v) x y err a b

end L20e
