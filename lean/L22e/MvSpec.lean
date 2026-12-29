/- SPDX-License-Identifier: MIT
   L22e: **`_matvecRowDotMem` arithmetic**. After the sixteen iterations (`mvMem … 16`, L21d), output word n holds the
   canonical residues of the first two inverse layers of the row dot products Σ_j Â_j·ẑ_j − ĉ·t̂ at positions
   4n .. 4n+3 (`RowSpec` of MLDSA.KS.Layers), so the remaining six layers give Noble's / FIPS 204's NTT⁻¹ of the row
   (`MLDSA.KS.inverse_split`). -/
import L22e.MvIter
import MLDSA.KS.Layers
import L21d.Kernels
set_option autoImplicit false

namespace L22e
open MLDSA MLDSA.KS MLDSA.KS.Inv MLDSA.KS.Evm L21d L19f
open MLDSA.KS.Evm3 (Env3)
open L21d.K (lane)

theorem wordAt_mst_ne (m : Nat → Nat) (a v b : Nat) (h : a + 32 ≤ b ∨ b + 32 ≤ a) :
    wordAt (mstore m a v) b = wordAt m b :=
  wordAt_ext _ _ b (fun x h1 h2 => by rw [L21d.mstore_out m a v x (by omega)])

theorem pk_lt (a b c d : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64) (hd : d < 2 ^ 64) :
    pk a b c d < 2 ^ 256 := by
  unfold pk; omega

theorem outLanes_lt (x0 x1 x2 x3 u0 u1 v0 v1 w0 w1 : Nat) : outLanes x0 x1 x2 x3 u0 u1 v0 v1 w0 w1 < 2 ^ 256 := by
  unfold outLanes; exact pk_lt _ _ _ _ (mod_q_lt _) (mod_q_lt _) (mod_q_lt _) (mod_q_lt _)

/-- Later iterations leave the words of iteration k alone. -/
theorem later (E : Env3) (pa t1 pz pd tq ret : Nat) (L : MvLay pa t1 pz pd tq) (mem : Nat → Nat) (k s : Nat)
    (hk : k < 16) (hs : s < 4) :
    ∀ j, k + 1 ≤ j → j ≤ 16 → wordAt (mvMem E pa t1 pz pd tq ret mem j) (pd + 128 * k + 32 * s) =
      wordAt (mvMem E pa t1 pz pd tq ret mem (k + 1)) (pd + 128 * k + 32 * s) := by
  have L' := L
  obtain ⟨pa0, pa1, t10, t11, pz0, pz1, pd0, pd1, tq0, tq1, d1, d2, d3, d4⟩ := L'
  intro j
  induction j with
  | zero => intro h; omega
  | succ j ih =>
    intro h1 h2
    by_cases hj : j = k
    · subst hj; rfl
    · rw [← ih (by omega) (by omega)]
      have hw : wadd (pa + 64 * j) (wsub t1 pa) = t1 + 64 * j := wadd_wsub pa t1 (64 * j) (by omega) (by omega)
      apply wordAt_ext
      intro x hx1 hx2
      show mvBody_mem E _ _ _ _ _ _ _ _ x = _
      exact mvBody_mem_fr E (pa + 64 * j) (wsub t1 pa) (pz + 256 * j) (pd + 128 * j) (tq + 96 * j) (pd + 2048) ret _
        (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by rw [hw]; omega) (by rw [hw]; omega)
        (by omega) (by omega) (by omega) (by omega) (by rw [hw]; omega) (by omega) x
        (fun c hc => by simp at hc; omega) (by omega)

set_option maxHeartbeats 4000000 in
/-- The word of slot s of iteration k after the loop. -/
theorem word_k (E : Env3) (pa t1 pz pd tq ret : Nat) (L : MvLay pa t1 pz pd tq) (mem : Nat → Nat)
    (A Z : Nat → Nat → Nat) (I : MvIn mem pa t1 pz tq A Z) (k s : Nat) (hk : k < 16) (hs : s < 4) :
    wordAt (mvMem E pa t1 pz pd tq ret mem 16) (pd + 128 * k + 32 * s) =
      outK A Z (TW.getD (96 + 3 * k) 0) (TW.getD (96 + 3 * k + 1) 0) (TW.getD (96 + 3 * k + 2) 0) k s := by
  have L' := L
  obtain ⟨pa0, pa1, t10, t11, pz0, pz1, pd0, pd1, tq0, tq1, d1, d2, d3, d4⟩ := L'
  rw [later E pa t1 pz pd tq ret L mem k s hk hs 16 (by omega) (Nat.le_refl _), iter_eq E pa t1 pz pd tq ret L mem A Z I k hk]
  have r0 : wordAt (mvMem E pa t1 pz pd tq ret mem k) (tq + 96 * k) = TW.getD (96 + 3 * k) 0 := by
    rw [rdM E pa t1 pz pd tq ret L mem k (by omega) _ (by omega) (by omega),
      show tq + 96 * k = tq + 32 * (3 * k) by omega]
    exact I.tab _ (by omega)
  have r1 : wordAt (mvMem E pa t1 pz pd tq ret mem k) (wadd (tq + 96 * k) 32) = TW.getD (96 + 3 * k + 1) 0 := by
    rw [wadd_c _ 32 (by omega), rdM E pa t1 pz pd tq ret L mem k (by omega) _ (by omega) (by omega),
      show tq + 96 * k + 32 = tq + 32 * (3 * k + 1) by omega, I.tab _ (by omega), Nat.add_assoc]
  have r2 : wordAt (mvMem E pa t1 pz pd tq ret mem k) (wadd (tq + 96 * k) 64) = TW.getD (96 + 3 * k + 2) 0 := by
    rw [wadd_c _ 64 (by omega), rdM E pa t1 pz pd tq ret L mem k (by omega) _ (by omega) (by omega),
      show tq + 96 * k + 64 = tq + 32 * (3 * k + 2) by omega, I.tab _ (by omega), Nat.add_assoc]
  rw [r0, r1, r2, wadd_c (pd + 128 * k) 32 (by omega), wadd_c (pd + 128 * k) 64 (by omega),
    wadd_c (pd + 128 * k) 96 (by omega)]
  have hv (s' : Nat) : outK A Z (TW.getD (96 + 3 * k) 0) (TW.getD (96 + 3 * k + 1) 0) (TW.getD (96 + 3 * k + 2) 0) k s'
      % 2 ^ 256 = outK A Z (TW.getD (96 + 3 * k) 0) (TW.getD (96 + 3 * k + 1) 0) (TW.getD (96 + 3 * k + 2) 0) k s' :=
    Nat.mod_eq_of_lt (outLanes_lt _ _ _ _ _ _ _ _ _ _)
  rcases (show s = 0 ∨ s = 1 ∨ s = 2 ∨ s = 3 by omega) with rfl | rfl | rfl | rfl
  · rw [wordAt_mst_ne _ _ _ _ (by omega), wordAt_mst_ne _ _ _ _ (by omega), wordAt_mst_ne _ _ _ _ (by omega),
      show pd + 128 * k + 32 * 0 = pd + 128 * k by omega, wordAt_mstore_same, hv]
  · rw [wordAt_mst_ne _ _ _ _ (by omega), wordAt_mst_ne _ _ _ _ (by omega), Nat.mul_one, wordAt_mstore_same, hv]
  · rw [wordAt_mst_ne _ _ _ _ (by omega), show pd + 128 * k + 32 * 2 = pd + 128 * k + 64 by omega,
      wordAt_mstore_same, hv]
  · rw [show pd + 128 * k + 32 * 3 = pd + 128 * k + 96 by omega, wordAt_mstore_same, hv]

local notation "Q" => (q : Int)

/-- The integer row value at coefficient c: Σ_{j<4} Z_j[c]·A_j[c] − Z_4[c]·A_4[c]. -/
def rowI (A Z : Nat → Nat → Nat) (c : Nat) : Int :=
  (Z 0 c * A 0 c : Nat) + (Z 1 c * A 1 c : Nat) + (Z 2 c * A 2 c : Nat) + (Z 3 c * A 3 c : Nat) - (Z 4 c * A 4 c : Nat)

theorem xrK (A Z : Nat → Nat → Nat) (k s r c : Nat) (h4 : Z 4 c * A 4 c ≤ q * 2 ^ 23)
    (e1 : 8 * (2 * k + s / 2) + (4 * (s % 2) + r) = c) (e2 : 4 * (4 * k + s) + r = c) :
    (xr (Fk A k s) (Zk Z k s) r (4 * (s % 2) + r) : Int) % Q = rowI A Z c % Q := by
  unfold xr Fk Zk rowI
  simp only [e1, e2]
  generalize Z 0 c * A 0 c = a0; generalize Z 1 c * A 1 c = a1; generalize Z 2 c * A 2 c = a2
  generalize Z 3 c * A 3 c = a3; generalize Z 4 c * A 4 c = a4 at h4 ⊢
  have h : ((q * 2 ^ 23 + (a3 + (a2 + (a1 + a0))) - a4 : Nat) : Int) =
      ((a0 : Int) + a1 + a2 + a3 - a4) + (q : Int) * 2 ^ 23 := by
    unfold q at *; omega
  rw [h, Int.add_mul_emod_self_left]

theorem lane_pk (a b c d : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64) (hd : d < 2 ^ 64) :
    lane (pk a b c d) 0 = a ∧ lane (pk a b c d) 1 = b ∧ lane (pk a b c d) 2 = c ∧ lane (pk a b c d) 3 = d := by
  unfold lane pk
  refine ⟨?_, ?_, ?_, ?_⟩ <;> (try simp only [Nat.mul_zero, Nat.mul_one, Nat.pow_zero]) <;> omega

theorem res_lt (y : Int) : KS.res y < 2 ^ 64 := by
  unfold KS.res
  have h1 := Int.emod_nonneg y (show (q : Int) ≠ 0 by unfold q; decide)
  have h2 := Int.emod_lt_of_pos y (show (0 : Int) < q by unfold q; decide)
  have : ((y % q).toNat : Int) = y % q := Int.toNat_of_nonneg h1
  unfold q at *; omega

/-- **Output word n of the loop**: the canonical residues of the first two inverse layers at 4n .. 4n+3, for any
    integer row V congruent to the row values. -/
theorem word_n (E : Env3) (pa t1 pz pd tq ret : Nat) (L : MvLay pa t1 pz pd tq) (mem : Nat → Nat)
    (A Z : Nat → Nat → Nat) (I : MvIn mem pa t1 pz tq A Z) (n : Nat) (hn : n < 64) (V : Nat → Int)
    (hV : ∀ r, r < 4 → V r % Q = rowI A Z (4 * n + r) % Q) :
    wordAt (mvMem E pa t1 pz pd tq ret mem 16) (pd + 32 * n) =
      pk (KS.res (y0 V)) (KS.res (y1 n V)) (KS.res (y2 n V)) (KS.res (y3 n V)) := by
  rw [show pd + 32 * n = pd + 128 * (n / 4) + 32 * (n % 4) by omega,
    word_k E pa t1 pz pd tq ret L mem A Z I (n / 4) (n % 4) (by omega) (by omega)]
  unfold outK
  have hT := tabOK_all n hn
  simp only [tabOK, Bool.and_eq_true, decide_eq_true_eq] at hT
  obtain ⟨⟨⟨⟨⟨t1', t2'⟩, t3'⟩, t4'⟩, t5'⟩, t6'⟩ := hT
  have hF (c : Nat) (hc : c < 256) (j : Nat) (hj : j < 5) : A j c < q := I.ab j c hj hc
  have hZ (c : Nat) (hc : c < 256) (j : Nat) (hj : j < 5) : Z j c < q := I.zb j c hj hc
  have h4 (r : Nat) (hr : r < 4) : Z 4 (4 * n + r) * A 4 (4 * n + r) ≤ q * 2 ^ 23 :=
    xr_ge _ _ _ _ (hF _ (by omega) 4 (by decide)) (hZ _ (by omega) 4 (by decide))
  have xh (r : Nat) (hr : r < 4) := xrK A Z (n / 4) (n % 4) r (4 * n + r) (h4 r hr) (by omega) (by omega)
  have xl (r : Nat) (hr : r < 4) : xr (Fk A (n / 4) (n % 4)) (Zk Z (n / 4) (n % 4)) r (4 * (n % 4 % 2) + r) < Bq := by
    have := xr_lt (Fk A (n / 4) (n % 4)) (Zk Z (n / 4) (n % 4)) r (4 * (n % 4 % 2) + r)
      (fun j hj => by unfold Fk; exact hF _ (by omega) j hj) (fun j hj => by unfold Zk; exact hZ _ (by omega) j hj)
    unfold Bq q; omega
  have hx0 := xl 0 (by decide)
  exact outLanes_eq n _ _ _ _ _ _ _ _ _ _ V ((xh 0 (by decide)).trans (hV 0 (by decide)).symm)
    ((xh 1 (by decide)).trans (hV 1 (by decide)).symm) ((xh 2 (by decide)).trans (hV 2 (by decide)).symm)
    ((xh 3 (by decide)).trans (hV 3 (by decide)).symm) (by have := xl 1 (by decide); omega)
    (by have := xl 3 (by decide); omega) t1' t2' t3' t4' t5' t6'

end L22e
