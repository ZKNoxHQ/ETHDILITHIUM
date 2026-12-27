/- SPDX-License-Identifier: MIT
   Meaning of run lists: the cell of a run at absolute position p is read under `posV ρ p`. -/
import MLDSA.KS.Helper.Sem

namespace MLDSA.KS.Helper

def posV (ρ : Nat → Bool) (p : Nat) : Nat → Bool := rotV (64 - p % 64) ρ

/-- The runs w, from position q on, describe the bits `bit`. -/
def SegsOK (ρ : Nat → Bool) (bit : Nat → Bool) : Nat → List Seg → Prop
  | _, [] => True
  | q, (n, c) :: w => (∀ j, j < n → cellOK (posV ρ (q + j)) (bit (q + j)) c) ∧ SegsOK ρ bit (q + n) w

theorem wlen_cons (a : Seg) (w : List Seg) : wlen (a :: w) = a.1 + wlen w := by simp [wlen]
theorem wlen_append (u v : List Seg) : wlen (u ++ v) = wlen u + wlen v := by simp [wlen]

theorem segsOK_append (ρ : Nat → Bool) (bit : Nat → Bool) :
    ∀ (u v : List Seg) (q : Nat), SegsOK ρ bit q (u ++ v) ↔ SegsOK ρ bit q u ∧ SegsOK ρ bit (q + wlen u) v
  | [], v, q => by simp [SegsOK, wlen]
  | (n, c) :: u, v, q => by
    simp only [List.cons_append, SegsOK, segsOK_append ρ bit u v (q + n), wlen_cons, Nat.add_assoc, and_assoc]

theorem segsOK_congr (ρ : Nat → Bool) (bit bit' : Nat → Bool) :
    ∀ (w : List Seg) (q : Nat), (∀ i, i < wlen w → bit' (q + i) = bit (q + i)) → SegsOK ρ bit q w → SegsOK ρ bit' q w
  | [], _, _, _ => trivial
  | (n, c) :: w, q, hb, ⟨h1, h2⟩ => by
    refine ⟨fun j hj => ?_, segsOK_congr ρ bit bit' w (q + n) (fun i hi => ?_) h2⟩
    · rw [hb j (by rw [wlen_cons]; simp only; omega)]; exact h1 j hj
    · have := hb (n + i) (by rw [wlen_cons]; simp only; omega)
      rw [← Nat.add_assoc] at this; exact this

theorem mergeS_ok (ρ : Nat → Bool) (bit : Nat → Bool) :
    ∀ (w : List Seg) (q : Nat), SegsOK ρ bit q w → SegsOK ρ bit q (mergeS w) ∧ wlen (mergeS w) = wlen w
  | [], _, _ => ⟨trivial, rfl⟩
  | (a, x) :: w, q, ⟨h1, h2⟩ => by
    obtain ⟨ih1, ih2⟩ := mergeS_ok ρ bit w (q + a) h2
    unfold mergeS
    cases hm : mergeS w with
    | nil =>
      rw [hm] at ih1 ih2
      refine ⟨⟨h1, trivial⟩, ?_⟩
      rw [wlen_cons, wlen_cons, ← ih2]
    | cons p r =>
      obtain ⟨b, y⟩ := p
      rw [hm] at ih1 ih2
      obtain ⟨g1, g2⟩ := ih1
      simp only
      split
      · rename_i hxy
        have e := Cell.beq_eq x y hxy
        subst e
        refine ⟨⟨fun j hj => ?_, by rw [← Nat.add_assoc]; exact g2⟩, ?_⟩
        · by_cases hja : j < a
          · exact h1 j hja
          · have := g1 (j - a) (by omega)
            rw [show q + a + (j - a) = q + j by omega] at this; exact this
        · rw [wlen_cons, wlen_cons, ← ih2, wlen_cons]; simp only; omega
      · exact ⟨⟨h1, g1, g2⟩, by rw [wlen_cons, wlen_cons, wlen_cons, ← ih2, wlen_cons]⟩

theorem zipS_ok (ρ : Nat → Bool) (f : Cell → Cell → Cell) (g : Bool → Bool → Bool)
    (hf : ∀ σ a b x y, cellOK σ a x → cellOK σ b y → cellOK σ (g a b) (f x y)) (ba bb : Nat → Bool) :
    ∀ (n : Nat) (u v : List Seg) (q : Nat), SegsOK ρ ba q u → SegsOK ρ bb q v →
      SegsOK ρ (fun p => g (ba p) (bb p)) q (zipS f n u v)
  | 0, _, _, _, _, _ => trivial
  | _ + 1, [], _, _, _, _ => trivial
  | _ + 1, _ :: _, [], _, _, _ => trivial
  | n + 1, (a, x) :: u, (b, y) :: v, q, ⟨hx1, hx2⟩, ⟨hy1, hy2⟩ => by
    unfold zipS
    split
    · rename_i hab
      subst hab
      exact ⟨fun j hj => hf _ _ _ _ _ (hx1 j hj) (hy1 j hj), zipS_ok ρ f g hf ba bb n u v (q + a) hx2 hy2⟩
    · split
      · rename_i _ hlt
        refine ⟨fun j hj => hf _ _ _ _ _ (hx1 j hj) (hy1 j (by omega)), ?_⟩
        refine zipS_ok ρ f g hf ba bb n u ((b - a, y) :: v) (q + a) hx2 ⟨fun j hj => ?_, ?_⟩
        · have := hy1 (a + j) (by omega); rw [← Nat.add_assoc] at this; exact this
        · rw [show q + a + (b - a) = q + b by omega]; exact hy2
      · rename_i hne hlt
        refine ⟨fun j hj => hf _ _ _ _ _ (hx1 j (by omega)) (hy1 j hj), ?_⟩
        refine zipS_ok ρ f g hf ba bb n ((a - b, x) :: u) v (q + b) ⟨fun j hj => ?_, ?_⟩ hy2
        · have := hx1 (b + j) (by omega); rw [← Nat.add_assoc] at this; exact this
        · rw [show q + b + (a - b) = q + a by omega]; exact hx2

theorem map_ok (ρ : Nat → Bool) (f : Cell → Cell) (g : Bool → Bool)
    (hf : ∀ σ a x, cellOK σ a x → cellOK σ (g a) (f x)) (ba : Nat → Bool) :
    ∀ (u : List Seg) (q : Nat), SegsOK ρ ba q u →
      SegsOK ρ (fun p => g (ba p)) q (u.map fun (n, c) => (n, f c)) ∧ wlen (u.map fun (n, c) => (n, f c)) = wlen u
  | [], _, _ => ⟨trivial, rfl⟩
  | (n, c) :: u, q, ⟨h1, h2⟩ => by
    obtain ⟨i1, i2⟩ := map_ok ρ f g hf ba u (q + n) h2
    exact ⟨⟨fun j hj => hf _ _ _ (h1 j hj), i1⟩, by simp only [List.map_cons, wlen_cons]; rw [i2]⟩

theorem takeS_ok (ρ : Nat → Bool) (bit : Nat → Bool) :
    ∀ (w : List Seg) (n q : Nat), SegsOK ρ bit q w → SegsOK ρ bit q (takeS n w) ∧ wlen (takeS n w) = min n (wlen w)
  | [], n, q, _ => ⟨trivial, by simp [takeS, wlen]⟩
  | (a, x) :: w, n, q, ⟨h1, h2⟩ => by
    unfold takeS
    split
    · exact ⟨trivial, by simp [wlen]; omega⟩
    · split
      · exact ⟨⟨fun j hj => h1 j (by omega), trivial⟩, by simp [wlen_cons, wlen]; omega⟩
      · obtain ⟨i1, i2⟩ := takeS_ok ρ bit w (n - a) (q + a) h2
        exact ⟨⟨h1, i1⟩, by rw [wlen_cons, wlen_cons, i2]; simp only; omega⟩

theorem dropS_ok (ρ : Nat → Bool) (bit : Nat → Bool) :
    ∀ (w : List Seg) (n q : Nat), SegsOK ρ bit q w → n ≤ wlen w →
      SegsOK ρ bit (q + n) (dropS n w) ∧ wlen (dropS n w) = wlen w - n
  | [], n, q, _, h => ⟨trivial, by simp [dropS, wlen]⟩
  | (a, x) :: w, n, q, ⟨h1, h2⟩, hn => by
    unfold dropS
    split
    · rename_i h0; subst h0; exact ⟨⟨h1, h2⟩, by simp⟩
    · split
      · refine ⟨⟨fun j hj => ?_, ?_⟩, by rw [wlen_cons, wlen_cons]; simp only; omega⟩
        · have := h1 (n + j) (by omega); rw [← Nat.add_assoc] at this; exact this
        · rw [show q + n + (a - n) = q + a by omega]; exact h2
      · rw [wlen_cons] at hn
        obtain ⟨i1, i2⟩ := dropS_ok ρ bit w (n - a) (q + a) h2 (by simp only at hn; omega)
        refine ⟨by rw [show q + n = q + a + (n - a) by omega]; exact i1, ?_⟩
        rw [i2, wlen_cons]; simp only; omega

theorem posV_rot (ρ : Nat → Bool) (e p p' : Nat) (h : (p + e) % 64 = p' % 64) :
    rotV e (posV ρ p') = posV ρ p := by
  unfold posV
  rw [rotV_rotV, ← rotV_mod, ← rotV_mod (64 - p % 64)]
  congr 1
  omega

theorem rotW_ok (ρ : Nat → Bool) (bit bit' : Nat → Bool) (e : Nat) :
    ∀ (w : List Seg) (q q' : Nat), (q + e) % 64 = q' % 64 → (∀ i, i < wlen w → bit' (q' + i) = bit (q + i)) →
      SegsOK ρ bit q w → SegsOK ρ bit' q' (rotW e w) ∧ wlen (rotW e w) = wlen w := by
  intro w
  unfold rotW
  split
  · rename_i he
    induction w with
    | nil => intro _ _ _ _ _; exact ⟨trivial, rfl⟩
    | cons s w ih =>
      obtain ⟨n, c⟩ := s
      intro q q' hq hb ⟨h1, h2⟩
      refine ⟨⟨fun j hj => ?_, (ih (q + n) (q' + n) (by omega) (fun i hi => ?_) h2).1⟩, rfl⟩
      · rw [hb j (by rw [wlen_cons]; simp only; omega)]
        have := h1 j hj
        rw [← posV_rot ρ 0 (q + j) (q' + j) (by omega), rotV_zero] at this; exact this
      · have := hb (n + i) (by rw [wlen_cons]; simp only; omega)
        rw [← Nat.add_assoc, ← Nat.add_assoc] at this; exact this
  · induction w with
    | nil => intro _ _ _ _ _; exact ⟨trivial, rfl⟩
    | cons s w ih =>
      obtain ⟨n, c⟩ := s
      intro q q' hq hb ⟨h1, h2⟩
      obtain ⟨i1, i2⟩ := ih (q + n) (q' + n) (by omega) (fun i hi => by
        have := hb (n + i) (by rw [wlen_cons]; simp only; omega)
        rw [← Nat.add_assoc, ← Nat.add_assoc] at this; exact this) h2
      refine ⟨⟨fun j hj => ?_, i1⟩, by simp only [List.map_cons, wlen_cons]; rw [← i2]⟩
      rw [hb j (by rw [wlen_cons]; simp only; omega), cellOK_rotC, posV_rot ρ e (q + j) (q' + j) (by omega)]
      exact h1 j hj

end MLDSA.KS.Helper
