/- SPDX-License-Identifier: MIT
   L19e: DFQ44G3 called with the selector 0xface6501: the four self-call paths of its forward kernel from
   byte 0 of the runtime (Evm3) (the form of L18a/G3.lean for ML-DSA-44).

   `Disp44G`: the dispatch of DFQ44G3 and DFQ44G2 (the bytes of DFQ65G3's `Dec.DispG`, with the
   kernel label 37345 in the selector test). `Kern44G3`: runtime [37345, 50156) holds `kern44G3`
   (the JUMPDEST 37345, then deep/generated/forward44.hex linked at 37346; tools/l19e_fwd_gen.py checks it
   against artifacts/DFQ44G3.bin, and Lean checks every piece that the proofs run against these
   bytes) and the JUMPDESTs `jd44G3` that the paths jump to are jump destinations.

   fwd44g3_resp / _draw / _raw / _hints / _hints_noble: the statements of `L5e.dfq44x2_response`,
   `L5e.dfq44x2_draw`, `L5e.dfq44x2_raw` (L5c), `L5e.dfq44x2_hints` and `L5e.dfq44x2_hints_noble` for
   DFQ44G3. -/
import L19e.FPaths
import L19e.H3Kern
import L5e.Hint44Spec

set_option autoImplicit false

namespace L19e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd MLDSA.KS.Dec MLDSA.KS.Q MLDSA.KS.Deep
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.KS.L5e (ZRange44 DrawOK44 drawC44 zcoef44 codeAt_dropTake)

/-! The dispatch. -/

/-- At 803: the selector, kept on the stack, against 0xface6501, PUSH2 37345, then JUMPI. -/
def selG44 : List Op :=
  [.push 0 0, .cdl, .push 1 224, .shr, .dup 1, .push 4 0xface6501, .other 0x14, .push 2 37345]

/-- The dispatch code of DFQ44G3 and DFQ44G2 in a call frame at address `E.self`. -/
structure Disp44G (E : Env3) : Prop where
  self : E.self < 2^256
  head : CodeAt E.toEnv.code 0 ((assemble (dispG E.self)).map UInt8.toNat)
  headJ : E.toEnv.code 39 = 0x57
  selD : E.toEnv.jd 802 = true
  selJ : E.toEnv.code 802 = 0x5b
  sel : CodeAt E.toEnv.code 803 ((assemble selG44).map UInt8.toNat)
  selI : E.toEnv.code 818 = 0x57
  kerD : E.toEnv.jd 37345 = true
  kerJ : E.toEnv.code 37345 = 0x5b

theorem selG44_run (E : Env3) (a : Nat) (mem : Nat → Nat) :
    run1 E selG44 (.running ⟨[a], mem⟩, 0) =
      (.running ⟨[37345, if 0xface6501 = selector E.toEnv.cd then 1 else 0, selector E.toEnv.cd, a], mem⟩, 0) := rfl

/-- From byte 0 to the first byte of the kernel, with the selector and the address on the stack. -/
theorem g44_dispatch (E : Env3) (D : Disp44G E) (hsel : selector E.toEnv.cd = 0xface6501) (mem : Nat → Nat)
    (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨37346, [selector E.toEnv.cd, E.self], mem, rds⟩, 0) := by
  have s1 := reach3_seg E (dispG E.self) (dispG_ok _ D.self) 0 [] mem rds 0 _ _ 0 D.head (dispG_run E _ mem)
  rw [dispG_len, if_pos rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 39) 802 1 [E.self] mem rds 0 D.headJ (by decide) D.selD)
  have s3 := reach3_step (st3_jumpdest E 802 [E.self] mem rds 0 D.selJ)
  have s4 := reach3_seg E selG44 (seg3OK_sound selG44 (by decide)) (802 + 1) [E.self] mem rds 0 _ _ 0 D.sel
    (selG44_run E _ mem)
  rw [show 802 + 1 + (assemble selG44).length = 818 from rfl, if_pos hsel.symm] at s4
  have s5 := reach3_step (st3_jumpi_yes E 818 37345 1 [selector E.toEnv.cd, E.self] mem rds 0 D.selI (by decide)
    D.kerD)
  have s6 := reach3_step (st3_jumpdest E 37345 [selector E.toEnv.cd, E.self] mem rds 0 D.kerJ)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5 s6))))

/-! The kernel bytes. -/

/-- The jump destinations of the four paths: `jdK44G3` (generated) and the 305 of the hint decoder. -/
def jd44G3 : List Nat := jdK44G3 ++ H3.hint44Dests

/-- The forward kernel of DFQ44G3 in the code of a frame: runtime [37345, 50815) and its jump destinations. -/
structure Kern44G3 (E : Env) : Prop where
  code : CodeAt E.code 37345 kern44G3
  jd : ∀ p, p ∈ jd44G3 → E.jd p = true

set_option maxRecDepth 200000 in
theorem kern44G3_length : kern44G3.length = 12811 := by decide +kernel

theorem k3_at (E : Env) (K : Kern44G3 E) (pc k n : Nat) (M : List Nat) (hpc : 37345 + k = pc)
    (h : eqNL ((kern44G3.drop k).take n) M = true) : CodeAt E.code pc M := by
  have := codeAt_dropTake E.code 37345 kern44G3 K.code k n
  rw [eqNL_eq _ _ h, hpc] at this
  exact this

theorem k3_byte (E : Env) (K : Kern44G3 E) (pc k b : Nat) (hpc : 37345 + k = pc)
    (h : eqNL ((kern44G3.drop k).take 1) [b] = true) : E.code pc = b :=
  codeAt_head _ _ _ _ (k3_at E K pc k 1 [b] hpc h)

set_option maxRecDepth 200000 in
/-- The bytes of the response, draw and raw paths, from the kernel bytes. -/
theorem g3code44_of (E : Env3) (K : Kern44G3 E.toEnv) : G3Code44 E 37346 where
  entry := k3_at _ K _ 1 8 _ rfl (by decide +kernel)
  entryJ := k3_byte _ K _ 9 _ rfl (by decide +kernel)
  dec := k3_at _ K _ 10 4546 _ rfl (by decide +kernel)
  push := k3_at _ K _ 4556 3 _ rfl (by decide +kernel)
  pushJ := k3_byte _ K _ 4559 _ rfl (by decide +kernel)
  bodyD := K.jd _ (by decide)
  bodyJ := k3_byte _ K _ 4560 _ rfl (by decide +kernel)
  body := k3_at _ K _ 4561 6125 _ rfl (by decide +kernel)
  bodyR := k3_byte _ K _ 10686 _ rfl (by decide +kernel)
  rejD := K.jd _ (by decide)
  rejJ := k3_byte _ K _ 10687 _ rfl (by decide +kernel)
  rej := k3_at _ K _ 10688 7 _ rfl (by decide +kernel)
  rejR := k3_byte _ K _ 10695 _ rfl (by decide +kernel)
  otherD := K.jd _ (by decide)
  otherJ := k3_byte _ K _ 10696 _ rfl (by decide +kernel)
  hint := k3_at _ K _ 10697 7 _ rfl (by decide +kernel)
  hintJ := k3_byte _ K _ 10704 _ rfl (by decide +kernel)
  draw := k3_at _ K _ 10705 7 _ rfl (by decide +kernel)
  drawJ := k3_byte _ K _ 10712 _ rfl (by decide +kernel)
  raw := k3_at _ K _ 10713 11 _ rfl (by decide +kernel)
  rawJ := k3_byte _ K _ 10724 _ rfl (by decide +kernel)
  recD := K.jd _ (by decide)
  recJ := k3_byte _ K _ 10725 _ rfl (by decide +kernel)
  path := k3_at _ K _ 10726 753 _ rfl (by decide +kernel)
  liftD := K.jd _ (by decide)
  liftJ := k3_byte _ K _ 11479 _ rfl (by decide +kernel)
  lift := k3_at _ K _ 11480 335 _ rfl (by decide +kernel)
  adapt := k3_at _ K _ 11815 256 _ rfl (by decide +kernel)
  back := k3_at _ K _ 12071 3 _ rfl (by decide +kernel)
  backJ := k3_byte _ K _ 12074 _ rfl (by decide +kernel)

set_option maxRecDepth 200000 in
theorem hintGB_slice : eqNL ((kern44G3.drop 12075).take 736) (Hint.asmN H3.pieces44.flatten) = true := by decide +kernel

/-- The hint decoder at 49420 (L5e's, relocated), from the kernel bytes. -/
theorem hintCode44G3_of (E : Env3) (K : Kern44G3 E.toEnv) : H3.HintCode44 E := by
  refine ⟨?_, fun p hp => K.jd p (List.mem_append_right _ hp)⟩
  exact k3_at E.toEnv K 49420 12075 736 _ rfl hintGB_slice

/-! DFQ44G3 called with the selector 0xface6501. -/

/-- DFQ44G3 called with the selector 0xface6501 and one polynomial of the response (582 bytes): the
    transformed block when every coefficient is in range, the word 1 otherwise. -/
theorem fwd44g3_resp (E : Env3) (D : Disp44G E) (K : Kern44G3 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 582) (hz : ∀ i, 582 ≤ i → E.toEnv.cd i = 0)
    (mem : Nat → Nat) (rds : Nat) :
    (ZRange44 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef44 E.toEnv.cd) B) ∧
    (¬ ZRange44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := g44_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := deep44_response E 37346 (by decide) (g3code44_of E K) hsz hz _ mem rds
  exact ⟨fun h => by obtain ⟨B, m', hB, hok⟩ := r1 h; exact ⟨B, m', reach3_trans d hB, hok⟩,
    fun h => by obtain ⟨m', hB⟩ := r2 h; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ44G3 called with the selector 0xface6501 and a draw record of 160 bytes (39 draws). -/
theorem fwd44g3_draw (E : Env3) (D : Disp44G E) (K : Kern44G3 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 160) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 39 → DrawOK44 E.toEnv.cd i (js i) (ss i))
    (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC44 js ss) B := by
  obtain ⟨B, m', hB, hok⟩ := deep44_draw E 37346 (by decide) (g3code44_of E K) hsz js ss hrec _ mem rds hmem
  exact ⟨B, m', reach3_trans (g44_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ44G3 called with the selector 0xface6501 and a raw challenge (a size other than 582, 116, 160). -/
theorem fwd44g3_raw (E : Env3) (D : Disp44G E) (K : Kern44G3 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501)
    (h582 : E.cdsize ≠ 582) (h116 : E.cdsize ≠ 116) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨B, m', hB, hok⟩ := deep44_raw E 37346 (by decide) (g3code44_of E K) h582 h116 h160 c hcq hraw _ mem rds
  exact ⟨B, m', reach3_trans (g44_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ44G3 called with the selector 0xface6501 and a hint section of 116 bytes. -/
theorem fwd44g3_hints (E : Env3) (D : Disp44G E) (K : Kern44G3 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 116) (mem : Nat → Nat) (rds : Nat) :
    (L5e.HintAcc44 E.toEnv.cd →
      ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ L5e.HintOut44 E.toEnv.cd B) ∧
    (¬ L5e.HintAcc44 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := reach3_trans (g44_dispatch E D hsel mem rds)
    (to_hints44G E 37346 (by decide) (g3code44_of E K) (K.jd _ (by decide)) hsz _ mem rds)
  obtain ⟨r1, r2⟩ := H3.hints44_from E (hintCode44G3_of E K) hsz [selector E.toEnv.cd, E.self] mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans d hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ44G3 called with the selector 0xface6501 and a hint section of 116 bytes: the four rows of
    Noble's decoder as masks, or the word 1 when Noble's decoder rejects the section. -/
theorem fwd44g3_hints_noble (E : Env3) (D : Disp44G E) (K : Kern44G3 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 116) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l44 (L5e.idxOf44 E.toEnv.cd) (L5e.cntOf44 E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 128 ∧
        ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l44 (L5e.idxOf44 E.toEnv.cd) (L5e.cntOf44 E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := fwd44g3_hints E D K hsel hsz mem rds
  exact L5e.noble_of_acc44 E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

end L19e
