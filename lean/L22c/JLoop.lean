/- SPDX-License-Identifier: MIT
   L22c: the first loop of `dilithiumCore2DotPacked` (pc 4029): for j < 4, `zp[j].length = 64` and the forward
   transform of z_j into zs + 4096 j (KS2 `ntt`, return 4407). -/
import L22c.GlueLem
import L22c.PGlue
set_option autoImplicit false

namespace L22c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L19f L19f.EthMLDSA L20f L21c

theorem frame1 {lo a b : Nat} {m m' : Nat → Nat} (h : Frame lo [(a, b)] m m') (x : Nat) (h1 : lo ≤ x)
    (h2 : x < a ∨ b ≤ x) : m' x = m x :=
  h x h1 (by intro r hr; simp only [List.mem_singleton] at hr; subst hr; exact h2)

theorem frame2 {lo a b c d : Nat} {m m' : Nat → Nat} (h : Frame lo [(a, b), (c, d)] m m') (x : Nat) (h1 : lo ≤ x)
    (h2 : x < a ∨ b ≤ x) (h3 : x < c ∨ d ≤ x) : m' x = m x :=
  h x h1 (by
    intro r hr
    simp only [List.mem_cons, List.mem_nil_iff, or_false] at hr
    rcases hr with rfl | rfl
    · exact h2
    · exact h3)

theorem ite_lt_zero (a b : Nat) (h : ¬ a < b) : (if a < b then 1 else 0) = 0 := by rw [if_neg h]

theorem ite_ite_lt (a b : Nat) (h : a < b) : (if (if a < b then 1 else 0) = 0 then 1 else 0) = 0 := by
  rw [if_pos h]; rfl

/-- The stack of the first loop head. -/
def jStack (n F cp pk zp hm : Nat) (S : List Nat) : List Nat :=
  n :: (F + 32) :: cp :: (F + 0xb20) :: pk :: zp :: hm :: 2887 :: (F + tabSize) :: S

theorem jloop (E : Env3) (C : ECode E) (Tab : (Nat → Nat) → Nat → Prop) (Split : (Nat → Nat) → Nat → Array Nat → Prop)
    (Acc : (Nat → Nat) → Nat → Poly → Prop) (Ex : (Nat → Nat) → Nat → Nat → Nat → Prop) (K : KS2 E Tab Split Acc Ex)
    (S : List Nat) (mem1 : Nat → Nat) (rds : Nat) (buf : List Nat) (F zp cp hm pk x : Nat)
    (hT : Tab mem1 F) (hz0 : 96 ≤ zp) (hzc : zp + 0x6540 ≤ F) (hF : F + 0x20000 < 2 ^ 32)
    (hzl : wordAt mem1 zp = 4)
    (hzr : ∀ j, j < 4 → wordAt mem1 (zp + 32 + 32 * j) = zp + 2176 + 4096 * j ∧
      Packed mem1 (zp + 2176 + 4096 * j) (fz x j)) :
    ∀ n, n ≤ 4 → ∃ mem', Run E ⟨4029, jStack 0 F cp pk zp hm S, mem1, rds⟩ buf ⟨4029, jStack n F cp pk zp hm S, mem', rds⟩ buf ∧
      Tab mem' F ∧ (∀ j, j < n → Split mem' (F + tabSize + 4096 * j) (zvec x j)) ∧
      (∀ y, 64 ≤ y → (∀ j, j < n → (y < zp + 2176 + 4096 * j + 32 ∨ zp + 2176 + 4096 * j + 2080 ≤ y) ∧
        (y < F + tabSize + 4096 * j ∨ F + tabSize + 4096 * j + 4096 ≤ y)) → mem' y = mem1 y) := by
  intro n
  induction n with
  | zero =>
    intro _
    exact ⟨mem1, L21d.run_refl E _ buf, hT, fun j hj => absurd hj (by omega), fun y _ _ => rfl⟩
  | succ n ih =>
    intro hn
    obtain ⟨m, r, hT', hS, hU⟩ := ih (by omega)
    unfold tabSize at *
    have hzl' : wordAt m zp = 4 := by
      rw [wordAt_agree mem1 m zp (fun y h1 h2 => hU y (by omega) (fun j hj => ⟨by omega, by omega⟩))]; exact hzl
    have hp : wordAt m (zp + 32 + 32 * n) = zp + 2176 + 4096 * n := by
      rw [wordAt_agree mem1 m _ (fun y h1 h2 => hU y (by omega) (fun j hj => ⟨by omega, by omega⟩))]
      exact (hzr n (by omega)).1
    have hP : Packed m (zp + 2176 + 4096 * n) (fz x n) :=
      packed_agree mem1 m _ _ (fun y h1 h2 => hU y (by omega) (fun j hj => ⟨by omega, by omega⟩)) (hzr n (by omega)).2
    have ea : wadd (wadd (wshl 5 n) zp) 32 = zp + 32 + 32 * n := idx_addr n zp (by omega) (by omega)
    have ed : wadd (F + 0x1220) (wshl 12 n) = F + 0x1220 + 4096 * n := by
      rw [wshl_c 12 n (by decide) (by omega), L21d.wadd_s _ _ (by omega)]; omega
    have g := gJ E C n (F + 32) cp (F + 0xb20) pk zp hm (F + 0x1220) S m rds buf (L21d.lt_if _ _ (by omega))
      (by rw [hzl']; exact ite_ite_lt _ _ (by omega))
      (by rw [ea, hp, hP.1]; decide)
      (by rw [hzl']; exact ite_ite_lt _ _ (by omega))
      (by rw [ed]; exact ite_lt_zero _ _ (by omega))
    rw [ea, hp, ed] at g
    obtain ⟨m2, r2, hSp, hFr⟩ := K.ntt 4407 (Or.inl rfl)
      (n :: 1 :: (F + 32) :: cp :: (F + 0xb20) :: pk :: zp :: hm :: 2887 :: (F + 0x1220) :: S) m rds buf F
      (zp + 2176 + 4096 * n) (F + 0x1220 + 4096 * n) (fz x n) hT' hP (fun k _ => fz_lt x n k) (by omega) (by omega)
      (by omega) (by omega) (by unfold tabSize; omega) (by unfold L21c.Disj; omega) (by unfold L21c.Disj tabSize; omega)
      (by unfold L21c.Disj tabSize; omega)
    have g2 := gJr E C n (F + 32) cp (F + 0xb20) pk zp hm (F + 0x1220) S m2 rds buf
    rw [L21d.wadd_s n 1 (by omega)] at g2
    refine ⟨m2, run_trans r (run_trans g (run_trans r2 g2)), ?_, ?_, ?_⟩
    · exact K.tab_local m m2 F hT' (fun y h1 h2 => by unfold tabSize at h2; exact frame2 hFr y (by omega) (by omega) (by omega))
    · intro j hj
      by_cases hjn : j < n
      · exact K.split_local m m2 _ _ (hS j hjn) (fun y h1 h2 => frame2 hFr y (by omega) (by omega) (by omega))
      · have : j = n := by omega
        subst this
        exact hSp
    · intro y hy hr
      have h1 := (hr n (by omega)).1
      have h2 := (hr n (by omega)).2
      rw [frame2 hFr y hy (by omega) (by omega)]
      exact hU y hy (fun j hj => hr j (by omega))

end L22c
