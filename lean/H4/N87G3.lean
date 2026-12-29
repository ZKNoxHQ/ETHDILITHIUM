/- SPDX-License-Identifier: MIT
   DFQ87G3H when the sampler never draws the challenge: the contract does not return.

   From 57684 a run of DFQ87G3H to an end, or to the place of an EXTCODESIZE, is a run of DFQ87G3 to the same end or
   to the tail (certificate `Rv`, where DFQ87G3H is the first code). In the image `I0s` the tail stops at once, and
   DFQ87G3 has no end before its tail when the sampler never draws the challenge (`stage_div87w`). -/
import L4e.ShakeM
import H4.F87G3
import H4.W87G
import H4.V87G3Rv
import H4.N87G3b
set_option autoImplicit false

namespace MLDSA.KS.H4.V87G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.Host (OKW FAILW shakeP keccakF PermEnv tapeN rm_of_getD NoHalt)
open MLDSA.KS.H87G (stage_div87w Pre87)
open MLDSA.KS.Rec (sgnOf)

set_option maxRecDepth 100000

def wZ : List Ev := []

theorem wZ_ok : walk I0s 50818 2000 50815 [] 6 [] =
    some (wZ, 50818, [.c 0, .c 0]) := by decide +kernel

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
    ∃ r g' b', Sim.Halted r ∧ Reach4 E ((.run ⟨50815, S, m, rds⟩, g), buf) ((r, g'), b') := by
  obtain ⟨ρ, m', r', b1, -, w⟩ := walk_run (T := S) (Q := fun _ _ _ _ => True) hI _ _ _ _ _ _ _ _ wZ_ok (by decide) nofun F m rds buf (fun _ _ => rfl) (by play [wZ])
  obtain ⟨g1, w⟩ := w g
  obtain ⟨g2, st⟩ := step_rev E 50818 (by rw [hI.code _ (by decide)]; decide +kernel) 0 0 S m' r' g1 b1
  exact ⟨_, g2, b1, ⟨_, Or.inr rfl⟩, reach4_trans w (reach4_step st)⟩

/-- In the image `I0s` the code ends from the words that it writes before its tail. -/
theorem words_halt {F : Nat → Nat} {E : Env3} (hI : I0s.Ok F E) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ r g' b', Sim.Halted r ∧ Reach4 E ((.run ⟨57772, F 2 :: F 5 :: 32 :: S, m, rds⟩, g), buf) ((r, g'), b') := by
  obtain ⟨ρ, m', r', b1, -, w⟩ := walk_run (T := S) (Q := fun _ _ _ _ => True) hI _ _ _ _ _ _ _ _ wQ0_ok (by decide) (bdB_iff (by decide)) F m rds buf
    (fun _ _ => rfl) (by play [wQ0])
  obtain ⟨g1, w⟩ := w g
  obtain ⟨r, g2, b2, hr, h⟩ := tail_halts hI S m' r' b1 g1
  exact ⟨r, g2, b2, hr, reach4_trans w h⟩

/-- When the sampler never draws the challenge, DFQ87G3H does not return and does not revert from 57684. -/
theorem no_end87 {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (hend : ∀ p, 59801 ≤ p → E.toEnv.code p ≠ 0x3b)
    {cal : List Nat → Env3} (SC : SelfH F E cal)
    (hs : ∀ I, I.length = 64 → E.toEnv.call (F 2) (wordBytes MARK ++ I) = some (shakeM I)) (Y : PermEnv E (F 2) keccakF) (xs : Nat → Nat)
    (sg y : Nat) (h5 : F 5 = sg) (ct : List Nat)
    (hnv : ∀ n c, sampleNoble .l87 (sgnOf (tapeN shakeM keccakF n ct)) ((tapeN shakeM keccakF n ct).drop 8) ≠ some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256) (hct : readMem mem 17952 64 = ct)
    (h64 : wordAt mem 17920 = 64) (hfa : 22016 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32)
    (hbl : ∀ i, i < 136 → mem (19768 + i) = (shakeM (readMem mem 17952 64)).getD i 0)
    (g : Nat) (r : Res) (hr : Sim.Halted r) (g' : Nat) (b' : List Nat) :
    ¬ Reach5 E xs ((.run ⟨57684, 19768 :: F 3 :: 17920 :: 2048 :: sg :: F 1 :: y :: R, mem, rds⟩, g), buf) ((r, g'), b') := by
  intro hreach
  have h0 := olds_ok F hF E
  have hb0 := mkCode_lt I0s F
  have P : Pre87 (E0 F E) shakeM (F 0) (F 2) (F 3) (F 4) KC cal :=
    { host := hostCode h0 hb0 (hF 0 (by decide)) (hF 2 (by decide)) (hF 3 (by decide)) (hF 4 (by decide))
      self := { selfCall SC (hF 0 (by decide)) with }
      spec := fwdSpec
      raw := fwdRaw
      shake := hs
      shakeLen := Host.M.shakeM_length
      shakeBytes := Host.M.shakeM_lt }
  have D := stage_div87w shakeM (E0 F E) (F 0) (F 2) (F 3) (F 4) KC cal P keccakF ⟨Y.perm, Y.lanes, Y.cdz⟩ sg y ct hnv R mem rds buf hmem hct h64 hfa hfb
  obtain ⟨ro, go, bo, old⟩ := old_first hF E sg y h5 R mem rds 0 buf hs h64 hmem hbl
  have V : Env2 Rv.G F E (E0 F E) :=
    { same := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
      i0 := h1
      i1 := h0
      n0 := by decide
      n1 := by decide
      call := fun _ _ _ => rfl }
  have rel : RelC Rv.G.D Rv.G.W Rv.G.nf F (y :: R) (y :: R) Rv.st ⟨57684, 19768 :: F 3 :: 17920 :: 2048 :: sg :: F 1 :: y :: R, mem, rds⟩ buf
      ⟨57856, 19768 :: 1 :: 128 :: F 3 :: 17920 :: 0 :: sg :: F 2 :: y :: R, mem, ro⟩ bo := by
    refine ⟨F, fun _ _ => rfl, rfl, rfl, ?_, ?_, fun h => absurd h (by decide), rfl, ?_⟩
    · subst h5; rfl
    · subst h5; rfl
    · intro e he
      obtain rfl := List.mem_singleton.mp he
      exact h64
  have hal : ∀ {r : Res}, Sim.Halted r → Evm4.Halted r := by rintro r ⟨o, rfl | rfl⟩ <;> trivial
  have cuts : (Rv.G.Cs.all fun c => (stopT Rv.G.stops c.p0).isNone || c.ex) = true := by decide +kernel
  obtain ⟨n, hn⟩ := hreach
  have go : ∀ z : (Res × Nat) × List Nat, (Sim.Halted z.1.1 ∨ ∃ S, z.1.1 = .run S ∧ stopT Rv.G.stops S.pc ≠ none) →
      ¬ Reach4 E ((.run ⟨57684, 19768 :: F 3 :: 17920 :: 2048 :: sg :: F 1 :: y :: R, mem, rds⟩, g), buf) z := by
    rintro z hz ⟨N, hN⟩
    have N0 : 0 < N := by
      rcases Nat.eq_zero_or_pos N with rfl | h
      · subst hN
        rcases hz with ⟨o, h | h⟩ | ⟨S, h, h2⟩
        · cases h
        · cases h
        · cases h
          exact absurd (show stopT Rv.G.stops 57684 = none by decide) h2
      · exact h
    rcases sim_run (μ := mem) V Rv.ok z hz N N0 Rv.st _ _ g go buf bo Rv.okst rfl rel (fun _ _ => rfl) hN with
      ⟨⟨hh, -⟩, g2, b2, h⟩ | ⟨c', hc', S0', S1', g0', g1', b0', b1', k, h1, h2, -, h3, h4, -⟩
    · exact D 0 _ g2 b2 (hal hh) (reach4_trans old h)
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
      obtain rfl := List.mem_singleton.mp (exits Rv.ex_ok hc' hex)
      obtain ⟨σ, hF6, -, q1, -, a1, -⟩ := h4
      obtain ⟨pp, ss, mm, rr⟩ := S1'
      dsimp only at q1 a1
      have a1 : ss = [σ 2, σ 5, 32] ++ (y :: R) := a1
      rw [hF6 2 (by decide), hF6 5 (by decide)] at a1
      subst q1 a1
      obtain ⟨x, g3, b3, hx, h5⟩ := words_halt h0 (y :: R) mm rr b1' g1'
      exact D 0 _ g3 b3 (hal hx) (reach4_trans old (reach4_trans h3 h5))
  rcases reach5_split E xs r g' b' n _ hn with h | ⟨S, g1, b1, h, hc⟩
  · exact go _ (Or.inl hr) h
  · exact go _ (Or.inr ⟨S, rfl, no3b h1 hend _ hc⟩) h

end MLDSA.KS.H4.V87G3
