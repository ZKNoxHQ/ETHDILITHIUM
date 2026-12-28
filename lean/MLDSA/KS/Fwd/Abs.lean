/- SPDX-License-Identifier: MIT
   A verified abstract interpreter for the forward NTT kernels.

   The kernels are straight-line code on words of four 64-bit lanes. Every
   word is either a constant or four integer lanes taken modulo 2^256, each
   lane an exact integer form over variables (Form). ADD, SUB and MUL by a
   constant act on the forms without any side condition. A phase
   extraction (AND with the high halves, MULMOD by q·2^192 modulo
   2^256 − 1, AND with the low halves) checks, from the intervals of the
   variables, that the result is exact, and binds a fresh variable to it:
   the canonical residue of the form's multiple of 1/q (Extract.lean).

   astep_sound: the abstract step simulates Evm.step. The valuation of the
   variables gives one integer per lane; each variable stays inside its
   interval and is congruent modulo q to its dense linear form over the
   pure inputs of its lane. -/
import MLDSA.KS.Fwd.Extract
import MLDSA.KS.Inv.Read
import MLDSA.KS.Evm

namespace MLDSA.KS.Fwd
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-- Multiplier of row 4 in the first pass. -/
def K0 : Nat := 0x92e0bb0900ca2087
/-- Added by the decoders to row 4 of the two first columns: K0·DELTA is 2^33 in every lane. -/
def DELTA : Nat := 0xc70639716326060cf3b00b13df378eca4cda4e10220992abf1094a6e00000000

theorem delta_mul : wmul K0 DELTA = ipk 8589934592 8589934592 8589934592 8589934592 := by decide

inductive AV where
  | const (v : Nat)
  | lin (f : Form)
  | linD (f : Form)
  | hi (f : Form)
  | rot (f : Form)
deriving DecidableEq, Repr

/-- Word of the four lanes of a form; ρ i is the valuation of lane i. -/
def lanesOf (ρ : Nat → Nat → Int) (f : Form) : Nat :=
  ipk (f.eval (ρ 0)) (f.eval (ρ 1)) (f.eval (ρ 2)) (f.eval (ρ 3))

def Rep (ρ : Nat → Nat → Int) (w : Nat) : AV → Prop
  | .const v => w = v ∧ v < 2^256
  | .lin f => w = lanesOf ρ f
  | .linD f => w = wadd (lanesOf ρ f) DELTA
  | .hi f => w = wand HI (lanesOf ρ f)
  | .rot f => w = wmulmod SC (wand HI (lanesOf ρ f)) MX

theorem ipk_lt (a0 a1 a2 a3 : Int) : ipk a0 a1 a2 a3 < 2^256 := by
  have h := ipk_cast a0 a1 a2 a3
  have hp : (0:Int) < 2^256 := by exact_mod_cast Nat.two_pow_pos 256
  have := Int.emod_lt_of_pos (a0 + 2^64*a1 + 2^128*a2 + 2^192*a3) hp
  have e : ((2^256 : Nat) : Int) = 2^256 := by norm_cast
  omega

theorem rep_lt (ρ : Nat → Nat → Int) (w : Nat) (a : AV) (h : Rep ρ w a) : w < 2^256 := by
  cases a with
  | const v => rw [h.1]; exact h.2
  | lin f => rw [h]; exact ipk_lt ..
  | linD f => rw [h]; unfold wadd W; exact Nat.mod_lt _ (by decide)
  | hi f =>
    rw [h]; unfold wand
    exact Nat.lt_of_le_of_lt Nat.and_le_right (ipk_lt ..)
  | rot f =>
    rw [h]; unfold wmulmod MX
    rw [if_neg (by decide)]
    exact Nat.lt_trans (Nat.mod_lt _ (by decide)) (by decide)

def scopedAV (n : Nat) : AV → Bool
  | .const _ => true
  | .lin f => scopedT n f.t
  | .linD f => scopedT n f.t
  | .hi f => scopedT n f.t
  | .rot f => scopedT n f.t

theorem lanes_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (f : Form) (hs : scopedT n f.t = true)
    (h : ∀ i k, k < n → ρ' i k = ρ i k) : lanesOf ρ' f = lanesOf ρ f := by
  unfold lanesOf Form.eval
  rw [evT_ext (ρ 0) (ρ' 0) n f.t hs (h 0), evT_ext (ρ 1) (ρ' 1) n f.t hs (h 1),
    evT_ext (ρ 2) (ρ' 2) n f.t hs (h 2), evT_ext (ρ 3) (ρ' 3) n f.t hs (h 3)]

theorem rep_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (w : Nat) (a : AV) (hs : scopedAV n a = true)
    (h : ∀ i k, k < n → ρ' i k = ρ i k) (hr : Rep ρ w a) : Rep ρ' w a := by
  cases a with
  | const v => exact hr
  | lin f => show w = lanesOf ρ' f; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | linD f => show w = wadd (lanesOf ρ' f) DELTA; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | hi f => show w = wand HI (lanesOf ρ' f); rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | rot f => show w = wmulmod SC (wand HI (lanesOf ρ' f)) MX; rw [lanes_ext ρ ρ' n f hs h]; exact hr

/-! Abstract states. -/

structure AS where
  vars : List Var
  stack : List AV
  mem : List (Nat × AV)

/-- Every form of the state mentions known variables only. -/
def scopedS (s : AS) : Bool :=
  s.stack.all (scopedAV s.vars.length) && s.mem.all fun p => scopedAV s.vars.length p.2

/-- The checks of an extraction: no lane leaves the exact window. -/
def extractOK (Γ : List Var) (f : Form) : Bool :=
  let P := iv Γ f
  let R := iv Γ (formR f)
  decide (0 ≤ R.1 + min P.1 0 / 18446744073709551615 * 8380417 - 4294967295 * 8380417) &&
  decide (R.2 + max P.2 0 / 18446744073709551615 * 8380417 < 18446744073709551616)

/-- The variable bound to an extraction: a canonical residue. -/
def newVar (Γ : List Var) (f : Form) : Var :=
  let m := meanP Γ (formA f).t
  ⟨0, 8380416, m.1, m.2.1, (m.2.2 + (formA f).c) % 8380417⟩

def extract (s : AS) (f : Form) (st : List AV) : Option AS :=
  if scopedS s && scopedT s.vars.length f.t && extractOK s.vars f then
    some ⟨s.vars ++ [newVar s.vars f], .lin ⟨0, [(s.vars.length, 1)]⟩ :: st, s.mem⟩
  else none

def astep (s : AS) : Op → Option AS
  | .push _ v => if v < 2^256 then some ⟨s.vars, .const v :: s.stack, s.mem⟩ else none
  | .dup k =>
    if 1 ≤ k ∧ k ≤ 16 then
      match s.stack[k-1]? with
      | some v => some ⟨s.vars, v :: s.stack, s.mem⟩
      | none => none
    else none
  | .swap k =>
    if 1 ≤ k ∧ k ≤ 16 then
      match s.stack, s.stack[k]? with
      | a :: rest, some b => some ⟨s.vars, b :: rest.set (k-1) a, s.mem⟩
      | _, _ => none
    else none
  | .add =>
    match s.stack with
    | .lin f :: .lin g :: st => some ⟨s.vars, .lin (f.add g) :: st, s.mem⟩
    | _ => none
  | .sub =>
    match s.stack with
    | .lin f :: .lin g :: st => some ⟨s.vars, .lin (f.sub g) :: st, s.mem⟩
    | _ => none
  | .mul =>
    match s.stack with
    | .const c :: .lin f :: st => some ⟨s.vars, .lin (f.scale c) :: st, s.mem⟩
    | .lin f :: .const c :: st => some ⟨s.vars, .lin (f.scale c) :: st, s.mem⟩
    | .const c :: .linD f :: st =>
      if c = K0 then some ⟨s.vars, .lin ((f.scale K0).addc 8589934592) :: st, s.mem⟩ else none
    | .linD f :: .const c :: st =>
      if c = K0 then some ⟨s.vars, .lin ((f.scale K0).addc 8589934592) :: st, s.mem⟩ else none
    | _ => none
  | .and =>
    match s.stack with
    | .lin f :: .const m :: st => if m = HI then some ⟨s.vars, .hi f :: st, s.mem⟩ else none
    | .const m :: .lin f :: st => if m = HI then some ⟨s.vars, .hi f :: st, s.mem⟩ else none
    | .rot f :: .const m :: st => if m = LO then extract s f st else none
    | .const m :: .rot f :: st => if m = LO then extract s f st else none
    | _ => none
  | .mulmod =>
    match s.stack with
    | .hi f :: .const c :: .const n :: st =>
      if c = SC ∧ n = MX then some ⟨s.vars, .rot f :: st, s.mem⟩ else none
    | .const c :: .hi f :: .const n :: st =>
      if c = SC ∧ n = MX then some ⟨s.vars, .rot f :: st, s.mem⟩ else none
    | _ => none
  | .mload =>
    match s.stack with
    | .const a :: st =>
      if a % 32 = 0 then
        match s.mem.lookup a with
        | some v => some ⟨s.vars, v :: st, s.mem⟩
        | none => none
      else none
    | _ => none
  | .mstore =>
    match s.stack with
    | .const a :: v :: st => if a % 32 = 0 then some ⟨s.vars, st, (a, v) :: s.mem⟩ else none
    | _ => none
  | _ => none

def arun : AS → List Op → Option AS
  | s, [] => some s
  | s, op :: P =>
    match astep s op with
    | some s' => arun s' P
    | none => none

/-! Simulation. -/

/-- Variable k in every lane: inside its interval and congruent to its meaning. -/
def VOK (x ρ : Nat → Nat → Int) (k : Nat) (v : Var) : Prop :=
  ∀ i, i < 4 → v.lo ≤ ρ i k ∧ ρ i k ≤ v.hi ∧ Means v.m v.mb (x i) (ρ i k - v.mc)

def Valid (x ρ : Nat → Nat → Int) (Γ : List Var) : Prop := ∀ k (h : k < Γ.length), VOK x ρ k Γ[k]

def RepL (ρ : Nat → Nat → Int) : List AV → List Nat → Prop
  | [], [] => True
  | a :: as, w :: ws => Rep ρ w a ∧ RepL ρ as ws
  | _, _ => False

theorem RepL_length (ρ : Nat → Nat → Int) : ∀ (as : List AV) (ws : List Nat), RepL ρ as ws → as.length = ws.length
  | [], [], _ => rfl
  | _ :: as, _ :: ws, h => by simp [RepL_length ρ as ws h.2]
  | [], _ :: _, h => h.elim
  | _ :: _, [], h => h.elim

theorem RepL_get (ρ : Nat → Nat → Int) : ∀ (as : List AV) (ws : List Nat), RepL ρ as ws → ∀ i (h1 : i < as.length)
    (h2 : i < ws.length), Rep ρ ws[i] as[i]
  | [], [], _, i, h1, _ => by simp at h1
  | a :: as, w :: ws, h, 0, _, _ => h.1
  | a :: as, w :: ws, h, i+1, h1, h2 => RepL_get ρ as ws h.2 i (by simpa using h1) (by simpa using h2)
  | [], _ :: _, h, _, _, _ => h.elim
  | _ :: _, [], h, _, _, _ => h.elim

theorem RepL_set (ρ : Nat → Nat → Int) : ∀ (as : List AV) (ws : List Nat), RepL ρ as ws → ∀ i a w, Rep ρ w a →
    RepL ρ (as.set i a) (ws.set i w)
  | [], [], _, _, _, _, _ => trivial
  | b :: as, y :: ws, h, 0, a, w, hw => ⟨hw, h.2⟩
  | b :: as, y :: ws, h, i+1, a, w, hw => ⟨h.1, RepL_set ρ as ws h.2 i a w hw⟩
  | [], _ :: _, h, _, _, _, _ => h.elim
  | _ :: _, [], h, _, _, _, _ => h.elim

theorem RepL_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (h : ∀ i k, k < n → ρ' i k = ρ i k) :
    ∀ (as : List AV) (ws : List Nat), as.all (scopedAV n) = true → RepL ρ as ws → RepL ρ' as ws
  | [], [], _, _ => trivial
  | a :: as, w :: ws, hs, hr => by
    simp only [List.all_cons, Bool.and_eq_true] at hs
    exact ⟨rep_ext ρ ρ' n w a hs.1 h hr.1, RepL_ext ρ ρ' n h as ws hs.2 hr.2⟩
  | [], _ :: _, _, hr => hr.elim
  | _ :: _, [], _, hr => hr.elim

structure Sim (x ρ : Nat → Nat → Int) (a : AS) (c : State) : Prop where
  valid : Valid x ρ a.vars
  stack : RepL ρ a.stack c.stack
  mem : ∀ addr av, a.mem.lookup addr = some av → addr % 32 = 0 ∧ Rep ρ (wordAt c.mem addr) av

theorem lookup_mem {α : Type} (a : Nat) (v : α) : ∀ (L : List (Nat × α)), L.lookup a = some v → (a, v) ∈ L
  | [], h => by simp [List.lookup] at h
  | (b, u) :: L, h => by
    by_cases hb : a = b
    · subst hb
      simp only [List.lookup, beq_self_eq_true] at h
      cases h; exact List.mem_cons_self
    · have : (a == b) = false := by simpa using hb
      simp only [List.lookup, this] at h
      exact List.mem_cons_of_mem _ (lookup_mem a v L h)

/-! The extraction. -/

theorem word_digits (W : Nat) (h : W < 2^256) :
    W = pk (W % 2^64) (W / 2^64 % 2^64) (W / 2^128 % 2^64) (W / 2^192 % 2^64) := by
  unfold pk; omega

theorem extract_sound (x ρ : Nat → Nat → Int) (Γ : List Var) (f : Form) (hv : Valid x ρ Γ)
    (hsc : scopedT Γ.length f.t = true) (hok : extractOK Γ f = true) :
    ∃ t0 t1 t2 t3 : Nat, rec (lanesOf ρ f) = pk t0 t1 t2 t3 ∧
      (t0 ≤ 8380416 ∧ (t0 : Int) % 8380417 = (formA f).eval (ρ 0) % 8380417) ∧
      (t1 ≤ 8380416 ∧ (t1 : Int) % 8380417 = (formA f).eval (ρ 1) % 8380417) ∧
      (t2 ≤ 8380416 ∧ (t2 : Int) % 8380417 = (formA f).eval (ρ 2) % 8380417) ∧
      (t3 ≤ 8380416 ∧ (t3 : Int) % 8380417 = (formA f).eval (ρ 3) % 8380417) := by
  unfold extractOK at hok
  simp only [Bool.and_eq_true, decide_eq_true_eq] at hok
  obtain ⟨h1, h2⟩ := hok
  have hb (i : Nat) (hi : i < 4) := iv_sound Γ (ρ i) f hsc (fun k hk => ⟨(hv k hk i hi).1, (hv k hk i hi).2.1⟩)
  have hr (i : Nat) (hi : i < 4) := iv_sound Γ (ρ i) (formR f) (scoped_map _ _ _ hsc)
    (fun k hk => ⟨(hv k hk i hi).1, (hv k hk i hi).2.1⟩)
  have hq (i : Nat) := split_eval f (ρ i)
  generalize hW : lanesOf ρ f = W
  have hWlt : W < 2^256 := by rw [← hW]; exact ipk_lt ..
  have hWc : (W : Int) = (f.eval (ρ 0) + B1 * f.eval (ρ 1) + B2 * f.eval (ρ 2) + B3 * f.eval (ρ 3)) % B4 := by
    rw [← hW]; exact ipk_cast ..
  have b0 := hb 0 (by decide); have b1 := hb 1 (by decide); have b2 := hb 2 (by decide)
  have b3 := hb 3 (by decide)
  have r0 := hr 0 (by decide); have r1 := hr 1 (by decide); have r2 := hr 2 (by decide)
  have r3 := hr 3 (by decide)
  generalize (iv Γ f).1 = lo at *
  generalize (iv Γ f).2 = hi at *
  generalize (iv Γ (formR f)).1 = rlo at *
  generalize (iv Γ (formR f)).2 = rhi at *
  have e0 := ext0 W _ _ _ _ _ _ lo hi hWc (hq 0) (by omega) (by omega)
  have e1 := ext1 W _ _ _ _ _ _ lo hi hWc b0 (hq 1) (by omega) (by omega)
  have e2 := ext2 W _ _ _ _ _ _ lo hi hWc b0 b1 (hq 2) (by omega) (by omega)
  have e3 := ext3 W _ _ _ _ _ _ lo hi hWc b0 b1 b2 (hq 3) (by omega) (by omega)
  generalize hd0 : W % 2^64 = d0 at e0
  generalize hd1 : W / 2^64 % 2^64 = d1 at e1
  generalize hd2 : W / 2^128 % 2^64 = d2 at e2
  generalize hd3 : W / 2^192 % 2^64 = d3 at e3
  have p64 : 0 < 2^64 := Nat.two_pow_pos 64
  have hd : W = pk d0 d1 d2 d3 := by rw [← hd0, ← hd1, ← hd2, ← hd3]; exact word_digits W hWlt
  have hrec := rec_pk d0 d1 d2 d3 (by rw [← hd0]; exact Nat.mod_lt _ p64) (by rw [← hd1]; exact Nat.mod_lt _ p64)
    (by rw [← hd2]; exact Nat.mod_lt _ p64) (by rw [← hd3]; exact Nat.mod_lt _ p64)
  rw [← hd] at hrec
  exact ⟨tOf d0, tOf d1, tOf d2, tOf d3, hrec, ⟨e0.2, e0.1⟩, ⟨e1.2, e1.1⟩, ⟨e2.2, e2.1⟩, ⟨e3.2, e3.1⟩⟩

/-- Lane i of four extracted values. -/
def tsel (t0 t1 t2 t3 : Nat) (i : Nat) : Int :=
  if i = 0 then (t0 : Int) else if i = 1 then (t1 : Int) else if i = 2 then (t2 : Int) else (t3 : Int)

theorem extract_sim (x ρ : Nat → Nat → Int) (s : AS) (f : Form) (st : List AV) (s' : AS) (ws : List Nat)
    (cm : Nat → Nat) (hv : Valid x ρ s.vars) (hst : RepL ρ st ws)
    (hsub : s.stack.all (scopedAV s.vars.length) = true → st.all (scopedAV s.vars.length) = true)
    (hm : ∀ addr av, s.mem.lookup addr = some av → addr % 32 = 0 ∧ Rep ρ (wordAt cm addr) av)
    (h : extract s f st = some s') :
    ∃ ρ', Sim x ρ' s' ⟨rec (lanesOf ρ f) :: ws, cm⟩ := by
  unfold extract at h
  split at h
  · rename_i hc
    cases h
    simp only [Bool.and_eq_true] at hc
    obtain ⟨⟨hss, hsf⟩, hok⟩ := hc
    unfold scopedS at hss
    simp only [Bool.and_eq_true] at hss
    obtain ⟨hsstk, hsmem⟩ := hss
    obtain ⟨t0, t1, t2, t3, hrec, h0, h1, h2, h3⟩ := extract_sound x ρ s.vars f hv hsf hok
    generalize hn : s.vars.length = n at *
    let ρ' : Nat → Nat → Int := fun i k => if k = n then tsel t0 t1 t2 t3 i else ρ i k
    have hold : ∀ i k, k < n → ρ' i k = ρ i k := by
      intro i k hk; show (if k = n then _ else _) = _; rw [if_neg (by omega)]
    have hnew : ∀ i, ρ' i n = tsel t0 t1 t2 t3 i := by
      intro i; show (if n = n then _ else _) = _; rw [if_pos rfl]
    refine ⟨ρ', ⟨?_, ⟨?_, RepL_ext ρ ρ' n hold st ws (hsub hsstk) hst⟩, ?_⟩⟩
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
    · -- the extracted word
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
    · -- memory
      intro addr av hl
      have hmem := lookup_mem addr av s.mem hl
      have hsc : scopedAV n av = true := by
        have := List.all_eq_true.mp hsmem (addr, av) hmem
        exact this
      exact ⟨(hm addr av hl).1, rep_ext ρ ρ' n _ av hsc hold (hm addr av hl).2⟩
  · cases h

theorem wmul_wadd (k a b : Nat) : wmul k (wadd a b) = wadd (wmul k a) (wmul k b) := by
  unfold wmul wadd
  rw [Nat.mul_mod, Nat.mod_mod, ← Nat.mul_mod, Nat.mul_add, Nat.add_mod]

theorem wmul_comm (a b : Nat) : wmul a b = wmul b a := by unfold wmul; rw [Nat.mul_comm]

theorem RepL_cons1 (ρ : Nat → Nat → Int) (a1 : AV) (st : List AV) (cst : List Nat)
    (h : RepL ρ (a1 :: st) cst) : ∃ w1 ws, cst = w1 :: ws ∧ Rep ρ w1 a1 ∧ RepL ρ st ws := by
  cases cst with
  | nil => exact h.elim
  | cons w1 ws => exact ⟨w1, ws, rfl, h.1, h.2⟩

theorem RepL_cons2 (ρ : Nat → Nat → Int) (a1 a2 : AV) (st : List AV) (cst : List Nat)
    (h : RepL ρ (a1 :: a2 :: st) cst) :
    ∃ w1 w2 ws, cst = w1 :: w2 :: ws ∧ Rep ρ w1 a1 ∧ Rep ρ w2 a2 ∧ RepL ρ st ws := by
  obtain ⟨w1, ws1, rfl, h1, hr⟩ := RepL_cons1 ρ a1 _ cst h
  obtain ⟨w2, ws, rfl, h2, hr2⟩ := RepL_cons1 ρ a2 _ ws1 hr
  exact ⟨w1, w2, ws, rfl, h1, h2, hr2⟩

theorem RepL_cons3 (ρ : Nat → Nat → Int) (a1 a2 a3 : AV) (st : List AV) (cst : List Nat)
    (h : RepL ρ (a1 :: a2 :: a3 :: st) cst) :
    ∃ w1 w2 w3 ws, cst = w1 :: w2 :: w3 :: ws ∧ Rep ρ w1 a1 ∧ Rep ρ w2 a2 ∧ Rep ρ w3 a3 ∧ RepL ρ st ws := by
  obtain ⟨w1, ws1, rfl, h1, hr⟩ := RepL_cons1 ρ a1 _ cst h
  obtain ⟨w2, w3, ws, rfl, h2, h3, hr2⟩ := RepL_cons2 ρ a2 a3 _ ws1 hr
  exact ⟨w1, w2, w3, ws, rfl, h1, h2, h3, hr2⟩

theorem lanes_add (ρ : Nat → Nat → Int) (f g : Form) :
    wadd (lanesOf ρ f) (lanesOf ρ g) = lanesOf ρ (f.add g) := by
  unfold lanesOf; rw [ipk_wadd]; simp only [eval_add]

theorem lanes_sub (ρ : Nat → Nat → Int) (f g : Form) :
    wsub (lanesOf ρ f) (lanesOf ρ g) = lanesOf ρ (f.sub g) := by
  unfold lanesOf; rw [ipk_wsub]; simp only [eval_sub]

theorem lanes_mul (ρ : Nat → Nat → Int) (c : Nat) (f : Form) :
    wmul c (lanesOf ρ f) = lanesOf ρ (f.scale c) := by
  unfold lanesOf; rw [ipk_wmul]; simp only [eval_scale]

theorem lanes_mulD (ρ : Nat → Nat → Int) (f : Form) :
    wmul K0 (wadd (lanesOf ρ f) DELTA) = lanesOf ρ ((f.scale K0).addc 8589934592) := by
  rw [wmul_wadd, delta_mul, lanes_mul]
  unfold lanesOf; rw [ipk_wadd]; simp only [eval_addc]

theorem astep_sound (x ρ : Nat → Nat → Int) (cd : Nat → UInt8) (a a' : AS) (c : State) (op : Op)
    (hs : Sim x ρ a c) (h : astep a op = some a') :
    ∃ ρ' c', step cd (.running c) op = .running c' ∧ Sim x ρ' a' c' := by
  obtain ⟨Γ, ast, am⟩ := a
  obtain ⟨cst, cm⟩ := c
  obtain ⟨hv, hst, hm⟩ := hs
  have hl := RepL_length ρ ast cst hst
  cases op with
  | push w v =>
    simp only [astep] at h
    split at h
    · rename_i hv2
      cases h
      exact ⟨ρ, ⟨v :: cst, cm⟩, rfl, ⟨hv, ⟨⟨rfl, hv2⟩, hst⟩, hm⟩⟩
    · cases h
  | dup k =>
    simp only [astep] at h
    split at h
    · rename_i hk
      split at h
      · rename_i v hav
        cases h
        have hi : k - 1 < ast.length := (List.getElem?_eq_some_iff.mp hav).1
        have hvv : ast[k-1] = v := (List.getElem?_eq_some_iff.mp hav).2
        refine ⟨ρ, ⟨cst[k-1]'(by omega) :: cst, cm⟩, ?_, ⟨hv, ⟨?_, hst⟩, hm⟩⟩
        · simp only [step]; rw [if_pos hk, List.getElem?_eq_getElem (by omega)]
        · rw [← hvv]; exact RepL_get ρ ast cst hst (k-1) hi (by omega)
      · cases h
    · cases h
  | swap k =>
    simp only [astep] at h
    split at h
    · rename_i hk
      split at h
      · rename_i a rest b hb
        cases h
        obtain ⟨w1, ws, rfl, h1, hr⟩ := RepL_cons1 ρ a rest cst hst
        have hi : k < (a :: rest).length := (List.getElem?_eq_some_iff.mp hb).1
        have hbv : (a :: rest)[k] = b := (List.getElem?_eq_some_iff.mp hb).2
        have hi2 : k < (w1 :: ws).length := by simp at hl hi ⊢; omega
        refine ⟨ρ, ⟨(w1 :: ws)[k] :: ws.set (k-1) w1, cm⟩, ?_, ⟨hv, ⟨?_, RepL_set ρ rest ws hr (k-1) a w1 h1⟩, hm⟩⟩
        · simp only [step]; rw [if_pos hk, List.getElem?_eq_getElem hi2]
        · rw [← hbv]; exact RepL_get ρ (a :: rest) (w1 :: ws) ⟨h1, hr⟩ k hi hi2
      · cases h
    · cases h
  | add =>
    simp only [astep] at h
    split at h
    · rename_i f g st
      cases h
      obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
      refine ⟨ρ, ⟨wadd w1 w2 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm⟩⟩
      show wadd w1 w2 = lanesOf ρ (f.add g)
      rw [show w1 = lanesOf ρ f from h1, show w2 = lanesOf ρ g from h2, lanes_add]
    · cases h
  | sub =>
    simp only [astep] at h
    split at h
    · rename_i f g st
      cases h
      obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
      refine ⟨ρ, ⟨wsub w1 w2 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm⟩⟩
      show wsub w1 w2 = lanesOf ρ (f.sub g)
      rw [show w1 = lanesOf ρ f from h1, show w2 = lanesOf ρ g from h2, lanes_sub]
    · cases h
  | mul =>
    simp only [astep] at h
    split at h
    · rename_i cc f st
      cases h
      obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
      refine ⟨ρ, ⟨wmul w1 w2 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm⟩⟩
      show wmul w1 w2 = lanesOf ρ (f.scale cc)
      rw [h1.1, show w2 = lanesOf ρ f from h2, lanes_mul]
    · rename_i f cc st
      cases h
      obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
      refine ⟨ρ, ⟨wmul w1 w2 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm⟩⟩
      show wmul w1 w2 = lanesOf ρ (f.scale cc)
      rw [h2.1, show w1 = lanesOf ρ f from h1, wmul_comm, lanes_mul]
    · rename_i cc f st
      split at h
      · rename_i hc
        cases h
        obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
        refine ⟨ρ, ⟨wmul w1 w2 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm⟩⟩
        show wmul w1 w2 = lanesOf ρ ((f.scale K0).addc 8589934592)
        rw [h1.1, hc, show w2 = wadd (lanesOf ρ f) DELTA from h2, lanes_mulD]
      · cases h
    · rename_i f cc st
      split at h
      · rename_i hc
        cases h
        obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
        refine ⟨ρ, ⟨wmul w1 w2 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm⟩⟩
        show wmul w1 w2 = lanesOf ρ ((f.scale K0).addc 8589934592)
        rw [h2.1, hc, show w1 = wadd (lanesOf ρ f) DELTA from h1, wmul_comm, lanes_mulD]
      · cases h
    · cases h
  | and =>
    simp only [astep] at h
    split at h
    · rename_i f m st
      split at h
      · rename_i hc
        cases h
        obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
        refine ⟨ρ, ⟨wand w1 w2 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm⟩⟩
        show wand w1 w2 = wand HI (lanesOf ρ f)
        rw [h2.1, hc, show w1 = lanesOf ρ f from h1, wand_HI]
      · cases h
    · rename_i m f st
      split at h
      · rename_i hc
        cases h
        obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
        refine ⟨ρ, ⟨wand w1 w2 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm⟩⟩
        show wand w1 w2 = wand HI (lanesOf ρ f)
        rw [h1.1, hc, show w2 = lanesOf ρ f from h2]
      · cases h
    · rename_i f m st
      split at h
      · rename_i hc
        obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
        obtain ⟨ρ', hsim⟩ := extract_sim x ρ ⟨Γ, .rot f :: .const m :: st, am⟩ f st a' ws cm hv hr
          (fun hh => by simp only [List.all_cons, Bool.and_eq_true] at hh; exact hh.2.2) hm h
        refine ⟨ρ', ⟨rec (lanesOf ρ f) :: ws, cm⟩, ?_, hsim⟩
        show Result.running ⟨wand w1 w2 :: ws, cm⟩ = _
        rw [h2.1, hc, show w1 = wmulmod SC (wand HI (lanesOf ρ f)) MX from h1, wand_LO, rec_fold]
      · cases h
    · rename_i m f st
      split at h
      · rename_i hc
        obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
        obtain ⟨ρ', hsim⟩ := extract_sim x ρ ⟨Γ, .const m :: .rot f :: st, am⟩ f st a' ws cm hv hr
          (fun hh => by simp only [List.all_cons, Bool.and_eq_true] at hh; exact hh.2.2) hm h
        refine ⟨ρ', ⟨rec (lanesOf ρ f) :: ws, cm⟩, ?_, hsim⟩
        show Result.running ⟨wand w1 w2 :: ws, cm⟩ = _
        rw [h1.1, hc, show w2 = wmulmod SC (wand HI (lanesOf ρ f)) MX from h2, rec_fold]
      · cases h
    · cases h
  | mulmod =>
    simp only [astep] at h
    split at h
    · rename_i f cc n st
      split at h
      · rename_i hc
        cases h
        obtain ⟨w1, w2, w3, ws, rfl, h1, h2, h3, hr⟩ := RepL_cons3 ρ _ _ _ st cst hst
        refine ⟨ρ, ⟨wmulmod w1 w2 w3 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm⟩⟩
        show wmulmod w1 w2 w3 = wmulmod SC (wand HI (lanesOf ρ f)) MX
        rw [h2.1, h3.1, hc.1, hc.2, show w1 = wand HI (lanesOf ρ f) from h1, wmulmod_SC]
      · cases h
    · rename_i cc f n st
      split at h
      · rename_i hc
        cases h
        obtain ⟨w1, w2, w3, ws, rfl, h1, h2, h3, hr⟩ := RepL_cons3 ρ _ _ _ st cst hst
        refine ⟨ρ, ⟨wmulmod w1 w2 w3 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm⟩⟩
        show wmulmod w1 w2 w3 = wmulmod SC (wand HI (lanesOf ρ f)) MX
        rw [h1.1, h3.1, hc.1, hc.2, show w2 = wand HI (lanesOf ρ f) from h2]
      · cases h
    · cases h
  | mload =>
    simp only [astep] at h
    split at h
    · rename_i ad st
      split at h
      · rename_i ha
        split at h
        · rename_i v hlk
          cases h
          obtain ⟨w1, ws, rfl, h1, hr⟩ := RepL_cons1 ρ _ st cst hst
          refine ⟨ρ, ⟨wordAt cm w1 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm⟩⟩
          rw [h1.1]
          exact (hm ad v hlk).2
        · cases h
      · cases h
    · cases h
  | mstore =>
    simp only [astep] at h
    split at h
    · rename_i ad v st
      split at h
      · rename_i ha
        cases h
        obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
        refine ⟨ρ, ⟨ws, mstore cm w1 w2⟩, rfl, ⟨hv, hr, ?_⟩⟩
        intro addr av hlk
        rw [h1.1]
        by_cases he : addr = ad
        · subst he
          simp only [List.lookup, beq_self_eq_true] at hlk
          cases hlk
          refine ⟨ha, ?_⟩
          rw [wordAt_mstore_same, Nat.mod_eq_of_lt (rep_lt ρ w2 _ h2)]
          exact h2
        · have hne : (addr == ad) = false := by simpa using he
          simp only [List.lookup, hne] at hlk
          have := hm addr av hlk
          refine ⟨this.1, ?_⟩
          rw [wordAt_mstore_aligned cm ad w2 addr (by omega), if_neg (fun e => he e.symm)]
          exact this.2
      · cases h
    · cases h
  | _ => simp [astep] at h

theorem arun_sound (x : Nat → Nat → Int) (cd : Nat → UInt8) (P : List Op) :
    ∀ (ρ : Nat → Nat → Int) (a a' : AS) (c : State), Sim x ρ a c → arun a P = some a' →
    ∃ ρ' c', run cd P (.running c) = .running c' ∧ Sim x ρ' a' c' := by
  induction P with
  | nil =>
    intro ρ a a' c hs h
    simp only [arun] at h
    cases h
    exact ⟨ρ, c, rfl, hs⟩
  | cons op P ih =>
    intro ρ a a' c hs h
    simp only [arun] at h
    split at h
    · rename_i s1 h1
      obtain ⟨ρ1, c1, hc1, hs1⟩ := astep_sound x ρ cd a s1 c op hs h1
      obtain ⟨ρ2, c2, hc2, hs2⟩ := ih ρ1 s1 a' c1 hs1 h
      refine ⟨ρ2, c2, ?_, hs2⟩
      show run cd P (step cd (.running c) op) = _
      rw [hc1]; exact hc2
    · cases h

end MLDSA.KS.Fwd
