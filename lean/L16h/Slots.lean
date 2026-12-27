/- SPDX-License-Identifier: MIT
   L16h: the challenge slots of the tail of DFS44G3 / DFS44G3C (kernel.py `SIGNS`, the 256 slots of 7 bytes at 256).
   Slot `sidx k` (= 4 (k mod 64) + 3 − k / 64) holds coefficient k of the challenge as minus its residue times
   2^32 (`encB`); a draw copies the slot of the drawn index to the slot of i, then the sign constant (at 0 or 8)
   to the slot of the drawn index (`chStep`), which is Noble's `insertN`. -/
import L16g.Mem
import L5e.Draw44
import MLDSA.KS.Rec.Stage

set_option autoImplicit false

namespace L16h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2
open MLDSA.KS.Dec (bt)
open L16g.T (mcopyM mcopyM_in mcopyM_out)

/-- The slot of coefficient k. -/
def sidx (k : Nat) : Nat := 4 * (k % 64) + 3 - k / 64

theorem sidx_lt (k : Nat) (hk : k < 256) : sidx k < 256 := by unfold sidx; omega

theorem sidx_inj (a b : Nat) (ha : a < 256) (hb : b < 256) (h : sidx a = sidx b) : a = b := by
  unfold sidx at h; omega

/-- Minus the residue of a signed coefficient. -/
def negrep (x : Int) : Nat := (q - Ball.repr x) % q

theorem negrep_lt (x : Int) : negrep x < q := Nat.mod_lt _ (by decide)

/-- Byte t of a slot holding v · 2^32 (7 bytes, big-endian). -/
def encB (v t : Nat) : Nat :=
  if t = 0 then v / 65536 % 256 else if t = 1 then v / 256 % 256 else if t = 2 then v % 256 else 0

/-- The slots hold the signed polynomial p. -/
def SlotRep (m : Nat → Nat) (p : Ball.Signed) : Prop :=
  ∀ k, k < 256 → ∀ t, t < 7 → m (256 + 7 * sidx k + t) = encB (negrep (p k)) t

/-- The two sign constants of kernel.py at 0 (c = 1: q − 1) and 8 (c = −1: 1). -/
def SgnOK (m : Nat → Nat) : Prop := ∀ t, t < 7 → m t = encB 8380416 t ∧ m (8 + t) = encB 1 t

/-- One draw: the slot of d to dst, then the sign constant at s to the slot of d. -/
def chStep (m : Nat → Nat) (dst d s : Nat) : Nat → Nat :=
  mcopyM (mcopyM m dst (wadd 256 (wmul 7 d)) 7) (wadd 256 (wmul 7 d)) s 7

theorem slot_addr (d : Nat) (hd : d < 256) : wadd 256 (wmul 7 d) = 256 + 7 * d := by
  unfold wadd wmul W
  have h1 : 7 * d < 2 ^ 256 := Nat.lt_of_lt_of_le (by omega : 7 * d < 1792) (by decide)
  rw [Nat.mod_eq_of_lt h1, Nat.mod_eq_of_lt (Nat.lt_of_lt_of_le (by omega : 256 + 7 * d < 2048) (by decide))]

theorem negrep_sign (s : Nat) : negrep (1 - 2 * ((s % 2 : Nat) : Int)) = if s % 2 = 0 then 8380416 else 1 := by
  have h : s % 2 = 0 ∨ s % 2 = 1 := by omega
  rcases h with h | h <;> rw [h] <;> decide

theorem step_rep (m : Nat → Nat) (p : Ball.Signed) (i j s : Nat) (hi : i < 256) (hj : j < 256)
    (R : SlotRep m p) (G : SgnOK m) :
    SlotRep (chStep m (256 + 7 * sidx i) (sidx j) (8 * (s % 2))) (Ball.insertN i j s p) ∧
      SgnOK (chStep m (256 + 7 * sidx i) (sidx j) (8 * (s % 2))) := by
  have hsi := sidx_lt i hi
  have hsj := sidx_lt j hj
  unfold chStep
  rw [slot_addr _ hsj]
  constructor
  · intro k hk t ht
    have hsk := sidx_lt k hk
    unfold Ball.insertN
    by_cases hkj : k = j
    · subst hkj
      rw [if_pos rfl, mcopyM_in _ _ _ _ _ ht, mcopyM_out _ _ _ _ _ (Or.inl (by omega)), negrep_sign]
      have h : s % 2 = 0 ∨ s % 2 = 1 := by omega
      rcases h with h | h
      · rw [h, if_pos rfl, Nat.mul_zero, Nat.zero_add]; exact (G t ht).1
      · rw [h, if_neg (by decide)]; exact (G t ht).2
    · have hne : sidx k ≠ sidx j := fun e => hkj (sidx_inj _ _ hk hj e)
      rw [if_neg hkj, mcopyM_out _ _ _ _ _ (by omega)]
      by_cases hki : k = i
      · subst hki
        rw [if_pos rfl, mcopyM_in _ _ _ _ _ ht]
        exact R j hj t ht
      · have hne' : sidx k ≠ sidx i := fun e => hki (sidx_inj _ _ hk hi e)
        rw [if_neg hki, mcopyM_out _ _ _ _ _ (by omega)]
        exact R k hk t ht
  · intro t ht
    rw [mcopyM_out _ _ _ _ _ (Or.inl (by omega)), mcopyM_out _ _ _ _ _ (Or.inl (by omega)),
      mcopyM_out _ _ _ _ _ (Or.inl (by omega)), mcopyM_out _ _ _ _ _ (Or.inl (by omega))]
    exact G t ht

/-- The 39 draws from a = 0: destination 956 + 28 a (the slot of 217 + a), drawn slot D a, sign address S a. -/
def chIt (D S : Nat → Nat) : Nat → Nat → (Nat → Nat) → (Nat → Nat)
  | _, 0, m => m
  | a, n + 1, m => chIt D S (a + 1) n (chStep m (956 + 28 * a) (D a) (S a))

theorem dst_eq (a : Nat) (ha : a < 39) : 956 + 28 * a = 256 + 7 * sidx (217 + a) := by unfold sidx; omega

theorem insertN_mod2 (i j s : Nat) (p : Ball.Signed) : Ball.insertN i j (s % 2) p = Ball.insertN i j s p := by
  funext k; unfold Ball.insertN; rw [Nat.mod_mod]

/-- **The draws replay SampleInBall**: with D a the slot of the draw js a and S a the address of its sign
    constant, the slots after the draws a .. a + n − 1 hold `foldN44` of the slots before. -/
theorem chIt_rep (js ss D S : Nat → Nat) (n : Nat) : ∀ (a : Nat) (m : Nat → Nat) (p : Ball.Signed), a + n ≤ 39 →
    (∀ i, a ≤ i → i < a + n → js i < 256 ∧ D i = sidx (js i) ∧ S i = 8 * (ss i % 2)) →
    SlotRep m p → SgnOK m → SlotRep (chIt D S a n m) (L5e.foldN44 js ss a n p) ∧ SgnOK (chIt D S a n m) := by
  induction n with
  | zero => intro a m p _ _ R G; exact ⟨R, G⟩
  | succ n ih =>
    intro a m p hn h R G
    obtain ⟨h1, h2, h3⟩ := h a (Nat.le_refl _) (by omega)
    have st := step_rep m p (217 + a) (js a) (ss a) (by omega) (by omega) R G
    rw [← dst_eq a (by omega), ← h2, ← h3] at st
    exact ih (a + 1) _ _ (by omega) (fun i hi1 hi2 => h i (by omega) (by omega)) st.1 st.2

end L16h
