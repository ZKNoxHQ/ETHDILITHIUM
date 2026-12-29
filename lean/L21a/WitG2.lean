/- SPDX-License-Identifier: MIT
   L21a: **the DFQ44G2 headline witnesses that L19e states only for DFQ44G3** (copies of L19e/Witness.lean's
   `dfq44g3_correct_fires`, `dfq44g3_correct_ctx_fires`, `dfq44g3_ctx_world_fires` on the G2 image: L19e's
   `init2_zero`, `deploy2_exists`, `world2`, `dfq44g2_correct_of`, `dfq44g2_correct_ctx_of`,
   `dfq44g2_correct_ctx_world_of`). Each one turns a verify theorem of the deployed DFQ44G2 into an instance of the
   headline on L19e's closed witness world (ACVP-44 key, zero 2,420-byte signature). -/
import L19e.Witness

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L21a.W2
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict)
open L15 (Ext World X0 wE)
open L3c (rtO)
open L19e (VerifyIff44G VerifyIff44GCtx)
open L19e.W (witW44 wK44 abiA abiB init2_zero sig0_length)

/-- **`dfq44g2_correct_of` fires on the closed witness**, for any verify theorem whose side condition holds on the
    zero signature. -/
theorem dfq44g2_correct_fires (P : Bytes → Prop)
    (hV : VerifyIff44G L19e.G2.TOP L19e.G2.N L19e.G2.ps L5j.K.pkLit L5j.K.keyLit P) (hP : P L5j.K.sig0) :
    ∃ (E : Env3) (xs : Nat → Nat) (msg : Bytes),
      (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 L5j.K.pkLit msg L5j.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 L5j.K.pkLit msg L5j.K.sig0 [] = some true) := by
  have hinit := L15.codeOf_initL L19e.G2.initCode _ init2_zero
  obtain ⟨hd, hk, K⟩ := witW44 L19e.G2.initCode L19e.G2.TOP L19e.G2.N L19e.G2.ps _ hinit
    (fun C D hv => L19e.deploy2_exists C D hv) L5j.K.keyLit L5j.trLit_length
  have Dp := L19e.world2 X0 wE 0 _ hinit 1 _ hd _ hk
  obtain ⟨A, hml, hm, hs⟩ := abiA X0 (wK44 (rtO L19e.G2.TOP L19e.G2.N L19e.G2.ps 1) L5j.K.keyLit) 1
  exact ⟨_, _, _, L19e.dfq44g2_correct_of _ _ P hV _ Dp.ctor _ _ Dp.ret _ Dp.inst _ _
    (L15.frame_runsCode _ _ _ _ _ _) (L16n.callModelG_topI _ _ _ _ _ _) (L15.frame_extCode _ _ _ _ _ _)
    (L16n.xsW_frame _) _ _ (L19e.keyReg_frame _ _ _ _ _ _ _ _ _ K) 96 128 _ _ (L15.abi3_frame _ _ _ _ _ _ _ _ _ _ A)
    hml hm hs (L15.frame_cdz _ _ _ _ _ _) hP⟩

/-- **`dfq44g2_correct_ctx_of` fires on the closed witness** (empty message and context, zero signature). -/
theorem dfq44g2_correct_ctx_fires (hV : VerifyIff44GCtx L19e.G2.TOP L19e.G2.N L19e.G2.ps L5j.K.pkLit L5j.K.keyLit) :
    ∃ (E : Env3) (xs : Nat → Nat),
      (Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 L5j.K.pkLit [] L5j.K.sig0 [] true) ∧
      (Ends5 E xs (.ret (wordBytes 1)) ↔ L7.AVerify .l44 L5j.K.pkLit [] L5j.K.sig0 [] = some true) := by
  have hinit := L15.codeOf_initL L19e.G2.initCode _ init2_zero
  obtain ⟨hd, hk, K⟩ := witW44 L19e.G2.initCode L19e.G2.TOP L19e.G2.N L19e.G2.ps _ hinit
    (fun C D hv => L19e.deploy2_exists C D hv) L5j.K.keyLit L5j.trLit_length
  have Dp := L19e.world2 X0 wE 0 _ hinit 1 _ hd _ hk
  obtain ⟨A, hm, hs, hc⟩ := abiB X0 (wK44 (rtO L19e.G2.TOP L19e.G2.N L19e.G2.ps 1) L5j.K.keyLit) 1
  exact ⟨_, _, L19e.dfq44g2_correct_ctx_of _ _ hV _ Dp.ctor _ _ Dp.ret _ Dp.inst _ _
    (L15.frame_runsCode _ _ _ _ _ _) (L16n.callModelG_topI _ _ _ _ _ _) (L15.frame_extCode _ _ _ _ _ _)
    (L16n.xsW_frame _) _ _ (L19e.keyReg_frame _ _ _ _ _ _ _ _ _ K) 128 160 224 192 _ _ _
    (L15.abi4_frame _ _ _ _ _ _ _ _ _ _ _ _ _ _ A) sig0_length (Nat.zero_le _) hm hs hc (L15.frame_cdz _ _ _ _ _ _)⟩

/-- **`dfq44g2_correct_ctx_world_of` fires on the closed world witness.** -/
theorem dfq44g2_ctx_world_fires (hV : VerifyIff44GCtx L19e.G2.TOP L19e.G2.N L19e.G2.ps L5j.K.pkLit L5j.K.keyLit) :
    ∃ (X : Ext) (w : World) (s : Nat) (I : List Nat) (v : Nat),
      L19e.WorldIff44 X w s I v L5j.K.pkLit [] L5j.K.sig0 [] (wordBytes 1) := by
  have hinit := L15.codeOf_initL L19e.G2.initCode _ init2_zero
  obtain ⟨hd, hk, K⟩ := witW44 L19e.G2.initCode L19e.G2.TOP L19e.G2.N L19e.G2.ps _ hinit
    (fun C D hv => L19e.deploy2_exists C D hv) L5j.K.keyLit L5j.trLit_length
  obtain ⟨A, hm, hs, hc⟩ := abiB X0 (wK44 (rtO L19e.G2.TOP L19e.G2.N L19e.G2.ps 1) L5j.K.keyLit) 1
  exact ⟨_, _, _, _, _, L19e.dfq44g2_correct_ctx_world_of _ _ hV X0 wE 0 _ hinit 1 _ hd _ hk _ _ K _ 0 128 160 224
    192 _ _ _ A sig0_length (Nat.zero_le _) hm hs hc⟩

end L21a.W2
