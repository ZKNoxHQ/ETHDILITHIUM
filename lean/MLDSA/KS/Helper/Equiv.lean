import MLDSA.KS.Helper.Runs
/-! Equivalence of two formulas by a basis of their linear leaves and a truth table,
    and the order "less precise" on cells and runs. -/
namespace MLDSA.KS.Helper
open MLDSA.KS

def leaves : Form → List Nat → List Nat
  | .lin m _, acc => if m = 0 then acc else m :: acc
  | .not a, acc => leaves a acc
  | .and a b, acc | .or a b, acc | .xor a b, acc => leaves a (leaves b acc)

def reduce (B : List Nat) (v : Nat) : Nat := B.foldl (fun v b => if v.testBit b.log2 then v ^^^ b else v) v

def basisOf (ms : List Nat) : List Nat :=
  ms.foldl (fun B m => let v := reduce B m; if v = 0 then B else B ++ [v]) []

/-- Selection of basis vectors (bit k: vector k), computed by elimination; checked by `xorSel`. -/
def coords (B : List Nat) (v : Nat) : Nat :=
  ((B.zipIdx).foldl (fun (sel, v) (b, k) => if v.testBit b.log2 then (sel ||| 2^k, v ^^^ b) else (sel, v)) (0, v)).1

def xorSel : List Nat → Nat → Nat
  | [], _ => 0
  | b :: B, s => (if s % 2 = 1 then b else 0) ^^^ xorSel B (s / 2)

def selA : List Nat → Nat → Nat → Bool
  | [], _, _ => false
  | _ :: B, s, a => (s % 2 == 1 && a % 2 == 1) ^^ selA B (s / 2) (a / 2)

def evalB (B : List Nat) (asg : Nat) : Form → Bool
  | .lin m c => if m = 0 then c else selA B (coords B m) asg ^^ c
  | .not a => !evalB B asg a
  | .and a b => evalB B asg a && evalB B asg b
  | .or a b => evalB B asg a || evalB B asg b
  | .xor a b => evalB B asg a ^^ evalB B asg b

def formEquiv (f g : Form) : Bool :=
  let ms := leaves f (leaves g [])
  let B := basisOf ms
  ms.all (fun m => xorSel B (coords B m) == m) && B.length ≤ 8 &&
    (List.range (2 ^ B.length)).all fun a => evalB B a f == evalB B a g

def cellLe (c e : Cell) : Bool :=
  match c, e with
  | _, none => true
  | some f, some g => f.beq g || formEquiv f g
  | none, some _ => false

/-- Every run of `v` is covered by runs of `u` whose cells are at least as precise. -/
def leS : Nat → List Seg → List Seg → Bool
  | _, _, [] => true
  | 0, _, _ :: _ => false
  | _ + 1, [], _ :: _ => false
  | n + 1, (a, x) :: u, (b, y) :: v =>
    cellLe x y &&
      (if a = b then leS n u v
       else if a < b then leS n u ((b - a, y) :: v)
       else leS n ((a - b, x) :: u) v)

/-! Soundness. -/

def asgOf (σ : Nat → Bool) : List Nat → Nat
  | [] => 0
  | b :: B => (if par σ b then 1 else 0) + 2 * asgOf σ B

theorem asgOf_lt (σ : Nat → Bool) : ∀ B : List Nat, asgOf σ B < 2 ^ B.length
  | [] => by simp [asgOf]
  | b :: B => by
    have := asgOf_lt σ B
    simp only [asgOf, List.length_cons, Nat.pow_succ]
    split <;> omega

theorem par_xorSel (σ : Nat → Bool) : ∀ (B : List Nat) (s : Nat), par σ (xorSel B s) = selA B s (asgOf σ B)
  | [], _ => par_zero σ
  | b :: B, s => by
    simp only [xorSel, selA, asgOf, par_xor, par_xorSel σ B (s / 2)]
    have e1 : ((if par σ b then 1 else 0) + 2 * asgOf σ B) / 2 = asgOf σ B := by split <;> omega
    rw [e1]
    congr 1
    by_cases hs : s % 2 = 1 <;> cases hp : par σ b <;> simp [hs, hp, par_zero] <;> omega

def LeafOK (B : List Nat) : Form → Prop
  | .lin m _ => m = 0 ∨ xorSel B (coords B m) = m
  | .not a => LeafOK B a
  | .and a b | .or a b | .xor a b => LeafOK B a ∧ LeafOK B b

theorem leaves_ok (B : List Nat) (P : Nat → Prop) (hP : ∀ m, P m → xorSel B (coords B m) = m) :
    ∀ (f : Form) (acc : List Nat), (∀ m ∈ leaves f acc, P m) → LeafOK B f ∧ ∀ m ∈ acc, P m
  | .lin m c, acc, h => by
    simp only [leaves] at h
    split at h
    · exact ⟨Or.inl (by assumption), h⟩
    · exact ⟨Or.inr (hP m (h m (by simp))), fun x hx => h x (by simp [hx])⟩
  | .not a, acc, h => leaves_ok B P hP a acc h
  | .and a b, acc, h | .or a b, acc, h | .xor a b, acc, h => by
    obtain ⟨h1, h2⟩ := leaves_ok B P hP a _ h
    obtain ⟨h3, h4⟩ := leaves_ok B P hP b _ h2
    exact ⟨⟨h1, h3⟩, h4⟩

theorem evalB_ok (σ : Nat → Bool) (B : List Nat) : ∀ f : Form, LeafOK B f → evalF σ f = evalB B (asgOf σ B) f
  | .lin m c, h => by
    simp only [evalF, evalB]
    split
    · next hm => subst hm; simp [par_zero]
    · next hm =>
      rcases h with h | h
      · exact absurd h hm
      · conv => lhs; rw [← h]
        rw [par_xorSel]
  | .not a, h => by simp only [evalF, evalB, evalB_ok σ B a h]
  | .and a b, h => by simp only [evalF, evalB, evalB_ok σ B a h.1, evalB_ok σ B b h.2]
  | .or a b, h => by simp only [evalF, evalB, evalB_ok σ B a h.1, evalB_ok σ B b h.2]
  | .xor a b, h => by simp only [evalF, evalB, evalB_ok σ B a h.1, evalB_ok σ B b h.2]

theorem formEquiv_ok (σ : Nat → Bool) (f g : Form) (h : formEquiv f g = true) : evalF σ f = evalF σ g := by
  simp only [formEquiv, Bool.and_eq_true, List.all_eq_true, beq_iff_eq, decide_eq_true_eq] at h
  obtain ⟨⟨h1, h2⟩, h3⟩ := h
  generalize hB : basisOf (leaves f (leaves g [])) = B at h1 h2 h3
  have hP := fun m (hm : m ∈ leaves f (leaves g [])) => h1 m hm
  obtain ⟨lf, hg⟩ := leaves_ok B _ (fun m hm => hm) f _ hP
  obtain ⟨lg, _⟩ := leaves_ok B _ (fun m hm => hm) g [] hg
  rw [evalB_ok σ B f lf, evalB_ok σ B g lg]
  exact h3 _ (List.mem_range.2 (asgOf_lt σ B))

theorem cellLe_ok (σ : Nat → Bool) (b : Bool) (x y : Cell) (h : cellLe x y = true) (hx : cellOK σ b x) : cellOK σ b y := by
  unfold cellLe at h
  split at h
  · trivial
  · next f g =>
    simp only [Bool.or_eq_true] at h
    simp only [cellOK] at hx ⊢
    rcases h with h | h
    · rw [← Form.beq_eq f g h]; exact hx
    · rw [← formEquiv_ok σ f g h]; exact hx
  · cases h

theorem leS_ok (ρ : Nat → Bool) (bit : Nat → Bool) :
    ∀ (n : Nat) (u v : List Seg) (q : Nat), leS n u v = true → SegsOK ρ bit q u → SegsOK ρ bit q v
  | _, _, [], _, _, _ => trivial
  | 0, _, _ :: _, _, h, _ => by simp [leS] at h
  | _ + 1, [], _ :: _, _, h, _ => by simp [leS] at h
  | n + 1, (a, x) :: u, (b, y) :: v, q, h, ⟨hx1, hx2⟩ => by
    simp only [leS, Bool.and_eq_true] at h
    obtain ⟨hc, h⟩ := h
    split at h
    · next hab =>
      subst hab
      exact ⟨fun j hj => cellLe_ok _ _ x y hc (hx1 j hj), leS_ok ρ bit n u v (q + a) h hx2⟩
    · split at h
      · next _ hlt =>
        have := leS_ok ρ bit n u ((b - a, y) :: v) (q + a) h hx2
        obtain ⟨t1, t2⟩ := this
        refine ⟨fun j hj => ?_, by rw [show q + b = q + a + (b - a) by omega]; exact t2⟩
        by_cases hja : j < a
        · exact cellLe_ok _ _ x y hc (hx1 j hja)
        · have := t1 (j - a) (by omega)
          rw [show q + a + (j - a) = q + j by omega] at this; exact this
      · next hne hlt =>
        refine ⟨fun j hj => cellLe_ok _ _ x y hc (hx1 j (by omega)), ?_⟩
        refine leS_ok ρ bit n ((a - b, x) :: u) v (q + b) h ⟨fun j hj => ?_, ?_⟩
        · have := hx1 (b + j) (by omega); rw [← Nat.add_assoc] at this; exact this
        · rw [show q + b + (a - b) = q + a by omega]; exact hx2

end MLDSA.KS.Helper
