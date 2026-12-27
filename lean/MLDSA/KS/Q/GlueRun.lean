/- SPDX-License-Identifier: MIT
   The six rows of the glue, row setup then inverse kernel, as one
   reachability statement: from the jump into the kernel for row 0 to the
   return point after row 5, with the w1 bytes of rows 0 to 4 copied next
   to µ and those of row 5 at [0, 128). -/
import MLDSA.KS.Q.GlueOK

namespace MLDSA.KS.Q
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv

/-- Hypotheses shared by the rows of one contract. -/
structure RowsCtx (E : Env) (L : Lay) (g0 : Nat) (G : List Nat) (iv : Nat) (offs : Nat → Nat)
    (M0 MC : Nat → Nat) (y : Nat → Nat → Nat → Nat) : Prop where
  lay : L.ok
  zs : 2040 ≤ L.zs
  glue : CodeAt E.code g0 G
  inv : CodeAt E.code iv (invCode L.zs)
  plain : ∀ op ∈ inlZ L.zs, Plain op ∧ evm1B op = true
  jiv : E.jd iv = true
  jret : ∀ r, 1 ≤ r → r ≤ 6 → E.jd (g0 + offs r) = true
  rows : ∀ r, 1 ≤ r → r ≤ 5 → rowOK L r (g0 + offs (r + 1)) iv G (offs r) = true
  bytesC : ∀ a, MC a < 256
  lowC : ∀ x, 2072 ≤ x → x < L.zs → MC x = M0 x
  lt : ∀ r n l, y r n l < 8380417
  words : ∀ i, i < 6 → ∀ n, n < 64 →
    wordAt MC (L.slot (n / 16) + 544 * i + 32 * (n % 16)) = pk (y i n 0) (y i n 1) (y i n 2) (y i n 3)

def w1Of (L : Lay) (M0 : Nat → Nat) (y : Nat → Nat → Nat → Nat) (i : Nat) : List Nat :=
  w1Bytes (y i) (wordAt M0 (L.msk + 32 * i))

/-- The inverse kernel on the memory of row i, returning to ret. -/
theorem row_inv {E : Env} {L : Lay} {g0 : Nat} {G : List Nat} {iv : Nat} {offs : Nat → Nat}
    {M0 MC : Nat → Nat} {y : Nat → Nat → Nat → Nat} (C : RowsCtx E L g0 G iv offs M0 MC y)
    (i : Nat) (hi : i < 6) (M : Nat → Nat) (hs : RowState L M0 MC (w1Of L M0 y) i M)
    (ret : Nat) (hret : E.jd ret = true) (T : List Nat) (rds : Nat) :
    ∃ N dead, Reach E (.run ⟨iv, ret :: T, M, rds⟩) (.run ⟨ret, dead ++ T, N, rds⟩) ∧ Fixed M N ∧
      (∀ a, N a < 256) ∧ readMem N 0 128 = w1Of L M0 y i := by
  obtain ⟨N, dead, hr, hf, hb, hw⟩ := inv_call E L.zs iv C.zs C.inv C.plain M hs.bytes (y i) (C.lt i)
    (fun n hn => by rw [row_words L M0 MC _ i M hs n hn]; exact C.words i hi n hn) ret hret T rds
  refine ⟨N, dead, hr, hf, hb, ?_⟩
  rw [hw, hs.mask]; rfl

/-- After the kernel on row k: the state at the return point of row k. -/
def AfterRow (E : Env) (L : Lay) (g0 : Nat) (offs : Nat → Nat) (M0 MC : Nat → Nat) (y : Nat → Nat → Nat → Nat)
    (start : Res) (rds : Nat) (k : Nat) : Prop :=
  ∃ T N M, Reach E start (.run ⟨g0 + offs (k + 1), T, N, rds⟩) ∧ RowState L M0 MC (w1Of L M0 y) k M ∧
    Fixed M N ∧ (∀ a, N a < 256) ∧ readMem N 0 128 = w1Of L M0 y k

theorem rows_run {E : Env} {L : Lay} {g0 : Nat} {G : List Nat} {iv : Nat} {offs : Nat → Nat}
    {M0 MC : Nat → Nat} {y : Nat → Nat → Nat → Nat} (C : RowsCtx E L g0 G iv offs M0 MC y)
    (S : List Nat) (M : Nat → Nat) (rds : Nat) (h0 : RowState L M0 MC (w1Of L M0 y) 0 M) :
    ∀ k, k ≤ 5 → AfterRow E L g0 offs M0 MC y (.run ⟨iv, (g0 + offs 1) :: S, M, rds⟩) rds k := by
  intro k
  induction k with
  | zero =>
    intro _
    obtain ⟨N, dead, hr, hf, hb, hw⟩ := row_inv C 0 (by decide) M h0 (g0 + offs 1) (C.jret 1 (by decide) (by decide)) S rds
    exact ⟨dead ++ S, N, M, hr, h0, hf, hb, hw⟩
  | succ k ih =>
    intro hk
    obtain ⟨T, N, Mk, hr, hs, hf, hb, hw⟩ := ih (by omega)
    have hrow := row_ok E L (k + 1) (g0 + offs (k + 1 + 1)) iv g0 G C.glue (offs (k + 1))
      (C.rows (k + 1) (by omega) (by omega)) C.jiv T N rds
    have hs' := row_next L C.lay M0 MC (w1Of L M0 y) k (by omega) Mk N hs hf hb hw
    obtain ⟨N', dead, hr', hf', hb', hw'⟩ := row_inv C (k + 1) (by omega) (rowMem L (k + 1) N) hs'
      (g0 + offs (k + 1 + 1)) (C.jret (k + 1 + 1) (by omega) (by omega)) T rds
    exact ⟨dead ++ T, N', rowMem L (k + 1) N, reach_trans hr (reach_trans hrow hr'), hs', hf', hb', hw'⟩

/-- What the final block reads: µ and the six w1 rows, c̃ and the return words. -/
theorem final_mem {L : Lay} (hL : L.ok) {M0 MC : Nat → Nat} {y : Nat → Nat → Nat → Nat} (M N : Nat → Nat)
    (hs : RowState L M0 MC (w1Of L M0 y) 5 M) (hf : Fixed M N) (hw : readMem N 0 128 = w1Of L M0 y 5) :
    let MF := writeMem N (L.w1 + 640) (readMem N 0 128)
    (∀ x, 2104 ≤ x → x < L.w1 → MF x = M0 x) ∧
    readMem MF L.w1 768 = (List.range 6).flatMap (w1Of L M0 y) := by
  obtain ⟨h1, h2, h3⟩ := hL
  intro MF
  constructor
  · intro x hx1 hx2
    show writeMem N (L.w1 + 640) (readMem N 0 128) x = M0 x
    rw [wm_out _ _ _ _ (by left; omega), hf _ (by omega), hs.low x hx1 hx2]
  · have hr (k : Nat) (hk : k < 6) : readMem MF (L.w1 + 128 * k) 128 = w1Of L M0 y k := by
      rcases (show k < 5 ∨ k = 5 by omega) with hk | rfl
      · rw [← hs.done k hk]
        apply rm_ext; intro j hj
        show writeMem N (L.w1 + 640) (readMem N 0 128) _ = _
        rw [wm_out _ _ _ _ (by left; omega), hf _ (by omega)]
      · rw [← hw]
        apply rm_ext; intro j hj
        show writeMem N (L.w1 + 640) (readMem N 0 128) _ = _
        rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega), rm_getD _ _ _ _ (by omega)]
        exact congrArg N (by omega)
    have split (a n m : Nat) : readMem MF a (n + m) = readMem MF a n ++ readMem MF (a + n) m := by
      unfold readMem
      rw [List.range_add, List.map_append, List.map_map]
      congr 1
      apply List.map_congr_left; intro j _; simp [Function.comp, Nat.add_assoc]
    rw [show (768 : Nat) = 128 + (128 + (128 + (128 + (128 + 128)))) from rfl, split, split, split, split, split]
    simp only [List.range_succ, List.range_zero, List.flatMap_append, List.flatMap_nil, List.nil_append,
      List.flatMap_cons, List.append_nil, List.append_assoc]
    rw [show L.w1 = L.w1 + 128 * 0 by omega, hr 0 (by decide)]
    rw [show L.w1 + 128 * 0 + 128 = L.w1 + 128 * 1 by omega, hr 1 (by decide)]
    rw [show L.w1 + 128 * 1 + 128 = L.w1 + 128 * 2 by omega, hr 2 (by decide)]
    rw [show L.w1 + 128 * 2 + 128 = L.w1 + 128 * 3 by omega, hr 3 (by decide)]
    rw [show L.w1 + 128 * 3 + 128 = L.w1 + 128 * 4 by omega, hr 4 (by decide)]
    rw [show L.w1 + 128 * 4 + 128 = L.w1 + 128 * 5 by omega, hr 5 (by decide)]

end MLDSA.KS.Q
