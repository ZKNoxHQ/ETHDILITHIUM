/- SPDX-License-Identifier: MIT
   The tail of DFS44G3H, from 19140 to 23199, simulates the tail of DFS44G3, from 19049 to 23108. The guard on z is at 21062
   and 21153. The two tails have the same instructions here; the certificates (H4/V44G3A0.lean to B4) cut them where the
   subroutines return. -/
import H4.SimU
import H4.Rt44G3
import H4.V44G3A0
import H4.V44G3A1
import H4.V44G3A2
import H4.V44G3A3
import H4.V44G3A4
import H4.V44G3B0
import H4.V44G3B1
import H4.V44G3B2
import H4.V44G3B3
import H4.V44G3B4
import H4.V44G3NbF
set_option autoImplicit false

namespace MLDSA.KS.H4.V44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim

set_option maxRecDepth 100000

/-- The frame E with the code of DFS44G3. -/
abbrev Eo (F : Nat → Nat) (E : Env3) : Env3 := withCode E (mkCode I0 F) E.toEnv.call

theorem eo_ok (F : Nat → Nat) (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) : I0.Ok F (Eo F E) :=
  mkCode_ok I0 F (by decide +kernel) (fun e he => by
    have : ∀ e ∈ I0.im, e.2 < 5 := by decide
    exact hF _ (this e he)) _ rfl fun _ _ => rfl

theorem envT {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (G : Gl) (h0 : G.I0 = I0) (h2 : G.I1 = I1)
    (hn : 5 ≤ G.nf) : Env2 G F (Eo F E) E :=
  { same := same_withCode E _ _
    i0 := h0 ▸ eo_ok F hF E
    i1 := h2 ▸ h1
    n0 := by rw [h0]; exact hn
    n1 := by rw [h2]; exact hn
    call := fun _ _ _ => rfl }

theorem envF {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) : Env2 NbF.G F (Eo F E) (Eo F E) :=
  { same := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
    i0 := eo_ok F hF E
    i1 := eo_ok F hF E
    n0 := by decide
    n1 := by decide
    call := fun _ _ _ => rfl }

/-- One piece of the tail: the only exit of the certificate is the start of the next piece. -/
theorem hop {G : Gl} {F : Nat → Nat} {E0 E : Env3} (V : Env2 G F E0 E) {T0 T1 : List Nat} {fuel : Nat}
    (hall : G.Cs.all (Sim.segOK G fuel) = true) {c e d : Cut} (hok : Sim.segOK G fuel c = true) (hex : c.ex = false)
    (he : G.Cs.filter Cut.ex = [e]) (hd : d.p0 = e.p0 ∧ d.p1 = e.p1 ∧ d.s0 = e.s0 ∧ d.s1 = e.s1 ∧ d.x = e.x ∧ d.ce = [] ∧ (d.rq = true → e.rq = true))
    {X : Nat} (hX : stopT G.stops X ≠ none) (hn : (G.Cs.all fun c => c.ex || !Nat.beq c.p0 X) = true)
    {S0 S1 Z : St} {g0 g1 gz : Nat} {b0 b1 bz : List Nat} (r : RelC G.D G.W G.nf F T0 T1 c S0 b0 S1 b1) (hz : Z.pc = X) {N : Nat} (N0 : 0 < N)
    (h : runN4 E0 N ((.run S0, g0), b0) = ((.run Z, gz), bz)) :
    ∃ S0' S1' g0' g1' b0' b1' k, runN4 E0 k ((.run S0', g0'), b0') = ((.run Z, gz), bz) ∧
      Reach4 E ((.run S1, g1), b1) ((.run S1', g1'), b1') ∧ RelC G.D G.W G.nf F T0 T1 d S0' b0' S1' b1' := by
  subst hz
  rcases sim_run V hall _ (Or.inr ⟨Z, rfl, hX⟩) N N0 c S0 S1 g0 g1 b0 b1 hok hex r (fun _ _ => rfl) h with
    ⟨⟨⟨o, h | h⟩, -⟩, -⟩ | ⟨c', hc, S0', S1', g0', g1', b0', b1', k, h1, h2, -, h3, h4, -⟩
  · cases h
  · cases h
  · have hx : c'.ex = true := by
      rcases h2 with h2 | rfl
      · exact h2
      · have := List.all_eq_true.mp hn c' hc
        cases h1
        obtain ⟨-, -, p0, -⟩ := h4
        rw [← p0] at this
        simpa using this
    have : c' ∈ [e] := he ▸ List.mem_filter.mpr ⟨hc, hx⟩
    obtain rfl := List.mem_singleton.mp this
    refine ⟨S0', S1', g0', g1', b0', b1', k, h1, h3, ?_⟩
    obtain ⟨ρ, a0, a1, a2, a3, a4, a5, a6, -⟩ := h4
    obtain ⟨d0, d1, d2, d3, d4, d5, d6⟩ := hd
    exact ⟨ρ, a0, a1.trans d0.symm, a2.trans d1.symm, d2 ▸ a3, d3 ▸ a4, fun h => a5 (d6 h), d4 ▸ a6, by rw [d5]; nofun⟩

theorem pos_of {E : Env3} {k : Nat} {S Z : St} {g g' : Nat} {b b' : List Nat} (h : runN4 E k ((.run S, g), b) = ((.run Z, g'), b'))
    (hne : S.pc ≠ Z.pc) : 0 < k := by
  rcases Nat.eq_zero_or_pos k with rfl | h'
  · cases h; exact absurd rfl hne
  · exact h'

/-- The form of the 28 words on the stack at the guard. -/
def Sh (F : Nat → Nat) (l : List Nat) : Prop := ∃ ρ : Nat → Nat, (∀ i, i < 6 → ρ i = F i) ∧ l = vals ρ B0.st.s0

/-- The cut at the last hash. -/
def cF : Cut := B4.ex.headD B4.st

section
variable {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E)
include hF

/-- From the last hash the old code does not come back to it nor to the guard. -/
theorem nbF (l R : List Nat) (hl : l.length = 28) (m : Nat → Nat) (r : Nat) (X : Nat) (hX : X = 21062 ∨ X = 23108) :
    NoBack (Eo F E) X ⟨23108, l ++ R, m, r⟩ := by
  have hr : ∀ b, RelC NbF.G.D NbF.G.W NbF.G.nf F R R NbF.st ⟨23108, l ++ R, m, r⟩ b ⟨23108, l ++ R, m, r⟩ b := by
    intro b
    have e : l = (List.range 28).map fun i => l.getD i 0 := by
      apply List.ext_getElem?
      intro i
      by_cases h : i < 28
      · rw [List.getElem?_map, List.getElem?_range h, Option.map_some, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]; rfl
      · rw [List.getElem?_eq_none (by omega), List.getElem?_eq_none (by simp; omega)]
    refine ⟨fun i => if i < 6 then F i else l.getD (i - 6) 0, fun i hi => if_pos hi, rfl, rfl, ?_, ?_, fun _ => ⟨rfl, rfl⟩, rfl, nofun⟩
    · exact congrArg (· ++ R) e
    · exact congrArg (· ++ R) e
  rcases hX with rfl | rfl
  · exact noBack (envF hF E) NbF.ok NbF.okst rfl hr (by decide) (by decide +kernel)
  · exact noBack (envF hF E) NbF.ok NbF.okst rfl hr (by decide) (by decide +kernel)

include h1

/-- From the guard to the last hash, up to a state at X. -/
theorem hopB {T0 T1 : List Nat} {X : Nat} (hX : X = 21062 ∨ X = 23108) {S0 S1 Z : St} {g0 g1 gz : Nat} {b0 b1 bz : List Nat}
    (r : RelC 0 0 6 F T0 T1 B0.st S0 b0 S1 b1) (hz : Z.pc = X) {N : Nat} (N0 : 0 < N)
    (h : runN4 (Eo F E) N ((.run S0, g0), b0) = ((.run Z, gz), bz)) :
    ∃ S0' S1' g0' g1' b0' b1' k, runN4 (Eo F E) k ((.run S0', g0'), b0') = ((.run Z, gz), bz) ∧
      Reach4 E ((.run S1, g1), b1) ((.run S1', g1'), b1') ∧ RelC 0 0 6 F T0 T1 cF S0' b0' S1' b1' := by
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, w1, r⟩ := hop (envT hF h1 B0.G rfl rfl (by decide)) B0.ok B0.okst rfl B0.ex_ok (d := B1.st)
    ⟨rfl, rfl, rfl, rfl, rfl, rfl, fun _ => rfl⟩ (X := X) (by rcases hX with rfl | rfl <;> decide) (by rcases hX with rfl | rfl <;> decide +kernel) (g1 := g1) r hz N0 h
  have p : Sa.pc = 22660 := by obtain ⟨-, -, p, -⟩ := r; exact p
  replace N0 := pos_of h (by omega)
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, w, r⟩ := hop (envT hF h1 B1.G rfl rfl (by decide)) B1.ok B1.okst rfl B1.ex_ok (d := B2.st)
    ⟨rfl, rfl, rfl, rfl, rfl, rfl, fun _ => rfl⟩ (X := X) (by rcases hX with rfl | rfl <;> decide) (by rcases hX with rfl | rfl <;> decide +kernel) (g1 := gb) r hz N0 h
  replace w1 := reach4_trans w1 w
  have p : Sa.pc = 23021 := by obtain ⟨-, -, p, -⟩ := r; exact p
  replace N0 := pos_of h (by omega)
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, w, r⟩ := hop (envT hF h1 B2.G rfl rfl (by decide)) B2.ok B2.okst rfl B2.ex_ok (d := B3.st)
    ⟨rfl, rfl, rfl, rfl, rfl, rfl, fun _ => rfl⟩ (X := X) (by rcases hX with rfl | rfl <;> decide) (by rcases hX with rfl | rfl <;> decide +kernel) (g1 := gb) r hz N0 h
  replace w1 := reach4_trans w1 w
  have p : Sa.pc = 23050 := by obtain ⟨-, -, p, -⟩ := r; exact p
  replace N0 := pos_of h (by omega)
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, w, r⟩ := hop (envT hF h1 B3.G rfl rfl (by decide)) B3.ok B3.okst rfl B3.ex_ok (d := B4.st)
    ⟨rfl, rfl, rfl, rfl, rfl, rfl, fun _ => rfl⟩ (X := X) (by rcases hX with rfl | rfl <;> decide) (by rcases hX with rfl | rfl <;> decide +kernel) (g1 := gb) r hz N0 h
  replace w1 := reach4_trans w1 w
  have p : Sa.pc = 23079 := by obtain ⟨-, -, p, -⟩ := r; exact p
  replace N0 := pos_of h (by omega)
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, w, r⟩ := hop (envT hF h1 B4.G rfl rfl (by decide)) B4.ok B4.okst rfl B4.ex_ok (d := cF)
    ⟨rfl, rfl, rfl, rfl, rfl, rfl, fun _ => rfl⟩ (X := X) (by rcases hX with rfl | rfl <;> decide) (by rcases hX with rfl | rfl <;> decide +kernel) (g1 := gb) r hz N0 h
  exact ⟨Sa, Sb, ga, gb, ba, bb, k, h, reach4_trans w1 w, r⟩

/-- From the guard the old code does not come back to it. -/
theorem nbG {T0 T1 : List Nat} {S0 S1 : St} (hr : ∀ b, ∃ b1, RelC 0 0 6 F T0 T1 B0.st S0 b S1 b1) : NoBack (Eo F E) 21062 S0 := by
  intro N N0 g b S' g' b' h e
  obtain ⟨b1, r⟩ := hr b
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, -, r⟩ := hopB hF h1 (Or.inl rfl) (g1 := 0) r e N0 h
  obtain ⟨ρ, -, p, -, s, -⟩ := r
  obtain ⟨pp, ss, mm, rr⟩ := Sa
  have p : pp = 23108 := p
  subst p
  have s : ss = _ := s
  rw [s] at h
  refine nbF hF _ T0 ?_ mm rr 21062 (Or.inl rfl) k (pos_of h ?_) _ _ _ _ _ h e
  · unfold vals; rw [List.length_map]; rfl
  · rw [e]; show 23108 ≠ 21062; decide

/-- **The tail up to the guard**: DFS44G3H reaches 21153 with the stack and the memory of DFS44G3 at 21062. -/
theorem simA {R0 R1 l : List Nat} {M M4 : Nat → Nat} {r : Nat} {b : List Nat}
    (h : Run (Eo F E) ⟨19049, R0, M, r⟩ b ⟨21062, l ++ R0, M4, r⟩ b) :
    Sh F l ∧ ∀ g1, ∃ g, Reach4 E ((.run ⟨19140, R1, M, r⟩, g1), b) ((.run ⟨21153, l ++ R1, M4, r⟩, g), b) := by
  suffices H : ∀ g1, Sh F l ∧ ∃ g, Reach4 E ((.run ⟨19140, R1, M, r⟩, g1), b) ((.run ⟨21153, l ++ R1, M4, r⟩, g), b) from
    ⟨(H 0).1, fun g => (H g).2⟩
  intro g1
  obtain ⟨gz, N, h⟩ := h 0
  have N0 := pos_of h (by show 19049 ≠ 21062; decide)
  have r0 : RelC 0 0 6 F R0 R1 A0.st ⟨19049, R0, M, r⟩ b ⟨19140, R1, M, r⟩ b :=
    ⟨F, fun _ _ => rfl, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, rfl, nofun⟩
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, w1, r0⟩ := hop (envT hF h1 A0.G rfl rfl (by decide)) A0.ok A0.okst rfl A0.ex_ok (d := A1.st)
    ⟨rfl, rfl, rfl, rfl, rfl, rfl, fun _ => rfl⟩ (X := 21062) (by decide) (by decide +kernel) (g1 := g1) r0 rfl N0 h
  have p : Sa.pc = 19727 := by obtain ⟨-, -, p, -⟩ := r0; exact p
  replace N0 := pos_of h (by rw [p]; show 19727 ≠ 21062; decide)
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, w, r0⟩ := hop (envT hF h1 A1.G rfl rfl (by decide)) A1.ok A1.okst rfl A1.ex_ok (d := A2.st)
    ⟨rfl, rfl, rfl, rfl, rfl, rfl, fun _ => rfl⟩ (X := 21062) (by decide) (by decide +kernel) (g1 := gb) r0 rfl N0 h
  replace w1 := reach4_trans w1 w
  have p : Sa.pc = 20065 := by obtain ⟨-, -, p, -⟩ := r0; exact p
  replace N0 := pos_of h (by rw [p]; show 20065 ≠ 21062; decide)
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, w, r0⟩ := hop (envT hF h1 A2.G rfl rfl (by decide)) A2.ok A2.okst rfl A2.ex_ok (d := A3.st)
    ⟨rfl, rfl, rfl, rfl, rfl, rfl, fun _ => rfl⟩ (X := 21062) (by decide) (by decide +kernel) (g1 := gb) r0 rfl N0 h
  replace w1 := reach4_trans w1 w
  have p : Sa.pc = 20403 := by obtain ⟨-, -, p, -⟩ := r0; exact p
  replace N0 := pos_of h (by rw [p]; show 20403 ≠ 21062; decide)
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, w, r0⟩ := hop (envT hF h1 A3.G rfl rfl (by decide)) A3.ok A3.okst rfl A3.ex_ok (d := A4.st)
    ⟨rfl, rfl, rfl, rfl, rfl, rfl, fun _ => rfl⟩ (X := 21062) (by decide) (by decide +kernel) (g1 := gb) r0 rfl N0 h
  replace w1 := reach4_trans w1 w
  have p : Sa.pc = 20741 := by obtain ⟨-, -, p, -⟩ := r0; exact p
  replace N0 := pos_of h (by rw [p]; show 20741 ≠ 21062; decide)
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, w, r0⟩ := hop (envT hF h1 A4.G rfl rfl (by decide)) A4.ok A4.okst rfl A4.ex_ok (d := B0.st)
    ⟨rfl, rfl, rfl, rfl, rfl, rfl, fun _ => rfl⟩ (X := 21062) (by decide) (by decide +kernel) (g1 := gb) r0 rfl N0 h
  replace w1 := reach4_trans w1 w
  have r0' : RelC 0 0 6 F R0 R1 B0.st Sa ba Sb bb := r0
  obtain ⟨ρ, p0, p1, p2, p3, p4, p5, p6, p7⟩ := r0
  have k0 : k = 0 := by
    rcases Nat.eq_zero_or_pos k with h0 | h0
    · exact h0
    · refine absurd rfl (nbG hF h1 (T0 := R0) (T1 := R1) (S0 := Sa) (S1 := ⟨Sb.pc, Sb.stack, Sb.mem, Sa.rds⟩) ?_ k h0 _ _ _ _ _ h)
      exact fun b => ⟨b, ρ, p0, p1, p2, p3, p4, fun _ => ⟨rfl, rfl⟩, p6, p7⟩
  subst k0
  cases h
  obtain ⟨pp, ss, mm, rr⟩ := Sb
  have p2 : pp = 21153 := p2
  have q4 : ss = vals ρ B0.st.s0 ++ R1 := p4
  have p3 : l ++ R0 = vals ρ B0.st.s0 ++ R0 := p3
  have p6 : mm = M4 := p6
  obtain ⟨p8, p9⟩ := p5 rfl
  have p8 : rr = r := p8
  subst p2 p6 p8 p9
  have q3 : l = vals ρ B0.st.s0 := List.append_cancel_right (show l ++ R0 = vals ρ B0.st.s0 ++ R0 from p3)
  rw [q4, ← q3] at w1
  exact ⟨⟨ρ, p0, q3⟩, gb, w1⟩

/-- **The tail from the guard to the last hash.** -/
theorem simB {R0 R1 l l' : List Nat} {M4 MF : Nat → Nat} {r r' : Nat} {b b' : List Nat} (hl : l'.length = 28) (hs : Sh F l)
    (h : Run (Eo F E) ⟨21062, l ++ R0, M4, r⟩ b ⟨23108, l' ++ R0, MF, r'⟩ b') (g1 : Nat) :
    ∃ g r2 b2, Reach4 E ((.run ⟨21153, l ++ R1, M4, r⟩, g1), b) ((.run ⟨23199, l' ++ R1, MF, r2⟩, g), b2) := by
  obtain ⟨ρ, p0, rfl⟩ := hs
  obtain ⟨gz, N, h⟩ := h 0
  have N0 := pos_of h (by show 21062 ≠ 23108; decide)
  have r0 : RelC 0 0 6 F R0 R1 B0.st ⟨21062, vals ρ B0.st.s0 ++ R0, M4, r⟩ b ⟨21153, vals ρ B0.st.s0 ++ R1, M4, r⟩ b :=
    ⟨ρ, p0, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, rfl, nofun⟩
  obtain ⟨Sa, Sb, ga, gb, ba, bb, k, h, w1, r0⟩ := hopB hF h1 (Or.inr rfl) (g1 := g1) r0 rfl N0 h
  obtain ⟨σ, -, p1, p2, p3, p4, -, p6, -⟩ := r0
  obtain ⟨pp, ss, mm, rr⟩ := Sa
  have p1 : pp = 23108 := p1
  have p3 : ss = vals σ cF.s0 ++ R0 := p3
  subst p1 p3
  have k0 : k = 0 := by
    rcases Nat.eq_zero_or_pos k with h0 | h0
    · exact h0
    · exact absurd rfl (nbF hF _ R0 (by unfold vals; rw [List.length_map]; rfl) mm rr 23108 (Or.inr rfl) k h0 _ _ _ _ _ h)
  subst k0
  obtain ⟨pp, ss, mm', rr'⟩ := Sb
  have p2 : pp = 23199 := p2
  have p4 : ss = vals σ cF.s0 ++ R1 := p4
  have p6 : mm' = mm := p6
  subst p2 p4 p6
  have p4 : vals σ cF.s1 = vals σ cF.s0 := rfl
  rw [p4] at w1
  injection h with h _
  injection h with h _
  injection h with h
  injection h with _ h2 h3 _
  subst h3
  have h2 := List.append_cancel_right h2
  rw [h2] at w1
  exact ⟨gb, rr', bb, w1⟩

end

end MLDSA.KS.H4.V44G3
