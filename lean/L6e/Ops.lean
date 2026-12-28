/- SPDX-License-Identifier: MIT
   L6e: the abstract binary instructions of the interpreter (ADD, SUB, MUL, AND, OR, XOR, SHL, SHR,
   MOD) and their soundness: if both operands are represented, so is the result of the EVM. -/
import L6e.Dom

set_option autoImplicit false

namespace L6e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Wire MLDSA.KS.Fwd

/-- The hypotheses on the valuation that the abstract instructions read: the intervals and meanings of
    the variables, the 64 input variables (the 10-bit fields of t1 times 2^13), small bases. -/
structure Env (X : Cx) (x ρ : Nat → Nat → Int) (Γ : List Var) : Prop where
  valid : Valid x ρ Γ
  inputs : ∀ n, n < 64 → ∀ i, i < 4 → ρ i n = ((8192 * fld (cdword X.cd (X.β 0 + 5 * n) / 2^216) i : Nat) : Int)
  bases : ∀ b, b < 3 → X.β b < 2^64

theorem lane_bounds (x ρ : Nat → Nat → Int) (Γ : List Var) (f : Form) (hv : Valid x ρ Γ)
    (hs : scopedT Γ.length f.t = true) (i : Nat) (hi : i < 4) :
    (iv Γ f).1 ≤ f.eval (ρ i) ∧ f.eval (ρ i) ≤ (iv Γ f).2 :=
  iv_sound Γ (ρ i) f hs (fun k hk => ⟨(hv k hk i hi).1, (hv k hk i hi).2.1⟩)

theorem lanes_exact (ρ : Nat → Nat → Int) (f : Form)
    (h : ∀ i, i < 4 → 0 ≤ f.eval (ρ i) ∧ f.eval (ρ i) < 2^64) :
    ((lanesOf ρ f : Nat) : Int) = f.eval (ρ 0) + 2^64 * f.eval (ρ 1) + 2^128 * f.eval (ρ 2) +
      2^192 * f.eval (ρ 3) := by
  unfold lanesOf
  rw [ipk_cast]
  have h0 := h 0 (by decide); have h1 := h 1 (by decide); have h2 := h 2 (by decide)
  have h3 := h 3 (by decide)
  apply Int.emod_eq_of_lt <;> omega

theorem lanes_pk (ρ : Nat → Nat → Int) (f : Form)
    (h : ∀ i, i < 4 → 0 ≤ f.eval (ρ i) ∧ f.eval (ρ i) < 2^64) :
    lanesOf ρ f = pk (f.eval (ρ 0)).toNat (f.eval (ρ 1)).toNat (f.eval (ρ 2)).toNat (f.eval (ρ 3)).toNat := by
  unfold lanesOf
  exact ipk_pk _ _ _ _ (h 0 (by decide)) (h 1 (by decide)) (h 2 (by decide)) (h 3 (by decide))

/-! ## Constants -/

def LANES : Nat := 1 + 2^64 + 2^128 + 2^192
/-- D13: lanes 2^27 - 1, 16 q, 2^27 - 1, 16 q. -/
def D13 : Nat := 0x7fe00100000000007ffffff0000000007fe00100000000007ffffff

theorem d13_pk : D13 = pk (2^27 - 1) 134086672 (2^27 - 1) 134086672 := by decide

/-- A constant with four equal lanes. -/
def rep4 (c : Nat) : Option Nat := if LANES * (c % 2^64) = c then some (c % 2^64) else none

theorem lanes_addc (ρ : Nat → Nat → Int) (f : Form) (k : Nat) (hk : k < 2^64) :
    wadd (lanesOf ρ f) (k * LANES) = lanesOf ρ (f.addc k) := by
  have e : k * LANES = ipk k k k k := by
    rw [← pk_ipk k k k k hk hk hk hk]; unfold pk LANES; omega
  rw [e]
  unfold lanesOf
  rw [ipk_wadd]
  simp only [eval_addc]

theorem lanes_var' (ρ : Nat → Nat → Int) (n : Nat) :
    lanesOf ρ ⟨0, [(n, 1)]⟩ = ipk (ρ 0 n) (ρ 1 n) (ρ 2 n) (ρ 3 n) := by
  simp [lanesOf, Form.eval, evT]

/-! ## Results of constant folding stay words -/

theorem wadd_lt (a b : Nat) : wadd a b < 2^256 := by unfold wadd W; exact Nat.mod_lt _ (by decide)
theorem wsub_lt (a b : Nat) : wsub a b < 2^256 := by unfold wsub W; exact Nat.mod_lt _ (by decide)
theorem wand_lt (a b : Nat) (hb : b < 2^256) : wand a b < 2^256 := by
  unfold wand; exact Nat.lt_of_le_of_lt Nat.and_le_right hb
theorem wor_lt (a b : Nat) (ha : a < 2^256) (hb : b < 2^256) : wor a b < 2^256 := by
  unfold wor; exact Nat.or_lt_two_pow ha hb
theorem wxor_lt (a b : Nat) (ha : a < 2^256) (hb : b < 2^256) : wxor a b < 2^256 := by
  unfold wxor; exact Nat.xor_lt_two_pow ha hb
theorem wshl_lt (a b : Nat) : wshl a b < 2^256 := by
  unfold wshl W; split
  · exact Nat.mod_lt _ (by decide)
  · decide
theorem wshr_lt (a b : Nat) (hb : b < 2^256) : wshr a b < 2^256 := by
  unfold wshr; split
  · exact Nat.lt_of_le_of_lt (Nat.div_le_self _ _) hb
  · decide
theorem wmod_lt (a b : Nat) (ha : a < 2^256) : wmod a b < 2^256 := by
  unfold wmod; split
  · decide
  · exact Nat.lt_of_le_of_lt (Nat.mod_le _ _) ha

/-! ## ADD -/

def addA : AW → AW → Option AW
  | .const x, .const y => some (.const (wadd x y))
  | .lin f, .lin g => some (.lin (f.add g))
  | .lin f, .const c => match rep4 c with
    | some k => some (.lin (f.addc k))
    | none => none
  | .const c, .lin f => match rep4 c with
    | some k => some (.lin (f.addc k))
    | none => none
  | .sym b o, .const c => if b < 3 ∧ o + c < 2^64 then some (.sym b (o + c)) else none
  | .const c, .sym b o => if b < 3 ∧ o + c < 2^64 then some (.sym b (o + c)) else none
  | _, _ => none

theorem rep4_some (c k : Nat) (h : rep4 c = some k) : c = k * LANES ∧ k < 2^64 := by
  unfold rep4 at h
  split at h
  · rename_i hc
    cases h
    exact ⟨by rw [Nat.mul_comm]; exact hc.symm, Nat.mod_lt _ (by decide)⟩
  · cases h

theorem wadd_comm' (a b : Nat) : wadd a b = wadd b a := by unfold wadd; rw [Nat.add_comm]

theorem add_sym (X : Cx) (b o c : Nat) (hb : X.β b < 2^64) (hoc : o + c < 2^64) :
    wadd (X.β b + o) c = X.β b + (o + c) ∧ X.β b + (o + c) < 2^256 := by
  unfold wadd W
  constructor
  · rw [Nat.mod_eq_of_lt (by omega)]; omega
  · omega

theorem addA_sound (X : Cx) (ρ : Nat → Nat → Int) (hβ : ∀ b, b < 3 → X.β b < 2^64) (a b r : AW) (wa wb : Nat)
    (h : addA a b = some r) (ha : RepW X ρ wa a) (hb : RepW X ρ wb b) : RepW X ρ (wadd wa wb) r := by
  unfold addA at h
  split at h
  · cases h; rw [ha.1, hb.1]; exact ⟨rfl, wadd_lt _ _⟩
  · cases h
    show wadd wa wb = lanesOf ρ _
    rw [show wa = lanesOf ρ _ from ha, show wb = lanesOf ρ _ from hb]
    unfold lanesOf; rw [ipk_wadd]; simp only [eval_add]
  · rename_i f c
    split at h
    · rename_i k hk
      cases h
      obtain ⟨e, hk64⟩ := rep4_some c k hk
      show wadd wa wb = lanesOf ρ _
      rw [show wa = lanesOf ρ f from ha, hb.1, e, lanes_addc ρ f k hk64]
    · cases h
  · rename_i c f
    split at h
    · rename_i k hk
      cases h
      obtain ⟨e, hk64⟩ := rep4_some c k hk
      show wadd wa wb = lanesOf ρ _
      rw [show wb = lanesOf ρ f from hb, ha.1, e, wadd_comm', lanes_addc ρ f k hk64]
    · cases h
  · rename_i bb o c
    split at h
    · rename_i hc
      cases h
      rw [ha.1, hb.1]
      exact ⟨(add_sym X bb o c (hβ bb hc.1) hc.2).1, wadd_lt _ _⟩
    · cases h
  · rename_i c bb o
    split at h
    · rename_i hc
      cases h
      rw [ha.1, hb.1, wadd_comm']
      exact ⟨(add_sym X bb o c (hβ bb hc.1) hc.2).1, wadd_lt _ _⟩
    · cases h
  · cases h

/-! ## SUB -/

def subA (Γ : List Var) : AW → AW → Option AW
  | .const x, .const y => some (.const (wsub x y))
  | .lin f, .lin g => some (.lin (f.sub g))
  | .const c, .xr f =>
    if c = D13 && scopedT Γ.length f.t && decide (0 ≤ (iv Γ f).1) && decide ((iv Γ f).2 ≤ 134086672) then
      some (.ilin ⟨1, -1, 1, -1, 0, 134086672, 0, 134086672, f⟩)
    else none
  | _, _ => none

theorem sub_xr (w0 w1 w2 w3 : Nat) (h0 : w0 ≤ 134086672) (h1 : w1 ≤ 134086672) (h2 : w2 ≤ 134086672)
    (h3 : w3 ≤ 134086672) :
    ((wsub D13 (wxor (pk w0 w1 w2 w3) X13) : Nat) : Int) =
      (w0 : Int) + 2^64 * (134086672 - (w1 : Int)) + 2^128 * (w2 : Int) + 2^192 * (134086672 - (w3 : Int)) ∧
    wsub D13 (wxor (pk w0 w1 w2 w3) X13) < 2^256 := by
  rw [xr_eq w0 w1 w2 w3 (by omega) (by omega) (by omega) (by omega), d13_pk]
  refine ⟨?_, wsub_lt _ _⟩
  have hA : (((pk (2^27 - 1) 134086672 (2^27 - 1) 134086672) : Nat) : Int) =
      ((pk (2^27 - 1) 134086672 (2^27 - 1) 134086672 : Nat) : Int) % 2^256 := by
    rw [Int.emod_eq_of_lt (by omega) (by unfold pk; omega)]
  have hB : (((pk (2^27 - 1 - w0) w1 (2^27 - 1 - w2) w3) : Nat) : Int) =
      ((pk (2^27 - 1 - w0) w1 (2^27 - 1 - w2) w3 : Nat) : Int) % 2^256 := by
    rw [Int.emod_eq_of_lt (by omega) (by unfold pk; omega)]
  rw [cast_wsub _ _ _ _ hA hB]
  unfold pk
  rw [Int.emod_eq_of_lt (by omega) (by omega)]
  omega

theorem subA_sound (X : Cx) (x ρ : Nat → Nat → Int) (Γ : List Var) (hv : Valid x ρ Γ) (a b r : AW)
    (wa wb : Nat) (h : subA Γ a b = some r) (ha : RepW X ρ wa a) (hb : RepW X ρ wb b) :
    RepW X ρ (wsub wa wb) r := by
  unfold subA at h
  split at h
  · cases h; rw [ha.1, hb.1]; exact ⟨rfl, wsub_lt _ _⟩
  · cases h
    show wsub wa wb = lanesOf ρ _
    rw [show wa = lanesOf ρ _ from ha, show wb = lanesOf ρ _ from hb]
    unfold lanesOf; rw [ipk_wsub]; simp only [eval_sub]
  · rename_i c f
    split at h
    · rename_i hc
      cases h
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
      obtain ⟨⟨⟨hD, hs⟩, hlo⟩, hhi⟩ := hc
      have hl (i : Nat) (hi : i < 4) := lane_bounds x ρ Γ f hv hs i hi
      have hr : ∀ i, i < 4 → 0 ≤ f.eval (ρ i) ∧ f.eval (ρ i) < 2^64 := by
        intro i hi; have := hl i hi; omega
      rw [ha.1, hD, show wb = wxor (lanesOf ρ f) X13 from hb, lanes_pk ρ f hr]
      have h0 := hl 0 (by decide); have h1 := hl 1 (by decide); have h2 := hl 2 (by decide)
      have h3 := hl 3 (by decide)
      obtain ⟨e, hlt⟩ := sub_xr (f.eval (ρ 0)).toNat (f.eval (ρ 1)).toNat (f.eval (ρ 2)).toNat (f.eval (ρ 3)).toNat
        (by omega) (by omega) (by omega) (by omega)
      refine ⟨?_, hlt⟩
      rw [e]
      unfold ILin.val
      simp only []
      omega
    · cases h
  · cases h

/-! ## MUL -/

def mkMulk (Γ : List Var) (f : Form) (c : Nat) : Option AW :=
  if scopedT Γ.length f.t && decide (0 ≤ (iv Γ f).1) && decide ((iv Γ f).2 < 2^64) then
    some (.mulk ⟨1, 1, 1, 1, 0, 0, 0, 0, f⟩ c)
  else none

def mulA (Γ : List Var) : AW → AW → Option AW
  | .const x, .const y => some (.const (wmul x y))
  | .lin f, .const c => if c < 2^64 then some (.lin (f.scale c)) else mkMulk Γ f c
  | .const c, .lin f => if c < 2^64 then some (.lin (f.scale c)) else mkMulk Γ f c
  | .ilin L, .const c => some (.mulk L c)
  | .const c, .ilin L => some (.mulk L c)
  | .cd5 o, .const c => if c = T1MUL then some (.cdm o) else none
  | .const c, .cd5 o => if c = T1MUL then some (.cdm o) else none
  | _, _ => none

theorem mkMulk_sound (X : Cx) (x ρ : Nat → Nat → Int) (Γ : List Var) (hv : Valid x ρ Γ) (f : Form) (c : Nat)
    (r : AW) (h : mkMulk Γ f c = some r) : RepW X ρ (wmul (lanesOf ρ f) c) r := by
  unfold mkMulk at h
  split at h
  · rename_i hc
    cases h
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
    obtain ⟨⟨hs, hlo⟩, hhi⟩ := hc
    have hr : ∀ i, i < 4 → 0 ≤ f.eval (ρ i) ∧ f.eval (ρ i) < 2^64 := by
      intro i hi; have := lane_bounds x ρ Γ f hv hs i hi; omega
    refine ⟨lanesOf ρ f, ?_, rfl⟩
    rw [lanes_exact ρ f hr]
    unfold ILin.val
    simp only [Int.one_mul, Int.add_zero]
  · cases h

theorem wmul_comm' (a b : Nat) : wmul a b = wmul b a := by unfold wmul; rw [Nat.mul_comm]

theorem mulA_sound (X : Cx) (x ρ : Nat → Nat → Int) (Γ : List Var) (hv : Valid x ρ Γ) (a b r : AW)
    (wa wb : Nat) (h : mulA Γ a b = some r) (ha : RepW X ρ wa a) (hb : RepW X ρ wb b) :
    RepW X ρ (wmul wa wb) r := by
  unfold mulA at h
  split at h
  · cases h; rw [ha.1, hb.1]; exact ⟨rfl, wmul_lt _ _⟩
  · rename_i f c
    rw [show wa = lanesOf ρ f from ha, hb.1]
    split at h
    · cases h
      show wmul (lanesOf ρ f) c = lanesOf ρ _
      rw [wmul_comm', lanes_mul]
    · exact mkMulk_sound X x ρ Γ hv f c r h
  · rename_i c f
    rw [show wb = lanesOf ρ f from hb, ha.1, wmul_comm']
    split at h
    · cases h
      show wmul (lanesOf ρ f) c = lanesOf ρ _
      rw [wmul_comm', lanes_mul]
    · exact mkMulk_sound X x ρ Γ hv f c r h
  · rename_i L c
    cases h
    exact ⟨wa, ha.1, by rw [hb.1]⟩
  · rename_i c L
    cases h
    exact ⟨wb, hb.1, by rw [ha.1, wmul_comm']⟩
  · rename_i o c
    split at h
    · rename_i hc
      cases h
      show wmul wa wb = _
      rw [show wa = wshr 216 (cdword X.cd (X.β 0 + o)) from ha, hb.1, hc]
    · cases h
  · rename_i c o
    split at h
    · rename_i hc
      cases h
      show wmul wa wb = _
      rw [show wb = wshr 216 (cdword X.cd (X.β 0 + o)) from hb, ha.1, hc, wmul_comm']
    · cases h
  · cases h

/-! ## AND -/

def andA : AW → AW → Option AW
  | .const x, .const y => some (.const (wand x y))
  | .lin f, .const m => if m = HI then some (.hi f) else none
  | .const m, .lin f => if m = HI then some (.hi f) else none
  | .cdm o, .const m => if m = T1MASK ∧ o % 5 = 0 ∧ o / 5 < 64 then some (.lin ⟨0, [(o / 5, 1)]⟩) else none
  | .const m, .cdm o => if m = T1MASK ∧ o % 5 = 0 ∧ o / 5 < 64 then some (.lin ⟨0, [(o / 5, 1)]⟩) else none
  | _, _ => none

theorem wand_comm' (a b : Nat) : wand a b = wand b a := by unfold wand; exact Nat.and_comm _ _

theorem t1w_input (X : Cx) (x ρ : Nat → Nat → Int) (Γ : List Var) (E : Env X x ρ Γ) (o : Nat)
    (h5 : o % 5 = 0) (h64 : o / 5 < 64) :
    wand (wmul (wshr 216 (cdword X.cd (X.β 0 + o))) T1MUL) T1MASK = lanesOf ρ ⟨0, [(o / 5, 1)]⟩ := by
  have hs : wshr 216 (cdword X.cd (X.β 0 + o)) = cdword X.cd (X.β 0 + o) / 2^216 := by
    unfold wshr; rw [if_pos (by decide)]
  have hx : cdword X.cd (X.β 0 + o) / 2^216 < 2^40 := by
    have := cdword_lt' X.cd (X.β 0 + o)
    omega
  rw [hs, t1w_fields _ hx, lanes_var']
  have ho : o = 5 * (o / 5) := by omega
  have i0 := E.inputs (o / 5) h64 0 (by decide)
  have i1 := E.inputs (o / 5) h64 1 (by decide)
  have i2 := E.inputs (o / 5) h64 2 (by decide)
  have i3 := E.inputs (o / 5) h64 3 (by decide)
  rw [← ho] at i0 i1 i2 i3
  rw [i0, i1, i2, i3]
  have b (i : Nat) : 8192 * fld (cdword X.cd (X.β 0 + o) / 2^216) i < 2^64 := by
    unfold fld
    have := Nat.mod_lt (cdword X.cd (X.β 0 + o) / 2^216 / 2^(10*i)) (show 0 < 2^10 by decide)
    omega
  exact pk_ipk _ _ _ _ (b 0) (b 1) (b 2) (b 3)

theorem andA_sound (X : Cx) (x ρ : Nat → Nat → Int) (Γ : List Var) (E : Env X x ρ Γ) (a b r : AW)
    (wa wb : Nat) (h : andA a b = some r) (ha : RepW X ρ wa a) (hb : RepW X ρ wb b) :
    RepW X ρ (wand wa wb) r := by
  unfold andA at h
  split at h
  · cases h; rw [ha.1, hb.1]; exact ⟨rfl, wand_lt _ _ hb.2⟩
  · rename_i f m
    split at h
    · rename_i hm
      cases h
      show wand wa wb = wand HI (lanesOf ρ f)
      rw [show wa = lanesOf ρ f from ha, hb.1, hm, wand_HI]
    · cases h
  · rename_i m f
    split at h
    · rename_i hm
      cases h
      show wand wa wb = wand HI (lanesOf ρ f)
      rw [show wb = lanesOf ρ f from hb, ha.1, hm]
    · cases h
  · rename_i o m
    split at h
    · rename_i hm
      cases h
      show wand wa wb = lanesOf ρ _
      rw [show wa = wmul (wshr 216 (cdword X.cd (X.β 0 + o))) T1MUL from ha, hb.1, hm.1]
      exact t1w_input X x ρ Γ E o hm.2.1 hm.2.2
    · cases h
  · rename_i m o
    split at h
    · rename_i hm
      cases h
      show wand wa wb = lanesOf ρ _
      rw [show wb = wmul (wshr 216 (cdword X.cd (X.β 0 + o))) T1MUL from hb, ha.1, hm.1, wand_comm']
      exact t1w_input X x ρ Γ E o hm.2.1 hm.2.2
    · cases h
  · cases h

/-! ## OR -/

def mergeO : List (Option Dot) → List (Option Dot) → Option (List (Option Dot))
  | [], T => some T
  | S, [] => some S
  | none :: S, y :: T => match mergeO S T with
    | some M => some (y :: M)
    | none => none
  | some d :: S, none :: T => match mergeO S T with
    | some M => some (some d :: M)
    | none => none
  | some _ :: _, some _ :: _ => none

theorem mergeO_sound (ρ : Nat → Nat → Int) : ∀ (S T M : List (Option Dot)), mergeO S T = some M →
    M.map (slotv ρ) = mergeZ (S.map (slotv ρ)) (T.map (slotv ρ)) ∧
    ∀ i, (S.map (slotv ρ)).getD i 0 = 0 ∨ (T.map (slotv ρ)).getD i 0 = 0
  | [], T, M, h => by
    simp only [mergeO, Option.some.injEq] at h
    subst h
    exact ⟨by simp [mergeZ], fun i => Or.inl (by simp)⟩
  | s :: S, [], M, h => by
    simp only [mergeO, Option.some.injEq] at h
    subst h
    exact ⟨by simp [mergeZ], fun i => Or.inr (by simp)⟩
  | none :: S, y :: T, M, h => by
    simp only [mergeO] at h
    split at h
    · rename_i M' hM
      cases h
      obtain ⟨e, hz⟩ := mergeO_sound ρ S T M' hM
      refine ⟨?_, ?_⟩
      · simp only [List.map_cons, mergeZ, slotv, Nat.zero_add, e]
      · intro i
        cases i with
        | zero => left; simp [slotv]
        | succ i => simpa using hz i
    · cases h
  | some d :: S, none :: T, M, h => by
    simp only [mergeO] at h
    split at h
    · rename_i M' hM
      cases h
      obtain ⟨e, hz⟩ := mergeO_sound ρ S T M' hM
      refine ⟨?_, ?_⟩
      · simp only [List.map_cons, mergeZ, slotv, Nat.add_zero, e]
      · intro i
        cases i with
        | zero => right; simp [slotv]
        | succ i => simpa using hz i
    · cases h
  | some _ :: _, some _ :: _, M, h => by simp [mergeO] at h

def orA : AW → AW → Option AW
  | .const x, .const y => some (.const (wor x y))
  | .pk S, .pk T => match mergeO S T with
    | some M => if M.length ≤ 8 then some (.pk M) else none
    | none => none
  | _, _ => none

theorem orA_sound (X : Cx) (ρ : Nat → Nat → Int) (a b r : AW) (wa wb : Nat) (h : orA a b = some r)
    (ha : RepW X ρ wa a) (hb : RepW X ρ wb b) : RepW X ρ (wor wa wb) r := by
  unfold orA at h
  split at h
  · cases h; rw [ha.1, hb.1]; exact ⟨rfl, wor_lt _ _ ha.2 hb.2⟩
  · rename_i S T
    split at h
    · rename_i M hM
      split at h
      · rename_i hl
        cases h
        obtain ⟨e, hz⟩ := mergeO_sound ρ S T M hM
        refine ⟨?_, hl⟩
        unfold wor
        rw [ha.1, hb.1, e]
        exact pkv_or _ _ (slots_lt ρ S) (slots_lt ρ T) hz
      · cases h
    · cases h
  · cases h

/-! ## XOR -/

def xorA : AW → AW → Option AW
  | .const x, .const y => some (.const (wxor x y))
  | .lin f, .const c => if c = X13 then some (.xr f) else none
  | .const c, .lin f => if c = X13 then some (.xr f) else none
  | _, _ => none

theorem xorA_sound (X : Cx) (ρ : Nat → Nat → Int) (a b r : AW) (wa wb : Nat) (h : xorA a b = some r)
    (ha : RepW X ρ wa a) (hb : RepW X ρ wb b) : RepW X ρ (wxor wa wb) r := by
  unfold xorA at h
  split at h
  · cases h; rw [ha.1, hb.1]; exact ⟨rfl, wxor_lt _ _ ha.2 hb.2⟩
  · rename_i f c
    split at h
    · rename_i hc
      cases h
      show wxor wa wb = _
      rw [show wa = lanesOf ρ f from ha, hb.1, hc]
    · cases h
  · rename_i c f
    split at h
    · rename_i hc
      cases h
      show wxor wa wb = _
      rw [show wb = lanesOf ρ f from hb, ha.1, hc]
      unfold wxor; exact Nat.xor_comm _ _
    · cases h
  · cases h

/-! ## SHL, SHR -/

def shlA : AW → AW → Option AW
  | .const s, .const v => some (.const (wshl s v))
  | .const s, .pk S => if s % 32 = 0 ∧ s / 32 < 8 ∧ s / 32 + S.length ≤ 8 then
      some (.pk (List.replicate (s / 32) none ++ S)) else none
  | _, _ => none

theorem shlA_sound (X : Cx) (ρ : Nat → Nat → Int) (a b r : AW) (wa wb : Nat) (h : shlA a b = some r)
    (ha : RepW X ρ wa a) (hb : RepW X ρ wb b) : RepW X ρ (wshl wa wb) r := by
  unfold shlA at h
  split at h
  · cases h; rw [ha.1, hb.1]; exact ⟨rfl, wshl_lt _ _⟩
  · rename_i s S
    split at h
    · rename_i hc
      cases h
      refine ⟨?_, by rw [List.length_append, List.length_replicate]; exact hc.2.2⟩
      rw [ha.1, hb.1, List.map_append, List.map_replicate]
      have e : s = 32 * (s / 32) := by omega
      rw [e, show 32 * (s / 32) / 32 = s / 32 by omega]
      have hsl : slotv ρ none = 0 := rfl
      rw [hsl]
      exact wshl_pkv _ _ (slots_lt ρ S) (by rw [List.length_map]; exact hc.2.2) hc.2.1
    · cases h
  · cases h

def shrA : AW → AW → Option AW
  | .const s, .const v => some (.const (wshr s v))
  | .const s, .cdw o => if s = 216 then some (.cd5 o) else none
  | _, _ => none

theorem shrA_sound (X : Cx) (ρ : Nat → Nat → Int) (a b r : AW) (wa wb : Nat) (h : shrA a b = some r)
    (ha : RepW X ρ wa a) (hb : RepW X ρ wb b) : RepW X ρ (wshr wa wb) r := by
  unfold shrA at h
  split at h
  · cases h; rw [ha.1, hb.1]; exact ⟨rfl, wshr_lt _ _ hb.2⟩
  · rename_i s o
    split at h
    · rename_i hc
      cases h
      show wshr wa wb = _
      rw [ha.1, hc, show wb = cdword X.cd (X.β 0 + o) from hb]
    · cases h
  · cases h

/-! ## MOD: the residue of a product by a constant -/

def ylo (a c lo hi : Int) : Int := min (a * lo) (a * hi) + c
def yhi (a c lo hi : Int) : Int := max (a * lo) (a * hi) + c

/-- The product of the lanes by K, read modulo 2^256 as an integer, is in [0, 2^256). -/
def dotOK (Γ : List Var) (L : ILin) (K : Nat) : Bool :=
  let lo := (iv Γ L.f).1
  let hi := (iv Γ L.f).2
  scopedT Γ.length L.f.t &&
  decide (0 ≤ ylo L.a0 L.c0 lo hi * (cpw K 0 : Int) + ylo L.a1 L.c1 lo hi * (cpw K 1 : Int) +
    ylo L.a2 L.c2 lo hi * (cpw K 2 : Int) + ylo L.a3 L.c3 lo hi * (cpw K 3 : Int)) &&
  decide (yhi L.a0 L.c0 lo hi * (cpw K 0 : Int) + yhi L.a1 L.c1 lo hi * (cpw K 1 : Int) +
    yhi L.a2 L.c2 lo hi * (cpw K 2 : Int) + yhi L.a3 L.c3 lo hi * (cpw K 3 : Int) < 2^256)

def mkDot (L : ILin) (K : Nat) : Dot :=
  ⟨L.a0 * (cpw K 0 : Int), L.a1 * (cpw K 1 : Int), L.a2 * (cpw K 2 : Int), L.a3 * (cpw K 3 : Int),
    L.c0 * (cpw K 0 : Int) + L.c1 * (cpw K 1 : Int) + L.c2 * (cpw K 2 : Int) + L.c3 * (cpw K 3 : Int), L.f⟩

def modA (Γ : List Var) : AW → AW → Option AW
  | .const x, .const y => some (.const (wmod x y))
  | .mulk L K, .const m => if m = 8380417 && dotOK Γ L K then some (.pk [some (mkDot L K)]) else none
  | _, _ => none

theorem y_bounds (a c x lo hi cp : Int) (h1 : lo ≤ x) (h2 : x ≤ hi) (hcp : 0 ≤ cp) :
    ylo a c lo hi * cp ≤ (a * x + c) * cp ∧ (a * x + c) * cp ≤ yhi a c lo hi * cp := by
  have hb := mul_between a x lo hi h1 h2
  unfold ylo yhi
  constructor
  · exact Int.mul_le_mul_of_nonneg_right (by omega) hcp
  · exact Int.mul_le_mul_of_nonneg_right (by omega) hcp

theorem lane_ring (a f c cp : Int) : (a * f + c) * cp = a * cp * f + c * cp := by
  rw [Int.add_mul, Int.mul_right_comm]

theorem modA_sound (X : Cx) (x ρ : Nat → Nat → Int) (Γ : List Var) (hv : Valid x ρ Γ) (a b r : AW)
    (wa wb : Nat) (h : modA Γ a b = some r) (ha : RepW X ρ wa a) (hb : RepW X ρ wb b) :
    RepW X ρ (wmod wa wb) r := by
  unfold modA at h
  split at h
  · cases h; rw [ha.1, hb.1]; exact ⟨rfl, wmod_lt _ _ ha.2⟩
  · rename_i L K m
    split at h
    · rename_i hc
      cases h
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
      obtain ⟨hm, hok⟩ := hc
      unfold dotOK at hok
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hok
      obtain ⟨⟨hs, hlo⟩, hhi⟩ := hok
      obtain ⟨Wd, hW, hw⟩ := ha
      have hl (i : Nat) (hi : i < 4) := lane_bounds x ρ Γ L.f hv hs i hi
      have p0 := y_bounds L.a0 L.c0 _ _ _ (cpw K 0 : Int) (hl 0 (by decide)).1 (hl 0 (by decide)).2 (by omega)
      have p1 := y_bounds L.a1 L.c1 _ _ _ (cpw K 1 : Int) (hl 1 (by decide)).1 (hl 1 (by decide)).2 (by omega)
      have p2 := y_bounds L.a2 L.c2 _ _ _ (cpw K 2 : Int) (hl 2 (by decide)).1 (hl 2 (by decide)).2 (by omega)
      have p3 := y_bounds L.a3 L.c3 _ _ _ (cpw K 3 : Int) (hl 3 (by decide)).1 (hl 3 (by decide)).2 (by omega)
      have hP := wmul_exact Wd K (L.a0 * L.f.eval (ρ 0) + L.c0) (L.a1 * L.f.eval (ρ 1) + L.c1)
        (L.a2 * L.f.eval (ρ 2) + L.c2) (L.a3 * L.f.eval (ρ 3) + L.c3) (by rw [hW]; rfl) _ rfl
        (by omega) (by omega)
      rw [← hw] at hP
      refine ⟨?_, by simp⟩
      rw [hb.1, hm, List.map_cons, List.map_nil, pkv_one]
      show wmod wa 8380417 = ((mkDot L K).sum ρ % 8380417).toNat
      have hsum : (mkDot L K).sum ρ = (L.a0 * L.f.eval (ρ 0) + L.c0) * (cpw K 0 : Int) +
          (L.a1 * L.f.eval (ρ 1) + L.c1) * (cpw K 1 : Int) + (L.a2 * L.f.eval (ρ 2) + L.c2) * (cpw K 2 : Int) +
          (L.a3 * L.f.eval (ρ 3) + L.c3) * (cpw K 3 : Int) := by
        unfold Dot.sum mkDot
        simp only []
        rw [lane_ring, lane_ring, lane_ring, lane_ring]
        omega
      rw [hsum, ← hP]
      unfold wmod
      rw [if_neg (by decide)]
      omega
    · cases h
  · cases h

end L6e
