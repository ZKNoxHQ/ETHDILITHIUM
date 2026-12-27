/- SPDX-License-Identifier: MIT
   The inverse kernel of ML-DSA-44 as inlined in DFQ44X2: from a host memory
   whose row words (rows44) hold the 64 quartets y n 0..3 of a row and whose
   word at 2072 is the hint mask, it leaves 16 words on the stack, keeps the
   memory from 2072 on, and writes Noble's w1 encoding at [0, 192). -/
import L5b.Noble44

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

theorem mem44_lt (y : Nat → Nat → Nat) (m0 : Nat → Nat) (h : ∀ a, m0 a < 256) (a : Nat) : mem44 y m0 a < 256 := by
  unfold mem44 mstore
  split
  · exact Nat.mod_lt _ (by decide)
  · split
    · exact Nat.mod_lt _ (by decide)
    · exact memCols_lt y m0 h a

/-- The kernel in calldata form: Noble's w1 bytes of the row at [0, 192). -/
theorem body44_run (cd : Nat → UInt8) (y : Nat → Nat → Nat) (h : CdIn cd y) (M : Nat → Nat) (hM : ∀ a, M a < 256) :
    ∃ s : State, run cd body44 (.running ⟨[], M⟩) = .running s ∧ s.stack.length = 16 ∧
      (∀ a, s.mem a < 256) ∧ (List.range 192).map s.mem = w1Bytes44 y (cdword cd 2072) := by
  have ht := trans44_run cd y h M
  obtain ⟨Hm, Mf, hr, hH, hb, hbits⟩ := stage44_run cd (mem44 y M) (mem44_lt y M hM) (stack44 y)
  refine ⟨⟨regsV ++ Hm :: stack44 y, Mf⟩, ?_, by simp [regsV, stack44], hb, ?_⟩
  · unfold body44; rw [run_append, ht, hr]
  · exact stage_noble y h.lt (mem44 y M) (fun c j hc hj => mem44_word y M c j hc hj) Hm _ hH Mf hb hbits

set_option maxRecDepth 100000 in
theorem okB_body44 : okB body44 = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem loads_body44 : (loadsOf body44).all loadOK = true := by decide +kernel

/-! Calldata standing for the host memory. -/

def relocA44 (zs x : Nat) : Nat := if 24 ≤ x ∧ x < 2072 then rows44 zs ((x - 24) / 32) + (x - 24) % 32 else x

def cdOf44 (zs : Nat) (M : Nat → Nat) : Nat → UInt8 := fun x => UInt8.ofNat (M (relocA44 zs x))

theorem cdOf44_word (zs : Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256) (n : Nat) (hn : n < 64) :
    cdword (cdOf44 zs M) (24 + 32 * n) = wordAt M (rows44 zs n) := by
  rw [cdword_eq, wordAt_eq]
  apply wordN_shift
  intro i hi
  simp only [cdOf44, u8, relocA44]
  rw [if_pos (by omega), show (24 + 32 * n + i - 24) / 32 = n by omega,
    show (24 + 32 * n + i - 24) % 32 = i by omega, Nat.mod_eq_of_lt (hM _)]

theorem cdOf44_mask (zs : Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256) : cdword (cdOf44 zs M) 2072 = wordAt M 2072 := by
  rw [cdword_eq, wordAt_eq]
  apply wordN_congr
  intro i hi
  simp only [cdOf44, u8, relocA44]
  rw [if_neg (by omega), Nat.mod_eq_of_lt (hM _)]

theorem rows44_ge (zs n : Nat) (hz : 2040 ≤ zs) : 2072 ≤ rows44 zs n := by unfold rows44; split <;> (try split) <;> omega

/-- The inlined 44 kernel on a row of the host memory. -/
theorem inl_row44 (zs : Nat) (hz : 2040 ≤ zs) (cd' : Nat → UInt8) (M : Nat → Nat) (hM : ∀ a, M a < 256)
    (y : Nat → Nat → Nat) (hy : ∀ n l, y n l < 8380417)
    (hrow : ∀ n, n < 64 → wordAt M (rows44 zs n) = pk (y n 0) (y n 1) (y n 2) (y n 3)) (S : List Nat) :
    ∃ st mem', st.length = 16 ∧ run cd' (inl44 zs) (.running ⟨S, M⟩) = .running ⟨st ++ S, mem'⟩ ∧
      Fixed M mem' ∧ (∀ a, mem' a < 256) ∧ (List.range 192).map mem' = w1Bytes44 y (wordAt M 2072) := by
  let cd := cdOf44 zs M
  have hcd : CdIn cd y := ⟨hy, fun n hn => by rw [cdOf44_word zs M hM n hn, hrow n hn]⟩
  have hl : ∀ a ∈ loadsOf body44, wordAt M (rowF44 zs a) = cdword cd a ∧ 2072 ≤ rowF44 zs a := by
    intro a ha
    have h := List.all_eq_true.mp loads_body44 a ha
    unfold loadOK at h
    simp only [Bool.or_eq_true, beq_iff_eq, Bool.and_eq_true, decide_eq_true_eq] at h
    rcases h with rfl | ⟨⟨h1, h2⟩, h3⟩
    · exact ⟨(cdOf44_mask zs M hM).symm, by simp [rowF44]⟩
    · have hn : a = 24 + 32 * ((a - 24) / 32) := by omega
      have hr : rowF44 zs a = rows44 zs ((a - 24) / 32) := by unfold rowF44; rw [if_neg (by omega)]
      refine ⟨?_, by rw [hr]; exact rows44_ge zs _ hz⟩
      rw [hr, hn, cdOf44_word zs M hM _ (by omega)]
      rw [show (24 + 32 * ((a - 24) / 32) - 24) / 32 = (a - 24) / 32 by omega]
  have htr := inl_run cd cd' (rowF44 zs) M body44.length body44 (Nat.le_refl _) okB_body44 hl S M (fun _ _ => rfl)
  obtain ⟨s, hs, hlen, hb, hw⟩ := body44_run cd y hcd M hM
  have hfix : Fixed M s.mem := okB_fixed cd M body44.length body44 (Nat.le_refl _) okB_body44 [] M
    (fun _ _ => rfl) s.stack s.mem hs
  have hext := run_ext cd body44 [] S M s.stack s.mem hs
  refine ⟨s.stack, s.mem, hlen, ?_, hfix, hb, ?_⟩
  · unfold inl44; rw [htr]; exact hext
  · rw [hw, cdOf44_mask zs M hM]

end MLDSA.KS.L5b
