/- SPDX-License-Identifier: MIT
   W4: `derive`, one block at a time, in the bytecode of the 4-way front end: the field and the group loops.
   The words are those of L6c; only the pcs and the paths are new. -/
import W4.Paths
import L6c.Fast

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The stack of the field loop at 3091, for the accepted coefficients A. -/
def stF (j G p pe B st d a128 helper : Nat) (A R : List Nat) : List Nat :=
  24 * j :: m24 G :: p :: pe :: B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: a128 ::
    helper :: (d + 32 * (A.length / 8)) :: 0x34d3 :: R

/-- The stack of the group loop at 2915. -/
def stG (p pe B st d a128 helper : Nat) (A R : List Nat) : List Nat :=
  p :: pe :: B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: a128 ::
    helper :: (d + 32 * (A.length / 8)) :: 0x34d3 :: R

theorem fieldLoop (E : Env3) (K : Imms) (C : W4Code E K)
    (G p pe B st d a128 helper : Nat) (R : List Nat) (rds : Nat) (buf : List Nat)
    (hd : d + 2048 < 2^256) (n : Nat) :
    ∀ (j : Nat) (A : List Nat) (mem : Nat → Nat), j + n = 8 → A.length < 256 → Words mem d A →
      (∀ x, mem x < 256) →
      ((A ++ (restF G j n).filter (· < q)).length < 256 → ∃ mem',
        Run E ⟨3091, stF j G p pe B st d a128 helper A R, mem, rds⟩ buf
          ⟨2915, stG (wadd p 96) pe B st d a128 helper (A ++ (restF G j n).filter (· < q)) R, mem', rds⟩ buf ∧
        Post mem mem' d A (A ++ (restF G j n).filter (· < q))) ∧
      (256 ≤ (A ++ (restF G j n).filter (· < q)).length → ∃ mem',
        Run E ⟨3091, stF j G p pe B st d a128 helper A R, mem, rds⟩ buf ⟨13523, (d + 1024) :: R, mem', rds⟩ buf ∧
        Post mem mem' d A ((A ++ (restF G j n).filter (· < q)).take 256)) := by
  induction n with
  | zero =>
    intro j A mem hj hA hW hb
    simp only [restF, List.filter_nil, List.append_nil]
    refine ⟨fun _ => ⟨mem, ?_, post_refl mem d A hW hb⟩, fun h => absurd h (by omega)⟩
    have s := dFieldOut E K C (24 * j) (m24 G) p
      (pe :: B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: a128 :: helper ::
        (d + 32 * (A.length / 8)) :: 0x34d3 :: R) mem rds buf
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
      · have s := dFieldAcc E K C (24 * j) (m24 G) p pe B st d (32 * (A.length % 8)) (d + 1024)
          (packN 32 (pend A)) (a128 :: helper :: (d + 32 * (A.length / 8)) :: 0x34d3 :: R) mem rds buf
          (by rw [if_pos (by omega)]; decide) (by rw [hfj, if_pos hq']; decide)
          (by rw [wadd_small _ _ (by omega), if_neg (by omega)])
        rw [e24, hfj, wadd_small _ _ (by omega),
          field_val _ _ (pend A) (by rw [pend_length]; omega) (by rw [pend_length]) hlt, ← pend_snoc_lt A _ h7] at s
        have hl1 : (A ++ [cf G j]).length = A.length + 1 := by simp
        obtain ⟨ih1, ih2⟩ := ih (j + 1) (A ++ [cf G j]) mem (by omega) (by omega)
          (words_append_same mem d A _ hW (by rw [hl1]; omega)) hb
        have es : stF (j + 1) G p pe B st d a128 helper (A ++ [cf G j]) R =
            24 * (j + 1) :: m24 G :: p :: pe :: B :: st :: d :: (32 * (A.length % 8) + 32) :: (d + 1024) ::
              packN 32 (pend (A ++ [cf G j])) :: a128 :: helper :: (d + 32 * (A.length / 8)) :: 0x34d3 :: R := by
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
          have s := dFieldEnd E K C (24 * j) (m24 G) p pe B st d (32 * (A.length % 8)) (d + 1024)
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
        · have s := dFieldWord E K C (24 * j) (m24 G) p pe B st d (32 * (A.length % 8)) (d + 1024)
            (packN 32 (pend A)) a128 helper (d + 32 * (A.length / 8)) (0x34d3 :: R) mem rds buf
            (by rw [if_pos (by omega)]; decide) (by rw [hfj, if_pos hq']; decide)
            (by rw [wadd_small _ _ (by omega), if_pos (by omega)]; decide)
            (by rw [wadd_small _ _ (by omega)]; unfold wsub W
                rw [Nat.mod_eq_of_lt (show d + 1024 < 2^256 by omega), Nat.mod_eq_of_lt (by omega)]; omega)
          unfold dFieldWord_mem at s
          rw [hfj, hval, e24, wadd_small _ _ (by omega)] at s
          obtain ⟨ih1, ih2⟩ := ih (j + 1) (A ++ [cf G j]) _ (by omega) (by omega) hW1 hb1
          have es : stF (j + 1) G p pe B st d a128 helper (A ++ [cf G j]) R =
              24 * (j + 1) :: m24 G :: p :: pe :: B :: st :: d :: 0 :: (d + 1024) ::
                0 :: a128 :: helper :: (d + 32 * (A.length / 8) + 32) :: 0x34d3 :: R := by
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
      have s0 := dFieldRej E K C (24 * j) (m24 G)
        (p :: pe :: B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: a128 :: helper ::
          (d + 32 * (A.length / 8)) :: 0x34d3 :: R) mem rds buf
        (by rw [if_pos (by omega)]; decide) (by rw [hfj, if_neg (by unfold q at hq; omega)])
      rw [e24] at s0
      have s : Run E ⟨3091, stF j G p pe B st d a128 helper A R, mem, rds⟩ buf
          ⟨3091, stF (j + 1) G p pe B st d a128 helper A R, mem, rds⟩ buf := by unfold stF; exact s0
      obtain ⟨ih1, ih2⟩ := ih (j + 1) A mem (by omega) hA hW hb
      exact ⟨fun h => let ⟨m', r, P⟩ := ih1 h; ⟨m', run_trans s r, P⟩,
        fun h => let ⟨m', r, P⟩ := ih2 h; ⟨m', run_trans s r, P⟩⟩

/-- The group loop from group g to the end of the block. -/
theorem groupLoop (E : Env3) (K : Imms) (C : W4Code E K)
    (B st d a128 helper : Nat) (R : List Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hS : ∀ i, S i < 2^64) (hst : st + 800 ≤ d) (hd : d + 2048 < 2^256) (n : Nat) :
    ∀ (g : Nat) (A : List Nat) (mem : Nat → Nat), g + n = 7 → A.length < 256 → Words mem d A →
      (∀ x, mem x < 256) → StAt mem st S →
      ((A ++ (groupsF S g n).filter (· < q)).length < 256 → ∃ mem',
        Run E ⟨2915, stG (st + 96 * g) (st + 672) B st d a128 helper A R, mem, rds⟩ buf
          ⟨2915, stG (st + 672) (st + 672) B st d a128 helper (A ++ (groupsF S g n).filter (· < q)) R, mem', rds⟩ buf ∧
        Post mem mem' d A (A ++ (groupsF S g n).filter (· < q))) ∧
      (256 ≤ (A ++ (groupsF S g n).filter (· < q)).length → ∃ mem',
        Run E ⟨2915, stG (st + 96 * g) (st + 672) B st d a128 helper A R, mem, rds⟩ buf
          ⟨13523, (d + 1024) :: R, mem', rds⟩ buf ∧
        Post mem mem' d A ((A ++ (groupsF S g n).filter (· < q)).take 256)) := by
  induction n with
  | zero =>
    intro g A mem hg hA hW hb _
    simp only [groupsF, List.filter_nil, List.append_nil]
    refine ⟨fun _ => ⟨mem, ?_, post_refl mem d A hW hb⟩, fun h => absurd h (by omega)⟩
    rw [show st + 96 * g = st + 672 by omega]
    exact fun m => ⟨m, reach4_refl E _⟩
  | succ n ih =>
    intro g A mem hg hA hW hb hSt
    have hG := grp_mem mem st S hSt hS g (by omega) (by omega)
    have hlt : (if st + 96 * g < st + 672 then 1 else 0) ≠ 0 := by rw [if_pos (by omega)]; decide
    have e96 : wadd (st + 96 * g) 96 = st + 96 * (g + 1) := by rw [wadd_small _ _ (by omega)]; omega
    have hsplit : A ++ (groupsF S g (n + 1)).filter (· < q) =
        (A ++ (restF (grp S g) 0 8).filter (· < q)) ++ (groupsF S (g + 1) n).filter (· < q) := by
      simp only [groupsF, List.filter_append, List.append_assoc]
    rw [hsplit]
    by_cases hall : ∀ t, t < 8 → cf (grp S g) t < q
    · -- no field rejected: one word
      rw [filter_all _ hall]
      have hl8 := restF_length (grp S g)
      have hP : (pend A).length < 8 := by rw [pend_length]; omega
      have hword : wor (wshl (32 * (A.length % 8)) (swar24 (grp S g))) (packN 32 (pend A)) =
          packN 32 (chunk (A ++ restF (grp S g) 0 8) (A.length / 8)) := by
        rw [swar24_eq, ← restF_eq, chunk_join _ _ hl8, ← pend_length, word_join' _ _ hP hl8]
      have hacc : wshr (wsub 256 (32 * (A.length % 8))) (swar24 (grp S g)) =
          packN 32 (pend (A ++ restF (grp S g) 0 8)) := by
        rw [swar24_eq, ← restF_eq, pend_join _ _ hl8, ← pend_length, acc_join _ _ hP hl8]
      have hl1 : (A ++ restF (grp S g) 0 8).length = A.length + 8 := by rw [List.length_append, hl8]
      have hW1 := words_store mem d A _ hW (by rw [hl1]; omega)
      have hb1 := Rec.mstore_lt mem (d + 32 * (A.length / 8)) (packN 32 (chunk (A ++ restF (grp S g) 0 8) (A.length / 8))) hb
      have P1 : Post mem (mstore mem (d + 32 * (A.length / 8)) (packN 32 (chunk (A ++ restF (grp S g) 0 8) (A.length / 8))))
          d A (A ++ restF (grp S g) 0 8) := ⟨hW1, hb1, fun x hx => Rec.mstore_out _ _ _ _ (by omega)⟩
      have hover : (if 0 = wand (wadd (wand (grp S g) 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)
          0x1fff001fff001fff001fff001fff001fff001fff001fff) 0x800000800000800000800000800000800000800000800000
          then 1 else 0) ≠ 0 := by rw [if_pos ((over_test _).2 hall)]; decide
      by_cases hend : A.length / 8 = 31
      · have s := dGroupEnd E K C (st + 96 * g) (st + 672) B st d (32 * (A.length % 8))
          (d + 1024) (packN 32 (pend A)) a128 helper (d + 32 * (A.length / 8)) R mem rds buf hlt
          (by rw [hG]; exact hover) (by rw [wadd_small _ _ (by omega), if_pos (by omega)]; decide)
        unfold dGroupEnd_mem at s
        rw [hG, swo_eq, swo_eq, swar24_fold, hword, wadd_small _ _ (by omega),
          show d + 32 * (A.length / 8) + 32 = d + 1024 by omega] at s
        refine ⟨fun h => absurd h (by rw [List.length_append, hl1]; omega), fun _ => ⟨_, s, ?_⟩⟩
        exact ⟨words_take256 _ d _ _ hW1 (by omega), hb1, P1.frame⟩
      · have s := dGroupOk E K C (st + 96 * g) (st + 672) B st d (32 * (A.length % 8))
          (d + 1024) (packN 32 (pend A)) a128 helper (d + 32 * (A.length / 8)) (0x34d3 :: R) mem rds buf hlt
          (by rw [hG]; exact hover) (by rw [wadd_small _ _ (by omega), if_neg (by omega)])
        unfold dGroupOk_mem at s
        rw [hG, swo_eq, swo_eq, swar24_fold, hword, hacc, wadd_small (d + 32 * (A.length / 8)) _ (by omega), e96] at s
        have hSt1 : StAt (mstore mem (d + 32 * (A.length / 8)) (packN 32 (chunk (A ++ restF (grp S g) 0 8) (A.length / 8))))
            st S := stAt_frame _ _ st S hSt (fun x _ hx => Rec.mstore_out _ _ _ _ (by omega))
        obtain ⟨ih1, ih2⟩ := ih (g + 1) (A ++ restF (grp S g) 0 8) _ (by omega) (by omega) hW1 hb1 hSt1
        have es : stG (st + 96 * (g + 1)) (st + 672) B st d a128 helper (A ++ restF (grp S g) 0 8) R =
            (st + 96 * (g + 1)) :: (st + 672) :: B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) ::
              packN 32 (pend (A ++ restF (grp S g) 0 8)) :: a128 :: helper :: (d + 32 * (A.length / 8) + 32) ::
              0x34d3 :: R := by
          unfold stG; rw [hl1, show (A.length + 8) % 8 = A.length % 8 by omega,
            show d + 32 * ((A.length + 8) / 8) = d + 32 * (A.length / 8) + 32 by omega]
        rw [← es] at s
        refine ⟨fun h => ?_, fun h => ?_⟩
        · obtain ⟨m', r, P⟩ := ih1 h
          exact ⟨m', run_trans s r, post_trans _ _ _ d A _ _ P1 P (by rw [hl1]; omega)⟩
        · obtain ⟨m', r, P⟩ := ih2 h
          exact ⟨m', run_trans s r, post_trans _ _ _ d A _ _ P1 P (by rw [hl1]; omega)⟩
    · -- a field rejected: the field loop
      have hover : (if 0 = wand (wadd (wand (grp S g) 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)
          0x1fff001fff001fff001fff001fff001fff001fff001fff) 0x800000800000800000800000800000800000800000800000
          then 1 else 0) = 0 := by rw [if_neg (fun h => hall ((over_test _).1 h))]
      have s0 := dGroupRej E K C (st + 96 * g) (st + 672)
        (B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: a128 :: helper ::
          (d + 32 * (A.length / 8)) :: 0x34d3 :: R) mem rds buf hlt (by rw [hG]; exact hover)
      rw [hG, show wand (grp S g) 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff = m24 (grp S g) from and_mask24 _] at s0
      have s : Run E ⟨2915, stG (st + 96 * g) (st + 672) B st d a128 helper A R, mem, rds⟩ buf
          ⟨3091, stF 0 (grp S g) (st + 96 * g) (st + 672) B st d a128 helper A R, mem, rds⟩ buf := by
        unfold stF stG; exact s0
      obtain ⟨f1, f2⟩ := fieldLoop E K C (grp S g) (st + 96 * g) (st + 672) B st d a128 helper
        R rds buf hd 8 0 A mem rfl hA hW hb
      rw [e96] at f1
      have hl : A.length ≤ (A ++ (restF (grp S g) 0 8).filter (· < q)).length := by simp
      refine ⟨fun h => ?_, fun h => ?_⟩
      · have h1 : (A ++ (restF (grp S g) 0 8).filter (· < q)).length < 256 := by
          rw [List.length_append] at h; omega
        obtain ⟨m1, r1, P1⟩ := f1 h1
        have hSt1 : StAt m1 st S := stAt_frame _ _ st S hSt (fun x _ hx => P1.frame x (by omega))
        obtain ⟨m2, r2, P2⟩ := (ih (g + 1) _ m1 (by omega) h1 P1.words P1.bytes hSt1).1 h
        exact ⟨m2, run_trans s (run_trans r1 r2), post_trans _ _ _ d A _ _ P1 P2 hl⟩
      · by_cases h1 : (A ++ (restF (grp S g) 0 8).filter (· < q)).length < 256
        · obtain ⟨m1, r1, P1⟩ := f1 h1
          have hSt1 : StAt m1 st S := stAt_frame _ _ st S hSt (fun x _ hx => P1.frame x (by omega))
          obtain ⟨m2, r2, P2⟩ := (ih (g + 1) _ m1 (by omega) h1 P1.words P1.bytes hSt1).2 h
          exact ⟨m2, run_trans s (run_trans r1 r2), post_trans _ _ _ d A _ _ P1 P2 hl⟩
        · obtain ⟨m1, r1, P1⟩ := f2 (by omega)
          refine ⟨m1, run_trans s r1, ?_⟩
          rw [List.take_append_of_le_length (by omega)]
          exact P1

end W4
