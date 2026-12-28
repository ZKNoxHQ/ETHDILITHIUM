/- SPDX-License-Identifier: MIT
   W4: `parseLane` (4754), the fields of one lane of the 4-way rate, taken into the polynomial of its record. The loops
   are those of `derive` (W4/DField.lean) with the reads of the rate in 64-bit fields and the state in the record. -/
import W4.LaneGroup

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- A group read as the fast path writes it. -/
def rdF (mem : Nat → Nat) (sh a b c : Nat) : Nat :=
  wor (wor (wand 0xffffffffffffffff (wshr sh (wordAt mem a)))
    (wand 0xffffffffffffffff0000000000000000 (wshl 64 (wshr sh (wordAt mem b))))) (wshl 128 (wshr sh (wordAt mem c)))

theorem rdF_restF (mem : Nat → Nat) (rp k g : Nat) (S : Nat → Nat) (hk : k < 4) (hg : g < 7) (h : LaneAt mem rp k S)
    (a b c : Nat) (ha : a = rp + 32 * (3 * g)) (hb : b = rp + 32 * (3 * g + 1)) (hc : c = rp + 32 * (3 * g + 2)) :
    ∀ t, t < 8 → cf (rdF mem (64 * k) a b c) t = cf (grp S g) t := by
  have e : rdF mem (64 * k) a b c = rdG mem (64 * k) a b c := by
    unfold rdF rdG
    rw [wand_comm 0xffffffffffffffff, wand_comm 0xffffffffffffffff0000000000000000]
  rw [e]
  exact rdG_restF mem rp k g S hk hg h a b c ha hb hc

/-- The record r of a lane: the end of the full words, the end of the polynomial, and, when it is not complete,
    the pending fields and their number of bits. -/
structure RecAt (mem : Nat → Nat) (r d : Nat) (A : List Nat) : Prop where
  dst : wordAt mem r = d + 32 * (A.length / 8)
  fin : wordAt mem (r + 32) = d + 1024
  acc : A.length < 256 → wordAt mem (r + 64) = packN 32 (pend A)
  bits : A.length < 256 → wordAt mem (r + 96) = 32 * (A.length % 8)

theorem over7 (S : Nat → Nat) (G0 G1 G2 G3 G4 G5 G6 : Nat)
    (c0 : ∀ t, t < 8 → cf G0 t = cf (grp S 0) t)
    (c1 : ∀ t, t < 8 → cf G1 t = cf (grp S 1) t)
    (c2 : ∀ t, t < 8 → cf G2 t = cf (grp S 2) t)
    (c3 : ∀ t, t < 8 → cf G3 t = cf (grp S 3) t)
    (c4 : ∀ t, t < 8 → cf G4 t = cf (grp S 4) t)
    (c5 : ∀ t, t < 8 → cf G5 t = cf (grp S 5) t)
    (c6 : ∀ t, t < 8 → cf G6 t = cf (grp S 6) t) :
    wand 0x800000800000800000800000800000800000800000800000 (wor (wor (wor (wor (wor (wor (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand G0 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand G1 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand G2 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand G3 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand G4 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand G5 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand G6 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff))) = 0
      ↔ ∀ k, k < 7 → ∀ t, t < 8 → cf (grp S k) t < q := by
  rw [or7, over1 G0, over1 G1, over1 G2, over1 G3, over1 G4, over1 G5, over1 G6]
  constructor
  · rintro ⟨⟨⟨⟨⟨⟨h0, h1⟩, h2⟩, h3⟩, h4⟩, h5⟩, h6⟩ k hk t ht
    match k, hk with
    | 0, _ => rw [← c0 t ht]; exact h0 t ht
    | 1, _ => rw [← c1 t ht]; exact h1 t ht
    | 2, _ => rw [← c2 t ht]; exact h2 t ht
    | 3, _ => rw [← c3 t ht]; exact h3 t ht
    | 4, _ => rw [← c4 t ht]; exact h4 t ht
    | 5, _ => rw [← c5 t ht]; exact h5 t ht
    | 6, _ => rw [← c6 t ht]; exact h6 t ht
  · intro h
    exact ⟨⟨⟨⟨⟨⟨fun t ht => by rw [c0 t ht]; exact h 0 (by omega) t ht, fun t ht => by rw [c1 t ht]; exact h 1 (by omega) t ht⟩,
      fun t ht => by rw [c2 t ht]; exact h 2 (by omega) t ht⟩, fun t ht => by rw [c3 t ht]; exact h 3 (by omega) t ht⟩,
      fun t ht => by rw [c4 t ht]; exact h 4 (by omega) t ht⟩, fun t ht => by rw [c5 t ht]; exact h 5 (by omega) t ht⟩,
      fun t ht => by rw [c6 t ht]; exact h 6 (by omega) t ht⟩

/-- The fast path of a lane, both ways. -/
theorem laneFast (E : Env3) (K : Imms) (C : W4Code E K)
    (rp k r d : Nat) (R : List Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat) (hk : k < 4)
    (hst : rp + 672 ≤ d) (hd : d + 2048 < 2^256) (hr : r + 128 < 2^256)
    (A : List Nat) (mem : Nat → Nat) (h0 : A.length % 8 = 0) (hk8 : A.length / 8 < 25) (hW : Words mem d A)
    (hb : ∀ x, mem x < 256) (hL : LaneAt mem rp k S) (hR : RecAt mem r d A) :
    ((∀ k, k < 7 → ∀ t, t < 8 → cf (grp S k) t < q) → ∃ mem',
      Run E ⟨4754, rp :: 64 * k :: r :: 0x3451 :: R, mem, rds⟩ buf
        ⟨4811, stLG (rp + 672) (rp + 672) (64 * k) r d (A ++ (groupsF S 0 7).filter (· < q)) R, mem', rds⟩ buf ∧
      Post mem mem' d A (A ++ (groupsF S 0 7).filter (· < q))) ∧
    (¬(∀ k, k < 7 → ∀ t, t < 8 → cf (grp S k) t < q) → ∃ mem',
      Run E ⟨4754, rp :: 64 * k :: r :: 0x3451 :: R, mem, rds⟩ buf
        ⟨4811, stLG rp (rp + 672) (64 * k) r d A R, mem', rds⟩ buf ∧ Post mem mem' d A A) := by
  have hpend : packN 32 (pend A) = 0 := by
    rw [show pend A = [] from by unfold pend; exact List.drop_of_length_le (by omega)]; rfl
  have hr1 := hR.dst
  have hr2 := hR.fin
  have hr3 := hR.acc (by omega)
  have hr4 := hR.bits (by omega)
  rw [← wadd_small r _ (by omega)] at hr2 hr3 hr4
  have hdst : ∀ i, i ≤ 224 → wadd (d + 32 * (A.length / 8)) i = d + 32 * (A.length / 8) + i := fun i hi =>
    wadd_small _ _ (by omega)
  have hdst' : wadd 192 (d + 32 * (A.length / 8)) = d + 32 * (A.length / 8) + 192 := by
    rw [wadd_small _ _ (by omega)]; omega
  have hdst160 : wadd 160 (d + 32 * (A.length / 8)) = d + 32 * (A.length / 8) + 160 := by
    rw [wadd_small _ _ (by omega)]; omega
  have hw672 : wadd rp 672 = rp + 672 := wadd_small _ _ (by omega)
  have hw64 : wadd r 64 = r + 64 := wadd_small _ _ (by omega)
  have hw96 : wadd r 96 = r + 96 := wadd_small _ _ (by omega)
  have hb1 : (if wordAt mem r = wordAt mem (wadd r 32) then 1 else 0) = 0 := by
    rw [hr1, hr2, if_neg (by omega)]
  have hb2 : wand (if wordAt mem (wadd r 96) = 0 then 1 else 0)
      (if 224 < wsub (wordAt mem (wadd r 32)) (wordAt mem r) then 1 else 0) ≠ 0 := by
    rw [hr1, hr2, hr4, if_pos (by omega), if_pos (by unfold wsub W; omega)]; decide
  have e0 : (wor (wor (wand 0xffffffffffffffff (wshr (64 * k) (wordAt mem rp))) (wand 0xffffffffffffffff0000000000000000 (wshl 64 (wshr (64 * k) (wordAt mem (wadd rp 32)))))) (wshl 128 (wshr (64 * k) (wordAt mem (wadd rp 64))))) =
      rdF mem (64 * k) rp (wadd rp 32) (wadd rp 64) := rfl
  have e1 : (wor (wor (wand 0xffffffffffffffff (wshr (64 * k) (wordAt mem (wadd rp 96)))) (wand 0xffffffffffffffff0000000000000000 (wshl 64 (wshr (64 * k) (wordAt mem (wadd rp 128)))))) (wshl 128 (wshr (64 * k) (wordAt mem (wadd rp 160))))) =
      rdF mem (64 * k) (wadd rp 96) (wadd rp 128) (wadd rp 160) := rfl
  have e2 : (wor (wor (wand 0xffffffffffffffff (wshr (64 * k) (wordAt mem (wadd rp 192)))) (wand 0xffffffffffffffff0000000000000000 (wshl 64 (wshr (64 * k) (wordAt mem (wadd rp 224)))))) (wshl 128 (wshr (64 * k) (wordAt mem (wadd rp 256))))) =
      rdF mem (64 * k) (wadd rp 192) (wadd rp 224) (wadd rp 256) := rfl
  have e3 : (wor (wor (wand 0xffffffffffffffff (wshr (64 * k) (wordAt mem (wadd rp 288)))) (wand 0xffffffffffffffff0000000000000000 (wshl 64 (wshr (64 * k) (wordAt mem (wadd rp 320)))))) (wshl 128 (wshr (64 * k) (wordAt mem (wadd rp 352))))) =
      rdF mem (64 * k) (wadd rp 288) (wadd rp 320) (wadd rp 352) := rfl
  have e4 : (wor (wor (wand 0xffffffffffffffff (wshr (64 * k) (wordAt mem (wadd rp 384)))) (wand 0xffffffffffffffff0000000000000000 (wshl 64 (wshr (64 * k) (wordAt mem (wadd rp 416)))))) (wshl 128 (wshr (64 * k) (wordAt mem (wadd rp 448))))) =
      rdF mem (64 * k) (wadd rp 384) (wadd rp 416) (wadd rp 448) := rfl
  have e5 : (wor (wor (wand 0xffffffffffffffff (wshr (64 * k) (wordAt mem (wadd rp 480)))) (wand 0xffffffffffffffff0000000000000000 (wshl 64 (wshr (64 * k) (wordAt mem (wadd rp 512)))))) (wshl 128 (wshr (64 * k) (wordAt mem (wadd rp 544))))) =
      rdF mem (64 * k) (wadd rp 480) (wadd rp 512) (wadd rp 544) := rfl
  have e6 : (wor (wor (wand 0xffffffffffffffff (wshr (64 * k) (wordAt mem (wadd 576 rp)))) (wand 0xffffffffffffffff0000000000000000 (wshl 64 (wshr (64 * k) (wordAt mem (wadd rp 608)))))) (wshl 128 (wshr (64 * k) (wordAt mem (wadd rp 640))))) =
      rdF mem (64 * k) (wadd 576 rp) (wadd rp 608) (wadd rp 640) := rfl
  have c0 := rdF_restF mem rp k 0 S hk (by omega) hL rp (wadd rp 32) (wadd rp 64)
    (by hdisj) (by hdisj) (by hdisj)
  have c1 := rdF_restF mem rp k 1 S hk (by omega) hL (wadd rp 96) (wadd rp 128) (wadd rp 160)
    (by hdisj) (by hdisj) (by hdisj)
  have c2 := rdF_restF mem rp k 2 S hk (by omega) hL (wadd rp 192) (wadd rp 224) (wadd rp 256)
    (by hdisj) (by hdisj) (by hdisj)
  have c3 := rdF_restF mem rp k 3 S hk (by omega) hL (wadd rp 288) (wadd rp 320) (wadd rp 352)
    (by hdisj) (by hdisj) (by hdisj)
  have c4 := rdF_restF mem rp k 4 S hk (by omega) hL (wadd rp 384) (wadd rp 416) (wadd rp 448)
    (by hdisj) (by hdisj) (by hdisj)
  have c5 := rdF_restF mem rp k 5 S hk (by omega) hL (wadd rp 480) (wadd rp 512) (wadd rp 544)
    (by hdisj) (by hdisj) (by hdisj)
  have c6 := rdF_restF mem rp k 6 S hk (by omega) hL (wadd 576 rp) (wadd rp 608) (wadd rp 640)
    (by hdisj) (by hdisj) (by hdisj)
  generalize rdF mem (64 * k) rp (wadd rp 32) (wadd rp 64) = G0 at c0 e0
  generalize rdF mem (64 * k) (wadd rp 96) (wadd rp 128) (wadd rp 160) = G1 at c1 e1
  generalize rdF mem (64 * k) (wadd rp 192) (wadd rp 224) (wadd rp 256) = G2 at c2 e2
  generalize rdF mem (64 * k) (wadd rp 288) (wadd rp 320) (wadd rp 352) = G3 at c3 e3
  generalize rdF mem (64 * k) (wadd rp 384) (wadd rp 416) (wadd rp 448) = G4 at c4 e4
  generalize rdF mem (64 * k) (wadd rp 480) (wadd rp 512) (wadd rp 544) = G5 at c5 e5
  generalize rdF mem (64 * k) (wadd 576 rp) (wadd rp 608) (wadd rp 640) = G6 at c6 e6
  have hall_iff := over7 S G0 G1 G2 G3 G4 G5 G6 c0 c1 c2 c3 c4 c5 c6
  refine ⟨fun hall => ?_, fun hrej => ?_⟩
  · have s := pFastOk E K C rp (64 * k) r (0x3451 :: R) mem rds buf
      (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj)
      hb1 hb2 (by
        rw [e0, e1, e2, e3, e4, e5, e6, if_pos (hall_iff.2 hall)]; decide)
    rw [hw672, hw64, hw96] at s
    unfold pFastOk_mem at s
    simp only [swo_eq] at s
    rw [e0, e1, e2, e3, e4, e5, e6] at s
    simp only [swar24_fold'] at s
    rw [restF_congr _ _ c0, restF_congr _ _ c1, restF_congr _ _ c2, restF_congr _ _ c3, restF_congr _ _ c4, restF_congr _ _ c5, restF_congr _ _ c6] at s
    rw [hw64] at hr3
    rw [hw96] at hr4
    rw [hr1, hr2, hr3, hr4, hdst 32 (by omega), hdst 64 (by omega), hdst 96 (by omega), hdst 128 (by omega),
      hdst160, hdst 224 (by omega), hdst'] at s
    rw [groupsF_filter_all S 0 7 (fun k hk t ht => by rw [Nat.zero_add]; exact hall k hk t ht)]
    refine ⟨_, ?_, ⟨fastMem_words mem d A S hW h0, fastMem_lt _ _ _ _ _ _ _ _ _ hb,
      fun x hx => fastMem_out _ _ _ _ _ _ _ _ _ _ (by omega)⟩⟩
    have e : stLG (rp + 672) (rp + 672) (64 * k) r d (A ++ groupsF S 0 7) R =
        (rp + 672) :: (64 * k) :: (d + 1024) :: (rp + 672) :: r :: (d + 32 * (A.length / 8) + 224) :: (r + 64) ::
          packN 32 (pend A) :: (r + 96) :: 32 * (A.length % 8) :: 0x3451 :: R := by
      unfold stLG
      rw [List.length_append, groupsF_length, hpend, show (A.length + 8 * 7) % 8 = A.length % 8 by omega,
        show pend (A ++ groupsF S 0 7) = [] from by
          unfold pend; apply List.drop_of_length_le; rw [List.length_append, groupsF_length]; omega,
        show d + 32 * ((A.length + 8 * 7) / 8) = d + 32 * (A.length / 8) + 224 by omega]
      rfl
    rw [e]
    unfold fastMem
    exact s
  · have s := pFastRej E K C rp (64 * k) r (0x3451 :: R) mem rds buf
      (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj)
      hb1 hb2 (by
        rw [e0, e1, e2, e3, e4, e5, e6, if_neg (fun h => hrej (hall_iff.1 h))])
    rw [hw672, hw64, hw96] at s
    unfold pFastRej_mem at s
    rw [hw64] at hr3
    rw [hw96] at hr4
    rw [hr1, hr2, hr3, hr4, hdst 32 (by omega), hdst 64 (by omega), hdst 96 (by omega), hdst 128 (by omega),
      hdst160, hdst'] at s
    refine ⟨_, s, ⟨?_, ?_, fun x hx => ?_⟩⟩
    · exact words_frame _ _ d A hW (fun x hx => by
        rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)])
    · exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _
        (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hb))))))
    · rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]

end W4
