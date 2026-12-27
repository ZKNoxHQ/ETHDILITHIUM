/- SPDX-License-Identifier: MIT
   The six rows of the tail glue. Before the inverse kernel runs on row i,
   the glue copies the w1 bytes of row i-1 next to µ, stores mask i at 2072
   and copies row i of each slab over row 0 (MCOPY). RowState i records
   what memory holds at that point; row_next carries it to row i+1. -/
import MLDSA.KS.Q.GlueBase

namespace MLDSA.KS.Q
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv

/-- Memory layout of a slab verifier: row base zs, w1 copies at w1, masks at msk. -/
structure Lay where
  zs : Nat
  w1 : Nat
  msk : Nat

def Lay.slot (L : Lay) (c : Nat) : Nat := L.zs + 32 + 3312 * c

/-- Constraints shared by DFQ65X2 and DFQ65G2. -/
def Lay.ok (L : Lay) : Prop :=
  2168 ≤ L.w1 ∧ L.w1 + 576 = L.msk ∧ L.msk + 192 = L.zs

def LX : Lay := ⟨3360, 2592, 3168⟩
def LG : Lay := ⟨3296, 2528, 3104⟩

theorem LX_ok : LX.ok := ⟨by decide, rfl, rfl⟩
theorem LG_ok : LG.ok := ⟨by decide, rfl, rfl⟩

/-- Memory after the setup of row r: copy w1 of row r-1, store mask r,
    copy row r of each slab over row 0. -/
def rowMem (L : Lay) (r : Nat) (N : Nat → Nat) : Nat → Nat :=
  let m1 := writeMem N (L.w1 + 128 * (r - 1)) (readMem N 0 128)
  let m2 := mstore m1 2072 (wordAt m1 (L.msk + 32 * r))
  let m3 := writeMem m2 (L.slot 0) (readMem m2 (L.slot 0 + 544 * r) 512)
  let m4 := writeMem m3 (L.slot 1) (readMem m3 (L.slot 1 + 544 * r) 512)
  let m5 := writeMem m4 (L.slot 2) (readMem m4 (L.slot 2 + 544 * r) 512)
  writeMem m5 (L.slot 3) (readMem m5 (L.slot 3 + 544 * r) 512)

/-- Memory just before the inverse kernel runs on row i. -/
structure RowState (L : Lay) (M0 MC : Nat → Nat) (w1L : Nat → List Nat) (i : Nat) (M : Nat → Nat) : Prop where
  bytes : ∀ a, M a < 256
  mask : wordAt M 2072 = wordAt M0 (L.msk + 32 * i)
  row : ∀ c, c < 4 → ∀ j, j < 512 → M (L.slot c + j) = MC (L.slot c + 544 * i + j)
  rest : ∀ c, c < 4 → ∀ j, 512 ≤ j → j < 3232 → M (L.slot c + j) = MC (L.slot c + j)
  done : ∀ k, k < i → readMem M (L.w1 + 128 * k) 128 = w1L k
  masks : ∀ k, i < k → k < 6 → ∀ j, j < 32 → M (L.msk + 32 * k + j) = M0 (L.msk + 32 * k + j)
  low : ∀ x, 2104 ≤ x → x < L.w1 → M x = M0 x

theorem rm_bytes (M : Nat → Nat) (hM : ∀ a, M a < 256) (a n : Nat) : ∀ v ∈ readMem M a n, v < 256 := by
  intro v hv
  simp only [readMem, List.mem_map] at hv
  obtain ⟨j, _, rfl⟩ := hv; exact hM _

theorem wm_bytes (M : Nat → Nat) (hM : ∀ a, M a < 256) (a : Nat) (o : List Nat) (ho : ∀ v ∈ o, v < 256) :
    ∀ x, writeMem M a o x < 256 := by
  intro x
  unfold writeMem
  split
  · rename_i h
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
    exact ho _ (List.getElem_mem _)
  · exact hM x

theorem mstore_bytes (M : Nat → Nat) (hM : ∀ a, M a < 256) (a v : Nat) : ∀ x, mstore M a v x < 256 :=
  fun x => mstore_lt M a v x (hM x)

theorem rowMem_bytes (L : Lay) (r : Nat) (N : Nat → Nat) (hN : ∀ a, N a < 256) : ∀ x, rowMem L r N x < 256 := by
  unfold rowMem
  try simp only []
  generalize hm1 : writeMem N (L.w1 + 128 * (r - 1)) (readMem N 0 128) = m1
  have b1 : ∀ x, m1 x < 256 := hm1 ▸ wm_bytes N hN _ _ (rm_bytes N hN 0 128)
  generalize hm2 : mstore m1 2072 (wordAt m1 (L.msk + 32 * r)) = m2
  have b2 : ∀ x, m2 x < 256 := hm2 ▸ mstore_bytes _ b1 _ _
  generalize hm3 : writeMem m2 (L.slot 0) (readMem m2 (L.slot 0 + 544 * r) 512) = m3
  have b3 : ∀ x, m3 x < 256 := hm3 ▸ wm_bytes _ b2 _ _ (rm_bytes _ b2 _ _)
  generalize hm4 : writeMem m3 (L.slot 1) (readMem m3 (L.slot 1 + 544 * r) 512) = m4
  have b4 : ∀ x, m4 x < 256 := hm4 ▸ wm_bytes _ b3 _ _ (rm_bytes _ b3 _ _)
  generalize hm5 : writeMem m4 (L.slot 2) (readMem m4 (L.slot 2 + 544 * r) 512) = m5
  have b5 : ∀ x, m5 x < 256 := hm5 ▸ wm_bytes _ b4 _ _ (rm_bytes _ b4 _ _)
  exact wm_bytes _ b5 _ _ (rm_bytes _ b5 _ _)

/-- A point outside every write of the setup keeps its value. -/
theorem rowMem_out (L : Lay) (r : Nat) (N : Nat → Nat) (x : Nat)
    (h1 : x < L.w1 + 128 * (r - 1) ∨ L.w1 + 128 * (r - 1) + 128 ≤ x) (h2 : x < 2072 ∨ 2104 ≤ x)
    (h3 : x < L.slot 0) : rowMem L r N x = N x := by
  unfold rowMem Lay.slot at *
  try simp only []
  rw [wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by rw [rm_length]; omega)]

theorem rowMem_rest (L : Lay) (r : Nat) (N : Nat → Nat) (c j : Nat) (hc : c < 4) (hj1 : 512 ≤ j) (hj2 : j < 3264)
    (hw : L.w1 + 128 * (r - 1) + 128 ≤ L.slot 0) (hz : 2104 ≤ L.slot 0) :
    rowMem L r N (L.slot c + j) = N (L.slot c + j) := by
  unfold rowMem Lay.slot at *
  try simp only []
  rcases (show c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 by omega) with rfl | rfl | rfl | rfl <;>
  rw [wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    mstore_out _ _ _ _ (by omega), wm_out _ _ _ _ (by rw [rm_length]; omega)]

theorem rowMem_row (L : Lay) (r : Nat) (N : Nat → Nat) (c j : Nat) (hc : c < 4) (hj : j < 512)
    (hr1 : 1 ≤ r) (hr2 : r ≤ 5) (hw : L.w1 + 128 * (r - 1) + 128 ≤ L.slot 0) (hz : 2104 ≤ L.slot 0) :
    rowMem L r N (L.slot c + j) = N (L.slot c + 544 * r + j) := by
  unfold rowMem Lay.slot at *
  try simp only []
  rcases (show c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 by omega) with rfl | rfl | rfl | rfl
  · rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega)]
    rw [rm_getD _ _ _ _ (by omega)]
    rw [mstore_out _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    exact congrArg N (by omega)
  · rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega)]
    rw [rm_getD _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [mstore_out _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    exact congrArg N (by omega)
  · rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega)]
    rw [rm_getD _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [mstore_out _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    exact congrArg N (by omega)
  · rw [wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega)]
    rw [rm_getD _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    rw [mstore_out _ _ _ _ (by omega)]
    rw [wm_out _ _ _ _ (by rw [rm_length]; omega)]
    exact congrArg N (by omega)

theorem rowMem_w1 (L : Lay) (r : Nat) (N : Nat → Nat) (j : Nat) (hj : j < 128) (hr : 1 ≤ r)
    (hw : L.w1 + 128 * (r - 1) + 128 ≤ L.slot 0) (hz : 2104 ≤ L.w1) :
    rowMem L r N (L.w1 + 128 * (r - 1) + j) = N j := by
  rw [show L.w1 + 128 * (r - 1) + j = L.w1 + 128 * (r - 1) + j from rfl]
  unfold rowMem Lay.slot at *
  try simp only []
  rw [wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    mstore_out _ _ _ _ (by omega), wm_in _ _ _ _ (by omega) (by rw [rm_length]; omega),
    Nat.add_sub_cancel_left, rm_getD _ _ _ _ hj, Nat.zero_add]

theorem rowMem_mask (L : Lay) (r : Nat) (N : Nat → Nat) (hN : ∀ a, N a < 256)
    (hm : L.w1 + 128 * (r - 1) + 128 ≤ L.msk + 32 * r) (hz : L.msk + 32 * r + 32 ≤ L.slot 0) (hw : 2104 ≤ L.w1) :
    wordAt (rowMem L r N) 2072 = wordAt N (L.msk + 32 * r) := by
  apply word_congr
  intro j hj
  unfold rowMem Lay.slot at *
  try simp only []
  rw [wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    wm_out _ _ _ _ (by rw [rm_length]; omega), wm_out _ _ _ _ (by rw [rm_length]; omega),
    mstore_word _ _ _ _ (wm_bytes _ hN _ _ (rm_bytes _ hN _ _)) j hj,
    wm_out _ _ _ _ (by rw [rm_length]; omega)]

/-- From row r-1 through its inverse kernel to row r. -/
theorem row_next (L : Lay) (hL : L.ok) (M0 MC : Nat → Nat) (w1L : Nat → List Nat) (i : Nat) (hi : i + 1 < 6)
    (M N : Nat → Nat) (hs : RowState L M0 MC w1L i M) (hf : Fixed M N) (hN : ∀ a, N a < 256)
    (hw : readMem N 0 128 = w1L i) : RowState L M0 MC w1L (i + 1) (rowMem L (i + 1) N) := by
  obtain ⟨h1, h2, h3⟩ := hL
  have hs0 : L.slot 0 = L.zs + 32 := by simp [Lay.slot]
  have hsl (c : Nat) : L.slot c = L.zs + 32 + 3312 * c := rfl
  constructor
  · exact rowMem_bytes L (i + 1) N hN
  · rw [rowMem_mask L (i + 1) N hN (by simp; omega) (by rw [hs0]; omega) (by omega)]
    apply word_congr
    intro j hj
    rw [hf _ (by omega), hs.masks (i + 1) (by omega) hi j hj]
  · intro c hc j hj
    rw [rowMem_row L (i + 1) N c j hc hj (by omega) (by omega) (by simp; rw [hs0]; omega) (by rw [hs0]; omega)]
    rw [hf _ (by rw [hsl]; omega)]
    rw [show L.slot c + 544 * (i + 1) + j = L.slot c + (544 * (i + 1) + j) by omega,
      hs.rest c hc _ (by omega) (by omega)]
  · intro c hc j hj1 hj2
    rw [rowMem_rest L (i + 1) N c j hc hj1 (by omega) (by simp; rw [hs0]; omega) (by rw [hs0]; omega),
      hf _ (by rw [hsl]; omega), hs.rest c hc j hj1 hj2]
  · intro k hk
    rcases (show k < i ∨ k = i by omega) with hk | rfl
    · rw [← hs.done k hk]
      apply rm_ext
      intro j hj
      rw [rowMem_out L (i + 1) N _ (by simp; omega) (by omega) (by rw [hs0]; omega), hf _ (by omega)]
    · rw [← hw]
      apply rm_ext
      intro j hj
      rw [show L.w1 + 128 * k + j = L.w1 + 128 * (k + 1 - 1) + j by simp,
        rowMem_w1 L (k + 1) N j hj (by omega) (by simp; rw [hs0]; omega) (by omega), Nat.zero_add]
  · intro k hk1 hk2 j hj
    rw [rowMem_out L (i + 1) N _ (by simp; omega) (by omega) (by rw [hs0]; omega), hf _ (by omega),
      hs.masks k (by omega) hk2 j hj]
  · intro x hx1 hx2
    rw [rowMem_out L (i + 1) N _ (by simp; omega) (by omega) (by rw [hs0]; omega), hf _ (by omega),
      hs.low x hx1 hx2]

/-- Row 0: only the mask is stored. -/
theorem row_first (L : Lay) (hL : L.ok) (M0 MC : Nat → Nat) (w1L : Nat → List Nat) (hMC : ∀ a, MC a < 256)
    (hlow : ∀ x, 2072 ≤ x → x < L.zs → MC x = M0 x) :
    RowState L M0 MC w1L 0 (mstore MC 2072 (wordAt MC L.msk)) := by
  obtain ⟨h1, h2, h3⟩ := hL
  have hsl (c : Nat) : L.slot c = L.zs + 32 + 3312 * c := rfl
  constructor
  · exact mstore_bytes _ hMC _ _
  · rw [Nat.mul_zero, Nat.add_zero]
    apply word_congr
    intro j hj
    rw [show (2072 : Nat) = 2072 + 0 from rfl, Nat.add_assoc, Nat.zero_add, mstore_word _ _ _ _ hMC j hj,
      hlow _ (by omega) (by omega)]
  · intro c hc j hj
    rw [mstore_out _ _ _ _ (by rw [hsl]; omega), Nat.mul_zero, Nat.add_zero]
  · intro c hc j hj1 hj2
    rw [mstore_out _ _ _ _ (by rw [hsl]; omega)]
  · intro k hk; omega
  · intro k hk1 hk2 j hj
    rw [mstore_out _ _ _ _ (by omega), hlow _ (by omega) (by omega)]
  · intro x hx1 hx2
    rw [mstore_out _ _ _ _ (by omega), hlow _ (by omega) (by omega)]

/-- Words of a row before its inverse kernel. -/
theorem row_words (L : Lay) (M0 MC : Nat → Nat) (w1L : Nat → List Nat) (i : Nat) (M : Nat → Nat)
    (hs : RowState L M0 MC w1L i M) (n : Nat) (hn : n < 64) :
    wordAt M (rowsZ L.zs n) = wordAt MC (L.slot (n / 16) + 544 * i + 32 * (n % 16)) := by
  apply word_congr
  intro j hj
  rw [show rowsZ L.zs n + j = L.slot (n / 16) + (32 * (n % 16) + j) by unfold rowsZ Lay.slot; omega,
    hs.row (n / 16) (by omega) _ (by omega)]
  congr 1; omega

end MLDSA.KS.Q
