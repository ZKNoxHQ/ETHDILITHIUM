/- SPDX-License-Identifier: MIT
   Regions of memory: a read through writes that miss it or cover it, and the polynomials of
   the loops as one write of their `serializePoly` bytes (`polysMem_eq`). -/
import MLDSA.KS.Wire.Loops

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem readMem_add (m : Nat → Nat) (a n1 n2 : Nat) :
    readMem m a (n1 + n2) = readMem m a n1 ++ readMem m (a + n1) n2 := by
  unfold readMem
  rw [List.range_add, List.map_append, List.map_map]
  congr 1
  apply List.map_congr_left
  intro i _
  simp only [Function.comp_def, Nat.add_assoc]

theorem readMem_disj (m : Nat → Nat) (d : Nat) (L : List Nat) (a n : Nat)
    (h : a + n ≤ d ∨ d + L.length ≤ a) : readMem (writeMem m d L) a n = readMem m a n := by
  unfold readMem
  apply List.map_congr_left
  intro i hi
  have hi' := List.mem_range.mp hi
  unfold writeMem
  rw [if_neg (by omega)]

theorem readMem_exact (m : Nat → Nat) (d : Nat) (L : List Nat) : readMem (writeMem m d L) d L.length = L := by
  apply List.ext_getElem
  · simp [readMem]
  · intro i h1 h2
    simp only [readMem, writeMem, List.getElem_map, List.getElem_range]
    rw [if_pos (by omega), Nat.add_sub_cancel_left, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]
    rfl

theorem readMem_exact2 (m : Nat → Nat) (d : Nat) (L : List Nat) (n : Nat) (h : L.length = n) :
    readMem (writeMem m d L) d n = L := by
  subst h; exact readMem_exact m d L

theorem writeMem_append (m : Nat → Nat) (d : Nat) (L1 L2 : List Nat) :
    writeMem (writeMem m d L1) (d + L1.length) L2 = writeMem m d (L1 ++ L2) := by
  funext x
  unfold writeMem
  rw [List.length_append]
  by_cases h2 : d + L1.length ≤ x ∧ x < d + L1.length + L2.length
  · rw [if_pos h2, if_pos (by omega), List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD,
      List.getElem?_append_right (by omega), show x - d - L1.length = x - (d + L1.length) by omega]
  · rw [if_neg h2]
    by_cases h1 : d ≤ x ∧ x < d + L1.length
    · rw [if_pos h1, if_pos (by omega), List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD,
        List.getElem?_append_left (by omega)]
    · rw [if_neg h1, if_neg (by omega)]

theorem mstore_wm (m : Nat → Nat) (a v : Nat) : mstore m a v = writeMem m a (wbytes v) := by
  have := wordsMem_eq [v] m a
  simp only [wordsMem, List.flatMap_cons, List.flatMap_nil, List.append_nil] at this
  exact this

/-- The bytes of the polynomial whose groups start at p in the calldata. -/
def spBytes (cd : Nat → UInt8) (p : Nat) : List Nat :=
  (serializePoly (Wire.fields23 32 (cdBytes cd p 736)).toArray).map UInt8.toNat

/-- m polynomials. -/
def polysBytes (cd : Nat → UInt8) (p m : Nat) : List Nat :=
  (List.range m).flatMap fun i => spBytes cd (p + 736 * i)

theorem wordBE_length (n : Nat) : (wordBE n).length = 32 := by simp [wordBE, emitLE]

theorem serializePoly_length (a : Array Nat) : (serializePoly a).length = 1056 := by
  unfold serializePoly
  rw [List.length_append, wordBE_length, List.length_flatMap]
  simp only [wordBE_length]
  decide

theorem spBytes_length (cd : Nat → UInt8) (p : Nat) : (spBytes cd p).length = 1056 := by
  rw [spBytes, List.length_map, serializePoly_length]

theorem polysBytes_length (cd : Nat → UInt8) (p : Nat) : ∀ m, (polysBytes cd p m).length = 1056 * m := by
  intro m
  induction m with
  | zero => rfl
  | succ m ih =>
    rw [polysBytes, List.range_succ, List.flatMap_append, List.length_append, ← polysBytes, ih]
    simp [spBytes_length]; omega

theorem polysBytes_succ (cd : Nat → UInt8) (p m : Nat) :
    polysBytes cd p (m + 1) = spBytes cd p ++ polysBytes cd (p + 736) m := by
  unfold polysBytes
  rw [List.range_succ_eq_map, List.flatMap_cons, List.flatMap_map, Nat.mul_zero, Nat.add_zero]
  apply congrArg (spBytes cd p ++ ·)
  apply MLDSA.FIPS204.flatMap_congr
  intro i _
  rw [Nat.add_assoc, show 736 * i.succ = 736 + 736 * i by rw [Nat.mul_succ, Nat.add_comm]]

theorem polysMem_eq (cd : Nat → UInt8) : ∀ (m : Nat) (mem : Nat → Nat) (d p : Nat),
    polysMem cd mem d p m = writeMem mem d (polysBytes cd p m) := by
  intro m
  induction m with
  | zero => intro mem d p; funext x; simp [polysMem, polysBytes, writeMem]; intro h1 h2; omega
  | succ m ih =>
    intro mem d p
    rw [polysMem, ih, polyWords, poly_words, ← spBytes, show d + 1056 = d + (spBytes cd p).length by
      rw [spBytes_length], writeMem_append, polysBytes_succ]

end MLDSA.KS.Wire
