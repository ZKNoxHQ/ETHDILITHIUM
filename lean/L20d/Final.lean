/- SPDX-License-Identifier: MIT
   L20d: L19b's accept-domain hypothesis `CtxAccept44` discharged from the world model `VerifierModel44S` (helper
   image `img170`) and the 800-byte transcript path `Mu800`, hence `VerifierCtxV` for the context entry of the
   generic ML-DSA-44 verifier without `CtxAccept44`. -/
import L20d.Accept
import L19b.Final
import L17e.Final
set_option autoImplicit false

namespace L20d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open L19b (verifyCtxInput replyCtx VerifierCtxV)

/-- **`CtxAccept44` from the world model** and the 800-byte transcript path. -/
theorem ctxAccept44_of (E : Env3) (v hp hh fw mx : Nat) (M : L17e.VerifierModel44S E v hp hh fw mx L12f.img170)
    (H8 : Mu800 hp hh fw mx) (x y : Nat) (err : PhaseError) (a b : Nat) :
    L19b.C44.CtxAccept44 E v x y err a b := by
  refine ⟨fun blob msg sig ctx hb hm hs hcl hsh hk hw hhn hg => ?_⟩
  obtain ⟨hR, hn⟩ := Option.isSome_iff_exists.mp hhn
  rw [fips_core x y err a b blob msg sig ctx hs hsh hcl hR hn hg] at hw ⊢
  cases hc : sampleEvm .l44 (signs (shake256 (sig.take 32) (136 * y))) (draws (shake256 (sig.take 32) (136 * y))) with
  | none => rw [hc] at hw; simp at hw
  | some c =>
    simp only [Option.map_some, Option.bind_some, replyCtx]
    have hI := L19b.C44.vc_short (blob.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat) (by simpa using hb) (by simp; omega) (by simp; omega) (by simp; omega)
    have h := L17e.call_of_endS M _ hI (.ret _) trivial
      (fun F Fr SC => frame_accept_ctx F hp hh fw mx blob msg sig ctx Fr SC H8 (L17e.shape_len blob hsh) hm hcl hs hsh
        hk hR hn hg y c hc err)
    rw [h]
    simp [L12.resOut]

/-- **ML-DSA-44, context entry**: `VerifierCtxV` from the world model and the 800-byte transcript path. -/
theorem verifierCtx44_mu (E : Env3) (v hp hh fw mx : Nat) (M : L17e.VerifierModel44S E v hp hh fw mx L12f.img170)
    (H8 : Mu800 hp hh fw mx) (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCtxV E v .l44 x y err a b :=
  L19b.verifierCtx44 E v hp hh fw mx M x y err a b (ctxAccept44_of E v hp hh fw mx M H8 x y err a b)

/-- **The witness world** (L17e's `worldS44`, frames running the generic ML-DSA-44 runtime with the helper image
    `img170`): `VerifierCtxV` for the context entry holds as soon as the 800-byte transcript path does. -/
theorem verifierCtx44_closed_of_mu800 (H8 : Mu800 1 0 2 3) (v x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCtxV (L17e.worldS44 L12f.img170 v) v .l44 x y err a b :=
  verifierCtx44_mu _ v 1 0 2 3 (L17e.verifierModel44S_nonvacuous L12f.img170 v) H8 x y err a b

end L20d
