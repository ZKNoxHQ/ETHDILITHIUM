/- SPDX-License-Identifier: MIT
   L19a: every key that the wire model decodes satisfies `KeyBound` (L12b/Canon.lean), for every transport
   (mode 0 and mode 1, any mask).

   * explicit polynomials (`poly23`): 23-bit fields, below 2^23 (not compared with q, and not needed: the
     generic verifiers answer `walletCall` on every 23-bit field, `KeyBound`);
   * derived polynomials of Â (`derived`): accepted RejNTTPoly candidates (< q) then 23-bit fields;
   * mode-1 t1 (`polyT1`): `transformE false`, coefficients in [0, q).
   So `decode_keyBound`: `Wire.decode H wire = .ok (p, key) → KeyBound p (serialize key)`. -/
import L12b.Canon
import MLDSA.Nist.Verify
import MLDSA.KS.Wire.RejModel

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L19a
open MLDSA MLDSA.Wire
open L12b (KeyBound keyBound_of fields23_lt getD_mem_or)

/-- Every value of every list is below 2^23. -/
def Lt23 (v : List Nat) : Prop := ∀ x ∈ v, x < 2^23

/-- `Lt23` is satisfiable (non-vacuity witness). -/
theorem lt23_nonvacuous : Lt23 [0, 8380416, 2^23 - 1] := by
  intro x hx
  simp only [List.mem_cons, List.not_mem_nil, or_false] at hx
  rcases hx with rfl | rfl | rfl <;> decide

theorem candidates_lt23 : ∀ (n : Nat) (bs : Bytes), bs.length ≤ n → ∀ x ∈ candidates bs, x < 2^23 := by
  intro n
  induction n with
  | zero =>
    intro bs hl x hx
    have : bs = [] := List.eq_nil_of_length_eq_zero (by omega)
    subst this
    simp [candidates] at hx
  | succ m ih =>
    intro bs hl x hx
    match bs, hl, hx with
    | [], _, hx => simp [candidates] at hx
    | [_], _, hx => simp [candidates] at hx
    | [_, _], _, hx => simp [candidates] at hx
    | b0 :: b1 :: b2 :: rest, hl, hx =>
      have hr : rest.length ≤ m := by
        simp only [List.length_cons] at hl
        omega
      rw [candidates] at hx
      split at hx
      · rename_i hq
        rcases List.mem_cons.mp hx with h | h
        · rw [h]; unfold q at hq; omega
        · exact ih rest hr x h
      · exact ih rest hr x hx

theorem int_mod_q (m : Nat) (z : Int) (hz : (m : Int) = z % ((q : Nat) : Int)) : m < 2^23 := by
  have h1 := Int.emod_lt_of_pos z (show (0 : Int) < ((q : Nat) : Int) by decide)
  have hq : ((q : Nat) : Int) = 8380417 := rfl
  omega

theorem transformE_lt23 (v : Nat → Nat) : Lt23 (transformE false v).toList := by
  intro x hx
  obtain ⟨n, hn, hxn⟩ := List.getElem_of_mem hx
  have hs : (transformE false v).size = 256 := by simp [transformE, toCoeffs]
  have hn' : n < 256 := by rw [Array.length_toList, hs] at hn; exact hn
  have h := MLDSA.FIPS204.transformN_get false v n hn'
  rw [← transform_eq] at h
  have hg : (transformE false v).getD n 0 = x := by
    rw [Array.getD_eq_getD_getElem?, Array.getElem?_eq_getElem (by omega), Option.getD_some, ← hxn,
      Array.getElem_toList]
  rw [hg] at h
  exact int_mod_q x _ h

theorem take_ok {n : Nat} {bs x r : Bytes} (h : Wire.take n bs = .ok (x, r)) : x = bs.take n := by
  unfold Wire.take at h
  split at h
  · injection h with h
    exact (Prod.mk.inj h).1.symm
  · cases h

theorem poly23_lt {bs r : Bytes} {v : List Nat} (h : poly23 bs = .ok (v, r)) : Lt23 v := by
  unfold poly23 at h
  obtain ⟨c, r', _, h2⟩ := andThen_ok h
  injection h2 with h2
  rw [← (Prod.mk.inj h2).1]
  exact fields23_lt _ _

theorem polyT1_lt {bs r : Bytes} {v : List Nat} (h : polyT1 bs = .ok (v, r)) : Lt23 v := by
  unfold polyT1 at h
  obtain ⟨c, r', _, h2⟩ := andThen_ok h
  injection h2 with h2
  rw [← (Prod.mk.inj h2).1]
  exact transformE_lt23 _

theorem derived_lt (H : Xof) (rho : Bytes) (row col : Nat) {bs r : Bytes} {v : List Nat}
    (h : derived H rho row col bs = .ok (v, r)) : Lt23 v := by
  unfold derived at h
  obtain ⟨c, r', _, h2⟩ := andThen_ok h
  simp only at h2
  split at h2
  · cases h2
  · split at h2
    · cases h2
    · obtain ⟨c2, r2, _, h4⟩ := andThen_ok h2
      injection h4 with h4
      rw [← (Prod.mk.inj h4).1]
      intro x hx
      rcases List.mem_append.mp hx with hx | hx
      · exact candidates_lt23 _ _ (Nat.le_refl _) x
          (List.mem_of_mem_take (List.mem_of_mem_take hx))
      · exact fields23_lt _ _ x hx

theorem polyA_lt (H : Xof) (rho : Bytes) (p : Level) (mask f : Nat) {bs r : Bytes} {v : List Nat}
    (h : polyA H rho p mask f bs = .ok (v, r)) : Lt23 v := by
  unfold polyA at h
  split at h
  · exact poly23_lt h
  · exact derived_lt H rho _ _ h

/-- `many` of a parser whose values are 23-bit lists: n lists of 23-bit values. -/
theorem many_lt (parse : Nat → Parser (List Nat))
    (hP : ∀ f bs v r, parse f bs = .ok (v, r) → Lt23 v) :
    ∀ (n f : Nat) (bs : Bytes) (xs : List (List Nat)) (r : Bytes),
      many parse f n bs = .ok (xs, r) → xs.length = n ∧ ∀ l ∈ xs, Lt23 l := by
  intro n
  induction n with
  | zero =>
    intro f bs xs r h
    simp only [many] at h
    injection h with h
    rw [← (Prod.mk.inj h).1]
    exact ⟨rfl, fun l hl => by simp at hl⟩
  | succ n ih =>
    intro f bs xs r h
    simp only [many] at h
    obtain ⟨x, r1, h1, h2⟩ := andThen_ok h
    obtain ⟨ys, r2, h3, h4⟩ := andThen_ok h2
    injection h4 with h4
    rw [← (Prod.mk.inj h4).1]
    obtain ⟨hl, hy⟩ := ih (f + 1) r1 ys r2 h3
    refine ⟨by simp [hl], fun l hm => ?_⟩
    rcases List.mem_cons.mp hm with e | e
    · rw [e]; exact hP f bs x r1 h1
    · exact hy l e

theorem keySlots_length (p : Level) (a t : List (List Nat)) (tr : Bytes) (ht : t.length = p.k) :
    (keySlots ⟨toMatrix (rows p a), (t.map List.toArray).toArray, tr⟩).length = p.k * (p.l + 1) := by
  have hs : ∀ m, ((List.range m).map fun _ => p.l).sum = m * p.l := by
    intro m
    induction m with
    | zero => simp
    | succ m ih => rw [List.range_succ, List.map_append, List.sum_append, ih]; simp [Nat.succ_mul]
  unfold keySlots toMatrix rows
  simp [List.length_flatMap, Function.comp_def, ht, Nat.mul_add, hs]

theorem keySlots_lt (p : Level) (a t : List (List Nat)) (tr : Bytes)
    (ha : ∀ l ∈ a, Lt23 l) (ht : ∀ l ∈ t, Lt23 l) :
    ∀ s ∈ keySlots ⟨toMatrix (rows p a), (t.map List.toArray).toArray, tr⟩, ∀ x ∈ s.toList, x < 2^23 := by
  intro s hs x hx
  unfold keySlots toMatrix rows at hs
  simp only [List.mem_append, List.mem_flatMap, List.mem_map] at hs
  rcases hs with ⟨row, ⟨r, hr, rfl⟩, hs⟩ | ⟨l, hl, rfl⟩
  · simp only [List.mem_map] at hs hr
    obtain ⟨l, hl, rfl⟩ := hs
    obtain ⟨i, _, rfl⟩ := hr
    simp only [List.mem_map] at hl
    obtain ⟨j, _, rfl⟩ := hl
    rcases getD_mem_or a (i * p.l + j) [] with h | h
    · exact ha _ h x hx
    · rw [h] at hx; simp at hx
  · exact ht l hl x hx

/-- **Every key that the wire model decodes satisfies `KeyBound`**, whatever the transport. -/
theorem decode_keyBound (H : Xof) (wire : Bytes) (p : Level) (key : Key)
    (h : Wire.decode H wire = .ok (p, key)) : KeyBound p (serialize key) := by
  unfold Wire.decode at h
  obtain ⟨head, r1, _, h2⟩ := andThen_ok h
  obtain ⟨rho, r2, _, h4⟩ := andThen_ok h2
  obtain ⟨tr, r3, _, h6⟩ := andThen_ok h4
  obtain ⟨t, r4, h7, h8⟩ := andThen_ok h6
  obtain ⟨a, r5, h9, h10⟩ := andThen_ok h8
  have ht := many_lt _ (fun f bs v r hv => by
    split at hv
    · exact polyT1_lt hv
    · exact poly23_lt hv) head.p.k 0 r3 t r4 h7
  have ha := many_lt _ (fun f bs v r hv => polyA_lt H rho head.p head.mask f hv) _ 0 r4 a r5 h9
  split at h10
  · injection h10 with h10
    obtain ⟨hp, hk⟩ := Prod.mk.inj h10
    subst hp hk
    exact keyBound_of head.p _ (by rw [keySlots_length _ _ _ _ ht.1]; exact Nat.le_refl _)
      (keySlots_lt _ _ _ _ ha.2 ht.2)
  · cases h10

end L19a
