/- SPDX-License-Identifier: MIT
   The state of Noble's forward NTT after six stages, position by position:
   modulo q it is the packed vector of the position's word applied to the 64
   inputs of the position's class modulo 4 (s6_packed). -/
import MLDSA.KS.Fwd.Stages0

namespace MLDSA.KS.Fwd
open MLDSA MLDSA.KS MLDSA.KS.Inv

theorem fstage_facts (s : Nat) (hs : s ∈ [0, 1, 2, 3, 4, 5]) (k : Nat) (hk : k < 256) :
    fbfly s k ∈ fwdStage s ∧ (fbfly s k).i % 4 = k % 4 ∧ (fbfly s k).j % 4 = k % 4 := by
  have h := List.all_eq_true.mp (List.all_eq_true.mp fstageOK_true s hs) k (List.mem_range.mpr hk)
  simp only [Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at h
  exact ⟨h.1.1, h.1.2, h.2⟩

theorem glink_facts (s : Nat) (hs : s ∈ [0, 1, 2, 3, 4, 5]) (k : Nat) (hk : k < 256) :
    (fbfly s k).i / 4 = gI s (k / 4) ∧ (fbfly s k).j / 4 = gJ s (k / 4) ∧
    (fbfly s k).twiddle = gW s (k / 4) ∧
    decide (k % (2 * 2 ^ (7 - s)) < 2 ^ (7 - s)) = gPlus s (k / 4) ∧
    gW s (k / 4) ≤ 8380417 ∧ (fbfly s k).i < 256 ∧ (fbfly s k).j < 256 := by
  have h := List.all_eq_true.mp (List.all_eq_true.mp glinkOK_true s hs) k (List.mem_range.mpr hk)
  simp only [Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at h
  exact ⟨h.1.1.1.1.1.1, h.1.1.1.1.1.2, h.1.1.1.1.2, h.1.1.1.2, h.1.1.2, h.1.2, h.2⟩

theorem fstage_wf (s : Nat) (hs : s ∈ [0, 1, 2, 3, 4, 5]) : WellFormedF (fwdStage s) := by
  simp only [List.mem_cons, List.mem_nil_iff, or_false] at hs
  rcases hs with rfl | rfl | rfl | rfl | rfl | rfl
  · exact fwf0
  · exact fwf1
  · exact fwf2
  · exact fwf3
  · exact fwf4
  · exact fwf5

theorem fbfly_i (s k : Nat) (h : k % (2 * 2 ^ (7 - s)) < 2 ^ (7 - s)) : (fbfly s k).i = k := by
  unfold fbfly; simp only []; rw [if_pos h]

theorem fbfly_j (s k : Nat) (h : ¬ k % (2 * 2 ^ (7 - s)) < 2 ^ (7 - s)) : (fbfly s k).j = k := by
  unfold fbfly; simp only []; rw [if_neg h]

theorem fstage_closed (s : Nat) (hs : s ∈ [0, 1, 2, 3, 4, 5]) (arr : Array Int) (hsz : arr.size = 256)
    (k : Nat) : ((fwdStage s).foldl lazyStep arr).getD k 0 = fstageF s (fun m => arr.getD m 0) k := by
  have wf := fstage_wf s hs
  have hw : ∀ b ∈ fwdStage s, b.i ≠ b.j ∧ b.i < arr.size ∧ b.j < arr.size ∧ b.inverse = false := by
    intro b hb; have := wf.2 b hb; rw [hsz]; exact this
  unfold fstageF
  by_cases hk : k < 256
  · rw [if_pos hk]
    obtain ⟨hb, _, _⟩ := fstage_facts s hs k hk
    have ft := fold_touched_f _ arr wf.1 hw _ hb
    by_cases hh : k % (2 * 2 ^ (7 - s)) < 2 ^ (7 - s)
    · rw [if_pos hh]
      have e := ft.1
      rw [fbfly_i s k hh] at e
      rw [e, fbfly_i s k hh]
    · rw [if_neg hh]
      have e := ft.2
      rw [fbfly_j s k hh] at e
      rw [e, fbfly_j s k hh]
  · rw [if_neg hk]
    simp only [Array.getD_eq_getD_getElem?]
    rw [Array.getElem?_eq_none (by rw [fold_size, hsz]; omega)]
    rfl

theorem first_split : fwdFirst = fwdStage 0 ++ (fwdStage 1 ++ (fwdStage 2 ++ (fwdStage 3 ++
    (fwdStage 4 ++ fwdStage 5)))) := by
  simp only [fwdFirst, List.flatMap_cons, List.flatMap_nil, List.append_nil]

theorem first_closed (arr : Array Int) (hsz : arr.size = 256) (k : Nat) :
    (fwdFirst.foldl lazyStep arr).getD k 0 = fcompF (fun m => arr.getD m 0) k := by
  rw [first_split, List.foldl_append, List.foldl_append, List.foldl_append, List.foldl_append,
    List.foldl_append]
  have sz (s : Nat) (a : Array Int) (h : a.size = 256) : ((fwdStage s).foldl lazyStep a).size = 256 := by
    rw [fold_size, h]
  have m0 : (0 : Nat) ∈ [0, 1, 2, 3, 4, 5] := by decide
  have m1 : (1 : Nat) ∈ [0, 1, 2, 3, 4, 5] := by decide
  have m2 : (2 : Nat) ∈ [0, 1, 2, 3, 4, 5] := by decide
  have m3 : (3 : Nat) ∈ [0, 1, 2, 3, 4, 5] := by decide
  have m4 : (4 : Nat) ∈ [0, 1, 2, 3, 4, 5] := by decide
  have m5 : (5 : Nat) ∈ [0, 1, 2, 3, 4, 5] := by decide
  generalize h0 : (fwdStage 0).foldl lazyStep arr = a0
  have s0 : a0.size = 256 := by rw [← h0]; exact sz 0 arr hsz
  have f0 : (fun m => a0.getD m 0) = fstageF 0 (fun m => arr.getD m 0) := by
    funext m; rw [← h0]; exact fstage_closed 0 m0 arr hsz m
  generalize h1 : (fwdStage 1).foldl lazyStep a0 = a1
  have s1 : a1.size = 256 := by rw [← h1]; exact sz 1 a0 s0
  have f1 : (fun m => a1.getD m 0) = fstageF 1 (fun m => a0.getD m 0) := by
    funext m; rw [← h1]; exact fstage_closed 1 m1 a0 s0 m
  generalize h2 : (fwdStage 2).foldl lazyStep a1 = a2
  have s2 : a2.size = 256 := by rw [← h2]; exact sz 2 a1 s1
  have f2 : (fun m => a2.getD m 0) = fstageF 2 (fun m => a1.getD m 0) := by
    funext m; rw [← h2]; exact fstage_closed 2 m2 a1 s1 m
  generalize h3 : (fwdStage 3).foldl lazyStep a2 = a3
  have s3 : a3.size = 256 := by rw [← h3]; exact sz 3 a2 s2
  have f3 : (fun m => a3.getD m 0) = fstageF 3 (fun m => a2.getD m 0) := by
    funext m; rw [← h3]; exact fstage_closed 3 m3 a2 s2 m
  generalize h4 : (fwdStage 4).foldl lazyStep a3 = a4
  have s4 : a4.size = 256 := by rw [← h4]; exact sz 4 a3 s3
  have f4 : (fun m => a4.getD m 0) = fstageF 4 (fun m => a3.getD m 0) := by
    funext m; rw [← h4]; exact fstage_closed 4 m4 a3 s3 m
  rw [fstage_closed 5 m5 a4 s4 k, f4, f3, f2, f1, f0]
  rfl

theorem range_map_getD (n : Nat) (g : Nat → Nat) (i : Nat) (h : i < n) :
    ((List.range n).map g).getD i 0 = g i := by
  simp [List.getD, List.getElem?_map, List.getElem?_range h]

/-- Every position is the packed vector of its word applied to its class. -/
def TInv (X : Nat → Int) (T : List Nat) (β : Nat) (f : Nat → Int) : Prop :=
  ∀ k, k < 256 → Means (T.getD (k / 4) 0) β (ctx X k) (f k)

theorem gstep_inv (s : Nat) (hs : s ∈ [0, 1, 2, 3, 4, 5]) (X : Nat → Int) (T : List Nat) (β : Nat)
    (f : Nat → Int) (h : TInv X T β f) :
    TInv X ((List.range 64).map (gstep s T)) (β + 8380417 * β) (fstageF s f) := by
  intro k hk
  rw [range_map_getD 64 _ _ (by omega)]
  obtain ⟨hi, hj, hw, hp, hwq, hi2, hj2⟩ := glink_facts s hs k hk
  obtain ⟨_, ci, cj⟩ := fstage_facts s hs k hk
  have ei : ctx X (fbfly s k).i = ctx X k := by funext n; simp only [ctx, ci]
  have ej : ctx X (fbfly s k).j = ctx X k := by funext n; simp only [ctx, cj]
  have Mi := h (fbfly s k).i hi2
  have Mj := h (fbfly s k).j hj2
  rw [ei, hi] at Mi
  rw [ej, hj] at Mj
  unfold fstageF gstep
  rw [if_pos hk, hw]
  by_cases hh : k % (2 * 2 ^ (7 - s)) < 2 ^ (7 - s)
  · rw [if_pos hh]
    have hp' : gPlus s (k / 4) = true := by rw [← hp]; exact decide_eq_true hh
    rw [hp', if_pos rfl]
    have M : Means (T.getD (gI s (k / 4)) 0 + gW s (k / 4) * T.getD (gJ s (k / 4)) 0) (β + 8380417 * β)
        (ctx X k) (f (fbfly s k).i + (gW s (k / 4) : Int) * f (fbfly s k).j) :=
      (Mi.add (Mj.nscale (gW s (k / 4)))).mono (by
        have := Nat.mul_le_mul_right β hwq; omega)
    exact M.congr (by rw [Int.mul_comm])
  · rw [if_neg hh]
    have hp' : gPlus s (k / 4) = false := by rw [← hp]; exact decide_eq_false hh
    rw [hp', if_neg Bool.false_ne_true]
    have M : Means (T.getD (gI s (k / 4)) 0 + (8380417 - gW s (k / 4)) * T.getD (gJ s (k / 4)) 0)
        (β + 8380417 * β) (ctx X k)
        (f (fbfly s k).i + ((8380417 - gW s (k / 4) : Nat) : Int) * f (fbfly s k).j) :=
      (Mi.add (Mj.nscale (8380417 - gW s (k / 4)))).mono (by
        have := Nat.mul_le_mul_right β (Nat.sub_le 8380417 (gW s (k / 4))); omega)
    refine M.congr ?_
    have ec : ((8380417 - gW s (k / 4) : Nat) : Int) = 8380417 - (gW s (k / 4) : Int) := by omega
    rw [ec, Int.sub_mul, Int.mul_comm (f (fbfly s k).j) _]
    generalize (gW s (k / 4) : Int) * f (fbfly s k).j = z
    generalize f (fbfly s k).j = fj
    omega

theorem gtab_inv (v : Nat → Nat) :
    TInv (fun m => (v m : Int)) (gtab 6) (gbound 6) (fcompF (fun m => (startF v).getD m 0)) := by
  have base : TInv (fun m => (v m : Int)) (gtab 0) (gbound 0) (fun m => (startF v).getD m 0) := by
    intro k hk
    show Means (((List.range 64).map (PB ^ ·)).getD (k / 4) 0) 1 _ _
    rw [range_map_getD 64 _ _ (by omega)]
    have e : (startF v).getD k 0 = ctx (fun m => (v m : Int)) k (k / 4) := by
      unfold startF
      rw [ofFn_get, full_size_f, if_pos hk]
      simp only [ctx]
      rw [show 4 * (k / 4) + k % 4 = k by omega]
    show Means (PB ^ (k / 4)) 1 _ ((startF v).getD k 0)
    rw [e]
    exact Means.unit (k / 4) (by omega) _
  have s0 := gstep_inv 0 (by decide) _ _ _ _ base
  have s1 := gstep_inv 1 (by decide) _ _ _ _ s0
  have s2 := gstep_inv 2 (by decide) _ _ _ _ s1
  have s3 := gstep_inv 3 (by decide) _ _ _ _ s2
  have s4 := gstep_inv 4 (by decide) _ _ _ _ s3
  exact gstep_inv 5 (by decide) _ _ _ _ s4

/-- Position k of the state after six forward stages. -/
theorem s6_packed (v : Nat → Nat) (k : Nat) (hk : k < 256) :
    (s6 v).getD k 0 % 8380417 =
      evP 64 ((gtab 6).getD (k / 4) 0) (ctx (fun m => (v m : Int)) k) % 8380417 := by
  have hsz : (startF v).size = 256 := by rw [startF, Array.size_ofFn, full_size_f]
  unfold s6
  rw [first_closed _ hsz]
  exact (gtab_inv v k hk).evP gbound6

end MLDSA.KS.Fwd
