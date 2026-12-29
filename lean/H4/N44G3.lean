/- SPDX-License-Identifier: MIT
   DFS44G3H when the sampler never draws the challenge: the contract does not return.

   From 61763 a run of DFS44G3H to an end, or to the place of an EXTCODESIZE, is a run of DFS44G3 to the same end or
   to the tail (certificate `Rv`, where DFS44G3H is the first code). In the image `I0s` the tail stops at once, and
   DFS44G3 has no end before its tail when the sampler never draws the challenge (`stage_div44`). -/
import L4e.ShakeM
import H4.F44G3
import H4.V44G3Rv
import H4.N44G3b
set_option autoImplicit false

namespace MLDSA.KS.H4.V44G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.Host (OKW FAILW shakeP keccakF PermEnv tapeN rm_of_getD NoHalt)
open MLDSA.KS.Host (SigAt blocks absorb div_of_run)
open MLDSA.KS.Dec (accepted)
open L16d.H (sm1 MARK)
open MLDSA.KS.H4.V65G3 (exits)
open MLDSA.KS.Rec (sgnOf)

set_option maxRecDepth 100000

def wZ : List Ev := []

theorem wZ_ok : walk I0s 19052 2000 19049 [] 6 [] =
    some (wZ, 19052, [.c 0, .c 0]) := by decide +kernel

/-- A run of Evm5 to an end is a run of Evm4 to the same end, or up to the place of an EXTCODESIZE. -/
theorem reach5_split (E : Env3) (xs : Nat → Nat) (r : Res) (g' : Nat) (b' : List Nat) :
    ∀ (n : Nat) (x : (Res × Nat) × List Nat), runN5 E xs n x = ((r, g'), b') →
      Reach4 E x ((r, g'), b') ∨ ∃ S g b, Reach4 E x ((.run S, g), b) ∧ E.toEnv.code S.pc = 0x3b := by
  intro n
  induction n with
  | zero => intro x h; exact Or.inl ⟨0, h⟩
  | succ n ih =>
    intro x h
    obtain ⟨⟨y, g⟩, b⟩ := x
    have h : runN5 E xs n (step5 E xs ((y, g), b)) = ((r, g'), b') := h
    cases y with
    | run S =>
      by_cases hc : E.toEnv.code S.pc = 0x3b
      · exact Or.inr ⟨S, g, b, ⟨0, rfl⟩, hc⟩
      · rw [show step5 E xs ((.run S, g), b) = step4 E ((.run S, g), b) by simp only [step5, hc, if_false]] at h
        rcases ih _ h with h | ⟨S', g1, b1, h, h2⟩
        · exact Or.inl (reach4_trans ⟨1, rfl⟩ h)
        · exact Or.inr ⟨S', g1, b1, reach4_trans ⟨1, rfl⟩ h, h2⟩
    | ret o => exact ih _ h
    | rev o => exact ih _ h
    | fail => exact ih _ h

/-- In the image `I0s` the code ends from its tail. -/
theorem tail_halts {F : Nat → Nat} {E : Env3} (hI : I0s.Ok F E) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ r g' b', Sim.Halted r ∧ Reach4 E ((.run ⟨19049, S, m, rds⟩, g), buf) ((r, g'), b') := by
  obtain ⟨ρ, m', r', b1, -, w⟩ := walk_run (T := S) (Q := fun _ _ _ _ => True) hI _ _ _ _ _ _ _ _ wZ_ok (by decide) nofun F m rds buf (fun _ _ => rfl) (by play [wZ])
  obtain ⟨g1, w⟩ := w g
  obtain ⟨g2, st⟩ := step_rev E 19052 (by rw [hI.code _ (by decide)]; decide +kernel) 0 0 S m' r' g1 b1
  exact ⟨_, g2, b1, ⟨_, Or.inr rfl⟩, reach4_trans w (reach4_step st)⟩

/-- In the image `I0s` the code ends from the words that it writes before its tail. -/
theorem words_halt {F : Nat → Nat} {E : Env3} (hI : I0s.Ok F E) {s0 : List Sl} {v0 : List Ev}
    (w0 : walk I0s 19049 2000 48996 s0 6 [] = some (v0, 19049, [])) (d0 : ∀ a ∈ s0, a.bd 6) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat)
    (p0 : Play E (fun _ _ _ _ => True) v0 6 F m rds buf) (g : Nat) :
    ∃ r g' b', Sim.Halted r ∧ Reach4 E ((.run ⟨48996, vals F s0 ++ S, m, rds⟩, g), buf) ((r, g'), b') := by
  obtain ⟨ρ, m', r', b1, -, w⟩ := walk_run (T := S) hI _ _ _ _ _ _ _ _ w0 (by decide) d0 F m rds buf (fun _ _ => rfl) p0
  obtain ⟨g1, w⟩ := w g
  obtain ⟨r, g2, b2, hr, h⟩ := tail_halts hI S m' r' b1 g1
  exact ⟨r, g2, b2, hr, reach4_trans w h⟩

/-- When the sampler never draws the challenge, the challenge stage of DFS44G3 does not end. -/
theorem stage_div44 {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3}
    (hs : ∀ I, I.length = 32 → E.toEnv.call (F 2) (wordBytes MARK ++ I) = some (shakeM I)) (Y : PermEnv E (F 2) keccakF)
    (sg : Nat) (ct : List Nat) (hcl : ct.length = 32)
    (hnv : ∀ n c, sampleNoble .l44 (sgnOf (tapeN shakeM keccakF n ct)) ((tapeN shakeM keccakF n ct).drop 8) ≠ some c)
    (R : List Nat) (M0 : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, M0 a < 256) (hct : readMem M0 0xce0 32 = ct)
    (hf1 : 0x3cc0 ≤ wordAt M0 64) (hf2 : wordAt M0 64 < 2^32) :
    NoHalt (E0 F E) ⟨48910, 0x2cc0 :: F 2 :: sg :: R, M0, rds⟩ buf := by
  have h0 := olds_ok F hF E
  have C := hostCode h0 (mkCode_lt I0s F) (hF 0 (by decide)) (hF 2 (by decide)) (hF 3 (by decide))
  have PE : PermEnv (E0 F E) (F 2) keccakF := ⟨Y.perm, Y.lanes, Y.cdz⟩
  have hol := Host.M.shakeM_length ct
  have hob := Host.M.shakeM_lt ct
  have hc0 : (E0 F E).toEnv.call (F 2) (readMem (sm1 M0) 0xcc0 64) = some (shakeM ct) := by
    rw [show (64 : Nat) = 32 + 32 from rfl, L16i.rm_mark,
      show readMem (sm1 M0) (0xcc0 + 32) 32 = ct from (rm_ext _ _ _ _ _ fun j hj => Rec.mstore_out _ _ _ _ (by omega)).trans hct]
    exact hs _ hcl
  have e2 : ∀ n, (tapeN shakeM keccakF n ct).drop 8 = (shakeM ct).drop 8 ++ blocks keccakF n (absorb keccakF ct) := fun n =>
    List.drop_append_of_le_length (by rw [hol]; decide)
  have e1 : ∀ n, sgnOf (tapeN shakeM keccakF n ct) = sgnOf (shakeM ct) := fun n =>
    Host.sgn8_congr _ _ (fun a ha => Host.getD_append_l _ _ _ _ (by rw [hol]; omega))
  by_cases hR : (accepted 39 217 ((shakeM ct).drop 8)).length = 39
  · exfalso
    obtain ⟨c, q1, -⟩ := L16i.sample_tape_first shakeM ct hob hol 0 hR
    have hT := L16j.tape_parts shakeM ct hob hol 0
    rw [hT.1, hT.2, ← e1 0, ← e2 0] at q1
    exact hnv 0 c q1
  · obtain ⟨M, RS, hMb, hMf, hM32⟩ := L16j.stage_refillG (E0 F E) (F 0) (F 2) (F 3) _ _ C PE.cdz sg R M0 hmem rds buf
      _ hc0 hol hob hR
    have hfpM : wordAt M 64 = wordAt M0 64 := Rec.wordAt_congr M M0 64 (fun j hj => hMf _ (Or.inl (by omega)) (Or.inl (by omega)))
    have hct32 : readMem M 0xce0 32 = ct := by
      rw [← hct]
      exact rm_ext _ _ _ _ _ (fun j hj => hMf _ (Or.inr (by omega)) (Or.inl (by omega)))
    have hout : (E0 F E).toEnv.call (F 2) (wordBytes MARK ++ readMem M 0xce0 32) = some (shakeM ct) := by
      rw [hct32]; exact hs _ hcl
    apply div_of_run RS
    apply L16m.rf_run_divG (E0 F E) (F 0) (F 2) (F 3) _ _ C keccakF (F 2) PE.perm PE.lanes PE.cdz sg (wordAt M0 64) R M 136 _ hMb hfpM
      hf1 hf2 hM32 _ hout hol hob
    intro k c hc
    rw [hct32, ← e1 k, ← e2 k] at hc
    exact hnv k c hc

/-- When the sampler never draws the challenge, DFS44G3H does not return and does not revert from 61763. -/
theorem no_end44 {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (hend : ∀ p, 50949 ≤ p → E.toEnv.code p ≠ 0x3b)
    (hs : ∀ I, I.length = 32 → E.toEnv.call (F 2) (wordBytes MARK ++ I) = some (shakeM I)) (Y : PermEnv E (F 2) keccakF) (xs : Nat → Nat)
    (sg : Nat) (h5 : F 5 = sg) (ct : List Nat) (hcl : ct.length = 32)
    (hnv : ∀ n c, sampleNoble .l44 (sgnOf (tapeN shakeM keccakF n ct)) ((tapeN shakeM keccakF n ct).drop 8) ≠ some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256) (hct : readMem mem 0xce0 32 = ct)
    (hf1 : 0x3cc0 ≤ wordAt mem 64) (hf2 : wordAt mem 64 < 2^32)
    (g : Nat) (r : Res) (hr : Sim.Halted r) (g' : Nat) (b' : List Nat) :
    ¬ Reach5 E xs ((.run ⟨48827, 0x2cc0 :: F 2 :: sg :: R, mem, rds⟩, g), buf) ((r, g'), b') := by
  intro hreach
  have h0 := olds_ok F hF E
  have D := stage_div44 hF hs Y sg ct hcl hnv R mem rds buf hmem hct hf1 hf2
  have V : Env2 Rv.G F E (E0 F E) :=
    { same := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
      i0 := h1
      i1 := h0
      n0 := by decide
      n1 := by decide
      call := fun _ _ _ => rfl }
  have rel : RelC Rv.G.D Rv.G.W Rv.G.nf F R R Rv.st ⟨48827, 0x2cc0 :: F 2 :: sg :: R, mem, rds⟩ buf
      ⟨48910, 0x2cc0 :: F 2 :: sg :: R, mem, rds⟩ buf := by
    refine ⟨F, fun _ _ => rfl, rfl, rfl, ?_, ?_, fun _ => ⟨rfl, rfl⟩, rfl, nofun⟩
    · subst h5; rfl
    · subst h5; rfl
  have hal : ∀ {r : Res}, Sim.Halted r → Evm4.Halted r := by rintro r ⟨o, rfl | rfl⟩ <;> trivial
  have cuts : (Rv.G.Cs.all fun c => (stopT Rv.G.stops c.p0).isNone || c.ex) = true := by decide +kernel
  obtain ⟨n, hn⟩ := hreach
  have go : ∀ z : (Res × Nat) × List Nat, (Sim.Halted z.1.1 ∨ ∃ S, z.1.1 = .run S ∧ stopT Rv.G.stops S.pc ≠ none) →
      ¬ Reach4 E ((.run ⟨48827, 0x2cc0 :: F 2 :: sg :: R, mem, rds⟩, g), buf) z := by
    rintro z hz ⟨N, hN⟩
    have N0 : 0 < N := by
      rcases Nat.eq_zero_or_pos N with rfl | h
      · subst hN
        rcases hz with ⟨o, h | h⟩ | ⟨S, h, h2⟩
        · cases h
        · cases h
        · cases h
          exact absurd (show stopT Rv.G.stops 48827 = none by decide) h2
      · exact h
    rcases sim_run (μ := mem) V Rv.ok z hz N N0 Rv.st _ _ g 0 buf buf Rv.okst rfl rel (fun _ _ => rfl) hN with
      ⟨⟨hh, -⟩, g2, b2, h⟩ | ⟨c', hc', S0', S1', g0', g1', b0', b1', k, h1, h2, -, h3, h4, -⟩
    · exact D 0 _ g2 b2 (hal hh) h
    · have hex : c'.ex = true := by
        rcases h2 with h2 | rfl
        · exact h2
        · have e := List.all_eq_true.mp cuts c' hc'
          rw [Bool.or_eq_true] at e
          refine e.resolve_left fun e => ?_
          subst h1
          obtain ⟨-, -, p0, -⟩ := h4
          rcases hz with ⟨o, h | h⟩ | ⟨S, h, h2⟩
          · cases h
          · cases h
          · cases h
            rw [p0] at h2
            exact h2 (Option.isNone_iff_eq_none.mp e)
      obtain ⟨σ, hF6, -, q1, -, a1, -⟩ := h4
      obtain ⟨pp, ss, mm, rr⟩ := S1'
      dsimp only at q1 a1
      have s2 := hF6 2 (by decide)
      have s5 := hF6 5 (by decide)
      rcases List.mem_cons.mp (exits Rv.ex_ok hc' hex) with rfl | mem2
      · have a1 : ss = [11456, 128, σ 2, σ 5] ++ R := a1
        rw [s2, s5] at a1
        subst q1 a1
        obtain ⟨x, g3, b3, hx, h5⟩ := words_halt h0 wQ0_ok (bdB_iff (by decide)) R mm rr b1' (by play [wQ0]) g1'
        exact D 0 _ g3 b3 (hal hx) (reach4_trans h3 h5)
      · obtain rfl := List.mem_singleton.mp mem2
        have a1 : ss = [0, 2048, σ 2, σ 5] ++ R := a1
        rw [s2, s5] at a1
        subst q1 a1
        obtain ⟨x, g3, b3, hx, h5⟩ := words_halt h0 wQ0r_ok (bdB_iff (by decide)) R mm rr b1' (by play [wQ0r]) g1'
        exact D 0 _ g3 b3 (hal hx) (reach4_trans h3 h5)
  rcases reach5_split E xs r g' b' n _ hn with h | ⟨S, g1, b1, h, hc⟩
  · exact go _ (Or.inl hr) h
  · exact go _ (Or.inr ⟨S, rfl, no3b h1 hend _ hc⟩) h

end MLDSA.KS.H4.V44G3
