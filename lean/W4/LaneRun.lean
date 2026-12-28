/- SPDX-License-Identifier: MIT
   W4: `parseLane` from its entry to its return (4754 → 13393): the record goes from the accepted fields A to the
   first 256 of A and of the 56 fields of the lane. -/
import W4.LaneFast

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- What a lane changes: the words of its polynomial from those of A on, and its record. -/
structure LanePost (mem mem' : Nat → Nat) (r d : Nat) (A A' : List Nat) : Prop where
  words : Words mem' d A'
  bytes : ∀ x, mem' x < 256
  record : RecAt mem' r d A'
  frame : ∀ x, (x < d ∨ d + 1024 ≤ x) → (x < r ∨ r + 128 ≤ x) → mem' x = mem x

theorem wordAt_mstore_ne (mem : Nat → Nat) (a b v : Nat) (h : b + 32 ≤ a ∨ a + 32 ≤ b) :
    wordAt (mstore mem a v) b = wordAt mem b :=
  Rec.wordAt_congr _ _ _ (fun _ _ => Rec.mstore_out _ _ _ _ (by omega))

theorem packN_pend_lt (A : List Nat) : packN 32 (pend A) < 2^256 :=
  Nat.lt_of_lt_of_le (packN_lt 32 _) (Nat.pow_le_pow_right (by decide) (by rw [pend_length]; omega))

theorem words_len (mem : Nat → Nat) (d : Nat) (A B : List Nat) (h : A = B) (hw : Words mem d A) : Words mem d B :=
  h ▸ hw

/-- The end of the group loop with a complete polynomial: the record only gets its end. -/
theorem lanePost_end (m0 m1 : Nat → Nat) (r d : Nat) (A A' : List Nat) (hR : RecAt m0 r d A) (P : Post m0 m1 d A A')
    (hrd : r + 128 ≤ d) (hd : d + 2048 < 2^256) (hl : A'.length = 256) :
    LanePost m0 (mstore m1 r (d + 1024)) r d A A' := by
  have hw : ∀ i, i < 32 → m1 (r + 32 + i) = m0 (r + 32 + i) := fun i hi => P.frame _ (by omega)
  refine ⟨words_frame2 m1 _ d A' P.words (fun x hx _ => Rec.mstore_out _ _ _ _ (by omega)),
    Rec.mstore_lt _ _ _ P.bytes, ⟨?_, ?_, fun h => absurd h (by omega), fun h => absurd h (by omega)⟩, fun x hx hx' => ?_⟩
  · rw [Rec.wordAt_mstore _ _ _ (by omega), hl]
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), Rec.wordAt_congr m1 m0 _ hw]; exact hR.fin
  · rw [Rec.mstore_out _ _ _ _ (by omega)]; exact P.frame x (by omega)

/-- The end of the block with fields to find: the record gets the three values of the loop. -/
theorem lanePost_out (m0 m1 : Nat → Nat) (r d : Nat) (A A' : List Nat) (hR : RecAt m0 r d A) (P : Post m0 m1 d A A')
    (hrd : r + 128 ≤ d) (hd : d + 2048 < 2^256) (hl : A'.length < 256) :
    LanePost m0 (mstore (mstore (mstore m1 r (d + 32 * (A'.length / 8))) (r + 64) (packN 32 (pend A'))) (r + 96)
      (32 * (A'.length % 8))) r d A A' := by
  have hw : ∀ i, i < 32 → m1 (r + 32 + i) = m0 (r + 32 + i) := fun i hi => P.frame _ (by omega)
  refine ⟨words_frame2 m1 _ d A' P.words (fun x hx _ => ?_),
    Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ P.bytes)), ⟨?_, ?_, fun _ => ?_, fun _ => ?_⟩,
    fun x hx hx' => ?_⟩
  · rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), Rec.wordAt_mstore _ _ _ (by omega)]
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega),
      Rec.wordAt_congr m1 m0 _ hw]
    exact hR.fin
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), Rec.wordAt_mstore _ _ _ (packN_pend_lt A')]
  · rw [Rec.wordAt_mstore _ _ _ (by omega)]
  · rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]
    exact P.frame x (by omega)

/-- **parseLane** (4754 → 13393). -/
theorem laneRun (E : Env3) (K : Imms) (C : W4Code E K)
    (rp k r d : Nat) (R : List Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat) (hk : k < 4)
    (hst : rp + 672 ≤ d) (hd : d + 2048 < 2^256) (hrd : r + 128 ≤ d)
    (A : List Nat) (mem : Nat → Nat) (hA : A.length ≤ 256) (hW : Words mem d A)
    (hb : ∀ x, mem x < 256) (hL : LaneAt mem rp k S) (hR : RecAt mem r d A) :
    ∃ mem', Run E ⟨4754, rp :: 64 * k :: r :: 0x3451 :: R, mem, rds⟩ buf ⟨13393, R, mem', rds⟩ buf ∧
      LanePost mem mem' r d A ((A ++ (groupsF S 0 7).filter (· < q)).take 256) := by
  have hr1 := hR.dst
  have hr2 := hR.fin
  rw [← wadd_small r _ (by omega)] at hr2
  by_cases hfull : A.length = 256
  · have s := pDone E K C rp (64 * k) r R mem rds buf (by rw [hr1, hr2, if_pos (by omega)]; decide)
    refine ⟨mem, s, ?_⟩
    rw [List.take_append_of_le_length (by omega), List.take_of_length_le (by omega)]
    exact ⟨hW, hb, hR, fun _ _ _ => rfl⟩
  · have hA' : A.length < 256 := by omega
    have hr3 := hR.acc hA'
    have hr4 := hR.bits hA'
    -- from the head of the group loop
    have tail : ∀ (m : Nat → Nat) (g : Nat) (A1 : List Nat), g ≤ 7 →
        Run E ⟨4754, rp :: 64 * k :: r :: 0x3451 :: R, mem, rds⟩ buf
          ⟨4811, stLG (rp + 96 * g) (rp + 672) (64 * k) r d A1 R, m, rds⟩ buf →
        Post mem m d A A1 → A.length ≤ A1.length → A1.length < 256 →
        ∃ mem', Run E ⟨4754, rp :: 64 * k :: r :: 0x3451 :: R, mem, rds⟩ buf ⟨13393, R, mem', rds⟩ buf ∧
          LanePost mem mem' r d A ((A1 ++ (groupsF S g (7 - g)).filter (· < q)).take 256) := by
      intro m g A1 hg r0 P0 hl0 hA1
      have hL1 : LaneAt m rp k S := laneAt_frame _ _ rp k S hL (fun x _ hx => P0.frame x (by omega))
      obtain ⟨g1, g2⟩ := laneGroupLoop E K C rp k r d R rds buf S hk hst hd (7 - g) g A1 m (by omega) hA1 P0.words
        P0.bytes hL1
      by_cases h1 : (A1 ++ (groupsF S g (7 - g)).filter (· < q)).length < 256
      · obtain ⟨m2, r2, P2⟩ := g1 h1
        have P := post_trans _ _ _ d A A1 _ P0 P2 hl0
        have s := pOut E K C (rp + 672) (64 * k) (d + 1024) (rp + 672) r
          (d + 32 * ((A1 ++ (groupsF S g (7 - g)).filter (· < q)).length / 8)) (r + 64)
          (packN 32 (pend (A1 ++ (groupsF S g (7 - g)).filter (· < q)))) (r + 96)
          (32 * ((A1 ++ (groupsF S g (7 - g)).filter (· < q)).length % 8)) R m2 rds buf
          (by rw [if_neg (Nat.lt_irrefl _)])
        unfold pOut_mem at s
        rw [List.take_of_length_le (by omega)]
        exact ⟨_, run_trans r0 (run_trans r2 s), lanePost_out _ _ r d A _ hR P hrd hd h1⟩
      · obtain ⟨m2, r2, P2⟩ := g2 (by omega)
        have P := post_trans _ _ _ d A A1 _ P0 P2 hl0
        exact ⟨_, run_trans r0 r2, lanePost_end _ _ r d A _ hR P hrd hd (by rw [List.length_take]; omega)⟩
    by_cases hfast : A.length % 8 = 0 ∧ A.length / 8 < 25
    · obtain ⟨f1, f2⟩ := laneFast E K C rp k r d R rds buf S hk hst hd (by omega) A mem hfast.1 hfast.2 hW hb hL hR
      by_cases hall : ∀ k, k < 7 → ∀ t, t < 8 → cf (grp S k) t < q
      · obtain ⟨m2, r2, P2⟩ := f1 hall
        have hl : (A ++ (groupsF S 0 7).filter (· < q)).length = A.length + 56 := by
          rw [groupsF_filter_all _ 0 7 (fun k hk t ht => by rw [Nat.zero_add]; exact hall k hk t ht),
            List.length_append, groupsF_length]
        have := tail m2 7 _ (Nat.le_refl _) r2 P2 (by omega) (by omega)
        simpa only [Nat.sub_self, groupsF, List.filter_nil, List.append_nil] using this
      · obtain ⟨m2, r2, P2⟩ := f2 hall
        exact tail m2 0 A (by decide) r2 P2 (Nat.le_refl _) hA'
    · have s := pSlow E K C rp (64 * k) r (0x3451 :: R) mem rds buf
        (by rw [hr1, hr2, if_neg (by omega)])
        (by
          rw [wadd_small r 96 (by omega), hr1, hr2, hr4]
          by_cases h0 : A.length % 8 = 0
          · rw [if_pos (show 32 * (A.length % 8) = 0 by omega), if_neg (by unfold wsub W; omega)]; rfl
          · rw [if_neg (show ¬(32 * (A.length % 8) = 0) by omega)]
            split <;> rfl)
      rw [hr1, hr2, wadd_small r 64 (by omega), wadd_small r 96 (by omega), hr3, hr4, wadd_small rp 672 (by omega)] at s
      exact tail mem 0 A (by decide) s (post_refl mem d A hW hb) (Nat.le_refl _) hA'

end W4
