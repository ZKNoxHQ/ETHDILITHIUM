/- SPDX-License-Identifier: MIT
   DFQ44X2H when the sampler never draws the challenge: the contract does not return.

   From 21900 a run of DFQ44X2H to an end, or to the place of an EXTCODESIZE, is a run of DFQ44X2 to the same end or
   to the last hash (certificate `Rv`, where DFQ44X2H is the first code). DFQ44X2 always ends from its last hash, and it
   has no end when the sampler never draws the challenge (`stage_div44w`). -/
import L4e.ShakeM
import H4.F44X2
import H4.WD44
import H4.V44X2Rv
set_option autoImplicit false

namespace MLDSA.KS.H4.V44X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt)
open MLDSA.KS.H44 (stage_div44w)
open MLDSA.KS.Host (OKW FAILW shakeP keccakF PermEnv tapeN rm_of_getD NoHalt)
open MLDSA.KS.Rec (sgnOf)

set_option maxRecDepth 100000

def wP : List Ev := [.pu 81 [.c 2176], .pu 90 []]

theorem wP_ok : walk I0 13580 2000 13566 [] 6 [] =
    some (wP, 13580, [.v 7, .v 6, .c 2496, .c 832, .c 0, .c 32]) := by decide +kernel

def wQ1 : List Ev := [.pu 21 [.v 5], .pu 61 [], .pu 24 [.c 136, .v 7], .pu 23 [.v 8, .v 6], .jz (.v 9) true, .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 11, .v 10], .jz (.v 12) true, .pu 81 [.c 2272], .wr 82 [.c 0, .v 13]]

theorem wQ1_ok : walk I0 13611 2000 13581 [.v 5] 6 [true, true] =
    some (wQ1, 13611, [.c 0, .c 32]) := by decide +kernel

def wQ0 : List Ev := [.pu 21 [.v 5], .pu 61 [], .pu 24 [.c 136, .v 7], .pu 23 [.v 8, .v 6], .jz (.v 9) true, .pu 81 [.c 2208], .pu 81 [.c 0], .pu 24 [.v 11, .v 10], .jz (.v 12) false, .pu 81 [.c 2304], .wr 82 [.c 0, .v 13]]

theorem wQ0_ok : walk I0 13622 2000 13581 [.v 5] 6 [true, false] =
    some (wQ0, 13622, [.c 0, .c 32]) := by decide +kernel

def wQr : List Ev := [.pu 21 [.v 5], .pu 61 [], .pu 24 [.c 136, .v 7], .pu 23 [.v 8, .v 6], .jz (.v 9) false, .wr 82 [.c 0, .c 2437772736]]

theorem wQr_ok : walk I0 13635 2000 13581 [.v 5] 6 [false] =
    some (wQr, 13635, [.c 28, .c 4]) := by decide +kernel

/-- DFQ44X2 ends from its last hash, whatever the helper answers. -/
theorem old_halts {F : Nat → Nat} {E : Env3} (hI : I0.Ok F E) (S : List Nat) (m : Nat → Nat) (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ r g' b', Sim.Halted r ∧ Reach4 E ((.run ⟨13566, S, m, rds⟩, g), buf) ((r, g'), b') := by
  obtain ⟨ρ, m', r', b1, ⟨a, e1⟩, w⟩ := walk_run (T := S)
    (Q := fun ρ _ _ _ => ∃ a, vals ρ [.v 7, .v 6, .c 2496, .c 832, .c 0, .c 32] = [ρ 7, a, 2496, 832, 0, 32])
    hI _ _ _ _ _ _ _ _ wP_ok (by decide) nofun F m rds buf (fun _ _ => rfl) (by play [wP]; exact ⟨_, rfl⟩)
  rw [e1] at w
  obtain ⟨g1, w⟩ := w g
  obtain ⟨g2, st⟩ := step_call E 13580 (by rw [hI.code _ (by decide)]; decide +kernel) (ρ 7) a 2496 832 0 32 S m' r' g1 b1
  have key : ∀ (f : Nat) (M : Nat → Nat) (r : Nat) (b : List Nat) (g : Nat), ∃ x g' b', Sim.Halted x ∧
      Reach4 E ((.run ⟨13581, f :: S, M, r⟩, g), b) ((x, g'), b') := by
    intro f M r b g
    let ρ0 : Nat → Nat := fun i => if i = 5 then f else F i
    have e0 : ∀ i, i < I0.nf → ρ0 i = F i := fun i hi => if_neg (by have hi : i < 5 := hi; omega)
    by_cases h1 : wor (wxor 136 r) (if f = 0 then 1 else 0) = 0
    · by_cases h2 : wxor (wordAt M 0) (wordAt M 2208) = 0
      · obtain ⟨ρ, m', r', b1, -, w⟩ := walk_run (T := S) (Q := fun _ _ _ _ => True) hI _ _ _ _ _ _ _ _ wQ1_ok (by decide)
          (bdB_iff (by decide)) ρ0 M r b e0 (by play [wQ1, ρ0, h1, h2])
        obtain ⟨g1, w⟩ := w g
        obtain ⟨g2, st⟩ := step_ret E 13611 (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r' g1 b1
        exact ⟨_, g2, b1, ⟨_, Or.inl rfl⟩, reach4_trans w (reach4_step st)⟩
      · obtain ⟨ρ, m', r', b1, -, w⟩ := walk_run (T := S) (Q := fun _ _ _ _ => True) hI _ _ _ _ _ _ _ _ wQ0_ok (by decide)
          (bdB_iff (by decide)) ρ0 M r b e0 (by play [wQ0, ρ0, h1, h2])
        obtain ⟨g1, w⟩ := w g
        obtain ⟨g2, st⟩ := step_ret E 13622 (by rw [hI.code _ (by decide)]; decide +kernel) 0 32 S m' r' g1 b1
        exact ⟨_, g2, b1, ⟨_, Or.inl rfl⟩, reach4_trans w (reach4_step st)⟩
    · obtain ⟨ρ, m', r', b1, -, w⟩ := walk_run (T := S) (Q := fun _ _ _ _ => True) hI _ _ _ _ _ _ _ _ wQr_ok (by decide)
          (bdB_iff (by decide)) ρ0 M r b e0 (by play [wQr, ρ0, h1])
      obtain ⟨g1, w⟩ := w g
      obtain ⟨g2, st⟩ := step_rev E 13635 (by rw [hI.code _ (by decide)]; decide +kernel) 28 4 S m' r' g1 b1
      exact ⟨_, g2, b1, ⟨_, Or.inr rfl⟩, reach4_trans w (reach4_step st)⟩
  cases hc : E.toEnv.call a (readMem m' 2496 832) with
  | some out =>
    rw [hc] at st
    obtain ⟨x, g', b', hx, h⟩ := key 1 (writeMem m' 0 (out.take 32)) out.length out g2
    exact ⟨x, g', b', hx, reach4_trans w (reach4_trans (reach4_step st) h)⟩
  | none =>
    rw [hc] at st
    obtain ⟨x, g', b', hx, h⟩ := key 0 m' 0 [] g2
    exact ⟨x, g', b', hx, reach4_trans w (reach4_trans (reach4_step st) h)⟩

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

/-- The places of the byte 0x3b in the code of DFQ44X2H are in the list of the certificate. -/
theorem no3b {F : Nat → Nat} {E : Env3} (h : I1.Ok F E) (hend : ∀ p, 23964 ≤ p → E.toEnv.code p ≠ 0x3b) (p : Nat)
    (hp : E.toEnv.code p = 0x3b) : stopT Rv.G.stops p ≠ none := by
  have hlt : p < 23964 := Nat.lt_of_not_le fun h => hend p h hp
  have all : (List.range 23964).all (fun p => (I1.has p (p + 1) && !Nat.beq (natCode I1.N I1.n p) 0x3b) || (stopT Rv.G.stops p).isSome || I1.im.any (fun e => Nat.beq e.1 p)) = true := by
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

/-- When the sampler never draws the challenge, DFQ44X2H does not return and does not revert from 21900. -/
theorem no_end44 {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (hend : ∀ p, 23964 ≤ p → E.toEnv.code p ≠ 0x3b)
    (hs : ∀ I, I.length = 32 → E.toEnv.call (F 1) I = some (shakeM I)) (Y : PermEnv E (F 1) keccakF) (xs : Nat → Nat)
    (sg : Nat) (h5 : F 5 = sg) (ct : List Nat)
    (hnv : ∀ n c, sampleNoble .l44 (sgnOf (tapeN shakeM keccakF n ct)) ((tapeN shakeM keccakF n ct).drop 8) ≠ some c)
    (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (hmem : ∀ a, mem a < 256) (hct : readMem mem 11552 32 = ct)
    (h32 : wordAt mem 11520 = 32) (hfa : 15616 ≤ wordAt mem 64) (hfb : wordAt mem 64 < 2^32)
    (g : Nat) (r : Res) (hr : Sim.Halted r) (g' : Nat) (b' : List Nat) :
    ¬ Reach5 E xs ((.run ⟨21900, 11520 :: F 3 :: F 1 :: sg :: R, mem, rds⟩, g), buf) ((r, g'), b') := by
  intro hreach
  have h0 := old_ok F hF E E.toEnv.call
  have hb0 := mkCode_lt I0 F
  have D := stage_div44w shakeM (E0 F E) (F 0) (F 1) (F 2) (F 3) (F 4)
    (hostCode h0 hb0 (hF 0 (by decide)) (hF 1 (by decide)) (hF 2 (by decide)) (hF 3 (by decide))) (recCode h0 hb0) hs
    Host.M.shakeM_length Host.M.shakeM_lt keccakF ⟨Y.perm, Y.lanes, Y.cdz⟩ sg ct hnv R mem rds buf hmem hct h32 hfa hfb
  have V : Env2 Rv.G F E (E0 F E) :=
    { same := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
      i0 := h1
      i1 := h0
      n0 := by decide
      n1 := by decide
      call := fun _ _ _ => rfl }
  have rel : RelC Rv.G.D Rv.G.W Rv.G.nf F R R Rv.st ⟨21900, 11520 :: F 3 :: F 1 :: sg :: R, mem, rds⟩ buf
      ⟨22040, 11520 :: F 3 :: F 1 :: sg :: R, mem, rds⟩ buf := by
    refine ⟨fun i => if i = 6 then F 3 else if i = 7 then F 1 else F i, ?_, rfl, rfl, ?_, ?_, fun _ => ⟨rfl, rfl⟩, rfl, ?_⟩
    · intro i hi
      have hi : i < 6 := hi
      dsimp only
      rw [if_neg (by omega), if_neg (by omega)]
    · subst h5; rfl
    · subst h5; rfl
    · intro e he
      obtain rfl := List.mem_singleton.mp he
      exact h32
  have hal : ∀ {r : Res}, Sim.Halted r → Evm4.Halted r := by rintro r ⟨o, rfl | rfl⟩ <;> trivial
  have cuts : (Rv.G.Cs.all fun c => (stopT Rv.G.stops c.p0).isNone || c.ex) = true := by decide +kernel
  have exs : ((Rv.G.Cs.filter Cut.ex).all fun c => Nat.beq c.p1 13566) = true := by decide +kernel
  obtain ⟨n, hn⟩ := hreach
  have go : ∀ z : (Res × Nat) × List Nat, (Sim.Halted z.1.1 ∨ ∃ S, z.1.1 = .run S ∧ stopT Rv.G.stops S.pc ≠ none) →
      ¬ Reach4 E ((.run ⟨21900, 11520 :: F 3 :: F 1 :: sg :: R, mem, rds⟩, g), buf) z := by
    rintro z hz ⟨N, hN⟩
    have N0 : 0 < N := by
      rcases Nat.eq_zero_or_pos N with rfl | h
      · subst hN
        rcases hz with ⟨o, h | h⟩ | ⟨S, h, h2⟩
        · cases h
        · cases h
        · cases h
          exact absurd (show stopT Rv.G.stops 21900 = none by decide) h2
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
      have p1 := Nat.eq_of_beq_eq_true (List.all_eq_true.mp exs c' (List.mem_filter.mpr ⟨hc', hex⟩))
      obtain ⟨-, -, -, q1, -⟩ := h4
      obtain ⟨pp, ss, mm, rr⟩ := S1'
      dsimp only at q1
      rw [p1] at q1
      subst q1
      obtain ⟨x, g3, b3, hx, h5⟩ := old_halts h0 ss mm rr b1' g1'
      exact D 0 _ g3 b3 (hal hx) (reach4_trans h3 h5)
  rcases reach5_split E xs r g' b' n _ hn with h | ⟨S, g1, b1, h, hc⟩
  · exact go _ (Or.inl hr) h
  · exact go _ (Or.inr ⟨S, rfl, no3b h1 hend _ hc⟩) h

end MLDSA.KS.H4.V44X2
