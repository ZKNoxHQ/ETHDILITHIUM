/- SPDX-License-Identifier: MIT
   The NTT body of the forward kernel (fast/forward.hex, bytes [3821, 9987)),
   run on its bytecode: from 64 input words whose lanes are lifts of the
   coefficients of a polynomial u, inside the intervals left by the response
   decoder or by the challenge lift, the 64 output words hold lanes bounded
   by `bound n` and equal, after scaling by `sigma n`, to the state of
   Noble's forward NTT after its first six stages (fwd_body). -/
import MLDSA.KS.Fwd.Body0
import MLDSA.KS.Fwd.Stages

namespace MLDSA.KS.Fwd
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Term

set_option maxRecDepth 1000000 in
theorem bodyOK_true : bodyOK = true := by decide +kernel

/-- The instructions of the body. -/
def bodyOps : List Op := bodyParts.flatten

theorem arunP_sound (x : Nat → Nat → Int) (cd : Nat → UInt8) :
    ∀ (Ps : List (List Op)) (ρ : Nat → Nat → Int) (a a' : AS) (c : State), Sim x ρ a c →
    arunP a Ps = some a' → ∃ ρ' c', run cd Ps.flatten (.running c) = .running c' ∧ Sim x ρ' a' c'
  | [], ρ, a, a', c, hs, h => by
    simp only [arunP, Option.some.injEq] at h
    subst h
    exact ⟨ρ, c, rfl, hs⟩
  | P :: Ps, ρ, a, a', c, hs, h => by
    simp only [arunP] at h
    split at h
    · rename_i s' hP
      obtain ⟨ρ1, c1, r1, s1⟩ := arun_sound x cd P ρ a s' c hs hP
      obtain ⟨ρ2, c2, r2, s2⟩ := arunP_sound x cd Ps ρ1 s' a' c1 s1 h
      exact ⟨ρ2, c2, by rw [List.flatten_cons, run_append, r1, r2], s2⟩
    · cases h

theorem mul_cong' (c A B : Int) (h : A % 8380417 = B % 8380417) : c * A % 8380417 = c * B % 8380417 := by
  rw [Int.mul_emod, h, ← Int.mul_emod]

theorem final_arith (σ c E M2 A B : Int) (hc0 : σ * (M2 + c) % 8380417 = 0)
    (hE : (E - M2) % 8380417 = A % 8380417) (hC : σ * A % 8380417 = B % 8380417) :
    σ * (c + E) % 8380417 = B % 8380417 := by
  have hM := mul_cong' σ _ _ hE
  have hsplit : σ * (c + E) = σ * (E - M2) + σ * (M2 + c) := by
    rw [← Int.mul_add]; congr 1; omega
  rw [hsplit]; omega

theorem lanes_var (ρ : Nat → Nat → Int) (n : Nat) :
    lanesOf ρ ⟨0, [(n, 1)]⟩ = ipk (ρ 0 n) (ρ 1 n) (ρ 2 n) (ρ 3 n) := by
  simp [lanesOf, Form.eval, evT]

/-- The input words of the body: lanes v n i, with the phase correction
    DELTA on words 32 and 33. -/
def inWordOf (v : Nat → Nat → Int) (n : Nat) : Nat :=
  if n = 32 ∨ n = 33 then wadd (ipk (v n 0) (v n 1) (v n 2) (v n 3)) DELTA
  else ipk (v n 0) (v n 1) (v n 2) (v n 3)

theorem fwd_body (cd : Nat → UInt8) (c : State) (u : Nat → Nat) (v : Nat → Nat → Int)
    (hstk : c.stack = [])
    (hw : ∀ n, n < 64 → wordAt c.mem (32 * (n + 1)) = inWordOf v n)
    (hb : ∀ n, n < 64 → ∀ i, i < 4 → loRow.getD (n / 8) 0 ≤ v n i ∧ v n i ≤ hiRow.getD (n / 8) 0)
    (hu : ∀ n, n < 64 → ∀ i, i < 4 → v n i % 8380417 = (u (4 * n + i) : Int) % 8380417) :
    ∃ c', run cd bodyOps (.running c) = .running c' ∧
      ∀ n, n < 64 → ∃ o : Nat → Nat, wordAt c'.mem (32 * (n + 1)) = pk (o 0) (o 1) (o 2) (o 3) ∧
        ∀ i, i < 4 → o i ≤ bound n ∧ o i < 2 ^ 64 ∧
          ((sigma n * o i : Nat) : Int) % 8380417 = (s6 u).getD (4 * n + i) 0 % 8380417 := by
  have hOK := bodyOK_true
  unfold bodyOK at hOK
  split at hOK
  · rename_i sE hrun
    let x : Nat → Nat → Int := fun i n => (u (4 * n + i) : Int)
    let ρ0 : Nat → Nat → Int := fun i k => v k i
    have hsim : Sim x ρ0 s0 c := by
      refine ⟨?_, ?_, ?_⟩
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
        refine ⟨by omega, ?_⟩
        rw [hw n hn]
        unfold inAV inWordOf
        by_cases h : n = 32 ∨ n = 33
        · rw [if_pos h, if_pos h]
          show _ = wadd (lanesOf ρ0 ⟨0, [(n, 1)]⟩) DELTA
          rw [lanes_var]
        · rw [if_neg h, if_neg h]
          show _ = lanesOf ρ0 ⟨0, [(n, 1)]⟩
          rw [lanes_var]
    obtain ⟨ρ', c', hr, hs'⟩ := arunP_sound x cd bodyParts ρ0 s0 sE c hsim hrun
    refine ⟨c', hr, ?_⟩
    intro n hn
    have hn' := List.all_eq_true.mp hOK n (List.mem_range.mpr hn)
    unfold outOK at hn'
    split at hn'
    · rename_i f hl
      simp only [Bool.and_eq_true, decide_eq_true_eq] at hn'
      obtain ⟨⟨⟨⟨⟨⟨hsc, hlo⟩, hhi⟩, h64⟩, hc0⟩, hβ⟩, hcong⟩ := hn'
      have hw' : wordAt c'.mem (32 * (n + 1)) = lanesOf ρ' f := (hs'.mem _ _ hl).2
      have hiv (i : Nat) (hi : i < 4) := iv_sound sE.vars (ρ' i) f hsc
        (fun k hk => ⟨(hs'.valid k hk i hi).1, (hs'.valid k hk i hi).2.1⟩)
      have h0 := hiv 0 (by omega)
      have h1 := hiv 1 (by omega)
      have h2 := hiv 2 (by omega)
      have h3 := hiv 3 (by omega)
      refine ⟨fun i => (f.eval (ρ' i)).toNat, ?_, ?_⟩
      · rw [hw']
        unfold lanesOf
        exact ipk_pk _ _ _ _ (by omega) (by omega) (by omega) (by omega)
      · intro i hi
        have hI := hiv i hi
        have hmean := meanP_sound sE.vars (ρ' i) (x i) f.t hsc (fun k hk => (hs'.valid k hk i hi).2.2)
        have hE := hmean.evP hβ
        have hC := congP_sound 64 (sigma n) _ _ (x i) hcong
        have hS := s6_packed u (4 * n + i) (by omega)
        have ex : ctx (fun m => (u m : Int)) (4 * n + i) = x i := by
          funext m
          show ((u (4 * m + (4 * n + i) % 4) : Nat) : Int) = (u (4 * m + i) : Int)
          rw [show (4 * n + i) % 4 = i by omega]
        rw [ex, show (4 * n + i) / 4 = n by omega] at hS
        have hev : f.eval (ρ' i) = f.c + evT (ρ' i) f.t := rfl
        have hnn : ((f.eval (ρ' i)).toNat : Int) = f.eval (ρ' i) := Int.toNat_of_nonneg (by omega)
        show (f.eval (ρ' i)).toNat ≤ bound n ∧ (f.eval (ρ' i)).toNat < 2 ^ 64 ∧
          ((sigma n * (f.eval (ρ' i)).toNat : Nat) : Int) % 8380417 = _
        refine ⟨by omega, by omega, ?_⟩
        rw [Int.natCast_mul, hnn, hS, hev]
        exact final_arith _ _ _ _ _ _ hc0 hE hC
    · cases hn'
  · cases hOK

end MLDSA.KS.Fwd
