/- SPDX-License-Identifier: MIT
   The last two layers of Noble's forward NTT, quartet by quartet. The
   forward kernel computes the first six layers and the terminal kernel
   the last two. -/
import MLDSA.KS.Layers

namespace MLDSA.KS
open MLDSA

/-- Stage s of the forward schedule, exactly as in `schedule false`. -/
def fwdStage (stage : Nat) : List Butterfly :=
  let groups := 2 ^ stage
  let half := 128 / groups
  (List.range groups).flatMap fun group =>
    let k := groups + group
    let w := zeta k
    (List.range half).map fun offset =>
      let i := 2*half*group + offset
      ⟨i, i+half, w, false⟩

def fwdFirst : List Butterfly := [0, 1, 2, 3, 4, 5].flatMap fwdStage

theorem fwd_split : schedule false = fwdFirst ++ (fwdStage 6 ++ fwdStage 7) := by
  have e : schedule false = (List.range 8).flatMap fwdStage := rfl
  have r : List.range 8 = [0, 1, 2, 3, 4, 5] ++ [6, 7] := rfl
  rw [e, r, List.flatMap_append]
  simp only [fwdFirst, List.flatMap_cons, List.flatMap_nil, List.append_nil]

def WellFormedF (bs : List Butterfly) : Prop :=
  bs.Pairwise Disj ∧ ∀ b ∈ bs, b.i ≠ b.j ∧ b.i < 256 ∧ b.j < 256 ∧ b.inverse = false

set_option maxRecDepth 100000 in
theorem wf6 : WellFormedF (fwdStage 6) := by unfold WellFormedF; decide
set_option maxRecDepth 100000 in
theorem wf7 : WellFormedF (fwdStage 7) := by unfold WellFormedF; decide

theorem fold_untouched_f (bs : List Butterfly) (arr : Array Int) (k : Nat)
    (hw : ∀ b ∈ bs, b.i < arr.size ∧ b.j < arr.size ∧ b.inverse = false)
    (hk : ∀ b ∈ bs, b.i ≠ k ∧ b.j ≠ k) :
    (bs.foldl lazyStep arr).getD k 0 = arr.getD k 0 := by
  induction bs generalizing arr with
  | nil => rfl
  | cons b bs ih =>
    rw [List.foldl_cons]
    have hb := hw b (by simp)
    rw [ih (lazyStep arr b) (fun c hc => by
          rw [lazyStep_size]; exact hw c (by simp [hc]))
        (fun c hc => hk c (by simp [hc])),
      lazyStep_get_fwd _ _ _ hb.1 hb.2.1 hb.2.2]
    have := hk b (by simp)
    simp [this.1, this.2]

theorem fold_touched_f (bs : List Butterfly) (arr : Array Int) (hp : bs.Pairwise Disj)
    (hw : ∀ b ∈ bs, b.i ≠ b.j ∧ b.i < arr.size ∧ b.j < arr.size ∧ b.inverse = false)
    (b : Butterfly) (hb : b ∈ bs) :
    (bs.foldl lazyStep arr).getD b.i 0 = arr.getD b.i 0 + arr.getD b.j 0 * (b.twiddle : Int) ∧
    (bs.foldl lazyStep arr).getD b.j 0 = arr.getD b.i 0 - arr.getD b.j 0 * (b.twiddle : Int) := by
  induction bs generalizing arr with
  | nil => simp at hb
  | cons c bs ih =>
    rw [List.foldl_cons]
    have hc := hw c (by simp)
    have hw' : ∀ d ∈ bs, d.i ≠ d.j ∧ d.i < (lazyStep arr c).size ∧ d.j < (lazyStep arr c).size ∧
        d.inverse = false := fun d hd => by rw [lazyStep_size]; exact hw d (by simp [hd])
    rw [List.pairwise_cons] at hp
    rcases List.mem_cons.mp hb with rfl | hb'
    · have hu : ∀ d ∈ bs, d.i < (lazyStep arr b).size ∧ d.j < (lazyStep arr b).size ∧
          d.inverse = false := fun d hd => (hw' d hd).2
      have dk (k : Nat) (h1 : k = b.i ∨ k = b.j) : ∀ d ∈ bs, d.i ≠ k ∧ d.j ≠ k := by
        intro d hd
        have := hp.1 d hd
        unfold Disj at this
        rcases h1 with rfl | rfl <;> constructor <;> intro e <;> simp_all
      rw [fold_untouched_f _ _ _ hu (dk _ (Or.inl rfl)), fold_untouched_f _ _ _ hu (dk _ (Or.inr rfl)),
        lazyStep_get_fwd _ _ _ hc.2.1 hc.2.2.1 hc.2.2.2, lazyStep_get_fwd _ _ _ hc.2.1 hc.2.2.1 hc.2.2.2]
      simp [hc.1, Ne.symm hc.1]
    · have hd := hp.1 b hb'
      unfold Disj at hd
      obtain ⟨e1, e2⟩ := ih (lazyStep arr c) hp.2 hw' hb'
      rw [e1, e2, lazyStep_get_fwd _ _ _ hc.2.1 hc.2.2.1 hc.2.2.2,
        lazyStep_get_fwd _ _ _ hc.2.1 hc.2.2.1 hc.2.2.2]
      simp [hd.1, hd.2.1, hd.2.2.1, hd.2.2.2]

def w6 (n : Nat) : Nat := zeta (64 + n)
def wa (n : Nat) : Nat := zeta (128 + 2*n)
def wb (n : Nat) : Nat := zeta (129 + 2*n)

section
variable (n : Nat) (v : Nat → Int)
def f0 := v 0 + v 2 * ((w6 n : Nat) : Int)
def f1 := v 1 + v 3 * ((w6 n : Nat) : Int)
def f2 := v 0 - v 2 * ((w6 n : Nat) : Int)
def f3 := v 1 - v 3 * ((w6 n : Nat) : Int)
def fy0 := f0 n v + f1 n v * ((wa n : Nat) : Int)
def fy1 := f0 n v - f1 n v * ((wa n : Nat) : Int)
def fy2 := f2 n v + f3 n v * ((wb n : Nat) : Int)
def fy3 := f2 n v - f3 n v * ((wb n : Nat) : Int)
end

theorem mem6 (n : Nat) (hn : n < 64) (o : Nat) (ho : o < 2) :
    (⟨4*n+o, 4*n+o+2, w6 n, false⟩ : Butterfly) ∈ fwdStage 6 := by
  unfold fwdStage w6
  simp only [List.mem_flatMap, List.mem_map, List.mem_range, Nat.reducePow, Nat.reduceDiv]
  refine ⟨n, by omega, o, ho, ?_⟩
  simp only [Butterfly.mk.injEq, and_true]
  try omega

theorem mem7 (n : Nat) (hn : n < 64) (o : Nat) (ho : o < 2) :
    (⟨4*n+2*o, 4*n+2*o+1, zeta (128 + (2*n + o)), false⟩ : Butterfly) ∈ fwdStage 7 := by
  unfold fwdStage
  simp only [List.mem_flatMap, List.mem_map, List.mem_range, Nat.reducePow, Nat.reduceDiv]
  refine ⟨2*n+o, by omega, 0, by decide, ?_⟩
  simp only [Butterfly.mk.injEq, and_true]
  try omega

private theorem wf_arrF (bs : List Butterfly) (h : WellFormedF bs) (arr : Array Int) (hs : arr.size = 256) :
    ∀ b ∈ bs, b.i ≠ b.j ∧ b.i < arr.size ∧ b.j < arr.size ∧ b.inverse = false := by
  intro b hb; have := h.2 b hb; rw [hs]; exact this

/-- Values after the last two forward layers. -/
theorem two_fwd (arr : Array Int) (hs : arr.size = 256) (n : Nat) (hn : n < 64) :
    let V := fun r => arr.getD (4*n + r) 0
    let a2 := (fwdStage 7).foldl lazyStep ((fwdStage 6).foldl lazyStep arr)
    a2.getD (4*n) 0 = fy0 n V ∧ a2.getD (4*n+1) 0 = fy1 n V ∧
    a2.getD (4*n+2) 0 = fy2 n V ∧ a2.getD (4*n+3) 0 = fy3 n V := by
  intro V a2
  have hs1 : ((fwdStage 6).foldl lazyStep arr).size = 256 := by rw [fold_size, hs]
  have a := fold_touched_f _ _ wf6.1 (wf_arrF _ wf6 arr hs) _ (mem6 n hn 0 (by decide))
  have b := fold_touched_f _ _ wf6.1 (wf_arrF _ wf6 arr hs) _ (mem6 n hn 1 (by decide))
  have c0 := fold_touched_f _ _ wf7.1 (wf_arrF _ wf7 _ hs1) _ (mem7 n hn 0 (by decide))
  have c1 := fold_touched_f _ _ wf7.1 (wf_arrF _ wf7 _ hs1) _ (mem7 n hn 1 (by decide))
  simp only [Nat.add_zero, Nat.mul_zero, Nat.mul_one] at a b c0 c1
  have e1 : 4*n+0+2 = 4*n+2 := rfl
  have e2 : 4*n+1+2 = 4*n+3 := rfl
  have e3 : 4*n+2+1 = 4*n+3 := rfl
  have e4 : 128 + (2*n+1) = 129 + 2*n := by omega
  simp only [e1, e2, e3, e4] at a b c0 c1
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [c0.1, a.1, b.1]; rfl
  · rw [c0.2, a.1, b.1]; rfl
  · rw [c1.1, a.2, b.2]; rfl
  · rw [c1.2, a.2, b.2]; rfl

set_option maxRecDepth 100000 in
theorem fwd_in_range : ∀ s, s < 8 → (fwdStage s).all inRange = true := by decide

theorem full_size_f : (schedule false).foldl (fun size s => max size (max s.i s.j + 1)) 256 = 256 := by
  have gen (l : List Butterfly) (h : ∀ b ∈ l, inRange b = true) :
      l.foldl (fun size s => max size (max s.i s.j + 1)) 256 = 256 := by
    induction l with
    | nil => rfl
    | cons b l ih =>
      rw [List.foldl_cons]
      have hb := h b (by simp)
      simp only [inRange, Bool.and_eq_true, decide_eq_true_eq] at hb
      rw [show max 256 (max b.i b.j + 1) = 256 by omega]
      exact ih (fun c hc => h c (by simp [hc]))
  apply gen
  have e : schedule false = (List.range 8).flatMap fwdStage := rfl
  rw [e]
  intro b hb
  simp only [List.mem_flatMap, List.mem_range] at hb
  obtain ⟨s, hs, hb⟩ := hb
  exact List.all_eq_true.mp (fwd_in_range s hs) b hb

def startF (v : Nat → Nat) : Array Int :=
  Array.ofFn (fun i : Fin ((schedule false).foldl (fun size s => max size (max s.i s.j + 1)) 256) =>
    (v i : Int))

/-- State after the six layers of the forward kernel. -/
def s6 (v : Nat → Nat) : Array Int := fwdFirst.foldl lazyStep (startF v)

theorem s6_size (v : Nat → Nat) : (s6 v).size = 256 := by
  rw [s6, fold_size, startF, Array.size_ofFn, full_size_f]

section
local notation "Q" => (q : Int)

theorem fy_cong (n : Nat) (V U : Nat → Int) (h : ∀ r, r < 4 → V r % Q = U r % Q) :
    fy0 n V % Q = fy0 n U % Q ∧ fy1 n V % Q = fy1 n U % Q ∧
    fy2 n V % Q = fy2 n U % Q ∧ fy3 n V % Q = fy3 n U % Q := by
  have h0 := h 0 (by decide); have h1 := h 1 (by decide)
  have h2 := h 2 (by decide); have h3 := h 3 (by decide)
  have g0 : f0 n V % Q = f0 n U % Q := add_cong h0 (mul_cong h2 rfl)
  have g1 : f1 n V % Q = f1 n U % Q := add_cong h1 (mul_cong h3 rfl)
  have g2 : f2 n V % Q = f2 n U % Q := sub_cong h0 (mul_cong h2 rfl)
  have g3 : f3 n V % Q = f3 n U % Q := sub_cong h1 (mul_cong h3 rfl)
  exact ⟨add_cong g0 (mul_cong g1 rfl), sub_cong g0 (mul_cong g1 rfl),
    add_cong g2 (mul_cong g3 rfl), sub_cong g2 (mul_cong g3 rfl)⟩

/-- Outputs of the terminal stage, as a function of the quartet index. -/
structure FwdSpec (v : Nat → Nat) (o : Nat → Nat) : Prop where
  quartet : ∀ n, n < 64 → ∃ V : Nat → Int,
    (∀ r, r < 4 → V r % Q = (s6 v).getD (4*n + r) 0 % Q) ∧
    o (4*n) = res (fy0 n V) ∧ o (4*n+1) = res (fy1 n V) ∧
    o (4*n+2) = res (fy2 n V) ∧ o (4*n+3) = res (fy3 n V)

theorem transform_fwd (v : Nat → Nat) : transformE false v = toCoeffs (nttRead ((fwdStage 7).foldl lazyStep
      ((fwdStage 6).foldl lazyStep (s6 v)))) := by
  have h1 : transformE false v = toCoeffs (nttRead ((schedule false).foldl lazyStep (startF v))) := by
    unfold transformE; rw [nttEvmArray_def']; rfl
  rw [h1, fwd_split, List.foldl_append, List.foldl_append]
  rfl

theorem toCoeffs_get (f : Poly) (k : Nat) (hk : k < 256) : (toCoeffs f).getD k 0 = f k := by
  unfold toCoeffs
  simp only [Array.getD_eq_getD_getElem?, Array.getElem?_ofFn, hk, dif_pos, Option.getD_some]

/-- The terminal outputs are Noble's forward transform. -/
theorem forward_split (v o : Nat → Nat) (h : FwdSpec v o) (k : Nat) (hk : k < 256) :
    o k = (transformE false v).getD k 0 := by
  rw [transform_fwd, toCoeffs_get _ _ hk]
  obtain ⟨V, hV, q0, q1, q2, q3⟩ := h.quartet (k / 4) (by omega)
  have hl := two_fwd (s6 v) (s6_size v) (k / 4) (by omega)
  have hc := fy_cong (k/4) V _ hV
  have cast (y z : Int) (hyz : y % Q = z % Q) : res y = (z % Q).toNat := by unfold res; rw [hyz]
  have hd : k = 4*(k/4) + k % 4 := (Nat.div_add_mod k 4).symm
  have hr : k % 4 < 4 := Nat.mod_lt _ (by decide)
  unfold nttRead
  generalize k / 4 = n at hV q0 q1 q2 q3 hl hc hd
  generalize k % 4 = r at hd hr
  subst hd
  obtain ⟨l0, l1, l2, l3⟩ := hl
  obtain ⟨c0, c1, c2, c3⟩ := hc
  have : r = 0 ∨ r = 1 ∨ r = 2 ∨ r = 3 := by omega
  rcases this with rfl | rfl | rfl | rfl
  · rw [Nat.add_zero, q0, l0]; exact cast _ _ c0
  · rw [q1, l1]; exact cast _ _ c1
  · rw [q2, l2]; exact cast _ _ c2
  · rw [q3, l3]; exact cast _ _ c3

end
end MLDSA.KS
