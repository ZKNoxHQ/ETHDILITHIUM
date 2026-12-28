/- SPDX-License-Identifier: MIT
   L23c: **L22a's `HintRun` from the bytecode** (`_parseHintCalldata44`, pc 4425 → 3500).

   `hint_spec`: the parser's run, its answer and its masks, against the DFQ44X2 predicates (L5e
   `HintAcc44`, `rowMask44`) on the calldata seen from so + 2304 (`cdS`, L23c/Head.lean).
   `hintRun : HintRun E` (any E): then `L5e.hints44_noble` turns `HintAcc44` into Noble's/FIPS 204
   `hintsNoble .l44` of the signature's index and count slices (`sig_indices`, `sig_counts`): the parser
   answers ok = 0 exactly on the inputs that HintBitUnpack rejects (counts not monotone or above ω = 80, an
   index row not strictly increasing, a nonzero byte after the last count), and on the others its four masks
   hold the rows.

   No `cdz` is needed: the masks are zeroed with CALLDATACOPY from CALLDATASIZE (bytes `cd (cdsize + i)`,
   free in `Env3`), but on acceptance the four words are overwritten by the rows, and on rejection
   `HintRun` says nothing about them. -/
import L23c.Row
import L23c.Head
import L22a.Compose
set_option autoImplicit false

namespace L23c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L20f L22a
open MLDSA.KS.L5e MLDSA.HintRows
open MLDSA.KS.Hint (Dw dw_eq or_zero RowInc orRange orRange_lt)
open MLDSA.KS.Dec (bt cdword_bt bt_lt)

theorem wadd_small (a b : Nat) (h : a + b < 2 ^ 256) : wadd a b = a + b := Nat.mod_eq_of_lt h

theorem wadd_m32 (a : Nat) (h1 : 32 ≤ a) (h2 : a < 2 ^ 256) :
    wadd a 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = a - 32 := by
  unfold wadd W; omega

/-- A run into the helper, followed by the helper. -/
theorem row_then (E : Env3) (C : ECode E) {s0 : St} {b0 : List Nat} {j n err r : Nat} {S : List Nat}
    {mem : Nat → Nat} {rds : Nat} {buf : List Nat}
    (h : Run E s0 b0 ⟨22723, j :: n :: err :: r :: S, mem, rds⟩ buf) (hnj : n ≤ j) (hj : j + 32 < 2 ^ 256)
    (hr : r = 4652 ∨ r = 4671 ∨ r = 4695 ∨ r = 4710) :
    ∃ err', Run E s0 b0 ⟨r, orRange E.toEnv.cd (j + 32 - n) n :: err' :: S, mem, rds⟩ buf ∧
      (err' = 0 ↔ err = 0 ∧ RowInc E.toEnv.cd (j + 32 - n) (j + 32)) := by
  obtain ⟨e, r1, he⟩ := rowRun E C j n err r S mem rds buf hnj hj hr
  exact ⟨e, run_trans h r1, he⟩

/-- **The parser against the L5e predicates.** -/
theorem hint_spec (E : Env3) (C : ECode E) (so M : Nat) (T : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hsz : so < 2 ^ 30) (hfp : wordAt mem 64 = M) (h96 : 96 ≤ M) (hMb : M + 0x10000 < 2 ^ 32) :
    ∃ (mem' : Nat → Nat) (buf' : List Nat) (ok : Nat),
      Run E ⟨4425, (so + 2336) :: 3500 :: T, mem, rds⟩ buf ⟨3500, M :: ok :: T, mem', rds⟩ buf' ∧
      wordAt mem' 64 = M + 128 ∧ (∀ y, 96 ≤ y → y < M → mem' y = mem y) ∧
      (ok = 0 ↔ ¬ HintAcc44 (cdS E.toEnv.cd (so + 2304))) ∧
      (HintAcc44 (cdS E.toEnv.cd (so + 2304)) →
        ∀ i, i < 4 → wordAt mem' (M + 32 * i) = rowMask44 (cdS E.toEnv.cd (so + 2304)) i) := by
  generalize hb : so + 2304 = b
  rw [show so + 2336 = b + 32 by omega]
  have hbl : b < 2 ^ 30 + 2304 := by omega
  generalize hc' : cdS E.toEnv.cd b = c'
  have h80 : wadd (b + 32) 80 = b + 112 := wadd_small _ _ (by omega)
  have h32 : wadd (b + 32) 32 = b + 64 := wadd_small _ _ (by omega)
  have h48 : wadd (b + 32) 48 = b + 80 := wadd_small _ _ (by omega)
  have hb613 : (wor (if 0xffffffffffffffff < (wadd (wordAt mem 64) 128) then 1 else 0)
      (if (wadd (wordAt mem 64) 128) < (wordAt mem 64) then 1 else 0)) = 0 := by
    rw [hfp, wadd_small _ _ (by omega), if_neg (by omega), if_neg (by omega)]; rfl
  -- the memory after the allocation of the masks
  generalize hm1 : writeMem (mstore mem 64 (wadd (wordAt mem 64) 128)) (wordAt mem 64)
    ((List.range 128).map fun i => (E.toEnv.cd (E.cdsize + i)).toNat) = mem1
  have m1fp : wordAt mem1 64 = M + 128 := by
    rw [← hm1, rd_wm _ _ _ _ (by rw [hfp]; simp only [List.length_map, List.length_range]; omega), rd_same, hfp,
      wadd_small _ _ (by omega)]
    exact Nat.mod_eq_of_lt (by omega)
  have m1fr : ∀ y, 96 ≤ y → y < M → mem1 y = mem y := by
    intro y h1 h2
    rw [← hm1, hfp, wm_range_out _ _ _ _ _ (by omega), mstore_app_out _ _ _ _ (by omega)]
  have hct := counts_test E.toEnv.cd b
  rw [hc'] at hct
  by_cases hc : CountsOK44 c'
  · -- the count test passes
    have hT := hct.mpr hc
    have hA := hAcc E C (b + 32) T mem rds buf hb613 (by rw [h80, hT]; decide)
    rw [h80, h32, h48, hm1, hfp] at hA
    have hpad := pad_test E.toEnv.cd b (by rw [hc']; exact hc.2.2.2)
    rw [hc'] at hpad
    obtain ⟨d0, d1, d2, d3⟩ := dw_bt E.toEnv.cd b (by rw [hc']; exact hc)
    rw [hc'] at d0 d1 d2 d3
    have cb : ∀ i, i < 4 → bt i (cdword E.toEnv.cd (b + 112)) = cnt44 c' i := fun i hi => by
      rw [← hc']; exact cnt_bt E.toEnv.cd b i hi
    have w3 : wand (wshr 224 (cdword E.toEnv.cd (b + 112))) 255 = cnt44 c' 3 := by
      rw [wand255, cw_C, hc', ← cw44_bytes c' 3 (by decide)]
    have lt := fun i => cnt44_lt c' i
    have dl := fun i hi => dlt44_le c' hc i hi
    have rc := fun i hi => row_cdS E.toEnv.cd b i (by rw [hc']; exact hc) hi
    rw [hc'] at rc
    have hj : ∀ i, i < 4 → wadd (wadd (b + 32) (cnt44 c' i)) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = b + cnt44 c' i := by
      intro i hi
      have := lt i
      rw [wadd_small (b + 32) _ (by omega), wadd_m32 _ (by omega) (by omega)]; omega
    rw [cb 0 (by decide), hj 0 (by decide), d0] at hA
    -- row 0
    obtain ⟨e0, s1, he0⟩ := row_then E C hA (by have := (dl 0 (by decide)).2; omega) (by have := lt 0; omega)
      (by decide)
    rw [(rc 0 (by decide)).1] at s1
    have s2 := run_trans s1 (c1 E C _ _ _ _ _ _ _ _ _ _ _ _)
    rw [cb 1 (by decide), hj 1 (by decide), d1] at s2
    -- row 1
    obtain ⟨e1, s3, he1⟩ := row_then E C s2 (by have := (dl 1 (by decide)).2; omega) (by have := lt 1; omega)
      (by decide)
    rw [(rc 1 (by decide)).1] at s3
    have s4 := run_trans s3 (c2 E C _ _ _ _ _ _ _ _ _ _ _ _)
    rw [cb 2 (by decide), show wadd 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0
      (wadd (b + 32) (cnt44 c' 2)) = wadd (wadd (b + 32) (cnt44 c' 2))
      0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 from by unfold wadd; rw [Nat.add_comm],
      hj 2 (by decide), d2] at s4
    -- row 2
    obtain ⟨e2, s5, he2⟩ := row_then E C s4 (by have := (dl 2 (by decide)).2; omega) (by have := lt 2; omega)
      (by decide)
    rw [(rc 2 (by decide)).1] at s5
    have s6 := run_trans s5 (c3 E C _ _ _ _ _ _ _ _ _ _ _)
    rw [w3, hj 3 (by decide), d3] at s6
    -- row 3
    obtain ⟨e3, s7, he3⟩ := row_then E C s6 (by have := (dl 3 (by decide)).2; omega) (by have := lt 3; omega)
      (by decide)
    rw [(rc 3 (by decide)).1] at s7
    have s8 := run_trans s7 (c4 E C _ _ _ _ _ _ _ _)
    rw [wadd_small M 32 (by omega), wadd_small M 64 (by omega), wadd_small M 96 (by omega)] at s8
    refine ⟨_, _, _, s8, ?_, ?_, ?_, ?_⟩
    · rw [rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega),
        m1fp]
    · intro y h1 h2
      rw [mstore_app_out _ _ _ _ (by omega), mstore_app_out _ _ _ _ (by omega), mstore_app_out _ _ _ _ (by omega),
        mstore_app_out _ _ _ _ (by omega), m1fr y h1 h2]
    · have r0 := (rc 0 (by decide)).2
      have r1 := (rc 1 (by decide)).2
      have r2 := (rc 2 (by decide)).2
      have r3 := (rc 3 (by decide)).2
      have hz : (if e3 = 0 then 1 else 0) = 0 ↔ ¬ e3 = 0 := by by_cases h : e3 = 0 <;> simp [h]
      rw [hz, he3, he2, he1, he0, hpad, r0, r1, r2, r3]
      unfold HintAcc44
      constructor
      · intro h ⟨_, hp, hr⟩
        exact h ⟨⟨⟨⟨hp, hr 0 (by decide)⟩, hr 1 (by decide)⟩, hr 2 (by decide)⟩, hr 3 (by decide)⟩
      · intro h ⟨⟨⟨⟨hp, q0⟩, q1⟩, q2⟩, q3⟩
        apply h
        refine ⟨hc, hp, fun i hi => ?_⟩
        rcases cases4 i hi with rfl | rfl | rfl | rfl
        · exact q0
        · exact q1
        · exact q2
        · exact q3
    · intro _ i hi
      have ml := fun i => orRange_lt c' (dlt44 c' i) (rowA44 c' i)
      rcases cases4 i hi with rfl | rfl | rfl | rfl
      · rw [show M + 32 * 0 = M from rfl, rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega),
          rd_ne _ _ _ _ (by omega), rd_same]
        exact Nat.mod_eq_of_lt (ml 0)
      · rw [show M + 32 * 1 = M + 32 from rfl, rd_ne _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_same]
        exact Nat.mod_eq_of_lt (ml 1)
      · rw [show M + 32 * 2 = M + 64 from rfl, rd_ne _ _ _ _ (by omega), rd_same]
        exact Nat.mod_eq_of_lt (ml 2)
      · rw [show M + 32 * 3 = M + 96 from rfl, rd_same]
        exact Nat.mod_eq_of_lt (ml 3)
  · -- the count test fails: return (0, masks)
    have hT : ¬ (wor (wand (wor (wshr 224 (cdword E.toEnv.cd (b + 112))) (wsub (wshr 224 (cdword E.toEnv.cd (b + 112)))
      (wshr 232 (cdword E.toEnv.cd (b + 112))))) 0x8080808080808080)
      (if 80 < wand (wshr 224 (cdword E.toEnv.cd (b + 112))) 255 then 1 else 0) = 0) := fun h => hc (hct.mp h)
    have hR := hRej E C (b + 32) T mem rds buf hb613 (by rw [h80, if_neg hT])
    rw [h80, hm1, hfp, if_neg hT] at hR
    exact ⟨mem1, buf, 0, hR, m1fp, m1fr, ⟨fun _ h => hc h.1, fun _ => rfl⟩, fun h => absurd h.1 hc⟩

/-- **L22a's `HintRun`, from the bytecode** (for every frame). The reject answer is HintBitUnpack's failure
    (`hintsNoble .l44 … = none`), the masks are the rows otherwise. -/
theorem hintRun (E : Env3) : HintRun E := by
  intro C so M T mem rds buf hso hsz hfp h96 hMb
  rw [wadd_small so 0x920 (by omega)]
  obtain ⟨mem', buf', ok, r, h1, h2, h3, h4⟩ := hint_spec E C so M T mem rds buf (by omega) hfp h96 hMb
  have hi : indices .l44 (sigAt E so) = idxOf44 (cdS E.toEnv.cd (so + 2304)) := sig_indices E.toEnv.cd so
  have hn : counts .l44 (sigAt E so) = cntOf44 (cdS E.toEnv.cd (so + 2304)) := sig_counts E.toEnv.cd so
  have N := hints44_noble (cdS E.toEnv.cd (so + 2304))
  rw [hi, hn]
  refine ⟨mem', buf', ok, r, h1, h2, fun hnone => h3.mpr (fun ha => ?_), fun hr hh => ?_⟩
  · rw [N.1 ha] at hnone; cases hnone
  · by_cases ha : HintAcc44 (cdS E.toEnv.cd (so + 2304))
    · rw [N.1 ha] at hh
      injection hh with hh
      subst hh
      refine ⟨fun h0 => h3.mp h0 ha, fun i k hi hk => ?_⟩
      rw [h4 ha i hi, List.getElem?_map, List.getElem?_range hi]
      rfl
    · rw [N.2 ha] at hh; cases hh

/-- `PreDecode` (L22a) needs only `ZRun` now. -/
theorem preDecode_of_zrun (X : Env6) (Z : ZRun X.E) : PreDecode X := fun C =>
  preDecode_of X C (hintRun X.E) Z C

end L23c
