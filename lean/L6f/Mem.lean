/- SPDX-License-Identifier: MIT
   L6f: the memory that `_expand` writes before the loop over t1 in mode 1: the table _TW_WIRE (the length
   0xa00 at 0x140, the 80 words of `twWords` from 0x160 on: `twList`, written with `mstores`), and, when the
   mask has a clear bit, the state template of rho at 0xe80 (`tplMemRaw1`, L6c's template moved by 0xa20). -/
import L6c.Run44Base
import L6c.TplMem
import L6e.Code

set_option autoImplicit false
set_option linter.deprecated false

namespace L6f
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L6c

/-- MSTOREs in order. -/
def mstores (m : Nat → Nat) (L : List (Nat × Nat)) : Nat → Nat := L.foldl (fun m p => mstore m p.1 p.2) m

/-- The writes of the table: its length word, then its 80 words. -/
def twList : List (Nat × Nat) := (0x140, 0xa00) :: (List.range 80).map fun j => (0x160 + 32 * j, L6e.twWords.getD j 0)

theorem mstores_cons (m : Nat → Nat) (p : Nat × Nat) (L : List (Nat × Nat)) :
    mstores m (p :: L) = mstores (mstore m p.1 p.2) L := rfl

theorem mstores_lt : ∀ (L : List (Nat × Nat)) (m : Nat → Nat), (∀ x, m x < 256) → ∀ x, mstores m L x < 256
  | [], _, h => h
  | p :: L, m, h => by rw [mstores_cons]; exact mstores_lt L _ (Rec.mstore_lt _ _ _ h)

theorem mstores_out : ∀ (L : List (Nat × Nat)) (m : Nat → Nat) (x : Nat), (∀ p ∈ L, x < p.1 ∨ p.1 + 32 ≤ x) →
    mstores m L x = m x
  | [], _, _, _ => rfl
  | p :: L, m, x, h => by
    rw [mstores_cons, mstores_out L _ x (fun q hq => h q (List.mem_cons_of_mem _ hq)),
      Rec.mstore_out _ _ _ _ (h p List.mem_cons_self)]

/-- `RdL L a v`: the last write of L at a is v and the writes after it miss [a, a + 32). -/
def RdL : List (Nat × Nat) → Nat → Nat → Bool
  | [], _, _ => false
  | p :: L, a, v => RdL L a v || (p.1 == a && p.2 % 2^256 == v && L.all fun q => q.1 + 32 ≤ a || a + 32 ≤ q.1)

theorem mstores_word_out : ∀ (L : List (Nat × Nat)) (m : Nat → Nat) (a : Nat),
    (L.all fun q => q.1 + 32 ≤ a || a + 32 ≤ q.1) = true → wordAt (mstores m L) a = wordAt m a
  | [], _, _, _ => rfl
  | p :: L, m, a, h => by
    simp only [List.all_cons, Bool.and_eq_true, Bool.or_eq_true, decide_eq_true_eq] at h
    rw [mstores_cons, mstores_word_out L _ a (by simpa using h.2), rd_ne _ _ _ _ h.1]

theorem rdL_sound : ∀ (L : List (Nat × Nat)) (m : Nat → Nat) (a v : Nat), RdL L a v = true →
    wordAt (mstores m L) a = v
  | [], _, _, _, h => by simp [RdL] at h
  | p :: L, m, a, v, h => by
    simp only [RdL, Bool.or_eq_true, Bool.and_eq_true, beq_iff_eq] at h
    rw [mstores_cons]
    rcases h with h | ⟨⟨h1, h2⟩, h3⟩
    · exact rdL_sound L _ a v h
    · rw [mstores_word_out L _ a h3, ← h1, rd_same, h2]

theorem twList_rd : ∀ j, j < 80 → RdL twList (0x160 + 32 * j) (L6e.twWords.getD j 0) = true := by
  decide +kernel

theorem tw_mstores (m : Nat → Nat) (j : Nat) (hj : j < 80) :
    wordAt (mstores m twList) (0x160 + 32 * j) = L6e.twWords.getD j 0 :=
  rdL_sound _ m _ _ (twList_rd j hj)

theorem twList_out (x : Nat) (hx : x < 0x140 ∨ 0xb60 ≤ x) : ∀ p ∈ twList, x < p.1 ∨ p.1 + 32 ≤ x := by
  intro p hp
  simp only [twList, List.mem_cons, List.mem_map, List.mem_range] at hp
  rcases hp with rfl | ⟨j, hj, rfl⟩
  · omega
  · show x < 0x160 + 32 * j ∨ 0x160 + 32 * j + 32 ≤ x
    omega

/-! ### the template at 0xe80 -/

/-- The template as the bytecode writes it in mode 1: L6c's `tplMemRaw` at 0xe80. -/
def tplMemRaw1 (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore (writeMem Mpre 0xe80 ((List.range 800).map fun i => (cd (cdsize + i)).toNat))
    0xe80 (wshr 192 (sw32 (sw16 (sw8 (cdword cd a)))))) 0xea0 (wand (wshr 128 (sw32 (sw16 (sw8 (cdword cd a))))) M64))
    0xec0 (wand (wshr 64 (sw32 (sw16 (sw8 (cdword cd a))))) M64)) 0xee0 (sw32lo (sw16 (sw8 (cdword cd a)))))
    0x1100 0x8000000000000000

def tplMem1 (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a : Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore (writeMem Mpre 0xe80 ((List.range 800).map fun i => (cd (cdsize + i)).toNat))
    0xe80 (le64 (cdf cd a) 0)) 0xea0 (le64 (cdf cd a) 8)) 0xec0 (le64 (cdf cd a) 16)) 0xee0 (le64 (cdf cd a) 24))
    0x1100 0x8000000000000000

theorem tplMemRaw1_eq (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a : Nat) :
    tplMemRaw1 Mpre cd cdsize a = tplMem1 Mpre cd cdsize a := by
  obtain ⟨e0, e1, e2, e3⟩ := lane_rev cd a
  unfold tplMemRaw1 tplMem1
  rw [e0, e1, e2, e3]

theorem tpl_stAt1 (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a : Nat)
    (hz : ∀ i, i < 800 → cd (cdsize + i) = 0) :
    StAt (tplMem1 Mpre cd cdsize a) 0xe80 (tplLanes (Wire.cdBytes cd a 32)) := by
  have hf : ∀ x, cdf cd a x < 256 := fun x => UInt8.toNat_lt _
  have hl : ∀ o, le64 (cdf cd a) o % 2^256 = le64 (cdf cd a) o := fun o =>
    Nat.mod_eq_of_lt (Nat.lt_trans (le64_lt _ _ hf) (by decide))
  intro i hi
  unfold tplMem1
  by_cases h0 : i = 0
  · subst h0
    rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega),
      rd_same, hl, ← tpl_lane cd a 0 (by decide)]
  by_cases h1 : i = 1
  · subst h1
    rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega),
      rd_same, hl, ← tpl_lane cd a 1 (by decide)]
  by_cases h2 : i = 2
  · subst h2
    rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_same, hl, ← tpl_lane cd a 2 (by decide)]
  by_cases h3 : i = 3
  · subst h3
    rw [rd_ne _ _ _ _ (by omega), rd_same, hl, ← tpl_lane cd a 3 (by decide)]
  by_cases h20 : i = 20
  · subst h20
    rw [rd_same]
    unfold tplLanes
    rw [if_neg (by decide), if_pos rfl]
  rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega),
    rd_ne _ _ _ _ (by omega)]
  have e : tplLanes (Wire.cdBytes cd a 32) i = 0 := by
    unfold tplLanes; rw [if_neg (by omega), if_neg h20]
  rw [e]
  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  rw [wm_in_map _ _ _ _ _ (by omega) (by omega), hz _ (by omega)]
  unfold MLDSA.KS.Dec.bt
  rw [if_pos hj, Nat.zero_div, Nat.zero_mod]
  rfl

theorem tplMem1_lt (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a : Nat) (h : ∀ x, Mpre x < 256) :
    ∀ x, tplMem1 Mpre cd cdsize a x < 256 := by
  unfold tplMem1
  refine Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ ?_))))
  intro x
  by_cases hx : 0xe80 ≤ x ∧ x < 0xe80 + 800
  · rw [wm_in_map _ _ _ _ _ hx.1 hx.2]; exact UInt8.toNat_lt _
  · rw [Q.wm_out _ _ _ _ (by rw [List.length_map, List.length_range]; omega)]; exact h x

theorem tplMem1_out (Mpre : Nat → Nat) (cd : Nat → UInt8) (cdsize a x : Nat) (hx : x < 0xe80 ∨ 0x11a0 ≤ x) :
    tplMem1 Mpre cd cdsize a x = Mpre x := by
  unfold tplMem1
  rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Q.wm_out _ _ _ _ (by rw [List.length_map, List.length_range]; omega)]

end L6f
