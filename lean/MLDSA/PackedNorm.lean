/- SPDX-License-Identifier: MIT -/
import MLDSA.Verify

/-!
The response consists of p.l polynomials. For each polynomial the decoder
routes 21 windows of twelve fields, then a padded window of four fields.
This module derives the packed norm test from the slot mapping. The slot
mapping models the result of the sparse routing products. Its connection
to the generated MUL/MULMOD constants is checked outside Lean.
-/

namespace MLDSA.Response

/-- Location of the routed slots in a full group. For the final group
    (group index 21 within a polynomial) only offset zero is used. -/
def lowOffset (p : Level) : Nat := if p = .l44 then 8 else 4
def highOffset (p : Level) : Nat := if p = .l44 then 4 else 8

def groupFinal (g : Nat) : Bool := decide (g % 22 = 21)

def base (g i : Nat) := (g / 22) * 256 + (g % 22) * 12 + i

def route (p : Level) (x g i : Nat) : Lane p (groupFinal g) :=
  let f := fieldE p.zBits x
  let c := base g i
  { x := f c
    y := if groupFinal g then 0 else f (c + lowOffset p)
    z := if groupFinal g then 0 else f (c + highOffset p)
    hx := by unfold f; rw [field_eq]; exact field_bound p x c
    hy := by split; · cases p <;> decide
             unfold f; rw [field_eq]; exact field_bound p x _
    hz := by split; · cases p <;> decide
             unfold f; rw [field_eq]; exact field_bound p x _
    padding := by intro hf; simp [hf] }

def group (p : Level) (x g : Nat) : Group p :=
  ⟨groupFinal g, (List.range 4).map (fun i => route p x g i), by simp⟩

def groups (p : Level) (x : Nat) := (List.range (p.l * 22)).map (group p x)

theorem route_valid (p : Level) (x g i : Nat) :
    valid (route p x g i) ↔
      let good := fun j => zGoodNoble p (fieldN p.zBits x j) = true
      good (base g i) ∧ (g % 22 = 21 ∨ (good (base g i + 4) ∧ good (base g i + 8))) := by
  by_cases h : g % 22 = 21
  · simp [valid, route, field_eq, groupFinal, h]
  · cases p <;> simp [valid, route, field_eq, groupFinal, h, lowOffset, highOffset, and_comm]

theorem complete_norm (p : Level) (x : Nat) :
    (((groups p x).map badWord).foldl (· ||| ·) 0 &&& mask p 4) = 0 ↔
      ((List.range (p.l * 256)).all fun i => zGoodNoble p (fieldN p.zBits x i)) = true := by
  rw [accumulated_norm]
  have hgroup : ∀ g, (∀ l ∈ (group p x g).lanes, valid l) ↔ ∀ i, i < 4 → valid (route p x g i) :=
    fun g => by
      show (∀ l ∈ (List.range 4).map (fun i => route p x g i), valid l) ↔ _
      simp only [List.forall_mem_map, List.mem_range]
  simp only [groups, List.forall_mem_map, hgroup, route_valid, List.all_eq_true, List.mem_range]
  constructor
  · intro test j hj
    let g := (j / 256) * 22 + (j % 256) / 12
    let i := j % 4
    have hg : g < p.l * 22 := by unfold g; omega
    obtain ⟨a, h⟩ := test g hg i (by unfold i; omega)
    have idx : j = base g i ∨ (g % 22 ≠ 21 ∧ (j = base g i + 4 ∨ j = base g i + 8)) := by
      unfold base g i
      omega
    rcases idx with e | ⟨ne, e | e⟩
    · exact e.symm ▸ a
    · exact e.symm ▸ (h.resolve_left ne).1
    · exact e.symm ▸ (h.resolve_left ne).2
  · intro test g hg i hi
    constructor
    · apply test; unfold base; omega
    by_cases h : g % 22 = 21
    · exact .inl h
    · right
      constructor <;> apply test <;> unfold base <;> omega
end MLDSA.Response

namespace MLDSA

/-- Compare the OR of all EVM flags under the four-lane mask to zero. -/
def goodPacked (p : Level) (x : Nat) : Bool :=
  let flags := ((Response.groups p x).map Response.badWord).foldl (· ||| ·) 0
  decide ((flags &&& Response.mask p 4) = 0)

theorem packed_eq (p : Level) (x : Nat) : goodPacked p x = goodN p x := by
  apply Bool.eq_iff_iff.mpr
  simp only [goodPacked, decide_eq_true_eq, Response.complete_norm, goodN]

theorem packed_evm_eq (p : Level) (x : Nat) : goodPacked p x = goodE p x := by
  rw [packed_eq, good_eq]

end MLDSA
