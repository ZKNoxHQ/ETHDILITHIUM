/- SPDX-License-Identifier: MIT
   The whole UseHint and w1 stage of the ML-DSA-44 kernel on concrete values:
   the mask permutation (pre_sound) and the eight octets (oct_run), from the
   memory left by the transform. Byte 24t + d of the result, bit j, is bit
   (8d + j) % 6 of fold44 of the byte of coefficient 32t + (8d + j) / 6. -/
import L5b.Oct44
import MLDSA.KS.Mem

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

theorem wordAt_congr' (M M' : Nat → Nat) (a : Nat) (h : ∀ j, j < 32 → M (a + j) = M' (a + j)) :
    wordAt M a = wordAt M' a := by
  rw [wordAt_eq, wordAt_eq]
  exact wordN_congr 32 M M' a h

/-- Spec bit: bit j of output byte 24t + d. -/
def s44Bit (M : Nat → Nat) (H t d j : Nat) : Bool :=
  (fold44 (xB M H t (byteOf (32 * t + (8 * d + j) / 6)))).testBit ((8 * d + j) % 6)

theorem xB_congr (M M0 : Nat → Nat) (H t : Nat) (h : ∀ x, 24 + 256 * t ≤ x → M x = M0 x) (b : Nat) :
    xB M H t b = xB M0 H t b := by
  unfold xB vB octW
  rw [wordAt_congr' M M0 _ (fun j _ => h _ (by omega))]

def octsUpTo : Nat → List Op
  | 0 => []
  | n + 1 => octsUpTo n ++ octOps n

theorem stBody_eq : stBody = stPre ++ octsUpTo 8 := by
  simp [stBody, octsUpTo, List.append_assoc]

theorem octs_run (cd : Nat → UInt8) (H : Nat) (hH : H < 2^256) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256)
    (S : List Nat) : ∀ n, n ≤ 8 →
    ∃ M, run cd (octsUpTo n) (.running ⟨regsV ++ H :: S, M0⟩) = .running ⟨regsV ++ H :: S, M⟩ ∧
      (∀ a, M a < 256) ∧ (∀ x, 24 + 256 * n ≤ x → M x = M0 x) ∧
      ∀ t, t < n → ∀ d, d < 24 → ∀ j, j < 8 → (M (24 * t + d)).testBit j = s44Bit M0 H t d j
  | 0, _ => ⟨M0, rfl, hM0, fun _ _ => rfl, fun _ h => absurd h (Nat.not_lt_zero _)⟩
  | n + 1, hn => by
    obtain ⟨M, hr, hb, hfix, hdone⟩ := octs_run cd H hH M0 hM0 S n (by omega)
    obtain ⟨M', hr', hb', hout, hnew⟩ := oct_run n (by omega) cd H hH M hb S
    refine ⟨M', ?_, hb', ?_, ?_⟩
    · show run cd (octsUpTo n ++ octOps n) _ = _
      rw [run_append, hr, hr']
    · intro x hx
      rw [hout x (by omega), hfix x (by omega)]
    · intro t ht d hd j hj
      by_cases htn : t < n
      · rw [hout _ (by omega)]; exact hdone t htn d hd j hj
      · have e : t = n := by omega
        subst e
        rw [hnew d hd j hj, xB_congr M M0 H t hfix]
        rfl

theorem stage44_run (cd : Nat → UInt8) (M0 : Nat → Nat) (hM0 : ∀ a, M0 a < 256) (S : List Nat) :
    ∃ Hm Mf, run cd stBody (.running ⟨S, M0⟩) = .running ⟨regsV ++ Hm :: S, Mf⟩ ∧
      (∀ c, c < 256 → Hm.testBit (hpos c) = (cdword cd 2072).testBit c) ∧ (∀ a, Mf a < 256) ∧
      ∀ t, t < 8 → ∀ d, d < 24 → ∀ j, j < 8 → (Mf (24 * t + d)).testBit j = s44Bit M0 Hm t d j := by
  obtain ⟨Hm, hp, hlt, hbits⟩ := pre_sound cd M0 hM0 S
  obtain ⟨Mf, hr, hb, -, hdone⟩ := octs_run cd Hm hlt M0 hM0 S 8 (Nat.le_refl _)
  refine ⟨Hm, Mf, ?_, hbits, hb, hdone⟩
  rw [stBody_eq, run_append, hp, hr]

end MLDSA.KS.L5b
