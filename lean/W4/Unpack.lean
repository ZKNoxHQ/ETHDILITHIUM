/- SPDX-License-Identifier: MIT
   W4: `unpack23` (1665), the 23-bit words of the calldata, for its two callers (t1 and A). -/
import W4.Paths
import L6c.Mixed

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

theorem wU1_mem_eq (E : Env3) (mem : Nat → Nat) (y0 y1 : Nat) :
    wU1_mem E mem y0 y1 = wordsMem mem y0 [Wire.grp E.toEnv.cd y1] := by
  unfold wU1_mem
  rw [swo_eq, swo_eq, swo_eq, wshr72]
  rfl

theorem wU8_mem_eq (E : Env3) (mem : Nat → Nat) (y1 y2 : Nat) (h1 : y1 + 256 < 2^256) (h2 : y2 + 184 < 2^256) :
    wU8_mem E mem y1 y2 = wordsMem mem y1 ((List.range 8).map fun j => Wire.grp E.toEnv.cd (y2 + 23 * j)) := by
  have a1 : ∀ c, c ≤ 224 → wadd y1 c = y1 + c := fun c hc => wadd_of_lt _ _ (by omega)
  have a2 : ∀ c, c ≤ 161 → wadd y2 c = y2 + c := fun c hc => wadd_of_lt _ _ (by omega)
  unfold wU8_mem
  simp (disch := omega) only [swo_eq, wshr72, a1, a2]
  rfl

theorem wAE_mem_eq (E : Env3) (mem : Nat → Nat) (y2 y7 : Nat) (h2 : y2 + 1056 < 2^256) (h7 : y7 + 736 < 2^256) :
    wAE_mem E mem y2 y7 = wordsMem mem y2 (polyWords E.toEnv.cd y7) := by
  have a2 : ∀ c, c ≤ 1024 → wadd y2 c = y2 + c := fun c hc => wadd_of_lt _ _ (by omega)
  have a7 : ∀ c, c ≤ 713 → wadd y7 c = y7 + c := fun c hc => wadd_of_lt _ _ (by omega)
  unfold wAE_mem
  simp (disch := omega) only [swo_eq, wshr72, a2, a7]
  rfl

theorem u1Loop (E : Env3) (K : Imms) (C : W4Code E K) (e : Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (he : e < 2^200) :
    ∀ (r p : Nat) (mem : Nat → Nat), 32 * r ≤ e → p + 23 * r < 2^200 →
      Run E ⟨1711, (e - 32 * r) :: p :: e :: S, mem, rds⟩ buf
        ⟨1711, e :: (p + 23 * r) :: e :: S, wordsMem mem (e - 32 * r) (grpsL E.toEnv.cd p r), rds⟩ buf
  | 0, p, mem, _, _ => by
    simp only [Nat.mul_zero, Nat.sub_zero, Nat.add_zero, grpsL_zero, wordsMem]
    exact MLDSA.KS.Wire.run_refl E _ _
  | r + 1, p, mem, h1, h2 => by
    have s := wU1 E K C (e - 32 * (r + 1)) p e S mem rds buf (by rw [if_pos (by omega)]; decide)
    rw [wadd_small _ _ (by omega), wadd_small _ _ (by omega), show e - 32 * (r + 1) + 32 = e - 32 * r by omega,
      wU1_mem_eq] at s
    have r2 := u1Loop E K C e S rds buf he r (p + 23)
      (wordsMem mem (e - 32 * (r + 1)) [Wire.grp E.toEnv.cd p]) (by omega) (by omega)
    rw [show p + 23 + 23 * r = p + 23 * (r + 1) by omega] at r2
    have e2 : grpsL E.toEnv.cd p (r + 1) = [Wire.grp E.toEnv.cd p] ++ grpsL E.toEnv.cd (p + 23) r := by
      rw [grpsL_succ]; rfl
    rw [e2, wordsMem_append, show e - 32 * (r + 1) + 32 * [Wire.grp E.toEnv.cd p].length = e - 32 * r by
      simp; omega]
    exact run_trans s r2

theorem u8Loop (E : Env3) (K : Imms) (C : W4Code E K) (e r0 : Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (he : e < 2^200) (hr0 : r0 < 8) :
    ∀ (m p : Nat) (mem : Nat → Nat), 32 * (8 * m + r0) ≤ e → p + 184 * m < 2^200 →
      Run E ⟨1702, (e - 224) :: (e - 32 * (8 * m + r0)) :: p :: e :: S, mem, rds⟩ buf
        ⟨1702, (e - 224) :: (e - 32 * r0) :: (p + 184 * m) :: e :: S,
          wordsMem mem (e - 32 * (8 * m + r0)) (grpsL E.toEnv.cd p (8 * m)), rds⟩ buf
  | 0, p, mem, _, _ => by
    simp only [Nat.mul_zero, Nat.zero_add, Nat.add_zero, grpsL_zero, wordsMem]
    exact MLDSA.KS.Wire.run_refl E _ _
  | m + 1, p, mem, h1, h2 => by
    have s := wU8 E K C (e - 224) (e - 32 * (8 * (m + 1) + r0)) p e S mem rds buf (by rw [if_pos (by omega)]; decide)
    rw [wadd_small _ _ (by omega), wadd_small _ _ (by omega),
      show e - 32 * (8 * (m + 1) + r0) + 256 = e - 32 * (8 * m + r0) by omega,
      wU8_mem_eq _ _ _ _ (by omega) (by omega), ← grpsL_range] at s
    have r2 := u8Loop E K C e r0 S rds buf
      he hr0 m (p + 184) (wordsMem mem (e - 32 * (8 * (m + 1) + r0)) (grpsL E.toEnv.cd p 8)) (by omega) (by omega)
    rw [show p + 184 + 184 * m = p + 184 * (m + 1) by omega, wordsMem_append2 _ _ _ _ _ (by
      rw [grpsL_length]; omega), show 184 = 23 * 8 from rfl, ← grpsL_add,
      show 8 + 8 * m = 8 * (m + 1) by omega] at r2
    exact run_trans s r2

/-- unpack23 of the last r words before e, from p, up to its return. -/
theorem unpackRun (E : Env3) (K : Imms) (C : W4Code E K) (e r p : Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (mem : Nat → Nat) (he : e < 2^200) (hr : 32 * r ≤ e) (hp : p + 23 * r < 2^200) (her : 224 ≤ e) :
    Run E ⟨1665, p :: (e - 32 * r) :: e :: S, mem, rds⟩ buf
      ⟨1711, e :: (p + 23 * r) :: e :: S, wordsMem mem (e - 32 * r) (grpsL E.toEnv.cd p r), rds⟩ buf := by
  have r0 := wUIn E K C p (e - 32 * r) e S mem rds buf
  rw [wneg224 _ her (by omega)] at r0
  have r1 := u8Loop E K C e (r % 8) S rds buf he (Nat.mod_lt _ (by decide)) (r / 8) p mem (by omega) (by omega)
  rw [show 8 * (r / 8) + r % 8 = r by omega] at r1
  have x1 := wU8Out E K C (e - 224) (e - 32 * (r % 8))
    ((p + 184 * (r / 8)) :: e :: S) (wordsMem mem (e - 32 * r) (grpsL E.toEnv.cd p (8 * (r / 8)))) rds buf
    (by rw [if_neg (by omega)])
  have r2 := u1Loop E K C e S rds buf he (r % 8) (p + 184 * (r / 8))
    (wordsMem mem (e - 32 * r) (grpsL E.toEnv.cd p (8 * (r / 8)))) (by omega) (by omega)
  have r3 := run_trans r0 (run_trans r1 (run_trans x1 r2))
  rw [wordsMem_append2 _ _ _ _ _ (by rw [grpsL_length]; omega), show 184 * (r / 8) = 23 * (8 * (r / 8)) by omega,
    ← grpsL_add, show 8 * (r / 8) + r % 8 = r by omega, show p + 23 * (8 * (r / 8)) + 23 * (r % 8) = p + 23 * r by omega] at r3
  exact r3

end W4
