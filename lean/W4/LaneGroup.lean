/- SPDX-License-Identifier: MIT
   W4: `parseLane` (4754), the fields of one lane of the 4-way rate, taken into the polynomial of its record. The loops
   are those of `derive` (W4/DField.lean) with the reads of the rate in 64-bit fields and the state in the record. -/
import W4.LaneField

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The group loop from group g to the end of the block. -/
theorem laneGroupLoop (E : Env3) (K : Imms) (C : W4Code E K)
    (rp k r d : Nat) (R : List Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat) (hk : k < 4)
    (hst : rp + 672 ≤ d) (hd : d + 2048 < 2^256) (n : Nat) :
    ∀ (g : Nat) (A : List Nat) (mem : Nat → Nat), g + n = 7 → A.length < 256 → Words mem d A →
      (∀ x, mem x < 256) → LaneAt mem rp k S →
      ((A ++ (groupsF S g n).filter (· < q)).length < 256 → ∃ mem',
        Run E ⟨4811, stLG (rp + 96 * g) (rp + 672) (64 * k) r d A R, mem, rds⟩ buf
          ⟨4811, stLG (rp + 672) (rp + 672) (64 * k) r d (A ++ (groupsF S g n).filter (· < q)) R, mem', rds⟩ buf ∧
        Post mem mem' d A (A ++ (groupsF S g n).filter (· < q))) ∧
      (256 ≤ (A ++ (groupsF S g n).filter (· < q)).length → ∃ mem',
        Run E ⟨4811, stLG (rp + 96 * g) (rp + 672) (64 * k) r d A R, mem, rds⟩ buf
          ⟨13393, R, mstore mem' r (d + 1024), rds⟩ buf ∧
        Post mem mem' d A ((A ++ (groupsF S g n).filter (· < q)).take 256)) := by
  induction n with
  | zero =>
    intro g A mem hg hA hW hb _
    simp only [groupsF, List.filter_nil, List.append_nil]
    refine ⟨fun _ => ⟨mem, ?_, post_refl mem d A hW hb⟩, fun h => absurd h (by omega)⟩
    rw [show rp + 96 * g = rp + 672 by omega]
    exact fun m => ⟨m, reach4_refl E _⟩
  | succ n ih =>
    intro g A mem hg hA hW hb hSt
    have hcf := rdG_restF mem rp k g S hk (by omega) hSt (rp + 96 * g) (wadd (rp + 96 * g) 32) (wadd (rp + 96 * g) 64)
      (by omega) (by rw [wadd_small _ _ (by omega)]; omega) (by rw [wadd_small _ _ (by omega)]; omega)
    have hF := (restF_congr _ _ hcf).symm
    unfold rdG at hF
    generalize hG : wor (wor (wand (wshr (64 * k) (wordAt mem (rp + 96 * g))) 0xffffffffffffffff)
      (wand (wshl 64 (wshr (64 * k) (wordAt mem (wadd (rp + 96 * g) 32)))) 0xffffffffffffffff0000000000000000))
      (wshl 128 (wshr (64 * k) (wordAt mem (wadd (rp + 96 * g) 64)))) = G at hF
    have hlt : (if rp + 96 * g < rp + 672 then 1 else 0) ≠ 0 := by rw [if_pos (by omega)]; decide
    have e96 : wadd (rp + 96 * g) 96 = rp + 96 * (g + 1) := by rw [wadd_small _ _ (by omega)]; omega
    have hsplit : A ++ (groupsF S g (n + 1)).filter (· < q) =
        (A ++ (restF G 0 8).filter (· < q)) ++ (groupsF S (g + 1) n).filter (· < q) := by
      simp only [groupsF, List.filter_append, List.append_assoc, hF]
    rw [hsplit]
    by_cases hall : ∀ t, t < 8 → cf G t < q
    · -- no field rejected: one word
      rw [filter_all _ hall]
      have hl8 := restF_length G
      have hP : (pend A).length < 8 := by rw [pend_length]; omega
      have hword : wor (wshl (32 * (A.length % 8)) (swar24 G)) (packN 32 (pend A)) =
          packN 32 (chunk (A ++ restF G 0 8) (A.length / 8)) := by
        rw [swar24_eq, ← restF_eq, chunk_join _ _ hl8, ← pend_length, word_join' _ _ hP hl8]
      have hacc : wshr (wsub 256 (32 * (A.length % 8))) (swar24 G) =
          packN 32 (pend (A ++ restF G 0 8)) := by
        rw [swar24_eq, ← restF_eq, pend_join _ _ hl8, ← pend_length, acc_join _ _ hP hl8]
      have hl1 : (A ++ restF G 0 8).length = A.length + 8 := by rw [List.length_append, hl8]
      have hW1 := words_store mem d A _ hW (by rw [hl1]; omega)
      have hb1 := Rec.mstore_lt mem (d + 32 * (A.length / 8)) (packN 32 (chunk (A ++ restF G 0 8) (A.length / 8))) hb
      have P1 : Post mem (mstore mem (d + 32 * (A.length / 8)) (packN 32 (chunk (A ++ restF G 0 8) (A.length / 8))))
          d A (A ++ restF G 0 8) := ⟨hW1, hb1, fun x hx => Rec.mstore_out _ _ _ _ (by omega)⟩
      have hover : (if 0 = wand (wadd (wand G 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)
          0x1fff001fff001fff001fff001fff001fff001fff001fff) 0x800000800000800000800000800000800000800000800000
          then 1 else 0) ≠ 0 := by rw [if_pos ((over_test _).2 hall)]; decide
      by_cases hend : A.length / 8 = 31
      · have s := pGroupEnd E K C (rp + 96 * g) (64 * k) (d + 1024) (rp + 672) r (d + 32 * (A.length / 8)) (r + 64) (packN 32 (pend A)) (r + 96)
            (32 * (A.length % 8)) R mem rds buf hlt
          (by rw [hG]; exact hover) (by rw [wadd_small _ _ (by omega), if_pos (by omega)]; decide)
        unfold pGroupEnd_mem at s
        rw [hG, swo_eq, swo_eq, swar24_fold, hword, wadd_small _ _ (by omega),
          show d + 32 * (A.length / 8) + 32 = d + 1024 by omega] at s
        refine ⟨fun h => absurd h (by rw [List.length_append, hl1]; omega), fun _ => ⟨_, s, ?_⟩⟩
        exact ⟨words_take256 _ d _ _ hW1 (by omega), hb1, P1.frame⟩
      · have s := pGroupOk E K C (rp + 96 * g) (64 * k) (d + 1024) (rp + 672) r (d + 32 * (A.length / 8)) (r + 64) (packN 32 (pend A)) (r + 96)
            (32 * (A.length % 8)) (0x3451 :: R) mem rds buf hlt
          (by rw [hG]; exact hover) (by rw [wadd_small _ _ (by omega), if_neg (by omega)])
        unfold pGroupOk_mem at s
        rw [hG, swo_eq, swo_eq, swar24_fold, hword, hacc, wadd_small (d + 32 * (A.length / 8)) _ (by omega), e96] at s
        have hSt1 : LaneAt (mstore mem (d + 32 * (A.length / 8)) (packN 32 (chunk (A ++ restF G 0 8) (A.length / 8))))
            rp k S := laneAt_frame _ _ rp k S hSt (fun x _ hx => Rec.mstore_out _ _ _ _ (by omega))
        obtain ⟨ih1, ih2⟩ := ih (g + 1) (A ++ restF G 0 8) _ (by omega) (by omega) hW1 hb1 hSt1
        have es : stLG (rp + 96 * (g + 1)) (rp + 672) (64 * k) r d (A ++ restF G 0 8) R =
            (rp + 96 * (g + 1)) :: (64 * k) :: (d + 1024) :: (rp + 672) :: r :: (d + 32 * (A.length / 8) + 32) :: (r + 64) ::
              packN 32 (pend (A ++ restF G 0 8)) :: (r + 96) :: 32 * (A.length % 8) :: 0x3451 :: R := by
          unfold stLG; rw [hl1, show (A.length + 8) % 8 = A.length % 8 by omega,
            show d + 32 * ((A.length + 8) / 8) = d + 32 * (A.length / 8) + 32 by omega]
        rw [← es] at s
        refine ⟨fun h => ?_, fun h => ?_⟩
        · obtain ⟨m', r, P⟩ := ih1 h
          exact ⟨m', run_trans s r, post_trans _ _ _ d A _ _ P1 P (by rw [hl1]; omega)⟩
        · obtain ⟨m', r, P⟩ := ih2 h
          exact ⟨m', run_trans s r, post_trans _ _ _ d A _ _ P1 P (by rw [hl1]; omega)⟩
    · -- a field rejected: the field loop
      have hover : (if 0 = wand (wadd (wand G 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)
          0x1fff001fff001fff001fff001fff001fff001fff001fff) 0x800000800000800000800000800000800000800000800000
          then 1 else 0) = 0 := by rw [if_neg (fun h => hall ((over_test _).1 h))]
      have s0 := pGroupRej E K C (rp + 96 * g) (64 * k) (d + 1024) (rp + 672)
        (r :: (d + 32 * (A.length / 8)) :: (r + 64) :: packN 32 (pend A) :: (r + 96) :: 32 * (A.length % 8) ::
          0x3451 :: R) mem rds buf hlt (by rw [hG]; exact hover)
      rw [hG, show wand G 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff = m24 G from and_mask24 _] at s0
      have s : Run E ⟨4811, stLG (rp + 96 * g) (rp + 672) (64 * k) r d A R, mem, rds⟩ buf
          ⟨4970, stLF 0 G (rp + 96 * g) (rp + 672) (64 * k) r d A R, mem, rds⟩ buf := by
        unfold stLF stLG; exact s0
      obtain ⟨f1, f2⟩ := laneFieldLoop E K C G (rp + 96 * g) (rp + 672) (64 * k) r d
        R rds buf hd 8 0 A mem rfl hA hW hb
      rw [e96] at f1
      have hl : A.length ≤ (A ++ (restF G 0 8).filter (· < q)).length := by simp
      refine ⟨fun h => ?_, fun h => ?_⟩
      · have h1 : (A ++ (restF G 0 8).filter (· < q)).length < 256 := by
          rw [List.length_append] at h; omega
        obtain ⟨m1, r1, P1⟩ := f1 h1
        have hSt1 : LaneAt m1 rp k S := laneAt_frame _ _ rp k S hSt (fun x _ hx => P1.frame x (by omega))
        obtain ⟨m2, r2, P2⟩ := (ih (g + 1) _ m1 (by omega) h1 P1.words P1.bytes hSt1).1 h
        exact ⟨m2, run_trans s (run_trans r1 r2), post_trans _ _ _ d A _ _ P1 P2 hl⟩
      · by_cases h1 : (A ++ (restF G 0 8).filter (· < q)).length < 256
        · obtain ⟨m1, r1, P1⟩ := f1 h1
          have hSt1 : LaneAt m1 rp k S := laneAt_frame _ _ rp k S hSt (fun x _ hx => P1.frame x (by omega))
          obtain ⟨m2, r2, P2⟩ := (ih (g + 1) _ m1 (by omega) h1 P1.words P1.bytes hSt1).2 h
          exact ⟨m2, run_trans s (run_trans r1 r2), post_trans _ _ _ d A _ _ P1 P2 hl⟩
        · obtain ⟨m1, r1, P1⟩ := f2 (by omega)
          refine ⟨m1, run_trans s r1, ?_⟩
          rw [List.take_append_of_le_length (by omega)]
          exact P1

end W4
