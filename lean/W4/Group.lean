/- SPDX-License-Identifier: MIT
   W4: what both paths of a group leave, one block at a time or four states at a time. -/
import W4.CollectRun

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (weave weave_lt X4Perm)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The bytes that a group writes: slots, state and records, the state of the single path, its fill counts and its
    polynomials. All the others are the same. -/
def FrameG (P : Par) (g : Nat) (fs : Nat → Nat) (mem mem' : Nat → Nat) : Prop :=
  ∀ x, ((192 ≤ x ∧ x < 256) ∨ (288 ≤ x ∧ x < P.B) ∨ (P.B + 2528 ≤ x ∧ x < P.B + 2720) ∨ P.B + 3520 ≤ x) →
    (∀ i, i < g → x ≠ P.B + 2528 + fs i) → (∀ i, i < g → x < P.dst (fs i) ∨ P.dst (fs i) + 1024 ≤ x) → mem' x = mem x

theorem frameG_trans (P : Par) (g : Nat) (fs : Nat → Nat) (m0 m1 m2 : Nat → Nat) (h1 : FrameG P g fs m0 m1)
    (h2 : FrameG P g fs m1 m2) : FrameG P g fs m0 m2 := fun x a b c => by rw [h2 x a b c, h1 x a b c]

theorem ginv_group (P : Par) (cd : Nat → UInt8) (H : ParOK P cd) (mt m0 m1 m2 : Nat → Nat) (f0 f g mx : Nat) (fs : Nat → Nat)
    (G : GInv P cd mt f0 m0) (I : CInv P cd f0 f g mx fs m1) (h01 : ∀ x, ((192 ≤ x ∧ x < 224) ∨ P.B + 2528 ≤ x) → m1 x = m0 x)
    (hb : ∀ x, m2 x < 256) (F : FrameG P g fs m1 m2) (hw : ∀ i, i < g → Words m2 (P.dst (fs i)) (P.acc cd (fs i)))
    (hfl : ∀ i, i < g → m2 (P.B + 2528 + fs i) = (P.acc cd (fs i)).length / 8) : GInv P cd mt f m2 := by
  have hB0 := H.B0
  have hn := H.nA
  have hf := I.hf
  have ds : ∀ i, i < g → fs i < 56 := fun i hi => by have := (I.rng i hi).2.1; omega
  have fw : ∀ x, ((192 ≤ x ∧ x < 256) ∨ (288 ≤ x ∧ x < P.B)) → m2 x = m1 x := fun x hx =>
    F x (by omega) (fun i hi => by omega) (fun i hi => by unfold Par.dst; omega)
  have fh : ∀ x, ((P.B + 2592 ≤ x ∧ x < P.B + 2720) ∨ (P.B + 3520 ≤ x ∧ x < P.B + 4512)) → m2 x = m0 x := fun x hx => by
    rw [F x (by omega) (fun i hi => by have := ds i hi; omega) (fun i hi => by unfold Par.dst; omega), h01 x (by omega)]
  -- a polynomial of an earlier group
  have fo : ∀ i, i < f → i < f0 → ∀ j, j < g → fs j ≠ i := fun i _ h0 j hj => by have := (I.rng j hj).1; omega
  refine ⟨hb, ?_, ?_, ?_, ?_, ?_, ?_, ?_, ?_⟩
  · rw [Rec.wordAt_congr m2 m1 _ (fun j hj => fw _ (by omega))]; exact I.spk
  · rw [Rec.wordAt_congr m2 m1 _ (fun j hj => fw _ (by omega))]; exact I.sf
  · rw [Rec.wordAt_congr m2 m1 _ (fun j hj => fw _ (by omega))]; exact I.sB
  · exact stAt_frame _ _ _ _ G.tpl (fun x h1 h2 => fh x (by omega))
  · intro i hi
    rw [Rec.wordAt_congr m2 m0 _ (fun j hj => fh _ (by omega))]; exact G.rho i hi
  · intro i hi hm
    by_cases h : i < f0
    · refine words_frame2 m0 m2 _ _ (G.words i h hm) (fun x h1 h2 => ?_)
      have hl : (P.acc cd i).length ≤ 256 := accOf_length _ _
      rw [F x (by unfold Par.dst at h1; omega) (fun j hj => by have := ds j hj; unfold Par.dst at h1; omega)
        (fun j hj => by have := (I.rng j hj).1; unfold Par.dst at h1 h2 ⊢; omega), h01 x (by unfold Par.dst at h1; omega)]
    · obtain ⟨j, hj, e⟩ := I.cov i (by omega) hi hm
      rw [← e]; exact hw j hj
  · intro i hi hm
    by_cases h : i < f0
    · rw [F _ (by omega) (fun j hj => by have := (I.rng j hj).1; omega) (fun j hj => by unfold Par.dst; omega),
        h01 _ (by omega)]
      exact G.fill i h hm
    · obtain ⟨j, hj, e⟩ := I.cov i (by omega) hi hm
      rw [← e]; exact hfl j hj
  · intro x hx
    unfold Par.pk at hx
    have hb' : ∀ i, i < g → fs i < P.nA := fun i hi => by have := (I.rng i hi).2.1; omega
    rw [F x (by omega) (fun j hj => by have := ds j hj; omega) (fun j hj => by have := hb' j hj; unfold Par.dst; omega),
      h01 x (by omega)]
    exact G.frame x (by unfold Par.pk; omega)

/-- The full words of a polynomial, from its two ends. -/
theorem fill_val (d n : Nat) (hd : d + 1024 < 2^256) (hn : n ≤ 32) : wshr 5 (wsub (d + 32 * n) d) % 256 = n := by
  have e : wsub (d + 32 * n) d = 32 * n := by
    unfold wsub W
    rw [show d + 32 * n + (2^256 - d % 2^256) = 32 * n + 2^256 by rw [Nat.mod_eq_of_lt (by omega)]; omega,
      Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]
  rw [e]; unfold wshr; rw [if_pos (by decide)]; omega

theorem byte_write (mem : Nat → Nat) (a v x : Nat) : writeMem mem a [v] x = if x = a then v else mem x := by
  by_cases h : x = a
  · subst h; rw [Q.wm_in _ _ _ _ (Nat.le_refl _) (by simp), if_pos rfl, Nat.sub_self]; rfl
  · rw [Q.wm_out _ _ _ _ (by simp only [List.length_singleton]; omega), if_neg h]

end W4
