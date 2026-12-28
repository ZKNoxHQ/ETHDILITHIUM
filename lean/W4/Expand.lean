/- SPDX-License-Identifier: MIT
   W4: the whole expansion (7385 → 7887): the memory at pk holds the bytes of the expanded key of the model. -/
import W4.Mid
import W4.ALoop
import L6c.Expand44D

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (X4Perm)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem expandRun (E : Env3) (K : Imms) (C : W4Code E K) (hx : K.k4 ≠ 0 → X4Perm E K.k4)
    (hcz : ∀ i, E.toEnv.cd (E.cdsize + i) = 0) (p : Level) (w n mask B s0 sel y2 helper a b : Nat) (f : Bool)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hB0 : 352 ≤ B) (hB1 : B < 2^64) (hw : w < 2^63)
    (hn : n < 2^63) (h64 : wordAt mem 64 = B) (hb : ∀ x, mem x < 256)
    (hmk : mask = MLDSA.big (Wire.cdBytes E.toEnv.cd (w + 1) ((p.k * p.l + 7) / 8))) (hm : mask < 2 ^ (p.k * p.l))
    (hlen : trAt p w mask + 64 + t1Sz f * p.k ≤ w + n)
    (hcnt : ∀ j, j < p.k * p.l → mbit mask j = false → (parOf E.toEnv.cd p w mask f B).cnt E.toEnv.cd j ≠ 0)
    (hperm : mask ≠ 2 ^ (p.k * p.l) - 1 →
      ∀ T, (∀ i, T i < 2^64) → E.toEnv.call helper (encState T) = some (encState (keccakF T)))
    (hf1 : f = true → B = 0xc40 ∧ y2 = 0x220 ∧ TabOK mem ∧ helper < 2^256 ∧ a < 2^256 ∧ b < 2^256) :
    ∃ m' rds' buf',
      Run E ⟨7385, s0 :: sel :: y2 :: f.toNat :: p.l :: p.k :: w :: n :: helper :: a :: b :: S, mem, rds⟩ buf
        ⟨7887, p.l :: (p.k * p.l + 7) :: (B + 4480 + 1056 * (p.k * p.l)) :: p.k :: (p.k * p.l) :: w :: n ::
          aAt E.toEnv.cd (parOf E.toEnv.cd p w mask f B) (p.k * p.l) :: a :: b :: S, m', rds'⟩ buf' ∧
      (∀ x, m' x < 256) ∧ wordAt m' 192 = lenK p ∧ wordAt m' 224 = B + 4480 ∧
      readMem m' (B + 4480) (lenK p) = keyBytes E.toEnv.cd p w mask f (parOf E.toEnv.cd p w mask f B) := by
  obtain ⟨m1, r1, H1, hT1⟩ := hdrRun E K C p w mask B s0 sel y2 f.toNat (n :: helper :: a :: b :: S) mem rds buf hcz hB0 hB1
    hw h64 hb hmk
  obtain ⟨m2, r2, b2, f2, t2, tr2⟩ := midRun E K C p w n mask B y2 helper a b f S m1 rds buf hB0 hB1 hw hn H1.sB H1.bytes hmk hm hlen
    (fun hf => by
      obtain ⟨g1, g2, g3, g4⟩ := hf1 hf
      refine ⟨g1, g2, fun j hj => ?_, g4⟩
      rw [Rec.wordAt_congr m1 mem _ (fun i hi => H1.frame _ (by omega) (by omega) (by omega) (by omega))]
      exact g3 j hj)
  have w2 : ∀ x, 64 ≤ x → x + 32 ≤ B + 4480 → wordAt m2 x = wordAt m1 x := fun x h1 h2 =>
    Rec.wordAt_congr _ _ _ (fun j hj => f2 _ (by omega) (by omega))
  have PO := parOK E.toEnv.cd p w mask f B hB0 hB1 hw hm hmk hcnt
  have hmw := maskW_big E.toEnv.cd p w
  rw [← hmk] at hmw
  have hex : (∃ g, g < p.k * p.l ∧ mbit mask g = false) → mask ≠ 2 ^ (p.k * p.l) - 1 := by
    rintro ⟨g, hg, h⟩ he
    unfold mbit at h
    have h2 := of_decide_eq_false h
    have := Nat.testBit_two_pow_sub_one (p.k * p.l) g
    rw [← he, Nat.testBit_eq_decide_div_mod_eq, decide_eq_true hg] at this
    exact h2 (of_decide_eq_true this)
  obtain ⟨m3, rd3, bf3, r3, b3, W3, F3⟩ := aRun E K C hx hcz (parOf E.toEnv.cd p w mask f B) PO helper n a b S
    (fun h => hperm (hex h)) m2 rds buf ⟨b2, by rw [w2 224 (by decide) (by omega)]; exact H1.spk,
      by rw [w2 320 (by decide) (by omega)]; exact H1.sB⟩
    (fun h i hi => by
      show wordAt m2 (B + 3520 + 32 * i) = _
      rw [w2 _ (by omega) (by omega)]; exact hT1 (hex h) i hi)
    (fun g _ => by
      show mbit mask g = _
      rw [show maskW E.toEnv.cd ((parOf E.toEnv.cd p w mask f B).nA + 7) (parOf E.toEnv.cd p w mask f B).w = mask from hmw,
        Nat.testBit_eq_decide_div_mod_eq]
      rfl)
    (by rw [show maskW E.toEnv.cd ((parOf E.toEnv.cd p w mask f B).nA + 7) (parOf E.toEnv.cd p w mask f B).w = mask from hmw]
        exact hm)
    (show 0 < p.k * p.l by cases p <;> decide)
  have ew : ∀ x, (x + 32 ≤ 256 ∧ 192 ≤ x) → wordAt m3 x = wordAt m2 x := fun x h =>
    Rec.wordAt_congr _ _ _ (fun j hj => F3 _ (by left; omega))
  refine ⟨m3, rd3, bf3, run_trans r1 (run_trans r2 r3), b3, ?_, ?_, ?_⟩
  · rw [ew _ (by decide), w2 _ (by decide) (by omega)]; exact H1.sN
  · rw [ew _ (by decide), w2 _ (by decide) (by omega)]; exact H1.spk
  · have eL : lenK p = 1056 * (p.k * p.l) + (1056 * p.k + 96) := by unfold lenK; omega
    have F3' : ∀ x, B + 4480 + 1056 * (p.k * p.l) ≤ x → m3 x = m2 x := fun x hx => F3 x (Or.inr hx)
    rw [eL, readMem_add, readMem_add]
    unfold keyBytes
    congr 1
    · exact readMem_polys m3 b3 _ (fun j => pW_length _ _ _ _) _ _ W3
    congr 1
    · refine readMem_polys m3 b3 _ (fun j => t1Words_ptr _ _ _) p.k _ (fun j hj => ?_)
      have := t2 j hj
      rw [show B + 4480 + 1056 * (p.k * p.l) + 1056 * j = B + 4480 + 1056 * (p.k * p.l + j) by omega]
      exact wordsAt_frame _ _ _ _ this (fun x hx _ => F3' x (by omega))
    · unfold TrMem at tr2
      rw [← tr2, show B + 4480 + 1056 * (p.k * p.l) + 1056 * p.k = B + 4480 + 1056 * (p.k * p.l + p.k) by omega]
      exact readMem_congr _ _ _ _ (fun i _ => F3' _ (by omega))

end W4
