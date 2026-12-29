/- SPDX-License-Identifier: MIT
   DFQ87X2H when the sampler never draws the challenge: the contract does not return.

   From 22315 a run of DFQ87X2H to an end, or to the place of an EXTCODESIZE, is a run of DFQ87X2 to the same end or
   to the tail (certificate `Rv`, where DFQ87X2H is the first code). In the image `I0s` the tail stops at once, and
   DFQ87X2 has no end before its tail when the sampler never draws the challenge (`stage_div87w`). -/
import L4e.ShakeM
import H4.F87X2
import H4.W87
import H4.V87X2Rv
set_option autoImplicit false

namespace MLDSA.KS.H4.V87X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.Host (OKW FAILW shakeP keccakF PermEnv tapeN rm_of_getD NoHalt)
open MLDSA.KS.H87 (stage_div87w Pre87)
open MLDSA.KS.Rec (sgnOf)

set_option maxRecDepth 100000

def wZ : List Ev := []

theorem wZ_ok : walk I0s 15510 2000 15507 [] 6 [] =
    some (wZ, 15510, [.c 0, .c 0]) := by decide +kernel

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

/-- The places of the byte 0x3b in the code of DFQ87X2H are in the list of the certificate. -/
theorem no3b {F : Nat → Nat} {E : Env3} (h : I1.Ok F E) (hend : ∀ p, 24365 ≤ p → E.toEnv.code p ≠ 0x3b) (p : Nat)
    (hp : E.toEnv.code p = 0x3b) : stopT Rv.G.stops p ≠ none := by
  have hlt : p < 24365 := Nat.lt_of_not_le fun h => hend p h hp
  have all : (List.range 24365).all (fun p => (I1.has p (p + 1) && !Nat.beq (natCode I1.N I1.n p) 0x3b) || (stopT Rv.G.stops p).isSome || I1.im.any (fun e => Nat.beq e.1 p)) = true := by
    decide +kernel
  have := List.all_eq_true.mp all p (List.mem_range.mpr hlt)
  rw [Bool.or_eq_true, Bool.or_eq_true, Bool.and_eq_true] at this
  rcases this with (⟨h1, h2⟩ | h1) | h1
  · rw [← h.code p h1, hp] at h2
    cases h2
  · intro e; rw [e] at h1; cases h1
  · obtain ⟨e, he, h1⟩ := List.any_eq_true.mp h1
    have h1 := Nat.eq_of_beq_eq_true h1
    have := (h.imm e he).1
    rw [h1, hp] at this
    cases this

/-- In the image `I0s` the code ends from its tail. -/
theorem tail_halts {F : Nat → Nat} {E : Env3} (hI : I0s.Ok F E) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ r g' b', Sim.Halted r ∧ Reach4 E ((.run ⟨15507, S, m, rds⟩, g), buf) ((r, g'), b') := by
  obtain ⟨ρ, m', r', b1, -, w⟩ := walk_run (T := S) (Q := fun _ _ _ _ => True) hI _ _ _ _ _ _ _ _ wZ_ok (by decide) nofun F m rds buf (fun _ _ => rfl) (by play [wZ])
  obtain ⟨g1, w⟩ := w g
  obtain ⟨g2, st⟩ := step_rev E 15510 (by rw [hI.code _ (by decide)]; decide +kernel) 0 0 S m' r' g1 b1
  exact ⟨_, g2, b1, ⟨_, Or.inr rfl⟩, reach4_trans w (reach4_step st)⟩

/-- When the sampler never draws the challenge, DFQ87X2H does not return and does not revert from 22315. -/
theorem no_end87 {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (hend : ∀ p, 24365 ≤ p → E.toEnv.code p ≠ 0x3b)
    {cal : List Nat → Env3} (SC : SelfH F E cal)
    (hs : ∀ I, I.length = 64 → E.toEnv.call (F 1) I = some (shakeM I)) (Y : PermEnv E (F 1) keccakF) (xs : Nat → Nat)
    (sg y : Nat) (h5 : F 5 = sg) (ct : List Nat)
    (hnv : ∀ n c, sampleNoble .l87 (sgnOf (tapeN shakeM keccakF n ct)) ((tapeN shakeM keccakF n ct).drop 8) ≠ some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256) (hct : readMem mem 18048 64 = ct)
    (h64 : wordAt mem 18016 = 64) (hfa : 22112 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32)
    (hbl : ∀ i, i < 136 → mem (19864 + i) = (shakeM (readMem mem 18048 64)).getD i 0)
    (g : Nat) (r : Res) (hr : Sim.Halted r) (g' : Nat) (b' : List Nat) :
    ¬ Reach5 E xs ((.run ⟨22315, 19864 :: F 3 :: 18016 :: 2048 :: sg :: F 1 :: y :: R, mem, rds⟩, g), buf) ((r, g'), b') := by
  intro hreach
  have h0 := olds_ok F hF E
  have hb0 := mkCode_lt I0s F
  have P : Pre87 (E0 F E) shakeM (F 0) (F 1) (F 2) (F 3) (F 4) _ :=
    { host := hostCode h0 hb0 (hF 0 (by decide)) (hF 1 (by decide)) (hF 2 (by decide)) (hF 3 (by decide)) (hF 4 (by decide))
      hostX := hostCodeX h0
      self := { selfCall SC (hF 0 (by decide)) with }
      shake := hs
      shakeLen := Host.M.shakeM_length
      shakeBytes := Host.M.shakeM_lt }
  have D := stage_div87w shakeM (E0 F E) (F 0) (F 1) (F 2) (F 3) (F 4) _ P keccakF ⟨Y.perm, Y.lanes, Y.cdz⟩ sg y ct hnv R mem rds buf hmem hct h64 hfa hfb
  obtain ⟨ro, go, bo, old⟩ := old_first hF E sg y h5 R mem rds 0 buf hs hbl
  have V : Env2 Rv.G F E (E0 F E) :=
    { same := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
      i0 := h1
      i1 := h0
      n0 := by decide
      n1 := by decide
      call := fun _ _ _ => rfl }
  have rel : RelC Rv.G.D Rv.G.W Rv.G.nf F (y :: R) (y :: R) Rv.st ⟨22315, 19864 :: F 3 :: 18016 :: 2048 :: sg :: F 1 :: y :: R, mem, rds⟩ buf
      ⟨22504, 19864 :: 1 :: 128 :: F 3 :: 18016 :: 0 :: sg :: F 1 :: y :: R, mem, ro⟩ bo := by
    refine ⟨F, fun _ _ => rfl, rfl, rfl, ?_, ?_, fun h => absurd h (by decide), rfl, ?_⟩
    · subst h5; rfl
    · subst h5; rfl
    · intro e he
      obtain rfl := List.mem_singleton.mp he
      exact h64
  have hal : ∀ {r : Res}, Sim.Halted r → Evm4.Halted r := by rintro r ⟨o, rfl | rfl⟩ <;> trivial
  have cuts : (Rv.G.Cs.all fun c => (stopT Rv.G.stops c.p0).isNone || c.ex) = true := by decide +kernel
  have exs : ((Rv.G.Cs.filter Cut.ex).all fun c => Nat.beq c.p1 15507) = true := by decide +kernel
  obtain ⟨n, hn⟩ := hreach
  have go : ∀ z : (Res × Nat) × List Nat, (Sim.Halted z.1.1 ∨ ∃ S, z.1.1 = .run S ∧ stopT Rv.G.stops S.pc ≠ none) →
      ¬ Reach4 E ((.run ⟨22315, 19864 :: F 3 :: 18016 :: 2048 :: sg :: F 1 :: y :: R, mem, rds⟩, g), buf) z := by
    rintro z hz ⟨N, hN⟩
    have N0 : 0 < N := by
      rcases Nat.eq_zero_or_pos N with rfl | h
      · subst hN
        rcases hz with ⟨o, h | h⟩ | ⟨S, h, h2⟩
        · cases h
        · cases h
        · cases h
          exact absurd (show stopT Rv.G.stops 22315 = none by decide) h2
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
      have p1 := Nat.eq_of_beq_eq_true (List.all_eq_true.mp exs c' (List.mem_filter.mpr ⟨hc', hex⟩))
      obtain ⟨-, -, -, q1, -⟩ := h4
      obtain ⟨pp, ss, mm, rr⟩ := S1'
      dsimp only at q1
      rw [p1] at q1
      subst q1
      obtain ⟨x, g3, b3, hx, h5⟩ := tail_halts h0 ss mm rr b1' g1'
      exact D 0 _ g3 b3 (hal hx) (reach4_trans old (reach4_trans h3 h5))
  rcases reach5_split E xs r g' b' n _ hn with h | ⟨S, g1, b1, h, hc⟩
  · exact go _ (Or.inl hr) h
  · exact go _ (Or.inr ⟨S, rfl, no3b h1 hend _ hc⟩) h

end MLDSA.KS.H4.V87X2
