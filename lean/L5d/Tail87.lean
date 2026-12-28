/- SPDX-License-Identifier: MIT
   The tail of DFQ87X2 against Noble (dfq87x2_tail): the glue of
   glue87_run with the 87 terminal, the 87 key contracts and the level-87
   Noble link of the inverse kernel.

   From pc 15507, if the forward records of the two groups (u 0: responses
   0..3 at 3680, u 1: responses 4..6 and the challenge at 11872) satisfy
   ForwardOutN 4, the terminal and the six key contracts are deployed at the
   addresses held at 2144 and 2336 + 32 c, the hint masks at 3424 + 32 r
   carry the hint bits of row r, and the helper at 2176 answers H on its
   1088-byte input, then the contract returns the bytes at 2272 when the
   first 64 bytes of H (µ ++ Noble's w1 encoding of the eight rows) equal c̃
   (at 2208 and 2240), and the bytes at 2304 otherwise. -/
import L5d.GlueRun87
import L5d.Row87

set_option autoImplicit false

namespace MLDSA.KS.L5d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.Q
open MLDSA.KS.L5 (ForwardOutN)

theorem memK_frame (Fs : Nat → List Nat → List Nat) (hSl : ∀ c I, c < 6 → (Fs c I).length = retN c)
    (MT : Nat → Nat) (x : Nat) :
    ∀ k, k ≤ 6 → (∀ i, i < k → x < retA (5 - i) ∨ retA (5 - i) + retN (5 - i) ≤ x) → memK Fs MT k x = MT x := by
  intro k
  induction k with
  | zero => intro _ _; rfl
  | succ k ih =>
    intro hk h
    simp only [memK]
    rw [wm_out _ _ _ _ (by rw [hSl _ _ (by omega)]; exact h k (by omega)), ih (by omega) (fun i hi => h i (by omega))]

/-- The bytes read by key contract c are not written by the contracts called before it. -/
theorem read_disj (c c' : Nat) (hc : c < c') (hc' : c' ≤ 5) (i : Nat)
    (hi : i < 128 * nqC c + 7 ∨ (8192 ≤ i ∧ i < 8192 + 128 * nqC c)) :
    argA c + i < retA c' ∨ retA c' + retN c' ≤ argA c + i := by
  have h6 : c < 6 := by omega
  rcases six c h6 with rfl|rfl|rfl|rfl|rfl|rfl <;> rcases six c' (by omega) with rfl|rfl|rfl|rfl|rfl|rfl <;>
    simp only [argA, firstC, retA, retN, nqC, List.getD_cons_zero, List.getD_cons_succ] at * <;> simp at * <;> omega

theorem term_bytes87 (cd : Nat → UInt8) : ∀ x, QT87.termMem cd x < 256 :=
  mstoreAll_lt _ _ (fun _ => by decide)

theorem wordN_zero_bytes (f : Nat → Nat) (b : Nat) : ∀ k, wordN k f b = 0 → ∀ j, j < k → f (b + j) = 0 := by
  intro k
  induction k with
  | zero => intro _ j hj; omega
  | succ k ih =>
    intro h j hj
    rw [wordN_succ] at h
    have h1 : wordN k f b = 0 := by omega
    have h2 : f (b + k) = 0 := by omega
    by_cases hjk : j = k
    · subst hjk; exact h2
    · exact ih h1 j (by omega)

/-- The first seven bytes of a record of the 87 terminal are zero (Z word of index 1, below 2^170). -/
theorem term_top (cd : Nat → UInt8) (u : Nat → Poly) (hf : ForwardOutN 4 cd u) (n j : Nat) (hn : n < 64) (hj : j < 7) :
    QT87.termMem cd (128 * n + j) = 0 := by
  have hz := QT87.record_z cd u hf n 1 hn (by decide)
  have hlt := S87.kron4_lt (fun j => QT87.gain j * (QTerm.phi (4*n + 1) * (transformE false (u j)).getD (4*n + 1) 0) % q)
    (fun j _ => Nat.mod_lt _ (by decide))
  have e : QT87.zA n 1 = 128 * n := by unfold QT87.zA QT87.recA; simp [QTerm.zOff]
  rw [e] at hz
  have h7 := (S87.split_200 (QT87.termMem cd) (128 * n) _ (fun _ _ => term_bytes87 cd _) hz
    (Nat.lt_of_lt_of_le hlt (by decide))).1
  exact wordN_zero_bytes _ _ 7 h7 j hj

theorem termOut_getD87 (cd : Nat → UInt8) (i : Nat) (hi : i < 8192) : (QT87.termOut cd).getD i 0 = QT87.termMem cd i := by
  simp [QT87.termOut, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]

/-- Memory after the terminals, at the records. -/
theorem memT_rec (M0 : Nat → Nat) (n j : Nat) (hn : n < 128) (hj : j < 128) :
    memT (fun I => QT87.termOut (cdOfL I)) M0 (3680 + 128 * n + j) =
      QT87.termMem (cdOfL (readMem M0 (3680 + 8192 * (n / 64)) 8192)) (128 * (n % 64) + j) := by
  unfold memT
  have l (I : List Nat) : (QT87.termOut (cdOfL I)).length = 8192 := by simp [QT87.termOut]
  by_cases h : n < 64
  · rw [wm_in _ _ _ _ (by omega) (by rw [l]; omega), termOut_getD87 _ _ (by omega),
      show n / 64 = 0 by omega, show n % 64 = n by omega]
    exact congrArg _ (by omega)
  · rw [wm_out _ _ _ _ (by rw [l]; omega), wm_in _ _ _ _ (by omega) (by rw [l]; omega), termOut_getD87 _ _ (by omega),
      show n / 64 = 1 by omega, show n % 64 = n - 64 by omega]
    exact congrArg _ (by omega)

theorem w1Bytes_len (y : Nat → Nat → Nat) (mask : Nat) : (w1Bytes y mask).length = 128 := by
  simp [w1Bytes, emitLE]

theorem dfq87x2_tail (key : Key) (u : Nat → Nat → Poly) (h : Rows) (H : List Nat → List Nat)
    (E : Env3) (hg : CodeAt E.toEnv.code 15507 glueB87) (hi : CodeAt E.toEnv.code 16187 (invCode87 ZS87))
    (hjd : ∀ t ∈ jd87, E.toEnv.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds m : Nat)
    (hF : ∀ g, g < 2 → ForwardOutN 4 (cdOfL (readMem M0 (3680 + 8192 * g) 8192)) (u g))
    (hT : ∀ I, I.length = 8192 → E.toEnv.call (wordAt M0 2144) I = runCode QT87.termImage I)
    (dir : Nat → List UInt8)
    (hS : ∀ c, c < 6 → ∀ I, E.toEnv.call (wordAt M0 (2336 + 32 * c)) I =
      runCode (S87.slabCode key (firstC c) (nqC c) 384 ++ dir c) I)
    (hmask : ∀ r, r < 8 → ∀ k, k < 256 → (wordAt M0 (3424 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hH : ∀ I, I.length = 1088 → E.toEnv.call (wordAt M0 2176) I = some (H I)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) :
    let w1 := (List.range 8).flatMap fun r => (nobleRow .l87 key (zOf87 u) (cOf87 u) h r).map UInt8.toNat
    let out := H (readMem M0 2592 64 ++ w1)
    ∃ m', Reach3 E (.run ⟨15507, S, M0, rds⟩, m)
      (.ret (if readMem M0 2208 32 = out.take 32 ∧ readMem M0 2240 32 = (out.drop 32).take 32
        then readMem M0 2272 32 else readMem M0 2304 32), m') := by
  intro w1 out
  let Ft : List Nat → List Nat := fun I => QT87.termOut (cdOfL I)
  let Fs : Nat → List Nat → List Nat := fun c I =>
    S87.slabOut (cdOfL I) (nqC c) 384 (S87.keyK (firstC c)) (S87.keyAA key (firstC c))
  let y : Nat → Nat → Nat → Nat := fun r => y87 key u r
  let cdT : Nat → Nat → UInt8 := fun g => cdOfL (readMem M0 (3680 + 8192 * g) 8192)
  have hFt : ∀ I, I.length = 8192 → E.toEnv.call (wordAt M0 2144) I = some (Ft I) :=
    fun I hI => (hT I hI).trans (QT87.term_out I)
  have hFtl : ∀ I, (Ft I).length = 8192 := fun I => by simp [Ft, QT87.termOut]
  have hFtb : ∀ I, ∀ v ∈ Ft I, v < 256 := by
    intro I v hv; simp only [Ft, QT87.termOut, List.mem_map] at hv; obtain ⟨i, _, rfl⟩ := hv; exact term_bytes87 _ _
  have hnq (c : Nat) : nqC c ≤ 11 := (nqC_le c).2
  have hFs : ∀ c, c < 6 → ∀ I, I.length = argN c → E.toEnv.call (wordAt M0 (2336 + 32 * c)) I = some (Fs c I) := by
    intro c hc I _
    rw [hS c hc I]
    exact runCode_of _ _ _ (S87.slabCode_exec key (firstC c) (nqC c) 384 (by have := hnq c; omega)
      (by have := hnq c; omega) _ _)
  have hFsl : ∀ c I, c < 6 → (Fs c I).length = retN c := by
    intro c I _; simp [Fs, S87.slabOut, S87.outSize, retN]
  have hFsb : ∀ c I, ∀ v ∈ Fs c I, v < 256 := by
    intro c I v hv; simp only [Fs, S87.slabOut, List.mem_map] at hv; obtain ⟨i, _, rfl⟩ := hv
    exact mstoreAll_lt _ _ (fun _ => by decide) _
  -- the row words
  have hY : ∀ c, c < 6 → ∀ r, r < 8 → ∀ m, m < nqC c →
      wordN 32 (fun j => (outC Fs (memT Ft M0) c).getD j 0) (384 * r + 32 * m) =
        pk (y r (firstC c + m) 0) (y r (firstC c + m) 1) (y r (firstC c + m) 2) (y r (firstC c + m) 3) := by
    intro c hc r hr mm hm
    have hn := nqC_le c
    generalize hI : readMem (memK Fs (memT Ft M0) (5 - c)) (argA c) (argN c) = Ic
    have hout : outC Fs (memT Ft M0) c = Fs c Ic := by unfold outC; rw [hI]
    have hfirst : firstC c + nqC c ≤ 64 := by
      rcases six c hc with rfl|rfl|rfl|rfl|rfl|rfl <;> decide
    -- the bytes of the input
    have hbyte (i : Nat) (hi : i < 128 * nqC c + 7 ∨ (8192 ≤ i ∧ i < 8192 + 128 * nqC c)) :
        Ic.getD i 0 = memT Ft M0 (argA c + i) := by
      rw [← hI, rm_getD _ _ _ _ (by unfold argN; omega)]
      apply memK_frame Fs hFsl _ _ (5 - c) (by omega)
      intro k hk
      exact read_disj c (5 - k) (by omega) (by omega) i hi
    have hIl : Ic.length = argN c := by rw [← hI, rm_length]
    have hst := S87.slab_terminal key u cdT (fun g hg => hF g hg) (firstC c) (nqC c) 384 (by omega) hfirst
      (by omega) (by omega) (cdOfL Ic) []
      (by
        intro g hg mm' hm' off hoff
        have e1 : (cdOfL Ic (8192 * g + 128 * mm' + off)).toNat = Ic.getD (8192 * g + 128 * mm' + off) 0 % 256 := by
          simp only [cdOfL, u8]
        rw [e1, hbyte _ (by rcases (show g = 0 ∨ g = 1 by omega) with rfl|rfl <;> omega)]
        have e2 : argA c + (8192 * g + 128 * mm' + off) = 3680 + 128 * (64 * g + firstC c + mm') + off := by
          unfold argA; omega
        rw [e2, memT_rec M0 _ _ (by omega) hoff, show (64 * g + firstC c + mm') / 64 = g by omega,
          show (64 * g + firstC c + mm') % 64 = firstC c + mm' by omega]
        exact Nat.mod_eq_of_lt (term_bytes87 _ _))
      (by
        intro g hg j hj
        rcases (show g = 0 ∨ g = 1 by omega) with rfl|rfl
        · have e1 : cdOfL Ic (8192 * 0 + 128 * nqC c + j) = UInt8.ofNat (Ic.getD (128 * nqC c + j) 0) := by
            simp only [cdOfL, Nat.mul_zero, Nat.zero_add]
          rw [e1, hbyte _ (by omega)]
          have e2 : argA c + (128 * nqC c + j) = 3680 + 128 * (firstC c + nqC c) + j := by unfold argA; omega
          rw [e2, memT_rec M0 _ _ (by omega) (by omega)]
          have ht := term_top _ (u ((firstC c + nqC c) / 64)) (hF _ (by omega)) ((firstC c + nqC c) % 64) j
            (Nat.mod_lt _ (by decide)) hj
          rw [ht]; rfl
        · have e1 : cdOfL Ic (8192 * 1 + 128 * nqC c + j) = UInt8.ofNat (Ic.getD (8192 * 1 + 128 * nqC c + j) 0) := rfl
          rw [e1, List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [hIl]; unfold argN; omega)]
          rfl)
    rw [hout]
    have hw := hst.2 r mm hr hm
    rw [← quartetWord_y87 key u r (firstC c + mm) (by omega), ← hw]
    apply wordN_shift
    intro j hj
    have hlt : 384 * r + 32 * mm + j < S87.outSize (nqC c) 384 := by unfold S87.outSize; omega
    simp only [Fs, S87.slabOut, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hlt, Option.map_some,
      Option.getD_some]
    exact congrArg _ (by unfold S87.outAt; omega)
  have hw1 : (List.range 8).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3424 + 32 * r))) = w1 :=
    fm_congr _ _ _ (fun r hr => w1_87 key u h r _ (hmask r (List.mem_range.mp hr)))
  have hlen : (readMem M0 2592 64 ++ (List.range 8).flatMap (fun r => w1Bytes (y r) (wordAt M0 (3424 + 32 * r)))).length
      = 1088 := by
    rw [List.length_append, rm_length]
    simp [List.range_succ, List.flatMap_append, List.length_append, w1Bytes_len]
  have run := glue87_run E hg hi hjd M0 hM0 S rds m Ft hFt hFtl hFtb Fs hFs hFsl hFsb y (fun r => y87_lt key u r) hY
    out (by rw [hH _ hlen, hw1]) (hHl _) (hHb _)
  exact run

end MLDSA.KS.L5d
