/- SPDX-License-Identifier: MIT
   A piece of code run once, along a chosen path.

   `walk I fuel pc st bs stop` runs the image I from pc with a stack of slots, takes the branches bs, and
   gives the list of what happens (values computed, memory writes, tests, calls) and the final position and
   stack. The kernel computes it.
   `Play E evs …` is what this list means in the frame E, step by step.
   walk_run, walk_ret, walk_rev: if the list can be played, the frame E does this run. -/
import H4.SimT
set_option autoImplicit false

namespace MLDSA.KS.H4.Sim
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

inductive Ev where
  /-- a value is computed; it is the next variable -/
  | pu (o : Nat) (a : List Sl)
  /-- a write in memory -/
  | wr (o : Nat) (a : List Sl)
  /-- a test: the slot is zero (true) or not -/
  | jz (k : Sl) (z : Bool)
  /-- a call that succeeds -/
  | ca (a an ro rn : Sl) (ao : Sl)
deriving DecidableEq, Repr

def tkN : Nat → List Sl → Option (List Sl × List Sl)
  | 0, s => some ([], s)
  | _ + 1, [] => none
  | n + 1, a :: s => match tkN n s with
    | some (l, s) => some (a :: l, s)
    | none => none

theorem tkN_sound : ∀ {n : Nat} {s l t : List Sl}, tkN n s = some (l, t) → s = l ++ t ∧ l.length = n
  | 0, _, _, _, h => by cases h; exact ⟨rfl, rfl⟩
  | _ + 1, [], _, _, h => by cases h
  | n + 1, a :: s, l, t, h => by
    unfold tkN at h
    split at h
    · rename_i l' s' h'
      cases h
      obtain ⟨e1, e2⟩ := tkN_sound h'
      exact ⟨by rw [e1]; rfl, by rw [List.length_cons, e2]⟩
    · cases h

/-- The result of a walk, with one more event. -/
def ev1 (e : Ev) : Option (List Ev × Nat × List Sl) → Option (List Ev × Nat × List Sl)
  | some (l, r) => some (e :: l, r)
  | none => none

def walk (I : Img) (stop : Nat) : Nat → Nat → List Sl → Nat → List Bool → Option (List Ev × Nat × List Sl)
  | 0, _, _, _, _ => none
  | k + 1, pc, st, nv, bs =>
    bif bs.isEmpty && Nat.beq pc stop then some ([], pc, st) else
    match mv1 I pc st with
    | .go p s => walk I stop k p s nv bs
    | .pu o a s => fN (pc + 1) fun pc =>
      match fold [] o a with
      | some n => fN n fun n => walk I stop k pc (.c n :: s) nv bs
      | none => fN (nv + 1) fun nv' => ev1 (.pu o a) (walk I stop k pc (.v nv :: s) nv' bs)
    | .ef o =>
      bif Nat.beq o 0x57 then
        match st, bs with
        | .c d :: c :: st, b :: bs =>
          bif b then ev1 (.jz c true) (fN (pc + 1) fun pc => walk I stop k pc st nv bs)
          else bif I.jd d then ev1 (.jz c false) (walk I stop k d st nv bs) else none
        | _, _ => none
      else bif Nat.beq o 0xfa then
        match st with
        | _ :: a :: ao :: an :: ro :: rn :: st => ev1 (.ca a an ro rn ao) (fN (pc + 1) fun pc => walk I stop k pc (.c 1 :: st) nv bs)
        | _ => none
      else bif Nat.blt 0 (wkind o) then
        match tkN (wkind o) st with
        | some (l, st) => ev1 (.wr o l) (fN (pc + 1) fun pc => walk I stop k pc st nv bs)
        | none => none
      else none
    | .no => none

/-- The memory after a write. -/
def wmem (E : Env3) (o : Nat) (l : List Nat) (m : Nat → Nat) (buf : List Nat) : Nat → Nat :=
  match l with
  | [a, v] => if o = 0x53 then writeMem m a [v % 256] else mstore m a v
  | [d, s, n] => if o = 0x5e then writeMem m d (readMem m s n)
      else if o = 0x37 then writeMem m d ((List.range n).map fun i => (E.toEnv.cd (s + i)).toNat)
      else writeMem m d ((buf.drop s).take n)
  | [a, d, s, n] => writeMem m d ((List.range n).map fun i => E.extcode a (s + i))
  | _ => m

/-- A copy of the return data is inside the return data. -/
def wside (o : Nat) (l : List Nat) (buf : List Nat) : Prop :=
  match l with
  | [_, s, n] => o = 0x3e → s + n ≤ buf.length
  | _ => True

theorem wmem_wv {E : Env3} {o : Nat} {l : List Nat} {m : Nat → Nat} {buf : List Nat} (hp : (o, l.length) ∈ writes)
    (hs : wside o l buf) : ∃ w, wv E o l m buf = some w ∧ writeMem m (wa l) w = wmem E o l m buf := by
  simp only [writes, List.mem_cons, Prod.mk.injEq, List.not_mem_nil, or_false] at hp
  match l with
  | [] | [_] | _ :: _ :: _ :: _ :: _ :: _ => simp at hp
  | [a, v] =>
    simp only [wv, wmem]
    split
    · exact ⟨_, rfl, rfl⟩
    · exact ⟨_, rfl, (mstore_write _ _ _).symm⟩
  | [d, s, n] =>
    simp only [wv, wmem]
    split
    · exact ⟨_, rfl, rfl⟩
    split
    · exact ⟨_, rfl, rfl⟩
    · have ho : o = 0x3e := by simp only [List.length_cons, List.length_nil] at hp; omega
      rw [if_pos (hs ho)]
      exact ⟨_, rfl, rfl⟩
  | [a, d, s, n] => exact ⟨_, rfl, rfl⟩

/-- The events carried out in the frame E; Q is what holds at the end. -/
def Play (E : Env3) (Q : (Nat → Nat) → (Nat → Nat) → Nat → List Nat → Prop) :
    List Ev → Nat → (Nat → Nat) → (Nat → Nat) → Nat → List Nat → Prop
  | [], _, ρ, m, rds, buf => Q ρ m rds buf
  | .pu o a :: es, nv, ρ, m, rds, buf => ∀ w, w = pv E o (vals ρ a) m rds → Play E Q es (nv + 1) (upd ρ nv w) m rds buf
  | .wr o a :: es, nv, ρ, m, rds, buf => wside o (vals ρ a) buf ∧
      ∀ m', m' = wmem E o (vals ρ a) m buf → Play E Q es nv ρ m' rds buf
  | .jz c z :: es, nv, ρ, m, rds, buf => (bif z then c.val ρ = 0 else c.val ρ ≠ 0) ∧ Play E Q es nv ρ m rds buf
  | .ca a an ro rn ao :: es, nv, ρ, m, _, _ =>
      ∃ out, E.toEnv.call (a.val ρ) (readMem m (ao.val ρ) (an.val ρ)) = some out ∧
        ∀ m', m' = writeMem m (ro.val ρ) (out.take (rn.val ρ)) → Play E Q es nv ρ m' out.length out

theorem ev1_some {e : Ev} {r : Option (List Ev × Nat × List Sl)} {l : List Ev} {x : Nat × List Sl}
    (h : ev1 e r = some (l, x)) : ∃ l', l = e :: l' ∧ r = some (l', x) := by
  match r, h with
  | some (l', x'), h => cases h; exact ⟨l', rfl, rfl⟩

theorem run_step1 {E : Env3} {S S' S2 : St} {b b' b2 : List Nat}
    (h : ∀ m, ∃ m', step4 E ((.run S, m), b) = ((.run S', m'), b')) (r : Run E S' b' S2 b2) : Run E S b S2 b2 := by
  intro m
  obtain ⟨m1, e⟩ := h m
  obtain ⟨m2, r⟩ := r m1
  exact ⟨m2, reach4_trans (reach4_step e) r⟩

theorem walk_run {I : Img} {F : Nat → Nat} {E : Env3} (hI : I.Ok F E) {stop : Nat} {T : List Nat}
    {Q : (Nat → Nat) → (Nat → Nat) → Nat → List Nat → Prop} : ∀ (k pc : Nat) (st : List Sl) (nv : Nat) (bs : List Bool)
    (evs : List Ev) (pc' : Nat) (st' : List Sl), walk I stop k pc st nv bs = some (evs, pc', st') →
    I.nf ≤ nv → (∀ a ∈ st, a.bd nv) →
    ∀ (ρ m : Nat → Nat) (rds : Nat) (buf : List Nat), (∀ i, i < I.nf → ρ i = F i) → Play E Q evs nv ρ m rds buf →
    ∃ ρ' m' rds' buf', Q ρ' m' rds' buf' ∧ Run E ⟨pc, vals ρ st ++ T, m, rds⟩ buf ⟨pc', vals ρ' st' ++ T, m', rds'⟩ buf' := by
  intro k
  induction k with
  | zero => intro pc st nv bs evs pc' st' h; cases h
  | succ k ih =>
    intro pc st nv bs evs pc' st' h hn hb ρ m rds buf hF hP
    unfold walk at h
    cases h0 : (bs.isEmpty && Nat.beq pc stop) with
    | true =>
      rw [h0, Bool.cond_true] at h
      cases h
      exact ⟨ρ, m, rds, buf, hP, fun g => ⟨g, reach4_refl _ _⟩⟩
    | false =>
      rw [h0, Bool.cond_false] at h
      have ms := fun g => mv1_sound I F E hI pc st ρ hF T m rds g buf
      have mb := mv1_bd I pc nv hn st hb
      simp only [fN_eq] at h
      cases hm : mv1 I pc st with
      | no => rw [hm] at h; cases h
      | go p s =>
        simp only [hm] at h ms mb
        obtain ⟨ρ', m', rds', buf', hq, r⟩ := ih _ _ _ _ _ _ _ h hn mb ρ m rds buf hF hP
        exact ⟨ρ', m', rds', buf', hq, run_step1 ms r⟩
      | pu o a s =>
        simp only [hm] at h ms
        obtain ⟨c0, hp, rfl⟩ := ms 0
        have st1 := fun g => step_pure E pc o _ c0 hp (vals ρ a) (vals ρ s ++ T) (List.length_map ..) m rds g buf
        have x0 : vals ρ (a ++ s) ++ T = vals ρ a ++ (vals ρ s ++ T) := by simp only [vals, List.map_append, List.append_assoc]
        rw [x0]
        have bs' := bd_app hb
        cases hf : fold [] o a with
        | some n =>
          rw [hf] at h
          dsimp only at h
          have e := fold_sound hf (m0 := m) nofun E ρ rds
          rw [e] at st1
          obtain ⟨ρ', m', rds', buf', hq, r⟩ := ih _ _ _ _ _ _ _ h hn (bd_cons (a := .c n) True.intro bs') ρ m rds buf hF hP
          exact ⟨ρ', m', rds', buf', hq, run_step1 st1 r⟩
        | none =>
          rw [hf] at h
          dsimp only at h
          obtain ⟨l, rfl, h2⟩ := ev1_some h
          have hP := hP _ rfl
          obtain ⟨ρ', m', rds', buf', hq, r⟩ := ih _ _ _ _ _ _ _ h2 (Nat.le_succ_of_le hn)
            (bd_cons (Nat.lt_succ_self nv) fun b hb => bd_succ (bs' b hb)) (upd ρ nv (pv E o (vals ρ a) m rds)) m rds buf
            (fun i hi => (if_neg (Nat.ne_of_lt (Nat.lt_of_lt_of_le hi hn))).trans (hF i hi)) hP
          refine ⟨ρ', m', rds', buf', hq, run_step1 st1 ?_⟩
          have e1 : ∀ w, vals (upd ρ nv w) (.v nv :: s) = w :: vals ρ s := by
            intro w
            show upd ρ nv w nv :: vals (upd ρ nv w) s = _
            rw [upd_self, vals_upd bs']
          rw [e1] at r
          exact r
      | ef o =>
        simp only [hm] at h ms
        have c0 := ms 0
        rcases beq_cases o 0x57 with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
        · rw [Bool.cond_true] at h
          split at h
          · rename_i d c s b bs'
            cases b with
            | true =>
              rw [Bool.cond_true] at h
              obtain ⟨l, rfl, h2⟩ := ev1_some h
              have hz : c.val ρ = 0 := hP.1
              obtain ⟨ρ', m', rds', buf', hq, r⟩ := ih _ _ _ _ _ _ _ h2 hn (bd_tail (bd_tail hb)) ρ m rds buf hF hP.2
              refine ⟨ρ', m', rds', buf', hq, run_step1 (fun g => ?_) r⟩
              show ∃ g', step4 E ((.run ⟨pc, d :: c.val ρ :: (vals ρ s ++ T), m, rds⟩, g), buf) = _
              rw [hz]
              exact step_jumpi0 E pc c0 d _ m rds g buf
            | false =>
              rw [Bool.cond_false] at h
              cases hj : I.jd d with
              | false => rw [hj] at h; cases h
              | true =>
                rw [hj, Bool.cond_true] at h
                obtain ⟨l, rfl, h2⟩ := ev1_some h
                have hz : c.val ρ ≠ 0 := hP.1
                obtain ⟨ρ', m', rds', buf', hq, r⟩ := ih _ _ _ _ _ _ _ h2 hn (bd_tail (bd_tail hb)) ρ m rds buf hF hP.2
                refine ⟨ρ', m', rds', buf', hq, run_step1 (fun g => ?_) r⟩
                obtain ⟨g', e⟩ := step_jumpi E pc c0 d (c.val ρ) (hI.jd d hj) (vals ρ s ++ T) m rds g buf
                rw [if_neg hz] at e
                exact ⟨g', e⟩
          · cases h
        rw [Bool.cond_false] at h
        rcases beq_cases o 0xfa with ⟨e, rfl⟩ | ⟨e, -⟩ <;> rw [e] at h
        · rw [Bool.cond_true] at h
          split at h
          · rename_i gg a ao an ro rn s
            obtain ⟨l, rfl, h2⟩ := ev1_some h
            obtain ⟨out, hc, hP⟩ := hP
            obtain ⟨ρ', m', rds', buf', hq, r⟩ := ih _ _ _ _ _ _ _ h2 hn
              (bd_cons (a := .c 1) True.intro (bd_app (l := [gg, a, ao, an, ro, rn]) hb)) ρ _ out.length out hF (hP _ rfl)
            refine ⟨ρ', m', rds', buf', hq, run_step1 (fun g => ?_) r⟩
            obtain ⟨g', e⟩ := step_call E pc c0 (gg.val ρ) (a.val ρ) (ao.val ρ) (an.val ρ) (ro.val ρ) (rn.val ρ)
              (vals ρ s ++ T) m rds g buf
            rw [hc] at e
            exact ⟨g', e⟩
          · cases h
        rw [Bool.cond_false] at h
        cases ew : Nat.blt 0 (wkind o) with
        | false => rw [ew] at h; cases h
        | true =>
          rw [ew, Bool.cond_true] at h
          have hw := wkind_sound ew
          split at h
          · rename_i l s ht
            obtain ⟨rfl, hl⟩ := tkN_sound ht
            obtain ⟨es, rfl, h2⟩ := ev1_some h
            obtain ⟨hs, hP⟩ := hP
            have hl' : (vals ρ l).length = wkind o := by rw [List.length_map]; exact hl
            obtain ⟨w, e1, e2⟩ := wmem_wv (E := E) (m := m) (by rw [hl']; exact hw) hs
            obtain ⟨ρ', m', rds', buf', hq, r⟩ := ih _ _ _ _ _ _ _ h2 hn (bd_app hb) ρ _ rds buf hF (hP _ rfl)
            refine ⟨ρ', m', rds', buf', hq, run_step1 (fun g => ?_) r⟩
            have := step_write E pc o _ c0 hw (vals ρ l) (vals ρ s ++ T) hl' m rds g buf
            rw [e1] at this
            dsimp only at this
            rw [e2] at this
            rw [show vals ρ (l ++ s) ++ T = vals ρ l ++ (vals ρ s ++ T) by simp only [vals, List.map_append, List.append_assoc]]
            exact this
          · cases h

set_option linter.unusedSimpArgs false

/-- Plays a literal list of events: the values are put in their places, the tests are decided with the given facts. -/
macro "play" "[" ls:Lean.Parser.Tactic.simpLemma,* "]" : tactic => `(tactic|
  simp only [Play, wside, wmem, vals, List.map_cons, List.map_nil, Sl.val, upd, pv, forall_eq, Nat.reduceEqDiff,
    if_true, if_false, cond_true, cond_false, and_self, and_true, true_and, Nat.reduceAdd, ne_eq, not_false_eq_true,
    not_true_eq_false, Nat.reduceLT, Nat.one_ne_zero, Nat.zero_ne_one, reduceIte, reduceCtorEq,
    exists_eq_left, Option.some.injEq, Nat.succ_ne_self, false_implies, implies_true, List.length_nil, $ls,*])

end MLDSA.KS.H4.Sim
