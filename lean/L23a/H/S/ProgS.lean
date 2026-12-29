/- SPDX-License-Identifier: MIT
   L23a port (tools/l23a_port.py) of MLDSA/KS/Helper/S/ProgS.lean to the helper V20.
   L2b: the symbolic execution of Prog.lean with two more instructions, for the sponge path of the
   helper: CALLDATACOPY with constant arguments inside a straight segment (the copied cells come from
   the calldata words of the context), and JUMPI taken on a constant nonzero condition. -/
import L23a.H.Prog

set_option autoImplicit false

namespace MLDSA.KS.Helper.V
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4

/-- The cells of n bytes of calldata from `off`, placed at memory byte d. -/
def copyR (C : SCtx) : Nat → Nat → Nat → Option (List Seg)
  | _, _, 0 => some []
  | d, off, k + 1 => (C.cdW off).bind fun w => (copyR C (d + 1) (off + 1) k).map fun r => rotW ((8 * d) % 64) (takeS 8 w) ++ r

theorem wbit_cd (cd : Nat → UInt8) (a t : Nat) (ht : t < 8) : wbit (cdword cd a) t = (cd a).toNat.testBit (7 - t) := by
  unfold cdword
  rw [wbit_wordAt _ (fun x => UInt8.toNat_lt _) a t (by omega)]
  unfold bitM
  rw [show (8 * a + t) / 8 = a by omega, show (8 * a + t) % 8 = t by omega]

theorem copyR_ok (ρ : Nat → Bool) (E : Env3) (C : SCtx) (hC : CtxOK ρ E C) (bit : Nat → Bool) :
    ∀ (n d off : Nat) (R : List Seg), copyR C d off n = some R →
      (∀ i t, i < n → t < 8 → bit (8 * (d + i) + t) = (E.toEnv.cd (off + i)).toNat.testBit (7 - t)) →
      SegsOK ρ bit (8 * d) R ∧ wlen R = 8 * n
  | 0, d, off, R, h, _ => by cases h; exact ⟨trivial, rfl⟩
  | k + 1, d, off, R, h, hb => by
    simp only [copyR] at h
    obtain ⟨w, hw, h2⟩ := Option.bind_eq_some_iff.1 h
    obtain ⟨r, hr, rfl⟩ := Option.map_eq_some_iff.1 h2
    have hW := hC.2 off w hw
    obtain ⟨t1, t2⟩ := takeS_ok ρ _ w 8 0 hW.2.2
    rw [hW.2.1] at t2
    obtain ⟨r1, r2⟩ := rotW_ok ρ (wbit (cdword E.toEnv.cd off)) bit ((8 * d) % 64) (takeS 8 w) 0 (8 * d) (by omega)
      (fun i hi => by
        rw [t2] at hi
        have := hb 0 i (by omega) (by simp at hi; omega)
        rw [Nat.add_zero, Nat.add_zero] at this
        rw [this, Nat.zero_add, wbit_cd _ _ _ (by simp at hi; omega)]) t1
    obtain ⟨i1, i2⟩ := copyR_ok ρ E C hC bit k (d + 1) (off + 1) r hr (fun i t hi ht => by
      have := hb (i + 1) t (by omega) ht
      rw [show d + (i + 1) = d + 1 + i by omega, show off + (i + 1) = off + 1 + i by omega] at this
      exact this)
    refine ⟨(segsOK_append ρ bit _ _ _).2 ⟨r1, ?_⟩, ?_⟩
    · rw [r2, t2]; simp only [Nat.min_def, if_pos (show 8 ≤ 256 by decide)]
      rw [show 8 * d + 8 = 8 * (d + 1) by omega]; exact i1
    · rw [wlen_append, r2, t2, i2]; simp; omega

def storeCD (C : SCtx) (ms : List Seg) (d off n : Nat) : Option (List Seg) :=
  if 8 * d + 8 * n ≤ wlen ms then
    (copyR C d off n).map fun R => mergeS (takeS (8 * d) ms ++ R ++ dropS (8 * d + 8 * n) ms)
  else none

theorem bitM_writeMem (mem : Nat → Nat) (d : Nat) (L : List Nat) (P : Nat) :
    bitM (writeMem mem d L) P = if 8 * d ≤ P ∧ P < 8 * d + 8 * L.length then (L.getD (P / 8 - d) 0).testBit (7 - P % 8)
      else bitM mem P := by
  unfold bitM writeMem
  by_cases h : 8 * d ≤ P ∧ P < 8 * d + 8 * L.length
  · rw [if_pos (by omega), if_pos h]
  · rw [if_neg (by omega), if_neg h]

theorem writeMem_lt (mem : Nat → Nat) (hm : ∀ a, mem a < 256) (d : Nat) (L : List Nat) (hL : ∀ v ∈ L, v < 256)
    (x : Nat) : writeMem mem d L x < 256 := by
  unfold writeMem
  split
  · rw [List.getD_eq_getElem?_getD]
    cases h : L[x - d]? with
    | none => simp
    | some v => simpa using hL v (List.mem_of_getElem? h)
  · exact hm x

theorem storeCD_ok (ρ : Nat → Bool) (E : Env3) (C : SCtx) (hC : CtxOK ρ E C) (mem : Nat → Nat) (ms : List Seg)
    (hm : MemOK ρ mem ms) (d off n : Nat) (ms' : List Seg) (h : storeCD C ms d off n = some ms') :
    MemOK ρ (writeMem mem d ((List.range n).map fun i => (E.toEnv.cd (off + i)).toNat)) ms' := by
  unfold storeCD at h
  split at h
  · next hl =>
    obtain ⟨R, hR, rfl⟩ := Option.map_eq_some_iff.1 h
    generalize hLd : (List.range n).map (fun i => (E.toEnv.cd (off + i)).toNat) = L
    have hL : L.length = n := by rw [← hLd]; simp
    have hLv : ∀ v ∈ L, v < 256 := by
      rw [← hLd]; intro v hv
      obtain ⟨i, _, rfl⟩ := List.mem_map.1 hv
      exact UInt8.toNat_lt _
    have hb := fun P => bitM_writeMem mem d L P
    rw [hL] at hb
    obtain ⟨t1, t2⟩ := takeS_ok ρ _ ms (8 * d) 0 hm.2
    rw [Nat.min_eq_left (by omega)] at t2
    obtain ⟨d1, _⟩ := dropS_ok ρ _ ms (8 * d + 8 * n) 0 hm.2 hl
    obtain ⟨c1, c2⟩ := copyR_ok ρ E C hC (bitM (writeMem mem d L)) n d off R hR (fun i t hi ht => by
      rw [hb, if_pos (by omega), show (8 * (d + i) + t) / 8 - d = i by omega, show (8 * (d + i) + t) % 8 = t by omega,
        ← hLd]
      simp [hi])
    have g1 : SegsOK ρ (bitM (writeMem mem d L)) 0 (takeS (8 * d) ms) :=
      segsOK_congr ρ _ _ _ 0 (fun i hi => by rw [t2] at hi; rw [hb, if_neg (by omega)]) t1
    have g3 : SegsOK ρ (bitM (writeMem mem d L)) (0 + wlen (takeS (8 * d) ms ++ R)) (dropS (8 * d + 8 * n) ms) := by
      rw [wlen_append, t2, c2, show 0 + (8 * d + 8 * n) = 0 + (8 * d + 8 * n) from rfl]
      exact segsOK_congr ρ _ _ _ _ (fun i hi => by rw [hb, if_neg (by omega)]) d1
    have g2 : SegsOK ρ (bitM (writeMem mem d L)) (0 + wlen (takeS (8 * d) ms)) R := by rw [t2, Nat.zero_add]; exact c1
    have ha := (segsOK_append ρ _ _ _ 0).mpr ⟨(segsOK_append ρ _ _ _ 0).mpr ⟨g1, g2⟩, g3⟩
    exact ⟨writeMem_lt mem hm.1 d L hLv, (mergeS_ok ρ _ _ 0 ha).1⟩
  · cases h

/-- CALLDATACOPY with constant arguments. -/
def cdcopyS (C : SCtx) (s : SState) : Option SState :=
  match s.stack with
  | a :: b :: c :: st =>
    match a.val?, b.val?, c.val? with
    | some d, some off, some n => (storeCD C s.mem d off n).map fun m => ⟨st, m⟩
    | _, _, _ => none
  | _ => none

/-- One instruction, with CALLDATACOPY. -/
def sStepS (C : SCtx) (s : SState) (op : Op) : Option SState :=
  if op = .other 0x37 then cdcopyS C s else sStep C s op

def sRunS (C : SCtx) : List Op → SState → Option SState
  | [], s => some s
  | op :: P, s => (sStepS C s op).bind (sRunS C P)

theorem sStepS_ok (ρ : Nat → Bool) (E : Env3) (C : SCtx) (hC : CtxOK ρ E C) (op : Op) (s s' : SState)
    (st : List Nat) (mem : Nat → Nat) (hs : StOK ρ st mem s) (h : sStepS C s op = some s') :
    ∃ st' mem', StOK ρ st' mem' s' ∧ ∀ m, ∃ m', step1 E (.running ⟨st, mem⟩, m) op = (.running ⟨st', mem'⟩, m') := by
  unfold sStepS at h
  split at h
  · next hop =>
    subst hop
    obtain ⟨hst, hmem⟩ := hs
    obtain ⟨S, M⟩ := s
    simp only at hst hmem
    rcases S with _ | ⟨a, _ | ⟨b, _ | ⟨c, S0⟩⟩⟩
    · simp [cdcopyS] at h
    · simp [cdcopyS] at h
    · simp [cdcopyS] at h
    simp only [cdcopyS] at h
    cases hd : a.val? with
    | none => simp [hd] at h
    | some d =>
      cases hoff : b.val? with
      | none => simp [hd, hoff] at h
      | some off =>
        cases hn : c.val? with
        | none => simp [hd, hoff, hn] at h
        | some n =>
          simp only [hd, hoff, hn] at h
          obtain ⟨ms', hms, rfl⟩ := Option.map_eq_some_iff.1 h
          obtain ⟨x, xs, rfl, hxa, hxs⟩ := wordsOK_cons ρ st a _ hst
          obtain ⟨y, ys, rfl, hyb, hys⟩ := wordsOK_cons ρ xs b _ hxs
          obtain ⟨z, zs, rfl, hzc, hzs⟩ := wordsOK_cons ρ ys c _ hys
          rw [val_eq ρ x d a hxa hd, val_eq ρ y off b hyb hoff, val_eq ρ z n c hzc hn]
          exact ⟨zs, _, ⟨hzs, storeCD_ok ρ E C hC mem _ hmem d off n ms' hms⟩, fun m => ⟨_, rfl⟩⟩
  · exact sStep_ok ρ E C hC op s s' st mem hs h

theorem sRunS_ok (ρ : Nat → Bool) (E : Env3) (C : SCtx) (hC : CtxOK ρ E C) :
    ∀ (P : List Op) (s s' : SState) (st : List Nat) (mem : Nat → Nat), StOK ρ st mem s → sRunS C P s = some s' →
    ∃ st' mem', StOK ρ st' mem' s' ∧ ∀ m, ∃ m', run1 E P (.running ⟨st, mem⟩, m) = (.running ⟨st', mem'⟩, m')
  | [], s, s', st, mem, hs, h => by
    cases h; exact ⟨st, mem, hs, fun m => ⟨m, rfl⟩⟩
  | op :: P, s, s', st, mem, hs, h => by
    obtain ⟨s1, h1, h2⟩ := Option.bind_eq_some_iff.1 h
    obtain ⟨st1, mem1, hs1, hr1⟩ := sStepS_ok ρ E C hC op s s1 st mem hs h1
    obtain ⟨st2, mem2, hs2, hr2⟩ := sRunS_ok ρ E C hC P s1 s' st1 mem1 hs1 h2
    refine ⟨st2, mem2, hs2, fun m => ?_⟩
    obtain ⟨m1, e1⟩ := hr1 m
    obtain ⟨m2, e2⟩ := hr2 m1
    exact ⟨m2, by simp only [run1, List.foldl_cons]; rw [e1]; exact e2⟩

/-! Pieces. -/

inductive PieceS where
  | old (p : Piece)
  | seg (P : List Op)
  | jumpiYes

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

end MLDSA.KS.Helper.V
