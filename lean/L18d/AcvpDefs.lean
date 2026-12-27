/- SPDX-License-Identifier: MIT
   L18d: chunks of a key contract of the G slab layout of ML-DSA-87 (definitions for the ACVP key check).

   `S87.slabImage nq st KK AA` (L5's model of slab/gen4487.py) is the concatenation of its quartets (the first one
   pushes the shared constants) and its footer (`slabImage_chunks`). `toBE n v` is the n big-endian bytes of v;
   `toBE l.length (ofBE l) = l` for bytes (`toBE_ofBE`). `cat lens chunks` is the concatenation of the chunks. -/
import L18d.AcvpData
import L18c.Key
import L14b.Key87

set_option autoImplicit false
set_option linter.deprecated false

namespace L18d.Acvp
open MLDSA MLDSA.KS MLDSA.KS.Evm

/-- The bytes of quartet m of a key contract of `key` (first quartet `first`, rows st bytes apart). -/
def qBytes (key : Key) (first st m : Nat) : List Nat :=
  (assemble (S87.quartetOps (m == 0) st m (S87.keyK first m) (S87.keyAA key first m))).map UInt8.toNat

/-- The bytes of the footer of a key contract. -/
def fBytes (nq st : Nat) : List Nat := (assemble (S87.footer nq st)).map UInt8.toNat

/-- n big-endian bytes of v. -/
def toBE (n v : Nat) : List Nat := (List.range n).map (Deploy.nthB n v)

/-- The concatenation of the chunks (chunk i: lens i bytes of the number chunks i). -/
def cat (lens chunks : List Nat) : List Nat :=
  (List.range lens.length).flatMap fun i => toBE (lens.getD i 0) (chunks.getD i 0)

theorem toBE_ofBE (l : List Nat) (hb : ∀ b ∈ l, b < 256) : toBE l.length (Deploy.ofBE l) = l := by
  apply List.ext_getElem
  · simp [toBE]
  · intro i h1 h2
    simp only [toBE, List.getElem_map, List.getElem_range]
    have := Deploy.nthB_ofBE l hb i h2
    rw [this, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2, Option.getD_some]

theorem quartets_range (st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) :
    ∀ n s, assemble (S87.quartetsOps st KK AA (s == 0) (List.range' s n)) =
      (List.range' s n).flatMap (fun m => assemble (S87.quartetOps (m == 0) st m (KK m) (AA m))) := by
  intro n
  induction n with
  | zero => intro s; rfl
  | succ n ih =>
    intro s
    rw [List.range'_succ, S87.quartetsOps, Slab.assemble_append, List.flatMap_cons]
    have e : false = (s + 1 == 0) := by simp
    rw [e, ih (s + 1)]

/-- A key contract image is its quartets, then its footer. -/
theorem slabImage_chunks (nq st : Nat) (KK : Nat → Nat × Nat × Nat) (AA : Nat → Nat → Nat → Nat → Nat) :
    (S87.slabImage nq st KK AA).map UInt8.toNat =
      (List.range nq).flatMap (fun m => (assemble (S87.quartetOps (m == 0) st m (KK m) (AA m))).map UInt8.toNat) ++
        (assemble (S87.footer nq st)).map UInt8.toNat := by
  unfold S87.slabImage S87.slabProg
  rw [Slab.assemble_append, List.map_append, List.range_eq_range', show true = (0 == 0) from rfl,
    quartets_range st KK AA nq 0, List.map_flatMap]

theorem fm_congr {α β : Type} (l : List α) (f g : α → List β) (h : ∀ a ∈ l, f a = g a) :
    l.flatMap f = l.flatMap g := by
  induction l with
  | nil => rfl
  | cons a l ih =>
    simp only [List.flatMap_cons]
    rw [h a (by simp), ih (fun b hb => h b (by simp [hb]))]

theorem map_toNat_lt (l : List UInt8) : ∀ b ∈ l.map UInt8.toNat, b < 256 := by
  intro b hb
  obtain ⟨x, _, rfl⟩ := List.mem_map.mp hb
  exact x.toNat_lt

/-- The model of a key contract of `key` is `cat lens chunks` when every quartet and the footer match. -/
theorem slabCode_cat (key : Key) (first nq st : Nat) (lens chunks : List Nat) (hl : lens.length = nq + 1)
    (hq : ∀ m, m < nq → Deploy.ofBE (qBytes key first st m) = chunks.getD m 0 ∧
      (qBytes key first st m).length = lens.getD m 0)
    (hf : Deploy.ofBE (fBytes nq st) = chunks.getD nq 0 ∧ (fBytes nq st).length = lens.getD nq 0) :
    (S87.slabCode key first nq st).map UInt8.toNat = cat lens chunks := by
  unfold S87.slabCode cat
  rw [slabImage_chunks, hl, List.range_succ, List.flatMap_append, List.flatMap_singleton]
  congr 1
  · apply fm_congr
    intro m hm
    have hm' := List.mem_range.mp hm
    obtain ⟨h1, h2⟩ := hq m hm'
    rw [← h1, ← h2]
    exact (toBE_ofBE _ (map_toNat_lt _)).symm
  · rw [← hf.1, ← hf.2]
    exact (toBE_ofBE _ (map_toNat_lt _)).symm

end L18d.Acvp
