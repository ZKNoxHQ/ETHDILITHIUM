/- SPDX-License-Identifier: MIT
   L3b: the forward kernel in the deployed runtime. A call frame whose code is the runtime that the
   constructor returns (`rtOut`) and whose jump destinations include the JUMPDESTs of its code holds the
   code of the forward kernel at 1037 (`KernelCode`, `RawCode`): every region is checked by the kernel
   against the image (`regOK`), the jump destinations come from `rt_isJD`. -/
import MLDSA.KS.Deploy.Rt
import MLDSA.KS.Host.Decode

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3

theorem rk_dHead : regOK (33) ((assemble [Op.other 0x30, Op.other 0x14, Op.push 2 1016]).map UInt8.toNat) = true := by decide +kernel
theorem rk_dHeadJ : regOK (38) ([0x57]) = true := by decide +kernel
theorem rk_dSelJ : regOK (1016) ([0x5b]) = true := by decide +kernel
theorem rk_dSel : regOK (1017) ((assemble Dec.selX).map UInt8.toNat) = true := by decide +kernel
theorem rk_dSelI : regOK (1031) ([0x57]) = true := by decide +kernel
theorem rk_dKerJ : regOK (1036) ([0x5b]) = true := by decide +kernel
theorem rk_entry : regOK (1037) ((assemble (Dec.entryOps 1037)).map UInt8.toNat) = true := by decide +kernel
theorem rk_entryJ : regOK (1037 + 8) ([0x57]) = true := by decide +kernel
theorem rk_dec : regOK (1037 + 9) (Dec.decB) = true := by decide +kernel
theorem rk_push : regOK (1037 + 3816) ((assemble [Op.push 2 (1037 + 9993)]).map UInt8.toNat) = true := by decide +kernel
theorem rk_pushJ : regOK (1037 + 3819) ([0x57]) = true := by decide +kernel
theorem rk_bodyJ : regOK (1037 + 3820) ([0x5b]) = true := by decide +kernel
theorem rk_body : regOK (1037 + 3821) (Fwd.bodyB) = true := by decide +kernel
theorem rk_bodyR : regOK (1037 + 9992) ([0xf3]) = true := by decide +kernel
theorem rk_rejJ : regOK (1037 + 9993) ([0x5b]) = true := by decide +kernel
theorem rk_rej : regOK (1037 + 9994) ((assemble Dec.rejectOps).map UInt8.toNat) = true := by decide +kernel
theorem rk_rejR : regOK (1037 + 10001) ([0xf3]) = true := by decide +kernel
theorem rk_otherJ : regOK (1037 + 10002) ([0x5b]) = true := by decide +kernel
theorem rk_hint : regOK (1037 + 10003) ((assemble (Dec.sizeOps 93 (1037 + 11305))).map UInt8.toNat) = true := by decide +kernel
theorem rk_hintJ : regOK (1037 + 10010) ([0x57]) = true := by decide +kernel
theorem rk_draw : regOK (1037 + 10011) ((assemble (Dec.sizeOps 160 (1037 + 10031))).map UInt8.toNat) = true := by decide +kernel
theorem rk_drawJ : regOK (1037 + 10018) ([0x57]) = true := by decide +kernel
theorem rk_raw : regOK (1037 + 10019) ((assemble (Dec.rawOps 1037)).map UInt8.toNat) = true := by decide +kernel
theorem rk_rawJ : regOK (1037 + 10030) ([0x56]) = true := by decide +kernel
theorem rk_recJ : regOK (1037 + 10031) ([0x5b]) = true := by decide +kernel
theorem rk_path : regOK (1037 + 10032) (Dec.drawB) = true := by decide +kernel
theorem rk_liftJ : regOK (1037 + 10965) ([0x5b]) = true := by decide +kernel
theorem rk_lift : regOK (1037 + 10966) (Fwd.liftB) = true := by decide +kernel
theorem rk_liftP : regOK (1037 + 11301) ([0x61, (1037 + 3820) / 256, (1037 + 3820) % 256, 0x56]) = true := by decide +kernel
theorem rk_hintX : regOK (1037 + 11305) (Hint.hintBX) = true := by decide +kernel

theorem codeAt_append (code : Nat → Nat) (p : Nat) (A B : List Nat) (hA : CodeAt code p A)
    (hB : CodeAt code (p + A.length) B) : CodeAt code p (A ++ B) := by
  intro i hi
  by_cases h : i < A.length
  · rw [hA i h, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left h]
  · rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega), ← List.getD_eq_getElem?_getD,
      show p + i = p + A.length + (i - A.length) by omega]
    exact hB _ (by simp only [List.length_append] at hi; omega)

theorem dispX_bytes (a : Nat) : (assemble (Dec.dispX a)).map UInt8.toNat =
    (assemble [Op.push 32 a]).map UInt8.toNat ++ (assemble [Op.other 0x30, Op.other 0x14, Op.push 2 1016]).map UInt8.toNat := by
  simp only [Dec.dispX, assemble, List.flatMap_cons, List.flatMap_nil, List.map_append, List.append_nil]

theorem push32_len (a : Nat) : ((assemble [Op.push 32 a]).map UInt8.toNat).length = 33 := by
  simp [assemble, enc, be_length]

theorem mem_rtJDs (d : Nat) (h : rtJDs.contains d = true) : d ∈ rtJDs := by simpa using h

section
variable (F : Env3) (h s hs T : Nat) (hc : ∀ p, F.toEnv.code p = (rtOut h s hs T).getD p 0) (hj : JdOK F)
include hc hj

theorem dispX_of_rt (hself : F.self = s) (hsl : s < 2 ^ 256) : Dec.DispX F where
  self := hself ▸ hsl
  head := by
    rw [dispX_bytes, hself]
    apply codeAt_append
    · exact codeAt_push h s hs T 0 .self rt_push0 hsl _ hc
    · rw [push32_len]; exact codeAt_reg h s hs T _ hc _ _ rk_dHead
  headJ := code_reg h s hs T _ hc _ _ rk_dHeadJ
  selD := jd_rt F h s hs T hc hj _ (mem_rtJDs _ (by decide))
  selJ := code_reg h s hs T _ hc _ _ rk_dSelJ
  sel := codeAt_reg h s hs T _ hc _ _ rk_dSel
  selI := code_reg h s hs T _ hc _ _ rk_dSelI
  kerD := jd_rt F h s hs T hc hj _ (mem_rtJDs _ (by decide))
  kerJ := code_reg h s hs T _ hc _ _ rk_dKerJ

theorem respCode_of_rt : Dec.RespCode F 1037 where
  entry := codeAt_reg h s hs T _ hc _ _ rk_entry
  entryJ := code_reg h s hs T _ hc _ _ rk_entryJ
  dec := codeAt_reg h s hs T _ hc _ _ rk_dec
  push := codeAt_reg h s hs T _ hc _ _ rk_push
  pushJ := code_reg h s hs T _ hc _ _ rk_pushJ
  bodyJ := code_reg h s hs T _ hc _ _ rk_bodyJ
  body := codeAt_reg h s hs T _ hc _ _ rk_body
  bodyR := code_reg h s hs T _ hc _ _ rk_bodyR
  rejJ := code_reg h s hs T _ hc _ _ rk_rejJ
  rejD := jd_rt F h s hs T hc hj _ (mem_rtJDs _ (by decide))
  rej := codeAt_reg h s hs T _ hc _ _ rk_rej
  rejR := code_reg h s hs T _ hc _ _ rk_rejR

theorem drawCode_of_rt : Dec.DrawCode F 1037 where
  entry := codeAt_reg h s hs T _ hc _ _ rk_entry
  entryJ := code_reg h s hs T _ hc _ _ rk_entryJ
  otherD := jd_rt F h s hs T hc hj _ (mem_rtJDs _ (by decide))
  otherJ := code_reg h s hs T _ hc _ _ rk_otherJ
  hint := codeAt_reg h s hs T _ hc _ _ rk_hint
  hintJ := code_reg h s hs T _ hc _ _ rk_hintJ
  draw := codeAt_reg h s hs T _ hc _ _ rk_draw
  drawJ := code_reg h s hs T _ hc _ _ rk_drawJ
  recD := jd_rt F h s hs T hc hj _ (mem_rtJDs _ (by decide))
  recJ := code_reg h s hs T _ hc _ _ rk_recJ
  path := codeAt_reg h s hs T _ hc _ _ rk_path
  liftJ := code_reg h s hs T _ hc _ _ rk_liftJ
  lift := codeAt_reg h s hs T _ hc _ _ rk_lift
  liftP := codeAt_reg h s hs T _ hc _ _ rk_liftP
  bodyD := jd_rt F h s hs T hc hj _ (mem_rtJDs _ (by decide))
  bodyJ := code_reg h s hs T _ hc _ _ rk_bodyJ
  body := codeAt_reg h s hs T _ hc _ _ rk_body
  bodyR := code_reg h s hs T _ hc _ _ rk_bodyR

theorem hintEntry_of_rt : Hint.HintEntry F 1037 where
  entry := codeAt_reg h s hs T _ hc _ _ rk_entry
  entryJ := code_reg h s hs T _ hc _ _ rk_entryJ
  otherD := jd_rt F h s hs T hc hj _ (mem_rtJDs _ (by decide))
  otherJ := code_reg h s hs T _ hc _ _ rk_otherJ
  hint := codeAt_reg h s hs T _ hc _ _ rk_hint
  hintJ := code_reg h s hs T _ hc _ _ rk_hintJ

omit hc hj in
theorem hintDests_rt : ((Hint.hintDests.map (1037 + ·)).all (rtJDs.contains ·)) = true := by decide +kernel

/-- **The forward kernel in a frame running the deployed runtime.** -/
theorem kernelCode_of_rt (hself : F.self = s) (hsl : s < 2 ^ 256) : Host.KernelCode F where
  disp := dispX_of_rt F h s hs T hc hj hself hsl
  resp := respCode_of_rt F h s hs T hc hj
  draw := drawCode_of_rt F h s hs T hc hj
  entry := hintEntry_of_rt F h s hs T hc hj
  hint := codeAt_reg h s hs T _ hc _ _ rk_hintX
  dests := fun _ hp => jd_rt_all F h s hs T hc hj _ hintDests_rt _ (List.mem_map_of_mem hp)

/-- **The raw path of the forward kernel in a frame running the deployed runtime** (`hraw`). -/
theorem rawCode_of_rt : Dec.RawCode F 1037 where
  entry := codeAt_reg h s hs T _ hc _ _ rk_entry
  entryJ := code_reg h s hs T _ hc _ _ rk_entryJ
  otherD := jd_rt F h s hs T hc hj _ (mem_rtJDs _ (by decide))
  otherJ := code_reg h s hs T _ hc _ _ rk_otherJ
  hint := codeAt_reg h s hs T _ hc _ _ rk_hint
  hintJ := code_reg h s hs T _ hc _ _ rk_hintJ
  draw := codeAt_reg h s hs T _ hc _ _ rk_draw
  drawJ := code_reg h s hs T _ hc _ _ rk_drawJ
  raw := codeAt_reg h s hs T _ hc _ _ rk_raw
  rawJ := code_reg h s hs T _ hc _ _ rk_rawJ
  liftD := jd_rt F h s hs T hc hj _ (mem_rtJDs _ (by decide))
  liftJ := code_reg h s hs T _ hc _ _ rk_liftJ
  lift := codeAt_reg h s hs T _ hc _ _ rk_lift
  liftP := codeAt_reg h s hs T _ hc _ _ rk_liftP
  bodyD := jd_rt F h s hs T hc hj _ (mem_rtJDs _ (by decide))
  bodyJ := code_reg h s hs T _ hc _ _ rk_bodyJ
  body := codeAt_reg h s hs T _ hc _ _ rk_body
  bodyR := code_reg h s hs T _ hc _ _ rk_bodyR

end

end MLDSA.KS.Deploy
