/- SPDX-License-Identifier: MIT
   L12e: the NTT body of the generic ML-DSA-65 forward kernel, run on its instructions.

   `body65`: from KS's body hypotheses (the 64 input words `inWordOf v` at 32 (n + 1), the lifts v in KS's
   intervals, congruent modulo q to the coefficients u), the 4347 instructions of bytes [3821, 19110) leave in
   memory, at [8, 3088), the 3080 bytes `fwdOut` of nist-lean's forward NTT `transformE false u`. -/
import L12e.Seg0
import L12e.Seg1
import L12e.Seg2
import L12e.Seg3
import L12e.Fin0
import L12e.Fin1
import L12e.Fin2
import L12e.Fin3
import MLDSA.KS.Fwd.Body
import MLDSA.KS.Evm2

set_option autoImplicit false

namespace L12e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Fwd

/-- A checked residue store is the coefficient of the forward transform (L6e's `dot_out`, for any input). -/
theorem dot_coef (u : Nat → Nat) (Γ : List Var) (ρ : Nat → Nat → Int)
    (hv : Valid (fun l n => (u (4 * n + l) : Int)) ρ Γ)
    (k : Nat) (hk : k < 256) (d : L6e.Dot) (h : L6e.slotDotOK Γ (k / 4) (k % 4) d = true) :
    d.val ρ = (transformE false u).getD k 0 := by
  let x : Nat → Nat → Int := fun l n => (u (4 * n + l) : Int)
  unfold L6e.slotDotOK at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  obtain ⟨⟨⟨⟨⟨⟨⟨hsc, hβ⟩, hcong⟩, he0⟩, he1⟩, he2⟩, he3⟩, hk0⟩ := h
  generalize hM : meanP Γ d.f.t = M at *
  generalize hσ : (d.e0 % 8380417).toNat = σ at *
  have hctx (l : Nat) (hl : l < 4) : ctx (fun m => ((u m : Nat) : Int)) (4 * (k / 4) + l) = x l := by
    funext m
    show ((u (4 * m + (4 * (k / 4) + l) % 4) : Nat) : Int) = x l m
    rw [show (4 * (k / 4) + l) % 4 = l by omega]
  have lane (l : Nat) (hl : l < 4) :
      (evT (ρ l) d.f.t - M.2.2) % 8380417 = evP 64 M.1 (x l) % 8380417 ∧
      (σ : Int) * evP 64 M.1 (x l) % 8380417 = (s6 u).getD (4 * (k / 4) + l) 0 % 8380417 := by
    have hmean := meanP_sound Γ (ρ l) (x l) d.f.t hsc (fun j hj => (hv j hj l hl).2.2)
    rw [hM] at hmean
    refine ⟨hmean.evP hβ, ?_⟩
    rw [congP_sound 64 σ M.1 _ (x l) hcong, s6_packed u (4 * (k / 4) + l) (by omega), hctx l hl,
      show (4 * (k / 4) + l) / 4 = k / 4 by omega]
  obtain ⟨a0', p0⟩ := lane 0 (by decide)
  obtain ⟨a1', p1⟩ := lane 1 (by decide)
  obtain ⟨a2', p2⟩ := lane 2 (by decide)
  obtain ⟨a3', p3⟩ := lane 3 (by decide)
  rw [L6e.fwd_res _ k hk, L6e.fy_tco (k % 4) (k / 4) (by omega)]
  unfold L6e.Dot.val KS.res L6e.Dot.sum
  congr 1
  have hq : ((q : Nat) : Int) = 8380417 := rfl
  rw [hq]
  have hfe (l : Nat) : d.f.eval (ρ l) = d.f.c + evT (ρ l) d.f.t := rfl
  rw [hfe 0, hfe 1, hfe 2, hfe 3]
  exact L6e.dot_arith d.e0 d.e1 d.e2 d.e3 d.ec d.f.c M.2.2 σ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ _ hk0 he0 he1 he2 he3
    a0' a1' a2' a3' p0 p1 p2 p3

/-! ## The output layout -/

theorem outPos_cases (k : Nat) :
    (k % 4 = 0 ∧ outPos k = 48 * (k / 4) + 24) ∨ (k % 4 = 1 ∧ outPos k = 48 * (k / 4) + 48) ∨
    (k % 4 = 2 ∧ outPos k = 48 * (k / 4) + 16) ∨ (k % 4 = 3 ∧ outPos k = 48 * (k / 4) + 40) := by
  unfold outPos
  rcases (show k % 4 = 0 ∨ k % 4 = 1 ∨ k % 4 = 2 ∨ k % 4 = 3 by omega) with h | h | h | h <;> rw [h] <;> simp [laneOff]

theorem slotOf_outPos (k : Nat) : slotOf (outPos k) = some k := by
  unfold slotOf
  rcases outPos_cases k with ⟨h1, h2⟩ | ⟨h1, h2⟩ | ⟨h1, h2⟩ | ⟨h1, h2⟩ <;> rw [h2]
  · rw [if_neg (by omega), if_pos (by omega)]; congr 1; omega
  · rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_pos (by omega)]; congr 1; omega
  · rw [if_pos (by omega)]; congr 1; omega
  · rw [if_neg (by omega), if_neg (by omega), if_pos (by omega)]; congr 1; omega

theorem slotOf_spec (i k : Nat) (hi : i < 3080) (h : slotOf i = some k) :
    k < 256 ∧ outPos k ≤ i ∧ i < outPos k + 8 := by
  unfold slotOf at h
  have hc := outPos_cases k
  split at h
  · cases h; rcases hc with ⟨h1, h2⟩ | ⟨h1, h2⟩ | ⟨h1, h2⟩ | ⟨h1, h2⟩ <;> omega
  · split at h
    · cases h; rcases hc with ⟨h1, h2⟩ | ⟨h1, h2⟩ | ⟨h1, h2⟩ | ⟨h1, h2⟩ <;> omega
    · split at h
      · cases h; rcases hc with ⟨h1, h2⟩ | ⟨h1, h2⟩ | ⟨h1, h2⟩ | ⟨h1, h2⟩ <;> omega
      · split at h
        · cases h; rcases hc with ⟨h1, h2⟩ | ⟨h1, h2⟩ | ⟨h1, h2⟩ | ⟨h1, h2⟩ <;> omega
        · cases h

/-! ## The body -/

/-- The instructions of the body. -/
def bodyOps65 : List Op := bodyParts65.flatten

theorem parts_split : bodyParts65 = seg 0 8 ++ seg 8 15 ++ seg 15 22 ++ seg 22 29 := rfl

theorem bytes_all (i : Nat) (hi : i < 3080) : byteOK st3 i = true := by
  have hall : ∀ j, j < 8 → bytesOKr st3 j = true := by
    intro j hj
    rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 ∨ j = 5 ∨ j = 6 ∨ j = 7 by omega) with
      rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
    · exact bytes_ok0
    · exact bytes_ok1
    · exact bytes_ok2
    · exact bytes_ok3
    · exact bytes_ok4
    · exact bytes_ok5
    · exact bytes_ok6
    · exact bytes_ok7
  exact List.all_eq_true.mp (hall (i / 385) (by omega)) i (by simp [List.mem_range'_1]; omega)

theorem body65 (cd : Nat → UInt8) (c : State) (u : Nat → Nat) (v : Nat → Nat → Int)
    (hstk : c.stack = [])
    (hw : ∀ n, n < 64 → wordAt c.mem (32 * (n + 1)) = inWordOf v n)
    (hb : ∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ v n i ∧ v n i ≤ hiRow.getD (n / 8) 0)
    (hu : ∀ n, n < 64 → ∀ i, i < 4 → v n i % 8380417 = (u (4 * n + i) : Int) % 8380417) :
    ∃ c', run cd bodyOps65 (.running c) = .running c' ∧
      readMem c'.mem 8 3080 = fwdOut (fun k => (transformE false u).getD k 0) := by
  let x : Nat → Nat → Int := fun i n => (u (4 * n + i) : Int)
  let ρ0 : Nat → Nat → Int := fun i k => v k i
  have hsim : Sim x ρ0 s0 c := by
    refine ⟨?_, ?_, ?_, ?_⟩
    · intro k hk
      have hk64 : k < 64 := by simpa [s0] using hk
      have e : s0.vars[k]'hk = inVar k := by simp [s0]
      rw [e]
      intro i hi
      refine ⟨(hb k hk64 i hi).1, (hb k hk64 i hi).2, ?_⟩
      exact (Means.unit k hk64 (x i)).congr (by
        show (v k i - 0) % 8380417 = (u (4 * k + i) : Int) % 8380417
        rw [Int.sub_zero]; exact hu k hk64 i hi)
    · show RepL ρ0 [] c.stack
      rw [hstk]; trivial
    · intro addr av hl
      have hm := lookup_mem addr av _ hl
      simp only [s0, List.mem_map, List.mem_range, Prod.mk.injEq] at hm
      obtain ⟨n, hn, e1, e2⟩ := hm
      subst e1; subst e2
      rw [hw n hn]
      unfold inG inWordOf
      by_cases h : n = 32 ∨ n = 33
      · rw [if_pos h, if_pos h]
        show _ = wadd (lanesOf ρ0 ⟨0, [(n, 1)]⟩) DELTA
        rw [lanes_var]
      · rw [if_neg h, if_neg h]
        show _ = lanesOf ρ0 ⟨0, [(n, 1)]⟩
        rw [lanes_var]
    · intro p ad d hl
      simp [s0, lastW] at hl
  obtain ⟨ρ1, c1, r1, h1⟩ := arunP_sound x cd (seg 0 8) ρ0 s0 st0 c hsim seg0_ok
  obtain ⟨ρ2, c2, r2, h2⟩ := arunP_sound x cd (seg 8 15) ρ1 st0 st1 c1 h1 seg1_ok
  obtain ⟨ρ3, c3, r3, h3⟩ := arunP_sound x cd (seg 15 22) ρ2 st1 st2 c2 h2 seg2_ok
  obtain ⟨ρ', c', r4, hs'⟩ := arunP_sound x cd (seg 22 29) ρ3 st2 st3 c3 h3 seg3_ok
  refine ⟨c', ?_, ?_⟩
  · unfold bodyOps65
    rw [parts_split]
    simp only [List.flatten_append, run_append]
    rw [r1, r2, r3, r4]
  apply List.ext_getElem
  · simp [readMem, fwdOut]
  intro i h1' h2'
  have hi : i < 3080 := by simpa [readMem] using h1'
  simp only [readMem, fwdOut, List.getElem_map, List.getElem_range]
  have hbi := bytes_all i hi
  unfold byteOK at hbi
  split at hbi
  · rename_i a d hlw
    have hmem := hs'.out (i + 8) a d hlw
    rw [Nat.add_comm 8 i, hmem]
    have hwin := lastW_win _ _ _ _ hlw
    split at hbi
    · rename_i k hk
      simp only [decide_eq_true_eq] at hbi
      obtain ⟨hk256, _, _⟩ := slotOf_spec i k hi hk
      -- the residue store is checked
      have hd := List.all_eq_true.mp dots_ok _ (lastW_mem _ _ _ hlw)
      simp only [kOf, hbi, slotOf_outPos, Bool.and_eq_true, decide_eq_true_eq] at hd
      rw [dot_coef u st3.vars ρ' hs'.valid k hk256 d hd.2]
      rw [show a + 31 - (i + 8) = outPos k + 7 - i by omega]
    · rename_i hk
      simp only [decide_eq_true_eq] at hbi
      have hlt := L6e.dot_val_lt ρ' d
      have hpow : 256 ^ 3 ≤ 256 ^ (a + 31 - (i + 8)) := Nat.pow_le_pow_right (by decide) (by omega)
      rw [Nat.div_eq_of_lt (by omega)]
  · cases hbi

end L12e
