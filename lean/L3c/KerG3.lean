/- SPDX-License-Identifier: MIT
   L3c: the forward kernel of the deployed DFQ65G3 at 40162 (`KernelCodeG3`, `Deep.G3Code` of `hraw`), read
   from the runtime. -/
import L3c.HostG3

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c.G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deploy

theorem k_entry : segOK TOP N ps 40162 ((assemble (Deep.entryOps3 40162)).map UInt8.toNat) = true := by decide +kernel
theorem k_entryJ : segOK TOP N ps (40162 + 8) [0x57] = true := by decide +kernel
theorem k_dec : segOK TOP N ps (40162 + 9) Deep.deepDecB = true := by decide +kernel
theorem k_push : segOK TOP N ps (40162 + 4145) ((assemble [Op.push 2 (40162 + 10276)]).map UInt8.toNat) = true := by
  decide +kernel
theorem k_pushJ : segOK TOP N ps (40162 + 4148) [0x57] = true := by decide +kernel
theorem k_bodyJ : segOK TOP N ps (40162 + 4149) [0x5b] = true := by decide +kernel
theorem k_body : segOK TOP N ps (40162 + 4150) Deep.deepBodyB = true := by decide +kernel
theorem k_bodyR : segOK TOP N ps (40162 + 10275) [0xf3] = true := by decide +kernel
theorem k_rejJ : segOK TOP N ps (40162 + 10276) [0x5b] = true := by decide +kernel
theorem k_rej : segOK TOP N ps (40162 + 10277) ((assemble Dec.rejectOps).map UInt8.toNat) = true := by decide +kernel
theorem k_rejR : segOK TOP N ps (40162 + 10284) [0xf3] = true := by decide +kernel
theorem k_otherJ : segOK TOP N ps (40162 + 10285) [0x5b] = true := by decide +kernel
theorem k_hint : segOK TOP N ps (40162 + 10286) ((assemble (Dec.sizeOps 93 (40162 + 11844))).map UInt8.toNat) = true := by
  decide +kernel
theorem k_hintJ : segOK TOP N ps (40162 + 10293) [0x57] = true := by decide +kernel
theorem k_draw : segOK TOP N ps (40162 + 10294) ((assemble (Dec.sizeOps 160 (40162 + 10314))).map UInt8.toNat) = true := by
  decide +kernel
theorem k_drawJ : segOK TOP N ps (40162 + 10301) [0x57] = true := by decide +kernel
theorem k_raw : segOK TOP N ps (40162 + 10302) ((assemble (Deep.rawOps3 40162)).map UInt8.toNat) = true := by
  decide +kernel
theorem k_rawJ : segOK TOP N ps (40162 + 10313) [0x56] = true := by decide +kernel
theorem k_recJ : segOK TOP N ps (40162 + 10314) [0x5b] = true := by decide +kernel
theorem k_path : segOK TOP N ps (40162 + 10315) Dec.drawB = true := by decide +kernel
theorem k_liftJ : segOK TOP N ps (40162 + 11248) [0x5b] = true := by decide +kernel
theorem k_lift : segOK TOP N ps (40162 + 11249) Fwd.liftB = true := by decide +kernel
theorem k_adapt : segOK TOP N ps (40162 + 11584) ((assemble Deep.adapterOps).map UInt8.toNat) = true := by
  decide +kernel
theorem k_back : segOK TOP N ps (40162 + 11840) ((assemble [Op.push 2 (40162 + 4149)]).map UInt8.toNat) = true := by
  decide +kernel
theorem k_backJ : segOK TOP N ps (40162 + 11843) [0x56] = true := by decide +kernel
theorem k_hintB : segOK TOP N ps (40701 + 11305) Deep.hintBG3 = true := by decide +kernel

/-- The jump destinations of the kernel. -/
def kerJDs : List Nat := [40162 + 4149, 40162 + 10276, 40162 + 10285, 40162 + 10314, 40162 + 11248] ++
  Hint.hintDests.map (40701 + ·)

theorem jd_ker : kerJDs.all (jds.contains ·) = true := by decide

section
variable (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO TOP N ps s).getD p 0) (hj : JdOK F)
include hc hj

theorem jdK (d : Nat) (h : d ∈ kerJDs) : F.toEnv.jd d = true := jdL F s hc hj _ jd_ker d h

/-- **The kernel of the deployed DFQ65G3** (`hraw`). -/
theorem g3Code_of_rt : Deep.G3Code F 40162 where
  entry := seg F s hc k_entry
  entryJ := byte F s hc k_entryJ
  dec := seg F s hc k_dec
  push := seg F s hc k_push
  pushJ := byte F s hc k_pushJ
  bodyD := jdK F s hc hj _ (by decide)
  bodyJ := byte F s hc k_bodyJ
  body := seg F s hc k_body
  bodyR := byte F s hc k_bodyR
  rejD := jdK F s hc hj _ (by decide)
  rejJ := byte F s hc k_rejJ
  rej := seg F s hc k_rej
  rejR := byte F s hc k_rejR
  otherD := jdK F s hc hj _ (by decide)
  otherJ := byte F s hc k_otherJ
  hint := seg F s hc k_hint
  hintJ := byte F s hc k_hintJ
  draw := seg F s hc k_draw
  drawJ := byte F s hc k_drawJ
  raw := seg F s hc k_raw
  rawJ := byte F s hc k_rawJ
  recD := jdK F s hc hj _ (by decide)
  recJ := byte F s hc k_recJ
  path := seg F s hc k_path
  liftD := jdK F s hc hj _ (by decide)
  liftJ := byte F s hc k_liftJ
  lift := seg F s hc k_lift
  adapt := seg F s hc k_adapt
  back := seg F s hc k_back
  backJ := byte F s hc k_backJ

/-- **The forward kernel in a frame running the deployed DFQ65G3.** -/
theorem kernelCode_of_rt (hself : F.self = s) (hs : s < 2 ^ 256) : Host.KernelCodeG3 F where
  disp := dispG_of_rt F s hc hj hself hs
  code := g3Code_of_rt F s hc hj
  hint := seg F s hc k_hintB
  dests := fun _ hp => jdK F s hc hj _ (List.mem_append_right _ (List.mem_map_of_mem hp))

end

end L3c.G3
