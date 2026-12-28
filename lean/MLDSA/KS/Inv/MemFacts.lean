/- SPDX-License-Identifier: MIT
   Reading the block words back from the stores of octets, blocks 1 and 0
   and columns. All addresses are 24 modulo 32. -/
import MLDSA.KS.Inv.Prefix
import MLDSA.KS.Inv.ColBase

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

theorem ipk_lt (a0 a1 a2 a3 : Int) : ipk a0 a1 a2 a3 < 2^256 := by
  have h := ipk_cast a0 a1 a2 a3
  have h2 : (a0 + 2^64*a1 + 2^128*a2 + 2^192*a3) % 2^256 < 2^256 :=
    Int.emod_lt_of_pos _ (by exact_mod_cast Nat.two_pow_pos 256)
  omega

theorem W4_mod (f : Nat → Int) : W4 f % 2^256 = W4 f := Nat.mod_eq_of_lt (ipk_lt _ _ _ _)

/-- Reading an aligned address from a list of stores at fixed offsets
    from a base: the stores are given as a map over offsets k. -/
theorem read_map (m : Nat → Nat) (b : Nat) (ks : List Nat) (f : Nat → Nat) (a : Nat)
    (ha : a % 32 = b % 32) :
    wordAt (mstoreAll m (ks.map fun k => (b + 32*k, f k))) a =
      lastVal (ks.map fun k => (b + 32*k, f k)) a (wordAt m a) := by
  apply read_aligned
  intro p hp
  obtain ⟨k, _, rfl⟩ := List.mem_map.mp hp
  simp only
  omega

theorem lastVal_skip (L : List (Nat × Nat)) (a d : Nat) (h : ∀ p ∈ L, p.1 ≠ a) : lastVal L a d = d := by
  induction L generalizing d with
  | nil => rfl
  | cons p L ih =>
    show lastVal L a (if p.1 = a then p.2 % 2^256 else d) = d
    rw [if_neg (h p List.mem_cons_self)]
    exact ih d (fun r hr => h r (List.mem_cons_of_mem _ hr))

/-- The last store at a wins, for a list whose other entries miss a. -/
theorem lastVal_hit (pre post : List (Nat × Nat)) (a v d : Nat) (h : ∀ p ∈ post, p.1 ≠ a) :
    lastVal (pre ++ (a, v) :: post) a d = v % 2^256 := by
  unfold lastVal
  rw [List.foldl_append, List.foldl_cons]
  simp only [if_pos rfl]
  exact lastVal_skip post a _ h

theorem skip_map (m : Nat → Nat) (b : Nat) (ks : List Nat) (f : Nat → Nat) (a : Nat)
    (ha : a % 32 = b % 32) (hk : ∀ k ∈ ks, b + 32*k ≠ a) :
    wordAt (mstoreAll m (ks.map fun k => (b + 32*k, f k))) a = wordAt m a := by
  rw [read_map _ _ _ _ _ ha]
  apply lastVal_skip
  intro p hp
  obtain ⟨k, hk', rfl⟩ := List.mem_map.mp hp
  exact hk k hk'

theorem octOut_eq (b : Nat) (R : Nat → Nat) (x : Nat → Nat → Nat) :
    octOut b R x = [7, 3, 5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k) := rfl

/-- The slot c word of an octet, read back after its eight stores. -/
theorem oct_read (m : Nat → Nat) (b : Nat) (R : Nat → Nat) (x : Nat → Nat → Nat) (c : Nat) (hc : c < 8) :
    wordAt (mstoreAll m (octOut b R x)) (b + 32*c) = octW R x c := by
  rw [octOut_eq, read_map _ _ _ _ _ (by omega)]
  have hw (k : Nat) : octW R x k % 2^256 = octW R x k := by
    unfold octW; exact Nat.mod_eq_of_lt (ipk_lt _ _ _ _)
  rcases (show c = 0 ∨ c = 1 ∨ c = 2 ∨ c = 3 ∨ c = 4 ∨ c = 5 ∨ c = 6 ∨ c = 7 by omega) with
    rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · rw [show ([7, 3, 5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)) =
      ([7, 3, 5, 1, 6, 2].map fun k => (b + 32*k, octW R x k)) ++ (b + 32*0, octW R x 0) :: [(b + 32*4, octW R x 4)]
      from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]
  · rw [show ([7, 3, 5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)) =
      ([7, 3, 5].map fun k => (b + 32*k, octW R x k)) ++ (b + 32*1, octW R x 1) ::
        ([6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)) from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]
  · rw [show ([7, 3, 5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)) =
      ([7, 3, 5, 1, 6].map fun k => (b + 32*k, octW R x k)) ++ (b + 32*2, octW R x 2) ::
        ([0, 4].map fun k => (b + 32*k, octW R x k)) from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]
  · rw [show ([7, 3, 5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)) =
      ([7].map fun k => (b + 32*k, octW R x k)) ++ (b + 32*3, octW R x 3) ::
        ([5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)) from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]
  · rw [show ([7, 3, 5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)) =
      ([7, 3, 5, 1, 6, 2, 0].map fun k => (b + 32*k, octW R x k)) ++ (b + 32*4, octW R x 4) :: []
      from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]
  · rw [show ([7, 3, 5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)) =
      ([7, 3].map fun k => (b + 32*k, octW R x k)) ++ (b + 32*5, octW R x 5) ::
        ([1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)) from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]
  · rw [show ([7, 3, 5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)) =
      ([7, 3, 5, 1].map fun k => (b + 32*k, octW R x k)) ++ (b + 32*6, octW R x 6) ::
        ([2, 0, 4].map fun k => (b + 32*k, octW R x k)) from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]
  · rw [show ([7, 3, 5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k)) =
      [] ++ (b + 32*7, octW R x 7) :: ([3, 5, 1, 6, 2, 0, 4].map fun k => (b + 32*k, octW R x k))
      from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]

theorem oct_skip (m : Nat → Nat) (b : Nat) (R : Nat → Nat) (x : Nat → Nat → Nat) (a : Nat)
    (ha : a % 32 = b % 32) (hab : a < b ∨ b + 256 ≤ a) :
    wordAt (mstoreAll m (octOut b R x)) a = wordAt m a := by
  rw [octOut_eq]
  apply skip_map _ _ _ _ _ ha
  intro k hk
  simp only [List.mem_cons, List.mem_nil_iff, or_false] at hk
  rcases hk with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega

end MLDSA.KS.Inv

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS MLDSA.KS.Evm

theorem skip_list (m : Nat → Nat) (L : List (Nat × Nat)) (a : Nat)
    (h : ∀ p ∈ L, p.1 % 32 = a % 32 ∧ p.1 ≠ a) :
    wordAt (mstoreAll m L) a = wordAt m a := by
  rw [read_aligned _ _ _ (fun p hp => (h p hp).1)]
  exact lastVal_skip _ _ _ (fun p hp => (h p hp).2)

theorem oct_read' (m : Nat → Nat) (b a : Nat) (R : Nat → Nat) (x : Nat → Nat → Nat) (c : Nat) (hc : c < 8)
    (ha : a = b + 32*c) : wordAt (mstoreAll m (octOut b R x)) a = octW R x c := by
  subst ha; exact oct_read m b R x c hc

/-- Words of blocks 2 to 7 after the six octets. -/
theorem mem_oct (y : Nat → Nat → Nat) (m0 : Nat → Nat) (j c : Nat) (hj2 : 2 ≤ j) (hj : j < 8) (hc : c < 8) :
    wordAt (memOct y m0) (slotAddr j c) = octW (octRf (7 - j)) (xb y j) c := by
  unfold memOct
  simp only [mstoreAll_append, octSt]
  have b0 : octB 0 = 1816 := rfl
  have b1 : octB 1 = 1560 := rfl
  have b2 : octB 2 = 1304 := rfl
  have b3 : octB 3 = 1048 := rfl
  have b4 : octB 4 = 792 := rfl
  have b5 : octB 5 = 536 := rfl
  rw [b0, b1, b2, b3, b4, b5]
  unfold slotAddr
  rcases (show j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 ∨ j = 7 by omega) with rfl | rfl | rfl | rfl | rfl | rfl
  · exact oct_read' _ _ _ _ _ c hc (by omega)
  · rw [oct_skip _ _ _ _ _ (by omega) (by omega)]
    exact oct_read' _ _ _ _ _ c hc (by omega)
  · rw [oct_skip _ _ _ _ _ (by omega) (by omega), oct_skip _ _ _ _ _ (by omega) (by omega)]
    exact oct_read' _ _ _ _ _ c hc (by omega)
  · rw [oct_skip _ _ _ _ _ (by omega) (by omega), oct_skip _ _ _ _ _ (by omega) (by omega),
      oct_skip _ _ _ _ _ (by omega) (by omega)]
    exact oct_read' _ _ _ _ _ c hc (by omega)
  · rw [oct_skip _ _ _ _ _ (by omega) (by omega), oct_skip _ _ _ _ _ (by omega) (by omega),
      oct_skip _ _ _ _ _ (by omega) (by omega), oct_skip _ _ _ _ _ (by omega) (by omega)]
    exact oct_read' _ _ _ _ _ c hc (by omega)
  · rw [oct_skip _ _ _ _ _ (by omega) (by omega), oct_skip _ _ _ _ _ (by omega) (by omega),
      oct_skip _ _ _ _ _ (by omega) (by omega), oct_skip _ _ _ _ _ (by omega) (by omega),
      oct_skip _ _ _ _ _ (by omega) (by omega)]
    exact oct_read' _ _ _ _ _ c hc (by omega)

/-- Memory after blocks 1 and 0. -/
def mem0 (y : Nat → Nat → Nat) (m0 : Nat → Nat) : Nat → Nat := mstoreAll (memOct y m0) (blk10Stores blk10Rf y)

theorem mem0_high (y : Nat → Nat → Nat) (m0 : Nat → Nat) (j c : Nat) (hj2 : 2 ≤ j) (hj : j < 8) (hc : c < 8) :
    wordAt (mem0 y m0) (slotAddr j c) = octW (octRf (7 - j)) (xb y j) c := by
  unfold mem0 blk10Stores
  rw [skip_map _ 280 _ _ _ (by unfold slotAddr; omega) (by
    intro k hk
    simp only [List.mem_cons, List.mem_nil_iff, or_false] at hk
    unfold slotAddr
    rcases hk with rfl | rfl | rfl | rfl | rfl <;> omega)]
  exact mem_oct y m0 j c hj2 hj hc

theorem mem0_one (y : Nat → Nat → Nat) (m0 : Nat → Nat) (c : Nat) (hc : c ∈ [7, 3, 5, 1, 6]) :
    wordAt (mem0 y m0) (slotAddr 1 c) = W4 (ow blk10Rf (x1 y) c) := by
  unfold mem0 blk10Stores slotAddr
  have hw (k : Nat) : W4 (ow blk10Rf (x1 y) k) % 2^256 = W4 (ow blk10Rf (x1 y) k) := W4_mod _
  rw [read_map _ _ _ _ _ (by omega)]
  simp only [List.mem_cons, List.mem_nil_iff, or_false] at hc
  rcases hc with rfl | rfl | rfl | rfl | rfl
  · rw [show ([7, 3, 5, 1, 6].map fun k => (280 + 32*k, W4 (ow blk10Rf (x1 y) k))) =
      [] ++ (280 + 32*7, W4 (ow blk10Rf (x1 y) 7)) :: ([3, 5, 1, 6].map fun k => (280 + 32*k, W4 (ow blk10Rf (x1 y) k)))
      from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]
  · rw [show ([7, 3, 5, 1, 6].map fun k => (280 + 32*k, W4 (ow blk10Rf (x1 y) k))) =
      [(280 + 32*7, W4 (ow blk10Rf (x1 y) 7))] ++ (280 + 32*3, W4 (ow blk10Rf (x1 y) 3)) ::
        ([5, 1, 6].map fun k => (280 + 32*k, W4 (ow blk10Rf (x1 y) k))) from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]
  · rw [show ([7, 3, 5, 1, 6].map fun k => (280 + 32*k, W4 (ow blk10Rf (x1 y) k))) =
      ([7, 3].map fun k => (280 + 32*k, W4 (ow blk10Rf (x1 y) k))) ++ (280 + 32*5, W4 (ow blk10Rf (x1 y) 5)) ::
        ([1, 6].map fun k => (280 + 32*k, W4 (ow blk10Rf (x1 y) k))) from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]
  · rw [show ([7, 3, 5, 1, 6].map fun k => (280 + 32*k, W4 (ow blk10Rf (x1 y) k))) =
      ([7, 3, 5].map fun k => (280 + 32*k, W4 (ow blk10Rf (x1 y) k))) ++ (280 + 32*1, W4 (ow blk10Rf (x1 y) 1)) ::
        [(280 + 32*6, W4 (ow blk10Rf (x1 y) 6))] from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]
  · rw [show ([7, 3, 5, 1, 6].map fun k => (280 + 32*k, W4 (ow blk10Rf (x1 y) k))) =
      ([7, 3, 5, 1].map fun k => (280 + 32*k, W4 (ow blk10Rf (x1 y) k))) ++ (280 + 32*6, W4 (ow blk10Rf (x1 y) 6)) ::
        [] from rfl, lastVal_hit _ _ _ _ _ (by simp), hw]

theorem col_skip (m : Nat → Nat) (u : Nat → Nat → Nat → Int) (c c' j : Nat) (js : List Nat)
    (hc : c < 8) (hc' : c' < 8) (hne : c ≠ c') (hjs : ∀ j' ∈ js, j' < 8) (hj : j < 8) :
    wordAt (mstoreAll m (colSt u c' js)) (slotAddr j c) = wordAt m (slotAddr j c) := by
  apply skip_list
  intro p hp
  obtain ⟨j', hj', rfl⟩ := List.mem_map.mp hp
  have := hjs j' hj'
  unfold slotAddr
  constructor <;> omega

theorem col_read (m : Nat → Nat) (u : Nat → Nat → Nat → Int) (c j : Nat) (js : List Nat)
    (hc : c < 8) (hjs : ∀ j' ∈ js, j' < 8) (hj : j ∈ js) (hnd : js.Nodup) :
    wordAt (mstoreAll m (colSt u c js)) (slotAddr j c) = colWord u c j := by
  unfold colSt
  rw [read_aligned _ _ _ (by
    intro p hp
    obtain ⟨j', _, rfl⟩ := List.mem_map.mp hp
    unfold slotAddr; omega)]
  obtain ⟨pre, post, rfl⟩ := List.append_of_mem hj
  have hpost : j ∉ post := by
    intro h
    have h1 := (List.pairwise_append.mp hnd).2.1
    exact (List.pairwise_cons.mp h1).1 j h rfl
  rw [List.map_append, List.map_cons]
  have hW : colWord u c j % 2^256 = colWord u c j := W4_mod _
  rw [lastVal_hit _ _ _ _ _ (by
    intro p hp
    obtain ⟨j', hj', rfl⟩ := List.mem_map.mp hp
    have h1 := hjs j' (by simp [hj'])
    have h2 := hjs j (by simp)
    have hne : j' ≠ j := fun e => hpost (e ▸ hj')
    unfold slotAddr; simp only; omega), hW]

end MLDSA.KS.Inv
