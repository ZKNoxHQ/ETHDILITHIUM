/- SPDX-License-Identifier: MIT
   The tail of DFQ87X2 in the pc-based model with NOT (Evm3): the glue
   (parts A and B, lifted from Evm2) around eight calls of the inlined 87
   inverse kernel (inv_call87).

   glue87_run: from pc 15507, if the terminal and the key contracts answer
   (as functions Ft, Fs of their inputs) and the words of row r of the key
   contract outputs hold the lanes y r, the contract returns the 32 bytes at
   2272 when the first 64 bytes of the SHAKE helper output on the 64 bytes at
   2592 followed by the w1 bytes of the eight rows (Inv.w1Bytes, hint masks
   at 3424 + 32 r) equal c̃ (held at 2208 and 2240), and the 32 bytes at
   2304 otherwise. -/
import L5d.GlueM87

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.Q

/-- Jump destinations of the glue and of the kernel. -/
def jd87 : List Nat :=
  [16187, 16112, 16088] ++ (List.range 8).map (fun r => 15759 + 38 * r) ++ (List.range 7).map (fun r => 15785 + 38 * r)

/-- Quartet n of the kernel: key contract cOfN n, local quartet n - firstC (cOfN n). -/
def cOfN (n : Nat) : Nat :=
  if n < 11 then 0 else if n < 22 then 1 else if n < 33 then 2 else if n < 44 then 3 else if n < 54 then 4 else 5

theorem rowsC_ok : (List.range 64).all (fun n => decide (cOfN n < 6) && decide (firstC (cOfN n) ≤ n) &&
    decide (n - firstC (cOfN n) < nqC (cOfN n)) &&
    (rows87 ZS87 n == retA (cOfN n) + 32 * (n - firstC (cOfN n)))) = true := by decide

theorem rowsC (n : Nat) (hn : n < 64) : cOfN n < 6 ∧ firstC (cOfN n) ≤ n ∧ n - firstC (cOfN n) < nqC (cOfN n) ∧
    rows87 ZS87 n = retA (cOfN n) + 32 * (n - firstC (cOfN n)) := by
  have h := List.all_eq_true.mp rowsC_ok n (List.mem_range.mpr hn)
  simp only [Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at h
  exact ⟨h.1.1.1, h.1.1.2, h.1.2, h.2⟩

/-- State before the kernel call of row r (memory M; MC the memory after the calls). -/
structure RowInv (M0 MC : Nat → Nat) (y : Nat → Nat → Nat → Nat) (r : Nat) (M : Nat → Nat) : Prop where
  bytes : ∀ a, M a < 256
  rows : ∀ c, c < 6 → ∀ m, m < nqC c →
    wordAt M (retA c + 32 * m) = pk (y r (firstC c + m) 0) (y r (firstC c + m) 1) (y r (firstC c + m) 2)
      (y r (firstC c + m) 3)
  frame : ∀ x, 2136 ≤ x → (∀ c, c < 6 → x < retA c ∨ retA c + 32 * nqC c ≤ x) → (x < 2656 ∨ 2656 + 128 * r ≤ x) →
    M x = MC x
  w1 : ∀ k, k < r → readMem M (2656 + 128 * k) 128 = w1Bytes (y k) (wordAt M0 (3424 + 32 * k))
  mask : wordAt M 2072 = wordAt M0 (3424 + 32 * r)
  ret : wordAt M 2104 = 15759 + 38 * r

theorem lift {E : Env3} {s : St} {r : Res} (m : Nat) (h : Reach E.toEnv (.run s) r) (hr : r ≠ .fail) :
    ∃ m', Reach3 E (.run s, m) (r, m') := reach3_of_reach E s m r h hr

/-- The kernel of row r, with the words of RowInv. -/
theorem row_kernel (E : Env3) (hi : CodeAt E.toEnv.code 16187 (invCode87 ZS87)) (M0 MC : Nat → Nat)
    (y : Nat → Nat → Nat → Nat) (hy : ∀ r n l, y r n l < 8380417) (r : Nat) (M : Nat → Nat)
    (I : RowInv M0 MC y r M) (hj : E.toEnv.jd (15759 + 38 * r) = true) (T : List Nat) (rds m : Nat) :
    ∃ N dead m', Reach3 E (.run ⟨16187, T, M, rds⟩, m) (.run ⟨15759 + 38 * r, dead ++ T, N, rds⟩, m') ∧
      Fixed M N ∧ (∀ a, N a < 256) ∧ readMem N 0 128 = w1Bytes (y r) (wordAt M0 (3424 + 32 * r)) := by
  have hrow : ∀ n, n < 64 → wordAt M (rows87 ZS87 n) = pk (y r n 0) (y r n 1) (y r n 2) (y r n 3) := by
    intro n hn
    obtain ⟨h1, h2, h3, h4⟩ := rowsC n hn
    rw [h4, I.rows _ h1 _ h3, show firstC (cOfN n) + (n - firstC (cOfN n)) = n by omega]
  obtain ⟨N, dead, m', h, hf, hb, hw⟩ := inv_call87 E 16187 hi M I.bytes (y r) (hy r) hrow _ hj I.ret T rds m
  exact ⟨N, dead, m', h, hf, hb, by rw [hw, I.mask]⟩

/-- RowInv is kept by the glue between two kernel calls. -/
theorem row_step (M0 MC : Nat → Nat) (hlow : ∀ x, x < 3680 → MC x = M0 x)
    (y : Nat → Nat → Nat → Nat)
    (hR : ∀ c, c < 6 → ∀ r, r < 8 → ∀ m, m < nqC c →
      wordAt MC (retA c + 384 * r + 32 * m) = pk (y r (firstC c + m) 0) (y r (firstC c + m) 1)
        (y r (firstC c + m) 2) (y r (firstC c + m) 3))
    (r : Nat) (hr : r < 7) (M N : Nat → Nat) (I : RowInv M0 MC y r M) (hf : Fixed M N) (hb : ∀ a, N a < 256)
    (hw : readMem N 0 128 = w1Bytes (y r) (wordAt M0 (3424 + 32 * r))) :
    RowInv M0 MC y (r + 1) (rowNext r N) := by
  generalize hN1 : writeMem N (2656 + 128 * r) (readMem N 0 128) = N1
  generalize hN2 : mstore N1 2072 (wordAt N1 (3456 + 32 * r)) = N2
  generalize hN3 : copyK (384 * (r + 1)) N2 6 = N3
  have e : rowNext r N = mstore N3 2104 (15797 + 38 * r) := by rw [← hN3, ← hN2, ← hN1]; rfl
  rw [e]
  have b1 : ∀ x, N1 x < 256 := by rw [← hN1]; exact wm_bytes _ hb _ _ (rm_bytes _ hb _ _)
  have b2 : ∀ x, N2 x < 256 := by rw [← hN2]; exact mstore_bytes _ b1 _ _
  have b3 : ∀ x, N3 x < 256 := by rw [← hN3]; exact copyK_bytes _ _ b2 6
  -- pointwise
  have p3 (x : Nat) (hx : 2136 ≤ x) : mstore N3 2104 (15797 + 38 * r) x = N3 x := mstore_out _ _ _ _ (by omega)
  have p2 (x : Nat) (hx : x < 5120) : N3 x = N2 x := by
    rw [← hN3]; apply copyK_out6; intro c hc; have := retA_lt c hc; omega
  have p1 (x : Nat) (hx : 2104 ≤ x) : N2 x = N1 x := by rw [← hN2]; exact mstore_out _ _ _ _ (by omega)
  have p0 (x : Nat) (hx : x < 2656 + 128 * r ∨ 2656 + 128 * r + 128 ≤ x) : N1 x = N x := by
    rw [← hN1]; exact wm_out _ _ _ _ (by rw [rm_length]; omega)
  refine ⟨mstore_bytes _ b3 _ _, ?_, ?_, ?_, ?_, ?_⟩
  · -- rows
    intro c hc m hm
    have hn := nqC_le c
    rw [← hR c hc (r + 1) (by omega) m hm]
    apply word_congr
    intro j hj
    have hq := retA_lt c hc
    rw [p3 _ (by omega), ← hN3, show retA c + 32 * m + j = retA c + (32 * m + j) by omega,
      copyK_in _ (by omega) (by omega) _ c hc (32 * m + j) (by omega),
      ← hN2, mstore_out _ _ _ _ (by omega), ← hN1, wm_out _ _ _ _ (by rw [rm_length]; omega),
      hf _ (by omega)]
    rw [show retA c + 384 * (r + 1) + 32 * m + j = retA c + 384 * (r + 1) + (32 * m + j) by omega]
    apply I.frame _ (by omega) _ (by omega)
    intro c' hc'
    by_cases hcc : c' = c
    · subst hcc; omega
    · have hd := reg_disj c c' hc hc' (fun h => hcc h.symm) (retA c + 384 * (r + 1) + (32 * m + j)) (by omega)
        (by unfold retN; omega)
      have := nqC_le c'; unfold retN at hd; omega
  · -- frame
    intro x hx hs hw1
    have hx5 : ∀ c, c < 6 → ¬ (retA c ≤ x ∧ x < retA c + 32 * nqC c) := by
      intro c hc h; have := hs c hc; omega
    rw [p3 _ hx, ← hN3, copyK_out6 _ _ _ hs, ← hN2, mstore_out _ _ _ _ (by omega), ← hN1,
      wm_out _ _ _ _ (by rw [rm_length]; omega), hf _ (by omega)]
    exact I.frame x hx hs (by omega)
  · -- w1
    intro k hk
    have hw' : readMem (mstore N3 2104 (15797 + 38 * r)) (2656 + 128 * k) 128 = readMem N1 (2656 + 128 * k) 128 := by
      apply rm_ext; intro j hj
      rw [p3 _ (by omega), p2 _ (by omega), p1 _ (by omega)]
    rw [hw']
    by_cases hkr : k = r
    · subst hkr
      rw [← hw]
      apply rm_ext; intro j hj
      rw [← hN1, wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega), show 2656 + 128 * k + j - (2656 + 128 * k) = j by omega,
        rm_getD _ _ _ _ hj]
    · rw [← I.w1 k (by omega)]
      apply rm_ext; intro j hj
      rw [p0 _ (by omega), hf _ (by omega)]
  · -- mask
    rw [wordAt_mstore_ne _ _ _ _ (by omega)]
    have e2 : wordAt N3 2072 = wordAt N2 2072 := by apply word_congr; intro j hj; exact p2 _ (by omega)
    rw [e2, ← hN2, wordAt_mstore_same, Nat.mod_eq_of_lt (word_lt _ b1 _)]
    apply word_congr; intro j hj
    rw [p0 _ (by omega), hf _ (by omega), I.frame _ (by omega) (by intro c hc; have := retA_lt c hc; omega) (by omega),
      hlow _ (by omega), show 3456 + 32 * r + j = 3424 + 32 * (r + 1) + j by omega]
  · -- ret
    rw [wordAt_mstore_same, Nat.mod_eq_of_lt (by omega)]; omega

end MLDSA.KS.L5d
