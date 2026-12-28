/- SPDX-License-Identifier: MIT
   The four rows of the tail glue of DFQ44X2 (runtime [13267, 13636)).

   Layout (tail/layout.py, level 44, "X"): ZS = 3328, the three key contracts
   leave their outputs at slot c = 3360, 6352, 9208 (22, 21, 21 quartets,
   rows 736, 704, 704 bytes apart), the hint masks are at 3200 + 32 r, the
   w1 bytes of row r go to 2560 + 192 r, next to µ at [2496, 2560).

   Before the inverse kernel runs on row i ≥ 1 the glue copies the 192 w1
   bytes of row i-1 next to µ, stores mask i at 2072 and copies row i of
   each contract over its row 0 (MCOPY). RowState44 i records the memory at
   that point; row_next44 carries it to row i+1. -/
import L5b.Call44
import MLDSA.KS.Q.GlueOK

set_option autoImplicit false

namespace MLDSA.KS.L5c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q MLDSA.KS.L5b

/-! ## Layout -/

/-- First quartet, number of quartets and row stride of key contract c. -/
def first44 : Nat → Nat
  | 0 => 0
  | 1 => 22
  | _ => 43
def nq44 : Nat → Nat
  | 0 => 22
  | _ => 21
def st44 : Nat → Nat
  | 0 => 736
  | _ => 704

/-- Where contract c reads its records and leaves its output. -/
def inA44 (c : Nat) : Nat := 3328 + 136 * first44 c
def slot44 (c : Nat) : Nat := 3360 + 136 * first44 c
/-- Bytes of a row, bytes returned. -/
def wid44 (c : Nat) : Nat := 32 * nq44 c
def olen44 (c : Nat) : Nat := st44 c * 3 + 32 * nq44 c

/-- The contract holding quartet n. -/
def ctr44 (n : Nat) : Nat := if n < 22 then 0 else if n < 43 then 1 else 2

theorem cases3 (c : Nat) (hc : c < 3) : c = 0 ∨ c = 1 ∨ c = 2 := by omega

theorem slot_rows44 (n : Nat) (hn : n < 64) :
    rows44 3328 n = slot44 (ctr44 n) + 32 * (n - first44 (ctr44 n)) := by
  unfold rows44 ctr44 slot44 first44
  by_cases h1 : n < 22
  · simp only [if_pos h1] <;> omega
  · by_cases h2 : n < 43
    · simp only [if_neg h1, if_pos h2] <;> omega
    · simp only [if_neg h1, if_neg h2] <;> omega

theorem ctr44_lt (n : Nat) : ctr44 n < 3 := by unfold ctr44; split <;> (try split) <;> omega

theorem ctr44_range (n : Nat) (hn : n < 64) :
    first44 (ctr44 n) ≤ n ∧ n - first44 (ctr44 n) < nq44 (ctr44 n) := by
  unfold ctr44 first44 nq44
  by_cases h1 : n < 22
  · simp only [if_pos h1] <;> omega
  · by_cases h2 : n < 43
    · simp only [if_neg h1, if_pos h2] <;> omega
    · simp only [if_neg h1, if_neg h2] <;> omega

/-! ## Row setup -/

/-- Memory after the setup of row r: copy the w1 bytes of row r-1, store mask r,
    copy row r of each contract over its row 0. -/
def rowMem44 (r : Nat) (N : Nat → Nat) : Nat → Nat :=
  let m1 := writeMem N (2560 + 192 * (r - 1)) (readMem N 0 192)
  let m2 := mstore m1 2072 (wordAt m1 (3200 + 32 * r))
  let m3 := writeMem m2 3360 (readMem m2 (3360 + 736 * r) 704)
  let m4 := writeMem m3 6352 (readMem m3 (6352 + 704 * r) 672)
  writeMem m4 9208 (readMem m4 (9208 + 704 * r) 672)

/-- Memory just before the inverse kernel runs on row i. -/
structure RowState44 (M0 MC : Nat → Nat) (w1L : Nat → List Nat) (i : Nat) (M : Nat → Nat) : Prop where
  bytes : ∀ a, M a < 256
  mask : wordAt M 2072 = wordAt M0 (3200 + 32 * i)
  row : ∀ c, c < 3 → ∀ j, j < wid44 c → M (slot44 c + j) = MC (slot44 c + st44 c * i + j)
  rest : ∀ c, c < 3 → ∀ j, wid44 c ≤ j → j < olen44 c → M (slot44 c + j) = MC (slot44 c + j)
  done : ∀ k, k < i → readMem M (2560 + 192 * k) 192 = w1L k
  masks : ∀ k, i < k → k < 4 → ∀ j, j < 32 → M (3200 + 32 * k + j) = M0 (3200 + 32 * k + j)
  low : ∀ x, 2104 ≤ x → x < 2560 → M x = M0 x

theorem rowMem44_bytes (r : Nat) (N : Nat → Nat) (hN : ∀ a, N a < 256) : ∀ x, rowMem44 r N x < 256 := by
  unfold rowMem44
  try simp only []
  generalize hm1 : writeMem N (2560 + 192 * (r - 1)) (readMem N 0 192) = m1
  have b1 : ∀ x, m1 x < 256 := hm1 ▸ wm_bytes N hN _ _ (rm_bytes N hN 0 192)
  generalize hm2 : mstore m1 2072 (wordAt m1 (3200 + 32 * r)) = m2
  have b2 : ∀ x, m2 x < 256 := hm2 ▸ mstore_bytes _ b1 _ _
  generalize hm3 : writeMem m2 3360 (readMem m2 (3360 + 736 * r) 704) = m3
  have b3 : ∀ x, m3 x < 256 := hm3 ▸ wm_bytes _ b2 _ _ (rm_bytes _ b2 _ _)
  generalize hm4 : writeMem m3 6352 (readMem m3 (6352 + 704 * r) 672) = m4
  have b4 : ∀ x, m4 x < 256 := hm4 ▸ wm_bytes _ b3 _ _ (rm_bytes _ b3 _ _)
  exact wm_bytes _ b4 _ _ (rm_bytes _ b4 _ _)

/-- A point outside every write of the setup keeps its value. -/
theorem rowMem44_out (r : Nat) (N : Nat → Nat) (x : Nat)
    (h1 : x < 2560 + 192 * (r - 1) ∨ 2560 + 192 * (r - 1) + 192 ≤ x) (h2 : x < 2072 ∨ 2104 ≤ x)
    (h3 : x < 3360) : rowMem44 r N x = N x := by
  unfold rowMem44
  try simp only []
  rw [wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    wm_out _ _ _ _ (by rw [rm_length]; omega), mstore_out _ _ _ _ (by omega),
    wm_out _ _ _ _ (by rw [rm_length]; omega)]

theorem rowMem44_rest (r : Nat) (N : Nat → Nat) (c j : Nat) (hc : c < 3) (hj1 : wid44 c ≤ j)
    (hj2 : j < olen44 c) (hr : r ≤ 3) :
    rowMem44 r N (slot44 c + j) = N (slot44 c + j) := by
  unfold rowMem44
  try simp only []
  rcases cases3 c hc with rfl | rfl | rfl <;>
  simp only [wid44, olen44, nq44, st44, slot44, first44] at hj1 hj2 ⊢ <;>
  rw [wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    wm_out _ _ _ _ (by rw [rm_length]; omega), mstore_out _ _ _ _ (by omega),
    wm_out _ _ _ _ (by rw [rm_length]; omega)]

theorem rowMem44_row (r : Nat) (N : Nat → Nat) (c j : Nat) (hc : c < 3) (hj : j < wid44 c)
    (hr1 : 1 ≤ r) (hr2 : r ≤ 3) :
    rowMem44 r N (slot44 c + j) = N (slot44 c + st44 c * r + j) := by
  unfold rowMem44
  try simp only []
  rcases cases3 c hc with rfl | rfl | rfl <;> simp only [wid44, nq44, st44, slot44, first44] at hj ⊢
  · rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega)]
    rw [rm_getD _ _ _ _ (by omega)]
    rw [mstore_out _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    exact congrArg N (by omega)
  · rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega)]
    rw [rm_getD _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [mstore_out _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    exact congrArg N (by omega)
  · rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega)]
    rw [rm_getD _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [mstore_out _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    exact congrArg N (by omega)

theorem rowMem44_w1 (r : Nat) (N : Nat → Nat) (j : Nat) (hj : j < 192) (hr : 1 ≤ r) (hr2 : r ≤ 3) :
    rowMem44 r N (2560 + 192 * (r - 1) + j) = N j := by
  unfold rowMem44
  try simp only []
  rw [wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    wm_out _ _ _ _ (by rw [rm_length]; omega), mstore_out _ _ _ _ (by omega),
    wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega),
    Nat.add_sub_cancel_left, rm_getD _ _ _ _ hj, Nat.zero_add]

theorem rowMem44_mask (r : Nat) (N : Nat → Nat) (hN : ∀ a, N a < 256) (hr1 : 1 ≤ r) (hr2 : r ≤ 3) :
    wordAt (rowMem44 r N) 2072 = wordAt N (3200 + 32 * r) := by
  apply word_congr
  intro j hj
  unfold rowMem44
  try simp only []
  rw [wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    wm_out _ _ _ _ (by rw [rm_length]; omega),
    mstore_word _ _ _ _ (wm_bytes _ hN _ _ (rm_bytes _ hN _ _)) j hj,
    wm_out _ _ _ _ (by rw [rm_length]; omega)]

theorem slot44_ge (c : Nat) : 3360 ≤ slot44 c := by unfold slot44; omega

theorem olen_le (c : Nat) (hc : c < 3) : slot44 c + olen44 c ≤ 11992 := by
  rcases cases3 c hc with rfl | rfl | rfl <;> decide

/-- From row i through its inverse kernel to row i+1. -/
theorem row_next44 (M0 MC : Nat → Nat) (w1L : Nat → List Nat) (i : Nat) (hi : i + 1 < 4)
    (M N : Nat → Nat) (hs : RowState44 M0 MC w1L i M) (hf : Fixed M N) (hN : ∀ a, N a < 256)
    (hw : readMem N 0 192 = w1L i) : RowState44 M0 MC w1L (i + 1) (rowMem44 (i + 1) N) := by
  constructor
  · exact rowMem44_bytes (i + 1) N hN
  · rw [rowMem44_mask (i + 1) N hN (by omega) (by omega)]
    apply word_congr
    intro j hj
    rw [hf _ (by omega), hs.masks (i + 1) (by omega) hi j hj]
  · intro c hc j hj
    rw [rowMem44_row (i + 1) N c j hc hj (by omega) (by omega)]
    have h3 := slot44_ge c
    rw [hf _ (by omega)]
    have hw' : st44 c * (i + 1) + j < olen44 c := by
      rcases cases3 c hc with rfl | rfl | rfl <;> simp only [wid44, olen44, nq44, st44] at hj ⊢ <;> omega
    have hw'' : wid44 c ≤ st44 c * (i + 1) + j := by
      rcases cases3 c hc with rfl | rfl | rfl <;> simp only [wid44, olen44, nq44, st44] at hj ⊢ <;> omega
    rw [show slot44 c + st44 c * (i + 1) + j = slot44 c + (st44 c * (i + 1) + j) by omega,
      hs.rest c hc _ hw'' hw']
  · intro c hc j hj1 hj2
    have h3 := slot44_ge c
    rw [rowMem44_rest (i + 1) N c j hc hj1 hj2 (by omega), hf _ (by omega), hs.rest c hc j hj1 hj2]
  · intro k hk
    rcases (show k < i ∨ k = i by omega) with hk | rfl
    · rw [← hs.done k hk]
      apply rm_ext
      intro j hj
      rw [rowMem44_out (i + 1) N _ (by simp; omega) (by omega) (by omega), hf _ (by omega)]
    · rw [← hw]
      apply rm_ext
      intro j hj
      rw [show 2560 + 192 * k + j = 2560 + 192 * (k + 1 - 1) + j by simp,
        rowMem44_w1 (k + 1) N j hj (by omega) (by omega), Nat.zero_add]
  · intro k hk1 hk2 j hj
    rw [rowMem44_out (i + 1) N _ (by simp; omega) (by omega) (by omega), hf _ (by omega),
      hs.masks k (by omega) hk2 j hj]
  · intro x hx1 hx2
    rw [rowMem44_out (i + 1) N _ (by simp; omega) (by omega) (by omega), hf _ (by omega),
      hs.low x hx1 hx2]

/-- Row 0: only the mask is stored. -/
theorem row_first44 (M0 MC : Nat → Nat) (w1L : Nat → List Nat) (hMC : ∀ a, MC a < 256)
    (hlow : ∀ x, 2072 ≤ x → x < 3328 → MC x = M0 x) :
    RowState44 M0 MC w1L 0 (mstore MC 2072 (wordAt MC 3200)) := by
  constructor
  · exact mstore_bytes _ hMC _ _
  · rw [Nat.mul_zero, Nat.add_zero]
    apply word_congr
    intro j hj
    rw [show (2072 : Nat) = 2072 + 0 from rfl, Nat.add_assoc, Nat.zero_add, mstore_word _ _ _ _ hMC j hj,
      hlow _ (by omega) (by omega)]
  · intro c hc j hj
    have h3 := slot44_ge c
    rw [mstore_out _ _ _ _ (by omega), Nat.mul_zero, Nat.add_zero]
  · intro c hc j hj1 hj2
    have h3 := slot44_ge c
    rw [mstore_out _ _ _ _ (by omega)]
  · intro k hk; omega
  · intro k hk1 hk2 j hj
    rw [mstore_out _ _ _ _ (by omega), hlow _ (by omega) (by omega)]
  · intro x hx1 hx2
    rw [mstore_out _ _ _ _ (by omega), hlow _ (by omega) (by omega)]

/-- Words of a row before its inverse kernel. -/
theorem row_words44 (M0 MC : Nat → Nat) (w1L : Nat → List Nat) (i : Nat) (M : Nat → Nat)
    (hs : RowState44 M0 MC w1L i M) (n : Nat) (hn : n < 64) :
    wordAt M (rows44 3328 n) =
      wordAt MC (slot44 (ctr44 n) + st44 (ctr44 n) * i + 32 * (n - first44 (ctr44 n))) := by
  obtain ⟨h1, h2⟩ := ctr44_range n hn
  apply word_congr
  intro j hj
  rw [slot_rows44 n hn, Nat.add_assoc, hs.row (ctr44 n) (ctr44_lt n) _ (by unfold wid44; omega)]
  congr 1; omega

end MLDSA.KS.L5c
