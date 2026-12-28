/- SPDX-License-Identifier: MIT
   The whole tail glue of DFQ44X2 with the inlined 44 inverse: the four
   calls, the four rows (setup then inverse kernel), the helper on µ ‖ w1 and
   the comparison with c̃. -/
import L5c.Glue44

set_option autoImplicit false

namespace MLDSA.KS.L5c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q MLDSA.KS.L5b

def w1Of44 (M0 : Nat → Nat) (y : Nat → Nat → Nat → Nat) (i : Nat) : List Nat :=
  w1Bytes44 (y i) (wordAt M0 (3200 + 32 * i))

/-- Row offsets of the glue: return points after rows 0..3 (relative to 13267). -/
def offs44 : Nat → Nat
  | 1 => 132
  | 2 => 185
  | 3 => 238
  | _ => 291

/-- The inverse kernel on the memory of row i, returning to ret. -/
theorem row_inv44 (E : Env) (hi : CodeAt E.code 13636 (invCode44 3328)) (M0 MC : Nat → Nat)
    (y : Nat → Nat → Nat → Nat) (hy : ∀ r n l, y r n l < 8380417)
    (hwords : ∀ i, i < 4 → ∀ n, n < 64 →
      wordAt MC (slot44 (ctr44 n) + st44 (ctr44 n) * i + 32 * (n - first44 (ctr44 n))) =
        pk (y i n 0) (y i n 1) (y i n 2) (y i n 3))
    (i : Nat) (hi4 : i < 4) (M : Nat → Nat) (hs : RowState44 M0 MC (w1Of44 M0 y) i M)
    (ret : Nat) (hret : E.jd ret = true) (T : List Nat) (rds : Nat) :
    ∃ N dead, Reach E (.run ⟨13636, ret :: T, M, rds⟩) (.run ⟨ret, dead ++ T, N, rds⟩) ∧ Fixed M N ∧
      (∀ a, N a < 256) ∧ readMem N 0 192 = w1Of44 M0 y i := by
  obtain ⟨N, dead, hr, hf, hb, hw⟩ := inv_call44 E 3328 13636 (by decide) hi inl44_plain M hs.bytes (y i) (hy i)
    (fun n hn => by rw [row_words44 M0 MC _ i M hs n hn]; exact hwords i hi4 n hn) ret hret T rds
  refine ⟨N, dead, hr, hf, hb, ?_⟩
  rw [hw, hs.mask]; rfl

/-- After the kernel on row k: the state at the return point of row k. -/
def AfterRow44 (E : Env) (M0 MC : Nat → Nat) (y : Nat → Nat → Nat → Nat) (start : Res) (rds : Nat) (k : Nat) : Prop :=
  ∃ T N M, Reach E start (.run ⟨13267 + offs44 (k + 1), T, N, rds⟩) ∧ RowState44 M0 MC (w1Of44 M0 y) k M ∧
    Fixed M N ∧ (∀ a, N a < 256) ∧ readMem N 0 192 = w1Of44 M0 y k

theorem rows_run44 (E : Env) (hg : CodeAt E.code 13267 glueB44) (hi : CodeAt E.code 13636 (invCode44 3328))
    (hjd : ∀ t ∈ ([13399, 13452, 13505, 13558, 13636] : List Nat), E.jd t = true)
    (M0 MC : Nat → Nat) (y : Nat → Nat → Nat → Nat) (hy : ∀ r n l, y r n l < 8380417)
    (hwords : ∀ i, i < 4 → ∀ n, n < 64 →
      wordAt MC (slot44 (ctr44 n) + st44 (ctr44 n) * i + 32 * (n - first44 (ctr44 n))) =
        pk (y i n 0) (y i n 1) (y i n 2) (y i n 3))
    (S : List Nat) (M : Nat → Nat) (rds : Nat) (h0 : RowState44 M0 MC (w1Of44 M0 y) 0 M) :
    ∀ k, k ≤ 3 → AfterRow44 E M0 MC y (.run ⟨13636, 13399 :: S, M, rds⟩) rds k := by
  obtain ⟨-, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, ok1, ok2, ok3⟩ := glue44_ok
  have jret (k : Nat) (hk : k ≤ 3) : E.jd (13267 + offs44 (k + 1)) = true := by
    rcases (show k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 by omega) with rfl | rfl | rfl | rfl <;>
      exact hjd _ (by simp [offs44])
  have rowk (k : Nat) (hk1 : 1 ≤ k) (hk : k ≤ 3) :
      row44OK k (13267 + offs44 (k + 1)) 13636 glueB44 (offs44 k) = true := by
    rcases (show k = 1 ∨ k = 2 ∨ k = 3 by omega) with rfl | rfl | rfl
    · exact ok1
    · exact ok2
    · exact ok3
  intro k
  induction k with
  | zero =>
    intro _
    obtain ⟨N, dead, hr, hf, hb, hw⟩ := row_inv44 E hi M0 MC y hy hwords 0 (by decide) M h0 13399
      (hjd 13399 (by simp)) S rds
    exact ⟨dead ++ S, N, M, hr, h0, hf, hb, hw⟩
  | succ k ih =>
    intro hk
    obtain ⟨T, N, Mk, hr, hs, hf, hb, hw⟩ := ih (by omega)
    have hrow := row44_ok E (k + 1) (13267 + offs44 (k + 1 + 1)) 13636 13267 glueB44 hg (offs44 (k + 1))
      (rowk (k + 1) (by omega) hk) (hjd 13636 (by simp)) T N rds
    have hs' := row_next44 M0 MC (w1Of44 M0 y) k (by omega) Mk N hs hf hb hw
    obtain ⟨N', dead, hr', hf', hb', hw'⟩ := row_inv44 E hi M0 MC y hy hwords (k + 1) (by omega) (rowMem44 (k + 1) N)
      hs' (13267 + offs44 (k + 1 + 1)) (jret (k + 1) hk) T rds
    exact ⟨dead ++ T, N', rowMem44 (k + 1) N, reach_trans hr (reach_trans hrow hr'), hs', hf', hb', hw'⟩

/-- What the final block reads: µ and the four w1 rows, c̃ and the return words. -/
theorem final_mem44 (M0 MC : Nat → Nat) (y : Nat → Nat → Nat → Nat) (M N : Nat → Nat)
    (hs : RowState44 M0 MC (w1Of44 M0 y) 3 M) (hf : Fixed M N) (hw : readMem N 0 192 = w1Of44 M0 y 3) :
    let MF := writeMem N 3136 (readMem N 0 192)
    (∀ x, 2104 ≤ x → x < 2560 → MF x = M0 x) ∧
    readMem MF 2560 768 = (List.range 4).flatMap (w1Of44 M0 y) := by
  intro MF
  constructor
  · intro x hx1 hx2
    show writeMem N 3136 (readMem N 0 192) x = M0 x
    rw [wm_out _ _ _ _ (by left; omega), hf _ (by omega), hs.low x hx1 hx2]
  · have hr (k : Nat) (hk : k < 4) : readMem MF (2560 + 192 * k) 192 = w1Of44 M0 y k := by
      rcases (show k < 3 ∨ k = 3 by omega) with hk | rfl
      · rw [← hs.done k hk]
        apply rm_ext; intro j hj
        show writeMem N 3136 (readMem N 0 192) _ = _
        rw [wm_out _ _ _ _ (by left; omega), hf _ (by omega)]
      · rw [← hw]
        apply rm_ext; intro j hj
        show writeMem N 3136 (readMem N 0 192) _ = _
        rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega), rm_getD _ _ _ _ (by omega)]
        exact congrArg N (by omega)
    have split (a n m : Nat) : readMem MF a (n + m) = readMem MF a n ++ readMem MF (a + n) m := by
      unfold readMem
      rw [List.range_add, List.map_append, List.map_map]
      congr 1
      apply List.map_congr_left; intro j _; simp [Function.comp, Nat.add_assoc]
    rw [show (768 : Nat) = 192 + (192 + (192 + 192)) from rfl, split, split, split]
    simp only [List.range_succ, List.range_zero, List.flatMap_append, List.flatMap_nil, List.nil_append,
      List.flatMap_cons, List.append_nil, List.append_assoc]
    rw [show (2560 : Nat) = 2560 + 192 * 0 by omega, hr 0 (by decide)]
    rw [show 2560 + 192 * 0 + 192 = 2560 + 192 * 1 by omega, hr 1 (by decide)]
    rw [show 2560 + 192 * 1 + 192 = 2560 + 192 * 2 by omega, hr 2 (by decide)]
    rw [show 2560 + 192 * 2 + 192 = 2560 + 192 * 3 by omega, hr 3 (by decide)]

/-! ## The whole tail -/

theorem glue44_run (E : Env) (hg : CodeAt E.code 13267 glueB44) (hi : CodeAt E.code 13636 (invCode44 3328))
    (hjd : ∀ t ∈ ([13399, 13452, 13505, 13558, 13612, 13636] : List Nat), E.jd t = true)
    (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) (rds : Nat)
    (outT : List Nat) (hT : E.call (wordAt M0 2144) (readMem M0 3328 10240) = some outT)
    (hTl : outT.length = 8704) (hTb : ∀ v ∈ outT, v < 256)
    (outS : Nat → List Nat)
    (hS : ∀ c, c < 3 → E.call (wordAt M0 (2336 + 32 * c)) ((outT.drop (136 * first44 c)).take (136 * nq44 c)) =
      some (outS c))
    (hSl : ∀ c, c < 3 → (outS c).length = olen44 c) (hSb : ∀ c, c < 3 → ∀ v ∈ outS c, v < 256)
    (y : Nat → Nat → Nat → Nat) (hy : ∀ r n l, y r n l < 8380417)
    (hY : ∀ c, c < 3 → ∀ r, r < 4 → ∀ m, m < nq44 c → wordN 32 (fun j => (outS c).getD j 0) (st44 c * r + 32 * m) =
      pk (y r (first44 c + m) 0) (y r (first44 c + m) 1) (y r (first44 c + m) 2) (y r (first44 c + m) 3))
    (outH : List Nat)
    (hH : E.call (wordAt M0 2176) (readMem M0 2496 64 ++ (List.range 4).flatMap
      (fun r => w1Bytes44 (y r) (wordAt M0 (3200 + 32 * r)))) = some outH)
    (hHl : outH.length = 136) (hHb : ∀ v ∈ outH, v < 256) :
    Reach E (.run ⟨13267, S, M0, rds⟩)
      (.ret (if readMem M0 2208 32 = outH.take 32 then readMem M0 2272 32 else readMem M0 2304 32)) := by
  obtain ⟨hlen, b0, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, -, ok0, -, -, -⟩ := glue44_ok
  have jd (t : Nat) (ht : t ∈ ([13399, 13452, 13505, 13558, 13612, 13636] : List Nat)) := hjd t ht
  have s0 := reach_step (st_jumpdest E 13267 S M0 rds (byte_of _ _ _ hg 0 _ (by rw [hlen]; decide) b0))
  have s1 := calls_44 E hg M0 S rds outT hT hTl outS hS hSl
  generalize hMC : memCalls44 M0 outT outS = MC at s1
  have hMCb : ∀ a, MC a < 256 := by rw [← hMC]; exact memCalls44_bytes M0 hM0 outT hTb outS hSb
  have hlowC : ∀ x, 2072 ≤ x → x < 3328 → MC x = M0 x := by
    intro x _ hx; rw [← hMC]; exact memCalls44_low M0 outT outS x hx
  have s2 := row0_ok E 3200 13399 13636 13267 glueB44 hg 117 ok0 (jd 13636 (by simp)) S MC (olen44 2)
  have h0 := row_first44 M0 MC (w1Of44 M0 y) hMCb hlowC
  have hwords : ∀ i, i < 4 → ∀ n, n < 64 →
      wordAt MC (slot44 (ctr44 n) + st44 (ctr44 n) * i + 32 * (n - first44 (ctr44 n))) =
        pk (y i n 0) (y i n 1) (y i n 2) (y i n 3) := by
    intro i hi4 n hn
    obtain ⟨h1, h2⟩ := ctr44_range n hn
    have hc := ctr44_lt n
    have hw := hY (ctr44 n) hc i hi4 (n - first44 (ctr44 n)) h2
    rw [show first44 (ctr44 n) + (n - first44 (ctr44 n)) = n by omega] at hw
    rw [← hw, ← hMC, wordAt_eq]
    apply wordN_shift
    intro j hj
    generalize ctr44 n = c at hc h1 h2 hw ⊢
    generalize hm : n - first44 c = m at h2 hw ⊢
    have hlt : st44 c * i + 32 * m + j < olen44 c := by
      have : st44 c * i ≤ st44 c * 3 := Nat.mul_le_mul_left _ (by omega)
      unfold olen44
      omega
    rw [show slot44 c + st44 c * i + 32 * m + j = slot44 c + (st44 c * i + 32 * m + j) by omega,
      memCalls44_slab M0 outT outS hSl _ _ hc hlt]
  obtain ⟨T, N3, M3, hr, hs3, hf3, hb3, hw3⟩ :=
    rows_run44 E hg hi (fun t ht => jd t (by simp at ht ⊢; omega)) M0 MC y hy hwords S _ (olen44 2) h0 3 (Nat.le_refl _)
  obtain ⟨hlowF, hw1⟩ := final_mem44 M0 MC y M3 N3 hs3 hf3 hw3
  have s4 := final_44 E hg (jd 13612 (by simp)) N3 hb3 T (olen44 2) M0 hlowF outH (by
      have e : readMem (writeMem N3 3136 (readMem N3 0 192)) 2496 832 =
          readMem M0 2496 64 ++ (List.range 4).flatMap (fun r => w1Bytes44 (y r) (wordAt M0 (3200 + 32 * r))) := by
        have split (MF : Nat → Nat) : readMem MF 2496 832 = readMem MF 2496 64 ++ readMem MF (2496 + 64) 768 := by
          have e0 : (832 : Nat) = 64 + 768 := rfl
          unfold readMem
          rw [e0, List.range_add, List.map_append, List.map_map]
          refine congrArg (fun L => List.map _ (List.range 64) ++ L) ?_
          apply List.map_congr_left; intro j _; simp only [Function.comp]; exact congrArg MF (by omega)
        have hw1' : readMem (writeMem N3 3136 (readMem N3 0 192)) (2496 + 64) 768 =
            (List.range 4).flatMap (fun r => w1Bytes44 (y r) (wordAt M0 (3200 + 32 * r))) := hw1
        have hmu : readMem (writeMem N3 3136 (readMem N3 0 192)) 2496 64 = readMem M0 2496 64 :=
          rm_ext _ _ _ _ _ (fun j hj => hlowF _ (by omega) (show 2496 + j < 2560 by omega))
        rw [split, hw1', hmu]
      rw [e]; exact hH) hHl hHb
  exact reach_trans s0 (reach_trans s1 (reach_trans s2 (reach_trans hr s4)))

end MLDSA.KS.L5c
