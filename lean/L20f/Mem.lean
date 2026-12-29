/- SPDX-License-Identifier: MIT
   L20f: a word of memory inside a region that EXTCODECOPY wrote is a word of the copied code
   (`rd_xc`), used by the generated pieces of L20f/Paths.lean. -/
import MLDSA.KS.Wire.Base
import MLDSA.KS.Wire.Mem
set_option autoImplicit false
set_option linter.deprecated false

namespace L20f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire

theorem xc_byte (m : Nat → Nat) (g : Nat → Nat → Nat) (a off d n j : Nat) (h1 : d ≤ j) (h2 : j < d + n) :
    writeMem m d ((List.range n).map fun i => g a (off + i)) j = g a (off + (j - d)) := by
  unfold writeMem
  rw [if_pos (by simp only [List.length_map, List.length_range]; omega)]
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by omega)]
  rfl

theorem rd_xc (m : Nat → Nat) (g : Nat → Nat → Nat) (a off d n x o : Nat)
    (h : d ≤ x ∧ x + 32 ≤ d + n ∧ off + (x - d) = o) :
    wordAt (writeMem m d ((List.range n).map fun i => g a (off + i))) x = wordAt (g a) o := by
  obtain ⟨h1, h2, h3⟩ := h
  subst h3
  rw [wordAt_eq, wordAt_eq]
  apply Evm.wordN_shift
  intro i hi
  rw [xc_byte m g a off d n (x + i) (by omega) (by omega)]
  congr 1
  omega

/-! Byte ranges of memory (`readMem`) across MSTORE and writes of byte lists. -/

theorem rm_mstore_out (M : Nat → Nat) (p v a n : Nat) (h : p + 32 ≤ a ∨ a + n ≤ p) :
    readMem (mstore M p v) a n = readMem M a n := by
  unfold readMem
  apply List.map_congr_left
  intro i hi
  rw [List.mem_range] at hi
  unfold mstore
  rw [if_neg (by omega)]

theorem rm_wm_out (M : Nat → Nat) (d : Nat) (L : List Nat) (a n : Nat) (h : d + L.length ≤ a ∨ a + n ≤ d) :
    readMem (writeMem M d L) a n = readMem M a n := by
  unfold readMem
  apply List.map_congr_left
  intro i hi
  rw [List.mem_range] at hi
  exact writeMem_out M d L (a + i) (by omega)

theorem rm_wm_exact (M : Nat → Nat) (d : Nat) (L : List Nat) (n : Nat) (hn : L.length = n) :
    readMem (writeMem M d L) d n = L := by
  subst hn
  unfold readMem
  apply List.ext_getElem
  · simp
  · intro i h1 h2
    simp only [List.getElem_map, List.getElem_range]
    rw [writeMem_in M d L i h2, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]
    rfl

theorem rm_split (M : Nat → Nat) (a n k n2 b : Nat) (hn : n = k + n2) (hb : b = a + k) :
    readMem M a n = readMem M a k ++ readMem M b n2 := by
  subst hn hb
  unfold readMem
  rw [List.range_add, List.map_append, List.map_map]
  congr 1
  apply List.map_congr_left
  intro i _
  simp only [Function.comp, Nat.add_assoc]

theorem rm_mstore_at (M : Nat → Nat) (p v k : Nat) (hk : k ≤ 32) :
    readMem (mstore M p v) p k = (wbytes v).take k := by
  unfold readMem wbytes
  apply List.ext_getElem
  · simp; omega
  · intro i h1 h2
    simp only [List.length_map, List.length_range] at h1
    simp only [List.getElem_map, List.getElem_range, List.getElem_take]
    unfold mstore
    rw [if_pos (by omega), show p + 31 - (p + i) = 31 - i by omega]

theorem rm_length (M : Nat → Nat) (a n : Nat) : (readMem M a n).length = n := by simp [readMem]

end L20f
