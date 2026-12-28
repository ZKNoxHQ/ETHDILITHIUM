/- SPDX-License-Identifier: MIT
   L20a: **the tail of DFQ44G3 / DFQ44G2 against Noble** (`TailSpec44G3S`, the ML-DSA-44 form of L18f's
   `TailSpec87G3S`).

   `tail44` (any base t0 and glue bytes G with `glueOK44 t0 G`, Evm2): from t0, if the five forward outputs at
   ZS = 3264 satisfy `ForwardOutN 5`, the terminal (address at 2144) answers `QT44.termImage` on them, the key
   contract (address at 2336) runs `L19e.slabG key ++ dir 0`, the hint masks at 3136 + 32 r carry the hint bits of
   row r and the helper at 2176 answers Hm on marked inputs, then the contract returns the bytes at 2272 when the
   first 32 bytes of Hm (MARK ‖ µ ‖ Noble's w1 encoding of the four rows) equal c̃ (2208), and the bytes at 2304
   otherwise. It is L5c's `dfq44x2_tail` for the G layout (one key contract of 64 quartets, rows 2080 bytes apart:
   L5's `S44.slab_terminal` with (first, nq, st) = (0, 64, 2080)), with L18f's terminal premise (asked only on
   selectors below 256: a forward output has such a selector, `term_sel44`).

   * `TailSpecAt44S E t0 key Hm`: the statement at t0 (Evm3, the shape of L18f's `TailSpecAtS`).
   * `TailSpec44G3S E key Hm := TailSpecAt44S E 50156 key Hm` (DFQ44G3), `TailSpec44G2S` at 49603 (DFQ44G2).
   * `tailSpec44G3S_of` / `tailSpec44G2S_of`: from the code facts (glue, inverse at t0 + 288, six JUMPDESTs). -/
import L20a.Glue
import L20a.Data
import L19e.Key
import L5c.Tail44
import L16i.HostM
import L5d.GlueRun87

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.Q MLDSA.KS.L5b
open MLDSA.KS.L5 (ForwardOutN)

/-! ## The terminal premise: a forward output has a selector below 256 -/

/-- A forward output (`ForwardOutN nb`, nb > 0) has a selector below 256 (its first word is a bounded lane word; the
    proof of L18f's `term_sel87`). -/
theorem term_selN (nb : Nat) (hnb : 0 < nb) (cd : Nat → UInt8) (u : Nat → Poly) (hF : ForwardOutN nb cd u) :
    Dec.selector cd < 256 := by
  have hb := hF.bounded 0 0 3 hnb (by decide) (by decide)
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

/-! ## The statement -/

/-- Noble's w1 bytes of the four rows (ML-DSA-44, UseHint with the hint rows h). -/
def w1N44 (key : Key) (u : Nat → Poly) (h : Rows) : List Nat :=
  (List.range 4).flatMap fun r => (nobleRow .l44 key (zOf44 u) (cOf44 u) h r).map UInt8.toNat

/-- **The tail statement at base t0** (L18f's `TailSpecAtS` for the ML-DSA-44 G layout). -/
def TailSpecAt44S (E : Env3) (t0 : Nat) (key : Key) (Hm : List Nat → List Nat) : Prop :=
  ∀ (u : Nat → Poly) (h : Rows) (M0 : Nat → Nat), (∀ a, M0 a < 256) → ∀ (S : List Nat) (rds m : Nat),
    L5.ForwardOutN 5 (cdOfL (readMem M0 3264 10240)) u →
    (∀ I, I.length = 10240 → Dec.selector (cdOfL I) < 256 → E.toEnv.call (wordAt M0 2144) I = runCode QT44.termImage I) →
    ∀ (dir : Nat → List UInt8), (∀ I, E.toEnv.call (wordAt M0 2336) I = runCode (L19e.slabG key ++ dir 0) I) →
    (∀ r, r < 4 → ∀ k, k < 256 → (wordAt M0 (3136 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) →
    (∀ J, J.length + 168 < 2 ^ 256 → E.toEnv.call (wordAt M0 2176) (wordBytes L18b.MARK ++ J) =
      some (Hm (wordBytes L18b.MARK ++ J))) →
    (∀ J, (Hm (wordBytes L18b.MARK ++ J)).length = 136) → (∀ J, ∀ v ∈ Hm (wordBytes L18b.MARK ++ J), v < 256) →
    ∃ m', Reach3 E (.run ⟨t0, S, M0, rds⟩, m)
      (.ret (if readMem M0 2208 32 = (Hm (wordBytes L18b.MARK ++ (readMem M0 2432 64 ++ w1N44 key u h))).take 32
        then readMem M0 2272 32 else readMem M0 2304 32), m')

/-- **The tail of DFQ44G3** (runtime [50156, 58189)), as consumed by a host proof: the statement at 50156. -/
def TailSpec44G3S (E : Env3) (key : Key) (Hm : List Nat → List Nat) : Prop := TailSpecAt44S E 50156 key Hm

/-- **The tail of DFQ44G2** (runtime [49603, 57636): DFQ44G3's tail moved by −553). -/
def TailSpec44G2S (E : Env3) (key : Key) (Hm : List Nat → List Nat) : Prop := TailSpecAt44S E 49603 key Hm

/-! ## Memory between the kernel calls -/

/-- State before the kernel call of row r (memory M; MC the memory after the two calls). -/
structure RowInv44 (M0 MC : Nat → Nat) (y : Nat → Nat → Nat → Nat) (r : Nat) (M : Nat → Nat) : Prop where
  bytes : ∀ a, M a < 256
  rows : ∀ m, m < 64 → wordAt M (3296 + 32 * m) = pk (y r m 0) (y r m 1) (y r m 2) (y r m 3)
  frame : ∀ x, 2104 ≤ x → (x < 3296 ∨ 5344 ≤ x) → (x < 2496 ∨ 2496 + 192 * r ≤ x) → M x = MC x
  w1 : ∀ k, k < r → readMem M (2496 + 192 * k) 192 = w1Bytes44 (y k) (wordAt M0 (3136 + 32 * k))
  mask : wordAt M 2072 = wordAt M0 (3136 + 32 * r)

/-- The kernel of row r, with the words of RowInv44. -/
theorem row_kernel44 (E : Env) (t0 : Nat) (hi : CodeAt E.code (invL44 t0) invCode44G) (M0 MC : Nat → Nat)
    (y : Nat → Nat → Nat → Nat) (hy : ∀ r n l, y r n l < 8380417) (r : Nat) (M : Nat → Nat)
    (I : RowInv44 M0 MC y r M) (hj : E.jd (retL44 t0 r) = true) (T : List Nat) (rds : Nat) :
    ∃ N dead, Reach E (.run ⟨invL44 t0, retL44 t0 r :: T, M, rds⟩) (.run ⟨retL44 t0 r, dead ++ T, N, rds⟩) ∧
      Fixed M N ∧ (∀ a, N a < 256) ∧ readMem N 0 192 = w1Bytes44 (y r) (wordAt M0 (3136 + 32 * r)) := by
  obtain ⟨N, dead, h, hf, hb, hw⟩ := inv_call44G E (invL44 t0) hi M I.bytes (y r) (hy r)
    (fun n hn => by unfold rowsG44; exact I.rows n hn) _ hj T rds
  exact ⟨N, dead, h, hf, hb, by rw [hw, I.mask]⟩

/-- RowInv44 is kept by the glue between two kernel calls. -/
theorem row_step44 (M0 MC : Nat → Nat) (hlow : ∀ x, x < 3264 → MC x = M0 x) (y : Nat → Nat → Nat → Nat)
    (hR : ∀ r, r < 4 → ∀ m, m < 64 → wordAt MC (3296 + 2080 * r + 32 * m) = pk (y r m 0) (y r m 1) (y r m 2) (y r m 3))
    (r : Nat) (hr : r < 3) (M N : Nat → Nat) (I : RowInv44 M0 MC y r M) (hf : Fixed M N) (hb : ∀ a, N a < 256)
    (hw : readMem N 0 192 = w1Bytes44 (y r) (wordAt M0 (3136 + 32 * r))) :
    RowInv44 M0 MC y (r + 1) (rowNext44 r N) := by
  generalize hN1 : writeMem N (2496 + 192 * r) (readMem N 0 192) = N1
  generalize hN2 : mstore N1 2072 (wordAt N1 (3168 + 32 * r)) = N2
  generalize hN3 : writeMem N2 3296 (readMem N2 (3296 + 2080 * (r + 1)) 2048) = N3
  have e : rowNext44 r N = N3 := by rw [← hN3, ← hN2, ← hN1]; rfl
  rw [e]
  have b1 : ∀ x, N1 x < 256 := by rw [← hN1]; exact wm_bytes _ hb _ _ (rm_bytes _ hb _ _)
  have b2 : ∀ x, N2 x < 256 := by rw [← hN2]; exact mstore_bytes _ b1 _ _
  have b3 : ∀ x, N3 x < 256 := by rw [← hN3]; exact wm_bytes _ b2 _ _ (rm_bytes _ b2 _ _)
  -- pointwise
  have p3 (x : Nat) (hx : x < 3296 ∨ 5344 ≤ x) : N3 x = N2 x := by
    rw [← hN3]; exact wm_out _ _ _ _ (by rw [rm_length]; omega)
  have p3in (j : Nat) (hj : j < 2048) : N3 (3296 + j) = N2 (3296 + 2080 * (r + 1) + j) := by
    rw [← hN3, wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega), show 3296 + j - 3296 = j by omega,
      rm_getD _ _ _ _ hj]
  have p2 (x : Nat) (hx : 2104 ≤ x) : N2 x = N1 x := by rw [← hN2]; exact mstore_out _ _ _ _ (by omega)
  have p1 (x : Nat) (hx : x < 2496 + 192 * r ∨ 2496 + 192 * r + 192 ≤ x) : N1 x = N x := by
    rw [← hN1]; exact wm_out _ _ _ _ (by rw [rm_length]; omega)
  refine ⟨b3, ?_, ?_, ?_, ?_⟩
  · -- rows
    intro m hm
    rw [← hR (r + 1) (by omega) m hm]
    apply word_congr
    intro j hj
    rw [show 3296 + 32 * m + j = 3296 + (32 * m + j) by omega, p3in _ (by omega), p2 _ (by omega),
      p1 _ (by omega), hf _ (by omega), show 3296 + 2080 * (r + 1) + (32 * m + j) = 3296 + 2080 * (r + 1) + 32 * m + j
        by omega]
    exact I.frame _ (by omega) (by omega) (by omega)
  · -- frame
    intro x hx hs hw1
    rw [p3 _ hs, p2 _ hx, p1 _ (by omega), hf _ (by omega)]
    exact I.frame x hx hs (by omega)
  · -- w1
    intro k hk
    have hw' : readMem N3 (2496 + 192 * k) 192 = readMem N1 (2496 + 192 * k) 192 := by
      apply rm_ext; intro j hj
      rw [p3 _ (by omega), p2 _ (by omega)]
    rw [hw']
    by_cases hkr : k = r
    · subst hkr
      rw [← hw]
      apply rm_ext; intro j hj
      rw [← hN1, wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega),
        show 2496 + 192 * k + j - (2496 + 192 * k) = j by omega, rm_getD _ _ _ _ hj]
    · rw [← I.w1 k (by omega)]
      apply rm_ext; intro j hj
      rw [p1 _ (by omega), hf _ (by omega)]
  · -- mask
    have e2 : wordAt N3 2072 = wordAt N2 2072 := by apply word_congr; intro j hj; exact p3 _ (by omega)
    rw [e2, ← hN2, wordAt_mstore_same, Nat.mod_eq_of_lt (Q.word_lt _ b1 _)]
    apply word_congr; intro j hj
    rw [p1 _ (by omega), hf _ (by omega), I.frame _ (by omega) (by omega) (by omega),
      hlow _ (by omega), show 3168 + 32 * r + j = 3136 + 32 * (r + 1) + j by omega]

/-- The jump destinations of the tail at t0: the inverse, the "differs" label and the four return labels. -/
def jd44 (t0 : Nat) : List Nat := [invL44 t0, t0 + 264] ++ (List.range 4).map (fun r => retL44 t0 r)

theorem jd44_mem (E : Env) (t0 : Nat) (hjd : ∀ t ∈ jd44 t0, E.jd t = true) :
    E.jd (invL44 t0) = true ∧ E.jd (t0 + 264) = true ∧ (∀ r, r < 4 → E.jd (retL44 t0 r) = true) := by
  refine ⟨hjd _ (by simp [jd44]), hjd _ (by simp [jd44]), fun r hr => hjd _ ?_⟩
  unfold jd44; simp only [List.mem_append, List.mem_map, List.mem_range]; exact Or.inr ⟨r, hr, rfl⟩

theorem rm_rows192 (F : Nat → Nat) (a : Nat) :
    ∀ n, readMem F a (192 * n) = (List.range n).flatMap (fun k => readMem F (a + 192 * k) 192) := by
  intro n
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [show 192 * (n + 1) = 192 * n + 192 by omega, L5d.rm_add, ih, List.range_succ, List.flatMap_append]
    simp

/-! ## The whole glue, the calls given as functions of their inputs -/

theorem glue44_run (E : Env) (t0 : Nat) (G : List Nat) (hok : glueOK44 t0 G = true)
    (hg : CodeAt E.code t0 G) (hi : CodeAt E.code (invL44 t0) invCode44G)
    (hjd : ∀ t ∈ jd44 t0, E.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds : Nat)
    (Ft : List Nat → List Nat)
    (hT0 : E.call (wordAt M0 2144) (readMem M0 3264 10240) = some (Ft (readMem M0 3264 10240)))
    (hTl : ∀ I, (Ft I).length = 8704) (hTb : ∀ I, ∀ v ∈ Ft I, v < 256)
    (Fs : List Nat → List Nat)
    (hS : ∀ I, I.length = 8704 → E.call (wordAt M0 2336) I = some (Fs I))
    (hSl : ∀ I, (Fs I).length = 8288) (hSb : ∀ I, ∀ v ∈ Fs I, v < 256)
    (y : Nat → Nat → Nat → Nat) (hy : ∀ r n l, y r n l < 8380417)
    (hY : ∀ r, r < 4 → ∀ m, m < 64 →
      wordN 32 (fun j => (Fs (Ft (readMem M0 3264 10240))).getD j 0) (2080 * r + 32 * m) =
        pk (y r m 0) (y r m 1) (y r m 2) (y r m 3))
    (outH : List Nat)
    (hH : E.call (wordAt M0 2176) (wordBytes L18b.MARK ++ (readMem M0 2432 64 ++
      (List.range 4).flatMap (fun r => w1Bytes44 (y r) (wordAt M0 (3136 + 32 * r))))) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    Reach E (.run ⟨t0, S, M0, rds⟩)
      (.ret (if readMem M0 2208 32 = outH.take 32 then readMem M0 2272 32 else readMem M0 2304 32)) := by
  obtain ⟨jI, jE, jR⟩ := jd44_mem E t0 hjd
  generalize hMC : memC Ft Fs M0 = MC
  have hMT : readMem (writeMem M0 3264 (Ft (readMem M0 3264 10240))) 3264 8704 = Ft (readMem M0 3264 10240) := by
    apply (rm_eq_iff _ _ _ _ (hTl _)).mpr
    intro j hj
    rw [wm_in _ _ _ _ (by omega) (by rw [hTl]; omega), show 3264 + j - 3264 = j by omega]
  have hMCb : ∀ a, MC a < 256 := by
    rw [← hMC]; exact wm_bytes _ (wm_bytes _ hM0 _ _ (hTb _)) _ _ (hSb _)
  have hlow : ∀ x, x < 3264 → MC x = M0 x := by
    intro x hx; rw [← hMC]; unfold memC
    rw [wm_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega)]
  have hR : ∀ r, r < 4 → ∀ m, m < 64 →
      wordAt MC (3296 + 2080 * r + 32 * m) = pk (y r m 0) (y r m 1) (y r m 2) (y r m 3) := by
    intro r hr m hm
    rw [← hY r hr m hm, wordAt_eq]
    apply wordN_shift
    intro j hj
    rw [← hMC]; unfold memC
    rw [hMT, wm_in _ _ _ _ (by omega) (by rw [hSl]; omega),
      show 3296 + 2080 * r + 32 * m + j - 3296 = 2080 * r + 32 * m + j by omega]
  -- the calls and row 0
  have hp := glueOK44_parts t0 G hok
  have hb0 : E.code t0 = 0x5b := by
    have := byte_of _ _ _ hg 0 _ (by rw [hp.2.2.2.2.2.1]; decide) hp.2.2.2.2.2.2
    simpa using this
  obtain ⟨rd, sC⟩ := calls44 E t0 G hok hg M0 S rds Ft hT0 hTl Fs hS hSl
  rw [hMC] at sC
  have s0 := reach_trans (reach_step (st_jumpdest E t0 S M0 rds hb0))
    (reach_trans sC (row0_44 E t0 G hok hg jI S MC rd))
  have I0 : RowInv44 M0 MC y 0 (mstore MC 2072 (wordAt MC 3136)) := by
    refine ⟨mstore_bytes _ hMCb _ _, ?_, ?_, ?_, ?_⟩
    · intro m hm
      rw [← show wordAt MC (3296 + 2080 * 0 + 32 * m) = _ from hR 0 (by decide) m hm]
      apply word_congr; intro j hj
      rw [mstore_out _ _ _ _ (by omega)]
    · intro x hx _ _
      rw [mstore_out _ _ _ _ (by omega)]
    · intro k hk; omega
    · rw [wordAt_mstore_same, Nat.mod_eq_of_lt (Q.word_lt _ hMCb _)]
      apply word_congr; intro j hj; exact hlow _ (by omega)
  -- the rows
  have ind : ∀ r, r ≤ 3 → ∃ T M, Reach E (.run ⟨t0, S, M0, rds⟩) (.run ⟨invL44 t0, retL44 t0 r :: T, M, rd⟩) ∧
      RowInv44 M0 MC y r M := by
    intro r
    induction r with
    | zero => exact fun _ => ⟨S, _, s0, I0⟩
    | succ r ih =>
      intro hr
      obtain ⟨T, M, h1, I⟩ := ih (by omega)
      obtain ⟨N, dead, h2, hf, hb, hw⟩ := row_kernel44 E t0 hi M0 MC y hy r M I (jR r (by omega)) T rd
      have h3 := row44 E t0 G hok hg r (by omega) jI (dead ++ T) N rd
      exact ⟨dead ++ T, rowNext44 r N, reach_trans h1 (reach_trans h2 h3),
        row_step44 M0 MC hlow y hR r (by omega) M N I hf hb hw⟩
  obtain ⟨T, M, h1, I⟩ := ind 3 (by decide)
  obtain ⟨N, dead, h2, hf, hb, hw⟩ := row_kernel44 E t0 hi M0 MC y hy 3 M I (jR 3 (by decide)) T rd
  -- memory of the final block
  have hN (x : Nat) (h1 : 2104 ≤ x) (h2 : x < 2496) : N x = M0 x := by
    rw [hf _ (by omega), I.frame x h1 (by omega) (by omega), hlow _ (by omega)]
  have hin : readMem (memF44 N) 2400 864 =
      wordBytes L18b.MARK ++ (readMem M0 2432 64 ++
        (List.range 4).flatMap (fun r => w1Bytes44 (y r) (wordAt M0 (3136 + 32 * r)))) := by
    unfold memF44
    rw [show (864 : Nat) = 32 + 832 from rfl, L16i.rm_mark]
    congr 1
    rw [show (832 : Nat) = 64 + 192 * 4 from rfl, L5d.rm_add, rm_rows192]
    have e1 : readMem (mstore (writeMem N 3072 (readMem N 0 192)) 2400 L18b.MARK) (2400 + 32) 64 =
        readMem M0 2432 64 := by
      apply rm_ext; intro j hj
      rw [mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by omega), hN _ (by omega) (by omega)]
    rw [e1]
    refine congrArg (fun L => readMem M0 2432 64 ++ L) ?_
    · apply L5d.fm_congr
      intro k hk
      have hk' := List.mem_range.mp hk
      by_cases h3 : k = 3
      · subst h3
        rw [← hw]
        apply rm_ext; intro j hj
        rw [mstore_out _ _ _ _ (by omega), wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega), rm_getD _ _ _ _ (by omega)]
        exact congrArg N (by omega)
      · rw [← I.w1 k (by omega)]
        apply rm_ext; intro j hj
        rw [mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by rw [rm_length]; omega), hf _ (by omega)]
  have w2176 : wordAt N 2176 = wordAt M0 2176 := by
    apply word_congr; intro j hj; exact hN _ (by omega) (by omega)
  have h3 := final44 E t0 G hok hg jE (dead ++ T) N rd hb outH (by rw [w2176, hin]; exact hH) hHl hHb
  generalize hMH : writeMem (memF44 N) 0 (outH.take 32) = MH at h3
  have hMHb : ∀ x, MH x < 256 := by
    rw [← hMH]; exact wm_bytes _ (mstore_bytes _ (wm_bytes _ hb _ _ (rm_bytes _ hb _ _)) _ _) _ _
      (fun v hv => hHb v (List.mem_of_mem_take hv))
  have hi' (a : Nat) (ha1 : 2104 ≤ a) (ha2 : a + 32 ≤ 2400) : readMem MH a 32 = readMem M0 a 32 := by
    apply rm_ext; intro j hj
    rw [← hMH, wm_out _ _ _ _ (by right; simp; omega)]
    unfold memF44
    rw [mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by rw [rm_length]; omega), hN _ (by omega) (by omega)]
  have ho : readMem MH 0 32 = outH.take 32 := by
    apply (rm_eq_iff _ _ _ _ (by simp; omega)).mpr
    intro j hj
    rw [← hMH, wm_in _ _ _ _ (by omega) (by simp; omega), Nat.sub_zero, Nat.zero_add]
  have c1 : wordAt MH 2208 = wordAt MH 0 ↔ readMem M0 2208 32 = outH.take 32 := by
    rw [word_bytes_iff _ _ hMHb hMHb, hi' 2208 (by decide) (by decide), ho]
  have e : (if wordAt MH 2208 = wordAt MH 0 then readMem MH 2272 32 else readMem MH 2304 32) =
      (if readMem M0 2208 32 = outH.take 32 then readMem M0 2272 32 else readMem M0 2304 32) := by
    rw [hi' 2272 (by decide) (by decide), hi' 2304 (by decide) (by decide)]
    by_cases h : readMem M0 2208 32 = outH.take 32
    · rw [if_pos h, if_pos (c1.mpr h)]
    · rw [if_neg h, if_neg (fun h' => h (c1.mp h'))]
  rw [e] at h3
  rw [show retL44 t0 3 = retL44 t0 3 from rfl] at h2
  exact reach_trans h1 (reach_trans h2 h3)

/-! ## The tail at t0 -/

/-- The bytes read by the key contract: the terminal output, in place. -/
theorem slab_in44 (cdT : Nat → UInt8) (m off : Nat) (hm : m < 64) (hoff : off ≤ 96) :
    cdword (cdOfL (QT44.termOut cdT)) (136 * m + off) = wordN 32 (QT44.termMem cdT) (QT44.recA (0 + m) + off) := by
  have h := L5c.slab_cd_word44 cdT 0 64 m off hm hoff (by decide)
  have e : ((QT44.termOut cdT).drop (136 * 0)).take (136 * 64) = QT44.termOut cdT := by
    rw [Nat.mul_zero, List.drop_zero, List.take_of_length_le (by simp [QT44.termOut])]
  rw [e] at h
  exact h

/-- **The tail at t0, in the pc-based model.** -/
theorem tail44 (t0 : Nat) (G : List Nat) (hok : glueOK44 t0 G = true)
    (E : Env) (hg : CodeAt E.code t0 G) (hi : CodeAt E.code (invL44 t0) invCode44G)
    (hjd : ∀ t ∈ jd44 t0, E.jd t = true) (key : Key) (Hm : List Nat → List Nat)
    (u : Nat → Poly) (h : Rows) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds : Nat)
    (hF : L5.ForwardOutN 5 (cdOfL (readMem M0 3264 10240)) u)
    (hT : ∀ I, I.length = 10240 → Dec.selector (cdOfL I) < 256 → E.call (wordAt M0 2144) I = runCode QT44.termImage I)
    (dir : Nat → List UInt8) (hS : ∀ I, E.call (wordAt M0 2336) I = runCode (L19e.slabG key ++ dir 0) I)
    (hmask : ∀ r, r < 4 → ∀ k, k < 256 → (wordAt M0 (3136 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hH : ∀ J, J.length + 168 < 2 ^ 256 → E.call (wordAt M0 2176) (wordBytes L18b.MARK ++ J) =
      some (Hm (wordBytes L18b.MARK ++ J)))
    (hHl : ∀ J, (Hm (wordBytes L18b.MARK ++ J)).length = 136) (hHb : ∀ J, ∀ v ∈ Hm (wordBytes L18b.MARK ++ J), v < 256) :
    Reach E (.run ⟨t0, S, M0, rds⟩)
      (.ret (if readMem M0 2208 32 = (Hm (wordBytes L18b.MARK ++ (readMem M0 2432 64 ++ w1N44 key u h))).take 32
        then readMem M0 2272 32 else readMem M0 2304 32)) := by
  let cdT := cdOfL (readMem M0 3264 10240)
  let Ft : List Nat → List Nat := fun I => QT44.termOut (cdOfL I)
  let Fs : List Nat → List Nat := fun I => S44.slabOut (cdOfL I) 64 2080 (S44.keyK 0) (S44.keyAA key 0)
  let y : Nat → Nat → Nat → Nat := fun r => y44 key u r
  have hT0 : E.call (wordAt M0 2144) (readMem M0 3264 10240) = some (Ft (readMem M0 3264 10240)) :=
    (hT _ (rm_length _ _ _) (term_selN 5 (by decide) _ u hF)).trans (QT44.term_out _)
  have hFtl : ∀ I, (Ft I).length = 8704 := fun I => by simp [Ft, QT44.termOut]
  have hFtb : ∀ I, ∀ v ∈ Ft I, v < 256 := fun I => L5c.termOut44_bytes _
  have hFs : ∀ I, I.length = 8704 → E.call (wordAt M0 2336) I = some (Fs I) := by
    intro I _
    rw [hS I]
    exact runCode_of _ _ _ (L19e.slabG_exec key _ _)
  have hFsl : ∀ I, (Fs I).length = 8288 := by
    intro I; simp only [Fs, S44.slabOut, S44.outSize, List.length_map, List.length_range]
  have hFsb : ∀ I, ∀ v ∈ Fs I, v < 256 := fun I => L5c.slabOut44_bytes _ _ _ _ _
  have hY : ∀ r, r < 4 → ∀ m, m < 64 →
      wordN 32 (fun j => (Fs (Ft (readMem M0 3264 10240))).getD j 0) (2080 * r + 32 * m) =
        pk (y r m 0) (y r m 1) (y r m 2) (y r m 3) := by
    intro r hr m hm
    have st := S44.slab_terminal key u cdT (cdOfL (Ft (readMem M0 3264 10240))) hF 0 64 2080 (by decide)
      (by decide) (by decide) (by decide) (dir 0) (fun m hm off hoff => slab_in44 cdT m off hm hoff)
    have e : wordN 32 (fun j => (Fs (Ft (readMem M0 3264 10240))).getD j 0) (2080 * r + 32 * m) =
        wordN 32 (S44.slabMem (cdOfL (Ft (readMem M0 3264 10240))) 64 2080 (S44.keyK 0) (S44.keyAA key 0))
          (S44.outAt 2080 r m) := by
      apply wordN_shift
      intro j hj
      rw [L5c.slabOut44_getD _ _ _ _ _ _ (by unfold S44.outSize; omega)]
      exact congrArg (S44.slabMem _ _ _ _ _) (by unfold S44.outAt; omega)
    rw [e, st.2 r m hr hm, Nat.zero_add, quartetWord_y44 key u r _ hm]
  have hw1 : (List.range 4).flatMap (fun r => w1Bytes44 (y r) (wordAt M0 (3136 + 32 * r))) = w1N44 key u h :=
    L5d.fm_congr _ _ _ (fun r hr => w1_44 key u h r _ (hmask r (List.mem_range.mp hr)))
  have hlen : (readMem M0 2432 64 ++ w1N44 key u h).length + 168 < 2 ^ 256 := by
    rw [← hw1, List.length_append, rm_length, L5c.flat4_length _ (fun r => L5c.w1Bytes44_length _ _)]
    decide
  exact glue44_run E t0 G hok hg hi hjd M0 hM0 S rds Ft hT0 hFtl hFtb Fs hFs hFsl hFsb y
    (fun r => y44_lt key u r) hY (Hm (wordBytes L18b.MARK ++ (readMem M0 2432 64 ++ w1N44 key u h)))
    (by rw [hw1]; exact hH _ hlen) (hHl _) (hHb _)

/-- **The tail statement at t0, from the code** (Evm3, lifted from `tail44`). -/
theorem tailAt44S (t0 : Nat) (G : List Nat) (hok : glueOK44 t0 G = true)
    (E : Env3) (hg : CodeAt E.toEnv.code t0 G) (hi : CodeAt E.toEnv.code (invL44 t0) invCode44G)
    (hjd : ∀ t ∈ jd44 t0, E.toEnv.jd t = true) (key : Key) (Hm : List Nat → List Nat) :
    TailSpecAt44S E t0 key Hm := by
  intro u h M0 hM0 S rds m hF hT dir hS hmask hH hHl hHb
  exact reach3_of_reach E _ m _ (tail44 t0 G hok E.toEnv hg hi hjd key Hm u h M0 hM0 S rds hF hT dir hS hmask hH
    hHl hHb) (by intro e; split at e <;> cases e)

/-! ## DFQ44G3 and DFQ44G2 -/

set_option maxRecDepth 100000 in
theorem glueOK44_G3 : glueOK44 50156 glue44G3 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem glueOK44_G2 : glueOK44 49603 glue44G2 = true := by decide +kernel

/-- **`TailSpec44G3S` from the code of DFQ44G3**: the glue at 50156, the inverse subroutine at 50444 and the six
    jump destinations of the tail. -/
theorem tailSpec44G3S_of (E : Env3) (hg : CodeAt E.toEnv.code 50156 glue44G3)
    (hi : CodeAt E.toEnv.code 50444 invCode44G) (hjd : ∀ t ∈ jd44 50156, E.toEnv.jd t = true)
    (key : Key) (Hm : List Nat → List Nat) : TailSpec44G3S E key Hm :=
  tailAt44S 50156 glue44G3 glueOK44_G3 E hg hi hjd key Hm

/-- **`TailSpec44G2S` from the code of DFQ44G2** (the same glue linked at 49603, the inverse at 49891). -/
theorem tailSpec44G2S_of (E : Env3) (hg : CodeAt E.toEnv.code 49603 glue44G2)
    (hi : CodeAt E.toEnv.code 49891 invCode44G) (hjd : ∀ t ∈ jd44 49603, E.toEnv.jd t = true)
    (key : Key) (Hm : List Nat → List Nat) : TailSpec44G2S E key Hm :=
  tailAt44S 49603 glue44G2 glueOK44_G2 E hg hi hjd key Hm

end L20a
