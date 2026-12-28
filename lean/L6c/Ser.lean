/- SPDX-License-Identifier: MIT
   L6c: the bytes of a polynomial of A in memory. The 33 words that the loop over A stores for an
   explicit polynomial (`polyWords`) or a derived one (`dWords`) are the bytes of `serializePoly` of the
   polynomial that the model of Wire.lean reads (`ser_explicit`, `ser_derived`); words in memory read
   back as their bytes (`readMem_wordsAt`). -/
import L6c.Rev

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host
open MLDSA.KS.Dec (bt)

theorem flatMap_lenU {β : Type} (f : Nat → List β) (w : Nat) (h : ∀ i, (f i).length = w) :
    ∀ n, ((List.range n).flatMap f).length = w * n := by
  intro n
  induction n with
  | zero => rfl
  | succ n ih => rw [List.range_succ, List.flatMap_append, List.length_append, ih]; simp [h]; rw [Nat.mul_succ]

theorem flatMap_wbytes_length (L : List Nat) : (L.flatMap wbytes).length = 32 * L.length := by
  induction L with
  | nil => rfl
  | cons v L ih => rw [List.flatMap_cons, List.length_append, ih, wbytes_length, List.length_cons]; omega

theorem ser_explicit (cd : Nat → UInt8) (a : Nat) :
    (serializePoly (Wire.fields23 32 (cdBytes cd a 736)).toArray).map UInt8.toNat = (polyWords cd a).flatMap wbytes := by
  unfold serializePoly polyWords
  rw [List.map_append, List.map_flatMap, wordBE_bytes, List.flatMap_cons, List.flatMap_map]
  congr 1
  apply MLDSA.FIPS204.flatMap_congr
  intro i hi
  have hi' : i < 32 := List.mem_range.mp hi
  rw [wordBE_bytes, grp_eq]
  congr 2
  unfold Wire.group
  apply List.map_congr_left
  intro j hj
  have hj' : j < 8 := List.mem_range.mp hj
  rw [Array.getD_eq_getD_getElem?, List.getElem?_toArray, ← List.getD_eq_getElem?_getD]
  unfold Wire.fields23 Wire.fields
  rw [flat8_getD _ (fun m => by simp [Wire.group]) 32 i j hi' hj', cdBytes_chunk cd a i hi']
  simp [Wire.group, hj']

theorem cdBytes_chunkN (cd : Nat → UInt8) (a n i : Nat) (hi : i < n) :
    ((cdBytes cd a (23 * n)).drop (23 * i)).take 23 = cdBytes cd (a + 23 * i) 23 := by
  apply List.ext_getElem
  · simp [Wire.cdBytes]; omega
  · intro m h1 h2
    simp only [Wire.cdBytes, List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
    rw [Nat.add_assoc]

theorem fields23_length (n : Nat) (bs : Bytes) : (Wire.fields23 n bs).length = 8 * n := by
  unfold Wire.fields23 Wire.fields
  have := flatMap_lenU (fun m => Wire.group 23 8 ((bs.drop (23 * m)).take 23)) 8 (fun m => by simp [Wire.group]) n
  exact this

theorem fields23_getD (cd : Nat → UInt8) (p n i j : Nat) (hi : i < n) (hj : j < 8) :
    (Wire.fields23 n (cdBytes cd p (23 * n))).getD (8 * i + j) 0 =
      (Wire.group 23 8 (cdBytes cd (p + 23 * i) 23)).getD j 0 := by
  unfold Wire.fields23 Wire.fields
  rw [flat8_getD _ (fun m => by simp [Wire.group]) n i j hi hj, cdBytes_chunkN cd p n i hi]

/-- The polynomial of a derived entry of A in the model: the accepted coefficients of the whole words,
    then 23-bit fields. -/
def dPoly (Acc : List Nat) (cd : Nat → UInt8) (p : Nat) : List Nat :=
  Acc.take (8 * (Acc.length / 8)) ++ Wire.fields23 (32 - Acc.length / 8) (cdBytes cd p (23 * (32 - Acc.length / 8)))

theorem dPoly_length (Acc : List Nat) (cd : Nat → UInt8) (p : Nat) (h : Acc.length ≤ 256) :
    (dPoly Acc cd p).length = 256 := by
  unfold dPoly
  rw [List.length_append, List.length_take, fields23_length]
  omega

theorem ser_words (P : List Nat) (L : List Nat) (hL : L.length = 32)
    (h : ∀ i, i < 32 → packE 32 ((List.range 8).map fun j => P.getD (8 * i + j) 0) = L.getD i 0) :
    (serializePoly P.toArray).map UInt8.toNat = (32 :: L).flatMap wbytes := by
  unfold serializePoly
  rw [List.map_append, List.map_flatMap, wordBE_bytes, List.flatMap_cons]
  congr 1
  have e : L = (List.range 32).map fun i => L.getD i 0 := by
    apply List.ext_getElem
    · simp [hL]
    · intro n h1 h2
      simp only [List.getElem_map, List.getElem_range]
      rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h1]
      rfl
  rw [e, List.flatMap_map]
  apply MLDSA.FIPS204.flatMap_congr
  intro i hi
  have hi' : i < 32 := List.mem_range.mp hi
  rw [wordBE_bytes, ← h i hi']
  congr 2
  apply List.map_congr_left
  intro j _
  rw [Array.getD_eq_getD_getElem?, List.getElem?_toArray, ← List.getD_eq_getElem?_getD]

theorem ser_derived (Acc : List Nat) (cd : Nat → UInt8) (p : Nat) (hA : Acc.length ≤ 256) :
    (serializePoly (dPoly Acc cd p).toArray).map UInt8.toNat = (dWords Acc cd p).flatMap wbytes := by
  unfold dWords
  generalize hw : Acc.length / 8 = w
  have hw32 : w ≤ 32 := by omega
  have hw8 : 8 * w ≤ Acc.length := by omega
  have hP : dPoly Acc cd p = Acc.take (8 * w) ++ Wire.fields23 (32 - w) (cdBytes cd p (23 * (32 - w))) := by
    unfold dPoly; rw [hw]
  rw [hP]
  apply ser_words
  · simp [grpsL_length]; omega
  · intro i hi
    have ht : (Acc.take (8 * w)).length = 8 * w := by rw [List.length_take]; omega
    by_cases hiw : i < w
    · rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by simp; omega), List.getElem?_map,
        List.getElem?_range hiw]
      simp only [Option.map_some, Option.getD_some]
      rw [MLDSA.pack_eq]
      congr 1
      apply List.ext_getElem
      · simp [chunk]; omega
      · intro n h1 h2
        simp only [List.getElem_map, List.getElem_range, chunk, List.getElem_take, List.getElem_drop]
        have hn : n < 8 := by simpa using h1
        rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by rw [ht]; omega), List.getElem?_take,
          if_pos (by omega), List.getElem?_eq_getElem (by omega)]
        rfl
    · rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp; omega), ← List.getD_eq_getElem?_getD]
      simp only [List.length_map, List.length_range]
      rw [grpsL_getD cd p (32 - w) (i - w) (by omega), grp_eq]
      congr 1
      apply List.ext_getElem
      · simp [Wire.group]
      · intro n h1 h2
        have hn : n < 8 := by simpa using h1
        simp only [List.getElem_map, List.getElem_range]
        rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by rw [ht]; omega), ht,
          ← List.getD_eq_getElem?_getD, show 8 * i + n - 8 * w = 8 * (i - w) + n by omega,
          fields23_getD cd p (32 - w) (i - w) n (by omega) hn, List.getD_eq_getElem?_getD,
          List.getElem?_eq_getElem h2]
        rfl

/-! ### reading words back as bytes -/

theorem wbytes_getD (w j : Nat) (hj : j < 32) : (wbytes w).getD j 0 = bt j w := by
  unfold wbytes bt
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hj, if_pos hj]
  rfl

theorem flat32_getD (L : List Nat) : ∀ i, i < 32 * L.length →
    (L.flatMap wbytes).getD i 0 = (wbytes (L.getD (i / 32) 0)).getD (i % 32) 0 := by
  induction L with
  | nil => intro i h; simp at h
  | cons v L ih =>
    intro i h
    rw [List.flatMap_cons, List.getD_eq_getElem?_getD]
    by_cases hi : i < 32
    · rw [List.getElem?_append_left (by rw [wbytes_length]; exact hi), ← List.getD_eq_getElem?_getD,
        Nat.div_eq_of_lt hi, Nat.mod_eq_of_lt hi, List.getD_cons_zero]
    · rw [List.getElem?_append_right (by rw [wbytes_length]; omega), ← List.getD_eq_getElem?_getD, wbytes_length,
        ih (i - 32) (by simp at h; omega), show i / 32 = (i - 32) / 32 + 1 by omega, List.getD_cons_succ,
        show i % 32 = (i - 32) % 32 by omega]

theorem readMem_wordsAt (M : Nat → Nat) (hM : ∀ x, M x < 256) (d : Nat) (L : List Nat) (h : WordsAt M d L) :
    readMem M d (32 * L.length) = L.flatMap wbytes := by
  apply rm_of_getD _ _ _ _ (by rw [flatMap_wbytes_length])
  intro i hi
  rw [flat32_getD L i hi, wbytes_getD _ _ (Nat.mod_lt _ (by decide)), ← h (i / 32) (by omega),
    Rec.bt_wordAt M _ _ hM (Nat.mod_lt _ (by decide))]
  congr 1
  omega

end L6c
