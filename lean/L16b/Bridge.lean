/- SPDX-License-Identifier: MIT
   L16b: the integer reference of the forward kernel is L16a's word-level `fwdE` (sring/fwd.py `body`):
   the expressions of the 64 outputs of `fwdRef` equal those of `fwdE` up to the order of the operands of
   ADD, MUL, AND and MULMOD (kernel check `bridgeOK`). `S16a` is L16a/Spec.lean (frozen spec, copied
   verbatim, namespace `L16a` renamed `L16b.S16a`; tools/l16b_gen.py --check compares them). -/
import L16b.FwdSem
import L16b.S16a
set_option autoImplicit false

namespace L16b
inductive Ex where
  | x (v : Nat) | k (c : Nat)
  | add (a b : Ex) | sub (a b : Ex) | mul (a b : Ex) | band (a b : Ex) | mm (a b : Ex)
deriving Repr, DecidableEq

open MLDSA.KS in
def Ex.eval (X : Nat → Nat) : Ex → Nat
  | .x v => X v
  | .k c => c
  | .add a b => wadd (a.eval X) (b.eval X)
  | .sub a b => wsub (a.eval X) (b.eval X)
  | .mul a b => wmul (a.eval X) (b.eval X)
  | .band a b => wand (a.eval X) (b.eval X)
  | .mm a b => wmulmod (a.eval X) (b.eval X) (2 ^ 224 + 1)


/-- The environment is kept last value first: value i of n is at position n - 1 - i. -/
def look (n : Nat) (env : List Ex) (i : Nat) : Ex := env.getD (n - 1 - i) (.k 0)

def rArg (n : Nat) (env : List Ex) : Arg → Ex
  | .v i => look n env i
  | .k c => .k c

def argIn (n : Nat) : Arg → Bool
  | .v i => decide (i < n)
  | .k _ => true

def rStep (n : Nat) (env : List Ex) : PI → Option (List Ex)
  | .bin o a b =>
    if !(argIn n a && argIn n b) then none else
    if o = 1 then some (.add (rArg n env a) (rArg n env b) :: env)
    else if o = 2 then some (.mul (rArg n env a) (rArg n env b) :: env)
    else if o = 3 then some (.sub (rArg n env a) (rArg n env b) :: env)
    else if o = 0x16 then some (.band (rArg n env a) (rArg n env b) :: env) else none
  | .mm a b m => if !(argIn n a && argIn n b) then none else
    if m = .v 2 then some (.mm (rArg n env a) (rArg n env b) :: env) else none
  | _ => none

def rRun : Nat → List Ex → List PI → Option (Nat × List Ex)
  | n, env, [] => some (n, env)
  | n, env, p :: l => match rStep n env p with
    | some e => rRun (n + 1) e l
    | none => none

/-- The inputs of the reference model as expressions (`fwdEnv`). -/
def exI (i : Nat) : Ex := if i < 24 then .k (residVals.getD i 0) else if i < 29 then .k 0 else .x (i - 29)

def rEnv0 : List Ex := ((List.range 93).map exI).reverse

def eqC : Ex → Ex → Bool
  | .x a, .x b => a == b
  | .k a, .k b => a == b
  | .add a b, .add c d => (eqC a c && eqC b d) || (eqC a d && eqC b c)
  | .mul a b, .mul c d => (eqC a c && eqC b d) || (eqC a d && eqC b c)
  | .band a b, .band c d => (eqC a c && eqC b d) || (eqC a d && eqC b c)
  | .mm a b, .mm c d => (eqC a c && eqC b d) || (eqC a d && eqC b c)
  | .sub a b, .sub c d => eqC a c && eqC b d
  | _, _ => false

open S16a in
def phaseE (e : Ex) : Ex := .band (.mul (.band e (.k HIGH)) (.k q)) (.k LOU)

open S16a in
def zdft8E (inv : Bool) (x : Nat → Ex) (k : Nat) : Ex :=
  let m0 := Ex.sub (x 0) (x 4)
  let p0 := Ex.add (x 0) (x 4)
  let r2 := Ex.mm (.add (x 2) (x 6)) (.k (Zr 2))
  let a2 := Ex.add m0 r2
  let a3 := Ex.sub m0 r2
  let p2 := Ex.sub (x 2) (x 6)
  let a0 := Ex.add p0 p2
  let a1 := Ex.sub p0 p2
  let p1 := Ex.sub (x 1) (x 5)
  let m1 := Ex.add (x 1) (x 5)
  let r3 := Ex.mm (.add (x 3) (x 7)) (.k (Zr 2))
  let s2 := Ex.mm (.add m1 r3) (.k (Zr 1))
  let b3 := Ex.sub m1 r3
  let s3 := Ex.mm b3 (.k (Zr 3))
  let p3 := Ex.sub (x 3) (x 7)
  let b0 := Ex.add p1 p3
  let b1 := Ex.sub p1 p3
  let s1 := Ex.mm b1 (.k (Zr 2))
  let k' := if inv then (8 - k) % 8 else k
  match k' with
  | 0 => .add a0 b0
  | 4 => .sub a0 b0
  | 1 => .add a2 s2
  | 5 => .sub a2 s2
  | 2 => .add a1 s1
  | 6 => .sub a1 s1
  | 3 => .add a3 s3
  | _ => .sub a3 s3

open S16a in
def liftedE (j K L : Nat) (x : Ex) : Ex :=
  if j = 0 then .add x (.k (K * ONES)) else if j = 1 then .add x (.k L) else x

open S16a in
def fwdIn1E (b a : Nat) : Ex := liftedE a K1 (LIFT1 * NP) (.mm (.x (8 * a + b)) (.k (fwdTwist (8 * a + b))))
open S16a in
def fwdT2E (k b : Nat) : Ex := liftedE b K2 (LIFT1 * NP) (.mm (phaseE (zdft8E false (fwdIn1E b) k)) (.k (fwdTwiddle k b)))
def fwdEE (n : Nat) : Ex := phaseE (zdft8E false (fun b => fwdT2E (n % 8) b) (n / 8))


open MLDSA.KS MLDSA.KS.Evm

theorem eqC_sound (X : Nat → Nat) : ∀ (a b : Ex), eqC a b = true → a.eval X = b.eval X := by
  intro a
  induction a with
  | x v => intro b h; cases b <;> simp_all [eqC, Ex.eval]
  | k c => intro b h; cases b <;> simp_all [eqC, Ex.eval]
  | add a1 a2 ih1 ih2 =>
    intro b h; cases b <;> simp only [eqC, Bool.false_eq_true, Bool.or_eq_true, Bool.and_eq_true] at h
    rename_i c d
    rcases h with ⟨h1, h2⟩ | ⟨h1, h2⟩
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2]
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2, wadd, Nat.add_comm]
  | sub a1 a2 ih1 ih2 =>
    intro b h; cases b <;> simp only [eqC, Bool.false_eq_true, Bool.and_eq_true] at h
    simp only [Ex.eval, ih1 _ h.1, ih2 _ h.2]
  | mul a1 a2 ih1 ih2 =>
    intro b h; cases b <;> simp only [eqC, Bool.false_eq_true, Bool.or_eq_true, Bool.and_eq_true] at h
    rcases h with ⟨h1, h2⟩ | ⟨h1, h2⟩
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2]
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2, wmul, Nat.mul_comm]
  | band a1 a2 ih1 ih2 =>
    intro b h; cases b <;> simp only [eqC, Bool.false_eq_true, Bool.or_eq_true, Bool.and_eq_true] at h
    rcases h with ⟨h1, h2⟩ | ⟨h1, h2⟩
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2]
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2, wand, Nat.and_comm]
  | mm a1 a2 ih1 ih2 =>
    intro b h; cases b <;> simp only [eqC, Bool.false_eq_true, Bool.or_eq_true, Bool.and_eq_true] at h
    rcases h with ⟨h1, h2⟩ | ⟨h1, h2⟩
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2]
    · simp only [Ex.eval, ih1 _ h1, ih2 _ h2, wmulmod, Nat.mul_comm]

/-- The values of a state are the expressions of an environment. -/
def ERep (X : Nat → Nat) (c : CS) (env : List Ex) : Prop :=
  ∀ i, i < c.n → c.ρ i = (look c.n env i).eval X

theorem rArg_eval (X : Nat → Nat) (c : CS) (env : List Ex) (h : ERep X c env) (a : Arg)
    (ha : argIn c.n a = true) : aval c.ρ a = (rArg c.n env a).eval X := by
  cases a with
  | v i => simp only [argIn, decide_eq_true_eq] at ha; exact h i ha
  | k _ => rfl

theorem look_cons (n : Nat) (env : List Ex) (e : Ex) (i : Nat) (hi : i < n + 1) :
    look (n + 1) (e :: env) i = if i = n then e else look n env i := by
  unfold look
  split
  · rename_i h; subst h; simp
  · rename_i h
    rw [show n + 1 - 1 - i = (n - 1 - i) + 1 by omega]
    rfl

theorem erep_cons (X : Nat → Nat) (c : CS) (env : List Ex) (h : ERep X c env) (e : Ex) :
    ERep X ⟨upd c.ρ c.n (e.eval X), c.mem, c.n + 1⟩ (e :: env) := by
  intro i hi
  have hi' : i < c.n + 1 := hi
  show upd c.ρ c.n (e.eval X) i = (look (c.n + 1) (e :: env) i).eval X
  rw [look_cons _ _ _ _ hi']
  simp only [upd]
  split
  · rfl
  · exact h i (by omega)

theorem rStep_sound (X : Nat → Nat) (c : CS) (env env' : List Ex) (p : PI) (h : ERep X c env)
    (h2 : c.ρ 2 = 2 ^ 224 + 1) (hs : rStep c.n env p = some env') : ERep X (evalPI c p) env' := by
  cases p with
  | bin o a b =>
    simp only [rStep] at hs
    split at hs
    · cases hs
    · rename_i hab
      simp only [Bool.not_eq_true', Bool.not_eq_false, Bool.and_eq_true] at hab
      have ea := rArg_eval X c env h a hab.1
      have eb := rArg_eval X c env h b hab.2
      have key : ∀ e : Ex, e.eval X = binop o (aval c.ρ a) (aval c.ρ b) → env' = e :: env →
          ERep X (evalPI c (.bin o a b)) env' := by
        intro e he hv; subst hv
        show ERep X ⟨upd c.ρ c.n (binop o (aval c.ρ a) (aval c.ρ b)), c.mem, c.n + 1⟩ _
        rw [← he]; exact erep_cons X c env h e
      split at hs
      · rename_i ho; subst ho; cases hs; exact key _ (by simp [Ex.eval, binop, ea, eb]) rfl
      split at hs
      · rename_i ho; subst ho; cases hs; exact key _ (by simp [Ex.eval, binop, ea, eb]) rfl
      split at hs
      · rename_i ho; subst ho; cases hs; exact key _ (by simp [Ex.eval, binop, ea, eb]) rfl
      split at hs
      · rename_i ho; subst ho; cases hs; exact key _ (by simp [Ex.eval, binop, ea, eb]) rfl
      · cases hs
  | mm a b m =>
    simp only [rStep] at hs
    split at hs
    · cases hs
    · rename_i hab
      simp only [Bool.not_eq_true', Bool.not_eq_false, Bool.and_eq_true] at hab
      split at hs
      · rename_i hm; subst hm; cases hs
        have ea := rArg_eval X c env h a hab.1
        have eb := rArg_eval X c env h b hab.2
        show ERep X ⟨upd c.ρ c.n (wmulmod (aval c.ρ a) (aval c.ρ b) (c.ρ 2)), c.mem, c.n + 1⟩ _
        rw [h2, ea, eb]
        exact erep_cons X c env h (.mm (rArg c.n env a) (rArg c.n env b))
      · cases hs
  | ld a => cases hs
  | st a x => cases hs

theorem rRun_sound (X : Nat → Nat) (l : List PI) : ∀ (c : CS) (env : List Ex) (n' : Nat) (env' : List Ex),
    ERep X c env → c.ρ 2 = 2 ^ 224 + 1 → 3 ≤ c.n →
    rRun c.n env l = some (n', env') → n' = (evalL c l).n ∧ ERep X (evalL c l) env' := by
  induction l with
  | nil => intro c env n' env' h _ _ hs; cases hs; exact ⟨rfl, h⟩
  | cons p l ih =>
    intro c env n' env' h h2 h3 hs
    simp only [rRun] at hs
    split at hs
    · rename_i e he
      have hr := rStep_sound X c env e p h h2 he
      have hn : (evalPI c p).n = c.n + 1 := by
        cases p <;> simp only [rStep] at he <;> (repeat' split at he) <;> (try cases he) <;> rfl
      have h2' : (evalPI c p).ρ 2 = 2 ^ 224 + 1 := by
        cases p <;> simp only [rStep] at he <;> (repeat' split at he) <;> (try cases he) <;>
          simp only [evalPI, upd] <;> rw [if_neg (by omega)] <;> exact h2
      rw [← hn] at hs
      exact ih (evalPI c p) e n' env' hr h2' (by omega) hs
    · cases hs

/-- The kernel check: the 64 outputs of the reference program are L16a's `fwdE` (up to commutativity). -/
def bridgeOK : Bool :=
  match rRun 93 rEnv0 (lowerAll fwdN0 fwdRef) with
  | some (n, env) => (List.range 64).all fun k => decide (fwdE.getD k 0 < n) &&
      eqC (look n env (fwdE.getD k 0)) (fwdEE k)
  | none => false


/-! The expressions of L16a's word-level forward kernel evaluate to it. -/
theorem W_eq : W = S16a.W256 := by unfold W S16a.W256; rfl
theorem q_eq : q = S16a.q := rfl
theorem phase_gen (x H Q L : Nat) : wand (wmul (wand x H) Q) L = (x &&& H) * Q % S16a.W256 &&& L := by
  unfold wand wmul; rw [W_eq]
theorem phaseE_eval (X : Nat → Nat) (e : Ex) : (phaseE e).eval X = S16a.phaseU (e.eval X) := by
  unfold phaseE
  rw [Ex.eval, Ex.eval, Ex.eval, Ex.eval, Ex.eval, Ex.eval]
  unfold S16a.phaseU
  rw [phase_gen, q_eq]
theorem add256_eq (a b : Nat) : S16a.add256 a b = wadd a b := by unfold S16a.add256 wadd; rw [W_eq]
theorem sub256_eq (a b : Nat) : S16a.sub256 a b = wsub a b := by unfold S16a.sub256 wsub; rw [W_eq]
theorem mulmod_eq (a b : Nat) : S16a.mulmod a b = wmulmod a b (2 ^ 224 + 1) := by
  unfold S16a.mulmod wmulmod S16a.NP; rw [if_neg (by decide)]

theorem zdft8E_eval (X : Nat → Nat) (inv : Bool) (x : Nat → Ex) (k : Nat) :
    (zdft8E inv x k).eval X = S16a.zdft8 inv (fun j => (x j).eval X) k := by
  unfold zdft8E S16a.zdft8
  generalize (if inv then (8 - k) % 8 else k) = k'
  rcases k' with _ | _ | _ | _ | _ | _ | _ | k' <;>
    simp only [Ex.eval, add256_eq, sub256_eq, mulmod_eq]
theorem liftedE_eval (X : Nat → Nat) (j K L : Nat) (e : Ex) :
    (liftedE j K L e).eval X = S16a.lifted j K L (e.eval X) := by
  unfold liftedE S16a.lifted
  split
  · rw [Ex.eval, Ex.eval, add256_eq]
  · split
    · rw [Ex.eval, Ex.eval, add256_eq]
    · rfl

theorem fwdIn1E_eval (X : Nat → Nat) (b : Nat) : (fun a => (fwdIn1E b a).eval X) = S16a.fwdIn1 X b := by
  funext a
  unfold fwdIn1E S16a.fwdIn1
  rw [liftedE_eval, Ex.eval, Ex.eval, Ex.eval, mulmod_eq]

theorem fwdT2E_eval (X : Nat → Nat) (k : Nat) : (fun b => (fwdT2E k b).eval X) = S16a.fwdT2 X k := by
  funext b
  unfold fwdT2E S16a.fwdT2
  rw [liftedE_eval, Ex.eval, Ex.eval, mulmod_eq, phaseE_eval, zdft8E_eval, fwdIn1E_eval]

theorem fwdEE_eval (X : Nat → Nat) (n : Nat) : (fwdEE n).eval X = S16a.fwdE X n := by
  unfold fwdEE S16a.fwdE
  rw [phaseE_eval, zdft8E_eval, fwdT2E_eval]


end L16b
