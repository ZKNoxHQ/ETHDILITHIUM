/- SPDX-License-Identifier: MIT
   L6c: the field loop of derive (2962): the fields j .. 7 of a group, one at a time, after a group
   with a rejected field. -/
import L6c.Words
import L6c.DPaths
set_option autoImplicit false
namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem m24_field (G j : Nat) (hj : j < 8) : wand (wshr (24 * j) (m24 G)) 0x7fffff = cf G j := by
  have b0 := cf_lt G 0; have b1 := cf_lt G 1; have b2 := cf_lt G 2; have b3 := cf_lt G 3
  have b4 := cf_lt G 4; have b5 := cf_lt G 5; have b6 := cf_lt G 6; have b7 := cf_lt G 7
  unfold wand wshr
  rw [if_pos (by omega), show (0x7fffff : Nat) = 2^23 - 1 by decide, land_low]
  match j, hj with
  | 0, _ =>
    unfold m24
    generalize cf G 0 = f0 at *
    generalize cf G 1 = f1 at *
    generalize cf G 2 = f2 at *
    generalize cf G 3 = f3 at *
    generalize cf G 4 = f4 at *
    generalize cf G 5 = f5 at *
    generalize cf G 6 = f6 at *
    generalize cf G 7 = f7 at *
    simp only [Nat.reducePow, Nat.reduceMul] at *; omega
  | 1, _ =>
    unfold m24
    generalize cf G 0 = f0 at *
    generalize cf G 1 = f1 at *
    generalize cf G 2 = f2 at *
    generalize cf G 3 = f3 at *
    generalize cf G 4 = f4 at *
    generalize cf G 5 = f5 at *
    generalize cf G 6 = f6 at *
    generalize cf G 7 = f7 at *
    simp only [Nat.reducePow, Nat.reduceMul] at *; omega
  | 2, _ =>
    unfold m24
    generalize cf G 0 = f0 at *
    generalize cf G 1 = f1 at *
    generalize cf G 2 = f2 at *
    generalize cf G 3 = f3 at *
    generalize cf G 4 = f4 at *
    generalize cf G 5 = f5 at *
    generalize cf G 6 = f6 at *
    generalize cf G 7 = f7 at *
    simp only [Nat.reducePow, Nat.reduceMul] at *; omega
  | 3, _ =>
    unfold m24
    generalize cf G 0 = f0 at *
    generalize cf G 1 = f1 at *
    generalize cf G 2 = f2 at *
    generalize cf G 3 = f3 at *
    generalize cf G 4 = f4 at *
    generalize cf G 5 = f5 at *
    generalize cf G 6 = f6 at *
    generalize cf G 7 = f7 at *
    simp only [Nat.reducePow, Nat.reduceMul] at *; omega
  | 4, _ =>
    unfold m24
    generalize cf G 0 = f0 at *
    generalize cf G 1 = f1 at *
    generalize cf G 2 = f2 at *
    generalize cf G 3 = f3 at *
    generalize cf G 4 = f4 at *
    generalize cf G 5 = f5 at *
    generalize cf G 6 = f6 at *
    generalize cf G 7 = f7 at *
    simp only [Nat.reducePow, Nat.reduceMul] at *; omega
  | 5, _ =>
    unfold m24
    generalize cf G 0 = f0 at *
    generalize cf G 1 = f1 at *
    generalize cf G 2 = f2 at *
    generalize cf G 3 = f3 at *
    generalize cf G 4 = f4 at *
    generalize cf G 5 = f5 at *
    generalize cf G 6 = f6 at *
    generalize cf G 7 = f7 at *
    simp only [Nat.reducePow, Nat.reduceMul] at *; omega
  | 6, _ =>
    unfold m24
    generalize cf G 0 = f0 at *
    generalize cf G 1 = f1 at *
    generalize cf G 2 = f2 at *
    generalize cf G 3 = f3 at *
    generalize cf G 4 = f4 at *
    generalize cf G 5 = f5 at *
    generalize cf G 6 = f6 at *
    generalize cf G 7 = f7 at *
    simp only [Nat.reducePow, Nat.reduceMul] at *; omega
  | 7, _ =>
    unfold m24
    generalize cf G 0 = f0 at *
    generalize cf G 1 = f1 at *
    generalize cf G 2 = f2 at *
    generalize cf G 3 = f3 at *
    generalize cf G 4 = f4 at *
    generalize cf G 5 = f5 at *
    generalize cf G 6 = f6 at *
    generalize cf G 7 = f7 at *
    simp only [Nat.reducePow, Nat.reduceMul] at *; omega

theorem wadd_small (a b : Nat) (h : a + b < 2^256) : wadd a b = a + b := by
  unfold wadd W; exact Nat.mod_eq_of_lt h

/-- Fields j .. j + n - 1 of a group. -/
def restF (G : Nat) : Nat → Nat → List Nat
  | _, 0 => []
  | j, n + 1 => cf G j :: restF G (j + 1) n

/-- The stack of the field loop at 2962, for the accepted coefficients A. -/
def stF (j G p pe B st d a128 helper : Nat) (A R : List Nat) : List Nat :=
  24 * j :: m24 G :: p :: pe :: B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: a128 ::
    helper :: (d + 32 * (A.length / 8)) :: 0x162c :: R

/-- The stack of the group loop at 2786. -/
def stG (p pe B st d a128 helper : Nat) (A R : List Nat) : List Nat :=
  p :: pe :: B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: a128 ::
    helper :: (d + 32 * (A.length / 8)) :: 0x162c :: R

/-- What a run of derive leaves in memory: the words of A', bytes, and nothing changed below the words
    of A or above the polynomial. -/
structure Post (mem mem' : Nat → Nat) (d : Nat) (A A' : List Nat) : Prop where
  words : Words mem' d A'
  bytes : ∀ x, mem' x < 256
  frame : ∀ x, x < d + 32 * (A.length / 8) ∨ d + 1024 ≤ x → mem' x = mem x

theorem post_refl (mem : Nat → Nat) (d : Nat) (A : List Nat) (hW : Words mem d A) (hb : ∀ x, mem x < 256) :
    Post mem mem d A A := ⟨hW, hb, fun _ _ => rfl⟩

theorem post_trans (m0 m1 m2 : Nat → Nat) (d : Nat) (A A1 A2 : List Nat) (h1 : Post m0 m1 d A A1)
    (h2 : Post m1 m2 d A1 A2) (hl : A.length ≤ A1.length) : Post m0 m2 d A A2 :=
  ⟨h2.words, h2.bytes, fun x hx => by
    rw [h2.frame x (by
      rcases hx with hx | hx
      · left; have : A.length / 8 ≤ A1.length / 8 := Nat.div_le_div_right hl; omega
      · right; exact hx), h1.frame x hx]⟩

theorem field_val (f s : Nat) (P : List Nat) (hP : P.length < 8) (hs : s = 32 * P.length) (hf : f < 2^23) :
    wor (wshl s f) (packN 32 P) = packN 32 (P ++ [f]) := by
  subst hs; exact acc_snoc P f hP hf

theorem fieldLoop (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (G p pe B st d a128 helper : Nat) (R : List Nat) (rds : Nat) (buf : List Nat)
    (hd : d + 2048 < 2^256) (n : Nat) :
    ∀ (j : Nat) (A : List Nat) (mem : Nat → Nat), j + n = 8 → A.length < 256 → Words mem d A →
      (∀ x, mem x < 256) →
      ((A ++ (restF G j n).filter (· < q)).length < 256 → ∃ mem',
        Run E ⟨2962, stF j G p pe B st d a128 helper A R, mem, rds⟩ buf
          ⟨2786, stG (wadd p 96) pe B st d a128 helper (A ++ (restF G j n).filter (· < q)) R, mem', rds⟩ buf ∧
        Post mem mem' d A (A ++ (restF G j n).filter (· < q))) ∧
      (256 ≤ (A ++ (restF G j n).filter (· < q)).length → ∃ mem',
        Run E ⟨2962, stF j G p pe B st d a128 helper A R, mem, rds⟩ buf ⟨5676, (d + 1024) :: R, mem', rds⟩ buf ∧
        Post mem mem' d A ((A ++ (restF G j n).filter (· < q)).take 256)) := by
  induction n with
  | zero =>
    intro j A mem hj hA hW hb
    simp only [restF, List.filter_nil, List.append_nil]
    refine ⟨fun _ => ⟨mem, ?_, post_refl mem d A hW hb⟩, fun h => absurd h (by omega)⟩
    have s := dFieldExit E v44 v65 v87 h44 h65 h87 C (24 * j) (m24 G) p
      (pe :: B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: a128 :: helper ::
        (d + 32 * (A.length / 8)) :: 0x162c :: R) mem rds buf
      (by rw [if_neg (by omega)])
    unfold stF stG; exact s
  | succ n ih =>
    intro j A mem hj hA hW hb
    have hfj := m24_field G j (by omega)
    have hlt := cf_lt G j
    have e24 : wadd 24 (24 * j) = 24 * (j + 1) := by rw [wadd_small _ _ (by omega)]; omega
    by_cases hq : cf G j < q
    · -- accepted
      have hfl : (A ++ (restF G j (n + 1)).filter (· < q)) = (A ++ [cf G j]) ++ (restF G (j + 1) n).filter (· < q) := by
        simp only [restF, List.filter_cons, decide_eq_true hq, if_true, List.append_assoc, List.singleton_append]
      rw [hfl]
      have hq' : cf G j < 0x7fe001 := by unfold q at hq; exact hq
      by_cases h7 : A.length % 8 < 7
      · have s := dFieldAcc E v44 v65 v87 h44 h65 h87 C (24 * j) (m24 G) p pe B st d (32 * (A.length % 8)) (d + 1024)
          (packN 32 (pend A)) (a128 :: helper :: (d + 32 * (A.length / 8)) :: 0x162c :: R) mem rds buf
          (by rw [if_pos (by omega)]; decide) (by rw [hfj, if_pos hq']; decide)
          (by rw [wadd_small _ _ (by omega), if_neg (by omega)])
        rw [e24, hfj, wadd_small _ _ (by omega),
          field_val _ _ (pend A) (by rw [pend_length]; omega) (by rw [pend_length]) hlt, ← pend_snoc_lt A _ h7] at s
        have hl1 : (A ++ [cf G j]).length = A.length + 1 := by simp
        obtain ⟨ih1, ih2⟩ := ih (j + 1) (A ++ [cf G j]) mem (by omega) (by omega)
          (words_append_same mem d A _ hW (by rw [hl1]; omega)) hb
        have es : stF (j + 1) G p pe B st d a128 helper (A ++ [cf G j]) R =
            24 * (j + 1) :: m24 G :: p :: pe :: B :: st :: d :: (32 * (A.length % 8) + 32) :: (d + 1024) ::
              packN 32 (pend (A ++ [cf G j])) :: a128 :: helper :: (d + 32 * (A.length / 8)) :: 0x162c :: R := by
          unfold stF; rw [hl1, show 32 * ((A.length + 1) % 8) = 32 * (A.length % 8) + 32 by omega,
            show (A.length + 1) / 8 = A.length / 8 by omega]
        rw [← es] at s
        refine ⟨fun h => ?_, fun h => ?_⟩
        · obtain ⟨m', r, P⟩ := ih1 h
          exact ⟨m', run_trans s r, post_trans _ _ _ d A _ _ (post_refl mem d A hW hb |> fun _ =>
            ⟨words_append_same mem d A _ hW (by rw [hl1]; omega), hb, fun _ _ => rfl⟩) P (by rw [hl1]; omega)⟩
        · obtain ⟨m', r, P⟩ := ih2 h
          exact ⟨m', run_trans s r, post_trans _ _ _ d A _ _
            ⟨words_append_same mem d A _ hW (by rw [hl1]; omega), hb, fun _ _ => rfl⟩ P (by rw [hl1]; omega)⟩
      · have h7' : A.length % 8 = 7 := by omega
        have hl1 : (A ++ [cf G j]).length = A.length + 1 := by simp
        have hval := field_val (cf G j) (32 * (A.length % 8)) (pend A) (by rw [pend_length]; omega) (by rw [pend_length]) hlt
        rw [← chunk_snoc_full A _ h7'] at hval
        have hW1 := words_store mem d A [cf G j] hW (by rw [hl1]; omega)
        have hb1 : ∀ x, mstore mem (d + 32 * (A.length / 8)) (packN 32 (chunk (A ++ [cf G j]) (A.length / 8))) x < 256 :=
          Rec.mstore_lt _ _ _ hb
        have P1 : Post mem (mstore mem (d + 32 * (A.length / 8)) (packN 32 (chunk (A ++ [cf G j]) (A.length / 8))))
            d A (A ++ [cf G j]) := ⟨hW1, hb1, fun x hx => Rec.mstore_out _ _ _ _ (by omega)⟩
        by_cases hend : A.length = 255
        · -- the last coefficient
          have s := dFieldEnd E v44 v65 v87 h44 h65 h87 C (24 * j) (m24 G) p pe B st d (32 * (A.length % 8)) (d + 1024)
            (packN 32 (pend A)) a128 helper (d + 32 * (A.length / 8)) R mem rds buf
            (by rw [if_pos (by omega)]; decide) (by rw [hfj, if_pos hq']; decide)
            (by rw [wadd_small _ _ (by omega), if_pos (by omega)]; decide)
            (by rw [wadd_small _ _ (by omega)]; unfold wsub W
                rw [Nat.mod_eq_of_lt (show d + 1024 < 2^256 by omega),
                  show d + 32 * (A.length / 8) + 32 + (2^256 - (d + 1024)) = 2^256 by omega, Nat.mod_self])
          unfold dFieldEnd_mem at s
          rw [hfj, hval, wadd_small _ _ (by omega), show d + 32 * (A.length / 8) + 32 = d + 1024 by omega] at s
          refine ⟨fun h => absurd h (by simp only [List.length_append, List.length_singleton] at h ⊢; omega), fun _ => ⟨_, s, ?_⟩⟩
          rw [List.take_append_of_le_length (by omega), List.take_of_length_le (by omega)]
          exact P1
        · have s := dFieldWord E v44 v65 v87 h44 h65 h87 C (24 * j) (m24 G) p pe B st d (32 * (A.length % 8)) (d + 1024)
            (packN 32 (pend A)) a128 helper (d + 32 * (A.length / 8)) (0x162c :: R) mem rds buf
            (by rw [if_pos (by omega)]; decide) (by rw [hfj, if_pos hq']; decide)
            (by rw [wadd_small _ _ (by omega), if_pos (by omega)]; decide)
            (by rw [wadd_small _ _ (by omega)]; unfold wsub W
                rw [Nat.mod_eq_of_lt (show d + 1024 < 2^256 by omega), Nat.mod_eq_of_lt (by omega)]; omega)
          unfold dFieldWord_mem at s
          rw [hfj, hval, e24, wadd_small _ _ (by omega)] at s
          obtain ⟨ih1, ih2⟩ := ih (j + 1) (A ++ [cf G j]) _ (by omega) (by omega) hW1 hb1
          have es : stF (j + 1) G p pe B st d a128 helper (A ++ [cf G j]) R =
              24 * (j + 1) :: m24 G :: p :: pe :: B :: st :: d :: 0 :: (d + 1024) ::
                0 :: a128 :: helper :: (d + 32 * (A.length / 8) + 32) :: 0x162c :: R := by
            unfold stF; rw [hl1, pend_snoc_full A _ h7', show 32 * ((A.length + 1) % 8) = 0 by omega,
              show d + 32 * ((A.length + 1) / 8) = d + 32 * (A.length / 8) + 32 by omega]; rfl
          rw [← es] at s
          refine ⟨fun h => ?_, fun h => ?_⟩
          · obtain ⟨m', r, P⟩ := ih1 h
            exact ⟨m', run_trans s r, post_trans _ _ _ d A _ _ P1 P (by rw [hl1]; omega)⟩
          · obtain ⟨m', r, P⟩ := ih2 h
            exact ⟨m', run_trans s r, post_trans _ _ _ d A _ _ P1 P (by rw [hl1]; omega)⟩
    · -- rejected
      have hfl : (restF G j (n + 1)).filter (· < q) = (restF G (j + 1) n).filter (· < q) := by
        simp only [restF, List.filter_cons, decide_eq_false hq]; rfl
      rw [hfl]
      have s0 := dFieldRej E v44 v65 v87 h44 h65 h87 C (24 * j) (m24 G)
        (p :: pe :: B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: a128 :: helper ::
          (d + 32 * (A.length / 8)) :: 0x162c :: R) mem rds buf
        (by rw [if_pos (by omega)]; decide) (by rw [hfj, if_neg (by unfold q at hq; omega)])
      rw [e24] at s0
      have s : Run E ⟨2962, stF j G p pe B st d a128 helper A R, mem, rds⟩ buf
          ⟨2962, stF (j + 1) G p pe B st d a128 helper A R, mem, rds⟩ buf := by unfold stF; exact s0
      obtain ⟨ih1, ih2⟩ := ih (j + 1) A mem (by omega) hA hW hb
      exact ⟨fun h => let ⟨m', r, P⟩ := ih1 h; ⟨m', run_trans s r, P⟩,
        fun h => let ⟨m', r, P⟩ := ih2 h; ⟨m', run_trans s r, P⟩⟩

end L6c
