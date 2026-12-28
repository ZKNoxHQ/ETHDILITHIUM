/- SPDX-License-Identifier: MIT
   Soundness of the symbolic machine (Sym.lean) against the frame model `FI` (Model.lean).

   `ssim_step`: under a valuation V (VOK) that satisfies the assumptions `asm`, a step of `sstep` is a step
   of `gstep FI V.C`; `ssim_run`: the same for `srun`, with `Reach`. -/
import MLDSA.KS.Deploy.Sym

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

/-- The assumptions hold under V. -/
def AsmOK (V : Val) (asm : List (E × Nat)) : Prop := ∀ p ∈ asm, ev V p.1 = p.2

theorem lookup_ok (V : Val) (asm : List (E × Nat)) (hA : AsmOK V asm) (e : E) (v : Nat)
    (h : asm.lookup e = some v) : ev V e = v := by
  induction asm with
  | nil => cases h
  | cons p t ih =>
    obtain ⟨k, w⟩ := p
    simp only [List.lookup] at h
    by_cases hk : e = k
    · subst hk
      simp only [beq_self_eq_true] at h
      cases h
      exact hA (e, v) (List.mem_cons_self ..)
    · have : (e == k) = false := by simpa using hk
      rw [this] at h
      exact ih (fun q hq => hA q (List.mem_cons_of_mem _ hq)) h

theorem sstackOp_none (V : Val) (o : Nat) (st : List E) (h : sstackOp o st = none) :
    stackOp o (st.map (ev V)) = none := by
  unfold sstackOp at h
  unfold stackOp
  by_cases h1 : 0x80 ≤ o ∧ o ≤ 0x8f
  · rw [if_pos h1] at h ⊢
    rw [List.getElem?_map]
    cases hv : st[o - 0x80]? with
    | none => rfl
    | some v => rw [hv] at h; cases h
  rw [if_neg h1] at h ⊢
  by_cases h2 : 0x90 ≤ o ∧ o ≤ 0x9f
  · rw [if_pos h2] at h ⊢
    rw [swapOp_map, h]; rfl
  rw [if_neg h2] at h ⊢
  by_cases h3 : o = 0x50
  · rw [if_pos h3] at h ⊢
    cases st with
    | nil => rfl
    | cons a t => cases h
  rw [if_neg h3] at h ⊢
  by_cases h4 : o = 0x5b
  · rw [if_pos h4] at h; cases h
  rw [if_neg h4] at h ⊢
  by_cases h5 : isUn o = true
  · rw [if_pos h5] at h ⊢
    cases st with
    | nil => rfl
    | cons a t => cases h
  rw [if_neg h5] at h ⊢
  by_cases h6 : isBin o = true
  · rw [if_pos h6] at h ⊢
    match st, h with
    | [], _ => rfl
    | [_], _ => rfl
    | a :: b :: t, h => cases h
  rw [if_neg h6]

theorem sstore_eq (N : Nat) (ov : List (Nat × List E)) (a : Nat) (v : E) :
    sstore N ov a v = swrite N ov a (sbytes32 v) := by
  unfold sstore
  split
  · next n =>
    split
    · next hc =>
      unfold swrite
      have hl : (sbytes32 (.lit n)).length = 32 := by simp [sbytes32]
      have hall : (sbytes32 (.lit n)).all (fun b => isLit b && decide (litv b < 256)) = true := by
        simp only [sbytes32, List.all_map, List.all_eq_true, List.mem_range, Function.comp, isLit, litv,
          Bool.true_and, decide_eq_true_eq]
        intro k _; exact decide_eq_true (Nat.mod_lt _ (by decide : 0 < 256))
      rw [hl, if_pos (by simp only [Bool.and_eq_true] at hc ⊢; exact ⟨⟨hall, hc.1⟩, hc.2⟩)]
      congr 2
      have : (sbytes32 (.lit n)).map litv = be32 n := by simp [sbytes32, be32, List.map_map, Function.comp, litv]
      rw [this, be32_eq, bytes_ofBE, Nat.mod_mod_of_dvd _ (Nat.dvd_refl _)]
    · rfl
  · rfl

theorem sstore_ok (V : Val) (m : Nat → Nat) (N : Nat) (ov : List (Nat × List E))
    (hm : ∀ x, m x = ev V (sread1 N ov x)) (a : Nat) (v : E) :
    ∀ x, writeMem m a (be32 (ev V v)) x = ev V (sread1 (sstore N ov a v).1 (sstore N ov a v).2 x) := by
  rw [sstore_eq, ← ev_sbytes32]
  exact swrite_ok V m N ov hm a _

theorem scode_ok (V : Val) (p : Nat) : ev V (scode p) = initCode V.helper p := by
  unfold scode initCode
  by_cases h1 : p < initLen
  · rw [if_pos h1, if_pos h1]; rfl
  · rw [if_neg h1, if_neg h1]
    by_cases h2 : p < initLen + 32
    · rw [if_pos h2, if_pos h2]
      show V.helper / 256 ^ (31 - (p - initLen)) % 256 = _
      rw [show 31 - (p - initLen) = initLen + 31 - p by omega]
    · rw [if_neg h2, if_neg h2]; rfl

/-- The frame-side result that a symbolic result stands for (one step). -/
def StepOK (V : Val) (s : St (Nat → Nat)) : SR → Prop
  | .run S' => ∃ s', gstep FI V.C (.run s) = .run s' ∧ SRel V s' S'
  | .ret out => gstep FI V.C (.run s) = .ret (out.map (ev V)) V.md
  | .rev => ∃ o, gstep FI V.C (.run s) = .rev o
  | .fail => True

def CtlOK (V : Val) (s : St (Nat → Nat)) (o : Nat) : SR → Prop
  | .run S' => ∃ s', ctl FI V.C s o = .run s' ∧ SRel V s' S'
  | .ret out => ctl FI V.C s o = .ret (out.map (ev V)) V.md
  | .rev => ∃ out, ctl FI V.C s o = .rev out
  | .fail => True

theorem sctl_ok (V : Val) (hV : VOK V) (asm : List (E × Nat)) (hA : AsmOK V asm) (s : St (Nat → Nat)) (S : SS)
    (hR : SRel V s S) (o : Nat) : CtlOK V s o (sctl asm S o) := by
  obtain ⟨pc, st, mem, made⟩ := s
  obtain ⟨hpc, hst, hmd, hm⟩ := hR
  simp only at hpc hst hmd hm
  subst hpc hst hmd
  obtain ⟨Spc, Sst, N, ov⟩ := S
  simp only at hm
  generalize hr : sctl asm ⟨Spc, Sst, N, ov⟩ o = r
  unfold sctl at hr
  dsimp only at hr
  split at hr
  · -- MLOAD
    rename_i a t
    split at hr
    · next v hv =>
      subst hr
      refine ⟨_, rfl, ⟨rfl, ?_, rfl, hm⟩⟩
      show ofBE (readMem mem a 32) :: _ = _
      rw [sload_ok V hV mem N ov hm a v hv]; rfl
    · subst hr; trivial
  · -- MSTORE
    rename_i a v t
    subst hr
    exact ⟨_, rfl, ⟨rfl, rfl, rfl, sstore_ok V mem N ov hm a v⟩⟩
  · -- MCOPY
    rename_i d a n t
    subst hr
    refine ⟨_, rfl, ⟨rfl, rfl, rfl, ?_⟩⟩
    show ∀ x, writeMem mem d (readMem mem a n) x = _
    rw [sreadL_ok V mem N ov hm]
    exact swrite_ok V mem N ov hm d _
  · -- CODECOPY
    rename_i d a n t
    split at hr
    · next hc =>
      obtain ⟨ha, hn, hcl, ht⟩ := hc
      subst hr ha hn
      refine ⟨_, rfl, ⟨rfl, rfl, rfl, ?_⟩⟩
      show ∀ x, writeMem mem d (codeBytes V.C.code 6548 24438) x = _
      have hl : ∀ i, i < 24438 → nthB 24438 rtNat i < 256 := fun i _ => Nat.mod_lt _ (by decide)
      have e1 : codeBytes V.C.code 6548 24438 =
          ((List.range 24438).map fun i => E.lit (nthB 24438 rtNat i)).map (ev V) := by
        unfold codeBytes
        rw [List.map_map]
        apply List.map_congr_left
        intro i hi
        have hi := List.mem_range.mp hi
        simp only [Function.comp, ev, hV.code, initCode]
        rw [if_pos (by simp only [initLen]; omega), rt_byte i hi]
      have e2 : (putN TOP N d 24438 rtNat, ov) =
          swrite N ov d ((List.range 24438).map fun i => E.lit (nthB 24438 rtNat i)) := by
        unfold swrite
        rw [if_pos]
        · have hof : ofBE (((List.range 24438).map fun i => E.lit (nthB 24438 rtNat i)).map litv) = rtNat := by
            rw [List.map_map]
            have : (litv ∘ fun i => E.lit (nthB 24438 rtNat i)) = nthB 24438 rtNat := rfl
            rw [this, bytes_ofBE]
            exact Nat.mod_eq_of_lt (by decide +kernel)
          rw [hof, List.length_map, List.length_range]
        · simp only [List.length_map, List.length_range, Bool.and_eq_true, decide_eq_true_eq, List.all_eq_true,
            List.mem_map, List.mem_range]
          refine ⟨⟨?_, hcl⟩, ht⟩
          rintro _ ⟨i, hi, rfl⟩
          exact ⟨rfl, hl i hi⟩
      rw [e1]
      have := swrite_ok V mem N ov hm d ((List.range 24438).map fun i => E.lit (nthB 24438 rtNat i))
      rw [← e2] at this
      exact this
    subst hr
    refine ⟨_, rfl, ⟨rfl, rfl, rfl, ?_⟩⟩
    show ∀ x, writeMem mem d (codeBytes V.C.code a n) x = _
    have : codeBytes V.C.code a n = ((List.range n).map fun i => scode (a + i)).map (ev V) := by
      unfold codeBytes
      rw [List.map_map]
      apply List.map_congr_left
      intro i _
      simp only [Function.comp, scode_ok, hV.code]
    rw [this]
    exact swrite_ok V mem N ov hm d _
  · -- JUMP
    rename_i d t
    split at hr
    · next hd =>
      subst hr
      show ∃ s', (if FI.jd V.C.code d then _ else _) = _ ∧ _
      rw [hV.code, show FI.jd (initCode V.helper) d = true from isJD_init V.helper d (List.elem_iff.mp hd), if_pos rfl]
      exact ⟨_, rfl, ⟨rfl, rfl, rfl, hm⟩⟩
    · subst hr; trivial
  · -- JUMPI
    rename_i d c t
    have hcv : ∀ x, (match c with | .lit x => some x | e => asm.lookup e) = some x → ev V c = x := by
      intro x hx
      split at hx
      · cases hx; rfl
      · exact lookup_ok V asm hA _ x hx
    split at hr
    · next h0 =>
      subst hr
      have := hcv 0 h0
      show ∃ s', (if ev V c = 0 then _ else _) = _ ∧ _
      rw [if_pos this]
      exact ⟨_, rfl, ⟨rfl, rfl, rfl, hm⟩⟩
    · next x hne hx =>
      split at hr
      · next hd =>
        subst hr
        have := hcv x hx
        show ∃ s', (if ev V c = 0 then _ else _) = _ ∧ _
        rw [if_neg (by rw [this]; exact hne), hV.code,
          show FI.jd (initCode V.helper) (ev V (E.lit d)) = true from isJD_init V.helper d (List.elem_iff.mp hd)]
        exact ⟨_, rfl, ⟨rfl, rfl, rfl, hm⟩⟩
      · subst hr; trivial
    · subst hr; trivial
  · subst hr; exact ⟨_, rfl, ⟨rfl, rfl, rfl, hm⟩⟩
  · subst hr; exact ⟨_, rfl, ⟨rfl, rfl, rfl, hm⟩⟩
  · subst hr
    refine ⟨_, rfl, ⟨rfl, ?_, rfl, hm⟩⟩
    simp only [List.map_cons, hV.size]; rfl
  · subst hr; exact ⟨_, rfl, ⟨rfl, rfl, rfl, hm⟩⟩
  · -- KECCAK256
    rename_i a n t
    split at hr
    · next hl =>
      subst hr
      refine ⟨_, rfl, ⟨rfl, ?_, rfl, hm⟩⟩
      simp only [List.map_cons]
      congr 1
      show V.C.kec (readMem mem a n) = V.C.kec _
      rw [sreadL_ok V mem N ov hm]
      congr 1
      apply List.map_congr_left
      intro b hb
      have := List.all_eq_true.mp hl b hb
      cases b <;> simp_all [isLit, litv, ev]
    · subst hr; trivial
  · -- RETURN
    rename_i a n tl
    subst hr
    show (if true = true then Res.ret (readMem mem a n) V.md else .fail) = _
    rw [if_pos rfl, sreadL_ok V mem N ov hm]
  · subst hr; exact ⟨_, rfl⟩
  · subst hr; trivial

theorem ssim_step (V : Val) (hV : VOK V) (asm : List (E × Nat)) (hA : AsmOK V asm) (s : St (Nat → Nat)) (S : SS)
    (hR : SRel V s S) : StepOK V s (sstep asm S) := by
  obtain ⟨pc, st, mem, made⟩ := s
  obtain ⟨hpc, hst, hmd, hm⟩ := hR
  simp only at hpc hst hmd hm
  subst hpc hst hmd
  obtain ⟨Spc, Sst, N, ov⟩ := S
  simp only at hm
  unfold sstep
  dsimp only
  split
  · next hpc =>
    have hcode : V.C.code Spc = initByte Spc := by rw [hV.code]; simp [initCode, hpc]
    have hg : gstep FI V.C (.run ⟨Spc, Sst.map (ev V), mem, V.md⟩) =
        gbody FI V.C ⟨Spc, Sst.map (ev V), mem, V.md⟩ (initByte Spc) := by
      show (if true = true then gbody FI V.C _ (V.C.code Spc) else .fail) = _
      rw [if_pos rfl, hcode]
    split
    · next hpush =>
      split
      · next hb =>
        refine ⟨⟨Spc + 1 + (initByte Spc - 0x5f), wordN (initByte Spc - 0x5f) V.C.code (Spc + 1) :: Sst.map (ev V),
          mem, V.md⟩, ?_, ⟨rfl, ?_, rfl, hm⟩⟩
        · show gstep FI V.C _ = _
          rw [hg]
          unfold gbody
          rw [if_pos hpush]
          rfl
        · simp only [List.map_cons]
          congr 1
          show wordN _ V.C.code _ = wordN _ initK _
          apply wordN_congr
          intro i hi
          rw [hV.code]
          simp only [initK, initCode]
          rw [if_pos (by omega), if_pos (by omega)]
      · trivial
    · next hpush =>
      split
      · next st' hst =>
        refine ⟨⟨Spc + 1, st'.map (ev V), mem, V.md⟩, ?_, ⟨rfl, rfl, rfl, hm⟩⟩
        show gstep FI V.C _ = _
        rw [hg]
        unfold gbody
        rw [if_neg hpush]
        dsimp only
        rw [sstackOp_ok V _ _ _ hst]
      · next hst =>
        have hg' : gstep FI V.C (.run ⟨Spc, Sst.map (ev V), mem, V.md⟩) =
            ctl FI V.C ⟨Spc, Sst.map (ev V), mem, V.md⟩ (initByte Spc) := by
          rw [hg]
          unfold gbody
          rw [if_neg (by assumption)]
          dsimp only
          rw [sstackOp_none V _ _ hst]
        have hc := sctl_ok V hV asm hA ⟨Spc, Sst.map (ev V), mem, V.md⟩ ⟨Spc, Sst, N, ov⟩ ⟨rfl, rfl, rfl, hm⟩
          (initByte Spc)
        revert hc
        cases sctl asm ⟨Spc, Sst, N, ov⟩ (initByte Spc) with
        | run S' => intro hc; simpa only [StepOK, CtlOK, hg'] using hc
        | ret out => intro hc; simpa only [StepOK, CtlOK, hg'] using hc
        | rev => intro hc; simpa only [StepOK, CtlOK, hg'] using hc
        | fail => intro _; trivial
  · trivial

/-! Runs. -/

def SimR (V : Val) (s : St (Nat → Nat)) : SR → Prop
  | .run S' => ∃ s', Reach FI V.C (.run s) (.run s') ∧ SRel V s' S'
  | .ret out => Reach FI V.C (.run s) (.ret (out.map (ev V)) V.md)
  | .rev => ∃ o, Reach FI V.C (.run s) (.rev o)
  | .fail => True

theorem srun_halt (asm : List (E × Nat)) (n : Nat) (r : SR) (h : ∀ S, r ≠ .run S) : srun asm n r = r := by
  cases n with
  | zero => rfl
  | succ n => cases r with
    | run S => exact absurd rfl (h S)
    | _ => rfl

theorem ssim_run (V : Val) (hV : VOK V) (asm : List (E × Nat)) (hA : AsmOK V asm) (n : Nat) :
    ∀ (s : St (Nat → Nat)) (S : SS), SRel V s S → SimR V s (srun asm n (.run S)) := by
  induction n with
  | zero => intro s S hR; exact ⟨s, reach_refl _ _ _, hR⟩
  | succ n ih =>
    intro s S hR
    have hs := ssim_step V hV asm hA s S hR
    show SimR V s (srun asm n (sstep asm S))
    revert hs
    cases sstep asm S with
    | run S' =>
      intro ⟨s', hg, hR'⟩
      have := ih s' S' hR'
      revert this
      cases srun asm n (.run S') with
      | run S'' => intro ⟨s'', hr, h''⟩; exact ⟨s'', reach_trans (reach_step hg) hr, h''⟩
      | ret out => intro hr; exact reach_trans (reach_step hg) hr
      | rev => intro ⟨o, hr⟩; exact ⟨o, reach_trans (reach_step hg) hr⟩
      | fail => intro _; trivial
    | ret out =>
      intro hg
      rw [srun_halt asm n _ (fun _ h => by cases h)]
      exact reach_step hg
    | rev =>
      intro ⟨o, hg⟩
      rw [srun_halt asm n _ (fun _ h => by cases h)]
      exact ⟨o, reach_step hg⟩
    | fail =>
      intro _
      rw [srun_halt asm n _ (fun _ h => by cases h)]
      trivial

end MLDSA.KS.Deploy

namespace MLDSA.KS.Deploy

theorem srun_chain {asm : List (E × Nat)} {a b : Nat} {S1 S2 : SS} {r : SR} (h1 : srun asm a (.run S1) = .run S2)
    (h2 : srun asm b (.run S2) = r) : srun asm (a + b) (.run S1) = r := by
  induction a generalizing S1 with
  | zero => cases h1; rw [Nat.zero_add]; exact h2
  | succ a ih =>
    rw [Nat.add_right_comm]
    show srun asm (a + b) (sstep asm S1) = r
    have h1' : srun asm a (sstep asm S1) = .run S2 := h1
    cases hs : sstep asm S1 with
    | run S' => rw [hs] at h1'; exact ih h1'
    | ret o => rw [hs, srun_halt asm a _ (fun _ h => by cases h)] at h1'; cases h1'
    | rev => rw [hs, srun_halt asm a _ (fun _ h => by cases h)] at h1'; cases h1'
    | fail => rw [hs, srun_halt asm a _ (fun _ h => by cases h)] at h1'; cases h1'

end MLDSA.KS.Deploy
