/- SPDX-License-Identifier: MIT
   W4: `derive`, one block at a time, in the bytecode of the 4-way front end: the fast path (2881).
   The words are those of L6c; only the pcs and the paths are new. -/
import W4.DField
import L6c.Block

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

/-- The stack after the call of the helper, at 2881. -/
def stA (nb st d helper : Nat) (A R : List Nat) : List Nat :=
  1 :: nb :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) :: (st + 128) :: helper ::
    (d + 32 * (A.length / 8)) :: 0x34d3 :: R

/-- Two words apart, the addresses being sums below 2^256. -/
macro "hdisj" : tactic => `(tactic| first | omega | (simp only [wadd, W]; omega))

/-- The fast path, both ways. -/
theorem fastPath (E : Env3) (K : Imms) (C : W4Code E K)
    (B st d helper : Nat) (R : List Nat) (buf : List Nat) (S : Nat → Nat)
    (hS : ∀ i, S i < 2^64) (hst : st + 800 ≤ d) (hd : d + 2048 < 2^256)
    (A : List Nat) (mem : Nat → Nat) (h0 : A.length % 8 = 0) (hk : A.length / 8 < 25) (hW : Words mem d A)
    (hb : ∀ x, mem x < 256) (hSt : StAt mem st S) :
    ((∀ k, k < 7 → ∀ t, t < 8 → cf (grp S k) t < q) → ∃ mem',
      Run E ⟨2881, stA B st d helper A R, mem, 800⟩ buf
        ⟨2915, stG (st + 672) (st + 672) B st d (st + 128) helper (A ++ (groupsF S 0 7).filter (· < q)) R, mem', 800⟩ buf ∧
      Post mem mem' d A (A ++ (groupsF S 0 7).filter (· < q))) ∧
    (¬(∀ k, k < 7 → ∀ t, t < 8 → cf (grp S k) t < q) → ∃ mem',
      Run E ⟨2881, stA B st d helper A R, mem, 800⟩ buf
        ⟨2915, stG st (st + 672) B st d (st + 128) helper A R, mem', 800⟩ buf ∧ Post mem mem' d A A) := by
  have hov : ∀ G : Nat, wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff
      (wand G 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff) < 2^256 := fun G => by
    unfold wadd W; exact Nat.mod_lt _ (by decide)
  have hpend : packN 32 (pend A) = 0 := by
    rw [show pend A = [] from by unfold pend; exact List.drop_of_length_le (by omega)]; rfl
  have hall_iff : wand 0x800000800000800000800000800000800000800000800000 (wor (wor (wor (wor (wor (wor
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand (grp S 0) 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand (grp S 1) 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand (grp S 2) 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand (grp S 3) 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand (grp S 4) 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand (grp S 5) 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)))
      (wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand (grp S 6) 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff))) = 0
      ↔ ∀ k, k < 7 → ∀ t, t < 8 → cf (grp S k) t < q := by
    rw [or7, over1 (grp S 0), over1 (grp S 1), over1 (grp S 2), over1 (grp S 3), over1 (grp S 4), over1 (grp S 5),
      over1 (grp S 6)]
    constructor
    · rintro ⟨⟨⟨⟨⟨⟨h0, h1⟩, h2⟩, h3⟩, h4⟩, h5⟩, h6⟩ k hk
      match k, hk with
      | 0, _ => exact h0
      | 1, _ => exact h1
      | 2, _ => exact h2
      | 3, _ => exact h3
      | 4, _ => exact h4
      | 5, _ => exact h5
      | 6, _ => exact h6
    · intro h
      exact ⟨⟨⟨⟨⟨⟨h 0 (by omega), h 1 (by omega)⟩, h 2 (by omega)⟩, h 3 (by omega)⟩, h 4 (by omega)⟩,
        h 5 (by omega)⟩, h 6 (by omega)⟩
  have hdst : ∀ i, i ≤ 224 → wadd (d + 32 * (A.length / 8)) i = d + 32 * (A.length / 8) + i := fun i hi =>
    wadd_small _ _ (by omega)
  have hdst' : wadd 192 (d + 32 * (A.length / 8)) = d + 32 * (A.length / 8) + 192 := by
    rw [wadd_small _ _ (by omega)]; omega
  have hd0 : ∀ i, i ≤ 640 → wadd st i = st + i := fun i hi => wadd_small _ _ (by omega)
  have hw672 : wadd st 672 = st + 672 := wadd_small _ _ (by omega)
  have hb1 : (if (wand (if 800 = 800 then 1 else 0) 1) = 0 then 1 else 0) = 0 := by
    rw [if_pos rfl, show wand 1 1 = 1 from rfl, if_neg (by decide)]
  have hb2 : wand (if 224 < wadd 0x400 (wsub d (d + 32 * (A.length / 8))) then 1 else 0)
      (if 32 * (A.length % 8) = 0 then 1 else 0) ≠ 0 := by
    rw [room d _ (by omega) hd, if_pos (by omega), if_pos (by omega)]; decide
  refine ⟨fun hall => ?_, fun hrej => ?_⟩
  · have s := dFastOk E K C 1 B st d (32 * (A.length % 8)) (d + 1024)
      (packN 32 (pend A)) (st + 128) helper (d + 32 * (A.length / 8)) (0x34d3 :: R) mem 800 buf
      (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj)
      hb1 hb2
      (by rw [grp_at mem st S hSt hS 0 (by omega) st (wadd st 32) (wadd st 64) (by omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 1 (by omega) (wadd st 96) (st + 128) (wadd st 160) (by rw [wadd_small _ _ (by omega)] <;> omega) (by omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 2 (by omega) (wadd st 192) (wadd st 224) (wadd st 256) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 3 (by omega) (wadd st 288) (wadd st 320) (wadd st 352) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 4 (by omega) (wadd st 384) (wadd st 416) (wadd st 448) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 5 (by omega) (wadd st 480) (wadd st 512) (wadd st 544) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 6 (by omega) (wadd st 576) (wadd st 608) (wadd st 640) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega)]; exact (hall_iff).2 hall)
    rw [hw672] at s
    unfold dFastOk_mem at s
    simp only [swo_eq] at s
    rw [grp_at mem st S hSt hS 0 (by omega) st (wadd st 32) (wadd st 64) (by omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 1 (by omega) (wadd st 96) (st + 128) (wadd st 160) (by rw [wadd_small _ _ (by omega)] <;> omega) (by omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 2 (by omega) (wadd st 192) (wadd st 224) (wadd st 256) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 3 (by omega) (wadd st 288) (wadd st 320) (wadd st 352) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 4 (by omega) (wadd st 384) (wadd st 416) (wadd st 448) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 5 (by omega) (wadd st 480) (wadd st 512) (wadd st 544) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 6 (by omega) (wadd st 576) (wadd st 608) (wadd st 640) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega)] at s
    simp only [swar24_fold'] at s
    rw [hdst 32 (by omega), hdst 64 (by omega), hdst 96 (by omega), hdst 128 (by omega), hdst 160 (by omega),
      hdst 224 (by omega), hdst'] at s
    rw [groupsF_filter_all S 0 7 (fun k hk t ht => by rw [Nat.zero_add]; exact hall k hk t ht)]
    refine ⟨_, ?_, ⟨fastMem_words mem d A S hW h0, fastMem_lt _ _ _ _ _ _ _ _ _ hb,
      fun x hx => fastMem_out _ _ _ _ _ _ _ _ _ _ (by omega)⟩⟩
    have e : stG (st + 672) (st + 672) B st d (st + 128) helper (A ++ groupsF S 0 7) R =
        (st + 672) :: (st + 672) :: B :: st :: d :: 32 * (A.length % 8) :: (d + 1024) :: packN 32 (pend A) ::
          (st + 128) :: helper :: (d + 32 * (A.length / 8) + 224) :: 0x34d3 :: R := by
      unfold stG
      rw [List.length_append, groupsF_length, hpend, show (A.length + 8 * 7) % 8 = A.length % 8 by omega,
        show pend (A ++ groupsF S 0 7) = [] from by
          unfold pend; apply List.drop_of_length_le; rw [List.length_append, groupsF_length]; omega,
        show d + 32 * ((A.length + 8 * 7) / 8) = d + 32 * (A.length / 8) + 224 by omega]
      rfl
    rw [e]
    unfold stA fastMem
    exact s
  · have s := dFastRej E K C 1 B st d (32 * (A.length % 8)) (d + 1024)
      (packN 32 (pend A)) (st + 128) helper (d + 32 * (A.length / 8)) (0x34d3 :: R) mem 800 buf
      (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj) (by hdisj)
      hb1 hb2
      (by rw [grp_at mem st S hSt hS 0 (by omega) st (wadd st 32) (wadd st 64) (by omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 1 (by omega) (wadd st 96) (st + 128) (wadd st 160) (by rw [wadd_small _ _ (by omega)] <;> omega) (by omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 2 (by omega) (wadd st 192) (wadd st 224) (wadd st 256) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 3 (by omega) (wadd st 288) (wadd st 320) (wadd st 352) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 4 (by omega) (wadd st 384) (wadd st 416) (wadd st 448) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 5 (by omega) (wadd st 480) (wadd st 512) (wadd st 544) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 6 (by omega) (wadd st 576) (wadd st 608) (wadd st 640) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega)]; exact fun h => hrej ((hall_iff).1 h))
    rw [hw672] at s
    unfold dFastRej_mem at s
    rw [hdst 32 (by omega), hdst 64 (by omega), hdst 96 (by omega), hdst 128 (by omega), hdst 160 (by omega),
      hdst'] at s
    refine ⟨_, s, ⟨?_, ?_, fun x hx => ?_⟩⟩
    · exact words_frame _ _ d A hW (fun x hx => by
        rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
          Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
          Rec.mstore_out _ _ _ _ (by omega)])
    · exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _
        (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hb))))))
    · rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
        Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
        Rec.mstore_out _ _ _ _ (by omega)]

end W4
