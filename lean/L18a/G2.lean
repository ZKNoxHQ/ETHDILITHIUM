/- SPDX-License-Identifier: MIT
   DFQ87G2 called with the selector 0xface6501: the four self-call paths of its forward kernel from
   byte 0 of the runtime (Evm3).

   DFQ87G2 has the dispatch of DFQ87G3 (`Disp87G`). `Kern87G2`: runtime [35778, 50276) holds
   `kern87G2` (the JUMPDEST 35778, then the kernel of DFQ87X2 moved to 35779; tools/l18a_gen.py checks
   it against artifacts/DFQ87G2.bin, and Lean checks every piece that the proofs run against these bytes)
   and the JUMPDESTs `jd87G2` are jump destinations.

   fwd87g2_resp / _draw / _raw / _hints / _hints_noble: the statements of fwd87g3_* for DFQ87G2. -/
import L18a.G2Paths
import L18a.G3
import L18a.H2Kernel

set_option autoImplicit false

namespace MLDSA.KS.L18a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Fwd MLDSA.KS.Dec MLDSA.KS.Q MLDSA.KS.Deep
open MLDSA.KS.Inv (pk eqNL eqNL_eq)
open MLDSA.KS.L5g (ZRange87 DrawOK87 drawC87 codeAt_dropTake87)

/-- The jump destinations of the four paths: `jdK87G2` (generated) and the 305 of the hint decoder. -/
def jd87G2 : List Nat := jdK87G2 ++ H2.hint87Dests

/-- The forward kernel of DFQ87G2 in the code of a frame: runtime [35778, 50276) and its jump destinations. -/
structure Kern87G2 (E : Env) : Prop where
  code : CodeAt E.code 35778 kern87G2
  jd : ∀ p, p ∈ jd87G2 → E.jd p = true

set_option maxRecDepth 200000 in
theorem kern87G2_length : kern87G2.length = 14498 := by decide +kernel

theorem k2_at (E : Env) (K : Kern87G2 E) (pc k n : Nat) (M : List Nat) (hpc : 35778 + k = pc)
    (h : eqNL ((kern87G2.drop k).take n) M = true) : CodeAt E.code pc M := by
  have := codeAt_dropTake87 E.code 35778 kern87G2 K.code k n
  rw [eqNL_eq _ _ h, hpc] at this
  exact this

theorem k2_byte (E : Env) (K : Kern87G2 E) (pc k b : Nat) (hpc : 35778 + k = pc)
    (h : eqNL ((kern87G2.drop k).take 1) [b] = true) : E.code pc = b :=
  codeAt_head _ _ _ _ (k2_at E K pc k 1 [b] hpc h)

set_option maxRecDepth 200000 in
/-- The bytes of the response, draw and raw paths, from the kernel bytes. -/
theorem g2code87_of (E : Env3) (K : Kern87G2 E.toEnv) : G2Code87 E 35779 where
  entry := k2_at _ K _ 1 8 _ rfl (by decide +kernel)
  entryJ := k2_byte _ K _ 9 _ rfl (by decide +kernel)
  dec := k2_at _ K _ 10 3807 _ rfl (by decide +kernel)
  push := k2_at _ K _ 3817 3 _ rfl (by decide +kernel)
  pushJ := k2_byte _ K _ 3820 _ rfl (by decide +kernel)
  bodyD := K.jd _ (by decide)
  bodyJ := k2_byte _ K _ 3821 _ rfl (by decide +kernel)
  body := k2_at _ K _ 3822 6171 _ rfl (by decide +kernel)
  bodyR := k2_byte _ K _ 9993 _ rfl (by decide +kernel)
  rejD := K.jd _ (by decide)
  rejJ := k2_byte _ K _ 9994 _ rfl (by decide +kernel)
  rej := k2_at _ K _ 9995 7 _ rfl (by decide +kernel)
  rejR := k2_byte _ K _ 10002 _ rfl (by decide +kernel)
  otherD := K.jd _ (by decide)
  otherJ := k2_byte _ K _ 10003 _ rfl (by decide +kernel)
  hint := k2_at _ K _ 10004 7 _ rfl (by decide +kernel)
  hintJ := k2_byte _ K _ 10011 _ rfl (by decide +kernel)
  draw := k2_at _ K _ 10012 7 _ rfl (by decide +kernel)
  drawJ := k2_byte _ K _ 10019 _ rfl (by decide +kernel)
  raw := k2_at _ K _ 10020 11 _ rfl (by decide +kernel)
  rawJ := k2_byte _ K _ 10031 _ rfl (by decide +kernel)
  recD := K.jd _ (by decide)
  recJ := k2_byte _ K _ 10032 _ rfl (by decide +kernel)
  path := k2_at _ K _ 10033 1132 _ rfl (by decide +kernel)
  liftD := K.jd _ (by decide)
  liftJ := k2_byte _ K _ 11165 _ rfl (by decide +kernel)
  lift := k2_at _ K _ 11166 335 _ rfl (by decide +kernel)
  back := k2_at _ K _ 11501 3 _ rfl (by decide +kernel)
  backJ := k2_byte _ K _ 11504 _ rfl (by decide +kernel)

set_option maxRecDepth 200000 in
theorem hintGB2_slice : eqNL ((kern87G2.drop 11505).take 2993) H2.hintGB = true := by decide +kernel

/-- The hint decoder at 47283 (L5i's, relocated), from the kernel bytes. -/
theorem hintCode87G2_of (E : Env3) (K : Kern87G2 E.toEnv) : H2.HintCode87 E := by
  refine ⟨?_, fun p hp => K.jd p (List.mem_append_right _ hp)⟩
  have := k2_at E.toEnv K 47283 11505 2993 _ rfl hintGB2_slice
  rw [← eqNL_eq _ _ H2.hint87_code] at this
  exact this

/-! DFQ87G2 called with the selector 0xface6501. -/

/-- DFQ87G2 called with the selector 0xface6501 and one polynomial of the response (644 bytes): the
    transformed block when every coefficient is in range, the word 1 otherwise. -/
theorem fwd87g2_resp (E : Env3) (D : Disp87G E) (K : Kern87G2 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 644) (hz : ∀ i, 644 ≤ i → E.toEnv.cd i = 0)
    (mem : Nat → Nat) (rds : Nat) :
    (ZRange87 E.toEnv.cd → ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (zcoef E.toEnv.cd) B) ∧
    (¬ ZRange87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := g87_dispatch E D hsel mem rds
  obtain ⟨r1, r2⟩ := x87_response E 35779 (by decide) (g2code87_of E K) hsz hz _ mem rds
  exact ⟨fun h => by obtain ⟨B, m', hB, hok⟩ := r1 h; exact ⟨B, m', reach3_trans d hB, hok⟩,
    fun h => by obtain ⟨m', hB⟩ := r2 h; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ87G2 called with the selector 0xface6501 and a draw record of 160 bytes (60 draws). -/
theorem fwd87g2_draw (E : Env3) (D : Disp87G E) (K : Kern87G2 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 160) (js ss : Nat → Nat)
    (hrec : ∀ i, i < 60 → DrawOK87 E.toEnv.cd i (js i) (ss i))
    (mem : Nat → Nat) (rds : Nat) (hmem : ∀ a, 32 ≤ a → a < 2080 → mem a = 0) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK (drawC87 js ss) B := by
  obtain ⟨B, m', hB, hok⟩ := x87_draw E 35779 (by decide) (g2code87_of E K) hsz js ss hrec _ mem rds hmem
  exact ⟨B, m', reach3_trans (g87_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ87G2 called with the selector 0xface6501 and a raw challenge (a size other than 644, 115, 160). -/
theorem fwd87g2_raw (E : Env3) (D : Disp87G E) (K : Kern87G2 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501)
    (h644 : E.cdsize ≠ 644) (h115 : E.cdsize ≠ 115) (h160 : E.cdsize ≠ 160)
    (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword E.toEnv.cd (32 * (n + 1)) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)))
    (mem : Nat → Nat) (rds : Nat) :
    ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ BlockOK c B := by
  obtain ⟨B, m', hB, hok⟩ := x87_raw E 35779 (by decide) (g2code87_of E K) h644 h115 h160 c hcq hraw _ mem rds
  exact ⟨B, m', reach3_trans (g87_dispatch E D hsel mem rds) hB, hok⟩

/-- DFQ87G2 called with the selector 0xface6501 and a hint section of 115 bytes. -/
theorem fwd87g2_hints (E : Env3) (D : Disp87G E) (K : Kern87G2 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 115) (mem : Nat → Nat) (rds : Nat) :
    (L5i.HintAcc87 E.toEnv.cd →
      ∃ B m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m') ∧ L5i.HintOut87 E.toEnv.cd B) ∧
    (¬ L5i.HintAcc87 E.toEnv.cd → ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  have d := reach3_trans (g87_dispatch E D hsel mem rds)
    (to_hintsX87 E 35779 (by decide) (g2code87_of E K) (K.jd _ (by decide)) hsz _ mem rds)
  obtain ⟨r1, r2⟩ := H2.hints87_from E (hintCode87G2_of E K) hsz [selector E.toEnv.cd, E.self] mem rds
  exact ⟨fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, m', reach3_trans d hB, ho⟩,
    fun ha => by obtain ⟨m', hB⟩ := r2 ha; exact ⟨m', reach3_trans d hB⟩⟩

/-- DFQ87G2 called with the selector 0xface6501 and a hint section of 115 bytes: the eight rows of
    Noble's decoder as masks, or the word 1 when Noble's decoder rejects the section. -/
theorem fwd87g2_hints_noble (E : Env3) (D : Disp87G E) (K : Kern87G2 E.toEnv)
    (hsel : selector E.toEnv.cd = 0xface6501) (hsz : E.cdsize = 115) (mem : Nat → Nat) (rds : Nat) :
    (∀ h, hintsNoble .l87 (L5i.idxOf87 E.toEnv.cd) (L5i.cntOf87 E.toEnv.cd) = some h →
      ∃ B, (∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret B, m')) ∧ B.length = 256 ∧
        ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (h[r]?.getD (fun _ => false)) k) ∧
    (hintsNoble .l87 (L5i.idxOf87 E.toEnv.cd) (L5i.cntOf87 E.toEnv.cd) = none →
      ∃ m', Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.ret (wordBytes 1), m')) := by
  obtain ⟨r1, r2⟩ := fwd87g2_hints E D K hsel hsz mem rds
  exact L5i.noble_of_acc87 E.toEnv.cd _ _
    (fun ha => by obtain ⟨B, m', hB, ho⟩ := r1 ha; exact ⟨B, ⟨m', hB⟩, ho⟩) r2

end MLDSA.KS.L18a
