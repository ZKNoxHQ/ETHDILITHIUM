/- SPDX-License-Identifier: MIT
   Two contracts with the same code in the parts that a frame executes.

   F' is F with another code and other jump destinations. `Good` is the set of positions where an
   instruction reads the same bytes in the two codes. If, from every other position, F fails after two
   instructions, then a run of F that ends with RETURN is a run of F'.
   The kernels of DFQ44X2H, 65X2H and 87X2H are, byte for byte and at the same places, those of the contracts
   without hint; this carries their proofs over. -/
import MLDSA.KS.Evm4
import H4.SimE
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.H4.Sim

/-- F with another code. -/
def reCode (F : Env3) (code : Nat → Nat) (jd : Nat → Bool) : Env3 :=
  { F with toEnv := { F.toEnv with code := code, jd := jd } }

/-- The instruction at p reads the same bytes in the two codes. -/
def SameOp (c c' : Nat → Nat) (p : Nat) : Prop :=
  c' p = c p ∧ (∀ i, 0x5f ≤ c p → c p ≤ 0x7f → i < c p - 0x5f → c' (p + 1 + i) = c (p + 1 + i)) ∧
    (0xe6 ≤ c p → c p ≤ 0xe8 → c' (p + 1) = c (p + 1))

theorem wordN_congr' (c c' : Nat → Nat) (a : Nat) : ∀ k, (∀ i, i < k → c' (a + i) = c (a + i)) → wordN k c' a = wordN k c a := by
  intro k h
  unfold wordN
  have : ∀ (l : List Nat) (z : Nat), (∀ i ∈ l, i < k) → l.foldl (fun acc i => acc * 256 + c' (a + i)) z = l.foldl (fun acc i => acc * 256 + c (a + i)) z := by
    intro l
    induction l with
    | nil => intro z _; rfl
    | cons x l ih =>
      intro z hl
      rw [List.foldl_cons, List.foldl_cons, h x (hl x (List.mem_cons_self ..))]
      exact ih _ fun i hi => hl i (List.mem_cons_of_mem _ hi)
  exact this _ _ fun i hi => List.mem_range.mp hi

theorem ctl_re (E : Env) (code : Nat → Nat) (jd : Nat → Bool) (hj : ∀ d, E.jd d = true → jd d = true) (s : St) (b : Nat)
    (h : ctl E s b ≠ .fail) : ctl { E with code := code, jd := jd } s b = ctl E s b := by
  by_cases h1 : b = 0x56
  · subst h1
    simp only [ctl, Nat.reduceEqDiff, if_false, if_true] at h ⊢
    split at h
    · split at h
      · rename_i hd
        rw [if_pos hd, if_pos (hj _ hd)]
      · exact absurd rfl h
    · exact absurd rfl h
  by_cases h2 : b = 0x57
  · subst h2
    simp only [ctl, Nat.reduceEqDiff, if_false, if_true] at h ⊢
    split at h
    · split at h
      · rename_i hz
        rw [if_pos hz, if_pos hz]
      · rename_i hz
        rw [if_neg hz, if_neg hz]
        split at h
        · rename_i hd
          rw [if_pos hd, if_pos (hj _ hd)]
        · exact absurd rfl h
    · exact absurd rfl h
  simp only [ctl, h1, h2, if_false]

theorem step2_re (E : Env) (code : Nat → Nat) (jd : Nat → Bool) (hj : ∀ d, E.jd d = true → jd d = true) (s : St)
    (hc : SameOp E.code code s.pc) (h : step2 E (.run s) ≠ .fail) :
    step2 { E with code := code, jd := jd } (.run s) = step2 E (.run s) := by
  unfold step2 at h ⊢
  simp only at h ⊢
  rw [hc.1]
  split
  · rename_i hp
    rw [wordN_congr' E.code code (s.pc + 1) _ fun i hi => hc.2.1 i hp.1 hp.2 hi]
  · rename_i hp
    rw [if_neg hp] at h
    split
    · rename_i b hb
      rw [hb] at h
      exact ctl_re E code jd hj s b h
    · rfl
    · rfl

theorem ext_re (F : Env3) (code : Nat → Nat) (jd : Nat → Bool) (s : St) (m : Nat)
    (hc : SameOp F.toEnv.code code s.pc) :
    ext (reCode F code jd) s m (F.toEnv.code s.pc) = ext F s m (F.toEnv.code s.pc) := by
  by_cases h : 0xe6 ≤ F.toEnv.code s.pc ∧ F.toEnv.code s.pc ≤ 0xe8
  · have e : (reCode F code jd).toEnv.code (s.pc + 1) = F.toEnv.code (s.pc + 1) := hc.2.2 h.1 h.2
    unfold ext
    rw [e]
    rfl
  · have h1 : F.toEnv.code s.pc ≠ 0xe6 := by omega
    have h2 : F.toEnv.code s.pc ≠ 0xe7 := by omega
    have h3 : F.toEnv.code s.pc ≠ 0xe8 := by omega
    unfold ext
    simp only [h1, h2, h3, if_false]
    rfl

theorem step3_re (F : Env3) (code : Nat → Nat) (jd : Nat → Bool) (hj : ∀ d, F.toEnv.jd d = true → jd d = true) (s : St) (m : Nat)
    (hc : SameOp F.toEnv.code code s.pc) (h : (step3 F (.run s, m)).1 ≠ .fail) :
    step3 (reCode F code jd) (.run s, m) = step3 F (.run s, m) := by
  have e0 : (reCode F code jd).toEnv.code s.pc = F.toEnv.code s.pc := hc.1
  unfold step3 at h ⊢
  dsimp only at h ⊢
  rw [e0, ext_re F code jd s m hc]
  cases he : ext F s m (F.toEnv.code s.pc) with
  | some r => rfl
  | none =>
    rw [he] at h
    show (step2 { F.toEnv with code := code, jd := jd } (.run s), _) = _
    rw [step2_re F.toEnv code jd hj s hc h]

theorem decodeByte_other (o b : Nat) (h : decodeByte o = .other b) : b = o := by
  unfold decodeByte at h
  split at h
  · cases h
  · split at h
    · cases h
    · split at h <;> (cases h) <;> rfl

theorem ite_e {α : Type} {c : Prop} [Decidable c] {a b r : α} {G : Prop} (h : (if c then a else b) = r) (h1 : a = r → G)
    (h2 : b = r → G) : G := by
  split at h
  · exact h1 h
  · exact h2 h

/-- The position after an instruction. -/
theorem next_pc (F : Env3) (s s' : St) (m m' : Nat) (h : step3 F (.run s, m) = (.run s', m')) :
    (0x5f ≤ F.toEnv.code s.pc ∧ F.toEnv.code s.pc ≤ 0x7f ∧ s'.pc = s.pc + 1 + (F.toEnv.code s.pc - 0x5f)) ∨
    (¬ (0x5f ≤ F.toEnv.code s.pc ∧ F.toEnv.code s.pc ≤ 0x7f) ∧ (s'.pc = s.pc + 1 ∨
      (0xe6 ≤ F.toEnv.code s.pc ∧ F.toEnv.code s.pc ≤ 0xe8 ∧ s'.pc = s.pc + 2) ∨
      ((F.toEnv.code s.pc = 0x56 ∨ F.toEnv.code s.pc = 0x57) ∧ F.toEnv.jd s'.pc = true ∧
        ∃ st, s.stack = s'.pc :: st))) := by
  unfold step3 at h
  dsimp only at h
  cases he : ext F s m (F.toEnv.code s.pc) with
  | some r =>
    rw [he] at h
    dsimp only at h
    subst h
    have hnp : ¬ (0x5f ≤ F.toEnv.code s.pc ∧ F.toEnv.code s.pc ≤ 0x7f) := by
      intro hp
      have := ext_fail F s m _ he
      unfold step2 at this
      simp only at this
      rw [if_pos hp] at this
      cases this
    refine Or.inr ⟨hnp, ?_⟩
    by_cases h8 : 0xe6 ≤ F.toEnv.code s.pc ∧ F.toEnv.code s.pc ≤ 0xe8
    · refine Or.inr (Or.inl ⟨h8.1, h8.2, ?_⟩)
      have : F.toEnv.code s.pc = 0xe6 ∨ F.toEnv.code s.pc = 0xe7 ∨ F.toEnv.code s.pc = 0xe8 := by omega
      rcases this with e | e | e <;> rw [e] at he <;> simp only [ext, Nat.reduceEqDiff, if_false, if_true, Option.some.injEq, Prod.mk.injEq] at he <;>
        (obtain ⟨he, _⟩ := he; split at he <;> cases he <;> rfl)
    · refine Or.inl ?_
      have h1 : F.toEnv.code s.pc ≠ 0xe6 := by omega
      have h2 : F.toEnv.code s.pc ≠ 0xe7 := by omega
      have h3 : F.toEnv.code s.pc ≠ 0xe8 := by omega
      unfold ext at he
      simp only [h1, h2, h3, if_false] at he
      clear h1 h2 h3 h8 hnp
      generalize F.toEnv.code s.pc = o at he
      repeat' (first | (cases he; done) | (cases he; rfl) | (refine ite_e he ?_ ?_ <;> clear he <;> intro he) | split at he)
  | none =>
    rw [he] at h
    dsimp only at h
    have h := (Prod.mk.inj h).1
    unfold step2 at h
    simp only at h
    split at h
    · rename_i hp
      cases h
      exact Or.inl ⟨hp.1, hp.2, rfl⟩
    · rename_i hp
      refine Or.inr ⟨hp, ?_⟩
      split at h
      · rename_i b hb
        have hbo : F.toEnv.code s.pc = b := (decodeByte_other _ _ hb).symm
        by_cases h1 : b = 0x56
        · refine Or.inr (Or.inr ⟨Or.inl (hbo.trans h1), ?_⟩)
          subst h1
          simp only [ctl, Nat.reduceEqDiff, if_false, if_true] at h
          split at h
          · split at h
            · rename_i hs hd; cases h; exact ⟨hd, _, hs⟩
            · cases h
          · cases h
        by_cases h2 : b = 0x57
        · subst h2
          simp only [ctl, Nat.reduceEqDiff, if_false, if_true] at h
          split at h
          · split at h
            · cases h; exact Or.inl rfl
            · split at h
              · rename_i hs _ hd; cases h; exact Or.inr (Or.inr ⟨Or.inr hbo, hd, _, hs⟩)
              · cases h
          · cases h
        refine Or.inl ?_
        unfold ctl at h
        simp only [h1, h2, if_false] at h
        repeat' (first | (split at h) | (cases h; done) | (cases h; rfl))
      · split at h <;> cases h
      · split at h
        · cases h; exact Or.inl rfl
        · cases h

/-- A run that ends with RETURN goes through the positions of `Good` only, and is a run of the other code. -/
theorem region_ret (F : Env3) (code : Nat → Nat) (jd : Nat → Bool) (hj : ∀ d, F.toEnv.jd d = true → jd d = true)
    (P : Nat → Prop) (hP : ∀ (s s' : St) (m m' : Nat), P s.pc → step3 F (.run s, m) = (.run s', m') → P s'.pc)
    (hg : ∀ (s : St) (m : Nat), P s.pc → SameOp F.toEnv.code code s.pc ∨ (runN3 F 2 (.run s, m)).1 = .fail) (B : List Nat) (m' : Nat) :
    ∀ (n : Nat) (s : St) (m : Nat), P s.pc → runN3 F n (.run s, m) = (.ret B, m') → runN3 (reCode F code jd) n (.run s, m) = (.ret B, m')
  | 0, _, _, _, h => by cases h
  | n + 1, s, m, hp, h => by
    have nf : ∀ k, k ≤ n + 1 → (runN3 F k (.run s, m)).1 ≠ .fail := by
      intro k hk e
      obtain ⟨d, hd⟩ : ∃ d, n + 1 = k + d := ⟨n + 1 - k, by omega⟩
      rw [hd, runN3_add] at h
      generalize runN3 F k (.run s, m) = y at h e
      obtain ⟨y, my⟩ := y
      dsimp only at e
      subst e
      rw [runN3_fail] at h
      cases h
    have hs := nf 1 (by omega)
    have h2 : SameOp F.toEnv.code code s.pc := by
      rcases hg s m hp with h1 | h1
      · exact h1
      · exfalso
        cases n with
        | zero =>
          have e2 : runN3 F 2 (.run s, m) = (.ret B, m') := by
            show step3 F (runN3 F 1 (.run s, m)) = _
            rw [h]; rfl
          rw [e2] at h1; cases h1
        | succ n => exact nf 2 (by omega) h1
    have e := step3_re F code jd hj s m h2 hs
    show runN3 (reCode F code jd) n (step3 (reCode F code jd) (.run s, m)) = _
    rw [e]
    have h' : runN3 F n (step3 F (.run s, m)) = (.ret B, m') := h
    generalize hy : step3 F (.run s, m) = y at h' ⊢
    obtain ⟨y, my⟩ := y
    cases y with
    | run s' => exact region_ret F code jd hj P hP hg B m' n s' my (hP s s' m my hp hy) h'
    | ret o =>
      have ha : ∀ (G : Env3) k, runN3 G k (.ret o, my) = (.ret o, my) := by
        intro G k; induction k with
        | zero => rfl
        | succ k ih => exact ih
      rw [ha] at h' ⊢; exact h'
    | rev o =>
      have ha : ∀ (G : Env3) k, runN3 G k (.rev o, my) = (.rev o, my) := by
        intro G k; induction k with
        | zero => rfl
        | succ k ih => exact ih
      rw [ha] at h'; cases h'
    | fail => rw [runN3_fail] at h'; cases h'

end MLDSA.KS.H4
