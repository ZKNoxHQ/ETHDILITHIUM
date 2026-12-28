/- SPDX-License-Identifier: MIT
   L23d: the values of a window of `unpack` from the symbolic check (`grp_check`): its word is the twelve fields
   of the window in the lane layout `GW`, its three stored words have the lazy lanes q + γ1 − f, and the same for
   the tail window. -/
import L23d.Lane
import L23d.Check
set_option autoImplicit false

namespace L23d
open MLDSA.KS MLDSA.KS.Evm L21c

theorem matchL_wand (ρ : Nat → Bool) (L : List Nat) (x M : Nat) (h : MatchL ρ x L) :
    MatchL ρ (wand x M) (andL L M) := matchL_and ρ L x M h

theorem addO_ok (ρ : Nat → Bool) (A B C : List Nat) (x y : Nat) (hx : MatchL ρ x A) (hy : MatchL ρ y B)
    (e : addO A B = some C) : MatchL ρ (wadd x y) C := by
  unfold addO at e
  by_cases h : (addJ false A B).2 = false ∧ (addJ false A B).1.length = 256
  · rw [if_pos h, Option.some.injEq] at e
    subst e
    have m := matchL_addJ ρ A B false x y 0 hx hy (by decide) (by decide) h.1
    rw [Nat.add_zero] at m
    have := matchL_lt ρ _ _ m
    rw [h.2] at this
    unfold wadd W
    rw [Nat.mod_eq_of_lt this]
    exact m
  · rw [if_neg h] at e; cases e

theorem tmL_ok (ρ : Nat → Bool) (W T : List Nat) (w M K O : Nat) (hw : MatchL ρ w W) (e : tmL W M K O = some T) :
    MatchL ρ (tm w M K O (2 ^ 256 - 1)) T := by
  unfold tmL at e
  cases e1 : mmL K (andL W M) with
  | none => rw [e1] at e; cases e
  | some R =>
    rw [e1, Option.map_some, Option.some.injEq] at e
    subst e
    exact matchL_wand ρ _ _ _ (matchL_mm ρ K _ _ (matchL_wand ρ _ _ _ hw) R e1)

theorem grp_ok (ρ : Nat → Bool) (W G : List Nat) (w : Nat) (hw : MatchL ρ w W) (e : grpL W = some G) :
    MatchL ρ (grp w (2 ^ 256 - 1)) G := by
  unfold grpL at e
  simp only [Bind.bind, Option.bind_eq_some_iff] at e
  obtain ⟨t1, e1, t2, e2, t3, e3, t4, e4, t5, e5, s4, e6, s3, e7, s2, e8, e9⟩ := e
  unfold grp
  exact addO_ok ρ _ _ _ _ _ (tmL_ok ρ _ _ _ _ _ _ hw e1)
    (addO_ok ρ _ _ _ _ _ (tmL_ok ρ _ _ _ _ _ _ hw e2)
      (addO_ok ρ _ _ _ _ _ (tmL_ok ρ _ _ _ _ _ _ hw e3)
        (addO_ok ρ _ _ _ _ _ (tmL_ok ρ _ _ _ _ _ _ hw e4) (tmL_ok ρ _ _ _ _ _ _ hw e5) e6) e7) e8) e9

theorem tgrp_ok (ρ : Nat → Bool) (W G : List Nat) (w : Nat) (hw : MatchL ρ w W) (e : tgrpL W = some G) :
    MatchL ρ (tgrp w (2 ^ 256 - 1)) G := by
  unfold tgrpL at e
  simp only [Bind.bind, Option.bind_eq_some_iff] at e
  obtain ⟨t1, e1, t2, e2, e3⟩ := e
  unfold tgrp
  exact addO_ok ρ _ _ _ _ _ (tmL_ok ρ _ _ _ _ _ _ hw e1) (tmL_ok ρ _ _ _ _ _ _ hw e2) e3

theorem wv_ok (cd : Nat → UInt8) (a : Nat) (ha : a + 2 < 2 ^ 256) (Wl : List Nat) (e : wvL = some Wl) :
    MatchL (rhoCd cd a) (wv cd a (a + 2)) Wl := by
  unfold wv
  have h0 := matchL_cd cd a 0
  have h2 := matchL_cd cd a 2
  rw [Nat.add_zero] at h0
  exact addO_ok _ _ _ _ _ _ (matchL_wand _ _ _ _ h0) (matchL_wand _ _ _ _ h2) e

/-- **A window matches GE.** -/
theorem win_match (cd : Nat → UInt8) (a : Nat) (ha : a + 2 < 2 ^ 256) :
    MatchL (rhoCd cd a) (grp (wv cd a (a + 2)) (2 ^ 256 - 1)) GE := by
  have h := grp_check
  cases e : wvL with
  | none => rw [e] at h; cases h
  | some Wl =>
    rw [e, Option.bind_some] at h
    exact grp_ok _ _ _ _ (wv_ok cd a ha Wl e) h

theorem tail_match (cd : Nat → UInt8) (a : Nat) (ha : a + 2 < 2 ^ 256) :
    MatchL (rhoCd cd a) (tgrp (wv cd a (a + 2)) (2 ^ 256 - 1)) TE := by
  have h := tgrp_check
  cases e : wvL with
  | none => rw [e] at h; cases h
  | some Wl =>
    rw [e, Option.bind_some] at h
    exact tgrp_ok _ _ _ _ (wv_ok cd a ha Wl e) h

/-! ### The lanes of GE and TE (checked) -/

theorem GE_len : GE.length = 256 := by unfold GE; simp
theorem TE_len : TE.length = 256 := by unfold TE; simp

theorem GE_lanes : ∀ l, l < 4 → (GE.drop (64 * l)).take 64 =
    fieldL (8 + 18 * l) 18 ++ (fieldL (8 + 18 * (l + 8)) 18 ++ (fieldL (8 + 18 * (l + 4)) 18 ++ List.replicate 10 0)) := by
  decide +kernel

theorem GE_st0 : ∀ l, l < 4 → ((andL GE M18).drop (64 * l)).take 64 = fieldL (8 + 18 * l) 18 ++ List.replicate 46 0 := by
  decide +kernel

theorem GE_st1 : ∀ l, l < 4 → ((andL (shrL 36 GE) M18).drop (64 * l)).take 64 =
    fieldL (8 + 18 * (l + 4)) 18 ++ List.replicate 46 0 := by
  decide +kernel

theorem GE_st2 : ∀ l, l < 4 → ((andL (shrL 18 GE) M18).drop (64 * l)).take 64 =
    fieldL (8 + 18 * (l + 8)) 18 ++ List.replicate 46 0 := by
  decide +kernel

theorem TE_lanes : ∀ l, l < 4 → (TE.drop (64 * l)).take 64 = fieldL (16 + 18 * l) 18 ++ List.replicate 46 0 := by
  decide +kernel

/-- Field f of the window after byte a (18 bits from bit 8 of the input at a). -/
def Fw (cd : Nat → UInt8) (a f : Nat) : Nat := bitsV (fun t => rhoCd cd a (8 + 18 * f + t)) 18

theorem Fw_lt (cd : Nat → UInt8) (a f : Nat) : Fw cd a f < 2 ^ 18 := bitsV_lt _ _

theorem wshr_eq (n x : Nat) (hn : n < 256) : wshr n x = x / 2 ^ n := by unfold wshr; rw [if_pos hn]

/-- **The values of a window**: the word g and the lazy lanes of the three stored words. -/
theorem win_vals (cd : Nat → UInt8) (a : Nat) (ha : a + 2 < 2 ^ 256) :
    grp (wv cd a (a + 2)) (2 ^ 256 - 1) = H4 (GW (Fw cd a) 0) (GW (Fw cd a) 1) (GW (Fw cd a) 2) (GW (Fw cd a) 3) ∧
    ∀ l, l < 4 →
      lane (wsub 0x81e001000000000081e001000000000081e001000000000081e001
        (wand (grp (wv cd a (a + 2)) (2 ^ 256 - 1)) M18)) l = zq - Fw cd a l ∧
      lane (wsub 0x81e001000000000081e001000000000081e001000000000081e001
        (wand (wshr 36 (grp (wv cd a (a + 2)) (2 ^ 256 - 1))) M18)) l = zq - Fw cd a (l + 4) ∧
      lane (wsub 0x81e001000000000081e001000000000081e001000000000081e001
        (wand (wshr 18 (grp (wv cd a (a + 2)) (2 ^ 256 - 1))) M18)) l = zq - Fw cd a (l + 8) := by
  have m := win_match cd a ha
  have hlt := matchL_lt _ _ _ m
  rw [GE_len] at hlt
  have lanes : ∀ l, l < 4 → lane (grp (wv cd a (a + 2)) (2 ^ 256 - 1)) l = GW (Fw cd a) l := fun l hl => by
    rw [lane_three _ _ _ m l _ _ _ (GE_lanes l hl)]
    unfold GW Fw
    rfl
  refine ⟨?_, fun l hl => ⟨?_, ?_, ?_⟩⟩
  · rw [H4_lanes _ hlt, lanes 0 (by decide), lanes 1 (by decide), lanes 2 (by decide), lanes 3 (by decide)]
  · have m0 := matchL_wand _ _ _ M18 m
    have hl0 := matchL_lt _ _ _ m0
    rw [andL_length, GE_len] at hl0
    have e : ∀ l, l < 4 → lane (wand (grp (wv cd a (a + 2)) (2 ^ 256 - 1)) M18) l = Fw cd a l := fun l hl => by
      rw [lane_one _ _ _ m0 l _ (GE_st0 l hl)]; unfold Fw; rfl
    rw [zq_lanes _ hl0 (fun l hl => by rw [e l hl]; exact Fw_lt _ _ _) l hl, e l hl]
  · have m0 := matchL_wand _ _ _ M18 (matchL_shr _ 36 _ _ m)
    rw [← wshr_eq 36 _ (by decide)] at m0
    have hl0 := matchL_lt _ _ _ m0
    rw [andL_length, show (shrL 36 GE).length = 256 by simp [shrL, GE_len]] at hl0
    have e : ∀ l, l < 4 → lane (wand (wshr 36 (grp (wv cd a (a + 2)) (2 ^ 256 - 1))) M18) l = Fw cd a (l + 4) :=
      fun l hl => by rw [lane_one _ _ _ m0 l _ (GE_st1 l hl)]; unfold Fw; rfl
    rw [zq_lanes _ hl0 (fun l hl => by rw [e l hl]; exact Fw_lt _ _ _) l hl, e l hl]
  · have m0 := matchL_wand _ _ _ M18 (matchL_shr _ 18 _ _ m)
    rw [← wshr_eq 18 _ (by decide)] at m0
    have hl0 := matchL_lt _ _ _ m0
    rw [andL_length, show (shrL 18 GE).length = 256 by simp [shrL, GE_len]] at hl0
    have e : ∀ l, l < 4 → lane (wand (wshr 18 (grp (wv cd a (a + 2)) (2 ^ 256 - 1))) M18) l = Fw cd a (l + 8) :=
      fun l hl => by rw [lane_one _ _ _ m0 l _ (GE_st2 l hl)]; unfold Fw; rfl
    rw [zq_lanes _ hl0 (fun l hl => by rw [e l hl]; exact Fw_lt _ _ _) l hl, e l hl]

/-- Field l of the tail window after byte a + 1 (src − 1 = a). -/
def Ft (cd : Nat → UInt8) (a l : Nat) : Nat := bitsV (fun t => rhoCd cd a (16 + 18 * l + t)) 18

/-- **The values of the tail window.** -/
theorem tail_vals (cd : Nat → UInt8) (a : Nat) (ha : a + 2 < 2 ^ 256) :
    tgrp (wv cd a (a + 2)) (2 ^ 256 - 1) = H4 (Ft cd a 0) (Ft cd a 1) (Ft cd a 2) (Ft cd a 3) ∧
    ∀ l, l < 4 → lane (wsub 0x81e001000000000081e001000000000081e001000000000081e001
        (tgrp (wv cd a (a + 2)) (2 ^ 256 - 1))) l = zq - Ft cd a l := by
  have m := tail_match cd a ha
  have hlt := matchL_lt _ _ _ m
  rw [TE_len] at hlt
  have lanes : ∀ l, l < 4 → lane (tgrp (wv cd a (a + 2)) (2 ^ 256 - 1)) l = Ft cd a l := fun l hl => by
    rw [lane_one _ _ _ m l _ (TE_lanes l hl)]; unfold Ft; rfl
  refine ⟨?_, fun l hl => ?_⟩
  · rw [H4_lanes _ hlt, lanes 0 (by decide), lanes 1 (by decide), lanes 2 (by decide), lanes 3 (by decide)]
  · rw [zq_lanes _ hlt (fun l hl => by rw [lanes l hl]; exact bitsV_lt _ _) l hl, lanes l hl]

end L23d
