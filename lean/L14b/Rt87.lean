/- SPDX-License-Identifier: MIT
   L14b: properties of the deployed runtime of DFQ87X2 (port of L5j/Rt.lean) that depend on its bytes alone (port of
   MLDSA/KS/Deploy/Rt.lean and of the PUSH32 part of MLDSA/KS/Deploy/Host.lean).

   * `regOK`: a region of the runtime image, read byte by byte from the init code (`rtK`, the trie of
     Image87.lean) away from the nine PUSH32 immutables; `codeAt_reg` turns it into `CodeAt` for the runtime
     `rtOut h s hs T` that the constructor returns, whatever the immutables are.
   * `rtPush`/`codeAt_push`: the PUSH32 instructions whose operands are immutables.
   * `chainR`: one pass of the EVM's jump-destination analysis over the image, checked to visit no
     immutable byte; `rt_isJD` gives `isJD` (MLDSA/KS/Deploy/Model.lean) of the runtime for each of its 154
     JUMPDEST instructions, and `jd_rt` the jump destinations of a frame that runs it (`JdOK`). -/
import L14b.RtK87

set_option autoImplicit false
set_option linter.deprecated false

namespace L14b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (E walk isJD opLen JdOK walk_le walk_mono walk_trans walk_fuel opLen_pos be_getD)

theorem rtBytes_getD (p : Nat) (hp : p < 24464) : rtBytes.getD p 0 = initByte (6145 + p) := by
  rw [rtBytes_eq, List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]
  rfl

theorem rtOut_length (h s hs T : Nat) : (rtOut h s hs T).length = 24464 := by
  simp [rtOut]

theorem rtOut_getD (h s hs T p : Nat) (hp : p < 24464) : (rtOut h s hs T).getD p 0 = rtVal h s hs T p := by
  unfold rtOut
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp]
  rfl

theorem rtOut_off (h s hs T p : Nat) (hp : patchAt p = none) : (rtOut h s hs T).getD p 0 = rtK p := by
  by_cases hl : p < 24464
  · rw [rtOut_getD _ _ _ _ _ hl]
    unfold rtVal
    rw [hp]
    simp only [rtK, if_pos hl]
    exact rtBytes_getD p hl
  · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by simp [rtOut]; omega)]
    simp [rtK, hl]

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

/-! The PUSH32 immutables. -/

theorem rtVal_patch (h s hs T p k : Nat) (e : E) (hp : patchAt (p + 1 + k) = some (p + 1, e)) :
    rtVal h s hs T (p + 1 + k) = pval h s hs T e / 256 ^ (31 - k) % 256 := by
  unfold rtVal
  rw [hp]
  simp only [show p + 1 + k - (p + 1) = k by omega]

theorem codeAt_push (h s hs T p : Nat) (e : E) (hP : rtPush p e = true) (hv : pval h s hs T e < 2 ^ 256)
    (code : Nat → Nat) (hc : ∀ q, code q = (rtOut h s hs T).getD q 0) :
    CodeAt code p ((assemble [Op.push 32 (pval h s hs T e)]).map UInt8.toNat) := by
  simp only [rtPush, Bool.and_eq_true] at hP
  have h7 := codeAt_reg h s hs T code hc _ p hP.1.2
  have hasm : (assemble [Op.push 32 (pval h s hs T e)]).map UInt8.toNat =
      0x7f :: (be 32 (pval h s hs T e)).map UInt8.toNat := by
    simp only [assemble, List.flatMap_cons, List.flatMap_nil, List.append_nil, enc, List.map_cons, u8]
  rw [hasm]
  intro i hi
  cases i with
  | zero =>
    rw [List.getD_cons_zero]
    have := h7 0 (by decide)
    rw [this]
    rfl
  | succ k =>
    have hk : k < 32 := by
      have : ((be 32 (pval h s hs T e)).map UInt8.toNat).length = 32 := by rw [List.length_map, MLDSA.KS.Evm.be_length]
      simp only [List.length_cons, this] at hi; omega
    have hpk := List.all_eq_true.mp hP.2 k (List.mem_range.mpr hk)
    rw [beq_iff_eq] at hpk
    rw [List.getD_cons_succ, be_getD 32 _ k hk, hc, show p + (k + 1) = p + 1 + k by omega,
      rtOut_getD _ _ _ _ _ (by have := hP.1.1; simp only [decide_eq_true_eq] at this; omega),
      rtVal_patch h s hs T p k e hpk]

/-! Jump destinations. -/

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

theorem chainR_cat (pc q : Nat) (A B : List Nat) (h1 : chainR pc A = true) (hl : A.getLast? = some q)
    (h2 : chainR q B = true) : chainR pc (A ++ B) = true := by
  induction A generalizing pc with
  | nil => simp at hl
  | cons a A ih =>
    simp only [List.cons_append, chainR, Bool.and_eq_true] at h1 ⊢
    refine ⟨h1.1, ?_⟩
    cases A with
    | nil =>
      simp only [List.getLast?_singleton, Option.some.injEq] at hl
      subst hl
      simpa using h2
    | cons b A' =>
      rw [List.getLast?_cons_cons] at hl
      exact ih a h1.2 hl

theorem rt_chain : chainR 0 rtJDs = true := by
  unfold rtJDs
  exact (chainR_cat _ 23810 _ _ (chainR_cat _ 21542 _ _ (chainR_cat _ 16187 _ _ (chainR_cat _ 15301 _ _ (chainR_cat _ 14810 _ _ (chainR_cat _ 14356 _ _ (chainR_cat _ 13937 _ _ (chainR_cat _ 13483 _ _ (chainR_cat _ 13064 _ _ (chainR_cat _ 11003 _ _ (chainR_cat _ 4830 _ _ (chainR_cat _ 1009 _ _ rt_chain0 (by decide) rt_chain1) (by decide) rt_chain2) (by decide) rt_chain3) (by decide) rt_chain4) (by decide) rt_chain5) (by decide) rt_chain6) (by decide) rt_chain7) (by decide) rt_chain8) (by decide) rt_chain9) (by decide) rt_chain10) (by decide) rt_chain11) (by decide) rt_chain12)

theorem rt_isJD (code : Nat → Nat) (hc : ∀ p, patchAt p = none → code p = rtK p) :
    ∀ d ∈ rtJDs, isJD code d = true :=
  chainR_sound code hc rtJDs 0 rfl rt_chain

theorem jd_rt (F : Env3) (h s hs T : Nat) (hc : ∀ p, F.toEnv.code p = (rtOut h s hs T).getD p 0)
    (hj : JdOK F) (d : Nat) (hd : d ∈ rtJDs) : F.toEnv.jd d = true :=
  hj d (rt_isJD _ (fun p hp => by rw [hc, rtOut_off _ _ _ _ _ hp]) d hd)

theorem jd_rt_all (F : Env3) (h s hs T : Nat) (hc : ∀ p, F.toEnv.code p = (rtOut h s hs T).getD p 0)
    (hj : JdOK F) (L : List Nat) (hL : L.all (rtJDs.contains ·) = true) : ∀ d ∈ L, F.toEnv.jd d = true := by
  intro d hd
  have := List.all_eq_true.mp hL d hd
  exact jd_rt F h s hs T hc hj d (by simpa using this)

end L14b
