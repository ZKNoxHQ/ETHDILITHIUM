/- SPDX-License-Identifier: MIT
   L16h: generic facts for the tail: words read at an offset, words given by their bytes, the forward kernel's and
   the key contract's words depend only on the 64 (resp. 5 × 64) input words they read, the ids of the forward
   outputs. -/
import L16g.Tail
import L16a.Spec
import MLDSA.KS.Host.Mem
import MLDSA.KS.RowCode

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2
open MLDSA.KS.Dec (bt)
open MLDSA.KS.Q (wordBytes)

/-- A word read at a + b is the word read at b from a. -/
theorem wordAt_shift (m : Nat → Nat) (a b : Nat) : wordAt m (a + b) = wordAt (fun x => m (a + x)) b := by
  unfold wordAt
  congr 1
  funext acc i
  rw [Nat.add_assoc]

/-- A word whose bytes are those of `wordBytes v`. -/
theorem word_of_rm (m : Nat → Nat) (a v : Nat) (hv : v < 2 ^ 256) (h : readMem m a 32 = wordBytes v) :
    wordAt m a = v := by
  apply Rec.wordAt_bytes _ _ _ hv
  intro j hj
  have e : (readMem m a 32).getD j 0 = (wordBytes v).getD j 0 := by rw [h]
  rw [Q.rm_getD m a 32 j hj, Host.wordBytes_getD _ _ hj] at e
  exact e

/-- The reply `readMem (mstore m 0 v) 0 32`. -/
theorem reply_eq (m : Nat → Nat) (v : Nat) : readMem (mstore m 0 v) 0 32 = wordBytes v := Host.rm_mstore m 0 v

theorem phaseU_lt (x : Nat) : L16a.phaseU x < 2 ^ 256 := by
  unfold L16a.phaseU
  exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)

/-! Congruences of the word-level spec. -/

theorem zdft8_mod (inv : Bool) (x : Nat → Nat) (k : Nat) :
    L16a.zdft8 inv x k = L16a.zdft8 inv (fun j => x (j % 8)) k := rfl

theorem zdft8_congr (inv : Bool) (x x' : Nat → Nat) (h : ∀ j, j < 8 → x j = x' j) (k : Nat) :
    L16a.zdft8 inv x k = L16a.zdft8 inv x' k := by
  rw [zdft8_mod inv x, zdft8_mod inv x']
  have e : (fun j => x (j % 8)) = (fun j => x' (j % 8)) := funext fun j => h _ (Nat.mod_lt _ (by decide))
  rw [e]

theorem fwdT2_congr (X X' : Nat → Nat) (h : ∀ v, v < 64 → X v = X' v) (k b : Nat) (hb : b < 8) :
    L16a.fwdT2 X k b = L16a.fwdT2 X' k b := by
  show L16a.lifted b L16a.K2 (L16a.LIFT1 * L16a.NP)
      (L16a.mulmod (L16a.phaseU (L16a.zdft8 false (L16a.fwdIn1 X b) k)) (L16a.fwdTwiddle k b)) =
    L16a.lifted b L16a.K2 (L16a.LIFT1 * L16a.NP)
      (L16a.mulmod (L16a.phaseU (L16a.zdft8 false (L16a.fwdIn1 X' b) k)) (L16a.fwdTwiddle k b))
  have H : ∀ a, a < 8 → L16a.fwdIn1 X b a = L16a.fwdIn1 X' b a := by
    intro a ha
    show L16a.lifted a L16a.K1 (L16a.LIFT1 * L16a.NP) (L16a.mulmod (X (8 * a + b)) (L16a.fwdTwist (8 * a + b))) =
      L16a.lifted a L16a.K1 (L16a.LIFT1 * L16a.NP) (L16a.mulmod (X' (8 * a + b)) (L16a.fwdTwist (8 * a + b)))
    rw [h (8 * a + b) (by omega)]
  rw [zdft8_congr false _ _ H k]

theorem fwdE_congr (X X' : Nat → Nat) (h : ∀ v, v < 64 → X v = X' v) (n : Nat) :
    L16a.fwdE X n = L16a.fwdE X' n := by
  show L16a.phaseU (L16a.zdft8 false (fun b => L16a.fwdT2 X (n % 8) b) (n / 8)) =
    L16a.phaseU (L16a.zdft8 false (fun b => L16a.fwdT2 X' (n % 8) b) (n / 8))
  rw [zdft8_congr false _ _ (fun b hb => fwdT2_congr X X' h (n % 8) b hb) (n / 8)]

theorem slabOut_congr (E E' : Nat → Nat → Nat) (C : Nat → Nat → Nat → Nat)
    (h : ∀ j n, j < 5 → n < 64 → E j n = E' j n) (i idx : Nat) :
    L16a.slabOut E C i idx = L16a.slabOut E' C i idx := by
  show L16a.phaseU (L16a.zdft8 true (L16a.slabIn E C (idx % 8) i) (idx / 8)) =
    L16a.phaseU (L16a.zdft8 true (L16a.slabIn E' C (idx % 8) i) (idx / 8))
  have H : ∀ k, k < 8 → L16a.slabIn E C (idx % 8) i k = L16a.slabIn E' C (idx % 8) i k := by
    intro k hk
    have hn : idx % 8 + 8 * k < 64 := by have := Nat.mod_lt idx (show 8 > 0 by decide); omega
    have F : ∀ G : Nat → Nat → Nat, L16a.slabIn G C (idx % 8) i k = L16a.lifted k L16a.SK (L16a.SLIFT * L16a.NP)
        (L16a.add256 (L16a.add256 (L16a.add256 (L16a.add256
          (L16a.mulmod (G 0 (idx % 8 + 8 * k)) (C (idx % 8 + 8 * k) i 0))
          (L16a.mulmod (G 1 (idx % 8 + 8 * k)) (C (idx % 8 + 8 * k) i 1)))
          (L16a.mulmod (G 2 (idx % 8 + 8 * k)) (C (idx % 8 + 8 * k) i 2)))
          (L16a.mulmod (G 3 (idx % 8 + 8 * k)) (C (idx % 8 + 8 * k) i 3)))
          (L16a.mulmod (G 4 (idx % 8 + 8 * k)) (C (idx % 8 + 8 * k) i 4))) := fun _ => rfl
    rw [F E, F E', h 0 _ (by decide) hn, h 1 _ (by decide) hn, h 2 _ (by decide) hn, h 3 _ (by decide) hn,
      h 4 _ (by decide) hn]
  rw [zdft8_congr true _ _ H (idx / 8)]

/-- The ids of the 64 forward outputs. -/
theorem fwdE_ids : ∀ n, n < 64 → ¬ (L16b.fwdE.getD n 0 < 93) ∧ L16b.fwdE.idxOf (L16b.fwdE.getD n 0) = n := by
  decide

/-- The value of forward output n in `fwdVal`. -/
theorem fwdVal_out (ρ X : Nat → Nat) (n : Nat) (hn : n < 64) :
    L16b.fwdVal ρ X (.v (L16b.fwdE.getD n 0)) = L16b.S16a.fwdE X n := by
  obtain ⟨h1, h2⟩ := fwdE_ids n hn
  show (if L16b.fwdE.getD n 0 < 93 then _ else _) = _
  rw [if_neg h1, h2]

end L16h
