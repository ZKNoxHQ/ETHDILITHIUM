/- SPDX-License-Identifier: MIT
   L19b: the context calldata determines its four arguments (`vc_inj`), and a world whose verifier answers
   `(fipsCall …).bind replyCtx` on that calldata exists (`ansCtx`, `verifierCtxV_witness`): the closed
   non-vacuity witnesses of `VerifierCtxV` and of the `CtxAccept` hypotheses. Level independent. -/
import L19b.Spec
set_option autoImplicit false

namespace L19b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12b

theorem bytes_eq_of (A A' : List UInt8) (hl : A.length = A'.length)
    (h : ∀ i, i < A.length → (A.getD i 0).toNat = (A'.getD i 0).toNat) : A = A' := by
  apply List.ext_getElem hl
  intro i h1 h2
  have := UInt8.toNat_inj.mp (h i h1)
  simpa [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h1, List.getElem?_eq_getElem h2] using this

/-- **The context calldata determines the key, the message, the signature and the context.** -/
theorem vc_inj (B M S X B' M' S' X' : Bytes)
    (hB : B.length < 2^32) (hM : M.length < 2^32) (hS : S.length < 2^32) (hX : X.length < 2^32)
    (hB' : B'.length < 2^32) (hM' : M'.length < 2^32) (hS' : S'.length < 2^32) (hX' : X'.length < 2^32)
    (h : verifyCtxInput (B.map UInt8.toNat) (M.map UInt8.toNat) (S.map UInt8.toNat) (X.map UInt8.toNat) =
      verifyCtxInput (B'.map UInt8.toNat) (M'.map UInt8.toNat) (S'.map UInt8.toNat) (X'.map UInt8.toNat)) :
    B = B' ∧ M = M' ∧ S = S' ∧ X = X' := by
  have lB : B.length = B'.length := by
    have h1 := vc_lB (B.map UInt8.toNat) (M.map UInt8.toNat) (S.map UInt8.toNat) (X.map UInt8.toNat)
      (by simp; omega)
    rw [h, vc_lB _ _ _ _ (by simp; omega)] at h1
    simpa using h1.symm
  have oM : offM (B.map UInt8.toNat) = offM (B'.map UInt8.toNat) := by simp [offM, lB]
  have lM : M.length = M'.length := by
    have h1 := vc_lM (B.map UInt8.toNat) (M.map UInt8.toNat) (S.map UInt8.toNat) (X.map UInt8.toNat)
      (by simp; omega)
    rw [h, oM, vc_lM _ _ _ _ (by simp; omega)] at h1
    simpa using h1.symm
  have oS : offS (B.map UInt8.toNat) (M.map UInt8.toNat) = offS (B'.map UInt8.toNat) (M'.map UInt8.toNat) := by
    simp [offS, offM, lB, lM]
  have lS : S.length = S'.length := by
    have h1 := vc_lS (B.map UInt8.toNat) (M.map UInt8.toNat) (S.map UInt8.toNat) (X.map UInt8.toNat)
      (by simp; omega)
    rw [h, oS, vc_lS _ _ _ _ (by simp; omega)] at h1
    simpa using h1.symm
  have oC : offC (B.map UInt8.toNat) (M.map UInt8.toNat) (S.map UInt8.toNat) =
      offC (B'.map UInt8.toNat) (M'.map UInt8.toNat) (S'.map UInt8.toNat) := by
    simp [offC, offS, offM, lB, lM, lS]
  have lX : X.length = X'.length := by
    have h1 := vc_lC (B.map UInt8.toNat) (M.map UInt8.toNat) (S.map UInt8.toNat) (X.map UInt8.toNat)
      (by simp; omega)
    rw [h, oC, vc_lC _ _ _ _ (by simp; omega)] at h1
    simpa using h1.symm
  refine ⟨bytes_eq_of _ _ lB fun i hi => ?_, bytes_eq_of _ _ lM fun i hi => ?_,
    bytes_eq_of _ _ lS fun i hi => ?_, bytes_eq_of _ _ lX fun i hi => ?_⟩
  · rw [← vc_blob B _ _ _ i hi, h, vc_blob B' _ _ _ i (by omega)]
  · rw [← vc_msg _ M _ _ i hi, h, oM, vc_msg _ M' _ _ i (by omega)]
  · rw [← vc_sig _ _ S _ i hi, h, oS, vc_sig _ _ S' _ i (by omega)]
  · rw [← vc_ctx _ _ _ X i hi, h, oC, vc_ctx _ _ _ X' i (by omega)]

/-- The arguments of a context calldata with lengths below 2^32. -/
def CtxArgs (I : List Nat) (q : Bytes × Bytes × Bytes × Bytes) : Prop :=
  q.1.length < 2^32 ∧ q.2.1.length < 2^32 ∧ q.2.2.1.length < 2^32 ∧ q.2.2.2.length < 2^32 ∧
  I = verifyCtxInput (q.1.map UInt8.toNat) (q.2.1.map UInt8.toNat) (q.2.2.1.map UInt8.toNat) (q.2.2.2.map UInt8.toNat)

/-- **The reference answer** on a context calldata: `(fipsCall …).bind replyCtx` of its arguments. -/
noncomputable def ansCtx (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) (I : List Nat) : Option (List Nat) :=
  open Classical in
  if h : ∃ q, CtxArgs I q then
    (fipsCall p (fips x y) (Classical.choose h).1 (Classical.choose h).2.1 (Classical.choose h).2.2.1
      (Classical.choose h).2.2.2 err a b).bind replyCtx
  else none

theorem ansCtx_spec (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) (blob msg sig ctx : Bytes)
    (hb : blob.length < 2^32) (hm : msg.length < 2^32) (hs : sig.length < 2^32) (hc : ctx.length < 2^32) :
    ansCtx p x y err a b (verifyCtxInput (blob.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat)) = (fipsCall p (fips x y) blob msg sig ctx err a b).bind replyCtx := by
  have hex : ∃ q, CtxArgs (verifyCtxInput (blob.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat)) q := ⟨(blob, msg, sig, ctx), hb, hm, hs, hc, rfl⟩
  unfold ansCtx
  rw [dif_pos hex]
  obtain ⟨h1, h2, h3, h4, h5⟩ := Classical.choose_spec hex
  obtain ⟨e1, e2, e3, e4⟩ := vc_inj _ _ _ _ _ _ _ _ hb hm hs hc h1 h2 h3 h4 h5
  rw [← e1, ← e2, ← e3, ← e4]

/-- The environment E with every call answered by `ansCtx`. -/
noncomputable def envCtx (E : Env3) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) : Env3 :=
  { E with toEnv := { E.toEnv with call := fun _ I => ansCtx p x y err a b I } }

/-- **`VerifierCtxV` is satisfiable** (closed witness, every level). -/
theorem verifierCtxV_witness (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat) :
    VerifierCtxV (envCtx E p x y err a b) v p x y err a b :=
  ⟨fun blob msg sig ctx hb hm hs hc _ _ => ansCtx_spec p x y err a b blob msg sig ctx hb (by omega) hs hc⟩

end L19b
