/- SPDX-License-Identifier: MIT
   L1b: the two `verify` functions of DFQ65X2 against FIPS 204 without budgets.

   MLDSA/KS/Host/Nist.lean states the frame against `FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1))`,
   at fixed budgets, with `hkey` at these budgets and, for the verdicts `false`, the hypothesis `hc` that
   SampleInBall of FIPS 204 ends within n + 1 blocks. Here the verdict of FIPS 204 is
   `FIPS204.Verdict` (a verdict at some budget, unique by `FIPS204.verdict_unique`), and

     hkey  becomes `∃ a c, expandNoble .l65 (fips a c) pk = some key`: the key of the frame is the
           expansion of pk once ExpandA has ended (it does not depend on the budget, `expandNoble_stable`);
     hc    disappears from the forward direction: `FIPS204.noble_of_verify` shows that a verdict of
           FIPS 204 reached before SampleInBall (lengths, malformed hint) is also the verdict of the Noble
           model at the same budget, so no termination hypothesis is needed;
     hc    becomes, in the soundness direction, `∃ a c, (SampleInBall … (shake a c) c̃).isSome` (SampleInBall
           ends at some budget). Without it the frame still never succeeds on a signature that FIPS 204
           rejects: either FIPS 204 accepts, or its run never ends (every budget gives `none`).

   noble_of_verify, expandNoble_stable, expandNoble_ball, key_at, expandA_isSome, verify_lift: budgets.
   fips_of_nonreject: from "the Noble model never rejects" to the three facts on FIPS 204 used by the
   soundness theorems of L1b/Frame.lean. -/
import MLDSA.KS.Host.Nist

namespace MLDSA.FIPS204

/-- A verdict of FIPS 204 is the verdict of the Noble model on the same XOF, for a key of the right
    length whose ExpandA ends. No hypothesis on SampleInBall: a verdict reached before line 8 of
    Algorithm 8 is a rejection (lengths or hint), which the Noble model also returns. -/
theorem noble_of_verify (p : Level) (H : Xof) (pk M sigma ctx : Bytes) (b : Bool)
    (hpk : pk.length = p.pkBytes) (hA : (ExpandA p H (pk.take 32)).isSome)
    (h : Verify p H pk M sigma ctx = some b) : verifyNoble p H pk M sigma ctx = some b := by
  by_cases hc : (SampleInBall p H (sigDecode p sigma).1).isSome
  · rw [← verify_eq_noble p H pk M sigma ctx hpk ⟨by rw [pkDecode_rho]; exact hA, hc⟩]
    exact h
  · have hcn : SampleInBall p H (sigDecode p sigma).1 = none := Option.not_isSome_iff_eq_none.mp hc
    obtain ⟨_, _, _, _, _, _, _, hpl, hsl⟩ := derived p
    obtain ⟨A, hA'⟩ := Option.isSome_iff_exists.mp hA
    unfold Verify at h
    by_cases hctx : ctx.length > 255
    · rw [if_pos hctx] at h
      exact absurd h (by simp)
    rw [if_neg hctx] at h
    dsimp only at h
    rw [verify_internal_def, hpl, hsl] at h
    have hnot : ¬(pk.length ≠ p.pkBytes ∨ ctx.length > 255) := by
      intro hh
      rcases hh with hh | hh
      · exact hh hpk
      · exact hctx hh
    rw [verifyNoble_def, if_neg hnot, expandNoble_eq, hA']
    simp only [Option.map_some, Option.bind_some]
    rw [coreNoble_def]
    by_cases hs : sigma.length = p.sigBytes
    · have hlen : ¬(pk.length ≠ p.pkBytes ∨ sigma.length ≠ p.sigBytes) := by
        intro hh
        rcases hh with hh | hh
        · exact hh hpk
        · exact hh hs
      rw [if_neg hlen, sigDecode_h p sigma hs] at h
      rw [if_neg (not_not_intro hs)]
      cases hh : hintsNoble p (indices p sigma) (counts p sigma) with
      | none =>
        rw [hh] at h
        exact h
      | some hint =>
        rw [hh] at h
        dsimp only at h
        rw [pkDecode_rho, hA'] at h
        dsimp only at h
        rw [hcn] at h
        exact absurd h (by simp)
    · rw [if_pos (Or.inr hs)] at h
      rw [if_pos hs]
      exact h

end MLDSA.FIPS204

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2

/-- The expansion of the Noble model does not change when the budgets grow. -/
theorem expandNoble_stable (p : Level) {a c a' c' : Nat} (ha : a ≤ a') (hc : c ≤ c') (pk : Bytes) (key : Key)
    (h : expandNoble p (fips a c) pk = some key) : expandNoble p (fips a' c') pk = some key := by
  rw [← expand_eq] at h ⊢
  exact expandFront_stable p ha hc pk key h

/-- The ExpandA of FIPS 204 ends on a key that the Noble model expands. -/
theorem expandA_isSome (p : Level) (H : Xof) (pk : Bytes) (key : Key) (h : expandNoble p H pk = some key) :
    (FIPS204.ExpandA p H (pk.take 32)).isSome := by
  rw [FIPS204.expandNoble_eq] at h
  cases hA : FIPS204.ExpandA p H (pk.take 32) with
  | none => rw [hA] at h; exact absurd h (by simp)
  | some A => rfl

/-- A verdict of FIPS 204 and a key expanded at some budget: both hold at a common larger budget, of the
    shape (blocksA, n + 1) of the KS theorems, where the Noble model returns the same verdict. -/
theorem verify_lift (p : Level) (a c : Nat) (pk M sig ctx : Bytes) (key : Key) (b : Bool)
    (hkey : expandNoble p (fips a c) pk = some key) (hpk : pk.length = p.pkBytes)
    (hb : FIPS204.Verdict p pk M sig ctx b) :
    ∃ A n, expandNoble p (fips A (n + 1)) pk = some key ∧
      FIPS204.Verify p (FIPS204.shake A (n + 1)) pk M sig ctx = some b ∧
      verifyNoble p (fips A (n + 1)) pk M sig ctx = some b := by
  obtain ⟨a', c', h⟩ := hb
  have ha : a ≤ max a a' := Nat.le_max_left _ _
  have ha' : a' ≤ max a a' := Nat.le_max_right _ _
  have hc : c ≤ max c c' + 1 := by omega
  have hc' : c' ≤ max c c' + 1 := by omega
  have hk := expandNoble_stable p ha hc pk key hkey
  have hv := FIPS204.verify_stable p ha' hc' pk M sig ctx b h
  refine ⟨max a a', max c c', hk, hv, ?_⟩
  have hv' := hv
  rw [← fips_standard] at hv'
  exact FIPS204.noble_of_verify p _ pk M sig ctx b hpk (expandA_isSome p _ pk key hk) hv'

/-- The expansion of the Noble model does not read the challenge stream. -/
theorem expandNoble_ball (p : Level) (a c c' : Nat) (pk : Bytes) :
    expandNoble p (fips a c) pk = expandNoble p (fips a c') pk := by
  rw [FIPS204.expandNoble_eq, FIPS204.expandNoble_eq]
  rfl

/-- A key expanded at some budget is expanded at every budget (A, m) with A ≥ a. -/
theorem key_at (p : Level) (a c : Nat) (pk : Bytes) (key : Key) (hkey : expandNoble p (fips a c) pk = some key)
    (A m : Nat) (hA : a ≤ A) : expandNoble p (fips A m) pk = some key := by
  rw [expandNoble_ball p A m c]
  exact expandNoble_stable p hA (Nat.le_refl c) pk key hkey

/-- The Noble model never rejects at a budget (A, n + 1) with A ≥ a, and FIPS 204 terminates its
    SampleInBall at some budget: then FIPS 204 has no verdict `false`, accepts or never decides,
    and accepts once SampleInBall ends. The common core of the two soundness theorems. -/
theorem fips_of_nonreject (a c : Nat) (pk M sig ctx : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (hctx : ctx.length ≤ 255)
    (hne : ∀ A n, a ≤ A → verifyNoble .l65 (fips A (n + 1)) pk M sig ctx ≠ some false) :
    ¬FIPS204.Verdict .l65 pk M sig ctx false ∧
      (FIPS204.Verdict .l65 pk M sig ctx true ∨ ∀ a c, FIPS204.Verify .l65 (FIPS204.shake a c) pk M sig ctx = none) ∧
      ((∃ a c, (FIPS204.SampleInBall .l65 (FIPS204.shake a c) (FIPS204.sigDecode .l65 sig).1).isSome) →
        FIPS204.Verdict .l65 pk M sig ctx true) := by
  have hnf : ¬FIPS204.Verdict .l65 pk M sig ctx false := by
    rintro ⟨a', c', h⟩
    have ha : a ≤ max a a' := Nat.le_max_left _ _
    have ha' : a' ≤ max a a' := Nat.le_max_right _ _
    have hc : c ≤ max c c' + 1 := by omega
    have hc' : c' ≤ max c c' + 1 := by omega
    have hk := expandNoble_stable .l65 ha hc pk key hkey
    have hv := FIPS204.verify_stable .l65 ha' hc' pk M sig ctx false h
    rw [← fips_standard] at hv
    exact hne (max a a') (max c c') ha
      (FIPS204.noble_of_verify .l65 _ pk M sig ctx false hpk (expandA_isSome .l65 _ pk key hk) hv)
  refine ⟨hnf, ?_, ?_⟩
  · by_cases hex : ∃ a c b, FIPS204.Verify .l65 (FIPS204.shake a c) pk M sig ctx = some b
    · obtain ⟨a', c', b, h⟩ := hex
      cases b with
      | false => exact absurd ⟨a', c', h⟩ hnf
      | true => exact Or.inl ⟨a', c', h⟩
    · refine Or.inr fun a' c' => ?_
      cases hv : FIPS204.Verify .l65 (FIPS204.shake a' c') pk M sig ctx with
      | none => rfl
      | some b => exact absurd ⟨a', c', b, hv⟩ hex
  · rintro ⟨a', c', hs⟩
    obtain ⟨s, hs'⟩ := Option.isSome_iff_exists.mp hs
    have ha : a ≤ max a a' := Nat.le_max_left _ _
    have ha' : a' ≤ max a a' := Nat.le_max_right _ _
    have hc : c ≤ max c c' + 1 := by omega
    have hc' : c' ≤ max c c' + 1 := by omega
    have hk := expandNoble_stable .l65 ha hc pk key hkey
    have hs2 : (FIPS204.SampleInBall .l65 (FIPS204.shake (max a a') (max c c' + 1))
        (FIPS204.sigDecode .l65 sig).1).isSome := by
      rw [← fips_standard] at hs' ⊢
      rw [FIPS204.SampleInBall_mono .l65 _ _ (fips_extends ha' hc') _ s hs']
      rfl
    exact ⟨_, _, fips_accept_of_noble (max a a') (max c c' + 1) pk M sig ctx key hk hpk hctx hs2
      (hne _ _ ha)⟩

end MLDSA.KS.Host
