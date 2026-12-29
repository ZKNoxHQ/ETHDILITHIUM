/- SPDX-License-Identifier: MIT
   Derived from L18a/G3.lean, with the addresses moved by 91.
   DFQ87G3H called with the selector 0xface6501: the four self-call paths of its forward kernel from
   byte 0 of the runtime (Evm3).

   `Disp87G`: the dispatch of DFQ87G3H (the bytes of DFQ65G3's `Dec.DispG`, with the
   kernel label 35869 in the selector test). `Kern87G3`: runtime [35869, 50906) holds `kern87G3`
   (the JUMPDEST 35869, then deep/generated/forward87.hex linked at 35870; H4/Rt87G.lean checks them
   against the runtime of DFQ87G3H) and the JUMPDESTs `jd87G3` that the paths jump to are jump destinations.

   fwd87g3_resp / _draw / _raw / _hints / _hints_noble: the statements of `L5g.dfq87x2_response`,
   `L5g.dfq87x2_draw`, `L5g.dfq87x2_raw`, `L5i.dfq87x2_hints` and `L5i.dfq87x2_hints_noble` for
   DFQ87G3H. -/
import L18a.G3Paths
import H4.K87G3Data
import H4.K87G3Kern
import L5i.Hint87Spec

set_option autoImplicit false

namespace MLDSA.KS.H4.G87
open MLDSA.KS.L18a (G3Code87 deep87_response deep87_draw deep87_raw to_hints87)
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd MLDSA.KS.Dec MLDSA.KS.Q MLDSA.KS.Deep
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.KS.L5g (ZRange87 DrawOK87 drawC87 codeAt_dropTake87)

/-! The dispatch. -/

/-- At 0: the address of the contract against ADDRESS, PUSH2 893, then JUMPI. -/
def dispH (a : Nat) : List Op := [.push 32 a, .dup 1, .other 0x30, .other 0x14, .push 2 893]

theorem dispH_run (E : Env3) (a : Nat) (mem : Nat → Nat) :
    run1 E (dispH a) (.running ⟨[], mem⟩, 0) = (.running ⟨[893, if E.self = a then 1 else 0, a], mem⟩, 0) := rfl

theorem dispH_len (a : Nat) : (assemble (dispH a)).length = 39 := by
  simp [dispH, assemble, enc, be_length]

theorem dispH_ok (a : Nat) (ha : a < 2^256) : ∀ op ∈ dispH a, Plain3 op := by
  intro op hop
  simp only [dispH, List.mem_cons, List.mem_nil_iff, or_false] at hop
  rcases hop with rfl | rfl | rfl | rfl | rfl
  · exact Or.inl ⟨⟨by decide, by rw [show (256 : Nat)^32 = 2^256 by decide]; exact ha⟩, rfl⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩
  · exact Or.inr ⟨0x30, rfl, by decide⟩
  · exact Or.inr ⟨0x14, rfl, by decide⟩
  · exact Or.inl ⟨⟨by decide, by decide⟩, rfl⟩

/-- At 894: the selector, kept on the stack, against 0xface6501, PUSH2 35869, then JUMPI. -/
def selG87 : List Op :=
  [.push 0 0, .cdl, .push 1 224, .shr, .dup 1, .push 4 0xface6501, .other 0x14, .push 2 35869]

/-- The dispatch code of DFQ87G3H in a call frame at address `E.self`. -/
structure Disp87G (E : Env3) : Prop where
  self : E.self < 2^256
  head : CodeAt E.toEnv.code 0 ((assemble (dispH E.self)).map UInt8.toNat)
  headJ : E.toEnv.code 39 = 0x57
  selD : E.toEnv.jd 893 = true
  selJ : E.toEnv.code 893 = 0x5b
  sel : CodeAt E.toEnv.code 894 ((assemble selG87).map UInt8.toNat)
  selI : E.toEnv.code 909 = 0x57
  kerD : E.toEnv.jd 35869 = true
  kerJ : E.toEnv.code 35869 = 0x5b

theorem selG87_run (E : Env3) (a : Nat) (mem : Nat → Nat) :
    run1 E selG87 (.running ⟨[a], mem⟩, 0) =
      (.running ⟨[35869, if 0xface6501 = selector E.toEnv.cd then 1 else 0, selector E.toEnv.cd, a], mem⟩, 0) := rfl

/-- From byte 0 to the first byte of the kernel, with the selector and the address on the stack. -/
theorem g87_dispatch (E : Env3) (D : Disp87G E) (hsel : selector E.toEnv.cd = 0xface6501) (mem : Nat → Nat)
    (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨35870, [selector E.toEnv.cd, E.self], mem, rds⟩, 0) := by
  have s1 := reach3_seg E (dispH E.self) (dispH_ok _ D.self) 0 [] mem rds 0 _ _ 0 D.head (dispH_run E _ mem)
  rw [dispH_len, if_pos rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 39) 893 1 [E.self] mem rds 0 D.headJ (by decide) D.selD)
  have s3 := reach3_step (st3_jumpdest E 893 [E.self] mem rds 0 D.selJ)
  have s4 := reach3_seg E selG87 (seg3OK_sound selG87 (by decide)) (893 + 1) [E.self] mem rds 0 _ _ 0 D.sel
    (selG87_run E _ mem)
  rw [show 893 + 1 + (assemble selG87).length = 909 from rfl, if_pos hsel.symm] at s4
  have s5 := reach3_step (st3_jumpi_yes E 909 35869 1 [selector E.toEnv.cd, E.self] mem rds 0 D.selI (by decide)
    D.kerD)
  have s6 := reach3_step (st3_jumpdest E 35869 [selector E.toEnv.cd, E.self] mem rds 0 D.kerJ)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5 s6))))

/-! The kernel bytes. -/

/-- The jump destinations of the four paths: `jdK87G3` (generated) and the 305 of the hint decoder. -/
def jd87G3 : List Nat := jdK87G3 ++ H3G87.hint87Dests

/-- The forward kernel of DFQ87G3H in the code of a frame: runtime [35869, 50906) and its jump destinations. -/
structure Kern87G3 (E : Env) : Prop where
  code : CodeAt E.code 35869 kern87G3
  jd : ∀ p, p ∈ jd87G3 → E.jd p = true

set_option maxRecDepth 200000 in
theorem kern87G3_length : kern87G3.length = 15037 := by decide +kernel

theorem k3_at (E : Env) (K : Kern87G3 E) (pc k n : Nat) (M : List Nat) (hpc : 35869 + k = pc)
    (h : eqNL ((kern87G3.drop k).take n) M = true) : CodeAt E.code pc M := by
  have := codeAt_dropTake87 E.code 35869 kern87G3 K.code k n
  rw [eqNL_eq _ _ h, hpc] at this
  exact this

theorem k3_byte (E : Env) (K : Kern87G3 E) (pc k b : Nat) (hpc : 35869 + k = pc)
    (h : eqNL ((kern87G3.drop k).take 1) [b] = true) : E.code pc = b :=
  codeAt_head _ _ _ _ (k3_at E K pc k 1 [b] hpc h)

set_option maxRecDepth 200000 in
/-- The bytes of the response, draw and raw paths, from the kernel bytes. -/
theorem g3code87_of (E : Env3) (K : Kern87G3 E.toEnv) : G3Code87 E 35870 where
  entry := k3_at _ K _ 1 8 _ rfl (by decide +kernel)
  entryJ := k3_byte _ K _ 9 _ rfl (by decide +kernel)
  dec := k3_at _ K _ 10 4136 _ rfl (by decide +kernel)
  push := k3_at _ K _ 4146 3 _ rfl (by decide +kernel)
  pushJ := k3_byte _ K _ 4149 _ rfl (by decide +kernel)
  bodyD := K.jd _ (by decide)
  bodyJ := k3_byte _ K _ 4150 _ rfl (by decide +kernel)
  body := k3_at _ K _ 4151 6125 _ rfl (by decide +kernel)
  bodyR := k3_byte _ K _ 10276 _ rfl (by decide +kernel)
  rejD := K.jd _ (by decide)
  rejJ := k3_byte _ K _ 10277 _ rfl (by decide +kernel)
  rej := k3_at _ K _ 10278 7 _ rfl (by decide +kernel)
  rejR := k3_byte _ K _ 10285 _ rfl (by decide +kernel)
  otherD := K.jd _ (by decide)
  otherJ := k3_byte _ K _ 10286 _ rfl (by decide +kernel)
  hint := k3_at _ K _ 10287 7 _ rfl (by decide +kernel)
  hintJ := k3_byte _ K _ 10294 _ rfl (by decide +kernel)
  draw := k3_at _ K _ 10295 7 _ rfl (by decide +kernel)
  drawJ := k3_byte _ K _ 10302 _ rfl (by decide +kernel)
  raw := k3_at _ K _ 10303 11 _ rfl (by decide +kernel)
  rawJ := k3_byte _ K _ 10314 _ rfl (by decide +kernel)
  recD := K.jd _ (by decide)
  recJ := k3_byte _ K _ 10315 _ rfl (by decide +kernel)
  path := k3_at _ K _ 10316 1132 _ rfl (by decide +kernel)
  liftD := K.jd _ (by decide)
  liftJ := k3_byte _ K _ 11448 _ rfl (by decide +kernel)
  lift := k3_at _ K _ 11449 335 _ rfl (by decide +kernel)
  adapt := k3_at _ K _ 11784 256 _ rfl (by decide +kernel)
  back := k3_at _ K _ 12040 3 _ rfl (by decide +kernel)
  backJ := k3_byte _ K _ 12043 _ rfl (by decide +kernel)

set_option maxRecDepth 200000 in
theorem hintGB_slice : eqNL ((kern87G3.drop 12044).take 2993) H3G87.hintGB = true := by decide +kernel

/-- The hint decoder at 47913 (L5i's, relocated), from the kernel bytes. -/
theorem hintCode87G3_of (E : Env3) (K : Kern87G3 E.toEnv) : H3G87.HintCode87 E := by
  refine ⟨?_, fun p hp => K.jd p (List.mem_append_right _ hp)⟩
  have := k3_at E.toEnv K 47913 12044 2993 _ rfl hintGB_slice
  rw [← eqNL_eq _ _ H3G87.hint87_code] at this
  exact this

/-! DFQ87G3H called with the selector 0xface6501. -/

/-- DFQ87G3H called with the selector 0xface6501 and one polynomial of the response (644 bytes): the
    transformed block when every coefficient is in range, the word 1 otherwise. -/
theorem fwd87g3_resp (E : Env3) (D : Disp87G E) (K : Kern87G3 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (mem : Nat → Nat) (rds : Nat) :
    (ZRange87 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := g87_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := deep87_response E 35870 (by decide) (g3code87_of E K) hsz hz _ mem rds
  exact ⟨fun h => by obtain ⟨B, m', hB, hok⟩ := r1 h; exact ⟨B, m', reach3_trans d hB, hok⟩,
    fun h => by obtain ⟨m', hB⟩ := r2 h; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ87G3H called with the selector 0xface6501 and a draw record of 160 bytes (60 draws). -/
theorem fwd87g3_draw (E : Env3) (D : Disp87G E) (K : Kern87G3 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 160) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 60 → DrawOK87 E.toEnv.cd i (js i) (ss i))
    (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC87 js ss) B := by
  obtain ⟨B, m', hB, hok⟩ := deep87_draw E 35870 (by decide) (g3code87_of E K) hsz js ss hrec _ mem rds hmem
  exact ⟨B, m', reach3_trans (g87_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ87G3H called with the selector 0xface6501 and a raw challenge (a size other than 644, 115, 160). -/
theorem fwd87g3_raw (E : Env3) (D : Disp87G E) (K : Kern87G3 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501)
    (h644 : E.cdsize ≠ 644) (h115 : E.cdsize ≠ 115) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨B, m', hB, hok⟩ := deep87_raw E 35870 (by decide) (g3code87_of E K) h644 h115 h160 c hcq hraw _ mem rds
  exact ⟨B, m', reach3_trans (g87_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ87G3H called with the selector 0xface6501 and a hint section of 115 bytes. -/
theorem fwd87g3_hints (E : Env3) (D : Disp87G E) (K : Kern87G3 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 115) (mem : Nat → Nat) (rds : Nat) :
    (L5i.HintAcc87 E.toEnv.cd →
      ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ L5i.HintOut87 E.toEnv.cd B) ∧
    (¬ L5i.HintAcc87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := reach3_trans (g87_dispatch E D hsel mem rds)
    (to_hints87 E 35870 (by decide) (g3code87_of E K) (K.jd _ (by decide)) hsz _ mem rds)
  obtain ⟨r1, r2⟩ := H3G87.hints87_from E (hintCode87G3_of E K) hsz [selector E.toEnv.cd, E.self] mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans d hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ87G3H called with the selector 0xface6501 and a hint section of 115 bytes: the eight rows of
    Noble's decoder as masks, or the word 1 when Noble's decoder rejects the section. -/
theorem fwd87g3_hints_noble (E : Env3) (D : Disp87G E) (K : Kern87G3 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 115) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l87 (L5i.idxOf87 E.toEnv.cd) (L5i.cntOf87 E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 256 ∧
        ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l87 (L5i.idxOf87 E.toEnv.cd) (L5i.cntOf87 E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := fwd87g3_hints E D K hsel hsz mem rds
  exact L5i.noble_of_acc87 E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

end MLDSA.KS.H4.G87
