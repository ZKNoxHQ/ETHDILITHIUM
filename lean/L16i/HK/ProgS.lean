/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/ProgS.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: the pieces of L2b (`Helper/S/ProgS.lean`: CALLDATACOPY with constant arguments, JUMPI taken), checked against
   the runtime bytes `gByte` (L4e/Prog.lean). The symbolic CALLDATACOPY and its soundness are L2b's. -/
import L16i.HK.Prog
import MLDSA.KS.Helper.S.ProgS

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

def pStepS (C : SCtx) (jds : List Nat) (pc : Nat) (s : SState) : PieceS → Option (Nat × SState)
  | .old p => pStep C jds pc s p
  | .seg P =>
    if codeOK pc ((assemble P).map UInt8.toNat) && seg3OK P then
      (sRunS C P s).map fun s' => (pc + (assemble P).length, s')
    else none
  | .jumpiYes =>
    match s.stack with
    | d :: c :: st =>
      if codeOK pc [0x57] then
        match d.val?, c.val? with
        | some x, some v => if x ∈ jds ∧ v ≠ 0 then some (x, ⟨st, s.mem⟩) else none
        | _, _ => none
      else none
    | _ => none

def pRunS (C : SCtx) (jds : List Nat) : List PieceS → Nat → SState → Option (Nat × SState)
  | [], pc, s => some (pc, s)
  | p :: ps, pc, s => (pStepS C jds pc s p).bind fun (pc', s') => pRunS C jds ps pc' s'

theorem pStepS_ok (ρ : Nat → Bool) (E : Env3) (C : SCtx) (jds : List Nat) (hE : HCode E jds) (hC : CtxOK ρ E C)
    (p : PieceS) (pc pc' : Nat) (s s' : SState) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hs : StOK ρ st mem s) (h : pStepS C jds pc s p = some (pc', s')) :
    ∃ st' mem', StOK ρ st' mem' s' ∧ Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', st', mem', rds⟩ buf := by
  cases p with
  | old p => exact pStep_ok ρ E C jds hE hC p pc pc' s s' st mem rds buf hs h
  | seg P =>
    simp only [pStepS] at h
    split at h
    · next hc =>
      simp only [Bool.and_eq_true] at hc
      obtain ⟨s1, h1, h2⟩ := Option.map_eq_some_iff.1 h
      cases h2
      obtain ⟨st', mem', hs', hr⟩ := sRunS_ok ρ E C hC P _ _ st mem hs h1
      refine ⟨st', mem', hs', fun m => ?_⟩
      obtain ⟨m', e⟩ := hr m
      exact ⟨m', P.length, seg4_run E P (seg3OK_sound _ hc.2) pc st mem rds m st' mem' m' buf
        (codeOK_at _ hE.code _ pc hc.1) e⟩
    · cases h
  | jumpiYes =>
    obtain ⟨hst, hmem⟩ := hs
    obtain ⟨S, M⟩ := s
    simp only at hst hmem
    rcases S with _ | ⟨d, _ | ⟨c, S0⟩⟩
    · simp [pStepS] at h
    · simp [pStepS] at h
    simp only [pStepS] at h
    by_cases hc : codeOK pc [0x57] = true
    · rw [if_pos hc] at h
      cases hx : d.val? with
      | none => simp [hx] at h
      | some x =>
        cases hv : c.val? with
        | none => simp [hx, hv] at h
        | some v =>
          simp only [hx, hv] at h
          by_cases hj : x ∈ jds ∧ v ≠ 0
          · rw [if_pos hj] at h
            simp only [Option.some.injEq, Prod.mk.injEq] at h
            obtain ⟨h1, h2⟩ := h
            subst h1 h2
            obtain ⟨y, ys, rfl, hyd, hys⟩ := wordsOK_cons ρ st d _ hst
            obtain ⟨z, zs, rfl, hzc, hzs⟩ := wordsOK_cons ρ ys c S0 hys
            rw [val_eq ρ y x d hyd hx, val_eq ρ z v c hzc hv]
            exact ⟨zs, mem, ⟨hzs, hmem⟩, run_jumpi_yes E pc x v zs mem rds buf (codeOK_byte E jds hE pc _ hc) hj.2
              (hE.jd x hj.1)⟩
          · rw [if_neg hj] at h; cases h
    · rw [if_neg hc] at h; cases h

theorem pRunS_ok (ρ : Nat → Bool) (E : Env3) (C : SCtx) (jds : List Nat) (hE : HCode E jds) (hC : CtxOK ρ E C) :
    ∀ (ps : List PieceS) (pc pc' : Nat) (s s' : SState) (st : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat),
    StOK ρ st mem s → pRunS C jds ps pc s = some (pc', s') →
    ∃ st' mem', StOK ρ st' mem' s' ∧ Run E ⟨pc, st, mem, rds⟩ buf ⟨pc', st', mem', rds⟩ buf
  | [], pc, pc', s, s', st, mem, rds, buf, hs, h => by
    cases h; exact ⟨st, mem, hs, fun m => ⟨m, reach4_refl E _⟩⟩
  | p :: ps, pc, pc', s, s', st, mem, rds, buf, hs, h => by
    obtain ⟨⟨pc1, s1⟩, h1, h2⟩ := Option.bind_eq_some_iff.1 h
    obtain ⟨st1, mem1, hs1, r1⟩ := pStepS_ok ρ E C jds hE hC p pc pc1 s s1 st mem rds buf hs h1
    obtain ⟨st2, mem2, hs2, r2⟩ := pRunS_ok ρ E C jds hE hC ps pc1 pc' s1 s' st1 mem1 rds buf hs1 h2
    exact ⟨st2, mem2, hs2, run_trans r1 r2⟩

end MLDSA.KS.Helper.GS
