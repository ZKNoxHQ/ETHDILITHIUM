/- SPDX-License-Identifier: MIT
   L6c: the group loop of derive (2786): the seven groups of three lanes of a block, eight fields each. -/
import L6c.Field
import MLDSA.KS.Host.Sponge

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- Group g of a state: lanes 3g, 3g + 1, 3g + 2 (192 bits, little endian). -/
def grp (S : Nat → Nat) (g : Nat) : Nat := S (3 * g) + 2^64 * S (3 * g + 1) + 2^128 * S (3 * g + 2)

/-- The 8 fields of each of the groups g .. g + n - 1. -/
def groupsF (S : Nat → Nat) : Nat → Nat → List Nat
  | _, 0 => []
  | g, n + 1 => restF (grp S g) 0 8 ++ groupsF S (g + 1) n

theorem restF_eq (G : Nat) : restF G 0 8 = (List.range 8).map (cf G) := rfl

theorem restF_length (G : Nat) : (restF G 0 8).length = 8 := rfl

theorem swar24_fold (G : Nat) :
    swarStep (swarStep (wadd (wmul (wand G 0x7fffff7fffff7fffff7fffff000000000000000000000000) 0xffffffff)
      (wand G 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff))
      0xffffffffffff00000000000000000000ffffffffffff000000000000 0xffff)
      0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000 255 = swar24 G := rfl

theorem grp_mem (mem : Nat → Nat) (st : Nat) (S : Nat → Nat) (h : StAt mem st S) (hS : ∀ i, S i < 2^64)
    (g : Nat) (hg : g < 7) (hst : st + 800 < 2^256) :
    wor (wor (wordAt mem (st + 96 * g)) (wshl 64 (wordAt mem (wadd (st + 96 * g) 32))))
      (wshl 128 (wordAt mem (wadd (st + 96 * g) 64))) = grp S g := by
  rw [wadd_small _ _ (by omega), wadd_small _ _ (by omega),
    show st + 96 * g = st + 32 * (3 * g) by omega, show st + 32 * (3 * g) + 32 = st + 32 * (3 * g + 1) by omega,
    show st + 32 * (3 * g) + 64 = st + 32 * (3 * g + 2) by omega, h _ (by omega), h _ (by omega), h _ (by omega)]
  exact group3 _ _ _ (hS _) (hS _) (hS _)

theorem over_test (G : Nat) :
    (0 = wand (wadd (wand G 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff) 0x1fff001fff001fff001fff001fff001fff001fff001fff)
      0x800000800000800000800000800000800000800000800000) ↔ ∀ t, t < 8 → cf G t < q := by
  have h1 : wand G 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff = m24 G := and_mask24 G
  rw [h1, wadd_small _ _ (by have := m24_lt G; omega), wand, eq_comm]
  exact over_iff G

theorem filter_all (G : Nat) (h : ∀ t, t < 8 → cf G t < q) : (restF G 0 8).filter (· < q) = restF G 0 8 := by
  rw [List.filter_eq_self]
  intro x hx
  rw [restF_eq] at hx
  obtain ⟨t, ht, rfl⟩ := List.mem_map.mp hx
  exact decide_eq_true (h t (List.mem_range.mp ht))

theorem chunk_join (A g : List Nat) (_hg : g.length = 8) :
    chunk (A ++ g) (A.length / 8) = pend A ++ g.take (8 - A.length % 8) := by
  unfold chunk pend
  rw [List.drop_append_of_le_length (by omega), List.take_append, List.length_drop,
    List.take_of_length_le (by rw [List.length_drop]; omega)]
  congr 2
  omega

theorem pend_join (A g : List Nat) (hg : g.length = 8) : pend (A ++ g) = g.drop (8 - A.length % 8) := by
  unfold pend
  rw [List.length_append, hg, show (A.length + 8) / 8 = A.length / 8 + 1 by omega,
    List.drop_append, List.drop_of_length_le (by omega), List.nil_append]
  congr 1
  omega

theorem word_join' (P g : List Nat) (hP : P.length < 8) (hg : g.length = 8) :
    wor (wshl (32 * P.length) (packN 32 g)) (packN 32 P) = packN 32 (P ++ g.take (8 - P.length)) := by
  rw [← word_join P g hP hg]
  symm
  apply Nat.mod_eq_of_lt
  rw [wor]
  apply Nat.or_lt_two_pow
  · unfold wshl W; split
    · exact Nat.mod_lt _ (by decide)
    · decide
  · exact Nat.lt_of_lt_of_le (packN_lt 32 P) (Nat.pow_le_pow_right (by decide) (by omega))

theorem words_take256 (mem : Nat → Nat) (d : Nat) (A X : List Nat) (h : Words mem d A) (hA : 256 ≤ A.length) :
    Words mem d ((A ++ X).take 256) := by
  rw [List.take_append_of_le_length hA]
  intro w hw
  rw [List.length_take, Nat.min_eq_left hA] at hw
  have := h w (by omega)
  unfold chunk at this ⊢
  rw [List.drop_take, List.take_take, Nat.min_eq_left (by omega)]
  exact this

/-- The group loop from group g to the end of the block. -/
theorem groupLoop (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (B st d a128 helper : Nat) (R : List Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hS : ∀ i, S i < 2^64) (hst : st + 800 ≤ d) (hd : d + 2048 < 2^256) (n : Nat) :
    ∀ (g : Nat) (A : List Nat) (mem : Nat → Nat), g + n = 7 → A.length < 256 → Words mem d A →
      (∀ x, mem x < 256) → StAt mem st S →
      ((A ++ (groupsF S g n).filter (· < q)).length < 256 → ∃ mem',
        Run E ⟨2786, stG (st + 96 * g) (st + 672) B st d a128 helper A R, mem, rds⟩ buf
          ⟨2786, stG (st + 672) (st + 672) B st d a128 helper (A ++ (groupsF S g n).filter (· < q)) R, mem', rds⟩ buf ∧
        Post mem mem' d A (A ++ (groupsF S g n).filter (· < q))) ∧
      (256 ≤ (A ++ (groupsF S g n).filter (· < q)).length → ∃ mem',
        Run E ⟨2786, stG (st + 96 * g) (st + 672) B st d a128 helper A R, mem, rds⟩ buf
          ⟨5676, (d + 1024) :: R, mem', rds⟩ buf ∧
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
      · have s := dGroupOkEnd E v44 v65 v87 h44 h65 h87 C (st + 96 * g) (st + 672) B st d (32 * (A.length % 8))
          (d + 1024) (packN 32 (pend A)) a128 helper (d + 32 * (A.length / 8)) R mem rds buf hlt
          (by rw [hG]; exact hover) (by rw [wadd_small _ _ (by omega), if_pos (by omega)]; decide)
        unfold dGroupOkEnd_mem at s
        rw [hG, swo_eq, swo_eq, swar24_fold, hword, wadd_small _ _ (by omega),
          show d + 32 * (A.length / 8) + 32 = d + 1024 by omega] at s
        refine ⟨fun h => absurd h (by rw [List.length_append, hl1]; omega), fun _ => ⟨_, s, ?_⟩⟩
        exact ⟨words_take256 _ d _ _ hW1 (by omega), hb1, P1.frame⟩
      · have s := dGroupOk E v44 v65 v87 h44 h65 h87 C (st + 96 * g) (st + 672) B st d (32 * (A.length % 8))
          (d + 1024) (packN 32 (pend A)) a128 helper (d + 32 * (A.length / 8)) (0x162c :: R) mem rds buf hlt
          (by rw [hG]; exact hover) (by rw [wadd_small _ _ (by omega), if_neg (by omega)])
        unfold dGroupOk_mem at s
        rw [hG, swo_eq, swo_eq, swar24_fold, hword, hacc, wadd_small (d + 32 * (A.length / 8)) _ (by omega), e96] at s
        have hSt1 : StAt (mstore mem (d + 32 * (A.length / 8)) (packN 32 (chunk (A ++ restF (grp S g) 0 8) (A.length / 8))))
            st S := stAt_frame _ _ st S hSt (fun x _ hx => Rec.mstore_out _ _ _ _ (by omega))
        obtain ⟨ih1, ih2⟩ := ih (g + 1) (A ++ restF (grp S g) 0 8) _ (by omega) (by omega) hW1 hb1 hSt1
        have es : stG (st + 96 * (g + 1)) (st + 672) B st d a128 helper (A ++ restF (grp S g) 0 8) R =
            (st + 96 * (g + 1)) :: (st + 672) :: B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) ::
              packN 32 (pend (A ++ restF (grp S g) 0 8)) :: a128 :: helper :: (d + 32 * (A.length / 8) + 32) ::
              0x162c :: R := by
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
      have s0 := dGroupRej E v44 v65 v87 h44 h65 h87 C (st + 96 * g) (st + 672)
        (B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: a128 :: helper ::
          (d + 32 * (A.length / 8)) :: 0x162c :: R) mem rds buf hlt (by rw [hG]; exact hover)
      rw [hG, show wand (grp S g) 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff = m24 (grp S g) from and_mask24 _] at s0
      have s : Run E ⟨2786, stG (st + 96 * g) (st + 672) B st d a128 helper A R, mem, rds⟩ buf
          ⟨2962, stF 0 (grp S g) (st + 96 * g) (st + 672) B st d a128 helper A R, mem, rds⟩ buf := by
        unfold stF stG; exact s0
      obtain ⟨f1, f2⟩ := fieldLoop E v44 v65 v87 h44 h65 h87 C (grp S g) (st + 96 * g) (st + 672) B st d a128 helper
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

end L6c
