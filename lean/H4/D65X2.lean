/- SPDX-License-Identifier: MIT
   DFQ65X2H from the decode stage to the tail: the decode of DFQ65X2 carried over by simulation, the copy of the
   addresses and of tr from the root key contract, the challenge stage carried over by simulation. -/
import H4.T65X2
import H4.E65X2
import H4.V65X2Dec
import H4.V65X2St
import H4.V65X2NbD
import H4.V65X2DcK
import H4.V65X2NbS
import H4.V65X2NbK
import L5f.Evm5
set_option autoImplicit false

namespace MLDSA.KS.H4.V65X2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (ZRange zcoef)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Host (kHint kPoly decode_accept decode_reject OKW FAILW shakeP keccakF)

set_option maxRecDepth 100000

def wS : List Ev := [.pu 84 [.c 0], .wr 82 [.c 2336, .v 9], .wr 60 [.v 9, .c 2368, .c 22074, .c 160], .wr 94 [.c 17760, .c 2464, .c 64]]

theorem wS_ok : walk I1 22100 2000 22074 [.c 980, .c 13600, .v 6, .v 5, .v 7, .v 8] 9 [] =
    some (wS, 22100, [.c 13600, .v 6, .v 5, .v 7, .v 8]) := by decide +kernel

def wA0 : List Ev := []

theorem wA0_ok : walk I0 22047 2000 22039 [.c 13600, .v 6, .v 7, .v 8, .c 980, .v 9] 10 [] =
    some (wA0, 22047, [.c 980, .v 6, .v 7, .v 8, .c 13600, .v 9]) := by decide +kernel

def wA9 : List Ev := [.pu 84 [.c 0], .wr 82 [.c 2336, .v 10], .wr 60 [.v 10, .c 2368, .c 22074, .c 160], .wr 94 [.c 15808, .c 2464, .c 64], .pu 81 [.c 15776], .pu 3 [.v 11, .c 800], .jz (.v 12) false, .pu 90 []]

theorem wA9_ok : walk I0 22967 2000 22047 [.c 980, .v 6, .v 7, .v 8, .c 13600, .v 9] 10 [false] =
    some (wA9, 22967, [.v 13, .v 7, .c 15808, .v 11, .c 2528, .c 64, .c 13600, .v 8, .v 6, .v 7, .v 9]) := by decide +kernel

def wAr : List Ev := [.pu 61 [], .pu 20 [.v 6, .c 136], .pu 22 [.v 7, .v 5], .jz (.v 8) true, .wr 82 [.c 0, .c 2437772736]]

theorem wAr_ok : walk I0 22988 2000 22968 [.v 5] 6 [true] =
    some (wAr, 22988, [.c 28, .c 4]) := by decide +kernel

theorem exits {G : Gl} {l : List Cut} (h : G.Cs.filter Cut.ex = l) {c : Cut} (hc : c ∈ G.Cs) (he : c.ex = true) : c ∈ l :=
  h ▸ List.mem_filter.mpr ⟨hc, he⟩

/-- The frame E with the code of DFQ65X2 and its own calls. -/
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

/-- The stack of DFQ65X2H at the decode stage. -/
abbrev hstk (F : Nat → Nat) (sg : Nat) (R : List Nat) : List Nat :=
  sg :: F 3 :: 0x5632 :: 980 :: F 3 :: sg :: F 1 :: 0xfdb52ce7 :: R

theorem relDec (F : Nat → Nat) (sg y : Nat) (R : List Nat) (mem : Nat → Nat) (h64 : wordAt mem 64 = F 5) (h5 : F 5 < 2^256) (rds : Nat) (buf : List Nat) :
    RelC Dec.G.D Dec.G.W Dec.G.nf F [y] R Dec.st ⟨21652, sg :: F 3 :: 0x5617 :: sg :: F 1 :: F 3 :: 980 :: 0xfdb52ce7 :: y :: [], mem, rds⟩ buf
      ⟨21684, hstk F sg R, mem, rds⟩ buf := by
  refine ⟨fun i => if i = 6 then sg else if i = 7 then 0xfdb52ce7 else F i,
    ?_, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, ⟨fun _ _ => rfl, ?_⟩, fun e he => by cases he⟩
  · intro i hi
    have hi : i < 6 := hi
    dsimp only
    rw [if_neg (by omega), if_neg (by omega)]
  · intro e he
    obtain rfl := List.mem_singleton.mp he
    exact h64.trans (Nat.mod_eq_of_lt h5).symm

theorem relK (F : Nat → Nat) (sg : Nat) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RelC DcK.G.D DcK.G.W DcK.G.nf F R R DcK.st ⟨21684, hstk F sg R, mem, rds⟩ buf ⟨21684, hstk F sg R, mem, rds⟩ buf := by
  refine ⟨fun i => if i = 6 then sg else if i = 7 then F 3 else if i = 8 then F 1 else if i = 9 then 0xfdb52ce7 else F i,
    ?_, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, rfl, fun e he => by cases he⟩
  intro i hi
  have hi : i < 6 := hi
  dsimp only
  rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]

/-- The frame E with the code of DFQ65X2, where a call on no bytes fails unless it is a call of the kernels: the decode
    stage makes no such call. -/
abbrev E0r (F : Nat → Nat) (E : Env3) : Env3 := oldE F E fun a I => if I.length = 0 ∧ a ≠ F 3 then none else E.toEnv.call a I

theorem envR {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) : Env2 Dec.G F (E0r F E) E :=
  { same := same_withCode E _ _
    i0 := old_ok F hF E _
    i1 := h1
    n0 := by decide
    n1 := by decide
    call := fun _ I hI => if_neg fun e => hI 0 rfl e.1 }

/-- In this frame, with the word 0 at 15776, DFQ65X2 reverts after its decode stage: it hashes a transcript of 0 bytes. -/
theorem no_end {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (hne : F 3 ≠ F 1) {a1 a4 : Nat} {R : List Nat} {m : Nat → Nat}
    (hz : wordAt m 15776 = 0) {rds g g' : Nat} {b b' : List Nat} {o : List Nat}
    (hh : Reach4 (E0r F E) ((.run ⟨22047, 980 :: a1 :: F 1 :: F 3 :: 13600 :: a4 :: R, m, rds⟩, g), b) ((.ret o, g'), b')) : False := by
  have h : I0.Ok F (E0r F E) := old_ok F hF E _
  let ρ0 : Nat → Nat := fun i => if i = 6 then a1 else if i = 7 then F 1 else if i = 8 then F 3 else if i = 9 then a4 else F i
  have hz' : ∀ (v : Nat) (l : List Nat) (l2 : List Nat), l.length = 160 → l2.length = 64 →
      wordAt (writeMem (writeMem (mstore m 2336 v) 2368 l) 15808 l2) 15776 = 0 := by
    intro v l l2 h1 h2
    rw [wd_out _ _ _ _ (Or.inl (by omega)), wd_out _ _ _ _ (Or.inr (by omega)), ← hz]
    exact Rec.wordAt_congr _ _ _ fun j hj => Rec.mstore_out _ _ _ _ (by omega)
  have x : wsub 0 800 ≠ 0 := by decide
  obtain ⟨ρ, m', r', b1, ⟨x0, x1, x2, x3, x4, e1⟩, w⟩ := walk_run (T := R) (Q := fun ρ _ _ _ => ∃ x0 x1 x2 x3 x4,
      vals ρ [.v 13, .v 7, .c 15808, .v 11, .c 2528, .c 64, .c 13600, .v 8, .v 6, .v 7, .v 9] = [x0, F 1, 15808, 0, 2528, 64, x1, x2, x3, F 1, x4])
    h _ _ _ _ _ _ _ _ wA9_ok (by decide) (bdB_iff (by decide)) ρ0 m rds b
    (fun i hi => by have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]) (by
      play [wA9, ρ0]
      rw [hz' _ _ _ (by simp) (rm_length _ _ _)]
      exact ⟨x, _, _, _, _, _, rfl⟩)
  rw [e1] at w
  obtain ⟨g1, w⟩ := w g
  obtain ⟨g2, st⟩ := step_call (E0r F E) 22967 (by rw [h.code _ (by decide)]; decide +kernel) x0 (F 1) 15808 0 2528 64 (x1 :: x2 :: x3 :: F 1 :: x4 :: R) m' r' g1 b1
  have hc : (E0r F E).toEnv.call (F 1) (readMem m' 15808 0) = none := if_pos ⟨rfl, fun e => hne e.symm⟩
  rw [hc] at st
  obtain ⟨ρ', m2, r2, b2, -, w2⟩ := walk_run (T := x1 :: x2 :: x3 :: F 1 :: x4 :: R) (Q := fun _ _ _ _ => True) h _ _ _ _ _ _ _ _ wAr_ok (by decide) (bdB_iff (by decide))
    (fun i => if i = 5 then 0 else F i) m' 0 [] (fun i hi => if_neg (by have hi : i < 5 := hi; omega)) (by
      have y : wand 0 0 = 0 := by decide
      play [wAr, y])
  obtain ⟨g3, w2⟩ := w2 g2
  obtain ⟨g4, st2⟩ := step_rev (E0r F E) 22988 (by rw [h.code _ (by decide)]; decide +kernel) 28 4 _ m2 r2 g3 b2
  have := reach4_end_unique (E0r F E) _ _ _ _ _ _ _ hh (reach4_trans w (reach4_trans (reach4_step st) (reach4_trans w2 (reach4_step st2)))) trivial trivial
  cases this

/-- What the decode stage of DFQ65X2 finds wrong in the signature. -/
def Bad65 (E : Env3) (sg : Nat) : Prop :=
  hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = none ∨
    ∃ j, j < 5 ∧ ¬ ZRange (cdOfL (kPoly E.toEnv.cd sg j))

/-- A rejected signature: DFQ65X2H returns the failure word. -/
theorem dec_rej' {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (hne : F 3 ≠ F 1)
    (sg : Nat) (hsg : sg < 2^64) (hb : Bad65 E sg) (R : List Nat) (mem : Nat → Nat) (hz0 : wordAt mem 15776 = 0) (h64 : wordAt mem 64 = F 5) (h5 : F 5 < 2^256) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨21684, hstk F sg R, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  intro g
  have h0 := (envR hF h1).i0
  have hh := hostCode h0 (mkCode_lt I0 F) (hF 0 (by decide)) (hF 1 (by decide)) (hF 2 (by decide)) (hF 3 (by decide))
  have s0 := selfCall SC (hF 0 (by decide))
  have hs : Host.SelfCall (E0r F E) (F 3) _ :=
    { s0 with ret := fun K B m' h => ⟨(if_neg fun e => e.2 rfl).trans (s0.ret K B m' h).1, (s0.ret K B m' h).2⟩ }
  obtain ⟨g', b', old⟩ := decode_reject (E0r F E) _ _ _ _ hh _ hs sg hsg sg (F 1) (F 3) 0x24ad318 [] mem rds buf hb 0
  rcases sim_end1 (envR hF h1) Dec.ok Dec.okst rfl (relDec F sg _ R mem h64 h5 rds buf) ⟨_, Or.inl rfl⟩ old g with
    ⟨-, h⟩ | ⟨c', hc', hex, S0, S1, g0, g1', b0, b1', q1, -, -, q4, q5⟩
  · exact h
  · obtain rfl := List.mem_singleton.mp (exits Dec.ex_ok hc' hex)
    obtain ⟨p0, s0, m0, r0⟩ := S0
    obtain ⟨ρ, hρ, a0, -, a2, -⟩ := q4
    dsimp only at a0 a2 q5
    subst a0
    refine (no_end (E := E) hF hne ?_ (o := wordBytes FAILW) (a1 := ρ 6) (a4 := ρ 7) (R := [0x24ad318]) (m := m0) (rds := r0) (g := g0) (b := b0) (g' := g') (b' := b') ?_).elim
    · rw [← hz0]
      exact Rec.wordAt_congr _ _ _ fun j hj => q5 _ ⟨(15776, 32), List.mem_singleton.mpr rfl, by omega, by omega⟩
    · subst a2
      rw [← show ρ 1 = F 1 from hρ 1 (by decide), ← show ρ 3 = F 3 from hρ 3 (by decide)]
      exact q1

/-- An accepted signature: DFQ65X2H reaches 22074 with the memory of DFQ65X2, but for the free pointer. -/
theorem dec_acc' {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hr : Rows)
    (hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd sg j)))
    (R : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (h64 : wordAt mem 64 = F 5) (h5 : F 5 < 2^256) (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ M r' g' b', Reach4 E ((.run ⟨21684, hstk F sg R, mem, rds⟩, g), buf)
        ((.run ⟨22074, 980 :: 13600 :: F 3 :: sg :: F 1 :: 0xfdb52ce7 :: R, M, r'⟩, g'), b') ∧
      (∀ r, r < 6 → ∀ k, (wordAt M (3168 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 5 → BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) (readMem M (3360 + 2048 * j) 2048)) ∧
      (∀ i, i < 48 → M (13632 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, M a < 256) ∧ (∀ a, a < 3168 ∨ 13680 ≤ a → M a = mem a) ∧
      wordAt M 13600 = 48 := by
  have h0 := old_ok F hF E E.toEnv.call
  have hh := hostCode h0 (mkCode_lt I0 F) (hF 0 (by decide)) (hF 1 (by decide)) (hF 2 (by decide)) (hF 3 (by decide))
  have hs : Host.SelfCall (E0 F E) (F 3) _ := { selfCall SC (hF 0 (by decide)) with }
  obtain ⟨M0, o, old, hlt, hmask, hblk, hct, hfr, -, hl⟩ := decode_accept (E0 F E) _ _ _ _ hh _ hs sg hsg sg (F 1) (F 3) 0x24ad318 [] mem hmem rds buf hr hn hz
  let ρ0 : Nat → Nat := fun i => if i = 6 then sg else if i = 7 then F 1 else if i = 8 then F 3 else if i = 9 then 0xfdb52ce7 else F i
  obtain ⟨ρ, m', r', b1, ⟨e1, rfl, rfl, rfl⟩, w⟩ := walk_run (T := [0x24ad318])
    (Q := fun ρ m r b => vals ρ [.c 980, .v 6, .v 7, .v 8, .c 13600, .v 9] = [980, sg, F 1, F 3, 13600, 0xfdb52ce7] ∧ m = M0 ∧ r = 2048 ∧ b = o)
    h0 _ _ _ _ _ _ _ _ wA0_ok (by decide) (bdB_iff (by decide)) ρ0 M0 2048 o
    (fun i hi => by have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]) (by play [wA0, ρ0])
  obtain ⟨g', old⟩ := run_trans old w 0
  rw [e1] at old
  obtain ⟨c', hc', S1, m1, b1', q1, q2, -⟩ := sim_to1 (envD hF h1 Dec.G rfl rfl (by decide)) Dec.ok Dec.okst rfl (relDec F sg _ R mem h64 h5 rds buf)
    (show stopT Dec.G.stops 22047 ≠ none by decide) (show 21652 ≠ 22047 by decide) old (by
      intro c' hc' hex S0' b0' S1' b1' q
      obtain rfl := List.mem_singleton.mp (exits Dec.ex_ok hc' hex)
      obtain ⟨σ, hF6, p0, -, a0, -⟩ := q
      obtain ⟨pp, ss, mm, rr⟩ := S0'
      dsimp only at p0 a0
      subst p0
      rw [a0]
      exact noBack (envN hF E NbD.G rfl rfl (by decide)) NbD.ok NbD.okst rfl
        (fun _ => ⟨σ, hF6, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩) (show stopT NbD.G.stops 22047 ≠ none by decide) (by rfl)) g
  have hex : c'.ex = true := by
    have h : (Dec.G.Cs.all fun c => c.ex || !Nat.beq c.p0 22047) = true := by decide +kernel
    have h := List.all_eq_true.mp h c' hc'
    obtain ⟨-, -, p0, -⟩ := q2
    have p0 : 22047 = c'.p0 := p0
    rw [← p0, Bool.or_eq_true] at h
    exact h.resolve_right (by decide)
  obtain rfl := List.mem_singleton.mp (exits Dec.ex_ok hc' hex)
  obtain ⟨σ, hF6, -, p1, a0, a1, a2, a3, a4⟩ := q2
  obtain ⟨pp, ss, mm, rr⟩ := S1
  dsimp only at p1 a0 a1 a2 a3 a4
  subst p1
  simp only [vals, List.map_cons, List.map_nil, List.cons_append, List.nil_append, List.cons.injEq, Sl.val] at a0
  obtain ⟨-, e6, e7, e8, -, e9, -⟩ := a0
  have a1 : ss = 980 :: 13600 :: F 3 :: sg :: F 1 :: 0xfdb52ce7 :: R := by
    rw [a1, e6, e7, e8, e9]; rfl
  subst a1
  have a3 : (∀ a, (a < 64 ∨ 64 + 32 ≤ a) → mm a = m' a) ∧ ∀ e ∈ [((64 : Nat), Sl.v 5)], wordAt mm e.1 = e.2.val σ % 2^256 := a3
  have a3 := a3.1
  have a6 : ∀ a, 64 ≤ a → a < 96 → mm a = mem a := by
    obtain ⟨-, -, -, -, -, -, -, h⟩ := sim_to1 (envK h1 DcK.G rfl rfl (by decide)) DcK.ok DcK.okst rfl
      (relK F sg R mem rds buf) (show stopT DcK.G.stops 22074 ≠ none by decide) (show 21684 ≠ 22074 by decide) q1
      (by
        intro c' hc' hex S0' b0' S1' b1' q
        obtain rfl := List.mem_singleton.mp (exits DcK.ex_ok hc' hex)
        obtain ⟨σ, hF6, p0, -, a0, -⟩ := q
        obtain ⟨pp, ss, mm, rr⟩ := S0'
        dsimp only at p0 a0
        subst p0
        rw [a0]
        exact noBack (envK h1 NbK.G rfl rfl (by decide)) NbK.ok NbK.okst rfl
          (fun _ => ⟨σ, hF6, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩) (show stopT NbK.G.stops 22074 ≠ none by decide) (by rfl)) 0
    exact fun a h1 h2 => h a ⟨(64, 32), List.mem_singleton.mpr rfl, h1, h2⟩
  have fr : ∀ a, a < 3168 ∨ 13680 ≤ a → mm a = mem a := fun a h => by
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
    rw [rm_ext mm m' _ (3360 + 2048 * j) _ (fun i _ => a3 _ (by omega))]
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

/-- A rejected signature: DFQ65X2H returns the failure word. -/
theorem dec_rej {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (hne : F 3 ≠ F 1)
    (sg : Nat) (hsg : sg < 2^64) (hb : Bad65 E sg) (R : List Nat) (mem : Nat → Nat) (hz0 : wordAt mem 15776 = 0) (h64 : wordAt mem 64 < 2^256) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨21684, hstk F sg R, mem, rds⟩ buf (.ret (wordBytes FAILW)) :=
  dec_rej' (set5_lt hF (wordAt mem 64)) (set5_ok h1 _) (set5_self SC _) hne sg hsg hb R mem hz0 rfl h64 rds buf

/-- An accepted signature: DFQ65X2H reaches 22074 with the memory of DFQ65X2, but for the free pointer. -/
theorem dec_acc {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hr : Rows)
    (hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd sg j)))
    (R : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (h64 : wordAt mem 64 < 2^256) (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ M r' g' b', Reach4 E ((.run ⟨21684, hstk F sg R, mem, rds⟩, g), buf)
        ((.run ⟨22074, 980 :: 13600 :: F 3 :: sg :: F 1 :: 0xfdb52ce7 :: R, M, r'⟩, g'), b') ∧
      (∀ r, r < 6 → ∀ k, (wordAt M (3168 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 5 → BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) (readMem M (3360 + 2048 * j) 2048)) ∧
      (∀ i, i < 48 → M (13632 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, M a < 256) ∧ (∀ a, a < 3168 ∨ 13680 ≤ a → M a = mem a) ∧
      wordAt M 13600 = 48 :=
  dec_acc' (set5_lt hF (wordAt mem 64)) (set5_ok h1 _) (set5_self SC _) sg hsg hr hn hz R mem hmem rfl h64 rds buf g

end MLDSA.KS.H4.V65X2
