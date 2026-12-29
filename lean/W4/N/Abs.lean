/- SPDX-License-Identifier: MIT
   W4: the abstract step of L6e/Abs.lean with the work area of the transform where this front end has it: in the area of
   A, [0x1de0, 0x25e0), below the destination of the polynomials of t1. The abstract words, their operations and their
   soundness are those of L6e; only the instructions that touch memory and the simulation of memory are stated again. -/
import L6e.Abs

set_option autoImplicit false

namespace W4.N
open L6e MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.Wire MLDSA.KS.Fwd

def BUF : Nat := 0x1de0
def LIM : Nat := 0x25e0

def InRegion (β1 y : Nat) : Prop := y < 64 ∨ (BUF ≤ y ∧ y < LIM) ∨ (β1 ≤ y ∧ y < β1 + SMAX)

structure Sim (X : Cx) (x ρ : Nat → Nat → Int) (mem0 : Nat → Nat) (rest : List Nat) (a : AT) (c : State) : Prop where
  env : Env X x ρ a.vars
  len : 64 ≤ a.vars.length
  lim : LIM ≤ X.β 1
  stack : ∃ ws, c.stack = ws ++ rest ∧ RepL X ρ a.stack ws
  cmem : ∀ addr av, a.cmem.lookup addr = some av → addr % 32 = 0 ∧ addr + 32 ≤ LIM ∧
    RepW X ρ (wordAt c.mem addr) av
  smem : ∀ o av, a.smem.lookup o = some av → o % 32 = 0 ∧ o + 32 ≤ SMAX ∧
    RepW X ρ (wordAt c.mem (X.β 1 + o)) av
  frame : ∀ y, ¬ InRegion (X.β 1) y → c.mem y = mem0 y

def astep (s : AT) : Op → Option AT
  | .push _ v => if v < 2^256 then some ⟨s.vars, .const v :: s.stack, s.cmem, s.smem⟩ else none
  | .dup k =>
    if 1 ≤ k ∧ k ≤ 16 then
      match s.stack[k-1]? with
      | some v => some ⟨s.vars, v :: s.stack, s.cmem, s.smem⟩
      | none => none
    else none
  | .swap k =>
    if 1 ≤ k ∧ k ≤ 16 then
      match s.stack, s.stack[k]? with
      | a :: rest, some b => some ⟨s.vars, b :: rest.set (k-1) a, s.cmem, s.smem⟩
      | _, _ => none
    else none
  | .pop =>
    match s.stack with
    | _ :: st => some ⟨s.vars, st, s.cmem, s.smem⟩
    | [] => none
  | .mulmod =>
    match s.stack with
    | a :: b :: c :: st =>
      match mmA a b c with
      | some r => some ⟨s.vars, r :: st, s.cmem, s.smem⟩
      | none => none
    | _ => none
  | .cdl =>
    match s.stack with
    | .sym b o :: st => if b = 0 then some ⟨s.vars, .cdw o :: st, s.cmem, s.smem⟩ else none
    | _ => none
  | .mload =>
    match s.stack with
    | .const a :: st =>
      if a % 32 = 0 then
        match s.cmem.lookup a with
        | some v => some ⟨s.vars, v :: st, s.cmem, s.smem⟩
        | none => none
      else none
    | _ => none
  | .mstore =>
    match s.stack with
    | .const a :: v :: st =>
      if a % 32 = 0 ∧ (a + 32 ≤ 64 ∨ (BUF ≤ a ∧ a + 32 ≤ LIM)) then
        some ⟨s.vars, st, (a, v) :: s.cmem, s.smem⟩
      else none
    | .sym b o :: v :: st =>
      if b = 1 ∧ o % 32 = 0 ∧ o + 32 ≤ SMAX then some ⟨s.vars, st, s.cmem, (o, v) :: s.smem⟩ else none
    | _ => none
  | .other b =>
    match s.stack with
    | .const x :: .const y :: st =>
      if b = 0x10 then some ⟨s.vars, .const (if x < y then 1 else 0) :: st, s.cmem, s.smem⟩
      else if b = 0x14 then some ⟨s.vars, .const (if x = y then 1 else 0) :: st, s.cmem, s.smem⟩
      else none
    | _ => none
  | .ret => none
  | op =>
    match s.stack with
    | a :: b :: st =>
      if op = .and then
        match isExt a b with
        | some f => extractT s f st
        | none => binStep s op a b st
      else binStep s op a b st
    | _ => none

def arun : AT → List Op → Option AT
  | s, [] => some s
  | s, op :: P =>
    match astep s op with
    | some s' => arun s' P
    | none => none

theorem sim_same_mem (X : Cx) (x ρ : Nat → Nat → Int) (mem0 : Nat → Nat) (rest : List Nat) (a : AT) (c : State)
    (hs : Sim X x ρ mem0 rest a c) (st' : List AW) (cst : List Nat)
    (hst : ∃ ws, cst = ws ++ rest ∧ RepL X ρ st' ws) :
    Sim X x ρ mem0 rest ⟨a.vars, st', a.cmem, a.smem⟩ ⟨cst, c.mem⟩ :=
  ⟨hs.env, hs.len, hs.lim, hst, hs.cmem, hs.smem, hs.frame⟩

theorem extract_simT (X : Cx) (x ρ : Nat → Nat → Int) (mem0 : Nat → Nat) (rest : List Nat) (s : AT) (f : Form) (a b : AW)
    (st : List AW) (s' : AT) (ws : List Nat) (cm : Nat → Nat) (cst : List Nat)
    (hs : Sim X x ρ mem0 rest s ⟨cst, cm⟩) (hstk : s.stack = a :: b :: st) (hst : RepL X ρ st ws)
    (h : extractT s f st = some s') :
    ∃ ρ', Sim X x ρ' mem0 rest s' ⟨rec (lanesOf ρ f) :: (ws ++ rest), cm⟩ := by
  unfold extractT at h
  split at h
  · rename_i hc
    cases h
    simp only [Bool.and_eq_true] at hc
    obtain ⟨⟨hss, hsf⟩, hok⟩ := hc
    unfold scopedAT at hss
    simp only [Bool.and_eq_true] at hss
    obtain ⟨⟨hsstk, hscm⟩, hssm⟩ := hss
    have hv := hs.env.valid
    obtain ⟨t0, t1, t2, t3, hrec, h0, h1, h2, h3⟩ := extract_sound x ρ s.vars f hv hsf hok
    have hlen := hs.len
    generalize hn : s.vars.length = n at *
    let ρ' : Nat → Nat → Int := fun i k => if k = n then tsel t0 t1 t2 t3 i else ρ i k
    have hold : ∀ i k, k < n → ρ' i k = ρ i k := by
      intro i k hk; show (if k = n then _ else _) = _; rw [if_neg (by omega)]
    have hnew : ∀ i, ρ' i n = tsel t0 t1 t2 t3 i := by
      intro i; show (if n = n then _ else _) = _; rw [if_pos rfl]
    have hsst : st.all (scopedAW n) = true := by
      rw [hstk] at hsstk
      simp only [List.all_cons, Bool.and_eq_true] at hsstk
      exact hsstk.2.2
    refine ⟨ρ', ⟨⟨?_, ?_, hs.env.bases⟩, ?_, hs.lim, ?_, ?_, ?_, hs.frame⟩⟩
    · -- variables
      intro k hk
      rw [List.length_append, List.length_singleton, hn] at hk
      by_cases hkn : k < n
      · have e : (s.vars ++ [newVar s.vars f])[k]'(by rw [List.length_append, List.length_singleton, hn]; exact hk) =
            s.vars[k]'(by omega) := List.getElem_append_left (by omega)
        rw [e]
        intro i hi
        rw [hold i k hkn]
        exact hv k (by omega) i hi
      · have hkn' : k = n := by omega
        subst hkn'
        have e : (s.vars ++ [newVar s.vars f])[k]'(by rw [List.length_append, List.length_singleton, hn]; exact hk) =
            newVar s.vars f := by
          rw [List.getElem_append_right (by omega)]
          simp [hn]
        rw [e]
        intro i hi
        rw [hnew i]
        have hmean := meanP_sound s.vars (ρ i) (x i) (formA f).t (by
            rw [hn]; exact scoped_map _ aOf f.t hsf) (fun k hk => (hv k hk i hi).2.2)
        have hev : (formA f).eval (ρ i) = (formA f).c + evT (ρ i) (formA f).t := rfl
        simp only [newVar]
        generalize (meanP s.vars (formA f).t).2.2 = M2 at hmean ⊢
        generalize evT (ρ i) (formA f).t = T at hmean hev
        generalize (formA f).c = c0 at hev ⊢
        rcases (show i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 by omega) with rfl | rfl | rfl | rfl
        · have e : tsel t0 t1 t2 t3 0 = (t0 : Int) := rfl
          rw [e]; rw [hev] at h0; exact ⟨by omega, by omega, hmean.congr (by omega)⟩
        · have e : tsel t0 t1 t2 t3 1 = (t1 : Int) := rfl
          rw [e]; rw [hev] at h1; exact ⟨by omega, by omega, hmean.congr (by omega)⟩
        · have e : tsel t0 t1 t2 t3 2 = (t2 : Int) := rfl
          rw [e]; rw [hev] at h2; exact ⟨by omega, by omega, hmean.congr (by omega)⟩
        · have e : tsel t0 t1 t2 t3 3 = (t3 : Int) := rfl
          rw [e]; rw [hev] at h3; exact ⟨by omega, by omega, hmean.congr (by omega)⟩
    · -- inputs
      intro k hk i hi
      rw [hold i k (by omega)]
      exact hs.env.inputs k hk i hi
    · show 64 ≤ (s.vars ++ [newVar s.vars f]).length
      rw [List.length_append]; omega
    · -- stack
      refine ⟨rec (lanesOf ρ f) :: ws, rfl, ⟨?_, RepL_ext X ρ ρ' n hold st ws hsst hst⟩⟩
      show rec (lanesOf ρ f) = lanesOf ρ' ⟨0, [(n, 1)]⟩
      rw [hrec, pk_ipk t0 t1 t2 t3 (by omega) (by omega) (by omega) (by omega)]
      unfold lanesOf Form.eval
      simp only [evT, hnew]
      have e0 : tsel t0 t1 t2 t3 0 = (t0 : Int) := rfl
      have e1 : tsel t0 t1 t2 t3 1 = (t1 : Int) := rfl
      have e2 : tsel t0 t1 t2 t3 2 = (t2 : Int) := rfl
      have e3 : tsel t0 t1 t2 t3 3 = (t3 : Int) := rfl
      rw [e0, e1, e2, e3]
      congr 1 <;> omega
    · intro addr av hl
      have hm := hs.cmem addr av hl
      have hsc : scopedAW n av = true := List.all_eq_true.mp hscm (addr, av) (lookup_mem' addr av _ hl)
      exact ⟨hm.1, hm.2.1, repW_ext X ρ ρ' n _ av hsc hold hm.2.2⟩
    · intro o av hl
      have hm := hs.smem o av hl
      have hsc : scopedAW n av = true := List.all_eq_true.mp hssm (o, av) (lookup_mem' o av _ hl)
      exact ⟨hm.1, hm.2.1, repW_ext X ρ ρ' n _ av hsc hold hm.2.2⟩
  · cases h

theorem binStep_sound (E : Env3) (X : Cx) (x ρ : Nat → Nat → Int) (mem0 : Nat → Nat) (rest : List Nat) (s s' : AT) (op : Op)
    (a b : AW) (st : List AW) (wa wb : Nat) (ws : List Nat) (cm : Nat → Nat)
    (hs : Sim X x ρ mem0 rest s ⟨wa :: wb :: (ws ++ rest), cm⟩) (ha : RepW X ρ wa a) (hb : RepW X ρ wb b)
    (hst : RepL X ρ st ws) (h : binStep s op a b st = some s') :
    ∃ c', Steps E ⟨wa :: wb :: (ws ++ rest), cm⟩ op c' ∧ Sim X x ρ mem0 rest s' c' := by
  unfold binStep at h
  split at h
  · rename_i r hr
    cases h
    obtain ⟨hbin, hrep⟩ := abin_sound X x ρ s.vars hs.env op a b r wa wb hr ha hb
    refine ⟨⟨binSem op wa wb :: (ws ++ rest), cm⟩, ?_, ?_⟩
    · apply steps_plain
      · intro bb e; subst e; simp [isBin] at hbin
      · intro e; subst e; simp [isBin] at hbin
      · exact step_bin _ op hbin wa wb _ cm
    · exact sim_same_mem X x ρ mem0 rest s _ hs _ _ ⟨binSem op wa wb :: ws, rfl, hrep, hst⟩
  · cases h

theorem astep_sound (E : Env3) (X : Cx) (hcd : E.toEnv.cd = X.cd) (x ρ : Nat → Nat → Int) (mem0 : Nat → Nat) (rest : List Nat)
    (a a' : AT) (c : State) (op : Op) (hs : Sim X x ρ mem0 rest a c) (h : astep a op = some a') :
    ∃ ρ' c', Steps E c op c' ∧ Sim X x ρ' mem0 rest a' c' := by
  obtain ⟨cst, cm⟩ := c
  obtain ⟨ws, hcs, hst⟩ := hs.stack
  have hl := RepL_length X ρ a.stack ws hst
  simp only [] at hcs
  subst hcs
  cases op with
  | push w v =>
    simp only [astep] at h
    split at h
    · rename_i hv2
      cases h
      refine ⟨ρ, ⟨v :: (ws ++ rest), cm⟩, steps_plain E _ _ _ (by simp) (by simp) rfl, ?_⟩
      exact sim_same_mem X x ρ mem0 rest a _ hs _ _ ⟨v :: ws, rfl, ⟨rfl, hv2⟩, hst⟩
    · cases h
  | dup k =>
    simp only [astep] at h
    split at h
    · rename_i hk
      split at h
      · rename_i v hav
        cases h
        have hi : k - 1 < a.stack.length := (List.getElem?_eq_some_iff.mp hav).1
        have hvv : a.stack[k-1] = v := (List.getElem?_eq_some_iff.mp hav).2
        refine ⟨ρ, ⟨ws[k-1]'(by omega) :: (ws ++ rest), cm⟩, steps_plain E _ _ _ (by simp) (by simp) ?_, ?_⟩
        · simp only [step]; rw [if_pos hk, getElem?_app _ _ _ (by omega)]
        · refine sim_same_mem X x ρ mem0 rest a _ hs _ _ ⟨ws[k-1]'(by omega) :: ws, rfl, ⟨?_, hst⟩⟩
          rw [← hvv]; exact RepL_get X ρ a.stack ws hst (k-1) hi (by omega)
      · cases h
    · cases h
  | swap k =>
    simp only [astep] at h
    split at h
    · rename_i hk
      split at h
      · rename_i a1 rst b heq hb
        cases h
        rw [heq] at hst hl hb
        obtain ⟨w1, ws1, rfl, h1, hr⟩ := RepL_cons1 X ρ a1 rst ws hst
        have hi : k < (a1 :: rst).length := (List.getElem?_eq_some_iff.mp hb).1
        have hbv : (a1 :: rst)[k] = b := (List.getElem?_eq_some_iff.mp hb).2
        have hl1 := RepL_length X ρ rst ws1 hr
        have hi2 : k < (w1 :: ws1).length := by simp at hi ⊢; omega
        refine ⟨ρ, ⟨(w1 :: ws1)[k] :: (ws1.set (k-1) w1 ++ rest), cm⟩, steps_plain E _ _ _ (by simp) (by simp) ?_, ?_⟩
        · simp only [step]
          rw [if_pos hk]
          have g : (w1 :: (ws1 ++ rest))[k]? = some ((w1 :: ws1)[k]) := by
            rw [← List.cons_append]; exact getElem?_app _ _ _ hi2
          simp only [List.cons_append] at g ⊢
          rw [g]
          dsimp only
          rw [set_app _ _ _ _ (by simp at hi; omega)]
        · refine sim_same_mem X x ρ mem0 rest a _ hs _ _ ⟨(w1 :: ws1)[k] :: ws1.set (k-1) w1, rfl, ⟨?_,
            RepL_set X ρ rst ws1 hr (k-1) a1 w1 h1⟩⟩
          rw [← hbv]; exact RepL_get X ρ (a1 :: rst) (w1 :: ws1) ⟨h1, hr⟩ k hi hi2
      · cases h
    · cases h
  | pop =>
    simp only [astep] at h
    split at h
    · rename_i a1 st heq
      cases h
      rw [heq] at hst
      obtain ⟨w1, ws1, rfl, _, hr⟩ := RepL_cons1 X ρ a1 st ws hst
      exact ⟨ρ, ⟨ws1 ++ rest, cm⟩, steps_plain E _ _ _ (by simp) (by simp) rfl,
        sim_same_mem X x ρ mem0 rest a _ hs _ _ ⟨ws1, rfl, hr⟩⟩
    · cases h
  | mulmod =>
    simp only [astep] at h
    split at h
    · rename_i a1 b1 c1 st heq
      split at h
      · rename_i r hr
        cases h
        rw [heq] at hst
        obtain ⟨w1, ws1, rfl, h1, hr1⟩ := RepL_cons1 X ρ a1 _ ws hst
        obtain ⟨w2, ws2, rfl, h2, hr2⟩ := RepL_cons1 X ρ b1 _ ws1 hr1
        obtain ⟨w3, ws3, rfl, h3, hr3⟩ := RepL_cons1 X ρ c1 _ ws2 hr2
        refine ⟨ρ, ⟨wmulmod w1 w2 w3 :: (ws3 ++ rest), cm⟩, steps_plain E _ _ _ (by simp) (by simp) rfl, ?_⟩
        exact sim_same_mem X x ρ mem0 rest a _ hs _ _
          ⟨wmulmod w1 w2 w3 :: ws3, rfl, mmA_sound X ρ a1 b1 c1 r w1 w2 w3 hr h1 h2 h3, hr3⟩
      · cases h
    · cases h
  | cdl =>
    simp only [astep] at h
    split at h
    · rename_i bb o st heq
      split at h
      · rename_i hb0
        cases h
        rw [heq] at hst
        obtain ⟨w1, ws1, rfl, h1, hr1⟩ := RepL_cons1 X ρ _ st ws hst
        refine ⟨ρ, ⟨cdword E.toEnv.cd w1 :: (ws1 ++ rest), cm⟩, steps_plain E _ _ _ (by simp) (by simp) rfl, ?_⟩
        refine sim_same_mem X x ρ mem0 rest a _ hs _ _ ⟨cdword E.toEnv.cd w1 :: ws1, rfl, ⟨?_, hr1⟩⟩
        show cdword E.toEnv.cd w1 = cdword X.cd (X.β 0 + o)
        rw [hcd, h1.1, hb0]
      · cases h
    · cases h
  | mload =>
    simp only [astep] at h
    split at h
    · rename_i ad st heq
      split at h
      · rename_i ha
        split at h
        · rename_i v hlk
          cases h
          rw [heq] at hst
          obtain ⟨w1, ws1, rfl, h1, hr1⟩ := RepL_cons1 X ρ _ st ws hst
          refine ⟨ρ, ⟨wordAt cm w1 :: (ws1 ++ rest), cm⟩, steps_plain E _ _ _ (by simp) (by simp) rfl, ?_⟩
          refine sim_same_mem X x ρ mem0 rest a _ hs _ _ ⟨wordAt cm w1 :: ws1, rfl, ⟨?_, hr1⟩⟩
          rw [h1.1]
          exact (hs.cmem ad v hlk).2.2
        · cases h
      · cases h
    · cases h
  | mstore =>
    simp only [astep] at h
    split at h
    · rename_i ad v st heq
      split at h
      · rename_i hc
        cases h
        rw [heq] at hst
        obtain ⟨w1, ws1, rfl, h1, hr1⟩ := RepL_cons1 X ρ _ _ ws hst
        obtain ⟨w2, ws2, rfl, h2, hr2⟩ := RepL_cons1 X ρ _ _ ws1 hr1
        rw [h1.1]
        have hw2 := repW_lt X ρ w2 v h2
        have hlim := hs.lim
        refine ⟨ρ, ⟨ws2 ++ rest, mstore cm ad w2⟩, steps_plain E _ _ _ (by simp) (by simp) rfl,
          ⟨hs.env, hs.len, hs.lim, ⟨ws2, rfl, hr2⟩, ?_, ?_, ?_⟩⟩
        · intro addr av hlk
          by_cases he : addr = ad
          · subst he
            rw [lookup_cons_same] at hlk
            cases hlk
            refine ⟨hc.1, by unfold LIM BUF at *; omega, ?_⟩
            rw [wordAt_mstore_same, Nat.mod_eq_of_lt hw2]
            exact h2
          · rw [lookup_cons_ne _ _ _ _ he] at hlk
            have := hs.cmem addr av hlk
            refine ⟨this.1, this.2.1, ?_⟩
            rw [wordAt_mstore_aligned cm ad w2 addr (by omega), if_neg (fun e => he e.symm)]
            exact this.2.2
        · intro o av hlk
          have := hs.smem o av hlk
          refine ⟨this.1, this.2.1, ?_⟩
          rw [rd_ne cm ad w2 _ (Or.inl (by unfold LIM BUF at *; omega))]
          exact this.2.2
        · intro y hy
          unfold mstore
          dsimp only
          rw [if_neg]
          · exact hs.frame y hy
          · intro hin
            apply hy
            unfold InRegion BUF LIM at *
            omega
      · cases h
    · rename_i bb o v st heq
      split at h
      · rename_i hc
        cases h
        rw [heq] at hst
        obtain ⟨w1, ws1, rfl, h1, hr1⟩ := RepL_cons1 X ρ _ _ ws hst
        obtain ⟨w2, ws2, rfl, h2, hr2⟩ := RepL_cons1 X ρ _ _ ws1 hr1
        obtain ⟨hb1, ho32, hoS⟩ := hc
        subst hb1
        rw [h1.1]
        have hw2 := repW_lt X ρ w2 v h2
        have hlim := hs.lim
        refine ⟨ρ, ⟨ws2 ++ rest, mstore cm (X.β 1 + o) w2⟩, steps_plain E _ _ _ (by simp) (by simp) rfl,
          ⟨hs.env, hs.len, hs.lim, ⟨ws2, rfl, hr2⟩, ?_, ?_, ?_⟩⟩
        · intro addr av hlk
          have := hs.cmem addr av hlk
          refine ⟨this.1, this.2.1, ?_⟩
          rw [rd_ne cm _ w2 _ (Or.inr (by unfold LIM at *; omega))]
          exact this.2.2
        · intro o' av hlk
          by_cases he : o' = o
          · subst he
            rw [lookup_cons_same] at hlk
            cases hlk
            refine ⟨ho32, hoS, ?_⟩
            rw [wordAt_mstore_same, Nat.mod_eq_of_lt hw2]
            exact h2
          · rw [lookup_cons_ne _ _ _ _ he] at hlk
            have := hs.smem o' av hlk
            refine ⟨this.1, this.2.1, ?_⟩
            rw [wordAt_mstore_aligned cm _ w2 _ (by omega), if_neg (by omega)]
            exact this.2.2
        · intro y hy
          unfold mstore
          dsimp only
          rw [if_neg]
          · exact hs.frame y hy
          · intro hin
            apply hy
            unfold InRegion SMAX at *
            omega
      · cases h
    · cases h
  | other bb =>
    simp only [astep] at h
    split at h
    · rename_i x1 y1 st heq
      rw [heq] at hst
      obtain ⟨w1, ws1, rfl, h1, hr1⟩ := RepL_cons1 X ρ _ _ ws hst
      obtain ⟨w2, ws2, rfl, h2, hr2⟩ := RepL_cons1 X ρ _ _ ws1 hr1
      rw [h1.1, h2.1]
      split at h
      · rename_i hb
        cases h
        subst hb
        refine ⟨ρ, ⟨(if x1 < y1 then 1 else 0) :: (ws2 ++ rest), cm⟩, ?_, ?_⟩
        · intro m; exact ⟨m, by simp only [step1, List.cons_append]; rw [ext1_lt]⟩
        · exact sim_same_mem X x ρ mem0 rest a _ hs _ _ ⟨_ :: ws2, rfl, ⟨rfl, by split <;> decide⟩, hr2⟩
      · split at h
        · rename_i _ hb
          cases h
          subst hb
          refine ⟨ρ, ⟨(if x1 = y1 then 1 else 0) :: (ws2 ++ rest), cm⟩, ?_, ?_⟩
          · intro m; exact ⟨m, by simp only [step1, List.cons_append]; rw [ext1_eq]⟩
          · exact sim_same_mem X x ρ mem0 rest a _ hs _ _ ⟨_ :: ws2, rfl, ⟨rfl, by split <;> decide⟩, hr2⟩
        · cases h
    · cases h
  | ret => simp [astep] at h
  | add | sub | mul | or | xor | shl | shr | mod =>
    simp only [astep, reduceCtorEq, ↓reduceIte] at h
    split at h
    · rename_i a1 b1 st heq
      rw [heq] at hst
      obtain ⟨w1, ws1, rfl, h1, hr1⟩ := RepL_cons1 X ρ _ _ ws hst
      obtain ⟨w2, ws2, rfl, h2, hr2⟩ := RepL_cons1 X ρ _ _ ws1 hr1
      have hs' : Sim X x ρ mem0 rest a ⟨w1 :: w2 :: (ws2 ++ rest), cm⟩ := by
        simpa using hs
      obtain ⟨c', h1', h2'⟩ := binStep_sound E X x ρ mem0 rest a a' _ a1 b1 st w1 w2 ws2 cm hs' h1 h2 hr2 h
      exact ⟨ρ, c', by simpa using h1', h2'⟩
    · cases h
  | and =>
    simp only [astep, ↓reduceIte] at h
    split at h
    · rename_i a1 b1 st heq
      rw [heq] at hst
      obtain ⟨w1, ws1, rfl, h1, hr1⟩ := RepL_cons1 X ρ _ _ ws hst
      obtain ⟨w2, ws2, rfl, h2, hr2⟩ := RepL_cons1 X ρ _ _ ws1 hr1
      have hs' : Sim X x ρ mem0 rest a ⟨w1 :: w2 :: (ws2 ++ rest), cm⟩ := by
        simpa using hs
      split at h
      · rename_i f hf
        have hstk : a.stack = a1 :: b1 :: st := heq
        obtain ⟨ρ', hsim⟩ := extract_simT X x ρ mem0 rest a f a1 b1 st a' ws2 cm _ hs
          hstk hr2 h
        refine ⟨ρ', ⟨rec (lanesOf ρ f) :: (ws2 ++ rest), cm⟩, ?_, hsim⟩
        apply steps_plain E _ _ _ (by simp) (by simp)
        show Result.running ⟨wand w1 w2 :: (ws2 ++ rest), cm⟩ = _
        rw [isExt_sound X ρ a1 b1 f w1 w2 hf h1 h2]
      · obtain ⟨c', h1', h2'⟩ := binStep_sound E X x ρ mem0 rest a a' _ a1 b1 st w1 w2 ws2 cm hs' h1 h2 hr2 h
        exact ⟨ρ, c', by simpa using h1', h2'⟩
    · cases h

/-- A straight-line segment: for every memory size, `run1` runs it. -/
theorem arun_sound (E : Env3) (X : Cx) (hcd : E.toEnv.cd = X.cd) (x : Nat → Nat → Int) (mem0 : Nat → Nat) (rest : List Nat)
    (P : List Op) : ∀ (ρ : Nat → Nat → Int) (a a' : AT) (c : State), Sim X x ρ mem0 rest a c → arun a P = some a' →
    ∃ ρ' c', (∀ m, ∃ m', run1 E P (.running c, m) = (.running c', m')) ∧ Sim X x ρ' mem0 rest a' c' := by
  induction P with
  | nil =>
    intro ρ a a' c hs h
    simp only [arun, Option.some.injEq] at h
    subst h
    exact ⟨ρ, c, fun m => ⟨m, rfl⟩, hs⟩
  | cons op P ih =>
    intro ρ a a' c hs h
    simp only [arun] at h
    split at h
    · rename_i s1 h1
      obtain ⟨ρ1, c1, hc1, hs1⟩ := astep_sound E X hcd x ρ mem0 rest a s1 c op hs h1
      obtain ⟨ρ2, c2, hc2, hs2⟩ := ih ρ1 s1 a' c1 hs1 h
      refine ⟨ρ2, c2, ?_, hs2⟩
      intro m
      obtain ⟨m1, e1⟩ := hc1 m
      obtain ⟨m2, e2⟩ := hc2 m1
      refine ⟨m2, ?_⟩
      show run1 E P (step1 E (.running c, m) op) = _
      rw [e1]; exact e2
    · cases h

end W4.N
