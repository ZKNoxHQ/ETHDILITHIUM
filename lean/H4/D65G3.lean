/- SPDX-License-Identifier: MIT
   DFQ65G3H at the decode stage: the decode of DFQ65G3 carried over by simulation. The two codes write the same memory in
   this stage, but for the free pointer. The decode stage gives 0 for a rejected signature, and 13536 (the place of c̃) for an
   accepted one. -/
import H4.T65G3
import H4.E65G3
import H4.V65G3Dec
import H4.V65G3DcK
import H4.V65G3NbD
import H4.V65G3NbZ
import H4.V65G3NbK
import H4.V65G3NbY
import L5f.Evm5
set_option autoImplicit false

namespace MLDSA.KS.H4.V65G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.H4.Sim MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (ZRange zcoef)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Host (kHint kPoly OKW FAILW shakeP keccakF CallsG3 callsH65 decode_acceptG3c decode_rejectG3c)

set_option maxRecDepth 100000

def wS0 : List Ev := [.pu 2 [.c 0, .v 6], .pu 24 [.c 4294967295, .v 7], .pu 27 [.c 224, .v 8], .wr 82 [.c 0, .v 9]]

theorem wS0_ok : walk I1 875 2000 61729 [.c 0, .c 857, .v 5, .v 2, .v 6] 7 [] =
    some (wS0, 875, [.c 0, .c 32]) := by decide +kernel

def wA9 : List Ev := [.pu 84 [.c 0], .wr 82 [.c 2336, .v 10], .wr 60 [.v 10, .c 2368, .c 44026, .c 96], .wr 94 [.c 15744, .c 2400, .c 64], .pu 81 [.c 15712], .pu 3 [.v 11, .c 800], .jz (.v 12) false, .wr 82 [.c 15712, .c 113442879825381756780770289421709976554868651339350757724360209099554990063616], .pu 1 [.v 11, .c 32], .pu 90 []]

theorem wA9_ok : walk I0s 62616 2000 61648 [.c 13536, .v 6, .v 7, .c 766, .v 8, .v 9] 10 [false] =
    some (wA9, 62616, [.v 14, .v 6, .c 15712, .v 13, .c 2464, .c 64, .v 11, .c 13536, .v 7, .v 6, .v 8, .v 9]) := by decide +kernel

def wAr : List Ev := [.wr 82 [.c 15712, .v 6], .pu 61 [], .pu 20 [.v 7, .c 136], .pu 22 [.v 8, .v 5], .jz (.v 9) true, .wr 82 [.c 0, .c 2437772736]]

theorem wAr_ok : walk I0s 62642 2000 62617 [.v 5, .v 6] 7 [true] =
    some (wAr, 62642, [.c 28, .c 4]) := by decide +kernel

theorem exits {G : Gl} {l : List Cut} (h : G.Cs.filter Cut.ex = l) {c : Cut} (hc : c ∈ G.Cs) (he : c.ex = true) : c ∈ l :=
  h ▸ List.mem_filter.mpr ⟨hc, he⟩

/-- The frame E with the code of DFQ65G3 before its tail, and its own calls. -/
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

theorem envK {F : Nat → Nat} {E : Env3} (h1 : I1.Ok F E) (G : Gl) (h0 : G.I0 = I1) (h2 : G.I1 = I1) (hn : 5 ≤ G.nf) : Env2 G F E E :=
  { same := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩
    i0 := h0 ▸ h1
    i1 := h2 ▸ h1
    n0 := by rw [h0]; exact hn
    n1 := by rw [h2]; exact hn
    call := fun _ _ _ => rfl }

/-- The stack of DFQ65G3H at the decode stage. -/
abbrev hstk (F : Nat → Nat) (sg : Nat) (R : List Nat) : List Nat :=
  sg :: F 2 :: 61729 :: 857 :: sg :: F 2 :: 0xfdb52ce7 :: R

theorem relDec (F : Nat → Nat) (sg : Nat) (T0 R : List Nat) (mem : Nat → Nat) (h64 : wordAt mem 64 = F 5) (h5 : F 5 < 2^256) (rds : Nat) (buf : List Nat) :
    RelC Dec.G.D Dec.G.W Dec.G.nf F T0 (0xfdb52ce7 :: R) Dec.st ⟨61295, sg :: F 2 :: 61648 :: F 2 :: sg :: 766 :: T0, mem, rds⟩ buf
      ⟨61381, hstk F sg R, mem, rds⟩ buf := by
  refine ⟨fun i => if i = 6 then sg else F i, ?_, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, ⟨fun _ _ => rfl, ?_⟩, fun e he => by cases he⟩
  · intro i hi
    have hi : i < 6 := hi
    dsimp only
    rw [if_neg (by omega)]
  · intro e he
    obtain rfl := List.mem_singleton.mp he
    exact h64.trans (Nat.mod_eq_of_lt h5).symm

theorem relK (F : Nat → Nat) (sg : Nat) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RelC DcK.G.D DcK.G.W DcK.G.nf F (0xfdb52ce7 :: R) (0xfdb52ce7 :: R) DcK.st ⟨61381, hstk F sg R, mem, rds⟩ buf ⟨61381, hstk F sg R, mem, rds⟩ buf := by
  refine ⟨fun i => if i = 6 then sg else F i, ?_, rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, rfl, fun e he => by cases he⟩
  intro i hi
  have hi : i < 6 := hi
  dsimp only
  rw [if_neg (by omega)]

/-- The frame E with the code of DFQ65G3, where a call on 32 bytes fails: the decode stage makes no such call. -/
abbrev E0r (F : Nat → Nat) (E : Env3) : Env3 := withCode E (mkCode I0s F) fun a I => if I.length = 32 then none else E.toEnv.call a I

theorem e0r_call (F : Nat → Nat) (E : Env3) (a : Nat) (I : List Nat) :
    (E0r F E).toEnv.call a I = if I.length = 32 then none else E.toEnv.call a I := rfl

theorem oldr_ok (F : Nat → Nat) (hF : ∀ i, i < 5 → F i < 2^256) (E : Env3) : I0s.Ok F (E0r F E) :=
  mkCode_ok I0s F (by decide +kernel) (fun e he => by
    have : ∀ e ∈ I0s.im, e.2 < 5 := by decide
    exact hF _ (this e he)) _ rfl fun _ _ => rfl

theorem envR {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) : Env2 Dec.G F (E0r F E) E :=
  { same := same_withCode E _ _
    i0 := oldr_ok F hF E
    i1 := h1
    n0 := by decide
    n1 := by decide
    call := fun _ I hI => if_neg fun e => hI 32 rfl e }

/-- In this frame, with the word 0 at 15712, DFQ65G3 reverts after its decode stage: it hashes a transcript of 0 bytes. -/
theorem no_end {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} {a1 a2 a3 a4 : Nat} {R : List Nat} {m : Nat → Nat}
    (hz : wordAt m 15712 = 0) {rds g g' : Nat} {b b' : List Nat} {o : List Nat}
    (hh : Reach4 (E0r F E) ((.run ⟨61648, 13536 :: a1 :: a2 :: 766 :: a3 :: a4 :: R, m, rds⟩, g), b) ((.ret o, g'), b')) : False := by
  have h : I0s.Ok F (E0r F E) := oldr_ok F hF E
  let ρ0 : Nat → Nat := fun i => if i = 6 then a1 else if i = 7 then a2 else if i = 8 then a3 else if i = 9 then a4 else F i
  have hz' : ∀ (v : Nat) (l : List Nat) (l2 : List Nat), l.length = 96 → l2.length = 64 →
      wordAt (writeMem (writeMem (mstore m 2336 v) 2368 l) 15744 l2) 15712 = 0 := by
    intro v l l2 h1 h2
    rw [wd_out _ _ _ _ (Or.inl (by omega)), wd_out _ _ _ _ (Or.inr (by omega)), ← hz]
    exact Rec.wordAt_congr _ _ _ fun j hj => Rec.mstore_out _ _ _ _ (by omega)
  have x : wsub 0 800 ≠ 0 := by decide
  have x32 : wadd 0 32 = 32 := by decide
  obtain ⟨ρ, m', r', b1, ⟨x0, x1, x2, x3, e1⟩, w⟩ := walk_run (T := R) (Q := fun ρ _ _ _ => ∃ x0 x1 x2 x3,
      vals ρ [.v 14, .v 6, .c 15712, .v 13, .c 2464, .c 64, .v 11, .c 13536, .v 7, .v 6, .v 8, .v 9] = [x0, a1, 15712, 32, 2464, 64, 0, x1, x2, a1, x3, a4])
    h _ _ _ _ _ _ _ _ wA9_ok (by decide) (bdB_iff (by decide)) ρ0 m rds b
    (fun i hi => by have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega), if_neg (by omega)]) (by
      play [wA9, ρ0]
      rw [hz' _ _ _ (by simp) (rm_length _ _ _)]
      exact ⟨x, _, _, _, _, by rw [x32]⟩)
  rw [e1] at w
  obtain ⟨g1, w⟩ := w g
  obtain ⟨g2, st⟩ := step_call (E0r F E) 62616 (by rw [h.code _ (by decide)]; decide +kernel) x0 a1 15712 32 2464 64 (0 :: x1 :: x2 :: a1 :: x3 :: a4 :: R) m' r' g1 b1
  have hc : (E0r F E).toEnv.call a1 (readMem m' 15712 32) = none := by rw [e0r_call, if_pos (rm_length _ _ _)]
  rw [hc] at st
  obtain ⟨ρ', m2, r2, b2, -, w2⟩ := walk_run (T := x1 :: x2 :: a1 :: x3 :: a4 :: R) (Q := fun _ _ _ _ => True) h _ _ _ _ _ _ _ _ wAr_ok (by decide) (bdB_iff (by decide))
    (fun i => if i = 5 then 0 else if i = 6 then 0 else F i) m' 0 [] (fun i hi => by have hi : i < 5 := hi; rw [if_neg (by omega), if_neg (by omega)]) (by
      have y : wand 0 0 = 0 := by decide
      play [wAr, y])
  obtain ⟨g3, w2⟩ := w2 g2
  obtain ⟨g4, st2⟩ := step_rev (E0r F E) 62642 (by rw [h.code _ (by decide)]; decide +kernel) 28 4 _ m2 r2 g3 b2
  have := reach4_end_unique (E0r F E) _ _ _ _ _ _ _ hh (reach4_trans w (reach4_trans (reach4_step st) (reach4_trans w2 (reach4_step st2)))) trivial trivial
  cases this

/-- What the decode stage of DFQ65G3 finds wrong in the signature. -/
def Bad65 (E : Env3) (sg : Nat) : Prop :=
  hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = none ∨
    ∃ j, j < 5 ∧ ¬ ZRange (cdOfL (kPoly E.toEnv.cd sg j))

/-- After a rejection by the decode stage, DFQ65G3H returns the failure word. -/
theorem rej_ret {F : Nat → Nat} {E : Env3} (h1 : I1.Ok F E) (b : Nat) (R : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨61729, 0 :: 857 :: b :: F 2 :: 0xfdb52ce7 :: R, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  let ρ0 : Nat → Nat := fun i => if i = 5 then b else if i = 6 then 0xfdb52ce7 else F i
  have e0 : ∀ i, i < I1.nf → ρ0 i = F i := fun i hi => by
    have hi : i < 5 := hi; simp only [ρ0]; rw [if_neg (by omega), if_neg (by omega)]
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
    c' = ⟨61648, 61729, [.c 0, .v 2, .v 6, .c 766], [.c 0, .c 857, .v 6, .v 2], some [(64, .v 5)], [], 7, true, true⟩ ∨
    c' = ⟨61648, 61729, [.c 13536, .v 2, .v 6, .c 766], [.c 13536, .c 857, .v 6, .v 2], some [(64, .v 5)], [(64, 22032)], 7, true, true⟩ := by
  have := exits Dec.ex_ok hc he
  simpa only [Dec.ex, List.mem_cons, List.not_mem_nil, or_false] using this

theorem dck_exits {c' : Cut} (hc : c' ∈ DcK.G.Cs) (he : c'.ex = true) :
    c' = ⟨61729, 61729, [.c 0, .c 857, .v 6, .v 2], [.c 0, .c 857, .v 6, .v 2], none, [], 7, true, true⟩ ∨
    c' = ⟨61729, 61729, [.c 13536, .c 857, .v 6, .v 2], [.c 13536, .c 857, .v 6, .v 2], none, [], 7, true, true⟩ := by
  have := exits DcK.ex_ok hc he
  simpa only [DcK.ex, List.mem_cons, List.not_mem_nil, or_false] using this

/-- The answers of the kernels in the two frames of the old code. -/
theorem calls0 {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} {cal : List Nat → Env3} (SC : SelfH F E cal) (sg : Nat) :
    CallsG3 (E0 F E) (F 2) sg :=
  callsH65 (E0 F E) (F 2) cal { selfCall SC (hF 0 (by decide)) with } sg

theorem callsr {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} {cal : List Nat → Env3} (SC : SelfH F E cal) (sg : Nat) :
    CallsG3 (E0r F E) (F 2) sg := by
  have X := calls0 hF SC sg
  have e1 : (E0r F E).toEnv.call (F 2) (kHint E.toEnv.cd sg) = E.toEnv.call (F 2) (kHint E.toEnv.cd sg) :=
    (e0r_call _ _ _ _).trans (if_neg (by rw [Host.kHint_len]; decide))
  have e2 : ∀ j, (E0r F E).toEnv.call (F 2) (kPoly E.toEnv.cd sg j) = E.toEnv.call (F 2) (kPoly E.toEnv.cd sg j) := fun j =>
    (e0r_call _ _ _ _).trans (if_neg (by rw [Host.kPoly_len]; decide))
  constructor
  · show (∀ h, _ → ∃ B, (E0r F E).toEnv.call (F 2) (kHint E.toEnv.cd sg) = some B ∧ _) ∧ (_ → (E0r F E).toEnv.call (F 2) (kHint E.toEnv.cd sg) = _)
    rw [e1]; exact X.hint
  · intro j
    show (_ → ∃ B, (E0r F E).toEnv.call (F 2) (kPoly E.toEnv.cd sg j) = some B ∧ _) ∧ (_ → (E0r F E).toEnv.call (F 2) (kPoly E.toEnv.cd sg j) = _)
    rw [e2]; exact X.poly j

/-- A rejected signature: DFQ65G3H returns the failure word. -/
theorem dec_rej' {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hb : Bad65 E sg) (R : List Nat) (mem : Nat → Nat) (hz0 : wordAt mem 15712 = 0) (h64 : wordAt mem 64 = F 5) (h5 : F 5 < 2^256) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨61381, hstk F sg R, mem, rds⟩ buf (.ret (wordBytes FAILW)) := by
  intro g
  have h0 := oldr_ok F hF E
  have hh := hostCode h0 (mkCode_lt I0s F) (hF 0 (by decide)) (hF 2 (by decide))
  obtain ⟨g', b', old⟩ := decode_rejectG3c (E0r F E) _ _ hh sg (callsr hF SC sg) hsg (F 2) sg 0x24ad318 0 [] mem rds buf hb 0
  rcases sim_end1 (envR hF h1) Dec.ok Dec.okst rfl (relDec F sg [0xfdb52ce7, 0x24ad318, 0] R mem h64 h5 rds buf) ⟨_, Or.inl rfl⟩ old g with
    ⟨-, h⟩ | ⟨c', hc', hex, S0, S1, g0, g1', b0, b1', q1, -, q3, q4, q5⟩
  · exact h
  · obtain ⟨p0, s0, m0, r0⟩ := S0
    obtain ⟨p1, s1, m1, r1⟩ := S1
    rcases dec_exits hc' hex with rfl | rfl
    · obtain ⟨ρ, hρ, -, a1, -, a3, -⟩ := q4
      dsimp only at a1 a3
      subst a1 a3
      obtain ⟨g2, b2, q⟩ := rej_ret (E := E) h1 (ρ 6) R m1 r1 b1' g1'
      rw [← hρ 2 (by decide)] at q
      exact ⟨g2, b2, reach4_trans q3 q⟩
    · obtain ⟨ρ, -, a0, -, a2, -⟩ := q4
      dsimp only at a0 a2 q5
      subst a0 a2
      refine (no_end (E := E) hF ?_ q1).elim
      rw [← hz0]
      exact Rec.wordAt_congr _ _ _ fun j hj => q5 _ ⟨(15712, 32), List.mem_singleton.mpr rfl, by omega, by omega⟩

/-- An accepted signature: DFQ65G3H reaches 61729 with the memory of DFQ65G3, but for the free pointer. -/
theorem dec_acc' {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hr : Rows)
    (hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd sg j)))
    (R : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (h64 : wordAt mem 64 = F 5) (h5 : F 5 < 2^256) (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ M r' g' b', Reach4 E ((.run ⟨61381, hstk F sg R, mem, rds⟩, g), buf)
        ((.run ⟨61729, 13536 :: 857 :: sg :: F 2 :: 0xfdb52ce7 :: R, M, r'⟩, g'), b') ∧
      (∀ r, r < 6 → ∀ k, (wordAt M (3104 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 5 → BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) (readMem M (3296 + 2048 * j) 2048)) ∧
      (∀ i, i < 48 → M (13568 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, M a < 256) ∧ (∀ a, a < 3104 ∨ 13616 ≤ a → M a = mem a) ∧
      wordAt M 13536 = 48 := by
  have h0 := olds_ok F hF E
  have hh := hostCode h0 (mkCode_lt I0s F) (hF 0 (by decide)) (hF 2 (by decide))
  obtain ⟨m', o, old, hlt, hmask, hblk, hct, hfr, -, hl⟩ := decode_acceptG3c (E0 F E) _ _ hh sg (calls0 hF SC sg) hsg (F 2) sg 0x24ad318 0 [] mem hmem rds buf hr hn hz
  obtain ⟨g', old⟩ := old 0
  obtain ⟨c', hc', S1, m1, b1', q1, q2, -⟩ := sim_to1 (envD hF h1 Dec.G rfl rfl (by decide)) Dec.ok Dec.okst rfl (relDec F sg [0xfdb52ce7, 0x24ad318, 0] R mem h64 h5 rds buf)
    (show stopT Dec.G.stops 61648 ≠ none by decide) (show 61295 ≠ 61648 by decide) old (by
      intro c' hc' hex S0' b0' S1' b1' q
      obtain ⟨pp, ss, mm, rr⟩ := S0'
      rcases dec_exits hc' hex with rfl | rfl
      · obtain ⟨σ, hF6, p0, -, a0, -⟩ := q
        dsimp only at p0 a0
        subst p0
        rw [a0]
        exact noBack (T := []) (envN hF E NbZ.G rfl rfl (by decide)) NbZ.ok NbZ.okst rfl
          (fun _ => ⟨fun i => if i = 7 then 0xfdb52ce7 else if i = 8 then 0x24ad318 else if i = 9 then 0 else σ i, fun i hi => by have hi : i < 6 := hi; dsimp only; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega)]; exact hF6 i hi,
            rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩) (show stopT NbZ.G.stops 61648 ≠ none by decide) (by rfl)
      · obtain ⟨σ, hF6, p0, -, a0, -⟩ := q
        dsimp only at p0 a0
        subst p0
        rw [a0]
        exact noBack (T := []) (envN hF E NbD.G rfl rfl (by decide)) NbD.ok NbD.okst rfl
          (fun _ => ⟨fun i => if i = 7 then 0xfdb52ce7 else if i = 8 then 0x24ad318 else if i = 9 then 0 else σ i, fun i hi => by have hi : i < 6 := hi; dsimp only; rw [if_neg (by omega), if_neg (by omega), if_neg (by omega)]; exact hF6 i hi,
            rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩) (show stopT NbD.G.stops 61648 ≠ none by decide) (by rfl)) g
  have hex : c'.ex = true := by
    have h : (Dec.G.Cs.all fun c => c.ex || !Nat.beq c.p0 61648) = true := by decide +kernel
    have h := List.all_eq_true.mp h c' hc'
    obtain ⟨-, -, p0, -⟩ := q2
    have p0 : 61648 = c'.p0 := p0
    rw [← p0, Bool.or_eq_true] at h
    exact h.resolve_right (by decide)
  obtain ⟨σ, hF6, -, p1, a0, a1, a2, a3, a4⟩ := q2
  obtain ⟨pp, ss, mm, rr⟩ := S1
  rcases dec_exits hc' hex with rfl | rfl
  · simp only [vals, List.map_cons, List.map_nil, List.cons_append, List.nil_append, List.cons.injEq, Sl.val] at a0
    exact absurd a0.1 (by decide)
  dsimp only at p1 a0 a1 a2 a3 a4
  subst p1
  simp only [vals, List.map_cons, List.map_nil, List.cons_append, List.nil_append, List.cons.injEq, Sl.val] at a0
  obtain ⟨-, e2, e6, -⟩ := a0
  have a1 : ss = 13536 :: 857 :: sg :: F 2 :: 0xfdb52ce7 :: R := by
    rw [a1, e6, e2]; rfl
  subst a1
  have a3 : (∀ a, (a < 64 ∨ 64 + 32 ≤ a) → mm a = m' a) ∧ ∀ e ∈ [((64 : Nat), Sl.v 5)], wordAt mm e.1 = e.2.val σ % 2^256 := a3
  have a3 := a3.1
  have a6 : ∀ a, 64 ≤ a → a < 96 → mm a = mem a := by
    obtain ⟨-, -, -, -, -, -, -, h⟩ := sim_to1 (envK h1 DcK.G rfl rfl (by decide)) DcK.ok DcK.okst rfl
      (relK F sg R mem rds buf) (show stopT DcK.G.stops 61729 ≠ none by decide) (show 61381 ≠ 61729 by decide) q1
      (by
        intro c' hc' hex S0' b0' S1' b1' q
        obtain ⟨pp, ss, mm, rr⟩ := S0'
        rcases dck_exits hc' hex with rfl | rfl
        · obtain ⟨σ, hF6, p0, -, a0, -⟩ := q
          dsimp only at p0 a0
          subst p0
          rw [a0]
          exact noBack (T := R) (envK h1 NbY.G rfl rfl (by decide)) NbY.ok NbY.okst rfl
            (fun _ => ⟨fun i => if i = 7 then 0xfdb52ce7 else σ i, fun i hi => by have hi : i < 6 := hi; dsimp only; rw [if_neg (by omega)]; exact hF6 i hi,
              rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩) (show stopT NbY.G.stops 61729 ≠ none by decide) (by rfl)
        · obtain ⟨σ, hF6, p0, -, a0, -⟩ := q
          dsimp only at p0 a0
          subst p0
          rw [a0]
          exact noBack (T := R) (envK h1 NbK.G rfl rfl (by decide)) NbK.ok NbK.okst rfl
            (fun _ => ⟨fun i => if i = 7 then 0xfdb52ce7 else σ i, fun i hi => by have hi : i < 6 := hi; dsimp only; rw [if_neg (by omega)]; exact hF6 i hi,
              rfl, rfl, rfl, rfl, fun _ => ⟨rfl, rfl⟩, by trivial, fun e he => by cases he⟩) (show stopT NbK.G.stops 61729 ≠ none by decide) (by rfl)) 0
    exact fun a h1 h2 => h a ⟨(64, 32), List.mem_singleton.mpr rfl, h1, h2⟩
  have fr : ∀ a, a < 3104 ∨ 13616 ≤ a → mm a = mem a := fun a h => by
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
    rw [rm_ext mm m' _ (3296 + 2048 * j) _ (fun i _ => a3 _ (by omega))]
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

/-- A rejected signature: DFQ65G3H returns the failure word. -/
theorem dec_rej {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hb : Bad65 E sg) (R : List Nat) (mem : Nat → Nat) (hz0 : wordAt mem 15712 = 0) (h64 : wordAt mem 64 < 2^256) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨61381, hstk F sg R, mem, rds⟩ buf (.ret (wordBytes FAILW)) :=
  dec_rej' (set5_lt hF (wordAt mem 64)) (set5_ok h1 _) (set5_self SC _) sg hsg hb R mem hz0 rfl h64 rds buf

/-- An accepted signature: DFQ65G3H reaches 61729 with the memory of DFQ65G3, but for the free pointer. -/
theorem dec_acc {F : Nat → Nat} (hF : ∀ i, i < 5 → F i < 2^256) {E : Env3} (h1 : I1.Ok F E) {cal : List Nat → Env3} (SC : SelfH F E cal)
    (sg : Nat) (hsg : sg < 2^64) (hr : Rows)
    (hn : hintsNoble .l65 (idxOf (cdOfL (kHint E.toEnv.cd sg))) (cntOf (cdOfL (kHint E.toEnv.cd sg))) = some hr)
    (hz : ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd sg j)))
    (R : List Nat) (mem : Nat → Nat) (hmem : ∀ a, mem a < 256) (h64 : wordAt mem 64 < 2^256) (rds : Nat) (buf : List Nat) (g : Nat) :
    ∃ M r' g' b', Reach4 E ((.run ⟨61381, hstk F sg R, mem, rds⟩, g), buf)
        ((.run ⟨61729, 13536 :: 857 :: sg :: F 2 :: 0xfdb52ce7 :: R, M, r'⟩, g'), b') ∧
      (∀ r, r < 6 → ∀ k, (wordAt M (3104 + 32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      (∀ j, j < 5 → BlockOK (zcoef (cdOfL (kPoly E.toEnv.cd sg j))) (readMem M (3296 + 2048 * j) 2048)) ∧
      (∀ i, i < 48 → M (13568 + i) = (E.toEnv.cd (sg + i)).toNat) ∧
      (∀ a, M a < 256) ∧ (∀ a, a < 3104 ∨ 13616 ≤ a → M a = mem a) ∧
      wordAt M 13536 = 48 :=
  dec_acc' (set5_lt hF (wordAt mem 64)) (set5_ok h1 _) (set5_self SC _) sg hsg hr hn hz R mem hmem rfl h64 rds buf g

end MLDSA.KS.H4.V65G3
