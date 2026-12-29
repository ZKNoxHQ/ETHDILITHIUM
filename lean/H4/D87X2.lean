/- SPDX-License-Identifier: MIT
   DFQ87X2H at the decode stage: the decode of DFQ87X2 carried over by simulation. The two codes write the same memory
   in this stage. The decode stage gives 0 for a rejected signature, and 18016 (the place of c̃) for an accepted one. -/
import H4.T87X2
import H4.E87X2
import H4.V87X2Dec
import H4.V87X2NbD
import H4.V87X2NbZ
import L5k.Decode87
import L5f.Evm5
set_option autoImplicit false

namespace MLDSA.KS.H4.V87X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.H87 (kHint87 kPoly87 idxOf87 cntOf87 Hint87Spec SelfCall87 decode_accept87 decode_reject87)
open MLDSA.KS.L5g (ZRange87)
open MLDSA.KS.Dec (zcoef)
open MLDSA.KS.Host (OKW FAILW shakeP keccakF)

set_option maxRecDepth 100000

def wS0 : List Ev := [.pu 2 [.c 0, .v 8], .pu 24 [.c 4294967295, .v 9], .pu 27 [.c 224, .v 10], .wr 82 [.c 0, .v 11]]

theorem wS0_ok : walk I1 971 2000 22164 [.c 0, .c 953, .v 6, .v 5, .v 7, .v 8] 9 [] =
    some (wS0, 971, [.c 0, .c 32]) := by decide +kernel

def wA9 : List Ev := [.pu 84 [.c 0]]

theorem wA9_ok : walk I0s 22112 2000 22097 [.c 18016, .v 6, .v 7, .v 8, .c 953, .v 9] 10 [] =
    some (wA9, 22112, [.v 10, .c 23842, .v 10, .v 6, .v 7, .v 8, .c 18016, .v 9]) := by decide +kernel

theorem exits {G : Gl} {l : List Cut} (h : G.Cs.filter Cut.ex = l) {c : Cut} (hc : c ∈ G.Cs) (he : c.ex = true) : c ∈ l :=
  h ▸ List.mem_filter.mpr ⟨hc, he⟩

/-- The frame E with the code of DFQ87X2 before its tail, and its own calls. -/
abbrev E0 (F : Nat → Nat) (E : Env3) : Env3 := withCode E (mkCode I0s F) E.toEnv.call

theorem olds_ok (F : Nat → Nat) (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) : I0s.Ok F (E0 F E) :=
  mkCode_ok I0s F (by decide +kernel) (fun e he => by
    have : ∀ e ∈ I0s.im, e.2 < 5 := by decide
    exact hF _ (this e he)) _ rfl fun _ _ => rfl

theorem envD {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (G : Gl) (h0 : G.I0 = I0s) (h2 : G.I1 = I1)
    (hn : 5 ≤ G.nf) : Env2 G F (E0 F E) E :=
  { same := same_withCode E _ _
    i0 := h0 ▸ olds_ok F hF E
    i1 := h2 ▸ h1
    n0 := by rw [h0]; exact hn
    n1 := by rw [h2]; exact hn
    call := fun _ _ _ => rfl }

theorem envN {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) (G : Gl) (h0 : G.I0 = I0s) (h2 : G.I1 = I0s)
    (hn : 5 ≤ G.nf) : Env2 G F (E0 F E) (E0 F E) :=
  { same := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
    i0 := h0 ▸ olds_ok F hF E
    i1 := h2 ▸ olds_ok F hF E
    n0 := by rw [h0]; exact hn
    n1 := by rw [h2]; exact hn
    call := fun _ _ _ => rfl }

/-- The stack of DFQ87X2H at the decode stage. -/
abbrev hstk (F : Nat → Nat) (sg : Nat) (R : List Nat) : List Nat :=
  sg :: F 3 :: 0x5694 :: 953 :: F 3 :: sg :: F 1 :: 0xfdb52ce7 :: R

theorem relDec (F : Nat → Nat) (sg : Nat) (T0 R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RelC Dec.G.D Dec.G.W Dec.G.nf F T0 (0xfdb52ce7 :: R) Dec.st ⟨21637, sg :: F 3 :: 22097 :: sg :: F 1 :: F 3 :: 953 :: T0, mem, rds⟩ buf
      ⟨21703, hstk F sg R, mem, rds⟩ buf := by
  refine ⟨fun i => if i = 6 then sg else F i, ?_, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, rfl, fun e he => by cases he⟩
  intro i hi
  have hi : i < 6 := hi
  dsimp only
  rw [if_neg (by omega)]

/-- After the decode stage of DFQ87X2, the code reads the size of the root key contract. -/
theorem no_end {F : Nat → Nat} {E : Env3} (h : I0s.Ok F E) {a1 a2 a3 a4 : Nat} {R : List Nat} {m : Nat → Nat} {rds g g' : Nat} {b b' : List Nat}
    {r : Res} (hr : H4.Sim.Halted r) (hh : Reach4 E ((.run ⟨22097, 18016 :: a1 :: a2 :: a3 :: 953 :: a4 :: R, m, rds⟩, g), b) ((r, g'), b')) : False := by
  let ρ0 : Nat → Nat := fun i => if i = 6 then a1 else if i = 7 then a2 else if i = 8 then a3 else if i = 9 then a4 else F i
  obtain ⟨ρ, m', r', b1, -, w⟩ := walk_run (T := R) (Q := fun _ _ _ _ => True) h _ _ _ _ _ _ _ _ wA9_ok (by decide) (bdB_iff (by decide)) ρ0 m rds b
    (fun i hi => by have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]) (by play [wA9])
  obtain ⟨g1, w⟩ := w g
  have x := reach_after hr w hh
  obtain ⟨n, x⟩ := x
  cases n with
  | zero => obtain ⟨o, rfl | rfl⟩ := hr <;> cases x
  | succ n =>
    have f := step_bad E 22112 0x3b (by rw [h.code _ (by decide)]; decide +kernel) (Or.inr (Or.inl rfl))
      (vals ρ [.v 10, .c 23842, .v 10, .v 6, .v 7, .v 8, .c 18016, .v 9] ++ R) m' r' g1 b1
    have x : runN4 E n (step4 E ((.run ⟨22112, vals ρ [.v 10, .c 23842, .v 10, .v 6, .v 7, .v 8, .c 18016, .v 9] ++ R, m', r'⟩, g1), b1)) =
      ((r, g'), b') := x
    generalize step4 E _ = y at x f
    obtain ⟨⟨y, my⟩, by'⟩ := y
    dsimp only at f
    subst f
    rw [Sim.runN4_failed] at x
    obtain ⟨o, rfl | rfl⟩ := hr <;> cases x

/-- What the decode stage of DFQ87X2 finds wrong in the signature. -/
def Bad87 (E : Env3) (sg : Nat) : Prop :=
  hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = none ∨
    ∃ j, j < 7 ∧ ¬ ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j))

/-- After a rejection by the decode stage, DFQ87X2H returns the failure word. -/
theorem rej_ret {F : Nat → Nat} {E : Env3} (h1 : I1.Ok F E) (a b c : Nat) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨22164, 0 :: 953 :: a :: b :: c :: 0xfdb52ce7 :: R, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  let ρ0 : Nat → Nat := fun i => if i = 5 then b else if i = 6 then a else if i = 7 then c else if i = 8 then 0xfdb52ce7 else F i
  have e0 : ∀ i, i < I1.nf → ρ0 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  have x : mstore mem 0 (wshl 224 (wxor 4294967295 (wmul 0 0xfdb52ce7))) = mstore mem 0 FAILW := congrArg _ (by decide)
  obtain ⟨ρ, m', r, b1, h5, h⟩ := walk_run (T := R) (Q := fun _ m' _ _ => readMem m' 0 32 = wordBytes FAILW) h1 _ _ _ _ _ _ _ _ wS0_ok
    (by decide) (bdB_iff (by decide)) ρ0 mem rds buf e0 (by
      play [wS0, ρ0]
      first
        | (rw [x]; exact Host.rm_mstore _ _ _)
        | exact ⟨_, rfl, by rw [x]; exact Host.rm_mstore _ _ _⟩)
  rw [← h5]
  exact run_end h (run_ret (by rw [h1.code _ (by decide)]; decide +kernel) 0 32 R m' r b1)

theorem dec_exits {c' : Cut} (hc : c' ∈ Dec.G.Cs) (he : c'.ex = true) :
    c' = ⟨22097, 22164, [.c 0, .v 6, .v 1, .v 3, .c 953], [.c 0, .c 953, .v 3, .v 6, .v 1], none, [], 7, true, true⟩ ∨
    c' = ⟨22097, 22164, [.c 18016, .v 6, .v 1, .v 3, .c 953], [.c 18016, .c 953, .v 3, .v 6, .v 1], none, [], 7, true, true⟩ := by
  have := exits Dec.ex_ok hc he
  simpa only [Dec.ex, List.mem_cons, List.not_mem_nil, or_false] using this

/-- A rejected signature: DFQ87X2H returns the failure word. -/
theorem dec_rej (HS : Hint87Spec) {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hb : Bad87 E sg) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨21703, hstk F sg R, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  intro g
  have h0 := olds_ok F hF E
  have hh := hostCode h0 (mkCode_lt I0s F) (hF 0 (by decide)) (hF 1 (by decide)) (hF 2 (by decide)) (hF 3 (by decide)) (hF 4 (by decide))
  have hs : SelfCall87 (E0 F E) (F 3) _ := { selfCall SC (hF 0 (by decide)) with }
  obtain ⟨g', b', old⟩ := decode_reject87 HS (E0 F E) _ _ _ _ _ hh _ hs sg hsg sg (F 1) (F 3) 0x24ad318 [] mem rds buf hb 0
  rcases sim_end1 (envD hF h1 Dec.G rfl rfl (by decide)) Dec.ok Dec.okst rfl (relDec F sg [0xfdb52ce7, 0x24ad318] R mem rds buf) ⟨_, Or.inl rfl⟩ old g with
    ⟨-, h⟩ | ⟨c', hc', hex, S0, S1, g0, g1', b0, b1', q1, -, q3, q4, -⟩
  · exact h
  · obtain ⟨p0, s0, m0, r0⟩ := S0
    obtain ⟨p1, s1, m1, r1⟩ := S1
    rcases dec_exits hc' hex with rfl | rfl
    · obtain ⟨ρ, -, -, a1, -, a3, -⟩ := q4
      dsimp only at a1 a3
      subst a1 a3
      obtain ⟨g2, b2, q⟩ := rej_ret (E := E) h1 (ρ 3) (ρ 6) (ρ 1) R m1 r1 b1' g1'
      exact ⟨g2, b2, reach4_trans q3 q⟩
    · obtain ⟨ρ, -, a0, -, a2, -⟩ := q4
      dsimp only at a0 a2
      subst a0 a2
      exact (no_end h0 ⟨_, Or.inl rfl⟩ q1).elim

/-- An accepted signature: DFQ87X2H reaches 22164 with the memory of DFQ87X2. -/
theorem dec_acc (HS : Hint87Spec) {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hr : Rows)
    (hn : hintsNoble .l87 (idxOf87 (cdOfL (kHint87 E.toEnv.cd sg))) (cntOf87 (cdOfL (kHint87 E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 7 → ZRange87 (cdOfL (kPoly87 E.toEnv.cd sg j)))
    (R : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ M r' g' b', Reach4 E ((.run ⟨21703, hstk F sg R, mem, rds⟩, g), buf)
        ((.run ⟨22164, 18016 :: 953 :: F 3 :: sg :: F 1 :: 0xfdb52ce7 :: R, M, r'⟩, g'), b') ∧
      (∀ r, r < 8 → ∀ k, (wordAt M (3424 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 7 → BlockOK (zcoef (cdOfL (kPoly87 E.toEnv.cd sg j))) (readMem M (3680 + 2048 * j) 2048)) ∧
      (∀ i, i < 64 → M (18048 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, M a < 256) ∧ (∀ a, (a < 64 ∨ 96 ≤ a) → a < 3424 ∨ 18112 ≤ a → M a = mem a) ∧ wordAt M 64 = 0x8fa0 ∧
      wordAt M 18016 = 64 := by
  have h0 := olds_ok F hF E
  have hh := hostCode h0 (mkCode_lt I0s F) (hF 0 (by decide)) (hF 1 (by decide)) (hF 2 (by decide)) (hF 3 (by decide)) (hF 4 (by decide))
  have hs : SelfCall87 (E0 F E) (F 3) _ := { selfCall SC (hF 0 (by decide)) with }
  obtain ⟨M0, o, old, hlt, hmask, hblk, hct, hfr, hfp, hl⟩ := decode_accept87 HS (E0 F E) _ _ _ _ _ hh _ hs sg hsg sg (F 1) (F 3) 0x24ad318 [] mem hmem rds buf hr hn hz
  obtain ⟨g', old⟩ := old 0
  have rel := relDec F sg [0xfdb52ce7, 0x24ad318] R mem rds buf
  obtain ⟨c', hc', S1, m1, b1', q1, q2, -⟩ := sim_to1 (envD hF h1 Dec.G rfl rfl (by decide)) Dec.ok Dec.okst rfl rel
    (show stopT Dec.G.stops 22097 ≠ none by decide) (show 21637 ≠ 22097 by decide) old (by
      intro c' hc' hex S0' b0' S1' b1' q
      obtain ⟨pp, ss, mm, rr⟩ := S0'
      rcases dec_exits hc' hex with rfl | rfl
      · obtain ⟨σ, hF6, p0, -, a0, -⟩ := q
        dsimp only at p0 a0
        subst p0
        rw [a0]
        exact noBack (T := [0x24ad318]) (envN hF E NbZ.G rfl rfl (by decide)) NbZ.ok NbZ.okst rfl
          (fun _ => ⟨fun i => if i = 7 then 0xfdb52ce7 else σ i, fun i hi => by have hi : i < 6 := hi; dsimp only; rw [if_neg (by omega)]; exact hF6 i hi,
            rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩) (show stopT NbZ.G.stops 22097 ≠ none by decide) (by rfl)
      · obtain ⟨σ, hF6, p0, -, a0, -⟩ := q
        dsimp only at p0 a0
        subst p0
        rw [a0]
        exact noBack (envN hF E NbD.G rfl rfl (by decide)) NbD.ok NbD.okst rfl
          (fun _ => ⟨σ, hF6, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩) (show stopT NbD.G.stops 22097 ≠ none by decide) (by rfl)) g
  have hex : c'.ex = true := by
    have h : (Dec.G.Cs.all fun c => c.ex || !Nat.beq c.p0 22097) = true := by decide +kernel
    have h := List.all_eq_true.mp h c' hc'
    obtain ⟨-, -, p0, -⟩ := q2
    have p0 : 22097 = c'.p0 := p0
    rw [← p0, Bool.or_eq_true] at h
    exact h.resolve_right (by decide)
  obtain ⟨σ, hF6, -, p1, a0, a1, -, a3, -⟩ := q2
  obtain ⟨pp, ss, mm, rr⟩ := S1
  rcases dec_exits hc' hex with rfl | rfl
  · simp only [vals, List.map_cons, List.map_nil, List.cons_append, List.nil_append, List.cons.injEq, Sl.val] at a0
    exact absurd a0.1 (by decide)
  · dsimp only at p1 a0 a1 a3
    subst p1 a3
    simp only [vals, List.map_cons, List.map_nil, List.cons_append, List.nil_append, List.cons.injEq, Sl.val] at a0
    obtain ⟨-, e6, e7, e8, -⟩ := a0
    have a1 : ss = 18016 :: 953 :: F 3 :: sg :: F 1 :: 0xfdb52ce7 :: R := by
      rw [a1, e6, e7, e8]; rfl
    subst a1
    exact ⟨_, rr, m1, b1', q1, hmask, hblk, hct, hlt, hfr, hfp, hl⟩

end MLDSA.KS.H4.V87X2
