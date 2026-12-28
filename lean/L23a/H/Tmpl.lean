/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/Tmpl.lean to the helper V20.
   Runs read position by position, and the cells of the round templates. -/
import L23a.H.Link

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS

def cellAt : List Seg → Nat → Cell
  | [], _ => none
  | (n, c) :: w, p => if p < n then c else cellAt w (p - n)

theorem segsOK_iff (ρ : Nat → Bool) (bit : Nat → Bool) : ∀ (w : List Seg) (q : Nat),
    SegsOK ρ bit q w ↔ ∀ p, p < wlen w → cellOK (posV ρ (q + p)) (bit (q + p)) (cellAt w p)
  | [], q => by simp [SegsOK, wlen]
  | (n, c) :: w, q => by
    rw [SegsOK, segsOK_iff ρ bit w (q + n), wlen_cons]
    constructor
    · rintro ⟨h1, h2⟩ p hp
      simp only [cellAt]
      split
      · exact h1 p (by assumption)
      · have := h2 (p - n) (by simp only at hp; omega)
        rwa [show q + n + (p - n) = q + p by omega] at this
    · intro h
      refine ⟨fun j hj => ?_, fun p hp => ?_⟩
      · have := h j (by simp only; omega)
        simpa [cellAt, hj] using this
      · have := h (n + p) (by simp only; omega)
        simp only [cellAt, show ¬ (n + p < n) by omega, if_false, Nat.add_sub_cancel_left] at this
        rwa [show q + n + p = q + (n + p) by omega]

theorem wlen_mergeS : ∀ w : List Seg, wlen (mergeS w) = wlen w
  | [] => rfl
  | (a, x) :: w => by
    have ih := wlen_mergeS w
    unfold mergeS
    cases hm : mergeS w with
    | nil => rw [hm] at ih; rw [wlen_cons, wlen_cons, ← ih]
    | cons p r =>
      obtain ⟨b, y⟩ := p
      rw [hm] at ih
      simp only
      split <;> (simp only [wlen_cons] at ih ⊢; omega)

theorem wlen_units (g : Nat → Cell) : ∀ L : List Nat, wlen (L.map fun j => (1, g j)) = L.length
  | [] => rfl
  | j :: L => by rw [List.map_cons, wlen_cons, wlen_units g L]; simp; omega

theorem cellAt_mergeS : ∀ (w : List Seg) (p : Nat), cellAt (mergeS w) p = cellAt w p
  | [], _ => rfl
  | (a, x) :: w, p => by
    have ih := cellAt_mergeS w
    unfold mergeS
    cases hm : mergeS w with
    | nil =>
      simp only [cellAt]
      split
      · rfl
      · rw [← ih, hm]; rfl
    | cons q r =>
      obtain ⟨b, y⟩ := q
      simp only
      split
      · next hxy =>
        have := Cell.beq_eq x y hxy
        subst this
        simp only [cellAt]
        rw [← ih, hm]
        simp only [cellAt]
        by_cases h1 : p < a
        · rw [if_pos (by omega), if_pos h1]
        · rw [if_neg h1]
          by_cases h2 : p - a < b
          · rw [if_pos (by omega), if_pos h2]
          · rw [if_neg (by omega), if_neg h2, Nat.sub_sub]
      · simp only [cellAt]
        rw [← ih, hm]
        simp only [cellAt]

theorem cellAt_append (u v : List Seg) (p : Nat) :
    cellAt (u ++ v) p = if p < wlen u then cellAt u p else cellAt v (p - wlen u) := by
  induction u generalizing p with
  | nil => simp [wlen]
  | cons s u ih =>
    obtain ⟨n, c⟩ := s
    simp only [List.cons_append, cellAt, wlen_cons, ih]
    by_cases h1 : p < n
    · simp [h1, show p < n + wlen u by omega]
    · by_cases h2 : p - n < wlen u
      · simp [h1, h2, show p < n + wlen u by omega]
      · simp [h1, h2, show ¬ p < n + wlen u by omega, Nat.sub_sub]

theorem cellAt_units (g : Nat → Cell) : ∀ (L : List Nat) (p : Nat) (hp : p < L.length),
    cellAt (L.map fun j => (1, g j)) p = g L[p]
  | [], _, hp => by simp at hp
  | j :: L, p, hp => by
    simp only [List.map_cons, cellAt]
    cases p with
    | zero => simp
    | succ p =>
      rw [if_neg (by omega), show p + 1 - 1 = p by omega, cellAt_units g L p (by simp at hp; omega)]
      simp

/-- The cell of slot position j of a lane l of a template. -/
def slotCell (F : Nat → Form) (rc r l : Nat) (j : Nat) : Cell :=
  if l = 0 then cxor (some (rotF ((63 - r) % 64) (F 0))) (some (.lin 0 (rc.testBit ((127 - j - r) % 64))))
  else some (rotF ((63 - r) % 64) (F l))

def blk (F : Nat → Form) (rc r t s : Nat) : List Seg :=
  if dead t s then [(64, none)] else slotSegs F rc r ((LAYOUT.getD t []).getD s 0)

theorem wlen_blk (F : Nat → Form) (rc r t s : Nat) : wlen (blk F rc r t s) = 64 := by
  unfold blk slotSegs
  split
  · rfl
  · split
    · rw [wlen_mergeS, wlen_units]; simp
    · rfl

theorem cellAt_blk (F : Nat → Form) (rc r t s j : Nat) (hj : j < 64) :
    cellAt (blk F rc r t s) j = if dead t s then none else slotCell F rc r ((LAYOUT.getD t []).getD s 0) j := by
  unfold blk slotSegs slotCell
  split
  · simp [cellAt, hj]
  · split
    · rw [cellAt_mergeS, cellAt_units _ _ j (by simp [hj])]
      simp
    · simp [cellAt, hj]

theorem tmplW_blk (F : Nat → Form) (rc r t : Nat) (ht : t < 7) :
    tmplW F rc r t = mergeS (blk F rc r t 0 ++ blk F rc r t 1 ++ blk F rc r t 2 ++ blk F rc r t 3) := by
  unfold tmplW
  match t, ht with
  | 0, _ | 1, _ | 2, _ | 3, _ | 4, _ | 5, _ | 6, _ => simp [blk, LAYOUT, List.zipIdx, dead]

theorem wlen_tmplW (F : Nat → Form) (rc r t : Nat) (ht : t < 7) : wlen (tmplW F rc r t) = 256 := by
  rw [tmplW_blk F rc r t ht, wlen_mergeS, wlen_append, wlen_append, wlen_append, wlen_blk, wlen_blk, wlen_blk, wlen_blk]

theorem cellAt_tmplW (F : Nat → Form) (rc r t p : Nat) (ht : t < 7) (hp : p < 256) :
    cellAt (tmplW F rc r t) p =
      if dead t (p / 64) then none else slotCell F rc r ((LAYOUT.getD t []).getD (p / 64) 0) (p % 64) := by
  rw [tmplW_blk F rc r t ht, cellAt_mergeS]
  simp only [cellAt_append, wlen_append, wlen_blk]
  rw [← cellAt_blk F rc r t (p / 64) (p % 64) (Nat.mod_lt _ (by decide))]
  by_cases h0 : p < 64
  · rw [if_pos (by omega), if_pos (by omega), if_pos h0, show p / 64 = 0 by omega, Nat.mod_eq_of_lt h0]
  · by_cases h1 : p < 128
    · rw [if_pos (by omega), if_pos (by omega), if_neg h0, show p / 64 = 1 by omega, show p % 64 = p - 64 by omega]
    · by_cases h2 : p < 192
      · rw [if_pos (by omega), if_neg h1, show p / 64 = 2 by omega, show p % 64 = p - (64 + 64) by omega]
      · rw [if_neg (by omega), show p / 64 = 3 by omega, show p % 64 = p - (64 + 64 + 64) by omega]

end MLDSA.KS.Helper.V
