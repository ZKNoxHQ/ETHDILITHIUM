/- SPDX-License-Identifier: MIT
   W4: `_expand` as a whole (6876 → 7887), on every wire key that the model decodes: the memory holds the expanded key
   at pk, for the three levels, the two forms of t1 and every mask. Used by `verify` (key at 132 in the calldata) and by
   `expandKey` (key at 68). -/
import W4.Pro
import W4.Expand
import W4.ModelCd

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (X4Perm)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem wholeRun (E : Env3) (K : Imms) (C : W4Code E K) (hx : K.k4 ≠ 0 → X4Perm E K.k4)
    (hcz : ∀ i, E.toEnv.cd (E.cdsize + i) = 0) (w n sel s0 ret : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (h64 : wordAt mem 64 = 352) (hmem : ∀ x, mem x < 256) (hw : w ≤ 132) (hr : ret < 2^256)
    (p : Level) (hv : K.v p ≠ 0) (x y : Nat) (hx0 : 255 ≤ x) (K0 : Key)
    (hd : Wire4x.decode (fips x y) (Wire.cdBytes E.toEnv.cd w n) = .ok (p, K0))
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call (K.h p) (encState T) = some (encState (keccakF T))) :
    n < 2^31 ∧ ∃ M rds' buf' pk, 160 ≤ pk ∧ pk < 2^20 ∧
      Run E ⟨6876, w :: n :: sel :: s0 :: ret :: S, mem, rds⟩ buf
        ⟨7887, p.l :: (p.k * p.l + 7) :: (pk + 1056 * (p.k * p.l)) :: p.k :: (p.k * p.l) :: w :: n :: (w + n) :: ret ::
          K.v p :: S, M, rds'⟩ buf' ∧
      wordAt M 192 = lenK p ∧ wordAt M 224 = pk ∧ readMem M pk (lenK p) = (serialize K0).map UInt8.toNat := by
  obtain ⟨f, _, _, h0, _, _, _, _, _⟩ := decode4_cd x y hx0 E.toEnv.cd w n 0x220 p K0 hd
  obtain ⟨f', mask, hm, h0', hmk, _, hcnt, hend, hser⟩ :=
    decode4_cd x y hx0 E.toEnv.cd w n (if f then 0xc40 else 0x220) p K0 hd
  have hff : f' = f := by
    rw [h0] at h0'
    revert h0'; cases f <;> cases f' <;> simp
  subst hff
  generalize hB : (if f' then 0xc40 else 0x220) = B at *
  have hB0 : 352 ≤ B ∧ B < 2^12 := by rw [← hB]; cases f' <;> decide
  have PO := parOK E.toEnv.cd p w mask f' B hB0.1 (by omega) (by omega) hm hmk hcnt
  have hkl : p.k ≤ 8 ∧ p.k * p.l ≤ 56 := by cases p <;> decide
  have hsz : t1Sz f' ≤ 736 := by cases f' <;> decide
  have h7 : t1Sz f' * p.k ≤ 736 * 8 := Nat.mul_le_mul hsz hkl.1
  have hrk := rk_le (mbit mask) (p.k * p.l)
  have htr : trAt p w mask ≤ w + 68 := by unfold trAt rhoAt; split <;> omega
  have hcs : csAt p w mask f' ≤ w + 68 + 64 + 736 * 8 := by unfold csAt; omega
  have hlow : trAt p w mask + 64 + t1Sz f' * p.k ≤ aAt E.toEnv.cd (parOf E.toEnv.cd p w mask f' B) (p.k * p.l) := by
    refine Nat.le_trans ?_ (pAt_le _ _ _ _).1
    show csAt p w mask f' ≤ csAt p w mask f' + _
    omega
  have hup : aAt E.toEnv.cd (parOf E.toEnv.cd p w mask f' B) (p.k * p.l) < 2^31 := by
    have := pAt_le (parOf E.toEnv.cd p w mask f' B) E.toEnv.cd
      ((parOf E.toEnv.cd p w mask f' B).cs + rk (parOf E.toEnv.cd p w mask f' B).mb (parOf E.toEnv.cd p w mask f' B).nA) (p.k * p.l)
    have e : (parOf E.toEnv.cd p w mask f' B).cs + rk (parOf E.toEnv.cd p w mask f' B).mb (parOf E.toEnv.cd p w mask f' B).nA =
      csAt p w mask f' + rk (mbit mask) (p.k * p.l) := rfl
    unfold aAt
    rw [e] at this ⊢
    omega
  rw [hend] at hlow hup
  have hn1 : n ≠ 0 := by
    intro h
    have : w < trAt p w mask + 64 + t1Sz f' * p.k := by
      have h9 : w ≤ trAt p w mask := by unfold trAt rhoAt; omega
      have : 320 * 4 ≤ t1Sz f' * p.k := Nat.mul_le_mul (by cases f' <;> decide) (by cases p <;> decide)
      omega
    omega
  have hn2 : n < 2^31 := by omega
  refine ⟨hn2, ?_⟩
  obtain ⟨m1, s1, b1, hm64, htab⟩ := proRun E K C p f' w n sel s0 ret S mem rds buf h64 hmem hn1 h0 hv
  rw [hB] at hm64
  have hvl := v_lt C p
  have hhl := h_lt C p
  obtain ⟨M, rds', buf', s2, _, hN, hpk, hkey⟩ := expandRun E K C hx hcz p w n mask B s0 sel
    (if f' then 0x220 else 96) (K.h p) ret (K.v p) f' S m1 rds buf hB0.1 (by omega) (by omega) (by omega)
    hm64 b1 hmk hm hlow hcnt (fun _ => hperm)
    (fun hf => ⟨by rw [← hB, hf]; rfl, by rw [hf]; rfl, htab hf, by omega, hr, by omega⟩)
  rw [hend] at s2
  exact ⟨M, rds', buf', B + 4480, by omega, by omega, run_trans s1 s2, hN, hpk, by rw [hkey, hser]⟩

end W4
