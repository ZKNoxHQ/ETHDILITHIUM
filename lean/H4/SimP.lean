/- SPDX-License-Identifier: MIT
   The parts of the check of `H4/Sim.lean`: constants, known words, reads, writes, matching with a cut. -/
import H4.SimS
set_option autoImplicit false

namespace MLDSA.KS.H4.Sim
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

attribute [local irreducible] wordAt

/-! The parts of the check. -/

theorem cell_sound : ∀ {ce : List (Nat × Nat)} {a v : Nat}, cell ce a = some v → (a, v) ∈ ce
  | [], _, _, h => by cases h
  | e :: l, a, v, h => by
    unfold cell at h
    cases he : Nat.beq e.1 a with
    | true =>
      rw [he, Bool.cond_true] at h
      cases h
      rw [← Nat.eq_of_beq_eq_true he]
      exact List.mem_cons_self ..
    | false =>
      rw [he, Bool.cond_false] at h
      exact List.mem_cons_of_mem _ (cell_sound h)

theorem beq_cases (o k : Nat) : (Nat.beq o k = true ∧ o = k) ∨ (Nat.beq o k = false ∧ o ≠ k) := by
  cases h : Nat.beq o k with
  | true => exact Or.inl ⟨rfl, Nat.eq_of_beq_eq_true h⟩
  | false => exact Or.inr ⟨rfl, Nat.ne_of_beq_eq_false h⟩

theorem fold_sound {ce : List (Nat × Nat)} {o n : Nat} {a : List Sl} (h : fold ce o a = some n) {m0 : Nat → Nat}
    (hc : ∀ e ∈ ce, wordAt m0 e.1 = e.2) (E : Env3) (ρ : Nat → Nat) (rds : Nat) :
    pv E o (vals ρ a) m0 rds = n := by
  unfold fold at h
  split at h
  · rename_i a
    rcases beq_cases o 0x51 with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
    · exact hc _ (cell_sound h)
    rcases beq_cases o 0x19 with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
    · cases h; rfl
    rcases beq_cases o 0x15 with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
    · cases h
      show (if a = 0 then 1 else 0) = _
      rcases beq_cases a 0 with ⟨e, rfl⟩ | ⟨e, e'⟩ <;> rw [e]
      · rfl
      · rw [if_neg e']; rfl
    · cases h
  · rename_i a b
    rcases beq_cases o 0x01 with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
    · cases h; rfl
    rcases beq_cases o 0x03 with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
    · cases h; rfl
    rcases beq_cases o 0x1b with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
    · cases h; rfl
    · cases h
  · cases h

theorem fnd_sound : ∀ {l : List Q} {o i : Nat} {a : List Sl}, fnd l o a = some i → ∃ e ∈ l, e.o = o ∧ e.a = a ∧ e.id = i
  | [], _, _, _, h => by cases h
  | e :: l, o, i, a, h => by
    unfold fnd at h
    cases he : (Nat.beq e.o o && slsEq e.a a) with
    | true =>
      rw [he, Bool.cond_true] at h
      rw [Bool.and_eq_true] at he
      cases h
      exact ⟨e, List.mem_cons_self .., Nat.eq_of_beq_eq_true he.1, slsEq_sound he.2, rfl⟩
    | false =>
      rw [he, Bool.cond_false] at h
      obtain ⟨e', h1, h2⟩ := fnd_sound h
      exact ⟨e', List.mem_cons_of_mem _ h1, h2⟩

theorem look_sound : ∀ {l : List (Nat × Sl)} {a : Nat} {v : Sl}, look l a = some v → (a, v) ∈ l
  | [], _, _, h => by cases h
  | e :: l, a, v, h => by
    unfold look at h
    cases he : Nat.beq e.1 a with
    | true =>
      rw [he, Bool.cond_true] at h
      cases h
      rw [← Nat.eq_of_beq_eq_true he]
      exact List.mem_cons_self ..
    | false =>
      rw [he, Bool.cond_false] at h
      exact List.mem_cons_of_mem _ (look_sound h)

/-- A pure instruction gives the same value on the memories of the two sides. -/
theorem pure_same {E0 E : Env3} (S : Same E0 E) {D W : Nat} {x : Xs} {ρ : Nat → Nat} {m0 m1 : Nat → Nat}
    (h : MR D W x ρ m0 m1) {rq : Bool} {o : Nat} {a : List Sl} (hr : pureOK D W x rq o a = true)
    (hp : (o, a.length) ∈ pures) {rds0 rds1 : Nat} (hq : rq = true → rds1 = rds0) :
    pv E o (vals ρ a) m1 rds1 = pv E0 o (vals ρ a) m0 rds0 := by
  unfold pureOK at hr
  rw [Bool.and_eq_true, Bool.or_eq_true, Bool.or_eq_true] at hr
  obtain ⟨hr1, hr2⟩ := hr
  have e1 : pv E o (vals ρ a) m1 rds1 = pv E o (vals ρ a) m1 rds0 := by
    rcases hr1 with h | h
    · rw [hq h]
    · apply pv_rds
      · intro e; subst e; cases h
      · rw [List.length_map]; exact hp
  rw [e1, pv_same S]
  apply pv_mem _ _ _ _ _ _ _ (by rw [List.length_map]; exact hp)
  intro ho w hw
  subst ho
  have hr := hr2.resolve_left (by decide)
  match a with
  | [] => cases hw
  | _ :: _ :: _ => cases hw
  | [a] =>
    obtain rfl : a.val ρ = w := by injection hw
    exact h.word hr

/-- What the check knows of the value v of a pure instruction. -/
def Kn (v : Nat) : Option Nat → Prop
  | none => True
  | some n => v = n

theorem kn_fold {ce : List (Nat × Nat)} {o : Nat} {a : List Sl} {m0 : Nat → Nat}
    (hc : ∀ e ∈ ce, wordAt m0 e.1 = e.2) (E : Env3) (ρ : Nat → Nat) (rds : Nat) :
    Kn (pv E o (vals ρ a) m0 rds) (fold ce o a) := by
  cases h : fold ce o a with
  | none => trivial
  | some n => exact fold_sound h hc E ρ rds

theorem pur0_sound {D W : Nat} {x : Xs} {ce : List (Nat × Nat)} {rq : Bool} {o : Nat} {a : List Sl} {r : Option Nat}
    (h : pur0 D W x ce rq o a = some r) {m0 : Nat → Nat} (hc : ∀ e ∈ ce, wordAt m0 e.1 = e.2) (E : Env3)
    (ρ : Nat → Nat) (rds : Nat) : Kn (pv E o (vals ρ a) m0 rds) r := by
  unfold pur0 at h
  cases hp : pureOK D W x rq o a with
  | true => rw [hp, Bool.cond_true] at h; cases h; exact kn_fold hc E ρ rds
  | false =>
    rw [hp, Bool.cond_false] at h
    split at h
    · rename_i d
      rcases beq_cases o 0x51 with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
      · rw [Bool.cond_true] at h
        cases hl : cell ce d with
        | none => rw [hl] at h; cases h
        | some k => rw [hl] at h; cases h; exact hc _ (cell_sound hl)
      · cases h
    · cases h

/-- The value v of the new code is n, or it is the value w of the old code. -/
def Kv (v w : Nat) : Option Nat → Prop
  | some n => v = n
  | none => v = w

/-- The value in the new code: known, or the value of the same instruction in the old code. -/
theorem pur1_sound {E0 E : Env3} (S : Same E0 E) {D W : Nat} {x : Xs} {ρ : Nat → Nat} {m0 m1 : Nat → Nat}
    (hm : MR D W x ρ m0 m1) {ce : List (Nat × Nat)} (hc : ∀ e ∈ ce, wordAt m0 e.1 = e.2) {rq : Bool} {o : Nat}
    {a : List Sl} (hp : (o, a.length) ∈ pures) {rds0 rds1 : Nat} (hq : rq = true → rds1 = rds0) {r : Option Nat}
    (h : pur1 D W x ce rq o a = some r) :
    Kv (pv E o (vals ρ a) m1 rds1) (pv E0 o (vals ρ a) m0 rds0) r := by
  unfold pur1 at h
  cases hp' : pureOK D W x rq o a with
  | true =>
    rw [hp', Bool.cond_true] at h
    cases h
    have e := pure_same S hm hp' hp hq
    cases hf : fold ce o a with
    | some n => exact e.trans (fold_sound hf hc E0 ρ rds0)
    | none => exact e
  | false =>
    rw [hp', Bool.cond_false] at h
    split at h
    · rename_i l d
      rcases beq_cases o 0x51 with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
      · rw [Bool.cond_true] at h
        split at h
        · rename_i k hl
          cases hk : Nat.blt k (2^256) with
          | false => rw [hk] at h; cases h
          | true =>
            rw [hk, Bool.cond_true] at h
            cases h
            have := hm.2 _ (look_sound hl)
            exact this.trans (Nat.mod_eq_of_lt (Nat.le_of_ble_eq_true hk))
        · cases h
      · cases h
    · cases h

theorem tkE_sound : ∀ {n : Nat} {s t l s' t' : List Sl}, tkE n s t = some (l, s', t') →
    s = l ++ s' ∧ t = l ++ t' ∧ l.length = n
  | 0, _, _, _, _, _, h => by cases h; exact ⟨rfl, rfl, rfl⟩
  | n + 1, [], _, _, _, _, h => by cases h
  | n + 1, _ :: _, [], _, _, _, h => by cases h
  | n + 1, a :: s, b :: t, l, s', t', h => by
    unfold tkE at h
    cases he : Sl.eq a b with
    | false => rw [he] at h; cases h
    | true =>
      rw [he, Bool.cond_true] at h
      split at h
      · rename_i l2 s2 t2 h2
        cases h
        obtain ⟨e1, e2, e3⟩ := tkE_sound h2
        rw [e1, e2, Sl.eq_sound he]
        exact ⟨rfl, rfl, by rw [List.length_cons, e3]⟩
      · cases h

theorem writeMem_out (m : Nat → Nat) (a : Nat) (w : List Nat) (x : Nat) (h : x < a ∨ a + w.length ≤ x) :
    writeMem m a w x = m x := if_neg (by omega)

def inP (prot : List (Nat × Nat)) (a : Nat) : Prop := ∃ p ∈ prot, p.1 ≤ a ∧ a < p.1 + p.2

theorem word_out (m : Nat → Nat) (d : Nat) (w : List Nat) (n a : Nat) (hw : w.length ≤ n) (h : disj d n a 32 = true) :
    wordAt (writeMem m d w) a = wordAt m a := by
  rw [wordAt_eq, wordAt_eq]
  have hd := disj_iff h
  exact wordN_congr _ _ _ _ (fun i hi => writeMem_out _ _ _ _ (by omega))

theorem wrOK_sound {D W : Nat} {prot : List (Nat × Nat)} {x x' : Xs} {ce ce' : List (Nat × Nat)} {d n : Sl}
    (h : wrOK prot x ce d n = some (ce', x')) {ρ : Nat → Nat} {m0 m1 : Nat → Nat} (hm : MR D W x ρ m0 m1)
    (hc : ∀ e ∈ ce, wordAt m0 e.1 = e.2) (w : List Nat) (hw : w.length ≤ n.val ρ) :
    MR D W x' ρ (writeMem m0 (d.val ρ) w) (writeMem m1 (d.val ρ) w) ∧
      (∀ e ∈ ce', wordAt (writeMem m0 (d.val ρ) w) e.1 = e.2) ∧
      (∀ a, inP prot a → writeMem m0 (d.val ρ) w a = m0 a) ∧ ∀ nv, Xb nv x → Xb nv x' := by
  unfold wrOK at h
  split at h
  · rename_i d n
    simp only [Sl.val] at hw ⊢
    cases hb : prot.all (fun p => disj d n p.1 p.2) with
    | false => rw [hb] at h; cases h
    | true =>
      rw [hb, Bool.cond_true] at h
      cases h
      rw [List.all_eq_true] at hb
      refine ⟨?_, ?_, ?_, ?_⟩
      · cases x with
        | none => rw [show m1 = m0 from hm]; rfl
        | some s =>
          refine ⟨fun a ha => ?_, ?_⟩
          · unfold writeMem
            split
            · rfl
            · exact hm.1 a ha
          · intro e he
            obtain ⟨h1, h2⟩ := List.mem_filter.mp he
            rw [word_out _ _ _ _ _ hw h2]
            exact hm.2 e h1
      · intro e he
        obtain ⟨h1, h2⟩ := List.mem_filter.mp he
        rw [word_out _ _ _ _ _ hw h2]
        exact hc e h1
      · intro a ⟨p, hp, h1, h2⟩
        have hd := disj_iff (hb p hp)
        exact writeMem_out _ _ _ _ (by omega)
      · intro nv hx l hl e he
        cases x with
        | none => cases hl
        | some s => cases hl; exact hx s rfl e (List.mem_filter.mp he).1
  · cases hb : (x.isNone && prot.isEmpty) with
    | false => rw [hb] at h; cases h
    | true =>
      rw [hb, Bool.cond_true] at h
      cases h
      rw [Bool.and_eq_true] at hb
      obtain rfl := Option.isNone_iff_eq_none.mp hb.1
      obtain rfl := List.isEmpty_iff.mp hb.2
      refine ⟨by rw [show m1 = m0 from hm]; rfl, by simp, ?_, fun nv hx => hx⟩
      intro a ⟨p, hp, _⟩
      cases hp

theorem wkind_sound {o : Nat} (h : Nat.blt 0 (wkind o) = true) : (o, wkind o) ∈ writes := by
  unfold wkind at h ⊢
  rcases beq_cases o 0x52 with ⟨-, rfl⟩ | ⟨e, -⟩
  · decide
  rw [e] at h ⊢
  rcases beq_cases o 0x53 with ⟨-, rfl⟩ | ⟨e, -⟩
  · decide
  rw [e] at h ⊢
  rcases beq_cases o 0x5e with ⟨-, rfl⟩ | ⟨e, -⟩
  · decide
  rw [e] at h ⊢
  rcases beq_cases o 0x37 with ⟨-, rfl⟩ | ⟨e, -⟩
  · decide
  rw [e] at h ⊢
  rcases beq_cases o 0x3e with ⟨-, rfl⟩ | ⟨e, -⟩
  · decide
  rw [e] at h ⊢
  rcases beq_cases o 0x3c with ⟨-, rfl⟩ | ⟨e, -⟩
  · decide
  rw [e] at h
  cases h

theorem wdl_sound {o : Nat} {l : List Sl} (h : (o, l.length) ∈ writes) (ρ : Nat → Nat) :
    (wdl o l).1.val ρ = wa (vals ρ l) ∧ (wdl o l).2.val ρ = wn o (vals ρ l) := by
  match l with
  | [] | [_] | _ :: _ :: _ :: _ :: _ :: _ => simp [writes] at h
  | [d, v] =>
    refine ⟨rfl, ?_⟩
    simp only [wdl, Sl.val, wn, List.map_cons, List.map_nil]
    rcases beq_cases o 0x53 with ⟨e, rfl⟩ | ⟨e, e'⟩ <;> rw [e]
    · rfl
    · rw [if_neg e']; rfl
  | [_, _, _] => exact ⟨rfl, rfl⟩
  | [_, _, _, _] => exact ⟨rfl, rfl⟩

/-- Two states with their return data, described by the cut c. -/
def RelC (D W nf : Nat) (F : Nat → Nat) (T0 T1 : List Nat) (c : Cut) (S0 : St) (b0 : List Nat) (S1 : St) (b1 : List Nat) : Prop :=
  ∃ ρ, (∀ i, i < nf → ρ i = F i) ∧ S0.pc = c.p0 ∧ S1.pc = c.p1 ∧ S0.stack = vals ρ c.s0 ++ T0 ∧ S1.stack = vals ρ c.s1 ++ T1 ∧
    (c.rq = true → S1.rds = S0.rds ∧ b1 = b0) ∧ MR D W c.x ρ S0.mem S1.mem ∧ ∀ e ∈ c.ce, wordAt S0.mem e.1 = e.2

theorem sub_val (σ : List Sl) (ρ : Nat → Nat) (a : Sl) :
    (a.sub σ).val ρ = a.val fun n => (σ.getD n (.c 0)).val ρ := by
  cases a <;> rfl

theorem subs_vals (σ : List Sl) (ρ : Nat → Nat) (l : List Sl) :
    vals ρ (l.map (Sl.sub σ)) = vals (fun n => (σ.getD n (.c 0)).val ρ) l := by
  unfold vals
  rw [List.map_map]
  exact List.map_congr_left fun a _ => sub_val σ ρ a

theorem xEq_sound {σ : List Sl} {c x : Xs} (h : xEq σ c x = true) {D W : Nat} {ρ : Nat → Nat} {m0 m1 : Nat → Nat}
    (hm : MR D W x ρ m0 m1) : MR D W c (fun n => (σ.getD n (.c 0)).val ρ) m0 m1 := by
  match c, x with
  | none, none => exact hm
  | some l, none =>
    obtain rfl := List.isEmpty_iff.mp h
    rw [show m1 = m0 from hm]
    exact ⟨fun _ _ => rfl, nofun⟩
  | some l, some m =>
    refine ⟨hm.1, fun e he => ?_⟩
    simp only [xEq, List.all_eq_true, List.any_eq_true, Bool.and_eq_true] at h
    obtain ⟨e', h', h1, h2⟩ := h e he
    rw [Nat.eq_of_beq_eq_true h1, ← sub_val, Sl.eq_sound h2]
    exact hm.2 e' h'
  | none, some _ => cases h

theorem cutM_sound {Cs : List Cut} {p0 p1 : Nat} {s0 s1 : List Sl} {x : Xs} {ce : List (Nat × Nat)} {rq : Bool}
    {nf : Nat} {F : Nat → Nat} (h : cutM nf Cs p0 p1 s0 s1 x ce rq = true) {D W : Nat} {ρ : Nat → Nat} (hF : ∀ i, i < nf → ρ i = F i) {m0 m1 : Nat → Nat} (hm : MR D W x ρ m0 m1)
    (hc : ∀ e ∈ ce, wordAt m0 e.1 = e.2) (T0 T1 : List Nat) {rds0 rds1 : Nat} {b0 b1 : List Nat}
    (hq : rq = true → rds1 = rds0 ∧ b1 = b0) :
    ∃ c ∈ Cs, RelC D W nf F T0 T1 c ⟨p0, vals ρ s0 ++ T0, m0, rds0⟩ b0 ⟨p1, vals ρ s1 ++ T1, m1, rds1⟩ b1 := by
  simp only [cutM, List.any_eq_true, Bool.and_eq_true] at h
  obtain ⟨c, hcs, ⟨h0, h1⟩, hm'⟩ := h
  unfold mt at hm'
  rw [fS_eq] at hm'
  generalize bld ((c.x.getD []).map (·.2)) (curX c.x x) (bld c.s1 s1 (bld c.s0 s0 (fix nf))) = σ at hm'
  simp only [Bool.and_eq_true, List.all_eq_true, List.any_eq_true] at hm'
  obtain ⟨⟨⟨⟨⟨ef, e0⟩, e1⟩, ex⟩, er⟩, ec⟩ := hm'
  refine ⟨c, hcs, fun n => (σ.getD n (.c 0)).val ρ, fun i hi => by
    dsimp only; rw [Sl.eq_sound (ef i (List.mem_range.mpr hi))]; exact hF i hi, (Nat.eq_of_beq_eq_true h0).symm, (Nat.eq_of_beq_eq_true h1).symm,
    ?_, ?_, ?_, xEq_sound ex hm, ?_⟩
  · show vals ρ s0 ++ T0 = _
    rw [← slsEq_sound e0, subs_vals]
  · show vals ρ s1 ++ T1 = _
    rw [← slsEq_sound e1, subs_vals]
  · intro hr
    rw [hr] at er
    exact hq er
  · intro e he
    obtain ⟨e', h', h1, h2⟩ := ec e he
    rw [Nat.eq_of_beq_eq_true h1, Nat.eq_of_beq_eq_true h2]
    exact hc e' h'

end MLDSA.KS.H4.Sim
