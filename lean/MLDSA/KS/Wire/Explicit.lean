/- SPDX-License-Identifier: MIT
   The explicit polynomials of a wire key on the bytecode: the words that the blocks of
   Wire/Paths.lean write are the words of `Key.serializePoly` of the 23-bit fields of the
   calldata (`Wire.fields23`). -/
import MLDSA.KS.Wire.Paths
import MLDSA.KS.Wire.Mem
import MLDSA.WireKey

namespace MLDSA.KS.Wire
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem wadd_of_lt (a c : Nat) (h : a + c < 2^256) : wadd a c = a + c := Nat.mod_eq_of_lt h

theorem wadd_of_lt2 (a c : Nat) (h : c + a < 2^256) : wadd c a = a + c := by
  rw [Nat.add_comm]; exact Nat.mod_eq_of_lt h

theorem wshr72 (v : Nat) : wshr 72 v = v / 2^72 := if_pos (by decide)

/-- n bytes of calldata from a. -/
def cdBytes (cd : Nat → UInt8) (a n : Nat) : Bytes := (List.range n).map fun i => cd (a + i)

/-- The word of a group of 23 calldata bytes from a: the three SWAR rounds on CALLDATALOAD >> 72. -/
def grp (cd : Nat → UInt8) (a : Nat) : Nat := swar23 (cdword cd a / 2^72)

theorem grp_eq (cd : Nat → UInt8) (a : Nat) :
    grp cd a = packE 32 (Wire.group 23 8 (cdBytes cd a 23)) := by
  unfold grp Wire.group cdBytes
  rw [swar23_eq _ (cdword_div72_lt cd a), cdword_div72]

theorem wordsMem_append (L1 L2 : List Nat) : ∀ (mem : Nat → Nat) (d : Nat),
    wordsMem mem d (L1 ++ L2) = wordsMem (wordsMem mem d L1) (d + 32 * L1.length) L2 := by
  induction L1 with
  | nil => intro mem d; rfl
  | cons w L ih =>
    intro mem d
    rw [List.cons_append, wordsMem, wordsMem, ih, List.length_cons,
      show d + 32 + 32 * L.length = d + 32 * (L.length + 1) by omega]

theorem wordsMem_append2 (L1 L2 : List Nat) (mem : Nat → Nat) (d d' : Nat) (h : d' = d + 32 * L1.length) :
    wordsMem (wordsMem mem d L1) d' L2 = wordsMem mem d (L1 ++ L2) := by
  rw [wordsMem_append, h]

/-- `wAExplicit`: the length word and the 32 words of a polynomial. -/
theorem wAExplicit_mem_eq (E : Env3) (mem : Nat → Nat) (y2 y9 : Nat)
    (h2 : y2 + 1056 < 2^256) (h9 : y9 + 736 < 2^256) :
    wAExplicit_mem E mem y2 y9 =
      wordsMem mem y2 (32 :: (List.range 32).map fun j => grp E.toEnv.cd (y9 + 23 * j)) := by
  have a2 : ∀ c, c ≤ 1024 → wadd y2 c = y2 + c := fun c hc => wadd_of_lt _ _ (by omega)
  have a9 : ∀ c, c ≤ 713 → wadd y9 c = y9 + c := fun c hc => wadd_of_lt _ _ (by omega)
  unfold wAExplicit_mem
  simp (disch := omega) only [swo_eq, wshr72, a2, a9]
  rfl

/-- `wU8`: eight words. -/
theorem wU8_mem_eq (E : Env3) (mem : Nat → Nat) (y1 y2 : Nat)
    (h1 : y1 + 256 < 2^256) (h2 : y2 + 184 < 2^256) :
    wU8_mem E mem y1 y2 =
      wordsMem mem y1 ((List.range 8).map fun j => grp E.toEnv.cd (y2 + 23 * j)) := by
  have a1 : ∀ c, c ≤ 224 → wadd y1 c = y1 + c := fun c hc => wadd_of_lt _ _ (by omega)
  have a2 : ∀ c, c ≤ 161 → wadd y2 c = y2 + c := fun c hc => wadd_of_lt _ _ (by omega)
  unfold wU8_mem
  simp (disch := omega) only [swo_eq, wshr72, a1, a2]
  rfl

theorem flat8_getD (f : Nat → List Nat) (hf : ∀ m, (f m).length = 8) :
    ∀ (n i j : Nat), i < n → j < 8 → ((List.range n).flatMap f).getD (8 * i + j) 0 = (f i).getD j 0 := by
  have hl : ∀ n, ((List.range n).flatMap f).length = 8 * n := by
    intro n
    induction n with
    | zero => rfl
    | succ n ih => rw [List.range_succ, List.flatMap_append, List.length_append, ih]; simp [hf]; omega
  intro n
  induction n with
  | zero => intro i j hi; omega
  | succ n ih =>
    intro i j hi hj
    rw [List.range_succ, List.flatMap_append, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD]
    by_cases h : i < n
    · rw [List.getElem?_append_left (by rw [hl]; omega), ← List.getD_eq_getElem?_getD, ih i j h hj,
        List.getD_eq_getElem?_getD]
    · have : i = n := by omega
      subst this
      rw [List.getElem?_append_right (by rw [hl]; omega), hl]
      simp

theorem cdBytes_chunk (cd : Nat → UInt8) (a i : Nat) (hi : i < 32) :
    ((cdBytes cd a 736).drop (23 * i)).take 23 = cdBytes cd (a + 23 * i) 23 := by
  apply List.ext_getElem
  · simp [cdBytes]; omega
  · intro n h1 h2
    simp only [cdBytes, List.getElem_take, List.getElem_drop, List.getElem_map, List.getElem_range]
    rw [Nat.add_assoc]

/-- A polynomial whose 32 words come from 23-byte groups: `serializePoly` of the 23-bit fields. -/
theorem poly_words (cd : Nat → UInt8) (a d : Nat) (mem : Nat → Nat) :
    wordsMem mem d (32 :: (List.range 32).map fun j => grp cd (a + 23 * j)) =
      writeMem mem d ((serializePoly (Wire.fields23 32 (cdBytes cd a 736)).toArray).map UInt8.toNat) := by
  rw [wordsMem_eq]
  congr 1
  unfold serializePoly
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

/-! ### Loops -/

theorem run_refl (E : Env3) (a : St) (ba : List Nat) : Run E a ba a ba := fun m => ⟨m, reach4_refl E _⟩

theorem wadd_neg (x c k : Nat) (hk : c + k = 2^256) (h1 : c ≤ x) (h2 : x < 2^256) :
    wadd x k = x - c := by
  unfold wadd W
  rw [show x + k = (x - c) + 2^256 by omega, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

/-- The words of the polynomial whose 23-byte groups start at p. -/
def polyWords (cd : Nat → UInt8) (p : Nat) : List Nat := 32 :: (List.range 32).map fun j => grp cd (p + 23 * j)

/-- m polynomials, at d, d + 1056, ..., from groups at p, p + 736, ... -/
def polysMem (cd : Nat → UInt8) (mem : Nat → Nat) (d p : Nat) : Nat → (Nat → Nat)
  | 0 => mem
  | m + 1 => polysMem cd (wordsMem mem d (polyWords cd p)) (d + 1056) (p + 736) m


theorem wT1Next_mem_eq (E : Env3) (mem : Nat → Nat) (d : Nat) :
    wT1Next_mem E mem d = wordsMem mem d [32] := rfl

theorem range32_split (f : Nat → Nat) :
    (List.range 32).map f = (List.range 8).map f ++ ((List.range 8).map fun j => f (8 + j)) ++
      ((List.range 8).map fun j => f (16 + j)) ++ ((List.range 8).map fun j => f (24 + j)) := by
  rw [show (32 : Nat) = 8 + 8 + 8 + 8 from rfl, List.range_add, List.range_add, List.range_add,
    List.map_append, List.map_append, List.map_append, List.map_map, List.map_map, List.map_map]
  rfl

attribute [local irreducible] grp in
theorem poly_chain (cd : Nat → UInt8) (mem : Nat → Nat) (d p : Nat) :
    wordsMem (wordsMem (wordsMem (wordsMem (wordsMem mem d [32])
      (d + 32) ((List.range 8).map fun j => grp cd (p + 23 * j)))
      (d + 288) ((List.range 8).map fun j => grp cd (p + 184 + 23 * j)))
      (d + 544) ((List.range 8).map fun j => grp cd (p + 368 + 23 * j)))
      (d + 800) ((List.range 8).map fun j => grp cd (p + 552 + 23 * j)) =
    wordsMem mem d (polyWords cd p) := by
  have g : ∀ c, ((List.range 8).map fun j => grp cd (p + 23 * (c + j))) =
      (List.range 8).map fun j => grp cd (p + 23 * c + 23 * j) := by
    intro c; apply List.map_congr_left; intro j _
    rw [Nat.mul_add, Nat.add_assoc]
  have hl : polyWords cd p = [32] ++ ((List.range 8).map fun j => grp cd (p + 23 * j)) ++
      ((List.range 8).map fun j => grp cd (p + 184 + 23 * j)) ++
      ((List.range 8).map fun j => grp cd (p + 368 + 23 * j)) ++
      ((List.range 8).map fun j => grp cd (p + 552 + 23 * j)) := by
    unfold polyWords
    rw [range32_split, g 8, g 16, g 24]
    rfl
  rw [hl]
  simp only [List.append_assoc]
  rw [wordsMem_append2, wordsMem_append2, wordsMem_append2, wordsMem_append2]
  all_goals (try simp only [List.length_map, List.length_range, List.length_cons,
    List.length_nil])
  all_goals omega

end MLDSA.KS.Wire
