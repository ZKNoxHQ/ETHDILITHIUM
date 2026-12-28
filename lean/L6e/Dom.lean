/- SPDX-License-Identifier: MIT
   L6e: the abstract domain of the interpreter for `nttFwWire` (Abs.lean), extending the one of the
   forward kernel (MLDSA.KS.Fwd.Abs, whose forms, intervals, meanings and phase extraction are reused).

   A stack or memory word is represented by an abstract value `AW`:
   * `const v`, `lin f`, `hi f`, `rot f`: as in Fwd (four integer lanes of one form f, the phase
     extraction in progress);
   * `sym b o`: the address β b + o, for a few symbolic bases (0: the polynomial of t1 in calldata,
     1: the destination in memory, 2: the loop counter; the others are opaque words of the caller);
   * `cdw o`, `cd5 o`, `cdm o`: CALLDATALOAD at β 0 + o, then SHR 216, then MUL by T1MUL (t1w);
   * `xr f`: XOR of the lanes of f with X13;
   * `ilin L`: an exact integer Σ_l 2^(64 l) (a_l f(lane l) + c_l);
   * `mulk L K`: the product modulo 2^256 of such an integer by the constant K;
   * `pk S`: a word of 32-bit slots, each zero or a residue (Σ_l e_l f(lane l) + ec) mod q.

   `RepW X ρ w a`: the concrete word w is represented by a, for the calldata and bases X and the
   valuation ρ of the variables (one integer per lane). -/
import L6e.Lanes

set_option autoImplicit false

namespace L6e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Wire MLDSA.KS.Fwd

/-- Four signed lanes a_l·f + c_l. -/
structure ILin where
  a0 : Int
  a1 : Int
  a2 : Int
  a3 : Int
  c0 : Int
  c1 : Int
  c2 : Int
  c3 : Int
  f : Form
deriving DecidableEq, Repr

def ILin.val (ρ : Nat → Nat → Int) (L : ILin) : Int :=
  (L.a0 * L.f.eval (ρ 0) + L.c0) + 2^64 * (L.a1 * L.f.eval (ρ 1) + L.c1) +
    2^128 * (L.a2 * L.f.eval (ρ 2) + L.c2) + 2^192 * (L.a3 * L.f.eval (ρ 3) + L.c3)

/-- A residue modulo q of a combination of the four lanes of a form. -/
structure Dot where
  e0 : Int
  e1 : Int
  e2 : Int
  e3 : Int
  ec : Int
  f : Form
deriving DecidableEq, Repr

def Dot.sum (ρ : Nat → Nat → Int) (d : Dot) : Int :=
  d.e0 * d.f.eval (ρ 0) + d.e1 * d.f.eval (ρ 1) + d.e2 * d.f.eval (ρ 2) + d.e3 * d.f.eval (ρ 3) + d.ec

def Dot.val (ρ : Nat → Nat → Int) (d : Dot) : Nat := (d.sum ρ % 8380417).toNat

inductive AW where
  | const (v : Nat)
  | lin (f : Form)
  | hi (f : Form)
  | rot (f : Form)
  | sym (b o : Nat)
  | cdw (o : Nat)
  | cd5 (o : Nat)
  | cdm (o : Nat)
  | xr (f : Form)
  | ilin (L : ILin)
  | mulk (L : ILin) (K : Nat)
  | pk (S : List (Option Dot))
deriving DecidableEq, Repr

/-- The calldata and the symbolic bases. -/
structure Cx where
  cd : Nat → UInt8
  β : Nat → Nat

def slotv (ρ : Nat → Nat → Int) : Option Dot → Nat
  | none => 0
  | some d => d.val ρ

def RepW (X : Cx) (ρ : Nat → Nat → Int) (w : Nat) : AW → Prop
  | .const v => w = v ∧ v < 2^256
  | .lin f => w = lanesOf ρ f
  | .hi f => w = wand HI (lanesOf ρ f)
  | .rot f => w = wmulmod SC (wand HI (lanesOf ρ f)) MX
  | .sym b o => w = X.β b + o ∧ w < 2^256
  | .cdw o => w = cdword X.cd (X.β 0 + o)
  | .cd5 o => w = wshr 216 (cdword X.cd (X.β 0 + o))
  | .cdm o => w = wmul (wshr 216 (cdword X.cd (X.β 0 + o))) T1MUL
  | .xr f => w = wxor (lanesOf ρ f) X13
  | .ilin L => (w : Int) = L.val ρ ∧ w < 2^256
  | .mulk L K => ∃ Wd : Nat, (Wd : Int) = L.val ρ ∧ w = wmul Wd K
  | .pk S => w = pkv (S.map (slotv ρ)) ∧ S.length ≤ 8

theorem dot_val_lt (ρ : Nat → Nat → Int) (d : Dot) : d.val ρ < 8380417 := by
  unfold Dot.val
  have h0 := Int.emod_nonneg (d.sum ρ) (show (8380417 : Int) ≠ 0 by decide)
  have h1 := Int.emod_lt_of_pos (d.sum ρ) (show (0 : Int) < 8380417 by decide)
  omega

theorem slotv_lt (ρ : Nat → Nat → Int) : ∀ s : Option Dot, slotv ρ s < 2^32
  | none => by simp [slotv]
  | some d => by have := dot_val_lt ρ d; simp only [slotv]; omega

theorem slots_lt (ρ : Nat → Nat → Int) (S : List (Option Dot)) : ∀ v ∈ S.map (slotv ρ), v < 2^32 := by
  intro v hv
  simp only [List.mem_map] at hv
  obtain ⟨s, _, rfl⟩ := hv
  exact slotv_lt ρ s

theorem wmul_lt (a b : Nat) : wmul a b < 2^256 := by unfold wmul W; exact Nat.mod_lt _ (by decide)

theorem repW_lt (X : Cx) (ρ : Nat → Nat → Int) (w : Nat) : ∀ a : AW, RepW X ρ w a → w < 2^256
  | .const v, h => by rw [h.1]; exact h.2
  | .lin f, h => by rw [show w = lanesOf ρ f from h]; exact Fwd.ipk_lt ..
  | .hi f, h => by
    rw [show w = wand HI (lanesOf ρ f) from h]; unfold wand
    exact Nat.lt_of_le_of_lt Nat.and_le_right (Fwd.ipk_lt ..)
  | .rot f, h => by
    rw [show w = wmulmod SC (wand HI (lanesOf ρ f)) MX from h]; unfold wmulmod MX
    rw [if_neg (by decide)]
    exact Nat.lt_trans (Nat.mod_lt _ (by decide)) (by decide)
  | .sym b o, h => h.2
  | .cdw o, h => by rw [show w = cdword X.cd (X.β 0 + o) from h]; exact cdword_lt' _ _
  | .cd5 o, h => by
    rw [show w = wshr 216 (cdword X.cd (X.β 0 + o)) from h]; unfold wshr
    rw [if_pos (by decide)]
    exact Nat.lt_of_le_of_lt (Nat.div_le_self _ _) (cdword_lt' _ _)
  | .cdm o, h => by rw [show w = wmul (wshr 216 (cdword X.cd (X.β 0 + o))) T1MUL from h]; exact wmul_lt _ _
  | .xr f, h => by
    rw [show w = wxor (lanesOf ρ f) X13 from h]; unfold wxor
    exact Nat.xor_lt_two_pow (Fwd.ipk_lt ..) (by decide)
  | .ilin L, h => h.2
  | .mulk L K, h => by obtain ⟨Wd, _, hw⟩ := h; rw [hw]; exact wmul_lt _ _
  | .pk S, h => by
    rw [h.1]
    have hb := pkv_lt _ (slots_lt ρ S)
    rw [List.length_map] at hb
    exact Nat.lt_of_lt_of_le hb (Nat.pow_le_pow_right (by decide) (by have := h.2; omega))

/-! ## Scope: the forms mention known variables only. -/

def scopedD (n : Nat) (d : Dot) : Bool := scopedT n d.f.t

def scopedAW (n : Nat) : AW → Bool
  | .lin f => scopedT n f.t
  | .hi f => scopedT n f.t
  | .rot f => scopedT n f.t
  | .xr f => scopedT n f.t
  | .ilin L => scopedT n L.f.t
  | .mulk L _ => scopedT n L.f.t
  | .pk S => S.all fun s => match s with
    | none => true
    | some d => scopedD n d
  | _ => true

theorem eval_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (f : Form) (hs : scopedT n f.t = true)
    (h : ∀ i k, k < n → ρ' i k = ρ i k) (i : Nat) : f.eval (ρ' i) = f.eval (ρ i) := by
  unfold Form.eval
  rw [evT_ext (ρ i) (ρ' i) n f.t hs (h i)]

theorem ilin_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (L : ILin) (hs : scopedT n L.f.t = true)
    (h : ∀ i k, k < n → ρ' i k = ρ i k) : L.val ρ' = L.val ρ := by
  unfold ILin.val
  rw [eval_ext ρ ρ' n L.f hs h 0, eval_ext ρ ρ' n L.f hs h 1, eval_ext ρ ρ' n L.f hs h 2,
    eval_ext ρ ρ' n L.f hs h 3]

theorem slots_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (h : ∀ i k, k < n → ρ' i k = ρ i k) :
    ∀ S : List (Option Dot), (S.all fun s => match s with
      | none => true
      | some d => scopedD n d) = true → S.map (slotv ρ') = S.map (slotv ρ)
  | [], _ => rfl
  | none :: S, hs => by
    simp only [List.all_cons, Bool.and_eq_true] at hs
    simp only [List.map_cons, slotv]
    rw [slots_ext ρ ρ' n h S hs.2]
  | some d :: S, hs => by
    simp only [List.all_cons, Bool.and_eq_true] at hs
    simp only [List.map_cons, slotv]
    rw [slots_ext ρ ρ' n h S hs.2]
    have hd : scopedT n d.f.t = true := hs.1
    unfold Dot.val Dot.sum
    rw [eval_ext ρ ρ' n d.f hd h 0, eval_ext ρ ρ' n d.f hd h 1, eval_ext ρ ρ' n d.f hd h 2,
      eval_ext ρ ρ' n d.f hd h 3]

theorem repW_ext (X : Cx) (ρ ρ' : Nat → Nat → Int) (n : Nat) (w : Nat) (a : AW) (hs : scopedAW n a = true)
    (h : ∀ i k, k < n → ρ' i k = ρ i k) (hr : RepW X ρ w a) : RepW X ρ' w a := by
  cases a with
  | const v => exact hr
  | lin f => show w = lanesOf ρ' f; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | hi f => show w = wand HI (lanesOf ρ' f); rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | rot f => show w = wmulmod SC (wand HI (lanesOf ρ' f)) MX; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | sym b o => exact hr
  | cdw o => exact hr
  | cd5 o => exact hr
  | cdm o => exact hr
  | xr f => show w = wxor (lanesOf ρ' f) X13; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | ilin L =>
    show (w : Int) = L.val ρ' ∧ w < 2^256
    rw [ilin_ext ρ ρ' n L hs h]; exact hr
  | mulk L K =>
    show ∃ Wd : Nat, (Wd : Int) = L.val ρ' ∧ w = wmul Wd K
    rw [ilin_ext ρ ρ' n L hs h]; exact hr
  | pk S =>
    show w = pkv (S.map (slotv ρ')) ∧ S.length ≤ 8
    rw [slots_ext ρ ρ' n h S hs]; exact hr

/-! ## Lists of represented words -/

def RepL (X : Cx) (ρ : Nat → Nat → Int) : List AW → List Nat → Prop
  | [], [] => True
  | a :: as, w :: ws => RepW X ρ w a ∧ RepL X ρ as ws
  | _, _ => False

theorem RepL_length (X : Cx) (ρ : Nat → Nat → Int) : ∀ (as : List AW) (ws : List Nat), RepL X ρ as ws →
    as.length = ws.length
  | [], [], _ => rfl
  | _ :: as, _ :: ws, h => by simp [RepL_length X ρ as ws h.2]
  | [], _ :: _, h => h.elim
  | _ :: _, [], h => h.elim

theorem RepL_get (X : Cx) (ρ : Nat → Nat → Int) : ∀ (as : List AW) (ws : List Nat), RepL X ρ as ws →
    ∀ i (h1 : i < as.length) (h2 : i < ws.length), RepW X ρ ws[i] as[i]
  | [], [], _, i, h1, _ => by simp at h1
  | a :: as, w :: ws, h, 0, _, _ => h.1
  | a :: as, w :: ws, h, i+1, h1, h2 => RepL_get X ρ as ws h.2 i (by simpa using h1) (by simpa using h2)
  | [], _ :: _, h, _, _, _ => h.elim
  | _ :: _, [], h, _, _, _ => h.elim

theorem RepL_set (X : Cx) (ρ : Nat → Nat → Int) : ∀ (as : List AW) (ws : List Nat), RepL X ρ as ws →
    ∀ i a w, RepW X ρ w a → RepL X ρ (as.set i a) (ws.set i w)
  | [], [], _, _, _, _, _ => trivial
  | b :: as, y :: ws, h, 0, a, w, hw => ⟨hw, h.2⟩
  | b :: as, y :: ws, h, i+1, a, w, hw => ⟨h.1, RepL_set X ρ as ws h.2 i a w hw⟩
  | [], _ :: _, h, _, _, _, _ => h.elim
  | _ :: _, [], h, _, _, _, _ => h.elim

theorem RepL_ext (X : Cx) (ρ ρ' : Nat → Nat → Int) (n : Nat) (h : ∀ i k, k < n → ρ' i k = ρ i k) :
    ∀ (as : List AW) (ws : List Nat), as.all (scopedAW n) = true → RepL X ρ as ws → RepL X ρ' as ws
  | [], [], _, _ => trivial
  | a :: as, w :: ws, hs, hr => by
    simp only [List.all_cons, Bool.and_eq_true] at hs
    exact ⟨repW_ext X ρ ρ' n w a hs.1 h hr.1, RepL_ext X ρ ρ' n h as ws hs.2 hr.2⟩
  | [], _ :: _, _, hr => hr.elim
  | _ :: _, [], _, hr => hr.elim

end L6e
