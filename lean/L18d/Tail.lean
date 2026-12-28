/- SPDX-License-Identifier: MIT
   L18d: **the tail of DFQ87G3 / DFQ87G2 against Noble** (L18b's `TailSpec87G3`).

   `tailG` (any base t0 and glue bytes G with `glueOK t0 G`): from t0, if the forward records of the two groups
   (u 0 at 3584, u 1 at 11776) satisfy `ForwardOutN 4`, the terminal and the three key contracts answer at the
   addresses held at 2144 and 2336 + 32 c, the hint masks at 3328 + 32 r carry the hint bits of row r and the helper
   at 2176 answers Hm on marked inputs, then the contract returns the bytes at 2272 when the first 64 bytes of
   Hm (MARK ‖ µ ‖ Noble's w1 encoding of the eight rows) equal c̃ (2208, 2240), and the bytes at 2304 otherwise.
   It is L5d's `dfq87x2_tail` for the G layout: L5's `S87.slab_terminal` for contracts (0, 22, 736), (22, 21, 704),
   (43, 21, 704), `read_disjG` (no earlier call overwrites the bytes that a later call reads), L5d's `term_top`
   (the 7 zero bytes behind a last record), `quartetWord_y87` / `w1_87` (Noble's rows).

   * `tailSpec87G3_of`: `TailSpec87G3 E key Hm` from the code facts of [50815, 56858) (glue `glueG3`, decided by
     `glueOK_G3`; the inverse `invCodeG` at 51503; ten jump destinations).
   * `tailSpec87G2_of`: the same statement at 50276 for DFQ87G2 (`TailSpecAt E 50276 key Hm`). -/
import L18d.Run
import L5d.Tail87

set_option autoImplicit false
set_option linter.deprecated false

namespace L18d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.Q
open MLDSA.KS.L5 (ForwardOutN)

/-- **The tail statement at base t0** (L18b's `TailSpec87G3` with 50815 replaced by t0). -/
def TailSpecAt (E : Env3) (t0 : Nat) (key : Key) (Hm : List Nat → List Nat) : Prop :=
  ∀ (u : Nat → Nat → Poly) (h : Rows) (M0 : Nat → Nat), (∀ a, M0 a < 256) → ∀ (S : List Nat) (rds m : Nat),
    (∀ g, g < 2 → L5.ForwardOutN 4 (cdOfL (readMem M0 (3584 + 8192 * g) 8192)) (u g)) →
    (∀ I, I.length = 8192 → E.toEnv.call (wordAt M0 2144) I = runCode QT87.termImage I) →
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

/-- L18b's statement is the one at 50815. -/
theorem tailSpec87G3_iff (E : Env3) (key : Key) (Hm : List Nat → List Nat) :
    L18b.TailSpec87G3 E key Hm ↔ TailSpecAt E 50815 key Hm := Iff.rfl

/-! ## Memory after the terminals and the reads of the key contracts -/

/-- Memory after the terminals, at the records. -/
theorem memT_rec (Ft : List Nat → List Nat) (hFt : ∀ I, Ft I = QT87.termOut (cdOfL I)) (M0 : Nat → Nat) (n j : Nat)
    (hn : n < 128) (hj : j < 128) :
    memT Ft M0 (3584 + 128 * n + j) =
      QT87.termMem (cdOfL (readMem M0 (3584 + 8192 * (n / 64)) 8192)) (128 * (n % 64) + j) := by
  unfold memT
  have l (I : List Nat) : (Ft I).length = 8192 := by rw [hFt]; simp [QT87.termOut]
  by_cases h : n < 64
  · rw [wm_in _ _ _ _ (by omega) (by rw [l]; omega), hFt, L5d.termOut_getD87 _ _ (by omega),
      show n / 64 = 0 by omega, show n % 64 = n by omega]
    exact congrArg _ (by omega)
  · rw [wm_out _ _ _ _ (by rw [l]; omega), wm_in _ _ _ _ (by omega) (by rw [l]; omega), hFt,
      L5d.termOut_getD87 _ _ (by omega), show n / 64 = 1 by omega, show n % 64 = n - 64 by omega]
    exact congrArg _ (by omega)

/-- The bytes read by key contract c are not written by the contracts called before it. -/
theorem read_disjG (c c' : Nat) (hc : c < c') (hc' : c' ≤ 2) (i : Nat)
    (hi : i < 128 * nqK c + 7 ∨ (8192 ≤ i ∧ i < 8192 + 128 * nqK c)) :
    argAK c + i < retAK c' ∨ retAK c' + retNK c' ≤ argAK c + i := by
  rcases (show c = 0 ∨ c = 1 by omega) with rfl|rfl <;> rcases (show c' = 1 ∨ c' = 2 by omega) with rfl|rfl <;>
    simp only [argAK, retAK, retNK, stK, nqK, firstK, L18b.nqG, L18b.firstG] at * <;> simp at * <;> omega

/-! ## The tail at t0 -/

theorem tailG (t0 : Nat) (ht0 : t0 + 1000 < 2 ^ 256) (G : List Nat) (hok : glueOK t0 G = true)
    (E : Env3) (hg : CodeAt E.toEnv.code t0 G) (hi : CodeAt E.toEnv.code (invL t0) invCodeG)
    (hjd : ∀ t ∈ jdG t0, E.toEnv.jd t = true) (key : Key) (Hm : List Nat → List Nat) :
    TailSpecAt E t0 key Hm := by
  intro u h M0 hM0 S rds m hF hT dir hS hmask hH hHl hHb
  let w1 := (List.range 8).flatMap fun r => (nobleRow .l87 key (L5d.zOf87 u) (L5d.cOf87 u) h r).map UInt8.toNat
  let Ft : List Nat → List Nat := fun I => QT87.termOut (cdOfL I)
  let Fs : Nat → List Nat → List Nat := fun c I =>
    S87.slabOut (cdOfL I) (nqK c) (stK c) (S87.keyK (firstK c)) (S87.keyAA key (firstK c))
  let y : Nat → Nat → Nat → Nat := fun r => L5d.y87 key u r
  let cdT : Nat → Nat → UInt8 := fun g => cdOfL (readMem M0 (3584 + 8192 * g) 8192)
  have hFt : ∀ I, I.length = 8192 → E.toEnv.call (wordAt M0 2144) I = some (Ft I) :=
    fun I hI => (hT I hI).trans (QT87.term_out I)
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
  have run := glueG_run E t0 ht0 G hok hg hi hjd M0 hM0 S rds m Ft hFt hFtl hFtb Fs hFs hFsl hFsb y
    (fun r => L5d.y87_lt key u r) hY (Hm (wordBytes L18b.MARK ++ (readMem M0 2496 64 ++ w1)))
    (by rw [hw1]; exact hH _ hlen) (hHl _) (hHb _)
  exact run

/-! ## DFQ87G3 and DFQ87G2 -/

set_option maxRecDepth 100000 in
theorem glueOK_G3 : glueOK 50815 glueG3 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem glueOK_G2 : glueOK 50276 glueG2 = true := by decide +kernel

/-- **L18b's `TailSpec87G3`, from the code of DFQ87G3**: the glue at 50815, the inverse subroutine at 51503 and the
    ten jump destinations of the tail. -/
theorem tailSpec87G3_of (E : Env3) (hg : CodeAt E.toEnv.code 50815 glueG3)
    (hi : CodeAt E.toEnv.code 51503 invCodeG) (hjd : ∀ t ∈ jdG 50815, E.toEnv.jd t = true)
    (key : Key) (Hm : List Nat → List Nat) : L18b.TailSpec87G3 E key Hm :=
  tailG 50815 (by decide) glueG3 glueOK_G3 E hg hi hjd key Hm

/-- **The tail of DFQ87G2** (the same glue linked at 50276, the inverse at 50964). -/
theorem tailSpec87G2_of (E : Env3) (hg : CodeAt E.toEnv.code 50276 glueG2)
    (hi : CodeAt E.toEnv.code 50964 invCodeG) (hjd : ∀ t ∈ jdG 50276, E.toEnv.jd t = true)
    (key : Key) (Hm : List Nat → List Nat) : TailSpecAt E 50276 key Hm :=
  tailG 50276 (by decide) glueG2 glueOK_G2 E hg hi hjd key Hm

end L18d
