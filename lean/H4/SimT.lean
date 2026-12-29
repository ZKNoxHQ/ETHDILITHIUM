/- SPDX-License-Identifier: MIT
   The check of `H4/Sim.lean` is sound: a whole run.

   seg_sound: a segment that satisfies `segOK`.
   sim_run: every segment satisfies `segOK`; a run of the old code from a cut that does not fail is followed
   by a run of the new code, up to an exit or up to the end.
   sim_end, sim_to: the two uses, for a run to the end of the frame and for a run to a position of `stops`. -/
import H4.SimR
set_option autoImplicit false

namespace MLDSA.KS.H4.Sim
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

attribute [local irreducible] wordAt

def Ph.f : Ph → Bool
  | .a f => f
  | .b f _ => f
  | .s _ => false

/-- What the phase knows of the position of the old code. -/
def Ph.Ok (G : Gl) (E0 : Env3) (p0 : Nat) : Ph → Prop
  | .a _ => True
  | .b f o => E0.toEnv.code p0 = o ∧ (f = true ∨ stopT G.stops p0 = none)
  | .s _ => True

theorem bad_sound {o : Nat} (h : bad o = true) : o = 0xfe ∨ o = 0x3b ∨ o = 0x00 := by
  simp only [bad, Bool.or_eq_true] at h
  rcases h with (h | h) | h
  · exact Or.inl (Nat.eq_of_beq_eq_true h)
  · exact Or.inr (Or.inl (Nat.eq_of_beq_eq_true h))
  · exact Or.inr (Or.inr (Nat.eq_of_beq_eq_true h))

theorem mstore_other (m : Nat → Nat) (d v a : Nat) (h : a < d ∨ d + 32 ≤ a) : mstore m d v a = m a := by
  rw [mstore_write]
  exact writeMem_out _ _ _ _ (by simp; omega)

theorem mstore_word (m : Nat → Nat) (d v : Nat) : wordAt (mstore m d v) d = v % 2^256 := by
  have e : wordAt (mstore m d v) d = v % 256 ^ 32 := by
    rw [wordAt_eq]
    have key : ∀ w, w ≤ 32 → wordN w (mstore m d v) d = v / 256 ^ (32 - w) % 256 ^ w := by
      intro w
      induction w with
      | zero => intro _; simp [wordN, Nat.mod_one]
      | succ w ih =>
        intro hw
        rw [wordN_add w 1, ih (by omega)]
        have e1 : wordN 1 (mstore m d v) (d + w) = v / 256 ^ (32 - (w + 1)) % 256 := by
          show 0 * 256 + mstore m d v (d + w + 0) = _
          rw [Nat.zero_mul, Nat.zero_add, Nat.add_zero]
          unfold mstore
          rw [if_pos (by omega), show d + 31 - (d + w) = 32 - (w + 1) by omega]
        rw [e1, show 32 - w = (32 - (w + 1)) + 1 by omega, Nat.pow_succ 256 (32 - (w + 1)), ← Nat.div_div_eq_div_mul]
        generalize v / 256 ^ (32 - (w + 1)) = Y
        rw [Nat.pow_one, Nat.pow_succ, Nat.mul_comm (256 ^ w) 256, Nat.mod_mul]
        omega
    have := key 32 (Nat.le_refl _)
    rw [this]; simp
  rw [e, show (256 : Nat) ^ 32 = 2 ^ 256 by decide]

theorem step_mstore (E : Env3) (pc : Nat) (h : E.toEnv.code pc = 0x52) (a v : Nat) (T : List Nat) (mem : Nat → Nat)
    (rds g : Nat) (buf : List Nat) :
    ∃ g', step4 E ((.run ⟨pc, a :: v :: T, mem, rds⟩, g), buf) = ((.run ⟨pc + 1, T, mstore mem a v, rds⟩, g'), buf) := by
  obtain ⟨g', e⟩ := step_write E pc 0x52 2 h (by decide) [a, v] T rfl mem rds g buf
  refine ⟨g', e.trans ?_⟩
  rw [mstore_write]; rfl

theorem inA_iff {G : Gl} {a : Nat} (h : inA G a = true) : G.D ≤ a ∧ a + 32 ≤ G.D + G.W := by
  simp only [inA, Bool.and_eq_true, Nat.ble_eq] at h
  exact h

/-- The words that are known when the memories start to differ, or already known. -/
theorem cX_sound {D W : Nat} {x : Xs} {ρ : Nat → Nat} {m0 m1 : Nat → Nat} (hm : MR D W x ρ m0 m1)
    {ce : List (Nat × Nat)} (hc : ∀ e ∈ ce, wordAt m0 e.1 = e.2) :
    ∀ e ∈ x.getD (cX ce), wordAt m1 e.1 = e.2.val ρ % 2^256 := by
  cases x with
  | some l => exact hm.2
  | none =>
    intro e he
    obtain ⟨b, hb, rfl⟩ := List.mem_map.mp he
    obtain ⟨h1, h2⟩ := List.mem_filter.mp hb
    rw [show m1 = m0 from hm, hc b h1]
    exact (Nat.mod_eq_of_lt (Nat.le_of_ble_eq_true h2)).symm

theorem cX_bd {nv : Nat} {x : Xs} (hb : Xb nv x) {ce : List (Nat × Nat)} : ∀ e ∈ x.getD (cX ce), Sl.bd nv e.2 := by
  cases x with
  | some l => exact hb l rfl
  | none =>
    intro e he
    obtain ⟨b, -, rfl⟩ := List.mem_map.mp he
    trivial

theorem ce0_sound {m : Nat → Nat} {ce : List (Nat × Nat)} (hc : ∀ e ∈ ce, wordAt m e.1 = e.2) {d : Nat} {w : Sl}
    {ρ : Nat → Nat} : ∀ e ∈ ce0 ce d w, wordAt (mstore m d (w.val ρ)) e.1 = e.2 := by
  have key : ∀ e ∈ ce.filter (fun e => disj d 32 e.1 32), wordAt (mstore m d (w.val ρ)) e.1 = e.2 := by
    intro e he
    obtain ⟨h1, h2⟩ := List.mem_filter.mp he
    rw [mstore_write, word_out _ _ _ 32 _ (by simp) h2]
    exact hc e h1
  unfold ce0
  split
  · rename_i k
    cases hk : Nat.blt k (2^256) with
    | false => exact key
    | true =>
      intro e he
      rcases List.mem_cons.mp he with rfl | he
      · exact (mstore_word _ _ _).trans (Nat.mod_eq_of_lt (Nat.le_of_ble_eq_true hk))
      · exact key e he
  · exact key

theorem run_sound {G : Gl} {F : Nat → Nat} {E0 E : Env3} (V : Env2 G F E0 E) {T0 T1 : List Nat} {μ : Nat → Nat} :
    ∀ k ph p0 s0 p1 s1 nv q qa x ce rq ρ m0 m1 r0 r1 g0 g1 b0 b1, run G k ph ⟨p0, s0, p1, s1, nv, q, qa, x, ce, rq⟩ = true →
      Inv G F E0 ρ m0 m1 r0 nv s0 s1 q qa x ce → (rq = true → r1 = r0 ∧ b1 = b0) → ph.Ok G E0 p0 → (∀ a, inP G.prot a → m0 a = μ a) →
      Out G F E0 E T0 T1 μ ph.f (X p0 ρ s0 T0 m0 r0 g0 b0) (X p1 ρ s1 T1 m1 r1 g1 b1) := by
  intro k
  induction k with
  | zero => intro ph p0 s0 p1 s1 nv q qa x ce rq ρ m0 m1 r0 r1 g0 g1 b0 b1 h; unfold run at h; cases h
  | succ k ih =>
    intro ph p0 s0 p1 s1 nv q qa x ce rq ρ m0 m1 r0 r1 g0 g1 b0 b1 h I hq hph hμ
    have hK : Rest G F E0 E T0 T1 μ (run G k (.a false)) := by
      intro p0 s0 p1 s1 nv q qa x ce rq ρ m0 m1 r0 r1 g0 g1 b0 b1 h I hq hμ
      exact ih (.a false) p0 s0 p1 s1 nv q qa x ce rq ρ m0 m1 r0 r1 g0 g1 b0 b1 h I hq trivial hμ
    -- the moves of the new code
    have new : (∀ f, ph ≠ .a f) →
        newS G (run G k ph) (run G k (.a false)) ph p0 s0 p1 s1 nv q qa x ce rq = true →
        Out G F E0 E T0 T1 μ ph.f (X p0 ρ s0 T0 m0 r0 g0 b0) (X p1 ρ s1 T1 m1 r1 g1 b1) := by
      intro hne h
      unfold newS at h
      cases hc : atT ph p1 with
      | true =>
        rw [hc, Bool.cond_true] at h
        obtain ⟨c, hcs, r⟩ := cutM_sound h I.fx.2 I.mr I.hc T0 T1 hq
        have hf : ph.f = false := by cases ph <;> first | rfl | cases hc
        rw [hf]
        exact ⟨0, nofun, fun k hk => absurd hk (by omega), Or.inr (Or.inr ⟨c, hcs, _, _, _, _, _, _, rfl, reach4_refl _ _, r, hμ⟩)⟩
      | false =>
        rw [hc, Bool.cond_false] at h
        have ms := mv1_sound G.I1 F E V.i1 p1 s1 ρ (fun i hi => I.fx.2 i (Nat.lt_of_lt_of_le hi V.n1)) T1 m1 r1 g1 b1
        have mb := mv1_bd G.I1 p1 nv (Nat.le_trans V.n1 I.fx.1) s1 I.b1
        cases hm : mv1 G.I1 p1 s1 with
        | no => rw [hm] at h; cases h
        | go p s =>
          rw [hm] at h ms mb
          obtain ⟨g', e⟩ := ms
          exact out1 e (ih ph _ _ _ _ _ _ _ _ _ _ ρ m0 m1 r0 r1 g0 g' b0 b1 h (I.st1 s mb) hq hph hμ)
        | pu o a s =>
          rw [hm] at h ms
          obtain ⟨c1, hp, rfl⟩ := ms
          simp only [fN_eq] at h
          cases hpu : pur1 G.D G.W x ce rq o a with
          | none => rw [hpu] at h; cases h
          | some res =>
          rw [hpu] at h
          have hv := pur1_sound V.same I.mr I.hc hp (fun e => (hq e).1) hpu
          obtain ⟨g', e⟩ := step_pure E p1 o _ c1 hp (vals ρ a) (vals ρ s ++ T1) (List.length_map ..) m1 r1 g1 b1
          have x1 : X p1 ρ (a ++ s) T1 m1 r1 g1 b1 =
              ((.run ⟨p1, vals ρ a ++ (vals ρ s ++ T1), m1, r1⟩, g1), b1) := by
            simp only [X, vals, List.map_append, List.append_assoc]
          rw [x1]
          refine out1 e ?_
          have bs := bd_app I.b1
          have ba : ∀ b ∈ a, b.bd nv := fun b hb => I.b1 b (List.mem_append_left _ hb)
          -- a variable of the old code
          have old : ∀ e ∈ qa, e.o = o → e.a = a → ∀ q', (∀ e ∈ q', e ∈ qa) →
              run G k ph ⟨p0, s0, p1 + 1, .v e.id :: s, nv, q', qa, x, ce, rq⟩ = true →
              Out G F E0 E T0 T1 μ ph.f (X p0 ρ s0 T0 m0 r0 g0 b0)
                ((.run ⟨p1 + 1, pv E0 o (vals ρ a) m0 r0 :: (vals ρ s ++ T1), m1, r1⟩, g'), b1) := by
            intro e he e1 e2 q' hq' h
            have := I.vq e he
            rw [e1, e2] at this
            rw [← this]
            exact ih ph _ _ _ (.v e.id :: s) _ q' _ _ _ _ ρ m0 m1 r0 r1 g0 g' b0 b1 h
              { I with b1 := bd_cons (I.bq e he).1 bs, hq := hq' } hq hph hμ
          have new : ∀ q', (∀ e ∈ q', e ∈ qa) → run G k ph ⟨p0, s0, p1 + 1, .v nv :: s, nv + 1, q', qa, x, ce, rq⟩ = true →
              Out G F E0 E T0 T1 μ ph.f (X p0 ρ s0 T0 m0 r0 g0 b0)
                ((.run ⟨p1 + 1, pv E0 o (vals ρ a) m0 r0 :: (vals ρ s ++ T1), m1, r1⟩, g'), b1) := by
            intro q' hq' h
            have J := I.fresh (pv E0 o (vals ρ a) m0 r0)
            have := ih ph _ _ _ (.v nv :: s) _ q' _ _ _ _ _ m0 m1 r0 r1 g0 g' b0 b1 h
              { J with b1 := bd_cons (Nat.lt_succ_self nv) fun b hb => bd_succ (bs b hb), hq := hq' } hq hph hμ
            simp only [X, vals, List.map_cons, Sl.val, upd_self, List.cons_append] at this
            rw [show List.map (Sl.val (upd ρ nv (pv E0 o (List.map (Sl.val ρ) a) m0 r0))) s0 = List.map (Sl.val ρ) s0
                from vals_upd I.b0,
              show List.map (Sl.val (upd ρ nv (pv E0 o (List.map (Sl.val ρ) a) m0 r0))) s = List.map (Sl.val ρ) s
                from vals_upd bs] at this
            exact this
          have find : ∀ q', (∀ e ∈ q', e ∈ qa) → (match fnd qa o a with
              | some i => run G k ph ⟨p0, s0, p1 + 1, .v i :: s, nv, q', qa, x, ce, rq⟩
              | none => run G k ph ⟨p0, s0, p1 + 1, .v nv :: s, nv + 1, q', qa, x, ce, rq⟩) = true →
              Out G F E0 E T0 T1 μ ph.f (X p0 ρ s0 T0 m0 r0 g0 b0)
                ((.run ⟨p1 + 1, pv E0 o (vals ρ a) m0 r0 :: (vals ρ s ++ T1), m1, r1⟩, g'), b1) := by
            intro q' hq' h
            split at h
            · rename_i i hi
              obtain ⟨e, he, e1, e2, rfl⟩ := fnd_sound hi
              exact old e he e1 e2 q' hq' h
            · exact new q' hq' h
          cases res with
          | some n =>
            rw [show pv E o (vals ρ a) m1 r1 = n from hv]
            exact ih ph _ _ _ (.c n :: s) _ _ _ _ _ _ ρ m0 m1 r0 r1 g0 g' b0 b1 h
              (I.st1 _ (bd_cons (a := .c n) True.intro bs)) hq hph hμ
          | none =>
            rw [show pv E o (vals ρ a) m1 r1 = pv E0 o (vals ρ a) m0 r0 from hv]
            dsimp only at h
            split at h
            · rename_i e q' _
              cases hb : (Nat.beq e.o o && slsEq e.a a) with
              | true =>
                rw [hb, Bool.cond_true] at h
                rw [Bool.and_eq_true] at hb
                exact old e (I.hq e (List.mem_cons_self ..)) (Nat.eq_of_beq_eq_true hb.1) (slsEq_sound hb.2) q'
                  (fun e he => I.hq e (List.mem_cons_of_mem _ he)) h
              | false =>
                rw [hb, Bool.cond_false] at h
                exact find _ I.hq h
            · exact find _ I.hq h
        | ef o1 =>
          rw [hm] at h ms
          dsimp only at h ms
          cases hk : G.sk1.any (Nat.beq p1) with
          | true =>
            rw [hk, Bool.cond_true] at h
            split at h
            · rename_i d w s _
              simp only [fN_eq, Bool.and_eq_true] at h
              obtain ⟨⟨ho, hd⟩, h9⟩ := h
              obtain rfl := Nat.eq_of_beq_eq_true ho
              have hd := inA_iff hd
              obtain ⟨g', e⟩ := step_mstore E p1 ms d (w.val ρ) (vals ρ s ++ T1) m1 r1 g1 b1
              refine out1 e ?_
              have e0 : ∀ a, (a < G.D ∨ G.D + G.W ≤ a) → m1 a = m0 a := by
                cases x with
                | none => exact fun a _ => congrFun I.mr a
                | some l => exact I.mr.1
              have e1 := cX_sound I.mr I.hc
              refine ih ph _ _ _ _ _ _ _ _ _ _ ρ m0 _ r0 r1 g0 g' b0 b1 h9
                { I with b1 := bd_tail (bd_tail I.b1), bx := ?_, mr := ⟨?_, ?_⟩ } hq hph hμ
              · intro l hl b hb
                cases hl
                rcases List.mem_cons.mp hb with rfl | hb
                · exact I.b1 _ (List.mem_cons_of_mem _ (List.mem_cons_self ..))
                · exact cX_bd I.bx b (List.mem_filter.mp hb).1
              · intro a ha
                rw [mstore_other _ _ _ _ (by omega)]
                exact e0 a ha
              · intro b hb
                rcases List.mem_cons.mp hb with rfl | hb
                · exact mstore_word _ _ _
                · obtain ⟨h1, h2⟩ := List.mem_filter.mp hb
                  rw [mstore_write, word_out _ _ _ 32 _ (by simp) h2]
                  exact e1 b h1
            · cases h
          | false =>
            rw [hk, Bool.cond_false] at h
            cases ph with
            | a f => exact absurd rfl (hne f)
            | s t => cases h
            | b f o =>
              rw [Bool.and_eq_true] at h
              obtain rfl := Nat.eq_of_beq_eq_true h.1
              exact sync_sound V hK h.2 hph.1 ms hph.2 I hq hμ g0 g1
    cases ph with
    | b f o => unfold run at h; exact new nofun h
    | s t => unfold run at h; exact new nofun h
    | a f =>
      unfold run at h
      split at h
      · rename_i t ht
        have hf : f = false := by cases f <;> first | rfl | cases ht
        subst hf
        exact ih (.s t) _ _ _ _ _ _ _ _ _ _ ρ m0 m1 r0 r1 g0 g1 b0 b1 h
          { I with hq := fun e he => List.mem_reverse.mp he } hq trivial hμ
      · rename_i ht
        have hst : f = true ∨ stopT G.stops p0 = none := by
          cases f
          · exact Or.inr ht
          · exact Or.inl rfl
        have hs' : ∀ (s : List Nat) (m : Nat → Nat) (g : Nat), f = true ∨ stopOK G ((.run ⟨p0, s, m, r0⟩, g), b0) := by
          intro s m g
          refine hst.imp id fun h S e => ?_
          cases e
          exact h
        have ms := mv1_sound G.I0 F E0 V.i0 p0 s0 ρ (fun i hi => I.fx.2 i (Nat.lt_of_lt_of_le hi V.n0)) T0 m0 r0 g0 b0
        have mb := mv1_bd G.I0 p0 nv (Nat.le_trans V.n0 I.fx.1) s0 I.b0
        cases hm : mv1 G.I0 p0 s0 with
        | no => rw [hm] at h; cases h
        | go p s =>
          rw [hm] at h ms mb
          obtain ⟨g', e⟩ := ms
          exact out0 e (hs' _ _ _) (hK _ _ _ _ _ _ _ _ _ _ ρ m0 m1 r0 r1 g' g1 b0 b1 h (I.st0 s mb) hq hμ)
        | pu o a s =>
          rw [hm] at h ms
          obtain ⟨c0, hp, rfl⟩ := ms
          simp only [fN_eq] at h
          cases hpu : pur0 G.D G.W x ce rq o a with
          | none => rw [hpu] at h; cases h
          | some res =>
          rw [hpu] at h
          have hv := pur0_sound hpu I.hc E0 ρ r0
          obtain ⟨g', e⟩ := step_pure E0 p0 o _ c0 hp (vals ρ a) (vals ρ s ++ T0) (List.length_map ..) m0 r0 g0 b0
          have x0 : X p0 ρ (a ++ s) T0 m0 r0 g0 b0 =
              ((.run ⟨p0, vals ρ a ++ (vals ρ s ++ T0), m0, r0⟩, g0), b0) := by
            simp only [X, vals, List.map_append, List.append_assoc]
          rw [x0]
          refine out0 e (hs' _ _ _) ?_
          have bs := bd_app I.b0
          have ba : ∀ b ∈ a, b.bd nv := fun b hb => I.b0 b (List.mem_append_left _ hb)
          cases res with
          | some n =>
            rw [show pv E0 o (vals ρ a) m0 r0 = n from hv]
            exact hK _ (.c n :: s) _ _ _ _ _ _ _ _ ρ m0 m1 r0 r1 g' g1 b0 b1 h
              (I.st0 _ (bd_cons (a := .c n) True.intro bs)) hq hμ
          | none =>
            have J := I.fresh (pv E0 o (vals ρ a) m0 r0)
            have := hK _ (.v nv :: s) _ _ _ _ _ _ _ _ _ m0 m1 r0 r1 g' g1 b0 b1 h
              { J with
                b0 := bd_cons (Nat.lt_succ_self nv) fun b hb => bd_succ (bs b hb)
                bq := fun e he => by
                  rcases List.mem_cons.mp he with rfl | he
                  · exact ⟨Nat.lt_succ_self nv, fun b hb => bd_succ (ba b hb)⟩
                  · exact J.bq e he
                pq := fun e he => by
                  rcases List.mem_cons.mp he with rfl | he
                  · exact hp
                  · exact I.pq e he
                vq := fun e he => by
                  rcases List.mem_cons.mp he with rfl | he
                  · dsimp only
                    rw [upd_self, vals_upd ba]
                  · exact J.vq e he
                hq := fun e he => List.mem_cons_of_mem _ (J.hq e he) } hq hμ
            simp only [X, vals, List.map_cons, Sl.val, upd_self, List.cons_append] at this
            rw [show List.map (Sl.val (upd ρ nv (pv E0 o (List.map (Sl.val ρ) a) m0 r0))) s1 = List.map (Sl.val ρ) s1
                from vals_upd I.b1,
              show List.map (Sl.val (upd ρ nv (pv E0 o (List.map (Sl.val ρ) a) m0 r0))) s = List.map (Sl.val ρ) s
                from vals_upd bs] at this
            exact this
        | ef o =>
          rw [hm] at h ms
          dsimp only at h ms
          cases hk : G.sk0.any (Nat.beq p0) with
          | true =>
            rw [hk, Bool.cond_true] at h
            unfold skip0 at h
            simp only [fN_eq, fC_eq] at h
            split at h
            · rename_i d w s
              simp only [Bool.and_eq_true, List.all_eq_true] at h
              obtain ⟨⟨⟨ho, hd⟩, hp⟩, h⟩ := h
              obtain rfl := Nat.eq_of_beq_eq_true ho
              have hd := inA_iff hd
              obtain ⟨g', e⟩ := step_mstore E0 p0 ms d (w.val ρ) (vals ρ s ++ T0) m0 r0 g0 b0
              refine out0 e (hs' _ _ _) ?_
              have e0 : ∀ a, (a < G.D ∨ G.D + G.W ≤ a) → m1 a = m0 a := by
                cases x with
                | none => exact fun a _ => congrFun I.mr a
                | some l => exact I.mr.1
              refine hK _ _ _ _ _ _ _ _ _ _ ρ _ m1 r0 r1 g' g1 b0 b1 h
                { fx := I.fx
                  b0 := bd_tail (bd_tail I.b0)
                  b1 := I.b1
                  bx := fun l hl => by cases hl; exact cX_bd I.bx
                  bq := fun e he => I.bq e (List.mem_filter.mp he).1
                  pq := fun e he => I.pq e (List.mem_filter.mp he).1
                  vq := ?_
                  hq := nofun
                  mr := ⟨fun a ha => ?_, cX_sound I.mr I.hc⟩
                  hc := ce0_sound I.hc } hq ?_
              · intro e he
                obtain ⟨h1, h2⟩ := List.mem_filter.mp he
                rw [I.vq e h1]
                refine (pv_mem E0 e.o _ m0 _ r0 (fun ho => ?_) (by rw [List.length_map]; exact I.pq e h1)).symm
                rw [ho] at h2
                cases h2
              · rw [mstore_other _ _ _ _ (by omega)]
                exact e0 a ha
              · intro a ha
                obtain ⟨p, hp1, h1, h2⟩ := ha
                have := disj_iff (hp p hp1)
                rw [mstore_other _ _ _ _ (by omega)]
                exact hμ a ⟨p, hp1, h1, h2⟩
            · cases h
          | false =>
            rw [hk, Bool.cond_false, Bool.or_eq_true] at h
            rcases h with h | h
            · exact out_fail (step_bad E0 p0 o ms (bad_sound h) _ _ _ _ _) (hs' _ _ _)
            · exact ih (.b f o) _ _ _ _ _ _ _ _ _ _ ρ m0 m1 r0 r1 g0 g1 b0 b1 h
                { I with hq := fun e he => List.mem_reverse.mp he } hq ⟨ms, hst⟩ hμ

theorem bdB_iff {nv : Nat} {l : List Sl} (h : l.all (bdB nv) = true) : ∀ a ∈ l, a.bd nv := by
  intro a ha
  have := List.all_eq_true.mp h a ha
  cases a with
  | v n => exact Nat.blt_eq.mp this
  | c k => trivial

theorem seg_sound {G : Gl} {F : Nat → Nat} {E0 E : Env3} (V : Env2 G F E0 E) {T0 T1 : List Nat} {μ : Nat → Nat} {fuel : Nat} {c : Cut}
    (h : segOK G fuel c = true) (hex : c.ex = false) {S0 S1 : St} {b0 b1 : List Nat}
    (r : RelC G.D G.W G.nf F T0 T1 c S0 b0 S1 b1) (hμ : ∀ a, inP G.prot a → S0.mem a = μ a) (g0 g1 : Nat) :
    Out G F E0 E T0 T1 μ true ((.run S0, g0), b0) ((.run S1, g1), b1) := by
  obtain ⟨p0, st0, m0, r0⟩ := S0
  obtain ⟨p1, st1, m1, r1⟩ := S1
  obtain ⟨ρ, hF, e0, e1, e2, e3, e4, hm, hc⟩ := r
  dsimp only at e0 e1 e2 e3 e4 hm hc hμ
  subst e0 e1 e2 e3
  unfold segOK at h
  rw [hex, Bool.false_or] at h
  simp only [Bool.and_eq_true] at h
  obtain ⟨⟨⟨⟨nl, c0⟩, c1⟩, bx⟩, h⟩ := h
  exact run_sound V fuel (.a true) _ _ _ _ _ _ _ _ _ _ ρ m0 m1 r0 r1 g0 g1 b0 b1 h
    { fx := ⟨Nat.le_of_ble_eq_true nl, hF⟩
      b0 := bdB_iff c0
      b1 := bdB_iff c1
      bx := fun l hl e he => bdB_iff (l := l.map (·.2)) (by
        rw [hl] at bx; rw [List.all_map]; exact bx) _ (List.mem_map_of_mem he)
      bq := nofun
      vq := nofun
      pq := nofun
      hq := nofun
      mr := hm
      hc := hc } e4 trivial hμ

theorem runN4_failed (E : Env3) : ∀ (n m : Nat) (buf : List Nat), runN4 E n ((.fail, m), buf) = ((.fail, m), buf)
  | 0, _, _ => rfl
  | n + 1, m, buf => runN4_failed E n m buf

theorem runN4_halted (E : Env3) {r : Res} (h : Halted r) (g : Nat) (b : List Nat) :
    ∀ n, runN4 E n ((r, g), b) = ((r, g), b) := by
  obtain ⟨o, rfl | rfl⟩ := h <;> intro n <;> induction n with
  | zero => rfl
  | succ n ih => exact ih

/-- A run of the old code from a cut, of N > 0 instructions, up to z: the end of the frame or a position
    of `stops`. The new code reaches the same end, or both reach a cut c' from which the old code goes on to z;
    c' is an exit, or the old code is already at z. -/
theorem sim_run {G : Gl} {F : Nat → Nat} {E0 E : Env3} (V : Env2 G F E0 E) {T0 T1 : List Nat} {μ : Nat → Nat} {fuel : Nat}
    (hall : G.Cs.all (segOK G fuel) = true) (z : (Res × Nat) × List Nat)
    (hz : Halted z.1.1 ∨ ∃ S, z.1.1 = .run S ∧ stopT G.stops S.pc ≠ none) :
    ∀ N, 0 < N → ∀ (c : Cut) (S0 S1 : St) (g0 g1 : Nat) (b0 b1 : List Nat), segOK G fuel c = true → c.ex = false →
      RelC G.D G.W G.nf F T0 T1 c S0 b0 S1 b1 → (∀ a, inP G.prot a → S0.mem a = μ a) → runN4 E0 N ((.run S0, g0), b0) = z →
      ((Halted z.1.1 ∧ Nr G z.1.1) ∧ ∃ g b, Reach4 E ((.run S1, g1), b1) ((z.1.1, g), b)) ∨
      ∃ c' ∈ G.Cs, ∃ S0' S1' g0' g1' b0' b1' k, runN4 E0 k ((.run S0', g0'), b0') = z ∧ (c'.ex = true ∨ k = 0) ∧
        Reach4 E0 ((.run S0, g0), b0) ((.run S0', g0'), b0') ∧
        Reach4 E ((.run S1, g1), b1) ((.run S1', g1'), b1') ∧ RelC G.D G.W G.nf F T0 T1 c' S0' b0' S1' b1' ∧
        ∀ a, inP G.prot a → S0'.mem a = μ a := by
  have znf : z.1.1 ≠ .fail := by
    intro e
    rcases hz with ⟨o, h | h⟩ | ⟨S, h, -⟩ <;> rw [e] at h <;> cases h
  intro N
  induction N using Nat.strongRecOn with
  | ind N ih =>
    intro hN c S0 S1 g0 g1 b0 b1 hok hex r hμ hrun
    obtain ⟨n, n0, hst, fin⟩ := seg_sound V hok hex r hμ g0 g1
    have n0 := n0 rfl
    rcases Nat.lt_or_ge N n with hlt | hge
    · -- z is inside the segment
      have hs := (hst N hlt).resolve_left (fun h => by omega)
      rw [hrun] at hs
      rcases hz with hz | ⟨S, h1, h2⟩
      · obtain ⟨⟨r', g'⟩, b'⟩ := z
        have e : runN4 E0 n ((.run S0, g0), b0) = ((r', g'), b') := by
          obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le (Nat.le_of_lt hlt)
          rw [runN4_add, hrun]
          exact runN4_halted E0 hz g' b' d
        rw [e] at fin
        rcases fin with h | ⟨hh, h⟩ | ⟨c', -, S0', S1', g0', g1', b0', b1', h, -⟩
        · exact absurd h znf
        · exact Or.inl ⟨hh, h⟩
        · obtain ⟨o, h' | h'⟩ := hz <;> · dsimp only at h'; subst h'; cases h
      · exact absurd (hs S h1) h2
    · obtain ⟨d, rfl⟩ := Nat.exists_eq_add_of_le hge
      rw [runN4_add] at hrun
      generalize hw : runN4 E0 n ((.run S0, g0), b0) = w at hrun fin
      rcases fin with h | ⟨hh, h⟩ | ⟨c', hc', S0', S1', g0', g1', b0', b1', h, h2, h3, h4⟩
      · obtain ⟨⟨r', g'⟩, b'⟩ := w
        dsimp only at h
        subst h
        rw [runN4_failed] at hrun
        exact absurd (by rw [← hrun]) znf
      · obtain ⟨⟨r', g'⟩, b'⟩ := w
        rw [runN4_halted E0 hh.1] at hrun
        subst hrun
        exact Or.inl ⟨hh, h⟩
      · subst h
        by_cases hd : c'.ex = true ∨ d = 0
        · exact Or.inr ⟨c', hc', S0', S1', g0', g1', b0', b1', d, hrun, hd, ⟨n, hw⟩, h2, h3, h4⟩
        · have hd1 : c'.ex = false := by cases h : c'.ex <;> simp_all
          have hd2 : 0 < d := by omega
          rcases ih d (by omega) hd2 c' S0' S1' g0' g1' b0' b1' (List.all_eq_true.mp hall c' hc') hd1 h3 h4 hrun with
            ⟨a, g, b, h5⟩ | ⟨c2, a1, S2, S3, g2, g3, b2, b3, k, a2, a3, a4, a5, a6⟩
          · exact Or.inl ⟨a, g, b, reach4_trans h2 h5⟩
          · exact Or.inr ⟨c2, a1, S2, S3, g2, g3, b2, b3, k, a2, a3, reach4_trans ⟨n, hw⟩ a4, reach4_trans h2 a5, a6⟩

/-- A run of the old code to the end of the frame: the new code ends in the same way, or both sides reach
    an exit from which the old code goes on to that end. -/
theorem sim_end {G : Gl} {F : Nat → Nat} {E0 E : Env3} (V : Env2 G F E0 E) {T0 T1 : List Nat} {fuel : Nat}
    (hall : G.Cs.all (segOK G fuel) = true) {c : Cut} {S0 S1 : St} (hok : segOK G fuel c = true) (hex : c.ex = false)
    {b0 b1 : List Nat} (r : RelC G.D G.W G.nf F T0 T1 c S0 b0 S1 b1) {res : Res} (hres : Halted res)
    (hrun : RunEnd E0 S0 b0 res) :
    ∀ m, (∃ m' b, Reach4 E ((.run S1, m), b1) ((res, m'), b)) ∨
      ∃ c' ∈ G.Cs, c'.ex = true ∧ ∃ S0' S1' g0' g1' b0' b1' g b, Reach4 E0 ((.run S0', g0'), b0') ((res, g), b) ∧
        Reach4 E ((.run S1, m), b1) ((.run S1', g1'), b1') ∧ RelC G.D G.W G.nf F T0 T1 c' S0' b0' S1' b1' ∧
        ∀ a, inP G.prot a → S0'.mem a = S0.mem a := by
  intro m
  obtain ⟨m', bb, N, hN⟩ := hrun m
  have N0 : 0 < N := by
    rcases Nat.eq_zero_or_pos N with rfl | h
    · obtain ⟨o, rfl | rfl⟩ := hres <;> cases hN
    · exact h
  rcases sim_run V hall _ (Or.inl hres) N N0 c S0 S1 m m b0 b1 hok hex r (fun _ _ => rfl) hN with
    ⟨-, h⟩ | ⟨c', hc, S0', S1', g0', g1', b0', b1', k, h1, h2, -, h3, h4, h5⟩
  · exact Or.inl h
  · right
    refine ⟨c', hc, ?_, S0', S1', g0', g1', b0', b1', m', bb, ⟨k, h1⟩, h3, h4, h5⟩
    rcases h2 with h2 | rfl
    · exact h2
    · obtain ⟨o, rfl | rfl⟩ := hres <;> cases h1

/-- From the cut c the old code does not come back to the position X. -/
def NoBack (E0 : Env3) (X : Nat) (S : St) : Prop :=
  ∀ N, 0 < N → ∀ g buf S' g' buf', runN4 E0 N ((.run S, g), buf) = ((.run S', g'), buf') → S'.pc ≠ X

theorem noBack {G : Gl} {F : Nat → Nat} {E0 : Env3} (V : Env2 G F E0 E0) {T : List Nat} {fuel X : Nat}
    (hall : G.Cs.all (segOK G fuel) = true) {c : Cut} {S : St} (hok : segOK G fuel c = true) (hex : c.ex = false)
    (r : ∀ b, RelC G.D G.W G.nf F T T c S b S b) (hX : stopT G.stops X ≠ none)
    (hn : (G.Cs.all fun c => !c.ex && !Nat.beq c.p0 X) = true) : NoBack E0 X S := by
  intro N hN g buf S' g' buf' h e
  subst e
  rcases sim_run (μ := S.mem) V hall _ (Or.inr ⟨S', rfl, hX⟩) N hN c S S g g buf buf hok hex (r buf) (fun _ _ => rfl) h with
    ⟨⟨⟨o, h | h⟩, -⟩, -⟩ | ⟨c', hc, S0', S1', g0', g1', b0', b1', k, h1, h2, -, -, h4, -⟩
  · cases h
  · cases h
  · have := List.all_eq_true.mp hn c' hc
    simp only [Bool.and_eq_true, Bool.not_eq_true'] at this
    rcases h2 with h2 | rfl
    · rw [h2] at this; cases this.1
    · cases h1
      obtain ⟨ρ, -, e0, -⟩ := h4
      rw [e0, Nat.beq_refl] at this
      cases this.2

/-- A run of the old code to a position where all the cuts are: the new code goes to the matching state. -/
theorem sim_to {G : Gl} {F : Nat → Nat} {E0 E : Env3} (V : Env2 G F E0 E) {T0 T1 : List Nat} {fuel : Nat}
    (hall : G.Cs.all (segOK G fuel) = true) {c : Cut} {S0 S1 Sb : St} (hok : segOK G fuel c = true) (hex : c.ex = false)
    {b0 b1 : List Nat} (r : RelC G.D G.W G.nf F T0 T1 c S0 b0 S1 b1) (hb : stopT G.stops Sb.pc ≠ none) (hne : S0.pc ≠ Sb.pc) {bb : List Nat}
    (hrun : Run E0 S0 b0 Sb bb)
    (hx : ∀ c' ∈ G.Cs, c'.ex = true → ∀ S0' b0' S1' b1', RelC G.D G.W G.nf F T0 T1 c' S0' b0' S1' b1' → NoBack E0 Sb.pc S0') :
    ∀ m, ∃ c' ∈ G.Cs, ∃ S1' m' bb', Reach4 E ((.run S1, m), b1) ((.run S1', m'), bb') ∧
      RelC G.D G.W G.nf F T0 T1 c' Sb bb S1' bb' ∧
      ∀ a, inP G.prot a → Sb.mem a = S0.mem a := by
  intro m
  obtain ⟨m', N, hN⟩ := hrun m
  have N0 : 0 < N := by
    rcases Nat.eq_zero_or_pos N with rfl | h
    · cases hN; exact absurd rfl hne
    · exact h
  rcases sim_run V hall _ (Or.inr ⟨Sb, rfl, hb⟩) N N0 c S0 S1 m m b0 b1 hok hex r (fun _ _ => rfl) hN with
    ⟨⟨⟨o, h | h⟩, -⟩, -⟩ | ⟨c', hc, S0', S1', g0', g1', b0', b1', k, h1, h2, -, h3, h4, h5⟩
  · cases h
  · cases h
  · rcases Nat.eq_zero_or_pos k with rfl | hk
    · cases h1
      exact ⟨c', hc, S1', g1', b1', h3, h4, h5⟩
    · exact absurd rfl (hx c' hc (h2.resolve_right (by omega)) S0' _ S1' _ h4 k hk _ _ _ _ _ h1)

end MLDSA.KS.H4.Sim
