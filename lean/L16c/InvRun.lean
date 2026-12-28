/- SPDX-License-Identifier: MIT
   L16c: **the inverse kernel s_inv of DFS44G3 / DFS44G3C** (the 3163 instructions after the JUMPDEST at 39897,
   before the JUMP to the return address): on the host stack M, ret, residents and the 64 junction words at
   ZS = 3264, it pops M, leaves ret and the residents, and its stores give the 192 bytes at 0 as the last stage
   of inv.py (`lastSto`) on the extracted words of L16a's `invN`. -/
import L16c.InvCheck
import MLDSA.KS.Inv.Read
set_option autoImplicit false

namespace L16c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Deep

/-- Junction word idx of the row in memory m. -/
def Dw (m : Nat → Nat) (idx : Nat) : Nat := wordAt m (ZS + 32 * idx)

/-- inv.py `extract` on a word N with slot s. -/
def extWord (N s : Nat) : Nat := wand (rv (17 + s)) (wmul (88 * 2 ^ (8 * s)) (wand (rv 11) (wadd S16a.DELTA N)))

/-- The value environment of a list of words E and a mask M (the leaves `.k`). -/
def V0 : Env := ⟨fun _ => 0, fun _ => 0, fun _ => 0, fun _ _ _ => 0⟩

/-- The stores of the last stage for extracted words Ef and the hint mask M (address, value), in order. -/
def lastSto (Ef : Nat → Nat) (M : Nat) : List (Nat × Nat) :=
  (stoE (fun v => .k (Ef v)) (.k M)).map fun p => (p.1, p.2.eval V0)

theorem binE_eval (V : Env) (o : Nat) (a b : Ex) : (Ex.bin o a b).eval V = binop o (a.eval V) (b.eval V) := rfl

theorem invInE_eval (V : Env) (u : Nat) :
    (fun n0 => (invInE u n0).eval V) = S16a.invIn (fun idx => V.mw (ZS + 32 * idx)) u := by
  funext n0
  unfold invInE S16a.invIn
  rw [liftedE_eval, mmE_eval, kE_eval]
  rfl

theorem invYE_eval (V : Env) (v : Nat) : (invYE v).eval V = S16a.invY (fun idx => V.mw (ZS + 32 * idx)) v := by
  unfold invYE S16a.invY
  rw [phaseE_eval, zdft8E_eval, invInE_eval]

theorem invNE_eval (V : Env) (v : Nat) : (invNE v).eval V = S16a.invN (fun idx => V.mw (ZS + 32 * idx)) v := by
  unfold invNE S16a.invN
  rw [mmE_eval, kE_eval, invYE_eval]

theorem extE_eval (V : Env) (v : Nat) :
    (extE v).eval V = extWord (S16a.invN (fun idx => V.mw (ZS + 32 * idx)) v) (slotOf v) := by
  unfold extE extWord
  rw [binE_eval, binE_eval, binE_eval, binop_16, binop_2, binop_16, addE_eval, kE_eval, kE_eval, kE_eval, kE_eval,
    invNE_eval, add256_eq]

theorem grpE_subst (V : Env) (E : Nat → Ex) (M : Ex) (g : Nat) :
    (grpE E M g).eval V = (grpE (fun v => .k ((E v).eval V)) (.k (M.eval V)) g).eval V0 := by
  unfold grpE
  by_cases hg : g = 0
  · simp only [hg, if_true, Ex.eval, addE, subE]
  · simp only [hg, if_false, Ex.eval, addE, subE]

theorem stoE_subst (V : Env) (E : Nat → Ex) (M : Ex) :
    (stoE E M).map (fun p => (p.1, p.2.eval V)) = (stoE (fun v => .k ((E v).eval V)) (.k (M.eval V))).map
      (fun p => (p.1, p.2.eval V0)) := by
  unfold stoE
  simp only [List.map_flatMap, List.map_map]
  congr 1
  funext k
  congr 1
  funext p
  simp only [Function.comp, vpE, addE]
  by_cases hk : k < 3
  · simp only [hk, if_true, Ex.eval, grpE_subst V E M]
  · simp only [hk, if_false, Ex.eval, grpE_subst V E M]

/-- The stack of the host at s_inv: M, ret, the residents (with the accumulators acc 0..3), then R. -/
def resV (acc : Nat → Nat) : List Nat := (List.range 28).map fun i => if i < 24 then rv i else acc (i - 24)

theorem resEx_eval (V : Env) : resEx.map (Ex.eval V) = resV (fun i => V.inp (100 + i)) := by
  unfold resEx resV
  rw [List.map_map]
  apply List.map_congr_left
  intro i hi
  have := List.mem_range.mp hi
  simp only [Function.comp]
  split
  · rfl
  · show V.inp (100 + i - 24) = V.inp (100 + (i - 24))
    congr 1; omega

theorem stoEqB_sound (V : Env) : ∀ (l r : List (Nat × Ex)), stoEqB l r = true →
    l.map (fun p => (p.1, p.2.eval V)) = r.map (fun p => (p.1, p.2.eval V))
  | [], [], _ => rfl
  | (a, x) :: l, (b, y) :: r, h => by
    simp only [stoEqB, Bool.and_eq_true, beq_iff_eq] at h
    obtain ⟨⟨hab, hxy⟩, hl⟩ := h
    subst hab
    simp only [List.map_cons, eqC_sound V x y hxy, stoEqB_sound V l r hl]
  | [], _ :: _, h => by simp [stoEqB] at h
  | _ :: _, [], h => by simp [stoEqB] at h

def invEnv (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (M ret : Nat) (acc : Nat → Nat) : Env :=
  ⟨fun i => if i = 1 then M else if i = 0 then ret else acc (i - 100), cdword cd, wordAt m, C⟩

theorem invEnv_C (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (M ret : Nat) (acc : Nat → Nat) :
    (invEnv cd C m M ret acc).C = C := rfl

theorem invEnv_res (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (M ret : Nat) (acc : Nat → Nat) :
    resEx.map (Ex.eval (invEnv cd C m M ret acc)) = resV acc := by
  rw [resEx_eval]; unfold resV; apply List.map_congr_left; intro i hi
  have := List.mem_range.mp hi
  split
  · rfl
  · show (if 100 + (i - 24) = 1 then M else if 100 + (i - 24) = 0 then ret else acc (100 + (i - 24) - 100)) = _
    rw [if_neg (by omega), if_neg (by omega), show 100 + (i - 24) - 100 = i - 24 by omega]

theorem invEnv_M (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (M ret : Nat) (acc : Nat → Nat) :
    (invEnv cd C m M ret acc).inp 1 = M := rfl
theorem invEnv_ret (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (M ret : Nat) (acc : Nat → Nat) :
    (invEnv cd C m M ret acc).inp 0 = ret := rfl

theorem invEnv_e0 (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (M ret : Nat) (acc : Nat → Nat) :
    conc (invEnv cd C m M ret acc) m ⟨inv0St, []⟩ = .running ⟨M :: ret :: (resV acc).reverse, m⟩ := by
  unfold conc inv0St
  simp only [List.map_cons, List.map_reverse, invEnv_res]
  rw [Ex.eval, Ex.eval, invEnv_M, invEnv_ret]
  rfl

/-- **The inverse kernel segment.** -/
theorem inv_run (cd : Nat → UInt8) (C : Nat → Nat → Nat → Nat) (m : Nat → Nat) (M ret : Nat) (acc : Nat → Nat)
    (R : List Nat) :
    runP cd (invProg.map (TI.inst C)) (.running ⟨M :: ret :: (resV acc).reverse ++ R, m⟩) =
      .running ⟨ret :: (resV acc).reverse ++ R,
        mstoreAll m (lastSto (fun v => extWord (S16a.invN (Dw m) v) (slotOf v)) M)⟩ := by
  have hok := inv_ok
  unfold invOK at hok
  cases hs : symRun ⟨inv0St, []⟩ invProg with
  | none => rw [hs] at hok; cases hok
  | some s =>
    rw [hs] at hok
    simp only [Bool.and_eq_true] at hok
    have h := symRun_sound cd (invEnv cd C m M ret acc) m (fun _ => rfl) (fun _ => rfl) invProg _ s hs
    rw [invEnv_C] at h
    rw [invEnv_e0] at h
    have hf := runP_frame cd _ _ R m _ h
    rw [hf]
    obtain ⟨st, sto⟩ := s
    simp only at hok
    have hst : st.map (Ex.eval (invEnv cd C m M ret acc)) = ret :: (resV acc).reverse := by
      rw [listEqC_sound _ _ _ hok.1]
      simp only [invEndSt, List.map_cons, List.map_reverse, invEnv_res]
      rw [Ex.eval, invEnv_ret]
    have hsto : stoV (invEnv cd C m M ret acc) sto = lastSto (fun v => extWord (S16a.invN (Dw m) v) (slotOf v)) M := by
      unfold stoV
      rw [stoEqB_sound _ _ _ hok.2, stoE_subst]
      unfold lastSto
      have hE : (fun v => Ex.k ((extE v).eval (invEnv cd C m M ret acc))) =
          (fun v => Ex.k (extWord (S16a.invN (Dw m) v) (slotOf v))) := by
        funext v; rw [extE_eval]; rfl
      rw [hE]
      rfl
    simp only [conc, hst, hsto]

end L16c
