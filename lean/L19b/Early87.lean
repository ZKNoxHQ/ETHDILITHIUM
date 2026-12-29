/- SPDX-License-Identifier: MIT
   L19b: the context entry of the generic ML-DSA-87 verifier in L17f's world model `VerifierModel87S`.

   * `verifierCtx87_reject`: on every input where nist-lean's `fipsCall .l87` rejects before the challenge
     (signature length ≠ 4627, key of the wrong shape, |ctx| > 255, malformed hints, out-of-range response), the
     call's answer is `(fipsCall …).bind replyCtx`: a revert for the first three, the word 0 for the last two.
     Proved from the bytecode (L19b/Entry87, Decode87), the sub-calls (`SubCalls87`) and L17d's `fwdSpec87` (via L17f).
   * `CtxAccept87`: the rest, the inputs with well-formed hints and an in-range response (the challenge stage with
     its refills, the matrix rows, μ = H(tr ‖ 0 ‖ |ctx| ‖ ctx ‖ m) and the final comparison) as a hypothesis.
   * `verifierCtx87_of_accept`: `VerifierModel87S` and `CtxAccept87` give `VerifierCtxV E v .l87`. -/
import L19b.Decode87
import L19b.Spec
set_option autoImplicit false

namespace L19b.C87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12b L12g L19b
open L17b (Frame87)
open L17f (SubCalls87 VerifierModel87S)

theorem vc_short (blob msg sig ctx : List Nat) (hb : blob.length < 2^32) (hm : msg.length < 2^32)
    (hs : sig.length < 2^32) (hc : ctx.length < 2^32) : (verifyCtxInput blob msg sig ctx).length < 2^64 := by
  rw [vc_length]
  have := (ceil32_le blob.length).2; have := (ceil32_le msg.length).2
  have := (ceil32_le sig.length).2; have := (ceil32_le ctx.length).2
  simp only [offC, offS, offM]; omega

/-- The call's answer from a run of every frame to a revert. -/
theorem call_rev {E : Env3} {v hp hh fw mx : Nat} {hc : List UInt8} (M : VerifierModel87S E v hp hh fw mx hc)
    (I : List Nat) (hI : I.length < 2^64)
    (hrun : ∀ F, Frame87 F hp hh fw mx I → SubCalls87 F hp fw mx hc → ∃ out, RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.rev out)) :
    E.toEnv.call v I = none := by
  obtain ⟨F, Fr, SC, hF⟩ := M.frame I hI
  obtain ⟨out, h⟩ := hrun F Fr SC
  obtain ⟨m', bb, h⟩ := h 0
  exact hF (.rev out) m' bb trivial h

/-- **The context entry on every input that `fipsCall .l87` rejects before the challenge.** -/
theorem verifierCtx87_reject (E : Env3) (v hp hh fw mx : Nat) (hc' : List UInt8)
    (M : VerifierModel87S E v hp hh fw mx hc') (x y : Nat) (err : PhaseError) (a b : Nat)
    (blob msg sig ctx : Bytes) (hb : blob.length < 2^32) (hm : msg.length < 2^32) (hs : sig.length < 2^32)
    (hc : ctx.length < 2^32)
    (hcase : sig.length ≠ 4627 ∨ shape .l87 blob = false ∨ 255 < ctx.length ∨
      hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = none ∨ goodN .l87 (fields .l87 sig) = false) :
    E.toEnv.call v (verifyCtxInput (blob.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat)) = (fipsCall .l87 (fips x y) blob msg sig ctx err a b).bind replyCtx := by
  have hI := vc_short (blob.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat) (ctx.map UInt8.toNat)
    (by simpa using hb) (by simpa using hm) (by simpa using hs) (by simpa using hc)
  have s87 : Level.l87.sigBytes = 4627 := rfl
  have bl : Level.l87.blobBytes = 67680 := rfl
  rcases (Classical.em (sig.length = 4627)).symm with h1 | h1
  · rw [fips_sig _ _ _ _ _ _ _ _ _ (by rw [s87]; exact h1)]
    exact call_rev M _ hI fun F Fr _ => sig4_87 F hp hh fw mx _ _ _ _ Fr (by simpa using hb) (by simpa using hm)
      (by simpa using hs) (by simpa using hc) (by simpa using h1) [] _ 0 []
  have h1' : (sig.map UInt8.toNat).length = 4627 := by simpa using h1
  rcases (Classical.em (shape .l87 blob = true)).symm with h2 | h2
  · have h2' : shape .l87 blob = false := by simpa using h2
    rw [fips_shape _ _ _ _ _ _ _ _ _ (by rw [s87]; exact h1) h2']
    by_cases hl : blob.length = 67680
    · exact call_rev M _ hI fun F Fr _ => hdr4_87 F hp hh fw mx blob _ _ _ Fr hl (by simpa using hm)
        (by simpa using hc) h1' h2' [] _ 0 []
    · exact call_rev M _ hI fun F Fr _ => len4_87 F hp hh fw mx _ _ _ _ Fr (by simpa using hb) (by simpa using hm)
        (by simpa using hc) h1' (by simpa using hl) [] _ 0 []
  have hl : blob.length = 67680 := by
    unfold shape at h2; simp only [Bool.and_eq_true, decide_eq_true_eq] at h2; rw [← bl]; exact h2.1.1
  by_cases h3 : 255 < ctx.length
  · rw [fips_long _ _ _ _ _ _ _ _ _ (by rw [s87]; exact h1) h2 h3]
    exact call_rev M _ hI fun F Fr _ => ctx4_87 F hp hh fw mx blob _ _ _ Fr hl (by simpa using hm)
      (by simpa using hc) h1' h2 (by simpa using h3) [] _ 0 []
  have hbad : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = none ∨ goodN .l87 (fields .l87 sig) = false := by
    rcases hcase with h | h | h | h
    · exact absurd h1 h
    · rw [h] at h2; exact absurd h2 (by decide)
    · exact absurd h h3
    · exact h
  rw [fips_early _ _ _ _ _ _ _ _ _ (by rw [s87]; exact h1) h2 (by omega) hbad]
  show _ = some (wordBytes 0)
  exact L17f.call_of_endS87 M _ hI (.ret _) trivial fun F Fr SC => frame_early4 F hp hh fw mx hc' blob _ sig _ Fr SC
    hl (by simpa using hm) (by simpa using (Nat.le_of_not_lt h3)) h1 h2 hbad

/-- **The accepting part of the context entry (hypothesis)**: `VerifierCtxV`'s equation on the inputs with a
    4627-byte signature, a key of the right shape and `KeyBound`, |ctx| ≤ 255, well-formed hints and an in-range
    response, whenever `fipsCall` answers. -/
structure CtxAccept87 (E : Env3) (v : Nat) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob msg sig ctx : Bytes), blob.length < 2^32 → msg.length < 2^31 → sig.length = 4627 →
    ctx.length ≤ 255 → shape .l87 blob = true → KeyBound .l87 blob →
    (fipsCall .l87 (fips x y) blob msg sig ctx err a b).isSome = true →
    (hintsNoble .l87 (indices .l87 sig) (counts .l87 sig)).isSome = true → goodN .l87 (fields .l87 sig) = true →
    E.toEnv.call v (verifyCtxInput (blob.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat)) = (fipsCall .l87 (fips x y) blob msg sig ctx err a b).bind replyCtx

/-- **`VerifierCtxV` for ML-DSA-87** from the world model and `CtxAccept87`. -/
theorem verifierCtx87_of_accept (E : Env3) (v hp hh fw mx : Nat) (hc' : List UInt8)
    (M : VerifierModel87S E v hp hh fw mx hc') (x y : Nat) (err : PhaseError) (a b : Nat)
    (A : CtxAccept87 E v x y err a b) : VerifierCtxV E v .l87 x y err a b := by
  refine ⟨fun blob msg sig ctx hb hm hs hc hk hw => ?_⟩
  by_cases h : sig.length = 4627 ∧ shape .l87 blob = true ∧ ctx.length ≤ 255 ∧
      (hintsNoble .l87 (indices .l87 sig) (counts .l87 sig)).isSome = true ∧ goodN .l87 (fields .l87 sig) = true
  · exact A.spec blob msg sig ctx hb hm h.1 h.2.2.1 h.2.1 hk hw h.2.2.2.1 h.2.2.2.2
  · apply verifierCtx87_reject E v hp hh fw mx hc' M x y err a b blob msg sig ctx hb (by omega) hs hc
    by_cases h1 : sig.length = 4627
    · by_cases h2 : shape .l87 blob = true
      · by_cases h3 : ctx.length ≤ 255
        · right; right; right
          cases hh : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) with
          | none => exact .inl rfl
          | some hR =>
            right
            cases hg : goodN .l87 (fields .l87 sig)
            · rfl
            · exact absurd ⟨h1, h2, h3, by rw [hh]; rfl, hg⟩ h
        · exact .inr (.inr (.inl (by omega)))
      · exact .inr (.inl (by simpa using h2))
    · exact .inl h1

/-- **`CtxAccept87` is satisfiable**: a world whose calls to v answer `(fipsCall …).bind replyCtx` on the
    context calldata (the calldata determines the four arguments). -/
theorem ctxAccept87_nonvacuous (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat)
    (ans : List Nat → Option (List Nat))
    (hans : ∀ (blob msg sig ctx : Bytes), ans (verifyCtxInput (blob.map UInt8.toNat) (msg.map UInt8.toNat)
      (sig.map UInt8.toNat) (ctx.map UInt8.toNat)) = (fipsCall .l87 (fips x y) blob msg sig ctx err a b).bind replyCtx) :
    CtxAccept87 { E with toEnv := { E.toEnv with call := fun _ I => ans I } } v x y err a b :=
  ⟨fun blob msg sig ctx _ _ _ _ _ _ _ _ _ => hans blob msg sig ctx⟩

end L19b.C87
