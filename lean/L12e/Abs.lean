/- SPDX-License-Identifier: MIT
   L12e: a verified abstract interpreter for the NTT body of the generic ML-DSA-65 forward kernel.

   It extends the interpreter of KS's forward body (MLDSA.KS.Fwd.Abs: words of four integer lanes, each an
   exact form over variables, and the phase extraction that binds a fresh variable to a canonical residue)
   with the last two stages of the generic kernel, which KS's kernel leaves to its terminal:
   * `mulk f K`: a word of four lanes times a 27-byte constant K, modulo 2^256 (MUL);
   * `dot d`: such a product modulo q, read as an exact residue Σ_l e_l · f(lane l) + ec modulo q when the lanes
     of f lie in [0, 2^64) and the product does not overflow (MOD, L6e's `wmul_exact`);
   * unaligned MSTOREs of these residues: the state keeps the list of all stores (`out`, last first) and the
     invariant that every byte whose last writer is a residue store holds the matching byte of the residue.

   `astep_sound`/`arun_sound`/`arunP_sound`: the abstract run simulates `MLDSA.KS.Evm.run`. -/
import MLDSA.KS.Fwd.Abs
import L6e.Ntt

set_option autoImplicit false

namespace L12e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Fwd
open L6e (Dot cpw wmul_exact)

inductive GV where
  | const (v : Nat)
  | lin (f : Form)
  | linD (f : Form)
  | hi (f : Form)
  | rot (f : Form)
  | mulk (f : Form) (K : Nat)
  | dot (d : Dot)
deriving DecidableEq, Repr

def Rep (ρ : Nat → Nat → Int) (w : Nat) : GV → Prop
  | .const v => w = v ∧ v < 2^256
  | .lin f => w = lanesOf ρ f
  | .linD f => w = wadd (lanesOf ρ f) DELTA
  | .hi f => w = wand HI (lanesOf ρ f)
  | .rot f => w = wmulmod SC (wand HI (lanesOf ρ f)) MX
  | .mulk f K => w = wmul (lanesOf ρ f) K
  | .dot d => w = d.val ρ

theorem rep_lt (ρ : Nat → Nat → Int) (w : Nat) (a : GV) (h : Rep ρ w a) : w < 2^256 := by
  cases a with
  | const v => rw [h.1]; exact h.2
  | lin f => rw [show w = lanesOf ρ f from h]; exact Fwd.ipk_lt ..
  | linD f => rw [show w = wadd (lanesOf ρ f) DELTA from h]; unfold wadd W; exact Nat.mod_lt _ (by decide)
  | hi f =>
    rw [show w = wand HI (lanesOf ρ f) from h]; unfold wand
    exact Nat.lt_of_le_of_lt Nat.and_le_right (Fwd.ipk_lt ..)
  | rot f =>
    rw [show w = wmulmod SC (wand HI (lanesOf ρ f)) MX from h]; unfold wmulmod MX
    rw [if_neg (by decide)]
    exact Nat.lt_trans (Nat.mod_lt _ (by decide)) (by decide)
  | mulk f K => rw [show w = wmul (lanesOf ρ f) K from h]; unfold wmul W; exact Nat.mod_lt _ (by decide)
  | dot d =>
    rw [show w = d.val ρ from h]
    exact Nat.lt_trans (L6e.dot_val_lt ρ d) (by decide)

def scopedG (n : Nat) : GV → Bool
  | .const _ => true
  | .lin f => scopedT n f.t
  | .linD f => scopedT n f.t
  | .hi f => scopedT n f.t
  | .rot f => scopedT n f.t
  | .mulk f _ => scopedT n f.t
  | .dot d => scopedT n d.f.t

theorem dotval_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (d : Dot) (hs : scopedT n d.f.t = true)
    (h : ∀ i k, k < n → ρ' i k = ρ i k) : d.val ρ' = d.val ρ := by
  unfold Dot.val Dot.sum
  rw [L6e.eval_ext ρ ρ' n d.f hs h 0, L6e.eval_ext ρ ρ' n d.f hs h 1, L6e.eval_ext ρ ρ' n d.f hs h 2,
    L6e.eval_ext ρ ρ' n d.f hs h 3]

theorem rep_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (w : Nat) (a : GV) (hs : scopedG n a = true)
    (h : ∀ i k, k < n → ρ' i k = ρ i k) (hr : Rep ρ w a) : Rep ρ' w a := by
  cases a with
  | const v => exact hr
  | lin f => show w = lanesOf ρ' f; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | linD f => show w = wadd (lanesOf ρ' f) DELTA; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | hi f => show w = wand HI (lanesOf ρ' f); rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | rot f => show w = wmulmod SC (wand HI (lanesOf ρ' f)) MX; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | mulk f K => show w = wmul (lanesOf ρ' f) K; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | dot d => show w = d.val ρ'; rw [dotval_ext ρ ρ' n d hs h]; exact hr

/-! ## Lists of represented words -/

def RepL (ρ : Nat → Nat → Int) : List GV → List Nat → Prop
  | [], [] => True
  | a :: as, w :: ws => Rep ρ w a ∧ RepL ρ as ws
  | _, _ => False

theorem RepL_length (ρ : Nat → Nat → Int) : ∀ (as : List GV) (ws : List Nat), RepL ρ as ws → as.length = ws.length
  | [], [], _ => rfl
  | _ :: as, _ :: ws, h => by simp [RepL_length ρ as ws h.2]
  | [], _ :: _, h => h.elim
  | _ :: _, [], h => h.elim

theorem RepL_get (ρ : Nat → Nat → Int) : ∀ (as : List GV) (ws : List Nat), RepL ρ as ws → ∀ i (h1 : i < as.length)
    (h2 : i < ws.length), Rep ρ ws[i] as[i]
  | [], [], _, i, h1, _ => by simp at h1
  | a :: as, w :: ws, h, 0, _, _ => h.1
  | a :: as, w :: ws, h, i+1, h1, h2 => RepL_get ρ as ws h.2 i (by simpa using h1) (by simpa using h2)
  | [], _ :: _, h, _, _, _ => h.elim
  | _ :: _, [], h, _, _, _ => h.elim

theorem RepL_set (ρ : Nat → Nat → Int) : ∀ (as : List GV) (ws : List Nat), RepL ρ as ws → ∀ i a w, Rep ρ w a →
    RepL ρ (as.set i a) (ws.set i w)
  | [], [], _, _, _, _, _ => trivial
  | b :: as, y :: ws, h, 0, a, w, hw => ⟨hw, h.2⟩
  | b :: as, y :: ws, h, i+1, a, w, hw => ⟨h.1, RepL_set ρ as ws h.2 i a w hw⟩
  | [], _ :: _, h, _, _, _, _ => h.elim
  | _ :: _, [], h, _, _, _, _ => h.elim

theorem RepL_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (h : ∀ i k, k < n → ρ' i k = ρ i k) :
    ∀ (as : List GV) (ws : List Nat), as.all (scopedG n) = true → RepL ρ as ws → RepL ρ' as ws
  | [], [], _, _ => trivial
  | a :: as, w :: ws, hs, hr => by
    simp only [List.all_cons, Bool.and_eq_true] at hs
    exact ⟨rep_ext ρ ρ' n w a hs.1 h hr.1, RepL_ext ρ ρ' n h as ws hs.2 hr.2⟩
  | [], _ :: _, _, hr => hr.elim
  | _ :: _, [], _, hr => hr.elim

theorem RepL_cons1 (ρ : Nat → Nat → Int) (a1 : GV) (st : List GV) (cst : List Nat)
    (h : RepL ρ (a1 :: st) cst) : ∃ w1 ws, cst = w1 :: ws ∧ Rep ρ w1 a1 ∧ RepL ρ st ws := by
  cases cst with
  | nil => exact h.elim
  | cons w1 ws => exact ⟨w1, ws, rfl, h.1, h.2⟩

theorem RepL_cons2 (ρ : Nat → Nat → Int) (a1 a2 : GV) (st : List GV) (cst : List Nat)
    (h : RepL ρ (a1 :: a2 :: st) cst) :
    ∃ w1 w2 ws, cst = w1 :: w2 :: ws ∧ Rep ρ w1 a1 ∧ Rep ρ w2 a2 ∧ RepL ρ st ws := by
  obtain ⟨w1, ws1, rfl, h1, hr⟩ := RepL_cons1 ρ a1 _ cst h
  obtain ⟨w2, ws, rfl, h2, hr2⟩ := RepL_cons1 ρ a2 _ ws1 hr
  exact ⟨w1, w2, ws, rfl, h1, h2, hr2⟩

theorem RepL_cons3 (ρ : Nat → Nat → Int) (a1 a2 a3 : GV) (st : List GV) (cst : List Nat)
    (h : RepL ρ (a1 :: a2 :: a3 :: st) cst) :
    ∃ w1 w2 w3 ws, cst = w1 :: w2 :: w3 :: ws ∧ Rep ρ w1 a1 ∧ Rep ρ w2 a2 ∧ Rep ρ w3 a3 ∧ RepL ρ st ws := by
  obtain ⟨w1, ws1, rfl, h1, hr⟩ := RepL_cons1 ρ a1 _ cst h
  obtain ⟨w2, w3, ws, rfl, h2, h3, hr2⟩ := RepL_cons2 ρ a2 a3 _ ws1 hr
  exact ⟨w1, w2, w3, ws, rfl, h1, h2, h3, hr2⟩

/-! ## Binary instructions on values -/

def addG : GV → GV → Option GV
  | .lin f, .lin g => some (.lin (f.add g))
  | _, _ => none

def subG : GV → GV → Option GV
  | .lin f, .lin g => some (.lin (f.sub g))
  | _, _ => none

def mulC (c : Nat) (f : Form) : GV := if c < 2^192 then .lin (f.scale c) else .mulk f c

def mulG : GV → GV → Option GV
  | .const c, .lin f => some (mulC c f)
  | .lin f, .const c => some (mulC c f)
  | .const c, .linD f => if c = K0 then some (.lin ((f.scale K0).addc 8589934592)) else none
  | .linD f, .const c => if c = K0 then some (.lin ((f.scale K0).addc 8589934592)) else none
  | _, _ => none

def andG : GV → GV → Option GV
  | .lin f, .const m => if m = HI then some (.hi f) else none
  | .const m, .lin f => if m = HI then some (.hi f) else none
  | _, _ => none

/-- The product of lanes in [0, 2^64) by K does not overflow 2^256. -/
def dotOK (Γ : List Var) (f : Form) (K : Nat) : Bool :=
  scopedT Γ.length f.t && decide (0 ≤ (iv Γ f).1) && decide ((iv Γ f).2 < 2^64) &&
    L6e.dotOK Γ ⟨1, 1, 1, 1, 0, 0, 0, 0, f⟩ K

def modG (Γ : List Var) : GV → GV → Option GV
  | .mulk f K, .const m => if m = 8380417 && dotOK Γ f K then some (.dot (L6e.mkDot ⟨1, 1, 1, 1, 0, 0, 0, 0, f⟩ K))
    else none
  | _, _ => none

def mmG : GV → GV → GV → Option GV
  | .hi f, .const c, .const n => if c = SC ∧ n = MX then some (.rot f) else none
  | .const c, .hi f, .const n => if c = SC ∧ n = MX then some (.rot f) else none
  | _, _, _ => none

theorem addG_sound (ρ : Nat → Nat → Int) (a b r : GV) (wa wb : Nat) (h : addG a b = some r)
    (ha : Rep ρ wa a) (hb : Rep ρ wb b) : Rep ρ (wadd wa wb) r := by
  unfold addG at h
  split at h
  · cases h
    show wadd wa wb = lanesOf ρ _
    rw [show wa = lanesOf ρ _ from ha, show wb = lanesOf ρ _ from hb, lanes_add]
  · cases h

theorem subG_sound (ρ : Nat → Nat → Int) (a b r : GV) (wa wb : Nat) (h : subG a b = some r)
    (ha : Rep ρ wa a) (hb : Rep ρ wb b) : Rep ρ (wsub wa wb) r := by
  unfold subG at h
  split at h
  · cases h
    show wsub wa wb = lanesOf ρ _
    rw [show wa = lanesOf ρ _ from ha, show wb = lanesOf ρ _ from hb, lanes_sub]
  · cases h

theorem mulC_sound (ρ : Nat → Nat → Int) (c : Nat) (f : Form) : Rep ρ (wmul c (lanesOf ρ f)) (mulC c f) := by
  unfold mulC
  split
  · show wmul c (lanesOf ρ f) = lanesOf ρ _
    rw [lanes_mul]
  · show wmul c (lanesOf ρ f) = wmul (lanesOf ρ f) c
    rw [wmul_comm]

theorem mulG_sound (ρ : Nat → Nat → Int) (a b r : GV) (wa wb : Nat) (h : mulG a b = some r)
    (ha : Rep ρ wa a) (hb : Rep ρ wb b) : Rep ρ (wmul wa wb) r := by
  unfold mulG at h
  split at h
  · rename_i c f
    cases h
    rw [ha.1, show wb = lanesOf ρ f from hb]
    exact mulC_sound ρ c f
  · rename_i f c
    cases h
    rw [hb.1, show wa = lanesOf ρ f from ha, wmul_comm]
    exact mulC_sound ρ c f
  · rename_i c f
    split at h
    · rename_i hc
      cases h
      show wmul wa wb = lanesOf ρ _
      rw [ha.1, hc, show wb = wadd (lanesOf ρ f) DELTA from hb, lanes_mulD]
    · cases h
  · rename_i f c
    split at h
    · rename_i hc
      cases h
      show wmul wa wb = lanesOf ρ _
      rw [hb.1, hc, show wa = wadd (lanesOf ρ f) DELTA from ha, wmul_comm, lanes_mulD]
    · cases h
  · cases h

theorem andG_sound (ρ : Nat → Nat → Int) (a b r : GV) (wa wb : Nat) (h : andG a b = some r)
    (ha : Rep ρ wa a) (hb : Rep ρ wb b) : Rep ρ (wand wa wb) r := by
  unfold andG at h
  split at h
  · rename_i f m
    split at h
    · rename_i hc
      cases h
      show wand wa wb = wand HI (lanesOf ρ f)
      rw [hb.1, hc, show wa = lanesOf ρ f from ha, wand_HI]
    · cases h
  · rename_i m f
    split at h
    · rename_i hc
      cases h
      show wand wa wb = wand HI (lanesOf ρ f)
      rw [ha.1, hc, show wb = lanesOf ρ f from hb]
    · cases h
  · cases h

theorem modG_sound (x ρ : Nat → Nat → Int) (Γ : List Var) (hv : Valid x ρ Γ) (a b r : GV)
    (wa wb : Nat) (h : modG Γ a b = some r) (ha : Rep ρ wa a) (hb : Rep ρ wb b) :
    Rep ρ (wmod wa wb) r := by
  unfold modG at h
  split at h
  · rename_i f K m
    split at h
    · rename_i hc
      cases h
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
      obtain ⟨hm, hok⟩ := hc
      unfold dotOK at hok
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hok
      obtain ⟨⟨⟨hs, hl0⟩, hh0⟩, hdot⟩ := hok
      have hr : ∀ i, i < 4 → 0 ≤ f.eval (ρ i) ∧ f.eval (ρ i) < 2^64 := by
        intro i hi; have := L6e.lane_bounds x ρ Γ f hv hs i hi; omega
      have hrep : L6e.RepW ⟨fun _ => 0, fun _ => 0⟩ ρ wa (.mulk ⟨1, 1, 1, 1, 0, 0, 0, 0, f⟩ K) := by
        refine ⟨lanesOf ρ f, ?_, ha⟩
        rw [L6e.lanes_exact ρ f hr]
        unfold L6e.ILin.val
        simp only [Int.one_mul, Int.add_zero]
      have hq : L6e.RepW ⟨fun _ => 0, fun _ => 0⟩ ρ wb (.const 8380417) := by rw [hb.1, hm]; exact ⟨rfl, by decide⟩
      have := L6e.modA_sound ⟨fun _ => 0, fun _ => 0⟩ x ρ Γ hv _ _ _ wa wb
        (show L6e.modA Γ (.mulk ⟨1, 1, 1, 1, 0, 0, 0, 0, f⟩ K) (.const 8380417) = some _ by
          simp only [L6e.modA, hdot]; rfl) hrep hq
      obtain ⟨h1, _⟩ := this
      show wmod wa wb = _
      rw [h1]
      simp [L6e.slotv, L6e.pkv_one]
    · cases h
  · cases h

theorem mmG_sound (ρ : Nat → Nat → Int) (a b c r : GV) (wa wb wc : Nat) (h : mmG a b c = some r)
    (ha : Rep ρ wa a) (hb : Rep ρ wb b) (hc : Rep ρ wc c) : Rep ρ (wmulmod wa wb wc) r := by
  unfold mmG at h
  split at h
  · rename_i f cc n
    split at h
    · rename_i e
      cases h
      show wmulmod wa wb wc = _
      rw [show wa = wand HI (lanesOf ρ f) from ha, hb.1, hc.1, e.1, e.2, wmulmod_SC]
    · cases h
  · rename_i cc f n
    split at h
    · rename_i e
      cases h
      show wmulmod wa wb wc = _
      rw [show wb = wand HI (lanesOf ρ f) from hb, ha.1, hc.1, e.1, e.2]
    · cases h
  · cases h

/-! ## Abstract states -/

structure AS where
  vars : List Var
  stack : List GV
  mem : List (Nat × GV)
  out : List (Nat × Option Dot)
deriving DecidableEq

/-- The last store (first in the list) whose 32 bytes contain p. -/
def lastW : List (Nat × Option Dot) → Nat → Option (Nat × Option Dot)
  | [], _ => none
  | (a, od) :: L, p => if a ≤ p ∧ p < a + 32 then some (a, od) else lastW L p

def scopedO (n : Nat) : Option Dot → Bool
  | none => true
  | some d => scopedT n d.f.t

def scopedS (s : AS) : Bool :=
  s.stack.all (scopedG s.vars.length) && s.mem.all (fun p => scopedG s.vars.length p.2) &&
    s.out.all (fun p => scopedO s.vars.length p.2)

/-- The 32 bytes at a and at b are disjoint. -/
def disj (a b : Nat) : Bool := b + 32 ≤ a || a + 32 ≤ b

def extract (s : AS) (f : Form) (st : List GV) : Option AS :=
  if scopedS s && scopedT s.vars.length f.t && extractOK s.vars f then
    some ⟨s.vars ++ [newVar s.vars f], .lin ⟨0, [(s.vars.length, 1)]⟩ :: st, s.mem, s.out⟩
  else none

def isExt : GV → GV → Option Form
  | .rot f, .const m => if m = LO then some f else none
  | .const m, .rot f => if m = LO then some f else none
  | _, _ => none

def abin (Γ : List Var) : Op → GV → GV → Option GV
  | .add, a, b => addG a b
  | .sub, a, b => subG a b
  | .mul, a, b => mulG a b
  | .mod, a, b => modG Γ a b
  | .and, a, b => andG a b
  | _, _, _ => none

def binStep (s : AS) (op : Op) : Option AS :=
  match s.stack with
  | a :: b :: st =>
    match abin s.vars op a b with
    | some r => some ⟨s.vars, r :: st, s.mem, s.out⟩
    | none => none
  | _ => none

def astep (s : AS) : Op → Option AS
  | .push _ v => if v < 2^256 then some ⟨s.vars, .const v :: s.stack, s.mem, s.out⟩ else none
  | .dup k =>
    if 1 ≤ k ∧ k ≤ 16 then
      match s.stack[k-1]? with
      | some v => some ⟨s.vars, v :: s.stack, s.mem, s.out⟩
      | none => none
    else none
  | .swap k =>
    if 1 ≤ k ∧ k ≤ 16 then
      match s.stack, s.stack[k]? with
      | a :: rest, some b => some ⟨s.vars, b :: rest.set (k-1) a, s.mem, s.out⟩
      | _, _ => none
    else none
  | .and =>
    match s.stack with
    | a :: b :: st =>
      match isExt a b with
      | some f => extract s f st
      | none =>
        match andG a b with
        | some r => some ⟨s.vars, r :: st, s.mem, s.out⟩
        | none => none
    | _ => none
  | .mulmod =>
    match s.stack with
    | a :: b :: c :: st =>
      match mmG a b c with
      | some r => some ⟨s.vars, r :: st, s.mem, s.out⟩
      | none => none
    | _ => none
  | .mload =>
    match s.stack with
    | .const a :: st =>
      match s.mem.lookup a with
      | some v => some ⟨s.vars, v :: st, s.mem, s.out⟩
      | none => none
    | _ => none
  | .mstore =>
    match s.stack with
    | .const a :: .dot d :: st => some ⟨s.vars, st, s.mem.filter (fun p => disj a p.1), (a, some d) :: s.out⟩
    | .const a :: v :: st => some ⟨s.vars, st, (a, v) :: s.mem.filter (fun p => disj a p.1), (a, none) :: s.out⟩
    | _ => none
  | op => binStep s op

def arun : AS → List Op → Option AS
  | s, [] => some s
  | s, op :: P =>
    match astep s op with
    | some s' => arun s' P
    | none => none

def arunP : AS → List (List Op) → Option AS
  | s, [] => some s
  | s, P :: Ps =>
    match arun s P with
    | some s' => arunP s' Ps
    | none => none

/-! ## Simulation -/

structure Sim (x ρ : Nat → Nat → Int) (a : AS) (c : State) : Prop where
  valid : Valid x ρ a.vars
  stack : RepL ρ a.stack c.stack
  mem : ∀ addr av, a.mem.lookup addr = some av → Rep ρ (wordAt c.mem addr) av
  out : ∀ p ad d, lastW a.out p = some (ad, some d) → c.mem p = d.val ρ / 256 ^ (ad + 31 - p) % 256

theorem lookup_filter (P : Nat → Bool) (a : Nat) : ∀ (L : List (Nat × GV)),
    (L.filter (fun p => P p.1)).lookup a = if P a then L.lookup a else none
  | [] => by simp [List.lookup]
  | (b, v) :: L => by
    by_cases hb : a = b
    · subst hb
      by_cases hP : P a = true
      · simp [List.filter, hP, List.lookup]
      · simp only [Bool.not_eq_true] at hP
        simp only [List.filter, hP, lookup_filter P a L, List.lookup, beq_self_eq_true]
        simp
    · have hne : (a == b) = false := by simpa using hb
      by_cases hP : P b = true
      · simp only [List.filter, hP, List.lookup, hne, lookup_filter P a L]
      · simp only [Bool.not_eq_true] at hP
        simp only [List.filter, hP, List.lookup, hne, lookup_filter P a L]

theorem wordAt_congr' (M M' : Nat → Nat) (a : Nat) (h : ∀ j, j < 32 → M (a + j) = M' (a + j)) :
    wordAt M a = wordAt M' a := by
  unfold wordAt
  have key : ∀ (L : List Nat) (acc : Nat), (∀ i ∈ L, i < 32) →
      L.foldl (fun acc i => acc * 256 + M (a + i)) acc = L.foldl (fun acc i => acc * 256 + M' (a + i)) acc := by
    intro L
    induction L with
    | nil => intro acc _; rfl
    | cons j L ih =>
      intro acc hL
      simp only [List.foldl_cons]
      rw [h j (hL j List.mem_cons_self)]
      exact ih _ (fun i hi => hL i (List.mem_cons_of_mem _ hi))
  exact key _ 0 (fun i hi => List.mem_range.mp hi)

theorem wordAt_mstore_disj (m : Nat → Nat) (a v b : Nat) (h : disj a b = true) :
    wordAt (mstore m a v) b = wordAt m b := by
  apply wordAt_congr'
  intro j hj
  unfold mstore disj at *
  simp only [Bool.or_eq_true, decide_eq_true_eq] at h
  rw [if_neg (by omega)]

theorem lookup_mem' (a : Nat) (v : GV) : ∀ (L : List (Nat × GV)), L.lookup a = some v → (a, v) ∈ L :=
  lookup_mem a v

theorem lastW_mem : ∀ (L : List (Nat × Option Dot)) (p : Nat) (e : Nat × Option Dot), lastW L p = some e → e ∈ L
  | [], _, _, h => by simp [lastW] at h
  | (a, od) :: L, p, e, h => by
    unfold lastW at h
    split at h
    · cases h; exact List.mem_cons_self
    · exact List.mem_cons_of_mem _ (lastW_mem L p e h)

theorem lastW_win : ∀ (L : List (Nat × Option Dot)) (p a : Nat) (od : Option Dot), lastW L p = some (a, od) →
    a ≤ p ∧ p < a + 32
  | [], _, _, _, h => by simp [lastW] at h
  | (b, oe) :: L, p, a, od, h => by
    unfold lastW at h
    split at h
    · rename_i hw; cases h; exact hw
    · exact lastW_win L p a od h

/-! ## The extraction -/

theorem extract_sim (x ρ : Nat → Nat → Int) (s : AS) (f : Form) (st : List GV) (s' : AS) (ws : List Nat)
    (cm : Nat → Nat) (hv : Valid x ρ s.vars) (hst : RepL ρ st ws)
    (hsub : s.stack.all (scopedG s.vars.length) = true → st.all (scopedG s.vars.length) = true)
    (hm : ∀ addr av, s.mem.lookup addr = some av → Rep ρ (wordAt cm addr) av)
    (ho : ∀ p ad d, lastW s.out p = some (ad, some d) → cm p = d.val ρ / 256 ^ (ad + 31 - p) % 256)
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
    obtain ⟨⟨hsstk, hsmem⟩, hsout⟩ := hss
    obtain ⟨t0, t1, t2, t3, hrec, h0, h1, h2, h3⟩ := extract_sound x ρ s.vars f hv hsf hok
    generalize hn : s.vars.length = n at *
    let ρ' : Nat → Nat → Int := fun i k => if k = n then tsel t0 t1 t2 t3 i else ρ i k
    have hold : ∀ i k, k < n → ρ' i k = ρ i k := by
      intro i k hk; show (if k = n then _ else _) = _; rw [if_neg (by omega)]
    have hnew : ∀ i, ρ' i n = tsel t0 t1 t2 t3 i := by
      intro i; show (if n = n then _ else _) = _; rw [if_pos rfl]
    refine ⟨ρ', ⟨?_, ⟨?_, RepL_ext ρ ρ' n hold st ws (hsub hsstk) hst⟩, ?_, ?_⟩⟩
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
      have hsc : scopedG n av = true := List.all_eq_true.mp hsmem (addr, av) hmem
      exact rep_ext ρ ρ' n _ av hsc hold (hm addr av hl)
    · -- stores
      intro p ad d hl
      have hmem := lastW_mem s.out p _ hl
      have hsc : scopedO n (some d) = true := List.all_eq_true.mp hsout _ hmem
      show cm p = _
      rw [ho p ad d hl, dotval_ext ρ ρ' n d hsc hold]
  · cases h

theorem isExt_sound (ρ : Nat → Nat → Int) (a b : GV) (f : Form) (wa wb : Nat)
    (h : isExt a b = some f) (ha : Rep ρ wa a) (hb : Rep ρ wb b) :
    wand wa wb = rec (lanesOf ρ f) := by
  unfold isExt at h
  split at h
  · rename_i g m
    split at h
    · rename_i hm
      cases h
      rw [show wa = wmulmod SC (wand HI (lanesOf ρ f)) MX from ha, hb.1, hm, wand_LO, rec_fold]
    · cases h
  · rename_i m g
    split at h
    · rename_i hm
      cases h
      rw [show wb = wmulmod SC (wand HI (lanesOf ρ f)) MX from hb, ha.1, hm, rec_fold]
    · cases h
  · cases h

/-! ## The step -/

def isBin : Op → Bool
  | .add => true | .sub => true | .mul => true | .mod => true | .and => true
  | _ => false

def binSem : Op → Nat → Nat → Nat
  | .add => wadd | .sub => wsub | .mul => wmul | .mod => wmod | .and => wand
  | _ => fun _ _ => 0

theorem abin_sound (x ρ : Nat → Nat → Int) (Γ : List Var) (hv : Valid x ρ Γ) (op : Op) (a b r : GV)
    (wa wb : Nat) (h : abin Γ op a b = some r) (ha : Rep ρ wa a) (hb : Rep ρ wb b) :
    isBin op = true ∧ Rep ρ (binSem op wa wb) r := by
  cases op with
  | add => exact ⟨rfl, addG_sound ρ a b r wa wb h ha hb⟩
  | sub => exact ⟨rfl, subG_sound ρ a b r wa wb h ha hb⟩
  | mul => exact ⟨rfl, mulG_sound ρ a b r wa wb h ha hb⟩
  | mod => exact ⟨rfl, modG_sound x ρ Γ hv a b r wa wb h ha hb⟩
  | and => exact ⟨rfl, andG_sound ρ a b r wa wb h ha hb⟩
  | _ => simp [abin] at h

theorem step_bin (cd : Nat → UInt8) (op : Op) (hb : isBin op = true) (wa wb : Nat) (st : List Nat)
    (mem : Nat → Nat) : step cd (.running ⟨wa :: wb :: st, mem⟩) op = .running ⟨binSem op wa wb :: st, mem⟩ := by
  cases op <;> first | (simp [isBin] at hb; done) | rfl

theorem binStep_sound (x ρ : Nat → Nat → Int) (cd : Nat → UInt8) (Γ : List Var) (ast : List GV)
    (am : List (Nat × GV)) (ao : List (Nat × Option Dot)) (cst : List Nat) (cm : Nat → Nat) (a' : AS) (op : Op)
    (hv : Valid x ρ Γ) (hst : RepL ρ ast cst)
    (hm : ∀ addr av, am.lookup addr = some av → Rep ρ (wordAt cm addr) av)
    (ho : ∀ p ad d, lastW ao p = some (ad, some d) → cm p = d.val ρ / 256 ^ (ad + 31 - p) % 256)
    (h : binStep ⟨Γ, ast, am, ao⟩ op = some a') :
    ∃ ρ' c', step cd (.running ⟨cst, cm⟩) op = .running c' ∧ Sim x ρ' a' c' := by
  match ast, hst, h with
  | [], _, h => simp [binStep] at h
  | [_], _, h => simp [binStep] at h
  | a :: b :: st, hst, h =>
    simp only [binStep] at h
    match hab : abin Γ op a b, h with
    | some r, h =>
      cases h
      obtain ⟨w1, w2, ws, rfl, h1, h2, hr2⟩ := RepL_cons2 ρ _ _ st cst hst
      obtain ⟨hb, hrep⟩ := abin_sound x ρ Γ hv op a b r w1 w2 hab h1 h2
      exact ⟨ρ, ⟨binSem op w1 w2 :: ws, cm⟩, step_bin cd op hb w1 w2 ws cm, ⟨hv, ⟨hrep, hr2⟩, hm, ho⟩⟩
    | none, h => cases h

theorem astep_sound (x ρ : Nat → Nat → Int) (cd : Nat → UInt8) (a a' : AS) (c : State) (op : Op)
    (hs : Sim x ρ a c) (h : astep a op = some a') :
    ∃ ρ' c', step cd (.running c) op = .running c' ∧ Sim x ρ' a' c' := by
  obtain ⟨Γ, ast, am, ao⟩ := a
  obtain ⟨cst, cm⟩ := c
  obtain ⟨hv, hst, hm, ho⟩ := hs
  have hl := RepL_length ρ ast cst hst
  have hbin : ∀ (op : Op), astep ⟨Γ, ast, am, ao⟩ op = binStep ⟨Γ, ast, am, ao⟩ op →
      astep ⟨Γ, ast, am, ao⟩ op = some a' →
      ∃ ρ' c', step cd (.running ⟨cst, cm⟩) op = .running c' ∧ Sim x ρ' a' c' := by
    intro op e h
    rw [e] at h
    exact binStep_sound x ρ cd Γ ast am ao cst cm a' op hv hst hm ho h
  cases op with
  | push w v =>
    simp only [astep] at h
    split at h
    · rename_i hv2
      cases h
      exact ⟨ρ, ⟨v :: cst, cm⟩, rfl, ⟨hv, ⟨⟨rfl, hv2⟩, hst⟩, hm, ho⟩⟩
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
        refine ⟨ρ, ⟨cst[k-1]'(by omega) :: cst, cm⟩, ?_, ⟨hv, ⟨?_, hst⟩, hm, ho⟩⟩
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
        refine ⟨ρ, ⟨(w1 :: ws)[k] :: ws.set (k-1) w1, cm⟩, ?_,
          ⟨hv, ⟨?_, RepL_set ρ rest ws hr (k-1) a w1 h1⟩, hm, ho⟩⟩
        · simp only [step]; rw [if_pos hk, List.getElem?_eq_getElem hi2]
        · rw [← hbv]; exact RepL_get ρ (a :: rest) (w1 :: ws) ⟨h1, hr⟩ k hi hi2
      · cases h
    · cases h
  | add => exact hbin .add rfl h
  | sub => exact hbin .sub rfl h
  | mul => exact hbin .mul rfl h
  | mod => exact hbin .mod rfl h
  | and =>
    simp only [astep] at h
    split at h
    · rename_i a b st
      obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
      split at h
      · rename_i f hf
        obtain ⟨ρ', hsim⟩ := extract_sim x ρ ⟨Γ, a :: b :: st, am, ao⟩ f st a' ws cm hv hr
          (fun hh => by simp only [List.all_cons, Bool.and_eq_true] at hh; exact hh.2.2) hm ho h
        refine ⟨ρ', ⟨rec (lanesOf ρ f) :: ws, cm⟩, ?_, hsim⟩
        show Result.running ⟨wand w1 w2 :: ws, cm⟩ = _
        rw [isExt_sound ρ a b f w1 w2 hf h1 h2]
      · split at h
        · rename_i r hr2
          cases h
          exact ⟨ρ, ⟨wand w1 w2 :: ws, cm⟩, rfl, ⟨hv, ⟨andG_sound ρ a b r w1 w2 hr2 h1 h2, hr⟩, hm, ho⟩⟩
        · cases h
    · cases h
  | mulmod =>
    simp only [astep] at h
    split at h
    · rename_i a b cc st
      split at h
      · rename_i r hr2
        cases h
        obtain ⟨w1, w2, w3, ws, rfl, h1, h2, h3, hr⟩ := RepL_cons3 ρ _ _ _ st cst hst
        exact ⟨ρ, ⟨wmulmod w1 w2 w3 :: ws, cm⟩, rfl, ⟨hv, ⟨mmG_sound ρ a b cc r w1 w2 w3 hr2 h1 h2 h3, hr⟩, hm, ho⟩⟩
      · cases h
    · cases h
  | mload =>
    simp only [astep] at h
    split at h
    · rename_i ad st
      split at h
      · rename_i v hlk
        cases h
        obtain ⟨w1, ws, rfl, h1, hr⟩ := RepL_cons1 ρ _ st cst hst
        refine ⟨ρ, ⟨wordAt cm w1 :: ws, cm⟩, rfl, ⟨hv, ⟨?_, hr⟩, hm, ho⟩⟩
        rw [h1.1]
        exact hm ad v hlk
      · cases h
    · cases h
  | mstore =>
    simp only [astep] at h
    split at h
    · rename_i ad d st
      cases h
      obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
      refine ⟨ρ, ⟨ws, mstore cm w1 w2⟩, rfl, ⟨hv, hr, ?_, ?_⟩⟩
      · intro addr av hlk
        rw [lookup_filter (fun b => disj ad b) addr am] at hlk
        split at hlk
        · rename_i hd
          rw [h1.1, wordAt_mstore_disj cm ad w2 addr hd]
          exact hm addr av hlk
        · cases hlk
      · intro p a0 d0 hlw
        simp only [lastW] at hlw
        split at hlw
        · rename_i hw
          cases hlw
          rw [h1.1]
          show (if _ ≤ p ∧ p < _ + 32 then _ else _) = _
          rw [if_pos hw, show w2 = d.val ρ from h2]
        · rename_i hw
          rw [h1.1]
          show (if ad ≤ p ∧ p < ad + 32 then _ else _) = _
          rw [if_neg hw]
          exact ho p a0 d0 hlw
    · rename_i ad v st hnd
      cases h
      obtain ⟨w1, w2, ws, rfl, h1, h2, hr⟩ := RepL_cons2 ρ _ _ st cst hst
      refine ⟨ρ, ⟨ws, mstore cm w1 w2⟩, rfl, ⟨hv, hr, ?_, ?_⟩⟩
      · intro addr av hlk
        by_cases he : addr = ad
        · subst he
          simp only [List.lookup, beq_self_eq_true] at hlk
          cases hlk
          rw [h1.1, wordAt_mstore_same, Nat.mod_eq_of_lt (rep_lt ρ w2 _ h2)]
          exact h2
        · have hne : (addr == ad) = false := by simpa using he
          simp only [List.lookup, hne] at hlk
          rw [lookup_filter (fun b => disj ad b) addr am] at hlk
          split at hlk
          · rename_i hd
            rw [h1.1, wordAt_mstore_disj cm ad w2 addr hd]
            exact hm addr av hlk
          · cases hlk
      · intro p a0 d0 hlw
        simp only [lastW] at hlw
        split at hlw
        · cases hlw
        · rename_i hw
          rw [h1.1]
          show (if ad ≤ p ∧ p < ad + 32 then _ else _) = _
          rw [if_neg hw]
          exact ho p a0 d0 hlw
    · cases h
  | or => exact hbin .or rfl h
  | xor => exact hbin .xor rfl h
  | shl => exact hbin .shl rfl h
  | shr => exact hbin .shr rfl h
  | cdl => exact hbin .cdl rfl h
  | pop => exact hbin .pop rfl h
  | ret => exact hbin .ret rfl h
  | other b => exact hbin (.other b) rfl h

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

theorem arunP_sound (x : Nat → Nat → Int) (cd : Nat → UInt8) :
    ∀ (Ps : List (List Op)) (ρ : Nat → Nat → Int) (a a' : AS) (c : State), Sim x ρ a c →
    arunP a Ps = some a' → ∃ ρ' c', run cd Ps.flatten (.running c) = .running c' ∧ Sim x ρ' a' c'
  | [], ρ, a, a', c, hs, h => by
    simp only [arunP, Option.some.injEq] at h
    subst h
    exact ⟨ρ, c, rfl, hs⟩
  | P :: Ps, ρ, a, a', c, hs, h => by
    simp only [arunP] at h
    split at h
    · rename_i s' hP
      obtain ⟨ρ1, c1, r1, s1⟩ := arun_sound x cd P ρ a s' c hs hP
      obtain ⟨ρ2, c2, r2, s2⟩ := arunP_sound x cd Ps ρ1 s' a' c1 s1 h
      exact ⟨ρ2, c2, by rw [List.flatten_cons, run_append, r1, r2], s2⟩
    · cases h

end L12e
