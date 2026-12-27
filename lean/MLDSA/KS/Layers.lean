/- SPDX-License-Identifier: MIT
   The first two inverse layers of Noble's schedule, quartet by quartet,
   and the composition with the remaining six layers. -/
import MLDSA.KS.Quartet

namespace MLDSA.KS

/-- Stage s of the inverse schedule, exactly as in `schedule true`. -/
def stageList (stage : Nat) : List Butterfly :=
  let groups := 2 ^ (7 - stage)
  let half := 128 / groups
  (List.range groups).flatMap fun group =>
    let k := 2*groups - 1 - group
    let w := q - zeta k
    (List.range half).map fun offset =>
      let i := 2*half*group + offset
      ⟨i, i+half, w, true⟩

/-- Layers 3 to 8, executed by the shared inverse kernel. -/
def restList : List Butterfly := [2, 3, 4, 5, 6, 7].flatMap stageList

theorem schedule_split : schedule true = stageList 0 ++ (stageList 1 ++ restList) := by
  simp only [schedule, stageList, restList, if_true]
  rfl

def Disj (b c : Butterfly) : Prop := b.i ≠ c.i ∧ b.i ≠ c.j ∧ b.j ≠ c.i ∧ b.j ≠ c.j

instance (b c : Butterfly) : Decidable (Disj b c) := by unfold Disj; infer_instance

def WellFormed (bs : List Butterfly) : Prop :=
  bs.Pairwise Disj ∧ ∀ b ∈ bs, b.i ≠ b.j ∧ b.i < 256 ∧ b.j < 256 ∧ b.inverse = true

set_option maxRecDepth 100000 in
theorem wf0 : WellFormed (stageList 0) := by unfold WellFormed; decide
set_option maxRecDepth 100000 in
theorem wf1 : WellFormed (stageList 1) := by unfold WellFormed; decide

theorem fold_size (bs : List Butterfly) (arr : Array Int) :
    (bs.foldl lazyStep arr).size = arr.size := by
  induction bs generalizing arr with
  | nil => rfl
  | cons b bs ih => rw [List.foldl_cons, ih, lazyStep_size]

theorem fold_untouched (bs : List Butterfly) (arr : Array Int) (k : Nat)
    (hw : ∀ b ∈ bs, b.i < arr.size ∧ b.j < arr.size ∧ b.inverse = true)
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
      lazyStep_get _ _ _ hb.1 hb.2.1 hb.2.2]
    have := hk b (by simp)
    simp [this.1, this.2]

theorem fold_touched (bs : List Butterfly) (arr : Array Int) (hp : bs.Pairwise Disj)
    (hw : ∀ b ∈ bs, b.i ≠ b.j ∧ b.i < arr.size ∧ b.j < arr.size ∧ b.inverse = true)
    (b : Butterfly) (hb : b ∈ bs) :
    (bs.foldl lazyStep arr).getD b.i 0 = arr.getD b.i 0 + arr.getD b.j 0 ∧
    (bs.foldl lazyStep arr).getD b.j 0 = (arr.getD b.i 0 - arr.getD b.j 0) * (b.twiddle : Int) := by
  induction bs generalizing arr with
  | nil => simp at hb
  | cons c bs ih =>
    rw [List.foldl_cons]
    have hc := hw c (by simp)
    have hw' : ∀ d ∈ bs, d.i ≠ d.j ∧ d.i < (lazyStep arr c).size ∧ d.j < (lazyStep arr c).size ∧
        d.inverse = true := fun d hd => by rw [lazyStep_size]; exact hw d (by simp [hd])
    rw [List.pairwise_cons] at hp
    rcases List.mem_cons.mp hb with rfl | hb'
    · have hu : ∀ d ∈ bs, d.i < (lazyStep arr b).size ∧ d.j < (lazyStep arr b).size ∧
          d.inverse = true := fun d hd => (hw' d hd).2
      have dk (k : Nat) (h1 : k = b.i ∨ k = b.j) : ∀ d ∈ bs, d.i ≠ k ∧ d.j ≠ k := by
        intro d hd
        have := hp.1 d hd
        unfold Disj at this
        rcases h1 with rfl | rfl <;> constructor <;> intro e <;> simp_all
      rw [fold_untouched _ _ _ hu (dk _ (Or.inl rfl)), fold_untouched _ _ _ hu (dk _ (Or.inr rfl)),
        lazyStep_get _ _ _ hc.2.1 hc.2.2.1 hc.2.2.2, lazyStep_get _ _ _ hc.2.1 hc.2.2.1 hc.2.2.2]
      simp [hc.1, Ne.symm hc.1]
    · have hd := hp.1 b hb'
      unfold Disj at hd
      obtain ⟨e1, e2⟩ := ih (lazyStep arr c) hp.2 hw' hb'
      rw [e1, e2, lazyStep_get _ _ _ hc.2.1 hc.2.2.1 hc.2.2.2,
        lazyStep_get _ _ _ hc.2.1 hc.2.2.1 hc.2.2.2]
      simp [hd.1, hd.2.1, hd.2.2.1, hd.2.2.2]

theorem mem0a (n : Nat) (hn : n < 64) : (⟨4*n, 4*n+1, tw0 n, true⟩ : Butterfly) ∈ stageList 0 := by
  unfold stageList tw0
  simp only [List.mem_flatMap, List.mem_map, List.mem_range, Nat.reducePow, Nat.reduceDiv, Nat.reduceSub]
  refine ⟨2*n, by omega, 0, by decide, ?_⟩
  have e : 2*128 - 1 - 2*n = 255 - 2*n := by omega
  simp only [Butterfly.mk.injEq, e, and_true]
  try omega

theorem mem0b (n : Nat) (hn : n < 64) : (⟨4*n+2, 4*n+3, tw1 n, true⟩ : Butterfly) ∈ stageList 0 := by
  unfold stageList tw1
  simp only [List.mem_flatMap, List.mem_map, List.mem_range, Nat.reducePow, Nat.reduceDiv, Nat.reduceSub]
  refine ⟨2*n+1, by omega, 0, by decide, ?_⟩
  have e : 2*128 - 1 - (2*n+1) = 254 - 2*n := by omega
  simp only [Butterfly.mk.injEq, e, and_true]
  try omega

theorem mem1 (n : Nat) (hn : n < 64) (o : Nat) (ho : o < 2) :
    (⟨4*n+o, 4*n+o+2, tw2 n, true⟩ : Butterfly) ∈ stageList 1 := by
  unfold stageList tw2
  simp only [List.mem_flatMap, List.mem_map, List.mem_range, Nat.reducePow, Nat.reduceDiv, Nat.reduceSub]
  refine ⟨n, by omega, o, ho, ?_⟩
  have e : 2*64 - 1 - n = 127 - n := by omega
  simp only [Butterfly.mk.injEq, e, and_true]
  try omega

private theorem wf_arr (bs : List Butterfly) (h : WellFormed bs) (arr : Array Int) (hs : arr.size = 256) :
    ∀ b ∈ bs, b.i ≠ b.j ∧ b.i < arr.size ∧ b.j < arr.size ∧ b.inverse = true := by
  intro b hb; have := h.2 b hb; rw [hs]; exact this

/-- Values after the first two inverse layers. -/
theorem two_layers (arr : Array Int) (v : Nat → Int) (hs : arr.size = 256)
    (hv : ∀ k, k < 256 → arr.getD k 0 = v k) (n : Nat) (hn : n < 64) :
    let V := fun r => v (4*n + r)
    let a2 := (stageList 1).foldl lazyStep ((stageList 0).foldl lazyStep arr)
    a2.getD (4*n) 0 = y0 V ∧ a2.getD (4*n+1) 0 = y1 n V ∧
    a2.getD (4*n+2) 0 = y2 n V ∧ a2.getD (4*n+3) 0 = y3 n V := by
  intro V a2
  have hs1 : ((stageList 0).foldl lazyStep arr).size = 256 := by rw [fold_size, hs]
  have a := fold_touched _ _ wf0.1 (wf_arr _ wf0 arr hs) _ (mem0a n hn)
  have b := fold_touched _ _ wf0.1 (wf_arr _ wf0 arr hs) _ (mem0b n hn)
  have c0 := fold_touched _ _ wf1.1 (wf_arr _ wf1 _ hs1) _ (mem1 n hn 0 (by decide))
  have c1 := fold_touched _ _ wf1.1 (wf_arr _ wf1 _ hs1) _ (mem1 n hn 1 (by decide))
  simp only [Nat.add_zero] at a b c0 c1
  rw [hv _ (by omega), hv _ (by omega)] at a b
  have e2 : 4*n+0+2 = 4*n+2 := rfl
  have e3 : 4*n+1+2 = 4*n+3 := rfl
  simp only [e3] at c1
  refine ⟨?_, ?_, ?_, ?_⟩
  · rw [c0.1, a.1, b.1]; rfl
  · rw [c1.1, a.2, b.2]; rfl
  · rw [c0.2, a.1, b.1]; rfl
  · rw [c1.2, a.2, b.2]; rfl

def inRange (b : Butterfly) : Bool := decide (b.i < 256) && decide (b.j < 256)

set_option maxRecDepth 100000 in
theorem stages_in_range : ∀ s, s < 8 → (stageList s).all inRange = true := by decide

private theorem max_fold (l : List Butterfly) (h : ∀ b ∈ l, inRange b = true) :
    l.foldl (fun size s => max size (max s.i s.j + 1)) 256 = 256 := by
  induction l with
  | nil => rfl
  | cons b l ih =>
    rw [List.foldl_cons]
    have hb := h b (by simp)
    simp only [inRange, Bool.and_eq_true, decide_eq_true_eq] at hb
    rw [show max 256 (max b.i b.j + 1) = 256 by omega]
    exact ih (fun c hc => h c (by simp [hc]))

theorem full_size : (schedule true).foldl (fun size s => max size (max s.i s.j + 1)) 256 = 256 := by
  apply max_fold
  have e : schedule true = (List.range 8).flatMap stageList := rfl
  rw [e]
  intro b hb
  simp only [List.mem_flatMap, List.mem_range] at hb
  obtain ⟨s, hs, hb⟩ := hb
  exact List.all_eq_true.mp (stages_in_range s hs) b hb

def start (o : Nat → Nat) : Array Int := Array.ofFn (fun i : Fin 256 => (o i : Int))

theorem ofFn_get (N : Nat) (f : Nat → Nat) (k : Nat) :
    (Array.ofFn (fun i : Fin N => (f i : Int))).getD k 0 = if k < N then (f k : Int) else 0 := by
  simp only [Array.getD_eq_getD_getElem?, Array.getElem?_ofFn]
  split <;> simp_all

/-- Output of the row program for position j, as a function of quartets. -/
structure RowSpec (v : Nat → Nat) (o : Nat → Nat) : Prop where
  quartet : ∀ n, n < 64 →
    let V := fun r => (v (4*n + r) : Int)
    o (4*n) = res (y0 V) ∧ o (4*n+1) = res (y1 n V) ∧
    o (4*n+2) = res (y2 n V) ∧ o (4*n+3) = res (y3 n V)

/-- The remaining six layers applied to the row outputs give Noble's inverse. -/
def fullStart (v : Nat → Nat) : Array Int :=
  Array.ofFn (fun i : Fin ((schedule true).foldl (fun size s => max size (max s.i s.j + 1)) 256) =>
    (v i : Int))

theorem inverse_split (v o : Nat → Nat) (h : RowSpec v o) :
    toCoeffs (nttRead (restList.foldl lazyStep (start o))) = transformE true v := by
  show _ = toCoeffs (nttRead ((schedule true).foldl lazyStep (fullStart v)))
  rw [schedule_split, List.foldl_append, List.foldl_append]
  have hSs : (fullStart v).size = 256 := by rw [fullStart, Array.size_ofFn, full_size]
  have hSv : ∀ k, k < 256 → (fullStart v).getD k 0 = (v k : Int) := by
    intro k hk; rw [fullStart, ofFn_get, full_size, if_pos hk]
  apply congrArg toCoeffs
  funext k
  unfold nttRead
  apply congrArg Int.toNat
  apply fold_residue
  · rw [fold_size, fold_size, hSs]; simp [start]
  · intro i
    by_cases hi : i < 256
    · have hq := h.quartet (i / 4) (by omega)
      have hl := two_layers (fullStart v) (fun k => (v k : Int)) hSs hSv (i / 4) (by omega)
      simp only [] at hq hl
      have cast (y : Int) : ((res y : Nat) : Int) % (q : Int) = y % (q : Int) := by
        unfold res
        rw [Int.toNat_of_nonneg (Int.emod_nonneg _ (by decide))]
        exact Int.emod_emod_of_dvd _ (Int.dvd_refl _)
      have hst : (start o).getD i 0 = (o i : Int) := by
        unfold start; rw [ofFn_get, if_pos hi]
      rw [hst]
      have hd : i = 4*(i/4) + i % 4 := (Nat.div_add_mod i 4).symm
      have hr : i % 4 < 4 := Nat.mod_lt _ (by decide)
      generalize i / 4 = n at hq hl hd
      generalize i % 4 = r at hd hr
      subst hd
      obtain ⟨q0, q1, q2, q3⟩ := hq
      obtain ⟨l0, l1, l2, l3⟩ := hl
      have : r = 0 ∨ r = 1 ∨ r = 2 ∨ r = 3 := by omega
      rcases this with rfl | rfl | rfl | rfl
      · rw [Nat.add_zero, q0, l0, cast]
      · rw [q1, l1, cast]
      · rw [q2, l2, cast]
      · rw [q3, l3, cast]
    · have h1 : (start o).getD i 0 = 0 := by unfold start; rw [ofFn_get, if_neg hi]
      have h2 : ((stageList 1).foldl lazyStep ((stageList 0).foldl lazyStep (fullStart v))).getD i 0 = 0 := by
        simp only [Array.getD_eq_getD_getElem?]
        rw [Array.getElem?_eq_none (by rw [fold_size, fold_size, hSs]; omega)]
        rfl
      rw [h1, h2]

end MLDSA.KS
