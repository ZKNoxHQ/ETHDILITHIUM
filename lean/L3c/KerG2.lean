/- SPDX-License-Identifier: MIT
   L3c: the forward kernel of the deployed DFQ65G2 at 40162, read from the runtime (`KernelCodeG`, the
   raw-challenge path `RawCode` of `hraw`), as L3b's `RtCode` does for DFQ65X2 at 1037. -/
import L3c.HostG2

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c.G2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deploy

theorem k_entry : segOK TOP N ps 40162 ((assemble (Dec.entryOps 40162)).map UInt8.toNat) = true := by decide +kernel
theorem k_entryJ : segOK TOP N ps (40162 + 8) [0x57] = true := by decide +kernel
theorem k_dec : segOK TOP N ps (40162 + 9) Dec.decB = true := by decide +kernel
theorem k_push : segOK TOP N ps (40162 + 3816) ((assemble [Op.push 2 (40162 + 9993)]).map UInt8.toNat) = true := by
  decide +kernel
theorem k_pushJ : segOK TOP N ps (40162 + 3819) [0x57] = true := by decide +kernel
theorem k_bodyJ : segOK TOP N ps (40162 + 3820) [0x5b] = true := by decide +kernel
theorem k_body : segOK TOP N ps (40162 + 3821) Fwd.bodyB = true := by decide +kernel
theorem k_bodyR : segOK TOP N ps (40162 + 9992) [0xf3] = true := by decide +kernel
theorem k_rejJ : segOK TOP N ps (40162 + 9993) [0x5b] = true := by decide +kernel
theorem k_rej : segOK TOP N ps (40162 + 9994) ((assemble Dec.rejectOps).map UInt8.toNat) = true := by decide +kernel
theorem k_rejR : segOK TOP N ps (40162 + 10001) [0xf3] = true := by decide +kernel
theorem k_otherJ : segOK TOP N ps (40162 + 10002) [0x5b] = true := by decide +kernel
theorem k_hint : segOK TOP N ps (40162 + 10003) ((assemble (Dec.sizeOps 93 (40162 + 11305))).map UInt8.toNat) = true := by
  decide +kernel
theorem k_hintJ : segOK TOP N ps (40162 + 10010) [0x57] = true := by decide +kernel
theorem k_draw : segOK TOP N ps (40162 + 10011) ((assemble (Dec.sizeOps 160 (40162 + 10031))).map UInt8.toNat) = true := by
  decide +kernel
theorem k_drawJ : segOK TOP N ps (40162 + 10018) [0x57] = true := by decide +kernel
theorem k_raw : segOK TOP N ps (40162 + 10019) ((assemble (Dec.rawOps 40162)).map UInt8.toNat) = true := by decide +kernel
theorem k_rawJ : segOK TOP N ps (40162 + 10030) [0x56] = true := by decide +kernel
theorem k_recJ : segOK TOP N ps (40162 + 10031) [0x5b] = true := by decide +kernel
theorem k_path : segOK TOP N ps (40162 + 10032) Dec.drawB = true := by decide +kernel
theorem k_liftJ : segOK TOP N ps (40162 + 10965) [0x5b] = true := by decide +kernel
theorem k_lift : segOK TOP N ps (40162 + 10966) Fwd.liftB = true := by decide +kernel
theorem k_liftP : segOK TOP N ps (40162 + 11301) [0x61, (40162 + 3820) / 256, (40162 + 3820) % 256, 0x56] = true := by
  decide +kernel
theorem k_hintB : segOK TOP N ps (40162 + 11305) Hint.hintBG = true := by decide +kernel

theorem jd_ker : ([40162 + 9993, 40162 + 10002, 40162 + 10031, 40162 + 3820, 40162 + 10965] ++
    Hint.hintDests.map (40162 + ·)).all (jds.contains ·) = true := by decide

section
variable (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO TOP N ps s).getD p 0) (hj : JdOK F)
include hc hj

theorem jdK (d : Nat) (h : d ∈ ([40162 + 9993, 40162 + 10002, 40162 + 10031, 40162 + 3820, 40162 + 10965] ++
    Hint.hintDests.map (40162 + ·))) : F.toEnv.jd d = true :=
  jdL F s hc hj _ jd_ker d h

theorem respCode_of_rt : Dec.RespCode F 40162 where
  entry := seg F s hc k_entry
  entryJ := byte F s hc k_entryJ
  dec := seg F s hc k_dec
  push := seg F s hc k_push
  pushJ := byte F s hc k_pushJ
  bodyJ := byte F s hc k_bodyJ
  body := seg F s hc k_body
  bodyR := byte F s hc k_bodyR
  rejJ := byte F s hc k_rejJ
  rejD := jdK F s hc hj _ (by decide)
  rej := seg F s hc k_rej
  rejR := byte F s hc k_rejR

theorem drawCode_of_rt : Dec.DrawCode F 40162 where
  entry := seg F s hc k_entry
  entryJ := byte F s hc k_entryJ
  otherD := jdK F s hc hj _ (by decide)
  otherJ := byte F s hc k_otherJ
  hint := seg F s hc k_hint
  hintJ := byte F s hc k_hintJ
  draw := seg F s hc k_draw
  drawJ := byte F s hc k_drawJ
  recD := jdK F s hc hj _ (by decide)
  recJ := byte F s hc k_recJ
  path := seg F s hc k_path
  liftJ := byte F s hc k_liftJ
  lift := seg F s hc k_lift
  liftP := seg F s hc k_liftP
  bodyD := jdK F s hc hj _ (by decide)
  bodyJ := byte F s hc k_bodyJ
  body := seg F s hc k_body
  bodyR := byte F s hc k_bodyR

theorem hintEntry_of_rt : Hint.HintEntry F 40162 where
  entry := seg F s hc k_entry
  entryJ := byte F s hc k_entryJ
  otherD := jdK F s hc hj _ (by decide)
  otherJ := byte F s hc k_otherJ
  hint := seg F s hc k_hint
  hintJ := byte F s hc k_hintJ

/-- **The forward kernel in a frame running the deployed DFQ65G2.** -/
theorem kernelCode_of_rt (hself : F.self = s) (hs : s < 2 ^ 256) : Host.KernelCodeG F where
  disp := dispG_of_rt F s hc hj hself hs
  resp := respCode_of_rt F s hc hj
  draw := drawCode_of_rt F s hc hj
  entry := hintEntry_of_rt F s hc hj
  hint := seg F s hc k_hintB
  dests := fun p hp => jdK F s hc hj _ (List.mem_append_right _ (List.mem_map_of_mem hp))

/-- **The raw path of the forward kernel** (`hraw`). -/
theorem rawCode_of_rt : Dec.RawCode F 40162 where
  entry := seg F s hc k_entry
  entryJ := byte F s hc k_entryJ
  otherD := jdK F s hc hj _ (by decide)
  otherJ := byte F s hc k_otherJ
  hint := seg F s hc k_hint
  hintJ := byte F s hc k_hintJ
  draw := seg F s hc k_draw
  drawJ := byte F s hc k_drawJ
  raw := seg F s hc k_raw
  rawJ := byte F s hc k_rawJ
  liftD := jdK F s hc hj _ (by decide)
  liftJ := byte F s hc k_liftJ
  lift := seg F s hc k_lift
  liftP := seg F s hc k_liftP
  bodyD := jdK F s hc hj _ (by decide)
  bodyJ := byte F s hc k_bodyJ
  body := seg F s hc k_body
  bodyR := byte F s hc k_bodyR

end

end L3c.G2
