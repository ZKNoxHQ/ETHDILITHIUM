/- SPDX-License-Identifier: MIT
   The whole tail of DFQ87X2 in Evm3: calls, eight kernel calls, helper,
   comparison (glue87_run). -/
import L5d.Glue87
import MLDSA.KS.Q.GlueX2

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.Q

theorem rm_add (F : Nat → Nat) (a b c : Nat) : readMem F a (b + c) = readMem F a b ++ readMem F (a + b) c := by
  unfold readMem
  rw [List.range_add, List.map_append, List.map_map]
  congr 1
  apply List.map_congr_left; intro j _; simp only [Function.comp]; exact congrArg F (by omega)

theorem rm_rows (F : Nat → Nat) (a : Nat) :
    ∀ n, readMem F a (128 * n) = (List.range n).flatMap (fun k => readMem F (a + 128 * k) 128) := by
  intro n
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [show 128 * (n + 1) = 128 * n + 128 by omega, rm_add, ih, List.range_succ, List.flatMap_append]
    simp

theorem fm_congr {α β : Type} (l : List α) (f g : α → List β) (h : ∀ a ∈ l, f a = g a) :
    l.flatMap f = l.flatMap g := by
  induction l with
  | nil => rfl
  | cons a l ih =>
    simp only [List.flatMap_cons]
    rw [h a (by simp), ih (fun b hb => h b (by simp [hb]))]

theorem jd87_mem (E : Env3) (hjd : ∀ t ∈ jd87, E.toEnv.jd t = true) :
    E.toEnv.jd 16187 = true ∧ E.toEnv.jd 16112 = true ∧ E.toEnv.jd 16088 = true ∧
    (∀ r, r < 8 → E.toEnv.jd (15759 + 38 * r) = true) ∧ (∀ r, r < 7 → E.toEnv.jd (15785 + 38 * r) = true) := by
  refine ⟨hjd _ (by simp [jd87]), hjd _ (by simp [jd87]), hjd _ (by simp [jd87]), fun r hr => hjd _ ?_,
    fun r hr => hjd _ ?_⟩
  · unfold jd87; simp only [List.mem_append, List.mem_map, List.mem_range]; exact Or.inl (Or.inr ⟨r, hr, rfl⟩)
  · unfold jd87; simp only [List.mem_append, List.mem_map, List.mem_range]; exact Or.inr ⟨r, hr, rfl⟩

theorem glue87_run (E : Env3) (hg : CodeAt E.toEnv.code 15507 glueB87) (hi : CodeAt E.toEnv.code 16187 (invCode87 ZS87))
    (hjd : ∀ t ∈ jd87, E.toEnv.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds m : Nat)
    (Ft : List Nat → List Nat) (hT : ∀ I, I.length = 8192 → E.toEnv.call (wordAt M0 2144) I = some (Ft I))
    (hTl : ∀ I, (Ft I).length = 8192) (hTb : ∀ I, ∀ v ∈ Ft I, v < 256)
    (Fs : Nat → List Nat → List Nat)
    (hS : ∀ c, c < 6 → ∀ I, I.length = argN c → E.toEnv.call (wordAt M0 (2336 + 32 * c)) I = some (Fs c I))
    (hSl : ∀ c I, c < 6 → (Fs c I).length = retN c) (hSb : ∀ c I, ∀ v ∈ Fs c I, v < 256)
    (y : Nat → Nat → Nat → Nat) (hy : ∀ r n l, y r n l < 8380417)
    (hY : ∀ c, c < 6 → ∀ r, r < 8 → ∀ m, m < nqC c →
      wordN 32 (fun j => (outC Fs (memT Ft M0) c).getD j 0) (384 * r + 32 * m) =
        pk (y r (firstC c + m) 0) (y r (firstC c + m) 1) (y r (firstC c + m) 2) (y r (firstC c + m) 3))
    (outH : List Nat)
    (hH : E.toEnv.call (wordAt M0 2176) (readMem M0 2592 64 ++
      (List.range 8).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3424 + 32 * r)))) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    ∃ m', Reach3 E (.run ⟨15507, S, M0, rds⟩, m)
      (.ret (if readMem M0 2208 32 = outH.take 32 ∧ readMem M0 2240 32 = (outH.drop 32).take 32
        then readMem M0 2272 32 else readMem M0 2304 32), m') := by
  obtain ⟨jI, jC, jE, jR, jK⟩ := jd87_mem E hjd
  generalize hMC : memK Fs (memT Ft M0) 6 = MC
  have hMCb : ∀ a, MC a < 256 := by
    rw [← hMC]; exact memK_bytes Fs hSb _ (memT_bytes Ft hTb M0 hM0) 6
  have hlow : ∀ x, x < 3680 → MC x = M0 x := by
    intro x hx; rw [← hMC, memK_low _ _ _ (by omega), memT_low _ _ _ hx]
  have hR : ∀ c, c < 6 → ∀ r, r < 8 → ∀ m, m < nqC c →
      wordAt MC (retA c + 384 * r + 32 * m) = pk (y r (firstC c + m) 0) (y r (firstC c + m) 1)
        (y r (firstC c + m) 2) (y r (firstC c + m) 3) := by
    intro c hc r hr m hm
    rw [← hY c hc r hr m hm, wordAt_eq]
    apply wordN_shift
    intro j hj
    have := nqC_le c
    rw [← hMC, show retA c + 384 * r + 32 * m + j = retA c + (384 * r + 32 * m + j) by omega,
      memK_reg Fs hSl _ c hc _ (by unfold retN; omega)]
  -- the calls and row 0
  have hb0 : E.toEnv.code 15507 = 0x5b := byte_of _ _ _ hg 0 _ (by rw [glueB87_ok.2.2.2.2.2.1]; decide)
    glueB87_ok.2.2.2.2.2.2
  obtain ⟨rd, sC⟩ := callsA87 E.toEnv hg M0 S rds Ft hT hTl Fs hS hSl
  rw [hMC] at sC
  have s0 := reach_trans (reach_step (st_jumpdest E.toEnv 15507 S M0 rds hb0))
    (reach_trans sC (row0B87 E.toEnv hg jI S MC rd))
  obtain ⟨m0, h0⟩ := lift m s0 (by simp)
  have I0 : RowInv M0 MC y 0 (mstore (mstore MC 2072 (wordAt MC 3424)) 2104 15759) := by
    refine ⟨mstore_bytes _ (mstore_bytes _ hMCb _ _) _ _, ?_, ?_, ?_, ?_, ?_⟩
    · intro c hc m hm
      have hq := retA_lt c hc
      rw [← hR c hc 0 (by decide) m hm]
      apply word_congr; intro j hj
      rw [mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega)]
      exact congrArg MC (by omega)
    · intro x hx _ _
      rw [mstore_out _ _ _ _ (by omega), mstore_out _ _ _ _ (by omega)]
    · intro k hk; omega
    · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_same, Nat.mod_eq_of_lt (word_lt _ hMCb _)]
      apply word_congr; intro j hj; exact hlow _ (by omega)
    · rw [wordAt_mstore_same]
  -- the rows
  have ind : ∀ r, r ≤ 7 → ∃ T M m', Reach3 E (.run ⟨15507, S, M0, rds⟩, m) (.run ⟨16187, T, M, rd⟩, m') ∧
      RowInv M0 MC y r M := by
    intro r
    induction r with
    | zero => exact fun _ => ⟨S, _, m0, h0, I0⟩
    | succ r ih =>
      intro hr
      obtain ⟨T, M, m1, h1, I⟩ := ih (by omega)
      obtain ⟨N, dead, m2, h2, hf, hb, hw⟩ := row_kernel E hi M0 MC y hy r M I (jR r (by omega)) T rd m1
      obtain ⟨m3, h3⟩ := lift m2 (rowB87 E.toEnv hg r (by omega) jC (jK r (by omega)) jI (dead ++ T) N rd) (by simp)
      exact ⟨dead ++ T, rowNext r N, m3, reach3_trans h1 (reach3_trans h2 h3),
        row_step M0 MC hlow y hR r (by omega) M N I hf hb hw⟩
  obtain ⟨T, M, m1, h1, I⟩ := ind 7 (by decide)
  obtain ⟨N, dead, m2, h2, hf, hb, hw⟩ := row_kernel E hi M0 MC y hy 7 M I (jR 7 (by decide)) T rd m1
  -- memory of the final block
  have hN (x : Nat) (h1 : 2136 ≤ x) (h2 : x < 2656) : N x = M0 x := by
    rw [hf _ (by omega), I.frame x h1 (by intro c hc; have := retA_lt c hc; omega) (by omega), hlow _ (by omega)]
  have hin : readMem (writeMem N 3552 (readMem N 0 128)) 2592 1088 =
      readMem M0 2592 64 ++ (List.range 8).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3424 + 32 * r))) := by
    rw [show (1088 : Nat) = 64 + 128 * 8 from rfl, rm_add, rm_rows]
    have e1 : readMem (writeMem N 3552 (readMem N 0 128)) 2592 64 = readMem M0 2592 64 := by
      apply rm_ext; intro j hj
      rw [wm_out _ _ _ _ (by omega), hN _ (by omega) (by omega)]
    rw [e1]
    refine congrArg (fun L => readMem M0 2592 64 ++ L) ?_
    · apply fm_congr
      intro k hk
      have hk' := List.mem_range.mp hk
      by_cases h7 : k = 7
      · subst h7
        rw [← hw]
        apply rm_ext; intro j hj
        rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega), rm_getD _ _ _ _ (by omega)]
        exact congrArg N (by omega)
      · rw [← I.w1 k (by omega)]
        apply rm_ext; intro j hj
        rw [wm_out _ _ _ _ (by rw [rm_length]; omega), hf _ (by omega)]
  have w2176 : wordAt N 2176 = wordAt M0 2176 := by
    apply word_congr; intro j hj; exact hN _ (by omega) (by omega)
  have s3 := finalB87 E.toEnv hg jE (dead ++ T) N rd hb outH (by rw [w2176, hin]; exact hH) hHl hHb
  obtain ⟨m3, h3⟩ := lift m2 s3 (by simp)
  generalize hMH : writeMem (writeMem N 3552 (readMem N 0 128)) 0 (outH.take 64) = MH at h3
  have hMHb : ∀ x, MH x < 256 := by
    rw [← hMH]; exact wm_bytes _ (wm_bytes _ hb _ _ (rm_bytes _ hb _ _)) _ _
      (fun v hv => hHb v (List.mem_of_mem_take hv))
  have hi' (a : Nat) (ha1 : 2136 ≤ a) (ha2 : a + 32 ≤ 2656) : readMem MH a 32 = readMem M0 a 32 := by
    apply rm_ext; intro j hj
    rw [← hMH, wm_out _ _ _ _ (by right; simp; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
      hN _ (by omega) (by omega)]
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

end MLDSA.KS.L5d
