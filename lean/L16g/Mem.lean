/- SPDX-License-Identifier: MIT
   L16g: memory facts for the tail glue: MCOPY (`mcopyM`), the stores of a column of forward outputs
   (`colSt`), words read back from a list of stores at distinct 32-byte slots. -/
import L16g.TWrap
import MLDSA.KS.Mem
import MLDSA.KS.Rec.Stage

set_option autoImplicit false

namespace L16g.T
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open L16b (Arg fwdOut fwdE)

theorem mcopyM_out (m : Nat → Nat) (d s n x : Nat) (h : x < d ∨ d + n ≤ x) : mcopyM m d s n x = m x := by
  unfold mcopyM
  exact writeMem_out _ _ _ _ (by simp only [readMem, List.length_map, List.length_range]; exact h)

theorem mcopyM_in (m : Nat → Nat) (d s n i : Nat) (h : i < n) : mcopyM m d s n (d + i) = m (s + i) := by
  unfold mcopyM
  rw [writeMem_in _ _ _ _ (by simp only [readMem, List.length_map, List.length_range]; exact h)]
  simp only [readMem]
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range h]
  rfl

theorem mcopyM_lt (m : Nat → Nat) (hm : ∀ x, m x < 256) (d s n x : Nat) : mcopyM m d s n x < 256 := by
  by_cases h : x < d ∨ d + n ≤ x
  · rw [mcopyM_out _ _ _ _ _ h]; exact hm x
  · obtain ⟨i, rfl⟩ : ∃ i, x = d + i := ⟨x - d, by omega⟩
    rw [mcopyM_in _ _ _ _ _ (by omega)]; exact hm _

theorem writeMem_lt' (m : Nat → Nat) (hm : ∀ x, m x < 256) (a : Nat) (o : List Nat) (ho : ∀ v ∈ o, v < 256)
    (x : Nat) : writeMem m a o x < 256 := by
  unfold writeMem
  split
  · rename_i h
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
    exact ho _ (List.getElem_mem _)
  · exact hm x

/-- Words read back from stores at base + 32 k for distinct k. -/
theorem word_storesL (m : Nat → Nat) (ns : List Nat) (hnd : ns.Nodup) (g : Nat → Nat) (base n : Nat) (hn : n ∈ ns)
    (hv : g n < 2 ^ 256) :
    wordAt (mstoreAll m (ns.map fun k => (base + 32 * k, g k))) (base + 32 * n) = g n := by
  obtain ⟨pre, post, rfl⟩ := List.append_of_mem hn
  have hnp : n ∉ post := by
    intro h
    rw [List.nodup_append] at hnd
    exact (List.nodup_cons.mp hnd.2.1).1 h
  rw [List.map_append, List.map_cons, wordAt_eq,
    read_last m _ _ (base + 32 * n) (g n) 32 (base + 32 * n) (Nat.le_refl _) (Nat.le_refl _)]
  · rw [show base + 32 * n + 32 - (base + 32 * n) - 32 = 0 by omega, Nat.pow_zero, Nat.div_one,
      show (256 : Nat) ^ 32 = 2 ^ 256 by decide, Nat.mod_eq_of_lt hv]
  · intro p hp
    simp only [List.mem_map] at hp
    obtain ⟨k, hk, rfl⟩ := hp
    have : k ≠ n := fun e => hnp (e ▸ hk)
    simp only
    omega

theorem storesL_out (m : Nat → Nat) (ns : List Nat) (g : Nat → Nat) (base x : Nat) (hb : ∀ k ∈ ns, k < 64)
    (hx : x < base ∨ base + 2048 ≤ x) : mstoreAll m (ns.map fun k => (base + 32 * k, g k)) x = m x := by
  apply mstoreAll_skip
  intro p hp
  simp only [List.mem_map] at hp
  obtain ⟨k, hk, rfl⟩ := hp
  have := hb k hk
  simp only
  omega

theorem colOrd_nodup : colOrd.Nodup := by decide
theorem colOrd_lt : ∀ k ∈ colOrd, k < 64 := by decide
theorem colOrd_mem : ∀ n, n < 64 → n ∈ colOrd := by decide

theorem colSt_eq (j : Nat) (f : Arg → Nat) :
    colSt j f = colOrd.map fun k => ((3264 + 2048 * j) + 32 * k, f (.v (fwdE.getD k 0))) := rfl

/-- **The word E_n of column j** after the stores of the column. -/
theorem colSt_word (m : Nat → Nat) (j : Nat) (f : Arg → Nat) (n : Nat) (hn : n < 64)
    (hv : f (.v (fwdE.getD n 0)) < 2 ^ 256) :
    wordAt (mstoreAll m (colSt j f)) (3264 + 2048 * j + 32 * n) = f (.v (fwdE.getD n 0)) := by
  rw [colSt_eq]
  exact word_storesL m colOrd colOrd_nodup (fun k => f (.v (fwdE.getD k 0))) _ n (colOrd_mem n hn) hv

theorem colSt_out (m : Nat → Nat) (j : Nat) (f : Arg → Nat) (x : Nat)
    (hx : x < 3264 + 2048 * j ∨ 3264 + 2048 * j + 2048 ≤ x) : mstoreAll m (colSt j f) x = m x := by
  rw [colSt_eq]
  exact storesL_out m colOrd _ _ x colOrd_lt hx

theorem colSt_lt (m : Nat → Nat) (hm : ∀ x, m x < 256) (j : Nat) (f : Arg → Nat) (x : Nat) :
    mstoreAll m (colSt j f) x < 256 := mstoreAll_lt m _ hm x

/-- A word whose 32 bytes agree. -/
theorem word_congr (M M' : Nat → Nat) (a : Nat) (h : ∀ x, a ≤ x → x < a + 32 → M x = M' x) :
    wordAt M a = wordAt M' a :=
  Rec.wordAt_congr M M' a (fun j hj => h (a + j) (by omega) (by omega))

end L16g.T
