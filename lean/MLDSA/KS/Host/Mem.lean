/- SPDX-License-Identifier: MIT
   Memory of the host of DFQ65X2: reads through the writes of a path.

   The host writes at constant addresses: words (MSTORE), calldata (CALLDATACOPY), the code of the
   root key contract (EXTCODECOPY), the output of a call. A path of Host/Paths.lean ends with a
   memory given as these writes, one inside the other. The lemmas of this file read one byte of
   such a memory: each write either misses the address (`mstore_out`, `wm_out_take`, `wm_out_map`)
   or supplies the byte (`mstore_at`, `wm_in_take`, `wm_in_map`), and the side conditions are
   comparisons of constants that `omega` decides (`memr`). -/
import MLDSA.KS.Evm4
import MLDSA.KS.Rec.Challenge

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt)

theorem getD_range_map (n : Nat) (f : Nat → Nat) (i : Nat) (h : i < n) : ((List.range n).map f).getD i 0 = f i := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range h]
  rfl

theorem wordBytes_length (v : Nat) : (wordBytes v).length = 32 := by simp [wordBytes]

theorem wordBytes_getD (v j : Nat) (hj : j < 32) : (wordBytes v).getD j 0 = bt j v := by
  unfold wordBytes bt
  rw [getD_range_map 32 _ j hj, if_pos hj]

theorem wordBytes_lt (v : Nat) : ∀ x ∈ wordBytes v, x < 256 := by
  intro x hx
  obtain ⟨i, _, rfl⟩ := List.mem_map.mp hx
  exact Nat.mod_lt _ (by decide)

/-- MSTORE writes the 32 bytes of the word. -/
theorem mstore_wm (m : Nat → Nat) (a v : Nat) : mstore m a v = writeMem m a (wordBytes v) := by
  funext x
  unfold mstore writeMem
  rw [wordBytes_length]
  by_cases h : a ≤ x ∧ x < a + 32
  · rw [if_pos h, if_pos h, wordBytes_getD v (x - a) (by omega)]
    unfold bt
    rw [if_pos (by omega), show a + 31 - x = 31 - (x - a) by omega]
  · rw [if_neg h, if_neg h]

theorem rm_mstore (M : Nat → Nat) (a v : Nat) : readMem (mstore M a v) a 32 = wordBytes v := by
  apply (rm_eq_iff _ _ _ _ (wordBytes_length v)).mpr
  intro j hj
  rw [Rec.mstore_in M a v j hj, wordBytes_getD v j hj]

/-- The word read where its 32 bytes were written. -/
theorem wordAt_wb (M : Nat → Nat) (a v : Nat) (hv : v < 2^256) : wordAt (writeMem M a (wordBytes v)) a = v := by
  rw [← mstore_wm]
  exact Rec.wordAt_mstore M a v hv

/-! One byte through one write. -/

theorem mstore_at (m : Nat → Nat) (a v x : Nat) (h1 : a ≤ x) (h2 : x < a + 32) : mstore m a v x = bt (x - a) v := by
  have := Rec.mstore_in m a v (x - a) (by omega)
  rwa [show a + (x - a) = x by omega] at this

theorem wm_out_take (M : Nat → Nat) (a n : Nat) (o : List Nat) (x : Nat) (h : x < a ∨ a + n ≤ x) :
    writeMem M a (o.take n) x = M x :=
  wm_out M a _ x (by have := List.length_take_le n o; omega)

theorem wm_out_map (M : Nat → Nat) (a n : Nat) (f : Nat → Nat) (x : Nat) (h : x < a ∨ a + n ≤ x) :
    writeMem M a ((List.range n).map f) x = M x :=
  wm_out M a _ x (by rw [List.length_map, List.length_range]; exact h)

theorem wm_out_rm (M N : Nat → Nat) (a s n : Nat) (x : Nat) (h : x < a ∨ a + n ≤ x) :
    writeMem M a (readMem N s n) x = M x :=
  wm_out M a _ x (by rw [rm_length]; exact h)

theorem wm_in_map (M : Nat → Nat) (a n : Nat) (f : Nat → Nat) (x : Nat) (h1 : a ≤ x) (h2 : x < a + n) :
    writeMem M a ((List.range n).map f) x = f (x - a) := by
  rw [wm_in M a _ x h1 (by rw [List.length_map, List.length_range]; exact h2), getD_range_map n f (x - a) (by omega)]

theorem wm_in_take (M : Nat → Nat) (a n : Nat) (o : List Nat) (x : Nat) (h1 : a ≤ x) (h2 : x < a + n)
    (hl : n ≤ o.length) : writeMem M a (o.take n) x = o.getD (x - a) 0 := by
  rw [wm_in M a _ x h1 (by rw [List.length_take, Nat.min_eq_left hl]; exact h2)]
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_take_of_lt (by omega)]

theorem wm_in_rm (M N : Nat → Nat) (a s n : Nat) (x : Nat) (h1 : a ≤ x) (h2 : x < a + n) :
    writeMem M a (readMem N s n) x = N (s + (x - a)) := by
  rw [wm_in M a _ x h1 (by rw [rm_length]; exact h2), rm_getD N s n (x - a) (by omega)]

/-- Read one byte of a memory given as nested writes at constant addresses. -/
macro "memr" : tactic =>
  `(tactic| simp (disch := omega) only [Rec.mstore_out, mstore_at, wm_out_take, wm_out_map, wm_out_rm, wm_in_map,
      wm_in_take, wm_in_rm, Nat.add_sub_cancel_left, Nat.sub_zero])

theorem bt_zero (k : Nat) : bt k 0 = 0 := by
  unfold bt
  split
  · rw [Nat.zero_div, Nat.zero_mod]
  · rfl

/-! Bytes. -/

theorem cdc_lt (cd : Nat → UInt8) (n off : Nat) :
    ∀ v ∈ (List.range n).map (fun i => (cd (off + i)).toNat), v < 256 := by
  intro v hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
  exact UInt8.toNat_lt _

theorem take_lt (o : List Nat) (n : Nat) (h : ∀ v ∈ o, v < 256) : ∀ v ∈ o.take n, v < 256 :=
  fun v hv => h v (List.mem_of_mem_take hv)

theorem map_lt (n : Nat) (f : Nat → Nat) (h : ∀ i, f i < 256) : ∀ v ∈ (List.range n).map f, v < 256 := by
  intro v hv
  obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
  exact h i

/-- A block of memory equal to a list. -/
theorem rm_of_getD (M : Nat → Nat) (a n : Nat) (B : List Nat) (hl : B.length = n)
    (h : ∀ i, i < n → M (a + i) = B.getD i 0) : readMem M a n = B :=
  (rm_eq_iff M a n B hl).mpr h

/-- The first four bytes of the first calldata word. -/
theorem sel_bytes (f : Nat → Nat) (hf : ∀ x, f x < 256) : wshr 224 (wordAt f 0) = wordN 4 f 0 := by
  have e : wordAt f 0 = wordN 4 f 0 * 256^28 + wordN 28 f (0 + 4) := by
    rw [wordAt_eq]
    exact wordN_add 4 28 f 0
  have hlt := wordN_lt 28 f (0 + 4) (fun i _ => hf _)
  unfold wshr
  rw [if_pos (by decide), e, show (256 : Nat)^28 = 2^224 by decide] at *
  rw [Nat.add_comm, Nat.add_mul_div_right _ _ (by decide : 0 < 2^224), Nat.div_eq_of_lt hlt, Nat.zero_add]

end MLDSA.KS.Host
