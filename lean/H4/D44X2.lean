/- SPDX-License-Identifier: MIT
   DFQ44X2H from the decode stage to the tail: the decode of DFQ44X2 carried over by simulation, the copy of the
   addresses and of tr from the root key contract, the challenge stage carried over by simulation. -/
import H4.T44X2
import H4.E44X2
import H4.V44X2Dec
import H4.V44X2St
import H4.V44X2NbD
import H4.V44X2DcK
import H4.V44X2NbS
import L5f.Evm5
set_option autoImplicit false

namespace MLDSA.KS.H4.V44X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.H44 (kHint44 kPoly44 dstk decode_accept decode_reject)
open MLDSA.KS.L5e (ZRange44 zcoef44 idxOf44 cntOf44)
open MLDSA.KS.Host (OKW FAILW shakeP keccakF)

set_option maxRecDepth 100000

def wS1 : List Ev := [.pu 84 [.c 0]]

theorem wS1_ok : walk I1 21870 2000 21863 [.c 953, .c 11520, .v 6, .v 7, .v 5, .v 8] 9 [] =
    some (wS1, 21870, [.v 9, .c 18026, .v 9, .c 11520, .v 6, .v 7, .v 5, .v 8]) := by decide +kernel

def wS2 : List Ev := [.pu 3 [.v 9, .c 18026], .jz (.v 11) true, .wr 82 [.c 2336, .v 10], .wr 60 [.v 10, .c 2368, .c 17898, .c 128], .wr 94 [.c 15680, .c 2432, .c 64]]

theorem wS2_ok : walk I1 21900 2000 21871 [.v 9, .c 18026, .v 10, .c 11520, .v 6, .v 7, .v 5, .v 8] 11 [true] =
    some (wS2, 21900, [.c 11520, .v 6, .v 7, .v 5, .v 8]) := by decide +kernel

def wA0 : List Ev := []

theorem wA0_ok : walk I0 21835 2000 21827 [.c 11520, .v 6, .v 7, .v 8, .c 953, .v 9] 10 [] =
    some (wA0, 21835, [.c 953, .v 6, .v 7, .v 8, .c 11520, .v 9]) := by decide +kernel

def wA9 : List Ev := [.pu 84 [.c 0]]

theorem wA9_ok : walk I0 21842 2000 21835 [.c 953, .v 6, .v 7, .v 8, .c 11520, .v 9] 10 [] =
    some (wA9, 21842, [.v 10, .c 18026, .v 10, .v 6, .v 7, .v 8, .c 11520, .v 9]) := by decide +kernel

theorem exits {G : Gl} {l : List Cut} (h : G.Cs.filter Cut.ex = l) {c : Cut} (hc : c ∈ G.Cs) (he : c.ex = true) : c ∈ l :=
  h ▸ List.mem_filter.mpr ⟨hc, he⟩

/-- The frame E with the code of DFQ44X2 and its own calls. -/
abbrev E0 (F : Nat → Nat) (E : Env3) : Env3 := oldE F E E.toEnv.call

theorem envD {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) (G : Gl) (h0 : G.I0 = I0) (h2 : G.I1 = I1)
    (hn : 5 ≤ G.nf) : Env2 G F (E0 F E) E :=
  { same := same_withCode E _ _
    i0 := h0 ▸ old_ok F hF E _
    i1 := h2 ▸ h1
    n0 := by rw [h0]; exact hn
    n1 := by rw [h2]; exact hn
    call := fun _ _ _ => rfl }

theorem envN {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) (G : Gl) (h0 : G.I0 = I0) (h2 : G.I1 = I0)
    (hn : 5 ≤ G.nf) : Env2 G F (E0 F E) (E0 F E) :=
  { same := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
    i0 := h0 ▸ old_ok F hF E _
    i1 := h2 ▸ old_ok F hF E _
    n0 := by rw [h0]; exact hn
    n1 := by rw [h2]; exact hn
    call := fun _ _ _ => rfl }

theorem envK {F : Nat → Nat} {E : Env3} (h1 : I1.Ok F E) (G : Gl) (h0 : G.I0 = I1) (h2 : G.I1 = I1) (hn : 5 ≤ G.nf) : Env2 G F E E :=
  { same := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
    i0 := h0 ▸ h1
    i1 := h2 ▸ h1
    n0 := by rw [h0]; exact hn
    n1 := by rw [h2]; exact hn
    call := fun _ _ _ => rfl }

/-- The stack of DFQ44X2H at the decode stage. -/
abbrev hstk (F : Nat → Nat) (sg : Nat) (R : List Nat) : List Nat :=
  sg :: F 3 :: 0x555f :: 953 :: F 3 :: F 1 :: sg :: 0xfdb52ce7 :: R

theorem relDec (F : Nat → Nat) (sg y : Nat) (R : List Nat) (mem : Nat → Nat) (h64 : wordAt mem 64 = F 5) (h5 : F 5 < 2^256) (rds : Nat) (buf : List Nat) :
    RelC Dec.G.D Dec.G.W Dec.G.nf F [y] R Dec.st ⟨21476, dstk sg (F 3) (F 1) sg (F 3) y [], mem, rds⟩ buf
      ⟨21508, hstk F sg R, mem, rds⟩ buf := by
  refine ⟨fun i => if i = 6 then sg else if i = 7 then F 3 else if i = 8 then F 1 else if i = 9 then 0xfdb52ce7 else F i,
    ?_, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, ⟨fun _ _ => rfl, ?_⟩, fun e he => by cases he⟩
  · intro i hi
    have hi : i < 6 := hi
    dsimp only
    rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]
  · intro e he
    obtain rfl := List.mem_singleton.mp he
    exact h64.trans (Nat.mod_eq_of_lt h5).symm

theorem relK (F : Nat → Nat) (sg : Nat) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RelC DcK.G.D DcK.G.W DcK.G.nf F R R DcK.st ⟨21508, hstk F sg R, mem, rds⟩ buf ⟨21508, hstk F sg R, mem, rds⟩ buf := by
  refine ⟨fun i => if i = 6 then sg else if i = 7 then F 3 else if i = 8 then F 1 else if i = 9 then 0xfdb52ce7 else F i,
    ?_, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, rfl, fun e he => by cases he⟩
  intro i hi
  have hi : i < 6 := hi
  dsimp only
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

/-- After the decode stage of DFQ44X2, the code reads the size of the root key contract. -/
theorem no_end {F : Nat → Nat} {E : Env3} (h : I0.Ok F E) {a1 a2 a3 a4 : Nat} {R : List Nat} {m : Nat → Nat} {rds g g' : Nat} {b b' : List Nat}
    {r : Res} (hr : H4.Sim.Halted r) (hh : Reach4 E ((.run ⟨21835, 953 :: a1 :: a2 :: a3 :: 11520 :: a4 :: R, m, rds⟩, g), b) ((r, g'), b')) : False := by
  let ρ0 : Nat → Nat := fun i => if i = 6 then a1 else if i = 7 then a2 else if i = 8 then a3 else if i = 9 then a4 else F i
  obtain ⟨ρ, m', r', b1, -, w⟩ := walk_run (T := R) (Q := fun _ _ _ _ => True) h _ _ _ _ _ _ _ _ wA9_ok (by decide) (bdB_iff (by decide)) ρ0 m rds b
    (fun i hi => by have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]) (by play [wA9])
  obtain ⟨g1, w⟩ := w g
  have x := reach_after hr w hh
  obtain ⟨n, x⟩ := x
  cases n with
  | zero => obtain ⟨o, rfl | rfl⟩ := hr <;> cases x
  | succ n =>
    have f := step_bad E 21842 0x3b (by rw [h.code _ (by decide)]; decide +kernel) (Or.inr (Or.inl rfl))
      (vals ρ [.v 10, .c 18026, .v 10, .v 6, .v 7, .v 8, .c 11520, .v 9] ++ R) m' r' g1 b1
    have x : runN4 E n (step4 E ((.run ⟨21842, vals ρ [.v 10, .c 18026, .v 10, .v 6, .v 7, .v 8, .c 11520, .v 9] ++ R, m', r'⟩, g1), b1)) =
      ((r, g'), b') := x
    generalize step4 E _ = y at x f
    obtain ⟨⟨y, my⟩, by'⟩ := y
    dsimp only at f
    subst f
    rw [Sim.runN4_failed] at x
    obtain ⟨o, rfl | rfl⟩ := hr <;> cases x

/-- What the decode stage of DFQ44X2 finds wrong in the signature. -/
def Bad44 (E : Env3) (sg : Nat) : Prop :=
  hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = none ∨
    ∃ j, j < 4 ∧ ¬ ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j))

/-- A rejected signature: DFQ44X2H returns the failure word. -/
theorem dec_rej' {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hb : Bad44 E sg) (R : List Nat) (mem : Nat → Nat) (h64 : wordAt mem 64 = F 5) (h5 : F 5 < 2^256) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨21508, hstk F sg R, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  intro g
  have h0 := old_ok F hF E E.toEnv.call
  have hh := hostCode h0 (mkCode_lt I0 F) (hF 0 (by decide)) (hF 1 (by decide)) (hF 2 (by decide)) (hF 3 (by decide))
  have hs : MLDSA.KS.H44.SelfCall44 (E0 F E) (F 3) _ := { selfCall SC (hF 0 (by decide)) with }
  obtain ⟨g', b', old⟩ := decode_reject (E0 F E) _ _ _ _ hh _ hs sg hsg (F 1) sg (F 3) 0x24ad318 [] mem rds buf hb 0
  rcases sim_end1 (envD hF h1 Dec.G rfl rfl (by decide)) Dec.ok Dec.okst rfl (relDec F sg _ R mem h64 h5 rds buf) ⟨_, Or.inl rfl⟩ old g with
    ⟨-, h⟩ | ⟨c', hc', hex, S0, S1, g0, g1', b0, b1', q1, -, -, q4, -⟩
  · exact h
  · obtain rfl := List.mem_singleton.mp (exits Dec.ex_ok hc' hex)
    obtain ⟨p0, s0, m0, r0⟩ := S0
    obtain ⟨ρ, -, a0, -, a2, -⟩ := q4
    dsimp only at a0 a2
    subst a0 a2
    exact (no_end h0 ⟨_, Or.inl rfl⟩ q1).elim

/-- An accepted signature: DFQ44X2H reaches 21863 with the memory of DFQ44X2, but for the free pointer. -/
theorem dec_acc' {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 4 → ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j)))
    (R : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (h64 : wordAt mem 64 = F 5) (h5 : F 5 < 2^256) (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ M r' g' b', Reach4 E ((.run ⟨21508, hstk F sg R, mem, rds⟩, g), buf)
        ((.run ⟨21863, 953 :: 11520 :: F 3 :: F 1 :: sg :: 0xfdb52ce7 :: R, M, r'⟩, g'), b') ∧
      (∀ r, r < 4 → ∀ k, (wordAt M (3200 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 4 → BlockOK (zcoef44 (cdOfL (kPoly44 E.toEnv.cd sg j))) (readMem M (3328 + 2048 * j) 2048)) ∧
      (∀ i, i < 32 → M (11552 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, M a < 256) ∧ (∀ a, a < 3200 ∨ 11584 ≤ a → M a = mem a) ∧
      wordAt M 11520 = 32 := by
  have h0 := old_ok F hF E E.toEnv.call
  have hh := hostCode h0 (mkCode_lt I0 F) (hF 0 (by decide)) (hF 1 (by decide)) (hF 2 (by decide)) (hF 3 (by decide))
  have hs : MLDSA.KS.H44.SelfCall44 (E0 F E) (F 3) _ := { selfCall SC (hF 0 (by decide)) with }
  obtain ⟨M0, o, old, hlt, hmask, hblk, hct, hfr, -, hl⟩ := decode_accept (E0 F E) _ _ _ _ hh _ hs sg hsg (F 1) sg (F 3) 0x24ad318 [] mem hmem rds buf hr hn hz
  let ρ0 : Nat → Nat := fun i => if i = 6 then F 1 else if i = 7 then sg else if i = 8 then F 3 else if i = 9 then 0xfdb52ce7 else F i
  obtain ⟨ρ, m', r', b1, ⟨e1, rfl, rfl, rfl⟩, w⟩ := walk_run (T := [0x24ad318])
    (Q := fun ρ m r b => vals ρ [.c 953, .v 6, .v 7, .v 8, .c 11520, .v 9] = [953, F 1, sg, F 3, 11520, 0xfdb52ce7] ∧ m = M0 ∧ r = 2048 ∧ b = o)
    h0 _ _ _ _ _ _ _ _ wA0_ok (by decide) (bdB_iff (by decide)) ρ0 M0 2048 o
    (fun i hi => by have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]) (by play [wA0, ρ0])
  obtain ⟨g', old⟩ := run_trans old w 0
  rw [e1] at old
  obtain ⟨c', hc', S1, m1, b1', q1, q2, -⟩ := sim_to1 (envD hF h1 Dec.G rfl rfl (by decide)) Dec.ok Dec.okst rfl (relDec F sg _ R mem h64 h5 rds buf)
    (show stopT Dec.G.stops 21835 ≠ none by decide) (show 21476 ≠ 21835 by decide) old (by
      intro c' hc' hex S0' b0' S1' b1' q
      obtain rfl := List.mem_singleton.mp (exits Dec.ex_ok hc' hex)
      obtain ⟨σ, hF6, p0, -, a0, -⟩ := q
      obtain ⟨pp, ss, mm, rr⟩ := S0'
      dsimp only at p0 a0
      subst p0
      rw [a0]
      exact noBack (envN hF E NbD.G rfl rfl (by decide)) NbD.ok NbD.okst rfl
        (fun _ => ⟨σ, hF6, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩) (show stopT NbD.G.stops 21835 ≠ none by decide) (by rfl)) g
  have hex : c'.ex = true := by
    have h : (Dec.G.Cs.all fun c => c.ex || !Nat.beq c.p0 21835) = true := by decide +kernel
    have h := List.all_eq_true.mp h c' hc'
    obtain ⟨-, -, p0, -⟩ := q2
    have p0 : 21835 = c'.p0 := p0
    rw [← p0, Bool.or_eq_true] at h
    exact h.resolve_right (by decide)
  obtain rfl := List.mem_singleton.mp (exits Dec.ex_ok hc' hex)
  obtain ⟨σ, hF6, -, p1, a0, a1, a2, a3, a4⟩ := q2
  obtain ⟨pp, ss, mm, rr⟩ := S1
  dsimp only at p1 a0 a1 a2 a3 a4
  subst p1
  simp only [vals, List.map_cons, List.map_nil, List.cons_append, List.nil_append, List.cons.injEq, Sl.val] at a0
  obtain ⟨-, e6, e7, e8, -, e9, -⟩ := a0
  have a1 : ss = 953 :: 11520 :: F 3 :: F 1 :: sg :: 0xfdb52ce7 :: R := by
    rw [a1, e6, e7, e8, e9]; rfl
  subst a1
  have a3 : (∀ a, (a < 64 ∨ 64 + 32 ≤ a) → mm a = m' a) ∧ ∀ e ∈ [((64 : Nat), Sl.v 5)], wordAt mm e.1 = e.2.val σ % 2^256 := a3
  have a3 := a3.1
  have a6 : ∀ a, 64 ≤ a → a < 96 → mm a = mem a := by
    obtain ⟨-, -, -, -, -, -, -, h⟩ := sim_to1 (envK h1 DcK.G rfl rfl (by decide)) DcK.ok DcK.okst rfl
      (relK F sg R mem rds buf) (show stopT DcK.G.stops 21863 ≠ none by decide) (show 21508 ≠ 21863 by decide) q1
      (fun c' hc' hex => by have := List.mem_filter.mpr ⟨hc', hex⟩; rw [DcK.ex_ok] at this; cases this) 0
    exact fun a h1 h2 => h a ⟨(64, 32), List.mem_singleton.mpr rfl, h1, h2⟩
  have fr : ∀ a, a < 3200 ∨ 11584 ≤ a → mm a = mem a := fun a h => by
    rcases Nat.lt_or_ge a 64 with h2 | h2
    · rw [a3 a (Or.inl h2)]; exact hfr a (Or.inl h2) h
    · rcases Nat.lt_or_ge a 96 with h3 | h3
      · exact a6 a h2 h3
      · rw [a3 a (Or.inr h3)]; exact hfr a (Or.inr h3) h
  refine ⟨mm, rr, m1, b1', q1, ?_, ?_, ?_, ?_, fr, ?_⟩
  · intro r hr' k
    rw [Rec.wordAt_congr mm m' _ (fun j _ => a3 _ (by omega))]
    exact hmask r hr' k
  · intro j hj
    rw [rm_ext mm m' _ (3328 + 2048 * j) _ (fun i _ => a3 _ (by omega))]
    exact hblk j hj
  · intro i hi
    rw [a3 _ (by omega)]
    exact hct i hi
  · intro a
    rcases Nat.lt_or_ge a 64 with h2 | h2
    · rw [a3 a (Or.inl h2)]; exact hlt a
    · rcases Nat.lt_or_ge a 96 with h3 | h3
      · rw [a6 a h2 h3]; exact hmem a
      · rw [a3 a (Or.inr h3)]; exact hlt a
  · rw [Rec.wordAt_congr mm m' _ (fun j _ => a3 _ (by omega))]
    exact hl

theorem ok_congr {I : Img} {F F' : Nat → Nat} {E : Env3} (h : I.Ok F E) (hi : ∀ e ∈ I.im, F e.2 = F' e.2) : I.Ok F' E :=
  ⟨h.code, h.jd, fun e he => ⟨(h.imm e he).1, (h.imm e he).2.trans (hi e he)⟩⟩

theorem set5_ok {F : Nat → Nat} {E : Env3} (h : I1.Ok F E) (v : Nat) : I1.Ok (fun i => if i = 5 then v else F i) E :=
  ok_congr h (by
    intro e he
    have : (I1.im.all fun e => !Nat.beq e.2 5) = true := by decide
    have := List.all_eq_true.mp this e he
    simp only [Bool.not_eq_true'] at this
    exact (if_neg fun h => by rw [h] at this; cases this).symm)

theorem set5_lt {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) (v : Nat) : ∀ i, i < 5 → (if i = 5 then v else F i) < 2^256 :=
  fun i hi => by rw [if_neg (by omega)]; exact hF i hi

theorem set5_self {F : Nat → Nat} {E : Env3} {cal : List Nat → Env3} (SC : SelfH F E cal) (v : Nat) :
    SelfH (fun i => if i = 5 then v else F i) E cal :=
  { SC with ok := fun K => set5_ok (SC.ok K) v }

/-- A rejected signature: DFQ44X2H returns the failure word. -/
theorem dec_rej {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hb : Bad44 E sg) (R : List Nat) (mem : Nat → Nat) (h64 : wordAt mem 64 < 2^256) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨21508, hstk F sg R, mem, rds⟩ buf (.ret (wordBytes FAILW)) :=
  dec_rej' (set5_lt hF (wordAt mem 64)) (set5_ok h1 _) (set5_self SC _) sg hsg hb R mem rfl h64 rds buf

/-- An accepted signature: DFQ44X2H reaches 21863 with the memory of DFQ44X2, but for the free pointer. -/
theorem dec_acc {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd sg))) (cntOf44 (cdOfL (kHint44 E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 4 → ZRange44 (cdOfL (kPoly44 E.toEnv.cd sg j)))
    (R : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (h64 : wordAt mem 64 < 2^256) (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ M r' g' b', Reach4 E ((.run ⟨21508, hstk F sg R, mem, rds⟩, g), buf)
        ((.run ⟨21863, 953 :: 11520 :: F 3 :: F 1 :: sg :: 0xfdb52ce7 :: R, M, r'⟩, g'), b') ∧
      (∀ r, r < 4 → ∀ k, (wordAt M (3200 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 4 → BlockOK (zcoef44 (cdOfL (kPoly44 E.toEnv.cd sg j))) (readMem M (3328 + 2048 * j) 2048)) ∧
      (∀ i, i < 32 → M (11552 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, M a < 256) ∧ (∀ a, a < 3200 ∨ 11584 ≤ a → M a = mem a) ∧
      wordAt M 11520 = 32 :=
  dec_acc' (set5_lt hF (wordAt mem 64)) (set5_ok h1 _) (set5_self SC _) sg hsg hr hn hz R mem hmem rfl h64 rds buf g

end MLDSA.KS.H4.V44X2
