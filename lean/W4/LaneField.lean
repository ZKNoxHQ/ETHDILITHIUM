/- SPDX-License-Identifier: MIT
   W4: `parseLane` (4754), the fields of one lane of the 4-way rate, taken into the polynomial of its record. The loops
   are those of `derive` (W4/DField.lean) with the reads of the rate in 64-bit fields and the state in the record. -/
import W4.LaneRd

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The stack of the field loop at 4970, for the accepted coefficients A. -/
def stLF (j G p pe sh r d : Nat) (A R : List Nat) : List Nat :=
  24 * j :: m24 G :: p :: sh :: (d + 1024) :: pe :: r :: (d + 32 * (A.length / 8)) :: (r + 64) :: packN 32 (pend A) ::
    (r + 96) :: 32 * (A.length % 8) :: 0x3451 :: R

/-- The stack of the group loop at 4811. -/
def stLG (p pe sh r d : Nat) (A R : List Nat) : List Nat :=
  p :: sh :: (d + 1024) :: pe :: r :: (d + 32 * (A.length / 8)) :: (r + 64) :: packN 32 (pend A) ::
    (r + 96) :: 32 * (A.length % 8) :: 0x3451 :: R

theorem laneFieldLoop (E : Env3) (K : Imms) (C : W4Code E K)
    (G p pe sh r d : Nat) (R : List Nat) (rds : Nat) (buf : List Nat)
    (hd : d + 2048 < 2^256) (n : Nat) :
    ∀ (j : Nat) (A : List Nat) (mem : Nat → Nat), j + n = 8 → A.length < 256 → Words mem d A →
      (∀ x, mem x < 256) →
      ((A ++ (restF G j n).filter (· < q)).length < 256 → ∃ mem',
        Run E ⟨4970, stLF j G p pe sh r d A R, mem, rds⟩ buf
          ⟨4811, stLG (wadd p 96) pe sh r d (A ++ (restF G j n).filter (· < q)) R, mem', rds⟩ buf ∧
        Post mem mem' d A (A ++ (restF G j n).filter (· < q))) ∧
      (256 ≤ (A ++ (restF G j n).filter (· < q)).length → ∃ mem',
        Run E ⟨4970, stLF j G p pe sh r d A R, mem, rds⟩ buf ⟨13393, R, mstore mem' r (d + 1024), rds⟩ buf ∧
        Post mem mem' d A ((A ++ (restF G j n).filter (· < q)).take 256)) := by
  induction n with
  | zero =>
    intro j A mem hj hA hW hb
    simp only [restF, List.filter_nil, List.append_nil]
    refine ⟨fun _ => ⟨mem, ?_, post_refl mem d A hW hb⟩, fun h => absurd h (by omega)⟩
    have s := pFieldOut E K C (24 * j) (m24 G) p
      (sh :: (d + 1024) :: pe :: r :: (d + 32 * (A.length / 8)) :: (r + 64) :: packN 32 (pend A) :: (r + 96) ::
        32 * (A.length % 8) :: 0x3451 :: R) mem rds buf
      (by rw [if_neg (by omega)])
    unfold stLF stLG; exact s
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
      · have s := pFieldAcc E K C (24 * j) (m24 G) p sh (d + 1024) pe r (d + 32 * (A.length / 8)) (r + 64) (packN 32 (pend A)) (r + 96) (32 * (A.length % 8))
              (0x3451 :: R) mem rds buf
          (by rw [if_pos (by omega)]; decide) (by rw [hfj, if_pos hq']; decide)
          (by rw [wadd_small _ _ (by omega), if_neg (by omega)])
        rw [e24, hfj, wadd_small _ _ (by omega), wor_comm,
          field_val _ _ (pend A) (by rw [pend_length]; omega) (by rw [pend_length]) hlt, ← pend_snoc_lt A _ h7] at s
        have hl1 : (A ++ [cf G j]).length = A.length + 1 := by simp
        obtain ⟨ih1, ih2⟩ := ih (j + 1) (A ++ [cf G j]) mem (by omega) (by omega)
          (words_append_same mem d A _ hW (by rw [hl1]; omega)) hb
        have es : stLF (j + 1) G p pe sh r d (A ++ [cf G j]) R =
            24 * (j + 1) :: m24 G :: p :: sh :: (d + 1024) :: pe :: r :: (d + 32 * (A.length / 8)) :: (r + 64) ::
              packN 32 (pend (A ++ [cf G j])) :: (r + 96) :: (32 * (A.length % 8) + 32) :: 0x3451 :: R := by
          unfold stLF; rw [hl1, show 32 * ((A.length + 1) % 8) = 32 * (A.length % 8) + 32 by omega,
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
          have s := pFieldEnd E K C (24 * j) (m24 G) p sh (d + 1024) pe r (d + 32 * (A.length / 8)) (r + 64) (packN 32 (pend A)) (r + 96) (32 * (A.length % 8))
              R mem rds buf
            (by rw [if_pos (by omega)]; decide) (by rw [hfj, if_pos hq']; decide)
            (by rw [wadd_small _ _ (by omega), if_pos (by omega)]; decide)
            (by unfold wadd wsub W; omega)
          unfold pFieldEnd_mem at s
          rw [hfj, wor_comm, hval, wadd_small _ _ (by omega), show d + 32 * (A.length / 8) + 32 = d + 1024 by omega] at s
          refine ⟨fun h => absurd h (by simp only [List.length_append, List.length_singleton] at h ⊢; omega), fun _ => ⟨_, s, ?_⟩⟩
          rw [List.take_append_of_le_length (by omega), List.take_of_length_le (by omega)]
          exact P1
        · have s := pFieldWord E K C (24 * j) (m24 G) p sh (d + 1024) pe r (d + 32 * (A.length / 8)) (r + 64) (packN 32 (pend A)) (r + 96) (32 * (A.length % 8))
              (0x3451 :: R) mem rds buf
            (by rw [if_pos (by omega)]; decide) (by rw [hfj, if_pos hq']; decide)
            (by rw [wadd_small _ _ (by omega), if_pos (by omega)]; decide)
            (by unfold wadd wsub W; omega)
          unfold pFieldWord_mem at s
          rw [hfj, wor_comm, hval, e24, wadd_small _ _ (by omega)] at s
          obtain ⟨ih1, ih2⟩ := ih (j + 1) (A ++ [cf G j]) _ (by omega) (by omega) hW1 hb1
          have es : stLF (j + 1) G p pe sh r d (A ++ [cf G j]) R =
              24 * (j + 1) :: m24 G :: p :: sh :: (d + 1024) :: pe :: r :: (d + 32 * (A.length / 8) + 32) :: (r + 64) ::
                0 :: (r + 96) :: 0 :: 0x3451 :: R := by
            unfold stLF; rw [hl1, pend_snoc_full A _ h7', show 32 * ((A.length + 1) % 8) = 0 by omega,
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
      have s0 := pFieldRej E K C (24 * j) (m24 G)
        (p :: sh :: (d + 1024) :: pe :: r :: (d + 32 * (A.length / 8)) :: (r + 64) :: packN 32 (pend A) :: (r + 96) ::
          32 * (A.length % 8) :: 0x3451 :: R) mem rds buf
        (by rw [if_pos (by omega)]; decide) (by rw [hfj, if_neg (by unfold q at hq; omega)])
      rw [e24] at s0
      have s : Run E ⟨4970, stLF j G p pe sh r d A R, mem, rds⟩ buf
          ⟨4970, stLF (j + 1) G p pe sh r d A R, mem, rds⟩ buf := by unfold stLF; exact s0
      obtain ⟨ih1, ih2⟩ := ih (j + 1) A mem (by omega) hA hW hb
      exact ⟨fun h => let ⟨m', r, P⟩ := ih1 h; ⟨m', run_trans s r, P⟩,
        fun h => let ⟨m', r, P⟩ := ih2 h; ⟨m', run_trans s r, P⟩⟩


end W4
