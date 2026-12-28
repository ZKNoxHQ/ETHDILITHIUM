/- SPDX-License-Identifier: MIT
   L3b: properties of the deployed runtime that depend on its bytes alone.

   * `regOK`: a region of the runtime image, read byte by byte from the init code (`rtK`, the trie of
     Image.lean) away from the nine PUSH32 immutables; `codeAt_reg` turns it into `CodeAt` for the runtime
     `rtOut h s hs T` that the constructor returns, whatever the immutables are.
   * `chainR`: one pass of the EVM's jump-destination analysis over the image (an opcode 0x60..0x7f is
     followed by its immediate), checked to visit no immutable byte; `rt_isJD` gives `isJD` (Model.lean)
     of the runtime for each of its 159 JUMPDEST instructions. -/
import MLDSA.KS.Deploy.Host

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

/-- Byte p of the runtime image (bytes 6548.. of the init code), 0 past its end. -/
def rtK (p : Nat) : Nat := if p < 24438 then initByte (6548 + p) else 0

theorem rtOut_off (h s hs T p : Nat) (hp : patchAt p = none) : (rtOut h s hs T).getD p 0 = rtK p := by
  by_cases hl : p < 24438
  · rw [rtOut_getD _ _ _ _ _ hl]
    unfold rtVal
    rw [hp]
    simp only [rtK, if_pos hl]
    exact (rt_byte p hl).symm
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by simp [rtOut]; omega)]
    simp [rtK, hl]

/-! Regions. -/

/-- The bytes L lie at base in the runtime image, on no immutable. -/
def regOK : Nat → List Nat → Bool
  | _, [] => true
  | p, b :: t => (patchAt p).isNone && rtK p == b && regOK (p + 1) t

theorem regOK_append : ∀ (A B : List Nat) (p : Nat), regOK p (A ++ B) = (regOK p A && regOK (p + A.length) B)
  | [], B, p => by simp [regOK]
  | a :: A, B, p => by
    simp only [List.cons_append, regOK, regOK_append A B (p + 1), List.length_cons, Bool.and_assoc]
    rw [show p + 1 + A.length = p + (A.length + 1) by omega]

theorem codeAt_reg (h s hs T : Nat) (code : Nat → Nat) (hc : ∀ p, code p = (rtOut h s hs T).getD p 0) :
    ∀ (L : List Nat) (base : Nat), regOK base L = true → CodeAt code base L
  | [], _, _ => fun i hi => by simp at hi
  | b :: t, base, hL => by
    simp only [regOK, Bool.and_eq_true, Option.isNone_iff_eq_none, beq_iff_eq] at hL
    obtain ⟨⟨hp, hb⟩, ht⟩ := hL
    intro i hi
    cases i with
    | zero => rw [List.getD_cons_zero, Nat.add_zero, hc, rtOut_off _ _ _ _ _ hp, hb]
    | succ i =>
      rw [List.getD_cons_succ, show base + (i + 1) = (base + 1) + i by omega]
      exact codeAt_reg h s hs T code hc t (base + 1) ht i (by simp only [List.length_cons] at hi; omega)

theorem code_reg (h s hs T : Nat) (code : Nat → Nat) (hc : ∀ p, code p = (rtOut h s hs T).getD p 0)
    (p b : Nat) (hr : regOK p [b] = true) : code p = b := by
  have := codeAt_reg h s hs T code hc [b] p hr 0 (by simp)
  simpa using this

/-! Jump destinations. -/

theorem opLen_pos (o : Nat) : 1 ≤ opLen o := by unfold opLen; split <;> omega

theorem walk_le (code : Nat → Nat) : ∀ f pc t, walk code f pc t = true → pc ≤ t
  | 0, _, _, h => by simp [walk] at h
  | f + 1, pc, t, h => by
    unfold walk at h
    split at h
    · omega
    · split at h
      · simp at h
      · have := walk_le code f _ t h; have := opLen_pos (code pc); omega

theorem walk_mono (code : Nat → Nat) : ∀ f g pc t, f ≤ g → walk code f pc t = true → walk code g pc t = true
  | 0, _, _, _, _, h => by simp [walk] at h
  | f + 1, 0, _, _, hg, _ => by omega
  | f + 1, g + 1, pc, t, hg, h => by
    unfold walk at h ⊢
    split
    · rfl
    · next hne =>
      rw [if_neg hne] at h
      split at h
      · simp at h
      · next hlt => rw [if_neg hlt]; exact walk_mono code f g _ t (by omega) h

theorem walk_trans (code : Nat → Nat) : ∀ f g pc a t, walk code f pc a = true → walk code g a t = true →
    walk code (f + g) pc t = true
  | 0, _, _, _, _, h, _ => by simp [walk] at h
  | f + 1, g, pc, a, t, h1, h2 => by
    unfold walk at h1
    split at h1
    · subst pc; exact walk_mono code g _ _ _ (by omega) h2
    · split at h1
      · simp at h1
      · have ih := walk_trans code f g _ a t h1 h2
        have hat := walk_le code g a t h2
        rw [show f + 1 + g = (f + g) + 1 by omega]
        unfold walk
        split
        · rfl
        · rw [if_neg (by omega)]
          exact ih

/-- The fuel of a walk from pc to t is at most t - pc + 1. -/
theorem walk_fuel (code : Nat → Nat) : ∀ f pc t, walk code f pc t = true → walk code (t - pc + 1) pc t = true
  | 0, _, _, h => by simp [walk] at h
  | f + 1, pc, t, h => by
    unfold walk at h
    split at h
    · next he => subst he; simp [walk]
    · next hne =>
      split at h
      · simp at h
      · next hlt =>
        have ih := walk_fuel code f _ t h
        have hle := walk_le code f _ t h
        have hpos := opLen_pos (code pc)
        rw [show t - pc + 1 = (t - pc) + 1 by omega]
        unfold walk
        rw [if_neg hne, if_neg hlt]
        exact walk_mono code _ _ _ t (by omega) ih

/-- The walk over the runtime image, refusing to visit an immutable byte. -/
def rwalk : Nat → Nat → Nat → Bool
  | 0, _, _ => false
  | f + 1, pc, t => if pc = t then true else if t < pc then false
    else (patchAt pc).isNone && rwalk f (pc + opLen (rtK pc)) t

theorem walk_of_rwalk (code : Nat → Nat) (hc : ∀ p, patchAt p = none → code p = rtK p) :
    ∀ f pc t, rwalk f pc t = true → walk code f pc t = true
  | 0, _, _, h => by simp [rwalk] at h
  | f + 1, pc, t, h => by
    unfold rwalk at h
    unfold walk
    split
    · rfl
    · next hne =>
      rw [if_neg hne] at h
      split
      · next hlt => rw [if_pos hlt] at h; exact h
      · next hlt =>
        rw [if_neg hlt] at h
        simp only [Bool.and_eq_true, Option.isNone_iff_eq_none] at h
        rw [hc pc h.1]
        exact walk_of_rwalk code hc f _ t h.2

/-- Walking the image from pc reaches each of ds in order, each a JUMPDEST off the immutables. -/
def chainR : Nat → List Nat → Bool
  | _, [] => true
  | pc, d :: ds => rwalk (d - pc + 1) pc d && (patchAt d).isNone && rtK d == 0x5b && chainR d ds

theorem chainR_sound (code : Nat → Nat) (hc : ∀ p, patchAt p = none → code p = rtK p) :
    ∀ ds pc, walk code (pc + 1) 0 pc = true → chainR pc ds = true → ∀ d ∈ ds, isJD code d = true
  | [], _, _, _, _, hd => by simp at hd
  | d :: ds, pc, h0, h, x, hx => by
    simp only [chainR, Bool.and_eq_true, Option.isNone_iff_eq_none, beq_iff_eq] at h
    obtain ⟨⟨⟨h1, hp⟩, hb⟩, h3⟩ := h
    have w1 := walk_of_rwalk code hc _ _ _ h1
    have w := walk_fuel code _ _ _ (walk_trans code _ _ 0 pc d h0 w1)
    rw [Nat.sub_zero] at w
    rcases List.mem_cons.1 hx with rfl | hx
    · unfold isJD; rw [w, hc _ hp, hb]; rfl
    · exact chainR_sound code hc ds d w h3 x hx

theorem chainR_app (pc d : Nat) (A B : List Nat) (h1 : chainR pc (A ++ [d]) = true) (h2 : chainR d B = true) :
    chainR pc (A ++ d :: B) = true := by
  induction A generalizing pc with
  | nil =>
    simp only [List.nil_append, chainR, Bool.and_eq_true] at h1 ⊢
    exact ⟨h1.1, h2⟩
  | cons a A ih =>
    simp only [List.cons_append, chainR, Bool.and_eq_true] at h1 ⊢
    exact ⟨h1.1, ih a h1.2⟩

/-- JUMPDESTs of the runtime image, part 1 (ends at 4857). -/
def rtJ1h : List Nat := [39, 57, 109, 189, 193, 242, 283, 332, 366, 400, 439, 584, 593, 606, 646, 686, 699, 748, 785, 980, 999, 1016, 1036]

/-- JUMPDESTs of the runtime image, part 2 (ends at 12470). -/
def rtJ2h : List Nat := [11030, 11039, 11068, 12002, 12342]

/-- JUMPDESTs of the runtime image, part 3 (ends at 13745). -/
def rtJ3h : List Nat := [12514, 12558, 12602, 12646, 12690, 12697, 12720, 12738, 12756, 12774, 12792, 12810, 12817, 12849, 12857, 12865, 12873, 12881, 12889, 12897, 12905, 12913, 12921, 12929, 12937, 12945, 12953, 12961, 12969, 12977, 12985, 12993, 13001, 13009, 13017, 13025, 13033, 13041, 13049, 13057, 13065, 13073, 13081, 13089, 13097, 13100, 13125, 13154, 13163, 13173, 13182, 13343, 13406, 13469, 13532, 13595, 13658, 13721, 13732]

/-- JUMPDESTs of the runtime image, part 4 (ends at 24379). -/
def rtJ4h : List Nat := [21557, 21568, 21614, 21622, 21635, 21650, 21652, 21940, 21950, 21962, 22039, 22097, 22107, 22117, 22128, 22138, 22157, 22167, 22211, 22235, 22241, 22274, 22289, 22409, 22430, 22435, 22598, 22744, 22915, 22951, 22989, 22998, 23037, 23082, 23086, 23283, 23289, 23293, 23490, 23514, 23524, 23534, 23545, 23555, 23574, 23715, 23721, 23756, 23784, 23787, 23831, 23857, 23864, 23873, 23891, 23905, 23959, 23965, 23972, 24008, 24048, 24052, 24064, 24154, 24178, 24206, 24217, 24238]

/-- The 159 JUMPDEST instructions of the runtime image (instruction starts holding 0x5b). -/
def rtJDs : List Nat :=
  rtJ1h ++ 4857 :: (rtJ2h ++ 12470 :: (rtJ3h ++ 13745 :: (rtJ4h ++ 24379 :: [])))

theorem rt_chain1 : chainR 0 (rtJ1h ++ [4857]) = true := by decide +kernel

theorem rt_chain2 : chainR 4857 (rtJ2h ++ [12470]) = true := by decide +kernel

theorem rt_chain3 : chainR 12470 (rtJ3h ++ [13745]) = true := by decide +kernel

theorem rt_chain4 : chainR 13745 (rtJ4h ++ [24379]) = true := by decide +kernel

theorem rt_chain : chainR 0 rtJDs = true := by
  unfold rtJDs
  refine chainR_app _ _ _ _ rt_chain1 (chainR_app _ _ _ _ rt_chain2 (chainR_app _ _ _ _ rt_chain3 rt_chain4))

theorem rtJDs_eq : rtJDs = [39, 57, 109, 189, 193, 242, 283, 332, 366, 400, 439, 584, 593, 606, 646, 686, 699, 748, 785, 980, 999, 1016, 1036, 4857, 11030, 11039, 11068, 12002, 12342, 12470, 12514, 12558, 12602, 12646, 12690, 12697, 12720, 12738, 12756, 12774, 12792, 12810, 12817, 12849, 12857, 12865, 12873, 12881, 12889, 12897, 12905, 12913, 12921, 12929, 12937, 12945, 12953, 12961, 12969, 12977, 12985, 12993, 13001, 13009, 13017, 13025, 13033, 13041, 13049, 13057, 13065, 13073, 13081, 13089, 13097, 13100, 13125, 13154, 13163, 13173, 13182, 13343, 13406, 13469, 13532, 13595, 13658, 13721, 13732, 13745, 21557, 21568, 21614, 21622, 21635, 21650, 21652, 21940, 21950, 21962, 22039, 22097, 22107, 22117, 22128, 22138, 22157, 22167, 22211, 22235, 22241, 22274, 22289, 22409, 22430, 22435, 22598, 22744, 22915, 22951, 22989, 22998, 23037, 23082, 23086, 23283, 23289, 23293, 23490, 23514, 23524, 23534, 23545, 23555, 23574, 23715, 23721, 23756, 23784, 23787, 23831, 23857, 23864, 23873, 23891, 23905, 23959, 23965, 23972, 24008, 24048, 24052, 24064, 24154, 24178, 24206, 24217, 24238, 24379] := by decide

theorem rt_isJD (code : Nat → Nat) (hc : ∀ p, patchAt p = none → code p = rtK p) :
    ∀ d ∈ rtJDs, isJD code d = true :=
  chainR_sound code hc rtJDs 0 rfl rt_chain

/-- A frame whose jump destinations include the valid JUMPDESTs of its code (the EVM's analysis). -/
def JdOK (F : Env3) : Prop := ∀ d, isJD F.toEnv.code d = true → F.toEnv.jd d = true

theorem jd_rt (F : Env3) (h s hs T : Nat) (hc : ∀ p, F.toEnv.code p = (rtOut h s hs T).getD p 0)
    (hj : JdOK F) (d : Nat) (hd : d ∈ rtJDs) : F.toEnv.jd d = true :=
  hj d (rt_isJD _ (fun p hp => by rw [hc, rtOut_off _ _ _ _ _ hp]) d hd)

theorem jd_rt_all (F : Env3) (h s hs T : Nat) (hc : ∀ p, F.toEnv.code p = (rtOut h s hs T).getD p 0)
    (hj : JdOK F) (L : List Nat) (hL : L.all (rtJDs.contains ·) = true) : ∀ d ∈ L, F.toEnv.jd d = true := by
  intro d hd
  have := List.all_eq_true.mp hL d hd
  exact jd_rt F h s hs T hc hj d (by simpa using this)

end MLDSA.KS.Deploy
