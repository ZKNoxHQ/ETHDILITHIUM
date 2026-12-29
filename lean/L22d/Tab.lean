/- SPDX-License-Identifier: MIT
   L22d: conjunct 1 of the split, `_tablesDot` writes `_TW_DOT`. The memory `tdRun_mem` that L21d read off the
   bytecode is the store list `stW` of the length word and the 144 words of `twDot` at the free pointer F
   (`tdRun_stW`, by unfolding), and a store list reads back word for word (`stW_read`). -/
import L22d.Split
set_option autoImplicit false

namespace L22d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L21d L21d.K

/-- Consecutive word stores of the list L from F + o (the address F itself when o = 0, as in the bytecode). -/
def stW (m : Nat → Nat) (F : Nat) : Nat → List Nat → (Nat → Nat)
  | _, [] => m
  | o, v :: L => stW (mstore m (if o = 0 then F else wadd F o) v) F (o + 32) L

theorem stW_addr (F o : Nat) (h : F + o < 2 ^ 256) : (if o = 0 then F else wadd F o) = F + o := by
  by_cases h0 : o = 0
  · rw [if_pos h0, h0, Nat.add_zero]
  · rw [if_neg h0]; exact Nat.mod_eq_of_lt h

/-- Reads below the first store see the original memory. -/
theorem stW_below (F : Nat) : ∀ (L : List Nat) (m : Nat → Nat) (o x : Nat), F + o + 32 * L.length < 2 ^ 256 →
    x + 32 ≤ F + o → wordAt (stW m F o L) x = wordAt m x
  | [], m, o, x, _, _ => rfl
  | v :: L, m, o, x, h, hx => by
    simp only [List.length_cons] at h
    show wordAt (stW (mstore m (if o = 0 then F else wadd F o) v) F (o + 32) L) x = _
    rw [stW_below F L _ (o + 32) x (by omega) (by omega), stW_addr F o (by omega), rd_ne _ _ _ _ (by omega)]

/-- **A store list reads back word for word.** -/
theorem stW_read (F : Nat) : ∀ (L : List Nat) (m : Nat → Nat) (o i : Nat), F + o + 32 * L.length < 2 ^ 256 →
    i < L.length → wordAt (stW m F o L) (F + o + 32 * i) = L.getD i 0 % 2 ^ 256
  | [], m, o, i, _, hi => by simp at hi
  | v :: L, m, o, i, h, hi => by
    simp only [List.length_cons] at h hi
    show wordAt (stW (mstore m (if o = 0 then F else wadd F o) v) F (o + 32) L) _ = _
    rcases i with _ | i
    · rw [stW_below F L _ (o + 32) _ (by omega) (by omega), stW_addr F o (by omega), Nat.mul_zero, Nat.add_zero,
        rd_same]
      rfl
    · rw [show F + o + 32 * (i + 1) = F + (o + 32) + 32 * i by omega, stW_read F L _ (o + 32) i (by omega) (by omega)]
      rfl

/-- The memory of `_tablesDot` read off the bytecode is the store list of `0x1200 :: twDot` at F. -/
theorem tdRun_stW (E : Env3) (y0 : Nat) (mem : Nat → Nat) :
    tdRun_mem E y0 mem = stW (tdRun_m2 E y0 mem) (wordAt mem 64) 0 (0x1200 :: twDot) := by
  rfl

theorem twDot_length : twDot.length = 144 := by decide

theorem twDot_lt : twDot.all (fun x => decide (x < 2 ^ 256)) = true := by decide

theorem twDot_getD_lt (i : Nat) : twDot.getD i 0 < 2 ^ 256 := by
  rw [List.getD_eq_getElem?_getD]
  cases h : twDot[i]? with
  | none => show 0 < 2 ^ 256; exact Nat.two_pow_pos 256
  | some x =>
    have hm : x ∈ twDot := List.mem_of_getElem? h
    have := List.all_eq_true.mp twDot_lt x hm
    simpa using this

/-- What `_tablesDot` leaves at its allocation is the table in mathematical form. -/
theorem tdRun_tabM (E : Env3) (y0 : Nat) (mem : Nat → Nat) (F : Nat) (hF : wordAt mem 64 = F)
    (h1 : F + tabSize < 2 ^ 32) : TabM (tdRun_mem E y0 mem) F := by
  unfold tabSize at h1
  rw [tdRun_stW, hF]
  refine ⟨?_, ?_⟩
  · have := stW_read F (0x1200 :: twDot) (tdRun_m2 E y0 mem) 0 0
      (by rw [List.length_cons, twDot_length]; omega) (by simp)
    simpa using this
  · intro i hi
    have := stW_read F (0x1200 :: twDot) (tdRun_m2 E y0 mem) 0 (i + 1)
      (by rw [List.length_cons, twDot_length]; omega) (by rw [List.length_cons, twDot_length]; omega)
    rw [show F + 0 + 32 * (i + 1) = F + 32 + 32 * i by omega] at this
    rw [this]
    show twDot.getD i 0 % 2 ^ 256 = _
    exact Nat.mod_eq_of_lt (twDot_getD_lt i)

/-- `TabM` only depends on [F, F + tabSize). -/
theorem tabM_local (mem mem' : Nat → Nat) (F : Nat) (h : TabM mem F) (hag : Agree F (F + tabSize) mem mem') :
    TabM mem' F := by
  unfold tabSize at hag
  obtain ⟨h0, h1⟩ := h
  refine ⟨?_, ?_⟩
  · rw [← h0]; exact wordAt_ext _ _ _ (fun x a b => hag x (by omega) (by omega))
  · intro i hi
    rw [← h1 i hi]; exact wordAt_ext _ _ _ (fun x a b => hag x (by omega) (by omega))

/-- **`L22d.arith_tables`**: conjunct 1 of the split, for every environment. -/
theorem arith_tables (E : Env3) : TabOK E := by
  rintro mem F ⟨mem0, hF, _, h1, hag⟩
  exact tabM_local _ _ F (tdRun_tabM E 3996 mem0 F hF h1) hag

/-- Non-vacuity of `TabM`: the memory `_tablesDot` leaves. -/
theorem tabM_witness (E : Env3) (mem : Nat → Nat) (F : Nat) (hF : wordAt mem 64 = F) (h0 : 96 ≤ F)
    (h1 : F + tabSize < 2 ^ 32) : TabM (tdRun_mem E 3996 mem) F :=
  arith_tables E _ F (tabR_witness E mem F hF h0 h1)

end L22d
