/- SPDX-License-Identifier: MIT
   The check of `H4/Sim.lean` is sound: one segment (`run_sound`, `seg_sound`). -/
import H4.SimP
set_option autoImplicit false

namespace MLDSA.KS.H4.Sim
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

attribute [local irreducible] wordAt

/-- A position where the old code may stop: only a cut is there. -/
def stopOK (G : Gl) (y : (Res × Nat) × List Nat) : Prop := ∀ s, y.1.1 = .run s → stopT G.stops s.pc = none

def Halted (r : Res) : Prop := ∃ o, r = .ret o ∨ r = .rev o

/-- With `noRet`, the certificate has no RETURN. -/
def Nr (G : Gl) (r : Res) : Prop := G.noRet = true → ∀ o, r ≠ .ret o

/-- The end z of a segment of the old code, against the state y1 where the new code starts. -/
def Fin (G : Gl) (F : Nat → Nat) (E : Env3) (T0 T1 : List Nat) (μ : Nat → Nat) (z y1 : (Res × Nat) × List Nat) : Prop :=
  z.1.1 = .fail ∨ ((Halted z.1.1 ∧ Nr G z.1.1) ∧ ∃ g b, Reach4 E y1 ((z.1.1, g), b)) ∨
    ∃ c ∈ G.Cs, ∃ S0 S1 g0 g1 b0 b1, z = ((.run S0, g0), b0) ∧ Reach4 E y1 ((.run S1, g1), b1) ∧
      RelC G.D G.W G.nf F T0 T1 c S0 b0 S1 b1 ∧ ∀ a, inP G.prot a → S0.mem a = μ a

def Out (G : Gl) (F : Nat → Nat) (E0 E : Env3) (T0 T1 : List Nat) (μ : Nat → Nat) (f : Bool) (y0 y1 : (Res × Nat) × List Nat) : Prop :=
  ∃ n, (f = true → 0 < n) ∧ (∀ k, k < n → (f = true ∧ k = 0) ∨ stopOK G (runN4 E0 k y0)) ∧
    Fin G F E T0 T1 μ (runN4 E0 n y0) y1

section
variable {G : Gl} {F : Nat → Nat} {E0 E : Env3} {T0 T1 : List Nat} {μ : Nat → Nat} {f : Bool} {y0 y0' y1 y1' : (Res × Nat) × List Nat}

theorem out0 (e : step4 E0 y0 = y0') (hs : f = true ∨ stopOK G y0) (h : Out G F E0 E T0 T1 μ false y0' y1) :
    Out G F E0 E T0 T1 μ f y0 y1 := by
  obtain ⟨n, -, h2, h3⟩ := h
  subst e
  refine ⟨n + 1, fun _ => Nat.succ_pos _, ?_, h3⟩
  intro k hk
  cases k with
  | zero =>
    rcases hs with rfl | hs
    · exact Or.inl ⟨rfl, rfl⟩
    · exact Or.inr hs
  | succ k =>
    right
    rcases h2 k (by omega) with ⟨h, -⟩ | h
    · cases h
    · exact h

theorem fin1 {z : (Res × Nat) × List Nat} (e : step4 E y1 = y1') (h : Fin G F E T0 T1 μ z y1') : Fin G F E T0 T1 μ z y1 := by
  have r : ∀ {y}, Reach4 E y1' y → Reach4 E y1 y := fun h => reach4_trans (reach4_step e) h
  rcases h with h | ⟨h, g, b, h'⟩ | ⟨c, hc, S0, S1, g0, g1, b0, b1, h1, h2, h3⟩
  · exact Or.inl h
  · exact Or.inr (Or.inl ⟨h, g, b, r h'⟩)
  · exact Or.inr (Or.inr ⟨c, hc, S0, S1, g0, g1, b0, b1, h1, r h2, h3⟩)

theorem out1 (e : step4 E y1 = y1') (h : Out G F E0 E T0 T1 μ f y0 y1') : Out G F E0 E T0 T1 μ f y0 y1 := by
  obtain ⟨n, h1, h2, h3⟩ := h
  exact ⟨n, h1, h2, fin1 e h3⟩

theorem out_fail (e : (step4 E0 y0).1.1 = .fail) (hs : f = true ∨ stopOK G y0) : Out G F E0 E T0 T1 μ f y0 y1 :=
  out0 rfl hs ⟨0, nofun, fun k hk => absurd hk (by omega), Or.inl e⟩

theorem out_end {r : Res} {g0 g1 : Nat} {b0 b1 : List Nat} (hr : Halted r ∧ Nr G r) (e0 : step4 E0 y0 = ((r, g0), b0))
    (e1 : step4 E y1 = ((r, g1), b1)) (hs : f = true ∨ stopOK G y0) : Out G F E0 E T0 T1 μ f y0 y1 :=
  out0 e0 hs ⟨0, nofun, fun k hk => absurd hk (by omega), Or.inr (Or.inl ⟨hr, g1, b1, reach4_step e1⟩)⟩

end

abbrev X (p : Nat) (ρ : Nat → Nat) (s : List Sl) (T : List Nat) (m : Nat → Nat) (rds g : Nat) (buf : List Nat) :
    (Res × Nat) × List Nat := ((.run ⟨p, vals ρ s ++ T, m, rds⟩, g), buf)

/-- What the two frames have in common. -/
structure Env2 (G : Gl) (F : Nat → Nat) (E0 E : Env3) : Prop where
  same : Same E0 E
  i0 : G.I0.Ok F E0
  i1 : G.I1.Ok F E
  n0 : G.I0.nf ≤ G.nf
  n1 : G.I1.nf ≤ G.nf
  call : ∀ a I, (∀ l, G.L = some l → I.length ≠ l) → E0.toEnv.call a I = E.toEnv.call a I

/-- What is known of the rest K of the check: after an effect, both sides go on. -/
def Rest (G : Gl) (F : Nat → Nat) (E0 E : Env3) (T0 T1 : List Nat) (μ : Nat → Nat) (K : Cf → Bool) : Prop :=
  ∀ p0 s0 p1 s1 nv q qa x ce rq ρ m0 m1 r0 r1 g0 g1 b0 b1, K ⟨p0, s0, p1, s1, nv, q, qa, x, ce, rq⟩ = true →
    Inv G F E0 ρ m0 m1 r0 nv s0 s1 q qa x ce → (rq = true → r1 = r0 ∧ b1 = b0) → (∀ a, inP G.prot a → m0 a = μ a) →
    Out G F E0 E T0 T1 μ false (X p0 ρ s0 T0 m0 r0 g0 b0) (X p1 ρ s1 T1 m1 r1 g1 b1)

theorem bd_app {nv : Nat} {l s : List Sl} (h : ∀ a ∈ l ++ s, a.bd nv) : ∀ a ∈ s, a.bd nv :=
  fun a ha => h a (List.mem_append_right _ ha)

theorem len6 (l : List Sl) (h : l.length = 6) : ∃ a b c d e f, l = [a, b, c, d, e, f] := by
  match l, h with
  | [a, b, c, d, e, f], _ => exact ⟨a, b, c, d, e, f, rfl⟩

theorem take_len (l : List Nat) (n : Nat) : (l.take n).length ≤ n := by rw [List.length_take]; omega

theorem sync_sound {G : Gl} {F : Nat → Nat} {E0 E : Env3} (V : Env2 G F E0 E) {T0 T1 : List Nat} {μ : Nat → Nat} {K : Cf → Bool}
    (hK : Rest G F E0 E T0 T1 μ K) {f : Bool} {o p0 p1 nv : Nat} {s0 s1 : List Sl} {q qa : List Q} {x : Xs}
    {ce : List (Nat × Nat)} {rq : Bool} (h : sync G K o p0 s0 p1 s1 nv x ce rq = true) (h0 : E0.toEnv.code p0 = o)
    (h1 : E.toEnv.code p1 = o) (hs : f = true ∨ stopT G.stops p0 = none) {ρ : Nat → Nat} {m0 m1 : Nat → Nat} {r0 r1 : Nat}
    (I : Inv G F E0 ρ m0 m1 r0 nv s0 s1 q qa x ce) {b0 b1 : List Nat} (hq : rq = true → r1 = r0 ∧ b1 = b0)
    (hμ : ∀ a, inP G.prot a → m0 a = μ a) (g0 g1 : Nat) :
    Out G F E0 E T0 T1 μ f (X p0 ρ s0 T0 m0 r0 g0 b0) (X p1 ρ s1 T1 m1 r1 g1 b1) := by
  have hs' : ∀ (s : List Nat) (m : Nat → Nat) (g : Nat), f = true ∨ stopOK G ((.run ⟨p0, s, m, r0⟩, g), b0) := by
    intro s m g
    refine hs.imp id fun h S e => ?_
    cases e
    exact h
  unfold sync at h
  simp only [fN_eq, fC_eq] at h
  rcases beq_cases o 0x57 with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
  · rw [Bool.cond_true] at h
    split at h
    · rename_i d0 k0 s0' d1 k1 s1'
      simp only [Bool.and_eq_true] at h
      obtain ⟨⟨⟨⟨hk, j1⟩, j0⟩, c1⟩, c2⟩ := h
      obtain rfl := Sl.eq_sound hk
      obtain ⟨g0', e0⟩ := step_jumpi E0 p0 h0 d0 (k0.val ρ) (V.i0.jd d0 j0) (vals ρ s0' ++ T0) m0 r0 g0 b0
      obtain ⟨g1', e1⟩ := step_jumpi E p1 h1 d1 (k0.val ρ) (V.i1.jd d1 j1) (vals ρ s1' ++ T1) m1 r1 g1 b1
      refine out0 e0 (hs' _ _ _) (out1 e1 ⟨0, nofun, fun k hk => absurd hk (by omega), Or.inr (Or.inr ?_)⟩)
      by_cases hz : k0.val ρ = 0
      · rw [if_pos hz, if_pos hz]
        obtain ⟨c, hc, r⟩ := cutM_sound c1 I.fx.2 I.mr I.hc T0 T1 hq
        exact ⟨c, hc, _, _, _, _, _, _, rfl, reach4_refl _ _, r, hμ⟩
      · rw [if_neg hz, if_neg hz]
        obtain ⟨c, hc, r⟩ := cutM_sound c2 I.fx.2 I.mr I.hc T0 T1 hq
        exact ⟨c, hc, _, _, _, _, _, _, rfl, reach4_refl _ _, r, hμ⟩
    · cases h
  rw [Bool.cond_false] at h
  rcases beq_cases o 0xfa with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
  · rw [Bool.cond_true] at h
    split at h
    · rename_i gg aa ao an ro rn s0' s1' ht
      obtain ⟨rfl, rfl, -⟩ := tkE_sound ht
      simp only [Bool.and_eq_true] at h
      obtain ⟨⟨hr, hL⟩, h⟩ := h
      split at h
      · rename_i ce' x' hw
        have er := I.mr.readMem hr
        obtain ⟨g0', e0⟩ := step_call E0 p0 h0 (gg.val ρ) (aa.val ρ) (ao.val ρ) (an.val ρ) (ro.val ρ) (rn.val ρ)
          (vals ρ s0' ++ T0) m0 r0 g0 b0
        obtain ⟨g1', e1⟩ := step_call E p1 h1 (gg.val ρ) (aa.val ρ) (ao.val ρ) (an.val ρ) (ro.val ρ) (rn.val ρ)
          (vals ρ s1' ++ T1) m1 r1 g1 b1
        have ec : E0.toEnv.call (aa.val ρ) (readMem m0 (ao.val ρ) (an.val ρ)) =
            E.toEnv.call (aa.val ρ) (readMem m0 (ao.val ρ) (an.val ρ)) := by
          apply V.call
          intro l hl
          rw [hl] at hL
          cases an with
          | v _ => cases hL
          | c n =>
            show (readMem m0 (ao.val ρ) n).length ≠ l
            have : n ≠ l := by
              intro e
              subst e
              simp [okL, Nat.beq_refl] at hL
            simpa [readMem] using this
        rw [er] at e1
        rw [ec] at e0
        cases hc : E.toEnv.call (aa.val ρ) (readMem m0 (ao.val ρ) (an.val ρ)) with
        | none =>
          rw [hc] at e0 e1
          refine out0 e0 (hs' _ _ _) (out1 e1 ?_)
          have J := (I.fresh 0)
          obtain ⟨w1, w2, w3, w4⟩ := wrOK_sound hw J.mr J.hc [] (Nat.zero_le _)
          have ez : ∀ m : Nat → Nat, writeMem m (ro.val (upd ρ nv 0)) [] = m :=
            fun m => funext fun a => writeMem_out _ _ _ _ (by simp; omega)
          rw [ez, ez] at w1
          rw [ez] at w2
          have d0 := bd_app I.b0
          have d1 := bd_app I.b1
          have := hK _ _ _ _ _ _ _ _ _ _ (upd ρ nv 0) m0 m1 0 0 g0' g1' [] [] h
            { fx := J.fx
              b0 := bd_cons (Nat.lt_succ_self nv) fun a ha => bd_succ (d0 a ha)
              b1 := bd_cons (Nat.lt_succ_self nv) fun a ha => bd_succ (d1 a ha)
              bx := w4 _ J.bx
              bq := nofun
              vq := nofun
              pq := nofun
              hq := nofun
              mr := w1
              hc := w2 } (fun _ => ⟨rfl, rfl⟩) hμ
          simp only [X, vals, List.map_cons, Sl.val, upd_self, List.cons_append] at this
          rw [show List.map (Sl.val (upd ρ nv 0)) s0' = List.map (Sl.val ρ) s0' from vals_upd d0,
            show List.map (Sl.val (upd ρ nv 0)) s1' = List.map (Sl.val ρ) s1' from vals_upd d1] at this
          exact this
        | some out =>
          rw [hc] at e0 e1
          refine out0 e0 (hs' _ _ _) (out1 e1 ?_)
          have J := (I.fresh 1)
          have d0 := bd_app I.b0
          have d1 := bd_app I.b1
          have bro : ro.bd nv := I.b0 ro (by simp)
          have brn : rn.bd nv := I.b0 rn (by simp)
          obtain ⟨w1, w2, w3, w4⟩ := wrOK_sound hw J.mr J.hc (out.take (rn.val ρ))
            (by rw [val_upd brn]; exact take_len _ _)
          rw [val_upd bro] at w1 w2 w3
          have := hK _ _ _ _ _ _ _ _ _ _ (upd ρ nv 1) _ _ out.length out.length g0' g1' out out h
            { fx := J.fx
              b0 := bd_cons (Nat.lt_succ_self nv) fun a ha => bd_succ (d0 a ha)
              b1 := bd_cons (Nat.lt_succ_self nv) fun a ha => bd_succ (d1 a ha)
              bx := w4 _ J.bx
              bq := nofun
              vq := nofun
              pq := nofun
              hq := nofun
              mr := w1
              hc := w2 } (fun _ => ⟨rfl, rfl⟩) (fun a ha => (w3 a ha).trans (hμ a ha))
          simp only [X, vals, List.map_cons, Sl.val, upd_self, List.cons_append] at this
          rw [show List.map (Sl.val (upd ρ nv 1)) s0' = List.map (Sl.val ρ) s0' from vals_upd d0,
            show List.map (Sl.val (upd ρ nv 1)) s1' = List.map (Sl.val ρ) s1' from vals_upd d1] at this
          exact this
      · cases h
    · cases h
  rw [Bool.cond_false] at h
  cases e : (Nat.beq o 0xf3 || Nat.beq o 0xfd) with
  | true =>
    rw [e, Bool.cond_true] at h
    split at h
    · rename_i a n s0' s1' ht
      obtain ⟨rfl, rfl, -⟩ := tkE_sound ht
      rw [Bool.and_eq_true] at h
      obtain ⟨h, hnr⟩ := h
      have er := I.mr.readMem h
      rw [Bool.or_eq_true] at e
      rcases e with e | e
      · obtain rfl := Nat.eq_of_beq_eq_true e
        obtain ⟨g0', e0⟩ := step_ret E0 p0 h0 (a.val ρ) (n.val ρ) (vals ρ s0' ++ T0) m0 r0 g0 b0
        obtain ⟨g1', e1⟩ := step_ret E p1 h1 (a.val ρ) (n.val ρ) (vals ρ s1' ++ T1) m1 r1 g1 b1
        rw [er] at e1
        exact out_end ⟨⟨_, Or.inl rfl⟩, fun hG => by rw [hG] at hnr; cases hnr⟩ e0 e1 (hs' _ _ _)
      · obtain rfl := Nat.eq_of_beq_eq_true e
        obtain ⟨g0', e0⟩ := step_rev E0 p0 h0 (a.val ρ) (n.val ρ) (vals ρ s0' ++ T0) m0 r0 g0 b0
        obtain ⟨g1', e1⟩ := step_rev E p1 h1 (a.val ρ) (n.val ρ) (vals ρ s1' ++ T1) m1 r1 g1 b1
        rw [er] at e1
        exact out_end ⟨⟨_, Or.inr rfl⟩, fun _ => nofun⟩ e0 e1 (hs' _ _ _)
    · cases h
  | false =>
    rw [e, Bool.cond_false] at h
    cases ew : Nat.blt 0 (wkind o) with
    | false => rw [ew] at h; cases h
    | true =>
      rw [ew, Bool.cond_true] at h
      have hw := wkind_sound ew
      split at h
      · rename_i l s0' s1' ht
        obtain ⟨rfl, rfl, hl⟩ := tkE_sound ht
        rw [Bool.and_eq_true, Bool.and_eq_true] at h
        obtain ⟨⟨hr, hr2⟩, h⟩ := h
        split at h
        · rename_i ce' x' hwr
          have hl' : (vals ρ l).length = wkind o := by rw [List.length_map]; exact hl
          have hw' : (o, (vals ρ l).length) ∈ writes := by rw [hl']; exact hw
          have ev : wv E o (vals ρ l) m1 b1 = wv E0 o (vals ρ l) m0 b0 := by
            have eb : wv E o (vals ρ l) m1 b1 = wv E o (vals ρ l) m1 b0 := by
              rw [Bool.or_eq_true] at hr2
              rcases hr2 with h | h
              · exact wv_buf _ _ _ _ _ _ (fun e => by subst e; cases h) hw'
              · rw [(hq h).2]
            rw [eb, wv_same V.same]
            apply wv_mem
            intro ho d s n hv
            subst ho
            match l, hr with
            | [d', s', n'], hr =>
              injection hv with e1 hv
              injection hv with e2 hv
              injection hv with e3 hv
              rw [← e2, ← e3]
              exact I.mr.readMem hr
          have st0 := step_write E0 p0 o _ h0 hw (vals ρ l) (vals ρ s0' ++ T0) hl' m0 r0 g0 b0
          have st1 := step_write E p1 o _ h1 hw (vals ρ l) (vals ρ s1' ++ T1) hl' m1 r1 g1 b1
          rw [ev] at st1
          have x0 : ∀ g, X p0 ρ (l ++ s0') T0 m0 r0 g b0 =
              ((.run ⟨p0, vals ρ l ++ (vals ρ s0' ++ T0), m0, r0⟩, g), b0) := by
            intro g; simp only [X, vals, List.map_append, List.append_assoc]
          have x1 : ∀ g, X p1 ρ (l ++ s1') T1 m1 r1 g b1 =
              ((.run ⟨p1, vals ρ l ++ (vals ρ s1' ++ T1), m1, r1⟩, g), b1) := by
            intro g; simp only [X, vals, List.map_append, List.append_assoc]
          rw [x0, x1]
          cases hv : wv E0 o (vals ρ l) m0 b0 with
          | none =>
            rw [hv] at st0
            exact out_fail st0 (hs' _ _ _)
          | some w =>
            rw [hv] at st0 st1
            obtain ⟨g0', e0⟩ := st0
            obtain ⟨g1', e1⟩ := st1
            obtain ⟨wa', wn'⟩ := wdl_sound (by rw [hl]; exact hw) ρ
            obtain ⟨w1, w2, w3, w4⟩ := wrOK_sound hwr I.mr I.hc w (by rw [wn', wv_length _ _ _ _ _ _ hv hw']; exact Nat.le_refl _)
            rw [wa'] at w1 w2 w3
            refine out0 e0 (hs' _ _ _) (out1 e1 ?_)
            exact hK _ _ _ _ _ _ _ _ _ _ ρ _ _ r0 r1 g0' g1' b0 b1 h
              { fx := I.fx
                b0 := bd_app I.b0
                b1 := bd_app I.b1
                bx := w4 _ I.bx
                bq := nofun
                vq := nofun
                pq := nofun
                hq := nofun
                mr := w1
                hc := w2 } hq (fun a ha => (w3 a ha).trans (hμ a ha))
        · cases h
      · cases h

end MLDSA.KS.H4.Sim
