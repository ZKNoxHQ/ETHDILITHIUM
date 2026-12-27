/- SPDX-License-Identifier: MIT
   L18d: the whole tail of DFQ87G3 / DFQ87G2 in Evm3 (`glueG_run`): the eight calls, eight calls of the inlined
   inverse kernel with the inline row copies between them, the marked helper call and the comparison. The calls
   are given as functions of their inputs (Ft, Fs c), as in L5d's `glue87_run`; the memory facts are L5d's
   (GlueM87, Glue87) for the three windows of the G layout. -/
import L18d.Glue
import L16i.HostM
import L5d.GlueRun87

set_option autoImplicit false
set_option linter.deprecated false

namespace L18d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.Q

/-! ## Memory facts -/

/-- The output windows of two key contracts are disjoint. -/
theorem reg_disj (c c' : Nat) (hc : c < 3) (hc' : c' < 3) (hne : c ≠ c') (x : Nat) (h1 : retAK c ≤ x)
    (h2 : x < retAK c + retNK c) : x < retAK c' ∨ retAK c' + retNK c' ≤ x := by
  rcases three c hc with rfl|rfl|rfl <;> rcases three c' hc' with rfl|rfl|rfl <;>
    simp only [retAK, retNK, stK, nqK, L18b.nqG] at * <;> simp at * <;> omega

theorem memT_bytes (Ft : List Nat → List Nat) (hTb : ∀ I, ∀ v ∈ Ft I, v < 256) (M0 : Nat → Nat)
    (hM0 : ∀ a, M0 a < 256) : ∀ x, memT Ft M0 x < 256 :=
  wm_bytes _ (wm_bytes _ hM0 _ _ (hTb _)) _ _ (hTb _)

theorem memK_bytes (Fs : Nat → List Nat → List Nat) (hSb : ∀ c I, ∀ v ∈ Fs c I, v < 256) (MT : Nat → Nat)
    (hMT : ∀ a, MT a < 256) : ∀ k x, memK Fs MT k x < 256 := by
  intro k
  induction k with
  | zero => exact hMT
  | succ k ih => exact wm_bytes _ ih _ _ (hSb _ _)

/-- The output of key contract c, on the bytes it reads. -/
def outC (Fs : Nat → List Nat → List Nat) (MT : Nat → Nat) (c : Nat) : List Nat :=
  Fs c (readMem (memK Fs MT (2 - c)) (argAK c) (argNK c))

theorem memK_reg (Fs : Nat → List Nat → List Nat) (hSl : ∀ c I, c < 3 → (Fs c I).length = retNK c) (MT : Nat → Nat)
    (c : Nat) (hc : c < 3) (j : Nat) (hj : j < retNK c) : memK Fs MT 3 (retAK c + j) = (outC Fs MT c).getD j 0 := by
  have step : ∀ k, 2 - c < k → k ≤ 3 → memK Fs MT k (retAK c + j) = (outC Fs MT c).getD j 0 := by
    intro k
    induction k with
    | zero => intro h; omega
    | succ k ih =>
      intro h1 h2
      simp only [memK]
      by_cases hk : k = 2 - c
      · subst hk
        rw [show 2 - (2 - c) = c by omega, wm_in _ _ _ _ (by omega) (by rw [hSl _ _ hc]; omega)]
        unfold outC
        exact congrArg (fun i => List.getD _ i 0) (by omega)
      · rw [wm_out _ _ _ _ (by
          rw [hSl _ _ (by omega)]
          exact reg_disj c (2 - k) hc (by omega) (by omega) _ (by omega) (by omega)), ih (by omega) (by omega)]
  exact step 3 (by omega) (by decide)

theorem memK_frame (Fs : Nat → List Nat → List Nat) (hSl : ∀ c I, c < 3 → (Fs c I).length = retNK c)
    (MT : Nat → Nat) (x : Nat) :
    ∀ k, k ≤ 3 → (∀ i, i < k → x < retAK (2 - i) ∨ retAK (2 - i) + retNK (2 - i) ≤ x) → memK Fs MT k x = MT x := by
  intro k
  induction k with
  | zero => intro _ _; rfl
  | succ k ih =>
    intro hk h
    simp only [memK]
    rw [wm_out _ _ _ _ (by rw [hSl _ _ (by omega)]; exact h k (by omega)), ih (by omega) (fun i hi => h i (by omega))]

/-! ## The inline copies -/

theorem cpyK_bytes (r : Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256) : ∀ k x, cpyK r M k x < 256 := by
  intro k
  induction k with
  | zero => exact hM
  | succ k ih => exact wm_bytes _ ih _ _ (rm_bytes _ ih _ _)

theorem cpyK_out (r : Nat) (M : Nat → Nat) (x : Nat) :
    ∀ k, k ≤ 3 → (∀ c, c < k → x < retAK c ∨ retAK c + 32 * nqK c ≤ x) → cpyK r M k x = M x := by
  intro k
  induction k with
  | zero => intro _ _; rfl
  | succ k ih =>
    intro hk h
    simp only [cpyK]
    rw [wm_out _ _ _ _ (by rw [rm_length]; exact h k (by omega)), ih (by omega) (fun c hc => h c (by omega))]

theorem cpyK_out3 (r : Nat) (M : Nat → Nat) (x : Nat) (h : ∀ c, c < 3 → x < retAK c ∨ retAK c + 32 * nqK c ≤ x) :
    cpyK r M 3 x = M x := cpyK_out r M x 3 (by decide) h

theorem cpyK_in (r : Nat) (hr : r < 7) (M : Nat → Nat) (c : Nat) (hc : c < 3) (j : Nat)
    (hj : j < 32 * nqK c) : cpyK r M 3 (retAK c + j) = M (retAK c + stK c * (r + 1) + j) := by
  have hn := nqK_le c
  have later : ∀ k, c < k → k ≤ 3 → cpyK r M k (retAK c + j) = cpyK r M (c + 1) (retAK c + j) := by
    intro k
    induction k with
    | zero => intro h; omega
    | succ k ih =>
      intro h1 h2
      by_cases hk : k = c
      · subst hk; rfl
      · rw [show cpyK r M (k + 1) (retAK c + j) = writeMem (cpyK r M k) (retAK k)
            (readMem (cpyK r M k) (retAK k + stK k * (r + 1)) (32 * nqK k)) (retAK c + j) from rfl]
        rw [wm_out _ _ _ _ (by
          rw [rm_length]
          have hd := reg_disj c k hc (by omega) (fun h => hk h.symm) (retAK c + j) (by omega)
            (by unfold retNK stK; omega)
          unfold retNK at hd; omega), ih (by omega) (by omega)]
  rw [later 3 (by omega) (by decide)]
  simp only [cpyK]
  rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega), show retAK c + j - retAK c = j by omega,
    rm_getD _ _ _ _ hj]
  apply cpyK_out r M _ c (by omega)
  intro c' hc'
  have h7 : stK c * (r + 1) ≤ stK c * 7 := Nat.mul_le_mul_left _ (by omega)
  have hd := reg_disj c c' hc (by omega) (by omega) (retAK c + stK c * (r + 1) + j) (by omega)
    (by unfold retNK; omega)
  unfold retNK at hd; omega

/-! ## Rows of the kernel -/

/-- Quartet n of the kernel: key contract cOfN n, local quartet n - firstK (cOfN n). -/
def cOfN (n : Nat) : Nat := if n < 22 then 0 else if n < 43 then 1 else 2

theorem rowsC_ok : (List.range 64).all (fun n => decide (cOfN n < 3) && decide (firstK (cOfN n) ≤ n) &&
    decide (n - firstK (cOfN n) < nqK (cOfN n)) &&
    (rowsG n == retAK (cOfN n) + 32 * (n - firstK (cOfN n)))) = true := by decide

theorem rowsC (n : Nat) (hn : n < 64) : cOfN n < 3 ∧ firstK (cOfN n) ≤ n ∧ n - firstK (cOfN n) < nqK (cOfN n) ∧
    rowsG n = retAK (cOfN n) + 32 * (n - firstK (cOfN n)) := by
  have h := List.all_eq_true.mp rowsC_ok n (List.mem_range.mpr hn)
  simp only [Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at h
  exact ⟨h.1.1.1, h.1.1.2, h.1.2, h.2⟩

/-- State before the kernel call of row r (memory M; MC the memory after the calls). -/
structure RowInvG (t0 : Nat) (M0 MC : Nat → Nat) (y : Nat → Nat → Nat → Nat) (r : Nat) (M : Nat → Nat) : Prop where
  bytes : ∀ a, M a < 256
  rows : ∀ c, c < 3 → ∀ m, m < nqK c →
    wordAt M (retAK c + 32 * m) = pk (y r (firstK c + m) 0) (y r (firstK c + m) 1) (y r (firstK c + m) 2)
      (y r (firstK c + m) 3)
  frame : ∀ x, 2136 ≤ x → (∀ c, c < 3 → x < retAK c ∨ retAK c + 32 * nqK c ≤ x) → (x < 2560 ∨ 2560 + 128 * r ≤ x) →
    M x = MC x
  w1 : ∀ k, k < r → readMem M (2560 + 128 * k) 128 = w1Bytes (y k) (wordAt M0 (3328 + 32 * k))
  mask : wordAt M 2072 = wordAt M0 (3328 + 32 * r)
  ret : wordAt M 2104 = retL t0 r

/-- The kernel of row r, with the words of RowInvG. -/
theorem row_kernelG (E : Env3) (t0 : Nat) (hi : CodeAt E.toEnv.code (invL t0) invCodeG) (M0 MC : Nat → Nat)
    (y : Nat → Nat → Nat → Nat) (hy : ∀ r n l, y r n l < 8380417) (r : Nat) (M : Nat → Nat)
    (I : RowInvG t0 M0 MC y r M) (hj : E.toEnv.jd (retL t0 r) = true) (T : List Nat) (rds m : Nat) :
    ∃ N dead m', Reach3 E (.run ⟨invL t0, T, M, rds⟩, m) (.run ⟨retL t0 r, dead ++ T, N, rds⟩, m') ∧
      Fixed M N ∧ (∀ a, N a < 256) ∧ readMem N 0 128 = w1Bytes (y r) (wordAt M0 (3328 + 32 * r)) := by
  have hrow : ∀ n, n < 64 → wordAt M (rowsG n) = pk (y r n 0) (y r n 1) (y r n 2) (y r n 3) := by
    intro n hn
    obtain ⟨h1, h2, h3, h4⟩ := rowsC n hn
    rw [h4, I.rows _ h1 _ h3, show firstK (cOfN n) + (n - firstK (cOfN n)) = n by omega]
  obtain ⟨N, dead, m', h, hf, hb, hw⟩ := inv_callG E (invL t0) hi M I.bytes (y r) (hy r) hrow _ hj I.ret T rds m
  exact ⟨N, dead, m', h, hf, hb, by rw [hw, I.mask]⟩

/-- RowInvG is kept by the glue between two kernel calls. -/
theorem row_stepG (t0 : Nat) (ht0 : t0 + 1000 < 2 ^ 256) (M0 MC : Nat → Nat) (hlow : ∀ x, x < 3584 → MC x = M0 x)
    (y : Nat → Nat → Nat → Nat)
    (hR : ∀ c, c < 3 → ∀ r, r < 8 → ∀ m, m < nqK c →
      wordAt MC (retAK c + stK c * r + 32 * m) = pk (y r (firstK c + m) 0) (y r (firstK c + m) 1)
        (y r (firstK c + m) 2) (y r (firstK c + m) 3))
    (r : Nat) (hr : r < 7) (M N : Nat → Nat) (I : RowInvG t0 M0 MC y r M) (hf : Fixed M N) (hb : ∀ a, N a < 256)
    (hw : readMem N 0 128 = w1Bytes (y r) (wordAt M0 (3328 + 32 * r))) :
    RowInvG t0 M0 MC y (r + 1) (rowNext t0 r N) := by
  generalize hN1 : writeMem N (2560 + 128 * r) (readMem N 0 128) = N1
  generalize hN2 : mstore N1 2072 (wordAt N1 (3360 + 32 * r)) = N2
  generalize hN3 : cpyK r N2 3 = N3
  have e : rowNext t0 r N = mstore N3 2104 (retL t0 (r + 1)) := by rw [← hN3, ← hN2, ← hN1]; rfl
  rw [e]
  have b1 : ∀ x, N1 x < 256 := by rw [← hN1]; exact wm_bytes _ hb _ _ (rm_bytes _ hb _ _)
  have b2 : ∀ x, N2 x < 256 := by rw [← hN2]; exact mstore_bytes _ b1 _ _
  have b3 : ∀ x, N3 x < 256 := by rw [← hN3]; exact cpyK_bytes _ _ b2 3
  -- pointwise
  have p3 (x : Nat) (hx : 2136 ≤ x) : mstore N3 2104 (retL t0 (r + 1)) x = N3 x := mstore_out _ _ _ _ (by omega)
  have p2 (x : Nat) (hx : x < 3584) : N3 x = N2 x := by
    rw [← hN3]; apply cpyK_out3; intro c hc; have := retAK_lt c hc; omega
  have p1 (x : Nat) (hx : 2104 ≤ x) : N2 x = N1 x := by rw [← hN2]; exact mstore_out _ _ _ _ (by omega)
  have p0 (x : Nat) (hx : x < 2560 + 128 * r ∨ 2560 + 128 * r + 128 ≤ x) : N1 x = N x := by
    rw [← hN1]; exact wm_out _ _ _ _ (by rw [rm_length]; omega)
  refine ⟨mstore_bytes _ b3 _ _, ?_, ?_, ?_, ?_, ?_⟩
  · -- rows
    intro c hc m hm
    have hn := nqK_le c
    have hq := retAK_lt c hc
    rw [← hR c hc (r + 1) (by omega) m hm]
    apply word_congr
    intro j hj
    have hst : stK c * (r + 1) ≤ stK c * 7 := Nat.mul_le_mul_left _ (by omega)
    have hst1 : stK c ≤ stK c * (r + 1) := Nat.le_mul_of_pos_right _ (by omega)
    rw [p3 _ (by omega), ← hN3, show retAK c + 32 * m + j = retAK c + (32 * m + j) by omega,
      cpyK_in _ hr _ c hc (32 * m + j) (by omega),
      ← hN2, mstore_out _ _ _ _ (by omega), ← hN1, wm_out _ _ _ _ (by rw [rm_length]; omega),
      hf _ (by omega)]
    rw [show retAK c + stK c * (r + 1) + (32 * m + j) = retAK c + stK c * (r + 1) + 32 * m + j by omega]
    apply I.frame _ (by omega) _ (by omega)
    intro c' hc'
    by_cases hcc : c' = c
    · subst hcc; unfold stK at *; omega
    · have hd := reg_disj c c' hc hc' (fun h => hcc h.symm) (retAK c + stK c * (r + 1) + 32 * m + j) (by omega)
        (by unfold retNK stK at *; omega)
      unfold retNK at hd; omega
  · -- frame
    intro x hx hs hw1
    rw [p3 _ hx, ← hN3, cpyK_out3 _ _ _ hs, ← hN2, mstore_out _ _ _ _ (by omega), ← hN1,
      wm_out _ _ _ _ (by rw [rm_length]; omega), hf _ (by omega)]
    exact I.frame x hx hs (by omega)
  · -- w1
    intro k hk
    have hw' : readMem (mstore N3 2104 (retL t0 (r + 1))) (2560 + 128 * k) 128 = readMem N1 (2560 + 128 * k) 128 := by
      apply rm_ext; intro j hj
      rw [p3 _ (by omega), p2 _ (by omega), p1 _ (by omega)]
    rw [hw']
    by_cases hkr : k = r
    · subst hkr
      rw [← hw]
      apply rm_ext; intro j hj
      rw [← hN1, wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega),
        show 2560 + 128 * k + j - (2560 + 128 * k) = j by omega, rm_getD _ _ _ _ hj]
    · rw [← I.w1 k (by omega)]
      apply rm_ext; intro j hj
      rw [p0 _ (by omega), hf _ (by omega)]
  · -- mask
    rw [wordAt_mstore_ne _ _ _ _ (by omega)]
    have e2 : wordAt N3 2072 = wordAt N2 2072 := by apply word_congr; intro j hj; exact p2 _ (by omega)
    rw [e2, ← hN2, wordAt_mstore_same, Nat.mod_eq_of_lt (word_lt _ b1 _)]
    apply word_congr; intro j hj
    rw [p0 _ (by omega), hf _ (by omega), I.frame _ (by omega) (by intro c hc; have := retAK_lt c hc; omega) (by omega),
      hlow _ (by omega), show 3360 + 32 * r + j = 3328 + 32 * (r + 1) + j by omega]
  · -- ret
    rw [wordAt_mstore_same, Nat.mod_eq_of_lt (by unfold retL; omega)]

theorem lift {E : Env3} {s : St} {r : Res} (m : Nat) (h : Reach E.toEnv (.run s) r) (hr : r ≠ .fail) :
    ∃ m', Reach3 E (.run s, m) (r, m') := reach3_of_reach E s m r h hr

/-- The jump destinations of the tail at t0: the inverse, the "differs" label and the eight return labels. -/
def jdG (t0 : Nat) : List Nat := [invL t0, t0 + 664] ++ (List.range 8).map (fun r => retL t0 r)

theorem jdG_mem (E : Env3) (t0 : Nat) (hjd : ∀ t ∈ jdG t0, E.toEnv.jd t = true) :
    E.toEnv.jd (invL t0) = true ∧ E.toEnv.jd (t0 + 664) = true ∧ (∀ r, r < 8 → E.toEnv.jd (retL t0 r) = true) := by
  refine ⟨hjd _ (by simp [jdG]), hjd _ (by simp [jdG]), fun r hr => hjd _ ?_⟩
  unfold jdG; simp only [List.mem_append, List.mem_map, List.mem_range]; exact Or.inr ⟨r, hr, rfl⟩

/-! ## The whole tail -/

theorem glueG_run (E : Env3) (t0 : Nat) (ht0 : t0 + 1000 < 2 ^ 256) (G : List Nat) (hok : glueOK t0 G = true)
    (hg : CodeAt E.toEnv.code t0 G) (hi : CodeAt E.toEnv.code (invL t0) invCodeG)
    (hjd : ∀ t ∈ jdG t0, E.toEnv.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds m : Nat)
    (Ft : List Nat → List Nat) (hT : ∀ I, I.length = 8192 → E.toEnv.call (wordAt M0 2144) I = some (Ft I))
    (hTl : ∀ I, (Ft I).length = 8192) (hTb : ∀ I, ∀ v ∈ Ft I, v < 256)
    (Fs : Nat → List Nat → List Nat)
    (hS : ∀ c, c < 3 → ∀ I, I.length = argNK c → E.toEnv.call (wordAt M0 (2336 + 32 * c)) I = some (Fs c I))
    (hSl : ∀ c I, c < 3 → (Fs c I).length = retNK c) (hSb : ∀ c I, ∀ v ∈ Fs c I, v < 256)
    (y : Nat → Nat → Nat → Nat) (hy : ∀ r n l, y r n l < 8380417)
    (hY : ∀ c, c < 3 → ∀ r, r < 8 → ∀ m, m < nqK c →
      wordN 32 (fun j => (outC Fs (memT Ft M0) c).getD j 0) (stK c * r + 32 * m) =
        pk (y r (firstK c + m) 0) (y r (firstK c + m) 1) (y r (firstK c + m) 2) (y r (firstK c + m) 3))
    (outH : List Nat)
    (hH : E.toEnv.call (wordAt M0 2176) (wordBytes L18b.MARK ++ (readMem M0 2496 64 ++
      (List.range 8).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3328 + 32 * r))))) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    ∃ m', Reach3 E (.run ⟨t0, S, M0, rds⟩, m)
      (.ret (if readMem M0 2208 32 = outH.take 32 ∧ readMem M0 2240 32 = (outH.drop 32).take 32
        then readMem M0 2272 32 else readMem M0 2304 32), m') := by
  obtain ⟨jI, jE, jR⟩ := jdG_mem E t0 hjd
  generalize hMC : memK Fs (memT Ft M0) 3 = MC
  have hMCb : ∀ a, MC a < 256 := by
    rw [← hMC]; exact memK_bytes Fs hSb _ (memT_bytes Ft hTb M0 hM0) 3
  have hlow : ∀ x, x < 3584 → MC x = M0 x := by
    intro x hx; rw [← hMC, memK_low _ _ _ (by omega), memT_low _ _ _ hx]
  have hR : ∀ c, c < 3 → ∀ r, r < 8 → ∀ m, m < nqK c →
      wordAt MC (retAK c + stK c * r + 32 * m) = pk (y r (firstK c + m) 0) (y r (firstK c + m) 1)
        (y r (firstK c + m) 2) (y r (firstK c + m) 3) := by
    intro c hc r hr m hm
    rw [← hY c hc r hr m hm, wordAt_eq]
    apply wordN_shift
    intro j hj
    have := nqK_le c
    have hst : stK c * r ≤ stK c * 7 := Nat.mul_le_mul_left _ (by omega)
    rw [← hMC, show retAK c + stK c * r + 32 * m + j = retAK c + (stK c * r + 32 * m + j) by omega,
      memK_reg Fs hSl _ c hc _ (by unfold retNK stK at *; omega)]
  -- the calls and row 0
  have hp := glueOK_parts t0 G hok
  have hb0 : E.toEnv.code t0 = 0x5b := by
    have := byte_of _ _ _ hg 0 _ (by rw [hp.2.2.2.2.2.2.1]; decide) hp.2.2.2.2.2.2.2
    simpa using this
  obtain ⟨rd, sC⟩ := callsG E.toEnv t0 G hok hg M0 S rds Ft hT hTl Fs hS hSl
  rw [hMC] at sC
  have s0 := reach_trans (reach_step (st_jumpdest E.toEnv t0 S M0 rds hb0))
    (reach_trans sC (row0G E.toEnv t0 G hok hg jI S MC rd))
  obtain ⟨m0, h0⟩ := lift m s0 (by simp)
  have I0 : RowInvG t0 M0 MC y 0 (mstore (mstore MC 2072 (wordAt MC 3328)) 2104 (retL t0 0)) := by
    refine ⟨mstore_bytes _ (mstore_bytes _ hMCb _ _) _ _, ?_, ?_, ?_, ?_, ?_⟩
    · intro c hc m hm
      have hq := retAK_lt c hc
      rw [← hR c hc 0 (by decide) m hm]
      apply word_congr; intro j hj
      rw [mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega)]
      exact congrArg MC (by omega)
    · intro x hx _ _
      rw [mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega)]
    · intro k hk; omega
    · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_same, Nat.mod_eq_of_lt (word_lt _ hMCb _)]
      apply word_congr; intro j hj; exact hlow _ (by omega)
    · rw [wordAt_mstore_same, Nat.mod_eq_of_lt (by unfold retL; omega)]
  -- the rows
  have ind : ∀ r, r ≤ 7 → ∃ T M m', Reach3 E (.run ⟨t0, S, M0, rds⟩, m) (.run ⟨invL t0, T, M, rd⟩, m') ∧
      RowInvG t0 M0 MC y r M := by
    intro r
    induction r with
    | zero => exact fun _ => ⟨S, _, m0, h0, I0⟩
    | succ r ih =>
      intro hr
      obtain ⟨T, M, m1, h1, I⟩ := ih (by omega)
      obtain ⟨N, dead, m2, h2, hf, hb, hw⟩ := row_kernelG E t0 hi M0 MC y hy r M I (jR r (by omega)) T rd m1
      obtain ⟨m3, h3⟩ := lift m2 (rowG E.toEnv t0 G hok hg r (by omega) jI (dead ++ T) N rd) (by simp)
      exact ⟨dead ++ T, rowNext t0 r N, m3, reach3_trans h1 (reach3_trans h2 h3),
        row_stepG t0 ht0 M0 MC hlow y hR r (by omega) M N I hf hb hw⟩
  obtain ⟨T, M, m1, h1, I⟩ := ind 7 (by decide)
  obtain ⟨N, dead, m2, h2, hf, hb, hw⟩ := row_kernelG E t0 hi M0 MC y hy 7 M I (jR 7 (by decide)) T rd m1
  -- memory of the final block
  have hN (x : Nat) (h1 : 2136 ≤ x) (h2 : x < 2560) : N x = M0 x := by
    rw [hf _ (by omega), I.frame x h1 (by intro c hc; have := retAK_lt c hc; omega) (by omega), hlow _ (by omega)]
  have hin : readMem (memF N) 2464 1120 =
      wordBytes L18b.MARK ++ (readMem M0 2496 64 ++
        (List.range 8).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3328 + 32 * r)))) := by
    unfold memF
    rw [show (1120 : Nat) = 32 + 1088 from rfl, L16i.rm_mark]
    congr 1
    rw [show (1088 : Nat) = 64 + 128 * 8 from rfl, L5d.rm_add, L5d.rm_rows]
    have e1 : readMem (mstore (writeMem N 3456 (readMem N 0 128)) 2464 L18b.MARK) (2464 + 32) 64 = readMem M0 2496 64 := by
      apply rm_ext; intro j hj
      rw [mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), hN _ (by omega) (by omega)]
    rw [e1]
    refine congrArg (fun L => readMem M0 2496 64 ++ L) ?_
    · apply L5d.fm_congr
      intro k hk
      have hk' := List.mem_range.mp hk
      by_cases h7 : k = 7
      · subst h7
        rw [← hw]
        apply rm_ext; intro j hj
        rw [mstore_out _ _ _ _ (by omega), wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega), rm_getD _ _ _ _ (by omega)]
        exact congrArg N (by omega)
      · rw [← I.w1 k (by omega)]
        apply rm_ext; intro j hj
        rw [mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by rw [rm_length]; omega), hf _ (by omega)]
  have w2176 : wordAt N 2176 = wordAt M0 2176 := by
    apply word_congr; intro j hj; exact hN _ (by omega) (by omega)
  have s3 := finalG E.toEnv t0 G hok hg jE (dead ++ T) N rd hb outH (by rw [w2176, hin]; exact hH) hHl hHb
  obtain ⟨m3, h3⟩ := lift m2 s3 (by simp)
  generalize hMH : writeMem (memF N) 0 (outH.take 64) = MH at h3
  have hMHb : ∀ x, MH x < 256 := by
    rw [← hMH]; exact wm_bytes _ (mstore_bytes _ (wm_bytes _ hb _ _ (rm_bytes _ hb _ _)) _ _) _ _
      (fun v hv => hHb v (List.mem_of_mem_take hv))
  have hi' (a : Nat) (ha1 : 2136 ≤ a) (ha2 : a + 32 ≤ 2464) : readMem MH a 32 = readMem M0 a 32 := by
    apply rm_ext; intro j hj
    rw [← hMH, wm_out _ _ _ _ (by right; simp; omega)]
    unfold memF
    rw [mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by rw [rm_length]; omega), hN _ (by omega) (by omega)]
  have ho (a : Nat) (ha : a + 32 ≤ 64) : readMem MH a 32 = (outH.drop a).take 32 := by
    apply (rm_eq_iff _ _ _ _ (by simp; omega)).mpr
    intro j hj
    rw [← hMH, wm_in _ _ _ _ (by omega) (by simp; omega), Nat.sub_zero, take_getD _ _ _ (by omega),
      drop_take_getD _ _ _ _ hj]
  have c1 : wordAt MH 2208 = wordAt MH 0 ↔ readMem M0 2208 32 = outH.take 32 := by
    rw [word_bytes_iff _ _ hMHb hMHb, hi' 2208 (by decide) (by decide), ho 0 (by decide), List.drop_zero]
  have c2 : wordAt MH 2240 = wordAt MH 32 ↔ readMem M0 2240 32 = (outH.drop 32).take 32 := by
    rw [word_bytes_iff _ _ hMHb hMHb, hi' 2240 (by decide) (by decide), ho 32 (by decide)]
  have e : (if wordAt MH 2208 = wordAt MH 0 ∧ wordAt MH 2240 = wordAt MH 32 then readMem MH 2272 32
      else readMem MH 2304 32) = (if readMem M0 2208 32 = outH.take 32 ∧ readMem M0 2240 32 = (outH.drop 32).take 32
      then readMem M0 2272 32 else readMem M0 2304 32) := by
    rw [hi' 2272 (by decide) (by decide), hi' 2304 (by decide) (by decide)]
    by_cases h : readMem M0 2208 32 = outH.take 32 ∧ readMem M0 2240 32 = (outH.drop 32).take 32
    · rw [if_pos h, if_pos ⟨c1.mpr h.1, c2.mpr h.2⟩]
    · rw [if_neg h, if_neg (fun h' => h ⟨c1.mp h'.1, c2.mp h'.2⟩)]
  rw [e] at h3
  exact ⟨m3, reach3_trans h1 (reach3_trans h2 h3)⟩

end L18d
