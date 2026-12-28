/- SPDX-License-Identifier: MIT
   The tail of DFQ44X2 against Noble.

   The world: the address read at 2144 answers an input of 10,240 bytes as
   the ML-DSA-44 slab terminal does (QT44.termImage, L5), the addresses read
   at 2336 + 32 c (c < 3) hold the key contracts compiled from the key for
   the quartets first44 c .. first44 c + nq44 c - 1 with row stride st44 c
   (S44.slabCode, L5; followed by any directory), the address read at 2176
   answers H on the input of the last hash (832 bytes). The forward kernel
   leaves at ZS = 3328 the five blocks of the terminal input
   (ForwardOutN 5, for the four responses and the challenge), the host
   leaves the hint masks of the four rows at 3200 + 32 r, µ at 2496, c̃ at
   2208 and the two return words at 2272 and 2304.

   dfq44x2_tail: the contract then returns the word at 2272 if the first 32
   bytes of H(µ ‖ w1) equal c̃, the word at 2304 otherwise, where w1 is the
   concatenation of Noble's w1 encodings of the four rows (nobleRow .l44,
   the w1 of ML-DSA-44 verification with UseHint). -/
import L5c.Run44
import L5.Phase44
import L5.Witness

set_option autoImplicit false

namespace MLDSA.KS.L5c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q MLDSA.KS.L5b
open MLDSA.KS.L5 (ForwardOutN)

theorem termOut44_get (cd : Nat → UInt8) (i : Nat) (hi : i < 8704) : (QT44.termOut cd).getD i 0 = QT44.termMem cd i := by
  simp [QT44.termOut, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]

theorem termOut44_bytes (cd : Nat → UInt8) : ∀ v ∈ QT44.termOut cd, v < 256 := by
  intro v hv; simp only [QT44.termOut, List.mem_map] at hv; obtain ⟨i, _, rfl⟩ := hv; exact L5W.termMem44_lt cd _

theorem slabOut44_bytes (cd : Nat → UInt8) (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat) :
    ∀ v ∈ S44.slabOut cd nq st KK AA, v < 256 := by
  intro v hv; simp only [S44.slabOut, List.mem_map] at hv; obtain ⟨i, _, rfl⟩ := hv
  exact mstoreAll_lt _ _ (fun _ => by decide) _

theorem slabOut44_getD (cd : Nat → UInt8) (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat)
    (j : Nat) (hj : j < S44.outSize nq st) : (S44.slabOut cd nq st KK AA).getD j 0 = S44.slabMem cd nq st KK AA (32 + j) := by
  simp [S44.slabOut, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hj]

/-- The input words of key contract c are the terminal records of its quartets. -/
theorem slab_cd_word44 (cdT : Nat → UInt8) (first nq m off : Nat) (hm : m < nq) (hoff : off ≤ 96)
    (hb : 136 * first + 136 * nq ≤ 8704) :
    cdword (cdOfL (((QT44.termOut cdT).drop (136 * first)).take (136 * nq))) (136 * m + off) =
      wordN 32 (QT44.termMem cdT) (QT44.recA (first + m) + off) := by
  rw [cdword_eq]
  apply wordN_shift
  intro i hi
  have h1 : 136 * m + off + i < 136 * nq := by
    have : 136 * m + 136 ≤ 136 * nq := by omega
    omega
  simp only [cdOfL, u8]
  rw [drop_take_getD _ _ _ _ h1, termOut44_get cdT _ (by omega), Nat.mod_eq_of_lt (L5W.termMem44_lt _ _)]
  congr 1; unfold QT44.recA; omega

theorem flat4_length (f : Nat → List Nat) (h : ∀ r, (f r).length = 192) :
    ((List.range 4).flatMap f).length = 768 := by
  simp [List.range_succ, List.flatMap_append, List.flatMap_cons, List.flatMap_nil, List.length_append, h]

theorem w1Bytes44_length (y : Nat → Nat → Nat) (mask : Nat) : (w1Bytes44 y mask).length = 192 := by
  simp [w1Bytes44, emitLE]

theorem shape44 (c : Nat) (hc : c < 3) :
    nq44 c ≤ 64 ∧ first44 c + nq44 c ≤ 64 ∧ 32 * nq44 c + 24 ≤ st44 c ∧ st44 c * 3 + 32 * nq44 c + 56 < 65536 ∧
      136 * first44 c + 136 * nq44 c ≤ 8704 := by
  rcases cases3 c hc with rfl | rfl | rfl <;> decide

theorem dfq44x2_tail (key : Key) (u : Nat → Poly) (h : Rows) (H : List Nat → List Nat)
    (E : Env) (hg : CodeAt E.code 13267 glueB44) (hi : CodeAt E.code 13636 (invCode44 3328))
    (hjd : ∀ t ∈ ([13399, 13452, 13505, 13558, 13612, 13636] : List Nat), E.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds : Nat)
    (hF : ForwardOutN 5 (cdOfL (readMem M0 3328 10240)) u)
    (hT : ∀ I, I.length = 10240 → E.call (wordAt M0 2144) I = runCode QT44.termImage I)
    (dir : Nat → List UInt8)
    (hS : ∀ c, c < 3 → ∀ I, E.call (wordAt M0 (2336 + 32 * c)) I =
      runCode (S44.slabCode key (first44 c) (nq44 c) (st44 c) ++ dir c) I)
    (hmask : ∀ r, r < 4 → ∀ k, k < 256 → (wordAt M0 (3200 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hH : ∀ I, I.length = 832 → E.call (wordAt M0 2176) I = some (H I)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) :
    let w1 := (List.range 4).flatMap fun r => (nobleRow .l44 key (zOf44 u) (cOf44 u) h r).map UInt8.toNat
    let out := H (readMem M0 2496 64 ++ w1)
    Reach E (.run ⟨13267, S, M0, rds⟩)
      (.ret (if readMem M0 2208 32 = out.take 32 then readMem M0 2272 32 else readMem M0 2304 32)) := by
  intro w1 out
  let cdT := cdOfL (readMem M0 3328 10240)
  let outT := QT44.termOut cdT
  let cdS : Nat → Nat → UInt8 := fun c => cdOfL ((outT.drop (136 * first44 c)).take (136 * nq44 c))
  let outS : Nat → List Nat := fun c =>
    S44.slabOut (cdS c) (nq44 c) (st44 c) (S44.keyK (first44 c)) (S44.keyAA key (first44 c))
  let y : Nat → Nat → Nat → Nat := fun r => y44 key u r
  have hTo : E.call (wordAt M0 2144) (readMem M0 3328 10240) = some outT :=
    (hT _ (rm_length _ _ _)).trans (QT44.term_out _)
  have hSo (c : Nat) (hc : c < 3) :
      E.call (wordAt M0 (2336 + 32 * c)) ((outT.drop (136 * first44 c)).take (136 * nq44 c)) = some (outS c) := by
    obtain ⟨h1, -, -, h4, -⟩ := shape44 c hc
    exact (hS c hc _).trans (runCode_of _ _ _ (S44.slabCode_exec key (first44 c) (nq44 c) (st44 c) h1 h4 _ _))
  have hw1 : (List.range 4).flatMap (fun r => w1Bytes44 (y r) (wordAt M0 (3200 + 32 * r))) = w1 :=
    flatMap_congr' _ _ _ (fun r hr => w1_44 key u h r _ (hmask r (List.mem_range.mp hr)))
  have hY : ∀ c, c < 3 → ∀ r, r < 4 → ∀ m, m < nq44 c →
      wordN 32 (fun j => (outS c).getD j 0) (st44 c * r + 32 * m) =
        pk (y r (first44 c + m) 0) (y r (first44 c + m) 1) (y r (first44 c + m) 2) (y r (first44 c + m) 3) := by
    intro c hc r hr m hm
    obtain ⟨h1, h2, h3, h4, h5⟩ := shape44 c hc
    have st := S44.slab_terminal key u cdT (cdS c) hF (first44 c) (nq44 c) (st44 c) h1 h2 h3 h4 (dir c)
      (fun m hm off hoff => slab_cd_word44 cdT (first44 c) (nq44 c) m off hm hoff h5)
    have e : wordN 32 (fun j => (outS c).getD j 0) (st44 c * r + 32 * m) =
        wordN 32 (S44.slabMem (cdS c) (nq44 c) (st44 c) (S44.keyK (first44 c)) (S44.keyAA key (first44 c)))
          (S44.outAt (st44 c) r m) := by
      apply wordN_shift
      intro j hj
      have : st44 c * r ≤ st44 c * 3 := Nat.mul_le_mul_left _ (by omega)
      rw [slabOut44_getD _ _ _ _ _ _ (by unfold S44.outSize; omega)]
      exact congrArg (S44.slabMem _ _ _ _ _) (by unfold S44.outAt; omega)
    rw [e, st.2 r m hr hm, quartetWord_y44 key u r _ (by omega)]
  have run := glue44_run E hg hi hjd M0 hM0 S rds outT hTo (by simp [outT, QT44.termOut]) (termOut44_bytes cdT)
    outS hSo (fun c hc => by simp [outS, S44.slabOut, S44.outSize, olen44]) (fun c _ => slabOut44_bytes _ _ _ _ _) y
    (fun r => y44_lt key u r) hY (H (readMem M0 2496 64 ++ w1))
    (by
      rw [hw1]
      refine hH _ ?_
      rw [← hw1, List.length_append, rm_length, flat4_length _ (fun r => w1Bytes44_length _ _)])
    (hHl _) (hHb _)
  exact run

end MLDSA.KS.L5c

namespace MLDSA.KS.L5c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q MLDSA.KS.L5b

/-- The same with the five forward blocks in memory instead of `ForwardOutN`: the four responses z
    at 3328 + 2048 j and the challenge c at 11520, each a block of BlockOK (the forward kernel output). -/
theorem dfq44x2_tail_blocks (key : Key) (z : Nat → Poly) (c : Poly) (h : Rows) (H : List Nat → List Nat)
    (E : Env) (hg : CodeAt E.code 13267 glueB44) (hi : CodeAt E.code 13636 (invCode44 3328))
    (hjd : ∀ t ∈ ([13399, 13452, 13505, 13558, 13612, 13636] : List Nat), E.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds : Nat)
    (hz : ∀ j, j < 4 → Fwd.BlockOK (z j) (readMem M0 (3328 + 2048 * j) 2048))
    (hc : Fwd.BlockOK c (readMem M0 11520 2048))
    (hT : ∀ I, I.length = 10240 → E.call (wordAt M0 2144) I = runCode QT44.termImage I)
    (dir : Nat → List UInt8)
    (hS : ∀ c, c < 3 → ∀ I, E.call (wordAt M0 (2336 + 32 * c)) I =
      runCode (S44.slabCode key (first44 c) (nq44 c) (st44 c) ++ dir c) I)
    (hmask : ∀ r, r < 4 → ∀ k, k < 256 → (wordAt M0 (3200 + 32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k)
    (hH : ∀ I, I.length = 832 → E.call (wordAt M0 2176) I = some (H I)) (hHl : ∀ I, (H I).length = 136)
    (hHb : ∀ I, ∀ v ∈ H I, v < 256) :
    let u : Nat → Poly := fun j => if j < 4 then z j else c
    let w1 := (List.range 4).flatMap fun r => (nobleRow .l44 key (zOf44 u) (cOf44 u) h r).map UInt8.toNat
    let out := H (readMem M0 2496 64 ++ w1)
    Reach E (.run ⟨13267, S, M0, rds⟩)
      (.ret (if readMem M0 2208 32 = out.take 32 then readMem M0 2272 32 else readMem M0 2304 32)) := by
  intro u w1 out
  have hF : L5.ForwardOutN 5 (cdOfL (readMem M0 3328 (2048 * 5))) u := by
    apply L5.forwardOutN_of_blocks 5 M0 hM0 3328 u
    intro j hj
    by_cases h4 : j < 4
    · show Fwd.BlockOK (if j < 4 then z j else c) _
      rw [if_pos h4]; exact hz j h4
    · have e : j = 4 := by omega
      subst e
      exact hc
  exact dfq44x2_tail key u h H E hg hi hjd M0 hM0 S rds hF hT dir hS hmask hH hHl hHb

end MLDSA.KS.L5c
