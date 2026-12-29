/- SPDX-License-Identifier: MIT
   L19b, final statements: the context entry `verify(bytes pk, bytes m, bytes signature, bytes ctx)` (selector
   0x067874cf, FIPS 204 Alg. 3 with M' = 0 ‖ |ctx| ‖ ctx ‖ M) of ZKNOX_dilithium{,65,87}, in the world models of
   the V headlines (`VerifierModel{44,65,87}S` with the pinned helper image `L12f.img170`).

   * `verifierCtx{44,65,87}_reject` (no hypothesis beyond the world model): on every input that nist-lean's
     `fipsCall` rejects before the challenge — signature length, key length or shape, |ctx| > 255 (reverts),
     malformed hints, out-of-range response (the word 0) — the call answers `(fipsCall …).bind replyCtx`.
   * `verifierCtx{44,65,87}`: `VerifierCtxV` (the equation on every input with `KeyBound` where `fipsCall`
     answers) from the world model and the accept-domain hypothesis `CtxAccept{44,65,87}` (the inputs that reach
     the challenge stage). The accept path itself is not proved here (see L19b/REPORT: every address of the
     shared routine after the transcript is P + constant with P = 226 + |ctx| + |m|, so L12g–L12j / L17e–L17g's
     concrete-address runs, P = 258, do not apply).
   * closed witnesses: `verifierCtxV_witness`, `ctxAccept{44,65,87}_closed`. -/
import L19b.Early44
import L19b.Early65
import L19b.Early87
import L19b.Witness
set_option autoImplicit false

namespace L19b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12b

/-- **ML-DSA-44, context entry**: `VerifierCtxV` from the world model and the accept-domain hypothesis. -/
theorem verifierCtx44 (E : Env3) (v hp hh fw mx : Nat) (M : L17e.VerifierModel44S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) (A : C44.CtxAccept44 E v x y err a b) :
    VerifierCtxV E v .l44 x y err a b :=
  C44.verifierCtx44_of_accept E v hp hh fw mx _ M x y err a b A

/-- **ML-DSA-65, context entry**: `VerifierCtxV` from the world model and the accept-domain hypothesis. -/
theorem verifierCtx65 (E : Env3) (v hp hh fw mx : Nat) (M : L12g.VerifierModel65S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) (A : C65.CtxAccept65 E v x y err a b) :
    VerifierCtxV E v .l65 x y err a b :=
  C65.verifierCtx65_of_accept E v hp hh fw mx _ M x y err a b A

/-- **ML-DSA-87, context entry**: `VerifierCtxV` from the world model and the accept-domain hypothesis. -/
theorem verifierCtx87 (E : Env3) (v hp hh fw mx : Nat) (M : L17f.VerifierModel87S E v hp hh fw mx L12f.img170)
    (x y : Nat) (err : PhaseError) (a b : Nat) (A : C87.CtxAccept87 E v x y err a b) :
    VerifierCtxV E v .l87 x y err a b :=
  C87.verifierCtx87_of_accept E v hp hh fw mx _ M x y err a b A

/-- `CtxAccept44` holds in the reference world (closed witness). -/
theorem ctxAccept44_closed (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat) :
    C44.CtxAccept44 (envCtx E .l44 x y err a b) v x y err a b :=
  ⟨fun blob msg sig ctx hb hm hs hc _ _ _ _ _ =>
    ansCtx_spec .l44 x y err a b blob msg sig ctx hb (by omega) (by omega) (by omega)⟩

/-- `CtxAccept65` holds in the reference world (closed witness). -/
theorem ctxAccept65_closed (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat) :
    C65.CtxAccept65 (envCtx E .l65 x y err a b) v x y err a b :=
  ⟨fun blob msg sig ctx hb hm hs hc _ _ _ _ _ =>
    ansCtx_spec .l65 x y err a b blob msg sig ctx hb (by omega) (by omega) (by omega)⟩

/-- `CtxAccept87` holds in the reference world (closed witness). -/
theorem ctxAccept87_closed (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat) :
    C87.CtxAccept87 (envCtx E .l87 x y err a b) v x y err a b :=
  ⟨fun blob msg sig ctx hb hm hs hc _ _ _ _ _ =>
    ansCtx_spec .l87 x y err a b blob msg sig ctx hb (by omega) (by omega) (by omega)⟩

end L19b
