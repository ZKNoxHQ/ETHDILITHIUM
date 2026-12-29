/- SPDX-License-Identifier: MIT
   The simulation for one run, from given counters. -/
import H4.Glue
set_option autoImplicit false

namespace MLDSA.KS.H4.Sim
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The old code ends: the new code ends with the same result, or both have reached an exit. -/
theorem sim_end1 {G : Gl} {F : Nat → Nat} {E0 E : Env3} (V : Env2 G F E0 E) {T0 T1 : List Nat} {fuel : Nat}
    (hall : G.Cs.all (segOK G fuel) = true) {c : Cut} {S0 S1 : St} (hok : segOK G fuel c = true) (hex : c.ex = false)
    {b0 b1 : List Nat} (r : RelC G.D G.W G.nf F T0 T1 c S0 b0 S1 b1) {res : Res} (hres : Halted res)
    {g0 g : Nat} {b : List Nat} (hrun : Reach4 E0 ((.run S0, g0), b0) ((res, g), b)) (g1 : Nat) :
    (Nr G res ∧ ∃ m' b, Reach4 E ((.run S1, g1), b1) ((res, m'), b)) ∨
      ∃ c' ∈ G.Cs, c'.ex = true ∧ ∃ S0' S1' g0' g1' b0' b1', Reach4 E0 ((.run S0', g0'), b0') ((res, g), b) ∧
        Reach4 E0 ((.run S0, g0), b0) ((.run S0', g0'), b0') ∧
        Reach4 E ((.run S1, g1), b1) ((.run S1', g1'), b1') ∧ RelC G.D G.W G.nf F T0 T1 c' S0' b0' S1' b1' ∧
        ∀ a, inP G.prot a → S0'.mem a = S0.mem a := by
  obtain ⟨N, hN⟩ := hrun
  have N0 : 0 < N := by
    rcases Nat.eq_zero_or_pos N with rfl | h
    · obtain ⟨o, rfl | rfl⟩ := hres <;> cases hN
    · exact h
  rcases sim_run V hall _ (Or.inl hres) N N0 c S0 S1 g0 g1 b0 b1 hok hex r (fun _ _ => rfl) hN with
    ⟨h', h⟩ | ⟨c', hc, S0', S1', g0', g1', b0', b1', k, h1, h2, h0, h3, h4, h5⟩
  · exact Or.inl ⟨h'.2, h⟩
  · right
    refine ⟨c', hc, ?_, S0', S1', g0', g1', b0', b1', ⟨k, h1⟩, h0, h3, h4, h5⟩
    rcases h2 with h2 | rfl
    · exact h2
    · obtain ⟨o, rfl | rfl⟩ := hres <;> cases h1

/-- The old code reaches a position where all the cuts are: the new code goes to the matching state. -/
theorem sim_to1 {G : Gl} {F : Nat → Nat} {E0 E : Env3} (V : Env2 G F E0 E) {T0 T1 : List Nat} {fuel : Nat}
    (hall : G.Cs.all (segOK G fuel) = true) {c : Cut} {S0 S1 Sb : St} (hok : segOK G fuel c = true) (hex : c.ex = false)
    {b0 b1 : List Nat} (r : RelC G.D G.W G.nf F T0 T1 c S0 b0 S1 b1) (hb : stopT G.stops Sb.pc ≠ none) (hne : S0.pc ≠ Sb.pc)
    {g0 g : Nat} {bb : List Nat} (hrun : Reach4 E0 ((.run S0, g0), b0) ((.run Sb, g), bb))
    (hx : ∀ c' ∈ G.Cs, c'.ex = true → ∀ S0' b0' S1' b1', RelC G.D G.W G.nf F T0 T1 c' S0' b0' S1' b1' → NoBack E0 Sb.pc S0') (g1 : Nat) :
    ∃ c' ∈ G.Cs, ∃ S1' m' bb', Reach4 E ((.run S1, g1), b1) ((.run S1', m'), bb') ∧
      RelC G.D G.W G.nf F T0 T1 c' Sb bb S1' bb' ∧ ∀ a, inP G.prot a → Sb.mem a = S0.mem a := by
  obtain ⟨N, hN⟩ := hrun
  have N0 : 0 < N := by
    rcases Nat.eq_zero_or_pos N with rfl | h
    · cases hN; exact absurd rfl hne
    · exact h
  rcases sim_run V hall _ (Or.inr ⟨Sb, rfl, hb⟩) N N0 c S0 S1 g0 g1 b0 b1 hok hex r (fun _ _ => rfl) hN with
    ⟨⟨⟨o, h | h⟩, -⟩, -⟩ | ⟨c', hc, S0', S1', g0', g1', b0', b1', k, h1, h2, -, h3, h4, h5⟩
  · cases h
  · cases h
  · rcases Nat.eq_zero_or_pos k with rfl | hk
    · cases h1
      exact ⟨c', hc, S1', g1', b1', h3, h4, h5⟩
    · exact absurd rfl (hx c' hc (h2.resolve_right (by omega)) S0' _ S1' _ h4 k hk _ _ _ _ _ h1)

end MLDSA.KS.H4.Sim
