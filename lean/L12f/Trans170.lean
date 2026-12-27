/- SPDX-License-Identifier: MIT
   L12f: from the output template of one round (formulas `chiF`, valuation of the lanes before the round) to the
   input template of the next one (atoms, valuation of the lanes after `kRound`), for the templates of the generic
   helper (`tmplF`: L2's layout with every slot alive). Lanes 25 to 63 of the valuation (here the sponge's offset
   word, lanes 60 to 63) are unchanged (L2b's `extL`). -/
import L12f.Tmpl170

set_option autoImplicit false

namespace L12f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Helper MLDSA.KS.Host

theorem wlen_slotSegs (F : Nat → Form) (rc r l : Nat) : wlen (slotSegs F rc r l) = 64 := by
  unfold slotSegs
  split
  · rw [wlen_mergeS, wlen_units]; simp
  · rfl

theorem cellAt_slotSegs (F : Nat → Form) (rc r l j : Nat) (hj : j < 64) :
    cellAt (slotSegs F rc r l) j = slotCell F rc r l j := by
  unfold slotSegs slotCell
  split
  · rw [cellAt_mergeS, cellAt_units _ _ j (by simp [hj])]
    simp
  · simp [cellAt, hj]

/-- Slot s of word t. -/
def slotF (F : Nat → Form) (rc r t s : Nat) : List Seg := slotSegs F rc r ((LAYOUT.getD t []).getD s 0)

theorem tmplF_blk (F : Nat → Form) (rc r t : Nat) (ht : t < 7) :
    tmplF F rc r t = mergeS (slotF F rc r t 0 ++ slotF F rc r t 1 ++ slotF F rc r t 2 ++ slotF F rc r t 3) := by
  unfold tmplF
  match t, ht with
  | 0, _ | 1, _ | 2, _ | 3, _ | 4, _ | 5, _ | 6, _ => simp [slotF, LAYOUT]

theorem wlen_tmplF (F : Nat → Form) (rc r t : Nat) (ht : t < 7) : wlen (tmplF F rc r t) = 256 := by
  rw [tmplF_blk F rc r t ht, wlen_mergeS, wlen_append, wlen_append, wlen_append]
  simp only [slotF, wlen_slotSegs]

theorem cellAt_tmplF (F : Nat → Form) (rc r t p : Nat) (ht : t < 7) (hp : p < 256) :
    cellAt (tmplF F rc r t) p = slotCell F rc r ((LAYOUT.getD t []).getD (p / 64) 0) (p % 64) := by
  rw [tmplF_blk F rc r t ht, cellAt_mergeS]
  simp only [cellAt_append, wlen_append, slotF, wlen_slotSegs]
  rw [← cellAt_slotSegs F rc r _ (p % 64) (Nat.mod_lt _ (by decide))]
  by_cases h0 : p < 64
  · rw [if_pos (by omega), if_pos (by omega), if_pos h0, show p / 64 = 0 by omega, Nat.mod_eq_of_lt h0]
  · by_cases h1 : p < 128
    · rw [if_pos (by omega), if_pos (by omega), if_neg h0, show p / 64 = 1 by omega, show p % 64 = p - 64 by omega]
    · by_cases h2 : p < 192
      · rw [if_pos (by omega), if_neg h1, show p / 64 = 2 by omega, show p % 64 = p - (64 + 64) by omega]
      · rw [if_neg (by omega), show p / 64 = 3 by omega, show p % 64 = p - (64 + 64 + 64) by omega]

theorem word_trans170 (a : Array UInt64) (G : Nat → Nat) (c : UInt64) (r t x : Nat) (hr : r < 64) (ht : t < 7)
    (h : WordOK (ρA (extL a G)) x (tmplF chiF c.toNat r t)) :
    WordOK (ρA (extL (kRound a c) G)) x (tmplF atomF 0 r t) := by
  obtain ⟨h1, h2, h3⟩ := h
  refine ⟨h1, wlen_tmplF _ _ _ _ ht, ?_⟩
  rw [segsOK_iff] at h3 ⊢
  intro p hp
  rw [wlen_tmplF _ _ _ _ ht] at hp
  have := h3 p (by rw [wlen_tmplF _ _ _ _ ht]; exact hp)
  rw [Nat.zero_add] at this ⊢
  rw [cellAt_tmplF _ _ _ _ _ ht hp] at this ⊢
  exact slot_transS a G c r _ p _ hr (layout_lt t _) this

theorem memR_hi : memR.all (fun s => hiC s.2) = true := by decide +kernel

theorem ORD_lt : ∀ t ∈ ORD, t < 7 := by decide

/-- The state after round k, read as the state before round k + 1. -/
theorem state_trans170 (a : Array UInt64) (G : Nat → Nat) (c : UInt64) (r : Nat) (hr : r < 64)
    (st : List Nat) (mem : Nat → Nat)
    (h : StOK (ρA (extL a G)) st mem ⟨stK chiF c.toNat r ORD, memR⟩) :
    StOK (ρA (extL (kRound a c) G)) st mem ⟨stK atomF 0 r ORD, memR⟩ := by
  have hA : ∀ L, 25 ≤ L → L < 64 → extL a G L = extL (kRound a c) G L := fun L h1 _ => by
    rw [extL_hi _ _ _ h1, extL_hi _ _ _ h1]
  obtain ⟨h1, h2⟩ := h
  refine ⟨?_, h2.1, segs_hi _ _ hA _ memR 0 memR_hi h2.2⟩
  have e : ∀ (F : Nat → Form) (rc : Nat), stK F rc r ORD = ORD.reverse.map (fun t => tmplF F rc r t) ++ [] := by
    intro F rc; rw [List.append_nil]; rfl
  rw [e] at h1 ⊢
  exact words_map _ _ _ _ [] (fun t ht x hx => word_trans170 a G c r t x hr (List.mem_range.1 ht) hx)
    (fun xs hx => by match xs, hx with | [], _ => trivial) ORD.reverse st (fun t ht => ORD_lt t (List.mem_reverse.1 ht)) h1

end L12f
