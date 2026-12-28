/- SPDX-License-Identifier: MIT
   L6c: the fast path of derive (3233): a block whose 56 fields are all below q, written in 7 words when the
   pending word is empty and 8 words at least remain; otherwise 7 words are written and then overwritten. -/
import L6c.Group

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem grp_at (mem : Nat → Nat) (st : Nat) (S : Nat → Nat) (h : StAt mem st S) (hS : ∀ i, S i < 2^64)
    (g : Nat) (hg : g < 7) (a b c : Nat) (ha : a = st + 32 * (3 * g)) (hb : b = st + 32 * (3 * g + 1))
    (hc : c = st + 32 * (3 * g + 2)) :
    wor (wor (wordAt mem a) (wshl 64 (wordAt mem b))) (wshl 128 (wordAt mem c)) = grp S g := by
  rw [ha, hb, hc, h _ (by omega), h _ (by omega), h _ (by omega)]
  exact group3 _ _ _ (hS _) (hS _) (hS _)

theorem swar24_fold' (G : Nat) :
    swarStep (swarStep (wadd (wand G 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff)
      (wmul 0xffffffff (wand 0x7fffff7fffff7fffff7fffff000000000000000000000000 G)))
      0xffffffffffff00000000000000000000ffffffffffff000000000000 0xffff)
      0xffffff0000000000ffffff0000000000ffffff0000000000ffffff000000 255 = packN 32 (restF G 0 8) := by
  rw [restF_eq, ← swar24_eq]
  show swarStep (swarStep (sw1' G) _ _) _ _ = _
  rw [sw1'_eq]
  rfl

theorem over1 (G : Nat) :
    wadd 0x1fff001fff001fff001fff001fff001fff001fff001fff (wand G 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff) &&&
      0x800000800000800000800000800000800000800000800000 = 0 ↔ ∀ t, t < 8 → cf G t < q := by
  rw [← over_iff, show wand G 0x7fffff7fffff7fffff7fffff7fffff7fffff7fffff7fffff = m24 G from and_mask24 G,
    wadd_small _ _ (by have := m24_lt G; omega), Nat.add_comm]

theorem groupsF_length (S : Nat → Nat) : ∀ g n, (groupsF S g n).length = 8 * n
  | _, 0 => rfl
  | g, n + 1 => by
    rw [groupsF, List.length_append, restF_length, groupsF_length S (g + 1) n]
    omega

theorem groupsF_filter_all (S : Nat → Nat) :
    ∀ g n, (∀ k, k < n → ∀ t, t < 8 → cf (grp S (g + k)) t < q) → (groupsF S g n).filter (· < q) = groupsF S g n
  | _, 0, _ => rfl
  | g, n + 1, h => by
    rw [groupsF, List.filter_append, filter_all _ (by simpa using h 0 (by omega)),
      groupsF_filter_all S (g + 1) n (fun k hk t ht => by rw [show g + 1 + k = g + (k + 1) by omega]; exact h _ (by omega) t ht)]

/-- One word of a fresh group, when no field is pending. -/
theorem words_store0 (mem : Nat → Nat) (d a : Nat) (A F : List Nat) (h : Words mem d A) (h0 : A.length % 8 = 0)
    (hF : F.length = 8) (ha : a = d + 32 * (A.length / 8)) :
    Words (mstore mem a (packN 32 F)) d (A ++ F) := by
  have := words_store mem d A F h (by rw [List.length_append, hF]; omega)
  rw [chunk_join _ _ hF, show 8 - A.length % 8 = 8 by omega, List.take_of_length_le (by omega),
    show pend A = [] from by unfold pend; exact List.drop_of_length_le (by omega), List.nil_append] at this
  rw [ha]; exact this

def fastMem (mem : Nat → Nat) (a v0 v1 v2 v3 v4 v5 v6 : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore (mstore (mstore mem a v0) (a + 32) v1) (a + 64) v2) (a + 96) v3)
    (a + 128) v4) (a + 160) v5) (a + 192) v6

theorem fastMem_out (mem : Nat → Nat) (a v0 v1 v2 v3 v4 v5 v6 x : Nat) (h : x < a ∨ a + 224 ≤ x) :
    fastMem mem a v0 v1 v2 v3 v4 v5 v6 x = mem x := by
  unfold fastMem
  rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Rec.mstore_out _ _ _ _ (by omega)]

theorem fastMem_lt (mem : Nat → Nat) (a v0 v1 v2 v3 v4 v5 v6 : Nat) (hb : ∀ x, mem x < 256) :
    ∀ x, fastMem mem a v0 v1 v2 v3 v4 v5 v6 x < 256 := by
  unfold fastMem
  exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _
    (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ hb))))))

theorem fastMem_words (mem : Nat → Nat) (d : Nat) (A : List Nat) (S : Nat → Nat) (h : Words mem d A)
    (h0 : A.length % 8 = 0) :
    Words (fastMem mem (d + 32 * (A.length / 8)) (packN 32 (restF (grp S 0) 0 8)) (packN 32 (restF (grp S 1) 0 8))
      (packN 32 (restF (grp S 2) 0 8)) (packN 32 (restF (grp S 3) 0 8)) (packN 32 (restF (grp S 4) 0 8))
      (packN 32 (restF (grp S 5) 0 8)) (packN 32 (restF (grp S 6) 0 8))) d (A ++ groupsF S 0 7) := by
  have l := restF_length
  have e : A ++ groupsF S 0 7 = A ++ restF (grp S 0) 0 8 ++ restF (grp S 1) 0 8 ++ restF (grp S 2) 0 8 ++
      restF (grp S 3) 0 8 ++ restF (grp S 4) 0 8 ++ restF (grp S 5) 0 8 ++ restF (grp S 6) 0 8 := by
    simp only [groupsF, List.append_assoc, List.append_nil]
  rw [e]
  unfold fastMem
  have w1 := words_store0 mem d _ A _ h h0 (l (grp S 0)) rfl
  have w2 := words_store0 _ d (d + 32 * (A.length / 8) + 32) _ _ w1 (by simp only [List.length_append, l]; omega)
    (l (grp S 1)) (by simp only [List.length_append, l]; omega)
  have w3 := words_store0 _ d (d + 32 * (A.length / 8) + 64) _ _ w2 (by simp only [List.length_append, l]; omega)
    (l (grp S 2)) (by simp only [List.length_append, l]; omega)
  have w4 := words_store0 _ d (d + 32 * (A.length / 8) + 96) _ _ w3 (by simp only [List.length_append, l]; omega)
    (l (grp S 3)) (by simp only [List.length_append, l]; omega)
  have w5 := words_store0 _ d (d + 32 * (A.length / 8) + 128) _ _ w4 (by simp only [List.length_append, l]; omega)
    (l (grp S 4)) (by simp only [List.length_append, l]; omega)
  have w6 := words_store0 _ d (d + 32 * (A.length / 8) + 160) _ _ w5 (by simp only [List.length_append, l]; omega)
    (l (grp S 5)) (by simp only [List.length_append, l]; omega)
  exact words_store0 _ d (d + 32 * (A.length / 8) + 192) _ _ w6 (by simp only [List.length_append, l]; omega)
    (l (grp S 6)) (by simp only [List.length_append, l]; omega)

theorem or7 (M x0 x1 x2 x3 x4 x5 x6 : Nat) :
    wand M (wor (wor (wor (wor (wor (wor x0 x1) x2) x3) x4) x5) x6) = 0 ↔
      ((((((x0 &&& M = 0 ∧ x1 &&& M = 0) ∧ x2 &&& M = 0) ∧ x3 &&& M = 0) ∧ x4 &&& M = 0) ∧ x5 &&& M = 0) ∧
        x6 &&& M = 0) := by
  rw [wand, wor, wor, wor, wor, wor, wor, Nat.and_comm, Nat.and_or_distrib_right, Nat.and_or_distrib_right,
    Nat.and_or_distrib_right, Nat.and_or_distrib_right, Nat.and_or_distrib_right, Nat.and_or_distrib_right]
  simp only [Nat.or_eq_zero_iff]

/-- The fast path, both ways. -/
theorem fastPath (E : Env3) (v44 v65 v87 h44 h65 h87 : Nat) (C : WireCode E v44 v65 v87 h44 h65 h87)
    (B st d helper : Nat) (R : List Nat) (rds : Nat) (buf : List Nat) (S : Nat → Nat)
    (hS : ∀ i, S i < 2^64) (hst : st + 800 ≤ d) (hd : d + 2048 < 2^256)
    (A : List Nat) (mem : Nat → Nat) (h0 : A.length % 8 = 0) (hk : A.length / 8 < 25) (hW : Words mem d A)
    (hb : ∀ x, mem x < 256) (hSt : StAt mem st S) :
    ((∀ k, k < 7 → ∀ t, t < 8 → cf (grp S k) t < q) → ∃ mem',
      Run E ⟨3233, stG st (st + 672) B st d (st + 128) helper A R, mem, rds⟩ buf
        ⟨2786, stG (st + 672) (st + 672) B st d (st + 128) helper (A ++ (groupsF S 0 7).filter (· < q)) R, mem', rds⟩ buf ∧
      Post mem mem' d A (A ++ (groupsF S 0 7).filter (· < q))) ∧
    (¬(∀ k, k < 7 → ∀ t, t < 8 → cf (grp S k) t < q) → ∃ mem',
      Run E ⟨3233, stG st (st + 672) B st d (st + 128) helper A R, mem, rds⟩ buf
        ⟨2786, stG st (st + 672) B st d (st + 128) helper A R, mem', rds⟩ buf ∧ Post mem mem' d A A) := by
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
  refine ⟨fun hall => ?_, fun hrej => ?_⟩
  · have s := dFastOk E v44 v65 v87 h44 h65 h87 C st (st + 672) B st d (32 * (A.length % 8)) (d + 1024)
      (packN 32 (pend A)) (st + 128) helper (d + 32 * (A.length / 8)) (0x162c :: R) mem rds buf
      (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega))
      (by rw [grp_at mem st S hSt hS 0 (by omega) st (wadd st 32) (wadd st 64) (by omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 1 (by omega) (wadd st 96) (st + 128) (wadd st 160) (by rw [wadd_small _ _ (by omega)] <;> omega) (by omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 2 (by omega) (wadd st 192) (wadd st 224) (wadd st 256) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 3 (by omega) (wadd st 288) (wadd st 320) (wadd st 352) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 4 (by omega) (wadd st 384) (wadd st 416) (wadd st 448) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 5 (by omega) (wadd st 480) (wadd st 512) (wadd st 544) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 6 (by omega) (wadd st 576) (wadd st 608) (wadd st 640) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega)]; exact (hall_iff).2 hall)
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
          (st + 128) :: helper :: (d + 32 * (A.length / 8) + 224) :: 0x162c :: R := by
      unfold stG
      rw [List.length_append, groupsF_length, hpend, show (A.length + 8 * 7) % 8 = A.length % 8 by omega,
        show pend (A ++ groupsF S 0 7) = [] from by
          unfold pend; apply List.drop_of_length_le; rw [List.length_append, groupsF_length]; omega,
        show d + 32 * ((A.length + 8 * 7) / 8) = d + 32 * (A.length / 8) + 224 by omega]
      rfl
    rw [e]
    unfold stG fastMem
    exact s
  · have s := dFastRej E v44 v65 v87 h44 h65 h87 C st (st + 672) B st d (32 * (A.length % 8)) (d + 1024)
      (packN 32 (pend A)) (st + 128) helper (d + 32 * (A.length / 8)) (0x162c :: R) mem rds buf
      (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega)) (by first | omega | (simp only [wadd, W]; omega))
      (by rw [grp_at mem st S hSt hS 0 (by omega) st (wadd st 32) (wadd st 64) (by omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 1 (by omega) (wadd st 96) (st + 128) (wadd st 160) (by rw [wadd_small _ _ (by omega)] <;> omega) (by omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 2 (by omega) (wadd st 192) (wadd st 224) (wadd st 256) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 3 (by omega) (wadd st 288) (wadd st 320) (wadd st 352) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 4 (by omega) (wadd st 384) (wadd st 416) (wadd st 448) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 5 (by omega) (wadd st 480) (wadd st 512) (wadd st 544) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega),
    grp_at mem st S hSt hS 6 (by omega) (wadd st 576) (wadd st 608) (wadd st 640) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega) (by rw [wadd_small _ _ (by omega)] <;> omega)]; exact fun h => hrej ((hall_iff).1 h))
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

end L6c
