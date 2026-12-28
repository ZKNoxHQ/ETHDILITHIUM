/- SPDX-License-Identifier: MIT
   L14b: the symbolic machine of MLDSA/KS/Deploy/Sym.lean for the creation frame of DFQ87X2, and its
   soundness (port of Sym.lean/SymSound.lean): the terms, the symbolic memory and their lemmas are those of
   MLDSA.KS.Deploy; the code (`scode87`), the CODECOPY of the runtime image, the jump destinations, CODESIZE
   and the valuation (`VOK87`) are those of the init code of DFQ87X2 (Image87.lean).

   `ssim87_step`, `ssim87_run`: under a valuation V of the unknowns that satisfies the assumptions, a step
   (a run) of the symbolic machine is a step (a run) of the frame model `FI` with code `initCode V.helper`. -/
import L14b.Init87
import MLDSA.KS.Deploy.SymSound

set_option autoImplicit false
set_option linter.deprecated false

namespace L14b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy hiding initCode initLen initByte initK ctorJD rtNat imgLit imgLen imgNat initT isJD_init rt_byte ctorJD_ok ctorJD_le

/-- The runtime image, as bytes of the symbolic memory. -/
def rtSeg : List E := rtBytes.map .lit

/-- The code of the frame: the init code, then the 32 bytes of the argument. -/
def scode87 (p : Nat) : E :=
  if p < initLen then .lit (initByte p) else if p < initLen + 32 then .byte (p - initLen) .arg else .lit 0


def sctl87 (asm : List (E × Nat)) (S : SS) (o : Nat) : SR :=
  match o, S.st with
  | 0x51, .lit a :: t =>
    match sload S.N S.ov a with
    | some v => .run ⟨S.pc + 1, v :: t, S.N, S.ov⟩
    | none => .fail
  | 0x52, .lit a :: v :: t =>
    let m := sstore S.N S.ov a v
    .run ⟨S.pc + 1, t, m.1, m.2⟩
  | 0x5e, .lit d :: .lit a :: .lit n :: t =>
    let m := swrite S.N S.ov d (sreadL S.N S.ov a n)
    .run ⟨S.pc + 1, t, m.1, m.2⟩
  | 0x39, .lit d :: .lit a :: .lit n :: t =>
    if a = 6145 ∧ n = 24464 ∧ TOP < d + n then
      .run ⟨S.pc + 1, t, S.N, (d, rtSeg) :: S.ov⟩
    else
      let m := swrite S.N S.ov d ((List.range n).map fun i => scode87 (a + i))
      .run ⟨S.pc + 1, t, m.1, m.2⟩
  | 0x56, .lit d :: t => if ctorJD.contains d then .run ⟨d, t, S.N, S.ov⟩ else .fail
  | 0x57, .lit d :: c :: t =>
    let cv := match c with
      | .lit x => some x
      | e => asm.lookup e
    match cv with
    | some 0 => .run ⟨S.pc + 1, t, S.N, S.ov⟩
    | some _ => if ctorJD.contains d then .run ⟨d, t, S.N, S.ov⟩ else .fail
    | none => .fail
  | 0x30, t => .run ⟨S.pc + 1, .self :: t, S.N, S.ov⟩
  | 0x34, t => .run ⟨S.pc + 1, .value :: t, S.N, S.ov⟩
  | 0x38, t => .run ⟨S.pc + 1, .lit (initLen + 32) :: t, S.N, S.ov⟩
  | 0x3f, a :: t => .run ⟨S.pc + 1, .xh a :: t, S.N, S.ov⟩
  | 0x20, .lit a :: .lit n :: t =>
    let bs := sreadL S.N S.ov a n
    if bs.all isLit then .run ⟨S.pc + 1, .kl (bs.map litv) :: t, S.N, S.ov⟩ else .fail
  | 0xf3, .lit a :: .lit n :: _ => .ret (sreadL S.N S.ov a n)
  | 0xfd, .lit _ :: .lit _ :: _ => .rev
  | _, _ => .fail

def sstep87 (asm : List (E × Nat)) (S : SS) : SR :=
  if S.pc < initLen then
    let o := initByte S.pc
    if 0x5f ≤ o ∧ o ≤ 0x7f then
      if S.pc + 1 + (o - 0x5f) ≤ initLen then
        .run ⟨S.pc + 1 + (o - 0x5f), .lit (wordN (o - 0x5f) initK (S.pc + 1)) :: S.st, S.N, S.ov⟩
      else .fail
    else match sstackOp o S.st with
      | some st => .run ⟨S.pc + 1, st, S.N, S.ov⟩
      | none => sctl87 asm S o
  else .fail

def srun87 (asm : List (E × Nat)) : Nat → SR → SR
  | 0, r => r
  | n + 1, .run S => srun87 asm n (sstep87 asm S)
  | _ + 1, r => r


/-- The valuation: the frame runs the init code with argument V.helper; the unknowns are words. -/
structure VOK87 (V : Val) : Prop where
  code : V.C.code = initCode V.helper
  size : V.C.size = initLen + 32
  helper : V.helper < 2 ^ 256
  self : V.C.self < 2 ^ 256
  value : V.C.value < 2 ^ 256
  vars : ∀ i, V.vars i < 2 ^ 256
  codehash : ∀ a, V.C.codehash a < 2 ^ 256
  kec : ∀ l, V.C.kec l < 2 ^ 256

theorem atom87_lt (V : Val) (hV : VOK87 V) (e : E) (h : isAtom e = true) : ev V e < 2 ^ 256 := by
  cases e with
  | arg => exact hV.helper
  | self => exact hV.self
  | value => exact hV.value
  | var i => exact hV.vars i
  | xh e =>
    show hashOf _ _ _ < _
    unfold hashOf
    split
    · exact hV.kec _
    · exact hV.codehash _
  | kl bs => exact hV.kec bs
  | _ => simp [isAtom] at h


theorem sload87_ok (V : Val) (hV : VOK87 V) (m : Nat → Nat) (N : Nat) (ov : List (Nat × List E))
    (hm : ∀ x, m x = ev V (sread1 N ov x)) (a : Nat) (v : E) (h : sload N ov a = some v) :
    ofBE (readMem m a 32) = ev V v := by
  rw [sreadL_ok V m N ov hm]
  unfold sload at h
  split at h
  · next hc =>
    cases h
    simp only [Bool.and_eq_true, decide_eq_true_eq] at hc
    unfold sreadL
    rw [if_pos (by simp [hc.1, hc.2])]
    rw [List.map_map]
    have : (ev V ∘ fun i => E.lit (nthB 32 (segN TOP N a 32) i)) = nthB 32 (segN TOP N a 32) := rfl
    rw [this, bytes_ofBE]
    unfold segN
    exact Nat.mod_mod_of_dvd _ (Nat.dvd_refl _)
  · unfold combine at h
    split at h
    · next hl =>
      cases h
      show _ = ofBE _
      congr 1
      apply List.map_congr_left
      intro b hb
      have := List.all_eq_true.mp hl b hb
      cases b <;> simp_all [isLit, litv, ev]
    · split at h
      · next e _ =>
        split at h
        · next hc =>
          cases h
          simp only [Bool.and_eq_true, beq_iff_eq] at hc
          rw [hc.2, ev_sbytes32, be32_eq, bytes_ofBE, Nat.mod_mod_of_dvd _ (Nat.dvd_refl _)]
          exact Nat.mod_eq_of_lt (atom87_lt V hV v hc.1)
        · cases h
      · cases h


theorem scode87_ok (V : Val) (p : Nat) : ev V (scode87 p) = initCode V.helper p := by
  unfold scode87 initCode
  by_cases h1 : p < initLen
  · rw [if_pos h1, if_pos h1]; rfl
  · rw [if_neg h1, if_neg h1]
    by_cases h2 : p < initLen + 32
    · rw [if_pos h2, if_pos h2]
      show V.helper / 256 ^ (31 - (p - initLen)) % 256 = _
      rw [show 31 - (p - initLen) = initLen + 31 - p by omega]
    · rw [if_neg h2, if_neg h2]; rfl

theorem sctl87_ok (V : Val) (hV : VOK87 V) (asm : List (E × Nat)) (hA : AsmOK V asm) (s : St (Nat → Nat)) (S : SS)
    (hR : SRel V s S) (o : Nat) : CtlOK V s o (sctl87 asm S o) := by
  obtain ⟨pc, st, mem, made⟩ := s
  obtain ⟨hpc, hst, hmd, hm⟩ := hR
  simp only at hpc hst hmd hm
  subst hpc hst hmd
  obtain ⟨Spc, Sst, N, ov⟩ := S
  simp only at hm
  generalize hr : sctl87 asm ⟨Spc, Sst, N, ov⟩ o = r
  unfold sctl87 at hr
  dsimp only at hr
  split at hr
  · -- MLOAD
    rename_i a t
    split at hr
    · next v hv =>
      subst hr
      refine ⟨_, rfl, ⟨rfl, ?_, rfl, hm⟩⟩
      show ofBE (readMem mem a 32) :: _ = _
      rw [sload87_ok V hV mem N ov hm a v hv]; rfl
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
      obtain ⟨ha, hn, ht⟩ := hc
      subst hr ha hn
      refine ⟨_, rfl, ⟨rfl, rfl, rfl, ?_⟩⟩
      show ∀ x, writeMem mem d (codeBytes V.C.code 6145 24464) x = _
      have e1 : codeBytes V.C.code 6145 24464 = rtSeg.map (ev V) := by
        unfold codeBytes rtSeg
        rw [rtBytes_eq, List.map_map, List.map_map]
        apply List.map_congr_left
        intro i hi
        have hi := List.mem_range.mp hi
        simp only [Function.comp, ev, hV.code, initCode]
        rw [if_pos (by simp only [initLen]; omega)]
      have hlen : rtSeg.length = 24464 := by
        unfold rtSeg; rw [List.length_map, rtBytes_eq, List.length_map, List.length_range]
      have e2 : (N, (d, rtSeg) :: ov) = swrite N ov d rtSeg := by
        unfold swrite
        rw [if_neg]
        simp only [Bool.and_eq_true, decide_eq_true_eq, not_and, hlen]
        intro _ _; omega
      rw [e1]
      have := swrite_ok V mem N ov hm d rtSeg
      rw [← e2] at this
      exact this
    subst hr
    refine ⟨_, rfl, ⟨rfl, rfl, rfl, ?_⟩⟩
    show ∀ x, writeMem mem d (codeBytes V.C.code a n) x = _
    have : codeBytes V.C.code a n = ((List.range n).map fun i => scode87 (a + i)).map (ev V) := by
      unfold codeBytes
      rw [List.map_map]
      apply List.map_congr_left
      intro i _
      simp only [Function.comp, scode87_ok, hV.code]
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

theorem ssim87_step (V : Val) (hV : VOK87 V) (asm : List (E × Nat)) (hA : AsmOK V asm) (s : St (Nat → Nat)) (S : SS)
    (hR : SRel V s S) : StepOK V s (sstep87 asm S) := by
  obtain ⟨pc, st, mem, made⟩ := s
  obtain ⟨hpc, hst, hmd, hm⟩ := hR
  simp only at hpc hst hmd hm
  subst hpc hst hmd
  obtain ⟨Spc, Sst, N, ov⟩ := S
  simp only at hm
  unfold sstep87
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
        have hc := sctl87_ok V hV asm hA ⟨Spc, Sst.map (ev V), mem, V.md⟩ ⟨Spc, Sst, N, ov⟩ ⟨rfl, rfl, rfl, hm⟩
          (initByte Spc)
        revert hc
        cases sctl87 asm ⟨Spc, Sst, N, ov⟩ (initByte Spc) with
        | run S' => intro hc; simpa only [StepOK, CtlOK, hg'] using hc
        | ret out => intro hc; simpa only [StepOK, CtlOK, hg'] using hc
        | rev => intro hc; simpa only [StepOK, CtlOK, hg'] using hc
        | fail => intro _; trivial
  · trivial

/-! Runs. -/

theorem srun87_halt (asm : List (E × Nat)) (n : Nat) (r : SR) (h : ∀ S, r ≠ .run S) : srun87 asm n r = r := by
  cases n with
  | zero => rfl
  | succ n => cases r with
    | run S => exact absurd rfl (h S)
    | _ => rfl

theorem ssim87_run (V : Val) (hV : VOK87 V) (asm : List (E × Nat)) (hA : AsmOK V asm) (n : Nat) :
    ∀ (s : St (Nat → Nat)) (S : SS), SRel V s S → SimR V s (srun87 asm n (.run S)) := by
  induction n with
  | zero => intro s S hR; exact ⟨s, reach_refl _ _ _, hR⟩
  | succ n ih =>
    intro s S hR
    have hs := ssim87_step V hV asm hA s S hR
    show SimR V s (srun87 asm n (sstep87 asm S))
    revert hs
    cases sstep87 asm S with
    | run S' =>
      intro ⟨s', hg, hR'⟩
      have := ih s' S' hR'
      revert this
      cases srun87 asm n (.run S') with
      | run S'' => intro ⟨s'', hr, h''⟩; exact ⟨s'', reach_trans (reach_step hg) hr, h''⟩
      | ret out => intro hr; exact reach_trans (reach_step hg) hr
      | rev => intro ⟨o, hr⟩; exact ⟨o, reach_trans (reach_step hg) hr⟩
      | fail => intro _; trivial
    | ret out =>
      intro hg
      rw [srun87_halt asm n _ (fun _ h => by cases h)]
      exact reach_step hg
    | rev =>
      intro ⟨o, hg⟩
      rw [srun87_halt asm n _ (fun _ h => by cases h)]
      exact ⟨o, reach_step hg⟩
    | fail =>
      intro _
      rw [srun87_halt asm n _ (fun _ h => by cases h)]
      trivial


theorem srun87_chain {asm : List (E × Nat)} {a b : Nat} {S1 S2 : SS} {r : SR} (h1 : srun87 asm a (.run S1) = .run S2)
    (h2 : srun87 asm b (.run S2) = r) : srun87 asm (a + b) (.run S1) = r := by
  induction a generalizing S1 with
  | zero => cases h1; rw [Nat.zero_add]; exact h2
  | succ a ih =>
    rw [Nat.add_right_comm]
    show srun87 asm (a + b) (sstep87 asm S1) = r
    have h1' : srun87 asm a (sstep87 asm S1) = .run S2 := h1
    cases hs : sstep87 asm S1 with
    | run S' => rw [hs] at h1'; exact ih h1'
    | ret o => rw [hs, srun87_halt asm a _ (fun _ h => by cases h)] at h1'; cases h1'
    | rev => rw [hs, srun87_halt asm a _ (fun _ h => by cases h)] at h1'; cases h1'
    | fail => rw [hs, srun87_halt asm a _ (fun _ h => by cases h)] at h1'; cases h1'


end L14b
