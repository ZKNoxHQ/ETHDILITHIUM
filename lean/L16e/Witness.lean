/- SPDX-License-Identifier: MIT
   L16e: non-vacuity. The representation `Rep` is inhabited (`rep_zW`, `rep_idM`); the hypotheses of `last_bytes`
   / `inv_w1` are only M < 2^256; the junction-word hypothesis `hD` of `row_w1` holds in a memory that holds the
   key contract's words at ZS (`row_hyp_nonvacuous`), for every response family f with fields ≤ q + γ1 and every
   key Â, and then `row_w1` fires (`row_w1_fires`). -/
import L16e.Row
set_option autoImplicit false

namespace L16e
open MLDSA MLDSA.KS MLDSA.KS.Evm L16c

/-- The 64 words W idx stored at ZS + 32 idx (in order) on a zero memory. -/
def memOf (W : Nat → Nat) (n : Nat) : Nat → Nat :=
  mstoreAll (fun _ => 0) ((List.range n).map fun idx => (ZS + 32 * idx, W idx))

theorem Dw_memOf (W : Nat → Nat) (idx : Nat) (hW : W idx < 2 ^ 256) : ∀ n, idx < n → Dw (memOf W n) idx = W idx := by
  intro n
  induction n with
  | zero => intro h; omega
  | succ n ih =>
    intro h
    unfold memOf
    rw [List.range_succ, List.map_append]
    by_cases hn : idx = n
    · subst hn
      unfold Dw
      rw [wordAt_eq]
      simp only [List.map_cons, List.map_nil]
      rw [read_last _ _ [] _ _ _ _ (Nat.le_refl _) (by omega) (by simp)]
      rw [show ZS + 32 * idx + 32 - (ZS + 32 * idx) - 32 = 0 by omega, Nat.pow_zero, Nat.div_one]
      exact Nat.mod_eq_of_lt (by simpa using hW)
    · have := ih (by omega)
      unfold memOf at this
      unfold Dw at this ⊢
      rw [wordAt_eq] at this ⊢
      rw [mstoreAll_append, ← this]
      apply wordN_congr
      intro i hi
      simp only [List.map_cons, List.map_nil]
      show mstore _ (ZS + 32 * n) (W n) (ZS + 32 * idx + i) = _
      unfold mstore
      rw [if_neg (by omega)]

theorem bword_lt (a : L16a.Elt) (h : ∀ u, u < 4 → a u < L16a.q) : L16a.B * L16a.word a < 2 ^ 256 := by
  have h0 := h 0 (by decide); have h1 := h 1 (by decide); have h2 := h 2 (by decide); have h3 := h 3 (by decide)
  unfold L16a.word L16a.B; unfold L16a.q at h0 h1 h2 h3
  simp only [Nat.reducePow] at *
  omega

theorem slabOut_lt (f : Nat → Nat → Nat) (hf : ∀ j x, x < 256 → f j x ≤ L16a.A_IN) (Ahat : Nat → Nat → Nat → Nat)
    (i idx : Nat) (hidx : idx < 64) :
    L16a.slabOut (fun j n => L16a.fwdE (L16a.xword (f j)) n)
      (fun n i j => L16a.slabConst (L16a.fromNtt (Ahat i j) n) n) i idx < 2 ^ 256 := by
  have e1 := L16a.slabOut_congr (fun j n => L16a.fwdE (L16a.xword (f j)) n)
    (fun j n => L16a.B * L16a.word (L16a.forward (fun x => (L16a.q - f j x % L16a.q) % L16a.q) n))
    (fun n i j => L16a.slabConst (L16a.fromNtt (Ahat i j) n) n) (fun j n hn => L16a.fwdE_spec (f j) (hf j) n hn) i idx
  have e2 := L16a.slabOut_red (fun j n => L16a.forward (fun x => (L16a.q - f j x % L16a.q) % L16a.q) n)
    (fun n i j => L16a.fromNtt (Ahat i j) n) (fun j n u _ => L16a.ssum_lt _ _ u) i idx hidx
  calc _ = _ := e1
    _ = _ := e2
    _ < 2 ^ 256 := bword_lt _ (fun u _ => L16a.red_lt _ u)

/-- The junction-word hypothesis of `row_w1` is satisfiable, for every f (fields ≤ q + γ1) and Â. -/
theorem row_hyp_nonvacuous (f : Nat → Nat → Nat) (hf : ∀ j x, x < 256 → f j x ≤ L16a.A_IN)
    (Ahat : Nat → Nat → Nat → Nat) (i : Nat) :
    ∃ m : Nat → Nat, ∀ idx, idx < 64 → Dw m idx = L16a.slabOut (fun j n => L16a.fwdE (L16a.xword (f j)) n)
      (fun n i j => L16a.slabConst (L16a.fromNtt (Ahat i j) n) n) i idx :=
  ⟨memOf (fun idx => L16a.slabOut (fun j n => L16a.fwdE (L16a.xword (f j)) n)
      (fun n i j => L16a.slabConst (L16a.fromNtt (Ahat i j) n) n) i idx) 64,
    fun idx hidx => Dw_memOf _ idx (slabOut_lt f hf Ahat i idx hidx) 64 hidx⟩

/-- `row_w1` fires on that memory (zero responses, any key, any hint word). -/
theorem row_w1_fires (Ahat : Nat → Nat → Nat → Nat) (i M : Nat) (hM : M < 2 ^ 256) :
    ∃ m : Nat → Nat, ∀ d, d < 192 →
      mstoreAll m (lastSto (fun v => extWord (S16a.invN (Dw m) v) (slotOf v)) M) d =
        packN 6 ((List.range 256).map fun k => hintNoble .l44 (rowW (fun _ _ => 0) Ahat i k) (M.testBit k)) /
          2 ^ (8 * d) % 256 := by
  have hf : ∀ j x, x < 256 → (fun _ _ => 0 : Nat → Nat → Nat) j x ≤ L16a.A_IN := fun _ _ _ => Nat.zero_le _
  obtain ⟨m, hm⟩ := row_hyp_nonvacuous (fun _ _ => 0) hf Ahat i
  exact ⟨m, fun d hd => row_w1 (fun _ _ => 0) hf Ahat i m hm M hM d hd⟩

theorem rep_nonvacuous : Rep (fun _ => false) zW 0 := rep_zW _

end L16e
