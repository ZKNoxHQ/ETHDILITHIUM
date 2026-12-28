/- SPDX-License-Identifier: MIT
   The six last inverse layers of the kernel against Noble's inverse NTT.

   colWord_hint gives every hint digit of the kernel as UseHint of a
   residue: the exact inverse weights applied to the octet values of one
   lane. That residue and the model's six remaining butterfly stages are
   both linear in the 64 inputs of the lane, modulo q. Each side is put in
   normal form symbolically: the kernel's through a small expression
   language whose normal form is sound modulo q, the model's through the
   closed form of each stage. One kernel check compares the 256 forms.

   resid_eq: the residue of word (c, j), lane l is Noble's scaled inverse
   coefficient 32j + 4c + ρ(l) of the row whose word n holds lanes
   y n 0..3 = positions 4n, 4n+2, 4n+1, 4n+3.
   nibK_noble: the tail's nibble k is hintNoble of that coefficient. -/
import MLDSA.KS.Inv.NobleC7

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

theorem stage_facts (s : Nat) (hs : s ∈ [2, 3, 4, 5, 6, 7]) (k : Nat) (hk : k < 256) :
    bflyOf s k ∈ stageList s ∧ (bflyOf s k).i % 4 = k % 4 ∧ (bflyOf s k).j % 4 = k % 4 := by
  have h := List.all_eq_true.mp (List.all_eq_true.mp stageOK_true s hs) k (List.mem_range.mpr hk)
  simp only [Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at h
  exact ⟨h.1.1, h.1.2, h.2⟩

theorem stage_wf (s : Nat) (hs : s ∈ [2, 3, 4, 5, 6, 7]) : WellFormed (stageList s) := by
  simp only [List.mem_cons, List.mem_nil_iff, or_false] at hs
  rcases hs with rfl | rfl | rfl | rfl | rfl | rfl
  · exact wf2
  · exact wf3
  · exact wf4
  · exact wf5
  · exact wf6
  · exact wf7

theorem bfly_i (s k : Nat) (h : k % (2 * 2 ^ s) < 2 ^ s) : (bflyOf s k).i = k := by
  unfold bflyOf; simp only []; rw [if_pos h]

theorem bfly_j (s k : Nat) (h : ¬ k % (2 * 2 ^ s) < 2 ^ s) : (bflyOf s k).j = k := by
  unfold bflyOf; simp only []; rw [if_neg h]

theorem stage_closed (s : Nat) (hs : s ∈ [2, 3, 4, 5, 6, 7]) (arr : Array Int) (hsz : arr.size = 256)
    (k : Nat) : ((stageList s).foldl lazyStep arr).getD k 0 = stageF s (fun m => arr.getD m 0) k := by
  have wf := stage_wf s hs
  have hw : ∀ b ∈ stageList s, b.i ≠ b.j ∧ b.i < arr.size ∧ b.j < arr.size ∧ b.inverse = true := by
    intro b hb; have := wf.2 b hb; rw [hsz]; exact this
  unfold stageF
  by_cases hk : k < 256
  · rw [if_pos hk]
    obtain ⟨hb, _, _⟩ := stage_facts s hs k hk
    have ft := fold_touched _ arr wf.1 hw _ hb
    by_cases hh : k % (2 * 2 ^ s) < 2 ^ s
    · rw [if_pos hh]
      have e := ft.1
      rw [bfly_i s k hh] at e
      rw [e, bfly_i s k hh]
    · rw [if_neg hh]
      have e := ft.2
      rw [bfly_j s k hh] at e
      rw [e, bfly_j s k hh]
  · rw [if_neg hk]
    simp only [Array.getD_eq_getD_getElem?]
    rw [Array.getElem?_eq_none (by rw [fold_size, hsz]; omega)]
    rfl

theorem rest_split : restList = stageList 2 ++ (stageList 3 ++ (stageList 4 ++ (stageList 5 ++
    (stageList 6 ++ stageList 7)))) := by
  simp only [restList, List.flatMap_cons, List.flatMap_nil, List.append_nil]

theorem rest_closed (arr : Array Int) (hsz : arr.size = 256) (k : Nat) :
    (restList.foldl lazyStep arr).getD k 0 = compF (fun m => arr.getD m 0) k := by
  rw [rest_split, List.foldl_append, List.foldl_append, List.foldl_append, List.foldl_append,
    List.foldl_append]
  have sz (s : Nat) (a : Array Int) (h : a.size = 256) : ((stageList s).foldl lazyStep a).size = 256 := by
    rw [fold_size, h]
  have m2 : (2 : Nat) ∈ [2, 3, 4, 5, 6, 7] := by decide
  have m3 : (3 : Nat) ∈ [2, 3, 4, 5, 6, 7] := by decide
  have m4 : (4 : Nat) ∈ [2, 3, 4, 5, 6, 7] := by decide
  have m5 : (5 : Nat) ∈ [2, 3, 4, 5, 6, 7] := by decide
  have m6 : (6 : Nat) ∈ [2, 3, 4, 5, 6, 7] := by decide
  have m7 : (7 : Nat) ∈ [2, 3, 4, 5, 6, 7] := by decide
  generalize h2 : (stageList 2).foldl lazyStep arr = a2
  have s2 : a2.size = 256 := by rw [← h2]; exact sz 2 arr hsz
  have f2 : (fun m => a2.getD m 0) = stageF 2 (fun m => arr.getD m 0) := by
    funext m; rw [← h2]; exact stage_closed 2 m2 arr hsz m
  generalize h3 : (stageList 3).foldl lazyStep a2 = a3
  have s3 : a3.size = 256 := by rw [← h3]; exact sz 3 a2 s2
  have f3 : (fun m => a3.getD m 0) = stageF 3 (fun m => a2.getD m 0) := by
    funext m; rw [← h3]; exact stage_closed 3 m3 a2 s2 m
  generalize h4 : (stageList 4).foldl lazyStep a3 = a4
  have s4 : a4.size = 256 := by rw [← h4]; exact sz 4 a3 s3
  have f4 : (fun m => a4.getD m 0) = stageF 4 (fun m => a3.getD m 0) := by
    funext m; rw [← h4]; exact stage_closed 4 m4 a3 s3 m
  generalize h5 : (stageList 5).foldl lazyStep a4 = a5
  have s5 : a5.size = 256 := by rw [← h5]; exact sz 5 a4 s4
  have f5 : (fun m => a5.getD m 0) = stageF 5 (fun m => a4.getD m 0) := by
    funext m; rw [← h5]; exact stage_closed 5 m5 a4 s4 m
  generalize h6 : (stageList 6).foldl lazyStep a5 = a6
  have s6 : a6.size = 256 := by rw [← h6]; exact sz 6 a5 s5
  have f6 : (fun m => a6.getD m 0) = stageF 6 (fun m => a5.getD m 0) := by
    funext m; rw [← h6]; exact stage_closed 6 m6 a5 s5 m
  rw [stage_closed 7 m7 a6 s6 k, f6, f5, f4, f3, f2]
  rfl

theorem stageL_sound (s : Nat) (hs : s ∈ [2, 3, 4, 5, 6, 7]) (X : Nat → Int) (f : Nat → Int)
    (F : Nat → List Int) (h : ∀ k, f k = evV (F k) (ctx X k)) :
    ∀ k, stageF s f k = evV (stageL s F k) (ctx X k) := by
  intro k
  unfold stageF stageL
  by_cases hk : k < 256
  · rw [if_pos hk, if_pos hk]
    obtain ⟨_, hi, hj⟩ := stage_facts s hs k hk
    have ci : ctx X (bflyOf s k).i = ctx X k := by funext n; simp only [ctx, hi]
    have cj : ctx X (bflyOf s k).j = ctx X k := by funext n; simp only [ctx, hj]
    rw [h (bflyOf s k).i, h (bflyOf s k).j, ci, cj]
    split
    · rw [evV_vadd]
    · rw [evV_vscale, evV_vadd, evV_vscale]
      rw [Int.mul_comm]
      congr 1
      omega
  · rw [if_neg hk, if_neg hk]; rfl

theorem compL_sound (X : Nat → Int) (f : Nat → Int) (F : Nat → List Int)
    (h : ∀ k, f k = evV (F k) (ctx X k)) : ∀ k, compF f k = evV (compL F k) (ctx X k) := by
  have s2 := stageL_sound 2 (by decide) X _ _ h
  have s3 := stageL_sound 3 (by decide) X _ _ s2
  have s4 := stageL_sound 4 (by decide) X _ _ s3
  have s5 := stageL_sound 5 (by decide) X _ _ s4
  have s6 := stageL_sound 6 (by decide) X _ _ s5
  exact stageL_sound 7 (by decide) X _ _ s6

theorem chkK_all (k : Nat) (hk : k < 256) : chkK k = true := by
  have get (a : Nat) (h : chkRange a 32 = true) (i : Nat) (hi : i < 32) : chkK (a + i) = true :=
    List.all_eq_true.mp h i (List.mem_range.mpr hi)
  have e (a : Nat) (h : chkRange a 32 = true) (ha : a ≤ k) (hk : k < a + 32) : chkK k = true := by
    have := get a h (k - a) (by omega); rwa [show a + (k - a) = k by omega] at this
  rcases (show k < 32 ∨ (32 ≤ k ∧ k < 64) ∨ (64 ≤ k ∧ k < 96) ∨ (96 ≤ k ∧ k < 128) ∨ (128 ≤ k ∧ k < 160) ∨
      (160 ≤ k ∧ k < 192) ∨ (192 ≤ k ∧ k < 224) ∨ 224 ≤ k by omega) with h | h | h | h | h | h | h | h
  · exact e 0 chk0 (by omega) (by omega)
  · exact e 32 chk1 h.1 (by omega)
  · exact e 64 chk2 h.1 (by omega)
  · exact e 96 chk3 h.1 (by omega)
  · exact e 128 chk4 h.1 (by omega)
  · exact e 160 chk5 h.1 (by omega)
  · exact e 192 chk6 h.1 (by omega)
  · exact e 224 chk7 h (by omega)

/-! ## Main results -/

theorem rho_rho (l : Nat) (hl : l < 4) : rho (rho l) = l := by
  rcases (show l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3 by omega) with rfl | rfl | rfl | rfl <;> rfl

theorem rho_lt' (l : Nat) (hl : l < 4) : rho l < 4 := by
  rcases (show l = 0 ∨ l = 1 ∨ l = 2 ∨ l = 3 by omega) with rfl | rfl | rfl | rfl <;> decide

theorem model_form (y : Nat → Nat → Nat) (k : Nat) :
    (restList.foldl lazyStep (start (oOf y))).getD k 0 =
      evV (compL F0 k) (ctx (fun m => (oOf y m : Int)) k) := by
  have hsz : (start (oOf y)).size = 256 := by simp [start]
  rw [rest_closed _ hsz]
  apply compL_sound
  intro m
  unfold F0 start
  rw [ofFn_get]
  split
  · rename_i hm
    rw [evV_unit 64 _ _ (by omega)]
    simp only [ctx]
    rw [show 4 * (m / 4) + m % 4 = m by omega]
  · rfl

theorem toCoeffs_getD (v : Poly) (k : Nat) (hk : k < 256) : (toCoeffs v).getD k 0 = v k := by
  unfold toCoeffs
  rw [Array.getD_eq_getD_getElem?, Array.getElem?_ofFn, dif_pos hk]
  rfl

theorem resid_eq (y : Nat → Nat → Nat) (c j l : Nat) (hc : c < 8) (hj : j < 8) (hl : l < 4) :
    Phase.residue (Phase.dot (Phase.inverse (outOf j)) (Phase.operands (outOf j) (colV (uu y) c l) 0)) =
      invScaled (vOf y) (32 * j + 4 * c + rho l) := by
  have hr := rho_lt' l hl
  generalize hk : 32 * j + 4 * c + rho l = k
  have hk256 : k < 256 := by omega
  have hc' : k % 32 / 4 = c := by omega
  have hj' : k / 32 = j := by omega
  have hr' : k % 4 = rho l := by omega
  have hchk := chkK_all k hk256
  unfold chkK at hchk
  rw [hc', hj'] at hchk
  simp only [Bool.and_eq_true, decide_eq_true_eq] at hchk
  obtain ⟨⟨hok, hcst⟩, hall⟩ := hchk
  -- the kernel side
  have hx : ctx (fun m => (oOf y m : Int)) k = fun n => (y n l : Int) := by
    funext n
    simp only [ctx, oOf, hr']
    rw [show (4 * n + rho l) / 4 = n by omega, show (4 * n + rho l) % 4 = rho l by omega, rho_rho l hl]
  have hs := LE.sound (sE c j) (fun n => (y n l : Int)) hok
  rw [sE_eval] at hs
  have hm := evV_mod _ (fun n => (y n l : Int)) hall
  rw [evV_vadd, evV_vscale] at hm
  have hmod := model_form y k
  rw [hx] at hmod
  -- the model side
  have hv : (vOf y).getD k 0 = nttRead (restList.foldl lazyStep (start (oOf y))) k :=
    toCoeffs_getD _ k hk256
  unfold invScaled Phase.residue
  rw [hv]
  generalize restList.foldl lazyStep (start (oOf y)) = arrF at hmod ⊢
  unfold nttRead
  rw [hmod]
  generalize Phase.dot _ _ = S at hs ⊢
  generalize evV (compL F0 k) (fun n => (y n l : Int)) = M at hm ⊢
  generalize evV (sE c j).lin (fun n => (y n l : Int)) = L at hs hm
  generalize (sE c j).cst = C at hs hcst
  have q0 : (0 : Int) ≤ M % 8380417 := Int.emod_nonneg _ (by decide)
  have e1 : ((M % 8380417).toNat : Int) = M % 8380417 := Int.toNat_of_nonneg q0
  have key : S % 8380417 = (((M % 8380417).toNat * 8347681 % 8380417 : Nat) : Int) := by
    rw [Int.natCast_emod, Int.natCast_mul, e1]
    omega
  show (S % 8380417).toNat = (M % 8380417).toNat * 8347681 % 8380417
  rw [key, Int.toNat_natCast]

/-- A 64-bit digit of a word, bits 59..63. -/
theorem digit_cell (W l : Nat) : (Phase.digit (W : Int) l).toNat / 2 ^ 59 = W / 2 ^ (64 * l + 59) % 32 := by
  have hd : ∀ (W l : Nat), Phase.digit (W : Int) l = ((W / 2 ^ (64 * l) % 2 ^ 64 : Nat) : Int) := by
    intro W l
    induction l generalizing W with
    | zero =>
      simp only [Phase.digit, Phase.B, Nat.mul_zero, Nat.pow_zero, Nat.div_one]
      rfl
    | succ l ih =>
      simp only [Phase.digit, Phase.B]
      have e : (W : Int) / 18446744073709551616 = ((W / 2 ^ 64 : Nat) : Int) := by
        rw [Int.natCast_ediv]; rfl
      rw [e, ih, Nat.div_div_eq_div_mul, ← Nat.pow_add]
      congr 4
      omega
  rw [hd, Int.toNat_natCast, Nat.pow_add, ← Nat.div_div_eq_div_mul]
  generalize W / 2 ^ (64 * l) = A
  rw [show (2 : Nat) ^ 64 = 2 ^ 59 * 32 by decide, Nat.mod_mul_right_div_self]

theorem nibK_noble (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417) (mask k : Nat) (hk : k < 256) :
    nibK y mask k = hintNoble .l65 (invScaled (vOf y) k) (mask.testBit k) := by
  have hl : k % 4 < 4 := Nat.mod_lt _ (by decide)
  have hrl := rho_lt' (k % 4) hl
  have hw := colWord_hint .l65 y hy (k % 32 / 4) (k / 32) (by omega) (by omega) (rho (k % 4)) hrl
    (mask.testBit k)
  rw [resid_eq y _ _ _ (by omega) (by omega) hrl, rho_rho _ hl,
    show 32 * (k / 32) + 4 * (k % 32 / 4) + k % 4 = k by omega] at hw
  rw [← hw]
  unfold nibK cellOf Phase.fromDigit
  simp only [Level.m, show (16 : Nat) ≠ 44 by decide, if_false, Nat.reducePow]
  rw [← digit_cell]


end MLDSA.KS.Inv
