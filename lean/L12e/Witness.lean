/- SPDX-License-Identifier: MIT
   L12e: non-vacuity.
   * No new hypothesis structure on the deployed system: the theorems of Kernel.lean and Words.lean assume L12d's
     `FwdCode65` (witnessed by `L12d.fwdCode65_nonvacuous`) and the calldata facts of L12d's `fwd65_dec` /
     `fwd65_raw`. `Sim` (Abs.lean) is the simulation relation of the abstract interpreter; it is instantiated in
     the proof of `body65` (`hsim`) for every input that meets KS's body hypotheses, and those hypotheses are the
     conclusions of `fwd65_dec` / `fwd65_raw`.
   * `fwd65_raw_fires`: the challenge path on the zero challenge (calldata of 2055 zero bytes).
   * `cdIn65_range`, `fwd65_resp_fires`: a 644-byte calldata whose 256 fields are all 2^19 is in range, and the
     response path returns its forward NTT; `fwd65_resp_words_fires`: the same, in the matrix lane layout. -/
import L12e.Words
import L12d.Witness

set_option autoImplicit false

namespace L12e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Fwd MLDSA.KS.Dec L12d

theorem wordN_zero (k a : Nat) : wordN k (fun _ => 0) a = 0 := by
  induction k with
  | zero => rfl
  | succ k ih => rw [wordN_succ, ih]

theorem cdword_zero (a : Nat) : cdword (fun _ => (0 : UInt8)) a = 0 := by
  rw [cdword_eq]; exact wordN_zero 32 a

theorem fwd65_raw_fires :
    ∃ m', Reach3 (fwdW (fun _ => 0) 2055) (.run ⟨0, [], fun _ => 0, 0⟩, 0)
      (.ret (fwdOut fun k => (transformE false (fun _ => 0)).getD k 0), m') := by
  have hraw : ∀ n, n < 64 → cdword (fwdW (fun _ => 0) 2055).toEnv.cd (32 * n) =
      Inv.pk ((fun _ => 0) (4 * n)) ((fun _ => 0) (4 * n + 1)) ((fun _ => 0) (4 * n + 2)) ((fun _ => 0) (4 * n + 3)) := by
    intro n _
    show cdword (fun _ => 0) (32 * n) = Inv.pk 0 0 0 0
    rw [cdword_zero]; rfl
  exact fwd65_raw_full (fwdW (fun _ => 0) 2055) (fwdCode65_nonvacuous _ 2055) (by decide) (by decide) (by decide)
    (fun _ => 0) (fun _ _ => by decide) hraw [] (fun _ => 0) 0

/-- 644 bytes of calldata: four bytes, then the response bytes `f`. -/
def cdR (f : Nat → Nat) : Nat → UInt8 := fun i =>
  if i < 4 then 0 else if i < 644 then (f (i - 4)).toUInt8 else 0

/-- Every field 2^19: bit 20 k + 19 of the response. -/
def bytesIn (j : Nat) : Nat := (List.range 8).foldl (fun a b => if (8 * j + b) % 20 = 19 then a + 2^b else a) 0

def cdIn65 : Nat → UInt8 := cdR bytesIn

set_option maxRecDepth 100000 in
theorem cdIn65_range : ZRange cdIn65 := by
  unfold ZRange
  decide +kernel

theorem cdIn65_tail (i : Nat) (hi : 644 ≤ i) : (fwdW cdIn65 644).toEnv.cd i = 0 := by
  show cdR bytesIn i = 0
  unfold cdR
  rw [if_neg (by omega), if_neg (by omega)]

theorem fwd65_resp_fires :
    ∃ m', Reach3 (fwdW cdIn65 644) (.run ⟨0, [], fun _ => 0, 0⟩, 0)
      (.ret (fwdOut fun k => (transformE false (zcoef cdIn65)).getD k 0), m') :=
  (fwd65_resp (fwdW cdIn65 644) (fwdCode65_nonvacuous _ 644) rfl cdIn65_tail [] (fun _ => 0) 0).1 cdIn65_range

theorem fwd65_resp_words_fires :
    ∃ B m', Reach3 (fwdW cdIn65 644) (.run ⟨0, [], fun _ => 0, 0⟩, 0) (.ret B, m') ∧ B.length = 3080 ∧
      ∀ n o, n < 64 → o < 2 → wordN 32 (fun x => B.getD x 0) (48 * n + 24 * o) % 2^192 =
        (transformE false (zcoef cdIn65)).getD (4 * n + o) 0 + (transformE false (zcoef cdIn65)).getD (4 * n + 2 + o) 0 * 2^64 :=
  fwd65_resp_words (fwdW cdIn65 644) (fwdCode65_nonvacuous _ 644) rfl cdIn65_tail cdIn65_range [] (fun _ => 0) 0

end L12e
