/- SPDX-License-Identifier: MIT
   L18f: **the tail of DFQ87G3 with the terminal asked only on selectors below 256** (`TailSpec87G3S`).

   L18d's `tailG` / `glueG_run` / `callsG` (the tail at base t0) use their terminal hypothesis on exactly two inputs:
   the forward outputs of the two groups, `readMem M0 3584 8192` and `readMem M0 11776 8192`. `callsGS`,
   `glueG_runS`, `tailGS` are those proofs with the hypothesis on these two inputs only (text otherwise unchanged);
   `term_sel87` shows that a forward output (`L5.ForwardOutN 4`) has a selector below 256 (its first word is a
   lane-bounded forward word, as L4b's `term_sel3` for DFQ65G3), so the terminal premise of `TailSpecAtS` (selector
   < 256) is enough.
   * `tailSpec87G3S_of` / `_rt` / `_env`: `TailSpec87G3S E key Hm` from the code facts of [50815, 56858), from the
     runtime image, from L18c's `Env87G`. -/
import L18d.Code
import L18f.Spec

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L18f.T
open L18d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.Q
open MLDSA.KS.L5 (ForwardOutN)

/-- A forward output of the terminal has a selector below 256 (its first word is a bounded lane word). -/
theorem term_sel87 (cd : Nat → UInt8) (u : Nat → Poly) (hF : ForwardOutN 4 cd u) : Dec.selector cd < 256 := by
  have hb := hF.bounded 0 0 3 (by decide) (by decide) (by decide)
  have hW := Dec.cdword_lt cd 0
  have e : Term.inWord cd 0 0 = cdword cd 0 := rfl
  rw [e] at hb
  have b0 : Term.bound 0 = 107470467608 := by decide
  rw [b0] at hb
  show wshr 224 (cdword cd 0) < 256
  unfold wshr
  rw [if_pos (by decide)]
  generalize cdword cd 0 = W at hb hW
  have l3 : Term.lane W 3 = W / 2^192 % 2^64 := rfl
  rw [l3] at hb
  omega

/-- **The tail statement at base t0** (L18b's `TailSpec87G3` with 50815 replaced by t0). -/
def TailSpecAtS (E : Env3) (t0 : Nat) (key : Key) (Hm : List Nat → List Nat) : Prop :=
  ∀ (u : Nat → Nat → Poly) (h : Rows) (M0 : Nat → Nat), (∀ a, M0 a < 256) → ∀ (S : List Nat) (rds m : Nat),
    (∀ g, g < 2 → L5.ForwardOutN 4 (cdOfL (readMem M0 (3584 + 8192 * g) 8192)) (u g)) →
    (∀ I, I.length = 8192 → Dec.selector (cdOfL I) < 256 → E.toEnv.call (wordAt M0 2144) I = runCode QT87.termImage I) →
    ∀ (dir : Nat → List UInt8), (∀ cc, cc < 3 → ∀ I, E.toEnv.call (wordAt M0 (2336 + 32 * cc)) I =
      runCode (L18b.slabG key cc dir) I) →
    (∀ r, r < 8 → ∀ k, k < 256 → (wordAt M0 (3328 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ J, J.length + 168 < 2 ^ 256 → E.toEnv.call (wordAt M0 2176) (wordBytes L18b.MARK ++ J) =
      some (Hm (wordBytes L18b.MARK ++ J))) →
    (∀ J, (Hm (wordBytes L18b.MARK ++ J)).length = 136) → (∀ J, ∀ v ∈ Hm (wordBytes L18b.MARK ++ J), v < 256) →
    ∃ m', Reach3 E (.run ⟨t0, S, M0, rds⟩, m)
      (.ret (if readMem M0 2208 32 = (Hm (wordBytes L18b.MARK ++ (readMem M0 2496 64 ++ (List.range 8).flatMap fun r =>
              (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat))).take 32 ∧
            readMem M0 2240 32 = ((Hm (wordBytes L18b.MARK ++ (readMem M0 2496 64 ++ (List.range 8).flatMap fun r =>
              (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat))).drop 32).take 32
        then readMem M0 2272 32 else readMem M0 2304 32), m')

theorem callsGS (E : Env) (t0 : Nat) (G : List Nat) (hok : glueOK t0 G = true) (hg : CodeAt E.code t0 G)
    (M0 : Nat → Nat) (S : List Nat) (rds : Nat)
    (Ft : List Nat → List Nat)
    (hT0 : E.call (wordAt M0 2144) (readMem M0 3584 8192) = some (Ft (readMem M0 3584 8192)))
    (hT1 : E.call (wordAt M0 2144) (readMem M0 11776 8192) = some (Ft (readMem M0 11776 8192)))
    (hTl : ∀ I, (Ft I).length = 8192)
    (Fs : Nat → List Nat → List Nat)
    (hS : ∀ c, c < 3 → ∀ I, I.length = argNK c → E.call (wordAt M0 (2336 + 32 * c)) I = some (Fs c I))
    (hSl : ∀ c I, c < 3 → (Fs c I).length = retNK c) :
    ∃ rd, Reach E (.run ⟨t0 + 1, S, M0, rds⟩) (.run ⟨t0 + 146, S, memK Fs (memT Ft M0) 3, rd⟩) := by
  obtain ⟨h1, h2, h3, -⟩ := glueOK_parts t0 G hok
  have tk (l : List Nat) (n : Nat) (h : l.length = n) : l.take n = l := List.take_of_length_le (by omega)
  -- terminal, group 1
  have s1 := call_ok E t0 G hg 1 8192 11776 8192 11776 2144 8192 (fail t0) h1 S M0 rds
    (Ft (readMem M0 11776 8192)) hT1 (hTl _) (by decide)
  rw [tk _ _ (hTl _)] at s1
  generalize hM1 : writeMem M0 11776 (Ft (readMem M0 11776 8192)) = M1 at s1
  have w1 : wordAt M1 2144 = wordAt M0 2144 := by
    apply word_congr; intro j hj; rw [← hM1, wm_out _ _ _ _ (by omega)]
  have i2 : readMem M1 3584 8192 = readMem M0 3584 8192 := by
    apply rm_ext; intro j hj; rw [← hM1, wm_out _ _ _ _ (by omega)]
  -- terminal, group 0
  have s2 := call_ok E t0 G hg 30 8192 3584 8192 3584 2144 8192 (fail t0) h2 S M1 8192
    (Ft (readMem M0 3584 8192)) (by rw [w1, i2]; exact hT0) (hTl _) (by decide)
  rw [tk _ _ (hTl _)] at s2
  have eT : writeMem M1 3584 (Ft (readMem M0 3584 8192)) = memT Ft M0 := by rw [← hM1]; rfl
  rw [eT] at s2
  -- key contracts
  have slots (k c : Nat) (hc : c < 3) : wordAt (memK Fs (memT Ft M0) k) (2336 + 32 * c) = wordAt M0 (2336 + 32 * c) := by
    apply word_congr; intro j hj
    rw [memK_low _ _ _ (by omega), memT_low _ _ _ (by omega)]
  have ind : ∀ k, k ≤ 3 → ∃ rd, Reach E (.run ⟨t0 + 59, S, memT Ft M0, 8192⟩)
      (.run ⟨t0 + 59 + 29 * k, S, memK Fs (memT Ft M0) k, rd⟩) := by
    intro k
    induction k with
    | zero => exact fun _ => ⟨8192, reach_refl _ _⟩
    | succ k ih =>
      intro hk
      obtain ⟨rd, hr⟩ := ih (by omega)
      have hk' := List.all_eq_true.mp h3 k (List.mem_range.mpr (by omega))
      have s := call_ok E t0 G hg (59 + 29 * k) _ _ _ _ _ _ _ hk' S (memK Fs (memT Ft M0) k) rd
        (Fs (2 - k) (readMem (memK Fs (memT Ft M0) k) (argAK (2 - k)) (argNK (2 - k))))
        (by rw [slots k (2 - k) (by omega)]; exact hS _ (by omega) _ (rm_length _ _ _))
        (hSl _ _ (by omega)) (by unfold retNK stK nqK L18b.nqG; split <;> decide)
      rw [tk _ _ (hSl _ _ (by omega)), show t0 + (59 + 29 * k) = t0 + 59 + 29 * k by omega,
        show t0 + 59 + 29 * k + 29 = t0 + 59 + 29 * (k + 1) by omega] at s
      exact ⟨_, reach_trans hr s⟩
  obtain ⟨rd, s3⟩ := ind 3 (by decide)
  rw [show t0 + 1 + 29 = t0 + 30 by omega] at s1
  rw [show t0 + 30 + 29 = t0 + 59 by omega] at s2
  rw [show t0 + 59 + 29 * 3 = t0 + 146 by omega] at s3
  exact ⟨rd, reach_trans s1 (reach_trans s2 s3)⟩

theorem glueG_runS (E : Env3) (t0 : Nat) (ht0 : t0 + 1000 < 2 ^ 256) (G : List Nat) (hok : glueOK t0 G = true)
    (hg : CodeAt E.toEnv.code t0 G) (hi : CodeAt E.toEnv.code (invL t0) invCodeG)
    (hjd : ∀ t ∈ jdG t0, E.toEnv.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds m : Nat)
    (Ft : List Nat → List Nat)
    (hT0 : E.toEnv.call (wordAt M0 2144) (readMem M0 3584 8192) = some (Ft (readMem M0 3584 8192)))
    (hT1 : E.toEnv.call (wordAt M0 2144) (readMem M0 11776 8192) = some (Ft (readMem M0 11776 8192)))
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
  obtain ⟨rd, sC⟩ := callsGS E.toEnv t0 G hok hg M0 S rds Ft hT0 hT1 hTl Fs hS hSl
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

theorem tailGS (t0 : Nat) (ht0 : t0 + 1000 < 2 ^ 256) (G : List Nat) (hok : glueOK t0 G = true)
    (E : Env3) (hg : CodeAt E.toEnv.code t0 G) (hi : CodeAt E.toEnv.code (invL t0) invCodeG)
    (hjd : ∀ t ∈ jdG t0, E.toEnv.jd t = true) (key : Key) (Hm : List Nat → List Nat) :
    TailSpecAtS E t0 key Hm := by
  intro u h M0 hM0 S rds m hF hT dir hS hmask hH hHl hHb
  let w1 := (List.range 8).flatMap fun r => (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat
  let Ft : List Nat → List Nat := fun I => QT87.termOut (cdOfL I)
  let Fs : Nat → List Nat → List Nat := fun c I =>
    S87.slabOut (cdOfL I) (nqK c) (stK c) (S87.keyK (firstK c)) (S87.keyAA key (firstK c))
  let y : Nat → Nat → Nat → Nat := fun r => L5d.y87 key u r
  let cdT : Nat → Nat → UInt8 := fun g => cdOfL (readMem M0 (3584 + 8192 * g) 8192)
  have hT0 : E.toEnv.call (wordAt M0 2144) (readMem M0 3584 8192) = some (Ft (readMem M0 3584 8192)) :=
    (hT _ (rm_length _ _ _) (term_sel87 _ (u 0) (hF 0 (by decide)))).trans (QT87.term_out _)
  have hT1 : E.toEnv.call (wordAt M0 2144) (readMem M0 11776 8192) = some (Ft (readMem M0 11776 8192)) :=
    (hT _ (rm_length _ _ _) (term_sel87 _ (u 1) (hF 1 (by decide)))).trans (QT87.term_out _)
  have hFtl : ∀ I, (Ft I).length = 8192 := fun I => by simp [Ft, QT87.termOut]
  have hFtb : ∀ I, ∀ v ∈ Ft I, v < 256 := by
    intro I v hv; simp only [Ft, QT87.termOut, List.mem_map] at hv; obtain ⟨i, _, rfl⟩ := hv
    exact L5d.term_bytes87 _ _
  have hFs : ∀ c, c < 3 → ∀ I, I.length = argNK c → E.toEnv.call (wordAt M0 (2336 + 32 * c)) I = some (Fs c I) := by
    intro c hc I _
    have hn := nqK_le c
    rw [hS c hc I]
    exact runCode_of _ _ _ (S87.slabCode_exec key (firstK c) (nqK c) (stK c) (by omega)
      (by unfold stK; omega) _ _)
  have hFsl : ∀ c I, c < 3 → (Fs c I).length = retNK c := by
    intro c I _; simp only [Fs, S87.slabOut, S87.outSize, retNK, List.length_map, List.length_range]; omega
  have hFsb : ∀ c I, ∀ v ∈ Fs c I, v < 256 := by
    intro c I v hv; simp only [Fs, S87.slabOut, List.mem_map] at hv; obtain ⟨i, _, rfl⟩ := hv
    exact mstoreAll_lt _ _ (fun _ => by decide) _
  -- the row words
  have hY : ∀ c, c < 3 → ∀ r, r < 8 → ∀ m, m < nqK c →
      wordN 32 (fun j => (outC Fs (memT Ft M0) c).getD j 0) (stK c * r + 32 * m) =
        pk (y r (firstK c + m) 0) (y r (firstK c + m) 1) (y r (firstK c + m) 2) (y r (firstK c + m) 3) := by
    intro c hc r hr mm hm
    have hn := nqK_le c
    generalize hI : readMem (memK Fs (memT Ft M0) (2 - c)) (argAK c) (argNK c) = Ic
    have hout : outC Fs (memT Ft M0) c = Fs c Ic := by unfold outC; rw [hI]
    have hfirst : firstK c + nqK c ≤ 64 := by
      rcases three c hc with rfl|rfl|rfl <;> decide
    -- the bytes of the input
    have hbyte (i : Nat) (hi : i < 128 * nqK c + 7 ∨ (8192 ≤ i ∧ i < 8192 + 128 * nqK c)) :
        Ic.getD i 0 = memT Ft M0 (argAK c + i) := by
      rw [← hI, rm_getD _ _ _ _ (by unfold argNK; omega)]
      apply memK_frame Fs hFsl _ _ (2 - c) (by omega)
      intro k hk
      exact read_disjG c (2 - k) (by omega) (by omega) i hi
    have hIl : Ic.length = argNK c := by rw [← hI, rm_length]
    have hst := S87.slab_terminal key u cdT (fun g hg => hF g hg) (firstK c) (nqK c) (stK c) (by omega) hfirst
      (by unfold stK; omega) (by unfold stK; omega) (cdOfL Ic) []
      (by
        intro g hg mm' hm' off hoff
        have e1 : (cdOfL Ic (8192 * g + 128 * mm' + off)).toNat = Ic.getD (8192 * g + 128 * mm' + off) 0 % 256 := by
          simp only [cdOfL, u8]
        rw [e1, hbyte _ (by rcases (show g = 0 ∨ g = 1 by omega) with rfl|rfl <;> omega)]
        have e2 : argAK c + (8192 * g + 128 * mm' + off) = 3584 + 128 * (64 * g + firstK c + mm') + off := by
          unfold argAK; omega
        rw [e2, memT_rec Ft (fun _ => rfl) M0 _ _ (by omega) hoff, show (64 * g + firstK c + mm') / 64 = g by omega,
          show (64 * g + firstK c + mm') % 64 = firstK c + mm' by omega]
        exact Nat.mod_eq_of_lt (L5d.term_bytes87 _ _))
      (by
        intro g hg j hj
        rcases (show g = 0 ∨ g = 1 by omega) with rfl|rfl
        · have e1 : cdOfL Ic (8192 * 0 + 128 * nqK c + j) = UInt8.ofNat (Ic.getD (128 * nqK c + j) 0) := by
            simp only [cdOfL, Nat.mul_zero, Nat.zero_add]
          rw [e1, hbyte _ (by omega)]
          have e2 : argAK c + (128 * nqK c + j) = 3584 + 128 * (firstK c + nqK c) + j := by unfold argAK; omega
          rw [e2, memT_rec Ft (fun _ => rfl) M0 _ _ (by omega) (by omega)]
          have ht := L5d.term_top _ (u ((firstK c + nqK c) / 64)) (hF _ (by omega)) ((firstK c + nqK c) % 64) j
            (Nat.mod_lt _ (by decide)) hj
          rw [ht]; rfl
        · have e1 : cdOfL Ic (8192 * 1 + 128 * nqK c + j) = UInt8.ofNat (Ic.getD (8192 * 1 + 128 * nqK c + j) 0) := rfl
          rw [e1, List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [hIl]; unfold argNK; omega)]
          rfl)
    rw [hout]
    have hw := hst.2 r mm hr hm
    rw [← L5d.quartetWord_y87 key u r (firstK c + mm) (by omega), ← hw]
    apply wordN_shift
    intro j hj
    have hlt : stK c * r + 32 * mm + j < S87.outSize (nqK c) (stK c) := by
      have : stK c * r ≤ stK c * 7 := Nat.mul_le_mul_left _ (by omega)
      unfold S87.outSize; omega
    simp only [Fs, S87.slabOut, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hlt, Option.map_some,
      Option.getD_some]
    exact congrArg _ (by unfold S87.outAt; omega)
  have hw1 : (List.range 8).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3328 + 32 * r))) = w1 :=
    L5d.fm_congr _ _ _ (fun r hr => L5d.w1_87 key u h r _ (hmask r (List.mem_range.mp hr)))
  have hlen : (readMem M0 2496 64 ++ w1).length + 168 < 2 ^ 256 := by
    rw [← hw1, List.length_append, rm_length]
    simp [List.range_succ, List.flatMap_append, List.length_append, L5d.w1Bytes_len]
  have run := glueG_runS E t0 ht0 G hok hg hi hjd M0 hM0 S rds m Ft hT0 hT1 hFtl hFtb Fs hFs hFsl hFsb y
    (fun r => L5d.y87_lt key u r) hY (Hm (wordBytes L18b.MARK ++ (readMem M0 2496 64 ++ w1)))
    (by rw [hw1]; exact hH _ hlen) (hHl _) (hHb _)
  exact run


/-- `TailSpec87G3S` is the statement at 50815. -/
theorem tailSpec87G3S_iff (E : Env3) (key : Key) (Hm : List Nat → List Nat) :
    L18f.TailSpec87G3S E key Hm ↔ TailSpecAtS E 50815 key Hm := Iff.rfl

/-- **`TailSpec87G3S` from the code of DFQ87G3** (the glue at 50815, the inverse at 51503, ten jump destinations). -/
theorem tailSpec87G3S_of (E : Env3) (hg : CodeAt E.toEnv.code 50815 glueG3)
    (hi : CodeAt E.toEnv.code 51503 invCodeG) (hjd : ∀ t ∈ jdG 50815, E.toEnv.jd t = true)
    (key : Key) (Hm : List Nat → List Nat) : L18f.TailSpec87G3S E key Hm :=
  tailGS 50815 (by decide) glueG3 glueOK_G3 E hg hi hjd key Hm

/-- **The tail of DFQ87G2** (glue at 50276), terminal premise on selectors < 256. -/
theorem tailSpec87G2S_of (E : Env3) (hg : CodeAt E.toEnv.code 50276 glueG2)
    (hi : CodeAt E.toEnv.code 50964 invCodeG) (hjd : ∀ t ∈ jdG 50276, E.toEnv.jd t = true)
    (key : Key) (Hm : List Nat → List Nat) : TailSpecAtS E 50276 key Hm :=
  tailGS 50276 (by decide) glueG2 glueOK_G2 E hg hi hjd key Hm

/-- `TailSpec87G3S` from the runtime image of DFQ87G3 (any immutables s) and its JUMPDESTs. -/
theorem tailSpec87G3S_rt (E : Env3) (s : Nat)
    (hc : ∀ p, E.toEnv.code p = (L3c.rtO L18c.G3.TOP L18c.G3.N L18c.G3.ps s).getD p 0)
    (hjd : ∀ d ∈ L18c.G3.jds, E.toEnv.jd d = true) (key : Key) (Hm : List Nat → List Nat) :
    L18f.TailSpec87G3S E key Hm :=
  tailSpec87G3S_of E (L3c.codeAt_seg _ _ _ s _ hc _ _ seg3_glue) (L3c.codeAt_seg _ _ _ s _ hc _ _ seg3_inv)
    (jd_of_sub _ _ jd3_sub _ hjd) key Hm

/-- **`TailSpec87G3S` for the deployed DFQ87G3** (L18c's environment of a call of the deployed contract). -/
theorem tailSpec87G3S_env {E : Env3} {xs : Nat → Nat} {W : Deploy.Codes} {s : Nat} {key' : Key} {addr : Nat → Nat}
    {dir : Nat → List UInt8} (V : L18c.Env87G L18c.G3.TOP L18c.G3.N L18c.G3.ps E xs W s key' addr dir)
    (key : Key) (Hm : List Nat → List Nat) : L18f.TailSpec87G3S E key Hm :=
  tailSpec87G3S_rt E s V.code (L18c.env3_jd V) key Hm

/-- The tail of the deployed DFQ87G2, terminal premise on selectors < 256. -/
theorem tailSpec87G2S_env {E : Env3} {xs : Nat → Nat} {W : Deploy.Codes} {s : Nat} {key' : Key} {addr : Nat → Nat}
    {dir : Nat → List UInt8} (V : L18c.Env87G L18c.G2.TOP L18c.G2.N L18c.G2.ps E xs W s key' addr dir)
    (key : Key) (Hm : List Nat → List Nat) : TailSpecAtS E 50276 key Hm :=
  tailSpec87G2S_of E (L3c.codeAt_seg _ _ _ s _ V.code _ _ seg2_glue) (L3c.codeAt_seg _ _ _ s _ V.code _ _ seg2_inv)
    (jd_of_sub _ _ jd2_sub _ (L18c.env2_jd V)) key Hm

end L18f.T
