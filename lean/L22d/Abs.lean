/- SPDX-License-Identifier: MIT
   L22d: a verified abstract interpreter for flattened straight-line programs over EVM words, used for the
   forward NTT `nttFwMontPackedDotTb` of ZKNOX_ethdilithium.

   A program (`List Ent`) is a list of entries, each one operation (`BOp` or MULMOD) on arguments that are
   constants, reads (`env`, the words the piece reads from memory) or earlier entries; `runV env P []` is the
   list of the values of the entries. The generator (tools/l22d_gen.py) flattens the store values of the pieces
   of L21d into such programs; the link with the pieces is `rfl`.

   The abstract values (`AW`) extend the forward domain of the KS forward kernel (MLDSA/KS/Fwd: forms over
   variables, intervals, meanings modulo q, the phase extraction with its exactness check `extractOK`) by the
   values of the in-word dot products of the last two layers: the XOR/SUB negation of the odd lanes, the
   product by a key K, its residue modulo q, the shifted residue and the packed output word. `arunW_sound`: the
   abstract run of a program simulates `runV`. -/
import MLDSA.KS.Fwd.Abs
import L6e.Lanes
set_option autoImplicit false

namespace L22d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Fwd L6e

/-! ## Programs -/

inductive BOp | add | sub | mul | and | or | xor | shl | shr | mod
  deriving DecidableEq, Repr

def BOp.f : BOp → Nat → Nat → Nat
  | .add => wadd | .sub => wsub | .mul => wmul | .and => wand | .or => wor | .xor => wxor
  | .shl => wshl | .shr => wshr | .mod => wmod

inductive Arg | k (v : Nat) | r (i : Nat) | v (j : Nat)
  deriving DecidableEq, Repr

inductive Ent | bin (o : BOp) (a b : Arg) | mm (a b c : Arg)
  deriving DecidableEq, Repr

def argV (env vals : List Nat) : Arg → Nat
  | .k v => v
  | .r i => env.getD i 0
  | .v j => vals.getD j 0

def entV (env vals : List Nat) : Ent → Nat
  | .bin o a b => o.f (argV env vals a) (argV env vals b)
  | .mm a b c => wmulmod (argV env vals a) (argV env vals b) (argV env vals c)

/-- The values of the entries of a program, after those already in `acc`. -/
def runV (env : List Nat) : List Ent → List Nat → List Nat
  | [], acc => acc
  | e :: es, acc => runV env es (acc ++ [entV env acc e])

/-! ## Abstract values -/

/-- The constant of the negation of the odd lanes: lanes 2^27 − 1, 16q, 2^27 − 1, 16q. -/
def D13 : Nat := 0x7fe00100000000007ffffff0000000007fe00100000000007ffffff

inductive AW
  | c (v : Nat)
  | lin (f : Form)
  | hi (f : Form)
  | rot (f : Form)
  | xr (f : Form)
  | ng (f : Form)
  | mk (f : Form) (n : Bool) (K : Nat)
  | dt (f : Form) (n : Bool) (K : Nat)
  | sh (f : Form) (n : Bool) (K : Nat)
  | out (f1 : Form) (n1 : Bool) (K1 : Nat) (f2 : Form) (n2 : Bool) (K2 : Nat)
  deriving DecidableEq, Repr

/-- The word of a form, with the odd lanes negated (modulo 16q) when `n`. -/
def Wv (ρ : Nat → Nat → Int) (f : Form) (n : Bool) : Nat :=
  if n then wsub D13 (wxor X13 (lanesOf ρ f)) else lanesOf ρ f

/-- The dot product of that word with the key K, modulo q. -/
def dv (ρ : Nat → Nat → Int) (f : Form) (n : Bool) (K : Nat) : Nat := wmod (wmul (Wv ρ f n) K) q

def RepW (ρ : Nat → Nat → Int) (w : Nat) : AW → Prop
  | .c v => w = v
  | .lin f => w = lanesOf ρ f
  | .hi f => w = wand HI (lanesOf ρ f)
  | .rot f => w = wmulmod (wand HI (lanesOf ρ f)) SC MX
  | .xr f => w = wxor X13 (lanesOf ρ f)
  | .ng f => w = Wv ρ f true
  | .mk f n K => w = wmul (Wv ρ f n) K
  | .dt f n K => w = dv ρ f n K
  | .sh f n K => w = wshl 64 (dv ρ f n K)
  | .out f1 n1 K1 f2 n2 K2 => w = wor (dv ρ f1 n1 K1) (wshl 64 (dv ρ f2 n2 K2))

def scA (n : Nat) : AW → Bool
  | .c _ => true
  | .lin f => scopedT n f.t
  | .hi f => scopedT n f.t
  | .rot f => scopedT n f.t
  | .xr f => scopedT n f.t
  | .ng f => scopedT n f.t
  | .mk f _ _ => scopedT n f.t
  | .dt f _ _ => scopedT n f.t
  | .sh f _ _ => scopedT n f.t
  | .out f1 _ _ f2 _ _ => scopedT n f1.t && scopedT n f2.t

theorem scopedT_mono (n n' : Nat) (h : n ≤ n') (L : List (Nat × Int)) (hs : scopedT n L = true) :
    scopedT n' L = true := by
  unfold scopedT at *
  rw [List.all_eq_true] at *
  intro p hp
  have := hs p hp
  simp only [decide_eq_true_eq] at this ⊢
  omega

theorem scA_mono (n n' : Nat) (h : n ≤ n') (a : AW) (hs : scA n a = true) : scA n' a = true := by
  cases a <;> simp only [scA, Bool.and_eq_true] at hs ⊢ <;>
    first | exact scopedT_mono n n' h _ hs | exact ⟨scopedT_mono n n' h _ hs.1, scopedT_mono n n' h _ hs.2⟩

theorem Wv_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (f : Form) (hs : scopedT n f.t = true)
    (h : ∀ i k, k < n → ρ' i k = ρ i k) (b : Bool) : Wv ρ' f b = Wv ρ f b := by
  unfold Wv; rw [lanes_ext ρ ρ' n f hs h]

theorem dv_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (f : Form) (hs : scopedT n f.t = true)
    (h : ∀ i k, k < n → ρ' i k = ρ i k) (b : Bool) (K : Nat) : dv ρ' f b K = dv ρ f b K := by
  unfold dv; rw [Wv_ext ρ ρ' n f hs h]

theorem repW_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (w : Nat) (a : AW) (hs : scA n a = true)
    (h : ∀ i k, k < n → ρ' i k = ρ i k) (hr : RepW ρ w a) : RepW ρ' w a := by
  cases a with
  | c v => exact hr
  | lin f => show w = _; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | hi f => show w = _; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | rot f => show w = _; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | xr f => show w = _; rw [lanes_ext ρ ρ' n f hs h]; exact hr
  | ng f => show w = _; rw [Wv_ext ρ ρ' n f hs h]; exact hr
  | mk f b K => show w = _; rw [Wv_ext ρ ρ' n f hs h]; exact hr
  | dt f b K => show w = _; rw [dv_ext ρ ρ' n f hs h]; exact hr
  | sh f b K => show w = _; rw [dv_ext ρ ρ' n f hs h]; exact hr
  | out f1 b1 K1 f2 b2 K2 =>
    simp only [scA, Bool.and_eq_true] at hs
    show w = _; rw [dv_ext ρ ρ' n f1 hs.1 h, dv_ext ρ ρ' n f2 hs.2 h]; exact hr

/-! ## Abstract steps -/

def SPL : Nat := 1 + 2 ^ 64 + 2 ^ 128 + 2 ^ 192

/-- A word as a form: a form, or a constant with four equal lanes. -/
def asLin : AW → Option Form
  | .lin f => some f
  | .c v => if v = (v % 2 ^ 64) * SPL then some ⟨((v % 2 ^ 64 : Nat) : Int), []⟩ else none
  | _ => none

def extr (Γ : List Var) (f : Form) : Option (List Var × AW) :=
  if scopedT Γ.length f.t && extractOK Γ f then some (Γ ++ [newVar Γ f], .lin ⟨0, [(Γ.length, 1)]⟩) else none

def stAdd (Γ : List Var) (a b : AW) : Option (List Var × AW) :=
  match asLin a, asLin b with
  | some f, some g => some (Γ, .lin (f.add g))
  | _, _ => none

def stSub (Γ : List Var) (a b : AW) : Option (List Var × AW) :=
  match a, b with
  | .c x, .xr f => if x = D13 then some (Γ, .ng f) else none
  | _, _ =>
    match asLin a, asLin b with
    | some f, some g => some (Γ, .lin (f.sub g))
    | _, _ => none

def stMul (Γ : List Var) (a b : AW) : Option (List Var × AW) :=
  match a, b with
  | .c x, .lin f => some (Γ, if x < 2 ^ 64 then .lin (f.scale x) else .mk f false x)
  | .lin f, .c x => some (Γ, if x < 2 ^ 64 then .lin (f.scale x) else .mk f false x)
  | .c x, .ng f => some (Γ, .mk f true x)
  | .ng f, .c x => some (Γ, .mk f true x)
  | _, _ => none

def stAnd (Γ : List Var) (a b : AW) : Option (List Var × AW) :=
  match a, b with
  | .c x, .lin f => if x = HI then some (Γ, .hi f) else none
  | .lin f, .c x => if x = HI then some (Γ, .hi f) else none
  | .c x, .rot f => if x = LO then extr Γ f else none
  | .rot f, .c x => if x = LO then extr Γ f else none
  | _, _ => none

def stXor (Γ : List Var) (a b : AW) : Option (List Var × AW) :=
  match a, b with
  | .c x, .lin f => if x = X13 then some (Γ, .xr f) else none
  | .lin f, .c x => if x = X13 then some (Γ, .xr f) else none
  | _, _ => none

def stMod (Γ : List Var) (a b : AW) : Option (List Var × AW) :=
  match a, b with
  | .mk f n K, .c x => if x = q then some (Γ, .dt f n K) else none
  | _, _ => none

def stShl (Γ : List Var) (a b : AW) : Option (List Var × AW) :=
  match a, b with
  | .c x, .dt f n K => if x = 64 then some (Γ, .sh f n K) else none
  | _, _ => none

def stOr (Γ : List Var) (a b : AW) : Option (List Var × AW) :=
  match a, b with
  | .dt f n K, .sh g m L => some (Γ, .out f n K g m L)
  | _, _ => none

def stepO (Γ : List Var) (o : BOp) (a b : AW) : Option (List Var × AW) :=
  match o with
  | .add => stAdd Γ a b
  | .sub => stSub Γ a b
  | .mul => stMul Γ a b
  | .and => stAnd Γ a b
  | .or => stOr Γ a b
  | .xor => stXor Γ a b
  | .shl => stShl Γ a b
  | .shr => none
  | .mod => stMod Γ a b

def stepB (Γ : List Var) (o : BOp) (a b : AW) : Option (List Var × AW) :=
  match a, b with
  | .c x, .c y => some (Γ, .c (o.f x y))
  | _, _ => stepO Γ o a b

def stepM (Γ : List Var) (a b c : AW) : Option (List Var × AW) :=
  match a, b, c with
  | .c x, .c y, .c z => some (Γ, .c (wmulmod x y z))
  | .hi f, .c y, .c z => if y = SC ∧ z = MX then some (Γ, .rot f) else none
  | .c y, .hi f, .c z => if y = SC ∧ z = MX then some (Γ, .rot f) else none
  | _, _, _ => none

def argA (inp avs : List AW) : Arg → AW
  | .k v => .c v
  | .r i => inp.getD i (.c 0)
  | .v j => avs.getD j (.c 0)

def entA (Γ : List Var) (inp avs : List AW) : Ent → Option (List Var × AW)
  | .bin o a b => stepB Γ o (argA inp avs a) (argA inp avs b)
  | .mm a b c => stepM Γ (argA inp avs a) (argA inp avs b) (argA inp avs c)

/-- **The abstract run** of a program: the variables and the abstract values of the entries. -/
def arunW (inp : List AW) : List Var → List Ent → List AW → Option (List Var × List AW)
  | Γ, [], avs => some (Γ, avs)
  | Γ, e :: es, avs =>
    match entA Γ inp avs e with
    | some (Γ', r) => arunW inp Γ' es (avs ++ [r])
    | none => none

/-! ## Soundness of the steps -/

/-- The outcome of a step is sound for the concrete value w. -/
def StepOK (x ρ : Nat → Nat → Int) (Γ : List Var) (w : Nat) (o : Option (List Var × AW)) : Prop :=
  ∀ Γ' r, o = some (Γ', r) → ∃ ρ', Valid x ρ' Γ' ∧ (∀ i k, k < Γ.length → ρ' i k = ρ i k) ∧
    Γ.length ≤ Γ'.length ∧ RepW ρ' w r ∧ scA Γ'.length r = true

theorem stepOK_same (x ρ : Nat → Nat → Int) (Γ : List Var) (w : Nat) (r : AW) (hv : Valid x ρ Γ)
    (hr : RepW ρ w r) (hs : scA Γ.length r = true) : StepOK x ρ Γ w (some (Γ, r)) := by
  intro Γ' r' h
  cases h
  exact ⟨ρ, hv, fun _ _ _ => rfl, Nat.le_refl _, hr, hs⟩

theorem stepOK_none (x ρ : Nat → Nat → Int) (Γ : List Var) (w : Nat) : StepOK x ρ Γ w none := by
  intro Γ' r h; cases h

theorem splat_lanes (ρ : Nat → Nat → Int) (v : Nat) (h : v = (v % 2 ^ 64) * SPL) :
    v = lanesOf ρ ⟨((v % 2 ^ 64 : Nat) : Int), []⟩ := by
  unfold lanesOf Form.eval
  simp only [evT, Int.add_zero]
  have hl : v % 2 ^ 64 < 2 ^ 64 := Nat.mod_lt _ (Nat.two_pow_pos 64)
  rw [← pk_ipk _ _ _ _ hl hl hl hl]
  unfold pk SPL at *
  omega

theorem asLin_sound (ρ : Nat → Nat → Int) (n : Nat) (a : AW) (f : Form) (w : Nat) (h : asLin a = some f)
    (hr : RepW ρ w a) (hs : scA n a = true) : w = lanesOf ρ f ∧ scopedT n f.t = true := by
  cases a with
  | lin g => simp only [asLin, Option.some.injEq] at h; subst h; exact ⟨hr, hs⟩
  | c v =>
    simp only [asLin] at h
    split at h
    · rename_i hv
      simp only [Option.some.injEq] at h; subst h
      have hw : w = v := hr
      rw [hw]
      exact ⟨splat_lanes ρ v hv, rfl⟩
    · cases h
  | _ => simp [asLin] at h

theorem scopedT_ins (n k : Nat) (a : Int) (hk : k < n) :
    ∀ (L : List (Nat × Int)), scopedT n L = true → scopedT n (ins k a L) = true
  | [], _ => by simp [ins, scopedT, hk]
  | p :: L, hL => by
    simp only [scopedT, List.all_cons, Bool.and_eq_true, decide_eq_true_eq] at hL
    unfold ins
    split
    · simp only [scopedT, List.all_cons, Bool.and_eq_true, decide_eq_true_eq]
      exact ⟨hk, by simpa [scopedT] using hL.2⟩
    · have := scopedT_ins n k a hk L (by simpa [scopedT] using hL.2)
      simp only [scopedT, List.all_cons, Bool.and_eq_true, decide_eq_true_eq] at this ⊢
      exact ⟨hL.1, this⟩

theorem scopedT_addT (n : Nat) : ∀ (M L : List (Nat × Int)), scopedT n L = true → scopedT n M = true →
    scopedT n (addT L M) = true
  | [], L, hL, _ => hL
  | p :: M, L, hL, hM => by
    simp only [scopedT, List.all_cons, Bool.and_eq_true, decide_eq_true_eq] at hM
    unfold addT
    rw [List.foldl_cons]
    exact scopedT_addT n M _ (scopedT_ins n p.1 p.2 hM.1 L hL) (by simpa [scopedT] using hM.2)

theorem scopedT_add (n : Nat) (f g : Form) (hf : scopedT n f.t = true) (hg : scopedT n g.t = true) :
    scopedT n (f.add g).t = true := scopedT_addT n g.t f.t hf hg

theorem scopedT_scale (n : Nat) (c : Int) (f : Form) (hf : scopedT n f.t = true) :
    scopedT n (f.scale c).t = true := scoped_map n (fun a => c * a) f.t hf

theorem scopedT_sub (n : Nat) (f g : Form) (hf : scopedT n f.t = true) (hg : scopedT n g.t = true) :
    scopedT n (f.sub g).t = true := scopedT_add n f _ hf (scopedT_scale n _ g hg)

theorem stAdd_ok (x ρ : Nat → Nat → Int) (Γ : List Var) (a b : AW) (va vb : Nat) (hv : Valid x ρ Γ)
    (ha : RepW ρ va a) (hb : RepW ρ vb b) (sa : scA Γ.length a = true) (sb : scA Γ.length b = true) :
    StepOK x ρ Γ (wadd va vb) (stAdd Γ a b) := by
  unfold stAdd
  split
  · rename_i f g hf hg
    obtain ⟨e1, s1⟩ := asLin_sound ρ _ a f va hf ha sa
    obtain ⟨e2, s2⟩ := asLin_sound ρ _ b g vb hg hb sb
    refine stepOK_same x ρ Γ _ _ hv ?_ (scopedT_add _ f g s1 s2)
    show _ = _; rw [e1, e2, lanes_add]
  · exact stepOK_none x ρ Γ _

theorem stSub_ok (x ρ : Nat → Nat → Int) (Γ : List Var) (a b : AW) (va vb : Nat) (hv : Valid x ρ Γ)
    (ha : RepW ρ va a) (hb : RepW ρ vb b) (sa : scA Γ.length a = true) (sb : scA Γ.length b = true) :
    StepOK x ρ Γ (wsub va vb) (stSub Γ a b) := by
  unfold stSub
  split
  · rename_i c f
    split
    · rename_i hc
      refine stepOK_same x ρ Γ _ _ hv ?_ sb
      have e1 : va = c := ha
      have e2 : vb = wxor X13 (lanesOf ρ f) := hb
      show _ = Wv ρ f true
      rw [e1, e2, hc]; unfold Wv; rw [if_pos rfl]
    · exact stepOK_none x ρ Γ _
  · split
    · rename_i f g hf hg
      obtain ⟨e1, s1⟩ := asLin_sound ρ _ a f va hf ha sa
      obtain ⟨e2, s2⟩ := asLin_sound ρ _ b g vb hg hb sb
      refine stepOK_same x ρ Γ _ _ hv ?_ (scopedT_sub _ f g s1 s2)
      show _ = _; rw [e1, e2, lanes_sub]
    · exact stepOK_none x ρ Γ _

theorem stMul_ok (x ρ : Nat → Nat → Int) (Γ : List Var) (a b : AW) (va vb : Nat) (hv : Valid x ρ Γ)
    (ha : RepW ρ va a) (hb : RepW ρ vb b) (sa : scA Γ.length a = true) (sb : scA Γ.length b = true) :
    StepOK x ρ Γ (wmul va vb) (stMul Γ a b) := by
  unfold stMul
  split
  · rename_i c f
    have e1 : va = c := ha
    have e2 : vb = lanesOf ρ f := hb
    rw [e1, e2]
    split
    · refine stepOK_same x ρ Γ _ _ hv ?_ (scopedT_scale _ _ f sb)
      show _ = _; rw [lanes_mul]
    · refine stepOK_same x ρ Γ _ _ hv ?_ sb
      show _ = wmul (Wv ρ f false) c; unfold Wv; rw [if_neg Bool.false_ne_true, wmul_comm]
  · rename_i f c
    have e1 : va = lanesOf ρ f := ha
    have e2 : vb = c := hb
    rw [e1, e2]
    split
    · refine stepOK_same x ρ Γ _ _ hv ?_ (scopedT_scale _ _ f sa)
      show _ = _; rw [wmul_comm, lanes_mul]
    · refine stepOK_same x ρ Γ _ _ hv ?_ sa
      show _ = wmul (Wv ρ f false) c; unfold Wv; rw [if_neg Bool.false_ne_true]
  · rename_i c f
    have e1 : va = c := ha
    have e2 : vb = Wv ρ f true := hb
    refine stepOK_same x ρ Γ _ _ hv ?_ sb
    show _ = _; rw [e1, e2, wmul_comm]
  · rename_i f c
    have e1 : va = Wv ρ f true := ha
    have e2 : vb = c := hb
    refine stepOK_same x ρ Γ _ _ hv ?_ sa
    show _ = _; rw [e1, e2]
  · exact stepOK_none x ρ Γ _

theorem wand_comm (a b : Nat) : wand a b = wand b a := by unfold wand; exact Nat.and_comm _ _
theorem wxor_comm (a b : Nat) : wxor a b = wxor b a := by unfold wxor; exact Nat.xor_comm _ _
theorem wmulmod_comm (a b n : Nat) : wmulmod a b n = wmulmod b a n := by unfold wmulmod; rw [Nat.mul_comm]

/-- The extraction: a fresh variable holds the canonical residue of each lane. -/
theorem extr_ok (x ρ : Nat → Nat → Int) (Γ : List Var) (f : Form) (hv : Valid x ρ Γ) :
    StepOK x ρ Γ (rec (lanesOf ρ f)) (extr Γ f) := by
  intro Γ' r h
  unfold extr at h
  split at h
  · rename_i hc
    cases h
    simp only [Bool.and_eq_true] at hc
    obtain ⟨hsf, hok⟩ := hc
    obtain ⟨t0, t1, t2, t3, hrec, h0, h1, h2, h3⟩ := extract_sound x ρ Γ f hv hsf hok
    generalize hn : Γ.length = n at *
    let ρ' : Nat → Nat → Int := fun i k => if k = n then tsel t0 t1 t2 t3 i else ρ i k
    have hold : ∀ i k, k < n → ρ' i k = ρ i k := by
      intro i k hk; show (if k = n then _ else _) = _; rw [if_neg (by omega)]
    have hnew : ∀ i, ρ' i n = tsel t0 t1 t2 t3 i := by
      intro i; show (if n = n then _ else _) = _; rw [if_pos rfl]
    refine ⟨ρ', ?_, hold, by rw [List.length_append]; omega, ?_, ?_⟩
    · intro k hk
      rw [List.length_append, List.length_singleton, hn] at hk
      by_cases hkn : k < n
      · have e : (Γ ++ [newVar Γ f])[k]'(by rw [List.length_append, List.length_singleton, hn]; exact hk) =
            Γ[k]'(by omega) := List.getElem_append_left (by omega)
        rw [e]
        intro i hi
        rw [hold i k hkn]
        exact hv k (by omega) i hi
      · have hkn' : k = n := by omega
        subst hkn'
        have e : (Γ ++ [newVar Γ f])[k]'(by rw [List.length_append, List.length_singleton, hn]; exact hk) =
            newVar Γ f := by
          rw [List.getElem_append_right (by omega)]
          simp [hn]
        rw [e]
        intro i hi
        rw [hnew i]
        have hmean := meanP_sound Γ (ρ i) (x i) (formA f).t (by
            rw [hn]; exact scoped_map _ aOf f.t hsf) (fun k hk => (hv k hk i hi).2.2)
        have hev : (formA f).eval (ρ i) = (formA f).c + evT (ρ i) (formA f).t := rfl
        simp only [newVar]
        generalize (meanP Γ (formA f).t).2.2 = M2 at hmean ⊢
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
    · show rec (lanesOf ρ f) = lanesOf ρ' ⟨0, [(n, 1)]⟩
      rw [hrec, pk_ipk t0 t1 t2 t3 (by omega) (by omega) (by omega) (by omega)]
      unfold lanesOf Form.eval
      simp only [evT, hnew]
      have e0 : tsel t0 t1 t2 t3 0 = (t0 : Int) := rfl
      have e1 : tsel t0 t1 t2 t3 1 = (t1 : Int) := rfl
      have e2 : tsel t0 t1 t2 t3 2 = (t2 : Int) := rfl
      have e3 : tsel t0 t1 t2 t3 3 = (t3 : Int) := rfl
      rw [e0, e1, e2, e3]
      congr 1 <;> omega
    · simp only [scA, scopedT, List.all_cons, List.all_nil, Bool.and_true, decide_eq_true_eq,
        List.length_append, List.length_singleton]
      omega
  · cases h

theorem stAnd_ok (x ρ : Nat → Nat → Int) (Γ : List Var) (a b : AW) (va vb : Nat) (hv : Valid x ρ Γ)
    (ha : RepW ρ va a) (hb : RepW ρ vb b) (sa : scA Γ.length a = true) (sb : scA Γ.length b = true) :
    StepOK x ρ Γ (wand va vb) (stAnd Γ a b) := by
  unfold stAnd
  split
  · rename_i c f
    split
    · rename_i hc
      refine stepOK_same x ρ Γ _ _ hv ?_ sb
      have e1 : va = c := ha
      have e2 : vb = lanesOf ρ f := hb
      show _ = _; rw [e1, e2, hc]
    · exact stepOK_none x ρ Γ _
  · rename_i f c
    split
    · rename_i hc
      refine stepOK_same x ρ Γ _ _ hv ?_ sa
      have e1 : va = lanesOf ρ f := ha
      have e2 : vb = c := hb
      show _ = _; rw [e1, e2, hc, wand_comm]
    · exact stepOK_none x ρ Γ _
  · rename_i c f
    split
    · rename_i hc
      have e1 : va = c := ha
      have e2 : vb = wmulmod (wand HI (lanesOf ρ f)) SC MX := hb
      have : wand va vb = rec (lanesOf ρ f) := by rw [e1, e2, hc, wmulmod_comm]; rfl
      rw [this]; exact extr_ok x ρ Γ f hv
    · exact stepOK_none x ρ Γ _
  · rename_i f c
    split
    · rename_i hc
      have e1 : va = wmulmod (wand HI (lanesOf ρ f)) SC MX := ha
      have e2 : vb = c := hb
      have : wand va vb = rec (lanesOf ρ f) := by rw [e1, e2, hc, wand_comm, wmulmod_comm]; rfl
      rw [this]; exact extr_ok x ρ Γ f hv
    · exact stepOK_none x ρ Γ _
  · exact stepOK_none x ρ Γ _

theorem stXor_ok (x ρ : Nat → Nat → Int) (Γ : List Var) (a b : AW) (va vb : Nat) (hv : Valid x ρ Γ)
    (ha : RepW ρ va a) (hb : RepW ρ vb b) (sa : scA Γ.length a = true) (sb : scA Γ.length b = true) :
    StepOK x ρ Γ (wxor va vb) (stXor Γ a b) := by
  unfold stXor
  split
  · rename_i c f
    split
    · rename_i hc
      refine stepOK_same x ρ Γ _ _ hv ?_ sb
      have e1 : va = c := ha
      have e2 : vb = lanesOf ρ f := hb
      show _ = _; rw [e1, e2, hc]
    · exact stepOK_none x ρ Γ _
  · rename_i f c
    split
    · rename_i hc
      refine stepOK_same x ρ Γ _ _ hv ?_ sa
      have e1 : va = lanesOf ρ f := ha
      have e2 : vb = c := hb
      show _ = _; rw [e1, e2, hc, wxor_comm]
    · exact stepOK_none x ρ Γ _
  · exact stepOK_none x ρ Γ _

theorem stMod_ok (x ρ : Nat → Nat → Int) (Γ : List Var) (a b : AW) (va vb : Nat) (hv : Valid x ρ Γ)
    (ha : RepW ρ va a) (hb : RepW ρ vb b) (sa : scA Γ.length a = true) (sb : scA Γ.length b = true) :
    StepOK x ρ Γ (wmod va vb) (stMod Γ a b) := by
  unfold stMod
  split
  · rename_i f n K c
    split
    · rename_i hc
      refine stepOK_same x ρ Γ _ _ hv ?_ sa
      have e1 : va = wmul (Wv ρ f n) K := ha
      have e2 : vb = c := hb
      show _ = _; rw [e1, e2, hc]; rfl
    · exact stepOK_none x ρ Γ _
  · exact stepOK_none x ρ Γ _

theorem stShl_ok (x ρ : Nat → Nat → Int) (Γ : List Var) (a b : AW) (va vb : Nat) (hv : Valid x ρ Γ)
    (ha : RepW ρ va a) (hb : RepW ρ vb b) (sa : scA Γ.length a = true) (sb : scA Γ.length b = true) :
    StepOK x ρ Γ (wshl va vb) (stShl Γ a b) := by
  unfold stShl
  split
  · rename_i c f n K
    split
    · rename_i hc
      refine stepOK_same x ρ Γ _ _ hv ?_ sb
      have e1 : va = c := ha
      have e2 : vb = dv ρ f n K := hb
      show _ = _; rw [e1, e2, hc]
    · exact stepOK_none x ρ Γ _
  · exact stepOK_none x ρ Γ _

theorem stOr_ok (x ρ : Nat → Nat → Int) (Γ : List Var) (a b : AW) (va vb : Nat) (hv : Valid x ρ Γ)
    (ha : RepW ρ va a) (hb : RepW ρ vb b) (sa : scA Γ.length a = true) (sb : scA Γ.length b = true) :
    StepOK x ρ Γ (wor va vb) (stOr Γ a b) := by
  unfold stOr
  split
  · rename_i f n K g m L
    refine stepOK_same x ρ Γ _ _ hv ?_ (by simp only [scA, Bool.and_eq_true] at sa sb ⊢; exact ⟨sa, sb⟩)
    have e1 : va = dv ρ f n K := ha
    have e2 : vb = wshl 64 (dv ρ g m L) := hb
    show _ = _; rw [e1, e2]
  · exact stepOK_none x ρ Γ _

theorem stepB_ok (x ρ : Nat → Nat → Int) (Γ : List Var) (o : BOp) (a b : AW) (va vb : Nat) (hv : Valid x ρ Γ)
    (ha : RepW ρ va a) (hb : RepW ρ vb b) (sa : scA Γ.length a = true) (sb : scA Γ.length b = true) :
    StepOK x ρ Γ (o.f va vb) (stepB Γ o a b) := by
  unfold stepB
  split
  · rename_i c1 c2
    have e1 : va = c1 := ha
    have e2 : vb = c2 := hb
    refine stepOK_same x ρ Γ _ _ hv ?_ rfl
    show _ = _; rw [e1, e2]
  · unfold stepO
    cases o with
    | add => exact stAdd_ok x ρ Γ a b va vb hv ha hb sa sb
    | sub => exact stSub_ok x ρ Γ a b va vb hv ha hb sa sb
    | mul => exact stMul_ok x ρ Γ a b va vb hv ha hb sa sb
    | and => exact stAnd_ok x ρ Γ a b va vb hv ha hb sa sb
    | or => exact stOr_ok x ρ Γ a b va vb hv ha hb sa sb
    | xor => exact stXor_ok x ρ Γ a b va vb hv ha hb sa sb
    | shl => exact stShl_ok x ρ Γ a b va vb hv ha hb sa sb
    | shr => exact stepOK_none x ρ Γ _
    | mod => exact stMod_ok x ρ Γ a b va vb hv ha hb sa sb

theorem stepM_ok (x ρ : Nat → Nat → Int) (Γ : List Var) (a b c : AW) (va vb vc : Nat) (hv : Valid x ρ Γ)
    (ha : RepW ρ va a) (hb : RepW ρ vb b) (hc : RepW ρ vc c) (sa : scA Γ.length a = true)
    (sb : scA Γ.length b = true) :
    StepOK x ρ Γ (wmulmod va vb vc) (stepM Γ a b c) := by
  unfold stepM
  split
  · rename_i c1 c2 c3
    have e1 : va = c1 := ha
    have e2 : vb = c2 := hb
    have e3 : vc = c3 := hc
    refine stepOK_same x ρ Γ _ _ hv ?_ rfl
    show _ = _; rw [e1, e2, e3]
  · rename_i f c2 c3
    split
    · rename_i hh
      refine stepOK_same x ρ Γ _ _ hv ?_ sa
      have e1 : va = wand HI (lanesOf ρ f) := ha
      have e2 : vb = c2 := hb
      have e3 : vc = c3 := hc
      show _ = _; rw [e1, e2, e3, hh.1, hh.2]
    · exact stepOK_none x ρ Γ _
  · rename_i c1 f c3
    split
    · rename_i hh
      refine stepOK_same x ρ Γ _ _ hv ?_ sb
      have e1 : va = c1 := ha
      have e2 : vb = wand HI (lanesOf ρ f) := hb
      have e3 : vc = c3 := hc
      show _ = _; rw [e1, e2, e3, hh.1, hh.2, wmulmod_comm]
    · exact stepOK_none x ρ Γ _
  · exact stepOK_none x ρ Γ _

/-! ## Soundness of the run -/

/-- Concrete and abstract lists, entry by entry. -/
def RepWL (ρ : Nat → Nat → Int) : List Nat → List AW → Prop
  | [], [] => True
  | w :: ws, a :: as => RepW ρ w a ∧ RepWL ρ ws as
  | _, _ => False

theorem repWL_getD (ρ : Nat → Nat → Int) : ∀ (ws : List Nat) (as : List AW), RepWL ρ ws as →
    ∀ i, RepW ρ (ws.getD i 0) (as.getD i (.c 0))
  | [], [], _, i => by simp only [List.getD_nil]; rfl
  | w :: ws, a :: as, h, i => by
    cases i with
    | zero => exact h.1
    | succ i => exact repWL_getD ρ ws as h.2 i
  | [], _ :: _, h, _ => h.elim
  | _ :: _, [], h, _ => h.elim

theorem repWL_append (ρ : Nat → Nat → Int) : ∀ (ws : List Nat) (as : List AW) (w : Nat) (a : AW),
    RepWL ρ ws as → RepW ρ w a → RepWL ρ (ws ++ [w]) (as ++ [a])
  | [], [], w, a, _, h => ⟨h, trivial⟩
  | _ :: ws, _ :: as, w, a, h, h' => ⟨h.1, repWL_append ρ ws as w a h.2 h'⟩
  | [], _ :: _, _, _, h, _ => h.elim
  | _ :: _, [], _, _, h, _ => h.elim

theorem repWL_ext (ρ ρ' : Nat → Nat → Int) (n : Nat) (h : ∀ i k, k < n → ρ' i k = ρ i k) :
    ∀ (ws : List Nat) (as : List AW), as.all (scA n) = true → RepWL ρ ws as → RepWL ρ' ws as
  | [], [], _, _ => trivial
  | w :: ws, a :: as, hs, hr => by
    simp only [List.all_cons, Bool.and_eq_true] at hs
    exact ⟨repW_ext ρ ρ' n w a hs.1 h hr.1, repWL_ext ρ ρ' n h ws as hs.2 hr.2⟩
  | [], _ :: _, _, hr => hr.elim
  | _ :: _, [], _, hr => hr.elim

theorem all_mono (n n' : Nat) (h : n ≤ n') (as : List AW) (hs : as.all (scA n) = true) :
    as.all (scA n') = true := by
  rw [List.all_eq_true] at *
  intro a ha
  exact scA_mono n n' h a (hs a ha)

theorem all_getD (n : Nat) (as : List AW) (hs : as.all (scA n) = true) (i : Nat) : scA n (as.getD i (.c 0)) = true := by
  rw [List.getD_eq_getElem?_getD]
  cases h : as[i]? with
  | none => rfl
  | some a => exact List.all_eq_true.mp hs a (List.mem_of_getElem? h)

theorem argA_ok (ρ : Nat → Nat → Int) (n : Nat) (env vals : List Nat) (inp avs : List AW)
    (hi : RepWL ρ env inp) (hsi : inp.all (scA n) = true) (ha : RepWL ρ vals avs) (hsa : avs.all (scA n) = true)
    (a : Arg) : RepW ρ (argV env vals a) (argA inp avs a) ∧ scA n (argA inp avs a) = true := by
  cases a with
  | k v => exact ⟨rfl, rfl⟩
  | r i => exact ⟨repWL_getD ρ env inp hi i, all_getD n inp hsi i⟩
  | v j => exact ⟨repWL_getD ρ vals avs ha j, all_getD n avs hsa j⟩

/-- **Soundness of the abstract run**: some valuation of the variables makes every abstract value represent
    the concrete value of its entry. -/
theorem arunW_sound (x : Nat → Nat → Int) (env : List Nat) (inp : List AW) :
    ∀ (es : List Ent) (Γ : List Var) (ρ : Nat → Nat → Int) (vals : List Nat) (avs : List AW) (Γ' : List Var)
      (avs' : List AW), Valid x ρ Γ → RepWL ρ env inp → inp.all (scA Γ.length) = true → RepWL ρ vals avs →
      avs.all (scA Γ.length) = true → arunW inp Γ es avs = some (Γ', avs') →
      ∃ ρ', Valid x ρ' Γ' ∧ RepWL ρ' (runV env es vals) avs' ∧ avs'.all (scA Γ'.length) = true
  | [], Γ, ρ, vals, avs, Γ', avs', hv, hi, hsi, ha, hsa, h => by
    simp only [arunW, Option.some.injEq, Prod.mk.injEq] at h
    obtain ⟨rfl, rfl⟩ := h
    exact ⟨ρ, hv, ha, hsa⟩
  | e :: es, Γ, ρ, vals, avs, Γ', avs', hv, hi, hsi, ha, hsa, h => by
    simp only [arunW] at h
    split at h
    · rename_i Γ1 r he
      have hstep : StepOK x ρ Γ (entV env vals e) (entA Γ inp avs e) := by
        cases e with
        | bin o a b =>
          obtain ⟨r1, s1⟩ := argA_ok ρ _ env vals inp avs hi hsi ha hsa a
          obtain ⟨r2, s2⟩ := argA_ok ρ _ env vals inp avs hi hsi ha hsa b
          exact stepB_ok x ρ Γ o _ _ _ _ hv r1 r2 s1 s2
        | mm a b c =>
          obtain ⟨r1, s1⟩ := argA_ok ρ _ env vals inp avs hi hsi ha hsa a
          obtain ⟨r2, s2⟩ := argA_ok ρ _ env vals inp avs hi hsi ha hsa b
          obtain ⟨r3, _⟩ := argA_ok ρ _ env vals inp avs hi hsi ha hsa c
          exact stepM_ok x ρ Γ _ _ _ _ _ _ hv r1 r2 r3 s1 s2
      obtain ⟨ρ1, hv1, hold, hlen, hr, hsr⟩ := hstep Γ1 r he
      have hi1 := repWL_ext ρ ρ1 _ hold env inp hsi hi
      have ha1 := repWL_ext ρ ρ1 _ hold vals avs hsa ha
      have ha2 := repWL_append ρ1 vals avs _ r ha1 hr
      have hsa2 : (avs ++ [r]).all (scA Γ1.length) = true := by
        rw [List.all_append, all_mono _ _ hlen avs hsa]
        simp [hsr]
      exact arunW_sound x env inp es Γ1 ρ1 _ _ Γ' avs' hv1 hi1 (all_mono _ _ hlen inp hsi) ha2 hsa2 h
    · cases h

/-- Reading a stored word at an address written in another form. -/
theorem fw_rw_addr {M : Nat → Nat} {a b v w : Nat} (h : wordAt M a = v) (hab : b = a) (hv : v = w) :
    wordAt M b = w := by rw [hab, h, hv]

/-! ## Symbolic runs: the value of an entry as a closed term over the reads -/

/-- Terms over the read words. -/
inductive Tm | k (v : Nat) | rd (i : Nat) | b (o : BOp) (x y : Tm) | m (x y z : Tm)
  deriving DecidableEq, Repr

def Tm.ev (env : List Nat) : Tm → Nat
  | .k v => v
  | .rd i => env.getD i 0
  | .b o x y => o.f (x.ev env) (y.ev env)
  | .m x y z => wmulmod (x.ev env) (y.ev env) (z.ev env)

def argT (vals : List Tm) : Arg → Tm
  | .k v => .k v
  | .r i => .rd i
  | .v j => vals.getD j (.k 0)

def entT (vals : List Tm) : Ent → Tm
  | .bin o a b => .b o (argT vals a) (argT vals b)
  | .mm a b c => .m (argT vals a) (argT vals b) (argT vals c)

/-- The symbolic run: the term of every entry. -/
def runT : List Ent → List Tm → List Tm
  | [], acc => acc
  | e :: es, acc => runT es (acc ++ [entT acc e])

theorem getD_map_ev (env : List Nat) (l : List Tm) (j : Nat) :
    (l.map (Tm.ev env)).getD j 0 = (l.getD j (.k 0)).ev env := by
  simp only [List.getD_eq_getElem?_getD, List.getElem?_map]
  cases l[j]? <;> rfl

theorem entV_map (env : List Nat) (acc : List Tm) (e : Ent) :
    entV env (acc.map (Tm.ev env)) e = (entT acc e).ev env := by
  have ha : ∀ a, argV env (acc.map (Tm.ev env)) a = (argT acc a).ev env := by
    intro a; cases a with
    | k v => rfl
    | r i => rfl
    | v j => exact getD_map_ev env acc j
  cases e with
  | bin o a b => simp only [entV, entT, Tm.ev, ha]
  | mm a b c => simp only [entV, entT, Tm.ev, ha]

theorem runV_map (env : List Nat) : ∀ (es : List Ent) (acc : List Tm),
    runV env es (acc.map (Tm.ev env)) = (runT es acc).map (Tm.ev env)
  | [], acc => rfl
  | e :: es, acc => by
    simp only [runV, runT]
    rw [entV_map, ← runV_map env es (acc ++ [entT acc e]), List.map_append, List.map_cons, List.map_nil]

/-- The value of entry `r` of a run is the value of its term. -/
theorem runV_getD (env : List Nat) (es : List Ent) (r : Nat) (t : Tm) (h : (runT es []).getD r (.k 0) = t) :
    (runV env es []).getD r 0 = t.ev env := by
  have := runV_map env es []
  simp only [List.map_nil] at this
  rw [this, getD_map_ev, h]

end L22d
