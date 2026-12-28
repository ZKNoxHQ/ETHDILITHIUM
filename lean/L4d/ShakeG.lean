/- SPDX-License-Identifier: MIT
   L4d: the SHAKE256 route of DFQ65G2 and DFQ65G3, from pc 0 to the inlined helper.

   What the "trampoline" of L4b is: not an external helper and not a second frame. The host calls its
   own implementation (`helper`, the immutable `f1600Helper = address(this)`) with the marker word
   0xface6504 ‖ J. In that frame the kernel dispatch (`Dec.DispG`, then 819: DUP1 PUSH4 0xface6504 EQ
   PUSH2 1129 JUMPI) jumps to the JUMPDEST at 1129, and from 1130 on the runtime holds
   `shake/gen_f1600_65.py` build(32): the marker variant of L2's f1600_65 helper (SHAKE256 input at
   calldata offset 32, raw permutation at its own entry), its 58 label fixups moved by +1130
   (tools/ks_routeg_gen.py --check). The raw Keccak-f[1600] route (selector < 256, 800 bytes) jumps to
   870, a copy of the register prefix that jumps to RAW (1130 + 342).

   Proved here: the dispatch (`shake_dispatch`, from pc 0 to 1130 with the stack [0xface6504, self]
   and memory untouched) and the reduction `shake_of_route`: `HostEnvG(3).shake` follows from the
   Evm4 self-call model (`SelfCallG4`, the same modelling as `SelfCallG.ret` for frames that use
   MSTORE8) and `ShakeImgG`, a statement about the bytes of the inlined helper alone (a run of the
   frame from 1130). `ShakeImgG` for H = shakeK is the content of L2b/L2c/L2d ported to the image
   build(32) placed at 1130; that port is not done here. -/
import L4d.TermG
import MLDSA.KS.Evm4

set_option autoImplicit false

namespace MLDSA.KS.L4d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Dec

/-- The SHAKE256 route of the code: the test at 819 and the JUMPDEST at 1129. -/
structure ShakeRouteG (E : Env3) : Prop where
  a : CodeAt E.toEnv.code 819 ((assemble routeA).map UInt8.toNat)
  aJ : E.toEnv.code 829 = 0x57
  sD : E.toEnv.jd 1129 = true
  sJ : E.toEnv.code 1129 = 0x5b

/-- The selector of a marked SHAKE256 input. -/
theorem selector_mark (J : List Nat) : selector (cdOfL (wordBytes markG ++ J)) = 0xface6504 := by
  have hl : (wordBytes markG).length = 32 := by simp [wordBytes]
  have e : cdword (cdOfL (wordBytes markG ++ J)) 0 = cdword (cdOfL (wordBytes markG)) 0 := by
    unfold cdword
    apply Rec.wordAt_congr
    intro j hj
    simp only [cdOfL]
    rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left (by omega)]
  unfold selector
  rw [e]
  decide +kernel

/-- From pc 0 to the first byte of the inlined helper, for a marked input. -/
theorem shake_dispatch (E : Env3) (D : DispG E) (S : ShakeRouteG E) (hsel : selector E.toEnv.cd = 0xface6504)
    (mem : Nat → Nat) (rds : Nat) :
    Reach3 E (.run ⟨0, [], mem, rds⟩, 0) (.run ⟨1130, [0xface6504, E.self], mem, rds⟩, 0) := by
  have s1 := reach3_seg E (dispG E.self) (dispG_ok _ D.self) 0 [] mem rds 0 _ _ 0 D.head (dispG_run E _ mem)
  rw [dispG_len, if_pos rfl] at s1
  have s2 := reach3_step (st3_jumpi_yes E (0 + 39) 802 1 [E.self] mem rds 0 D.headJ (by decide) D.selD)
  have s3 := reach3_step (st3_jumpdest E 802 [E.self] mem rds 0 D.selJ)
  have s4 := reach3_seg E selG (seg3OK_sound selG (by decide)) (802 + 1) [E.self] mem rds 0 _ _ 0 D.sel
    (selG_run E _ mem)
  rw [show 802 + 1 + (assemble selG).length = 818 from rfl, hsel] at s4
  simp only [show ((0xface6501 : Nat) = 0xface6504) = False from propext ⟨by decide, False.elim⟩, if_false] at s4
  have s5 := reach3_step (st3_jumpi_no E 818 40161 [0xface6504, E.self] mem rds 0 D.selI)
  have s6 := reach3_seg E routeA (seg3OK_sound routeA (by decide)) (818 + 1) _ mem rds 0 _ _ 0 S.a
    (routeA_run E 0xface6504 E.self mem)
  rw [show 818 + 1 + (assemble routeA).length = 829 from rfl, if_pos rfl] at s6
  have s7 := reach3_step (st3_jumpi_yes E 829 1129 1 [0xface6504, E.self] mem rds 0 S.aJ (by decide) S.sD)
  have s8 := reach3_step (st3_jumpdest E 1129 [0xface6504, E.self] mem rds 0 S.sJ)
  exact reach3_trans s1 (reach3_trans s2 (reach3_trans s3 (reach3_trans s4 (reach3_trans s5
    (reach3_trans s6 (reach3_trans s7 s8))))))

/-- The self-calls in the frame model with MSTORE8 and return data (Evm4): a call of `helper` returns what
    its frame returns. Same modelling as `SelfCallG.ret` (an Evm3 run is an Evm4 run, `reach4_of_reach3`). -/
structure SelfCallG4 (E : Env3) (helper : Nat) (callee : List Nat → Env3) : Prop where
  ret4 : ∀ K B m' buf', Reach4 (callee K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') →
    E.toEnv.call helper K = some B

/-- What is left of the SHAKE256 helper: the inlined image, entered at 1130 with the marker word and the
    address on the stack and zero memory, returns `out`. A statement on the bytes from 1130 on only. -/
def ShakeImgG (F : Env3) (out : List Nat) : Prop :=
  ∀ buf, ∃ m' buf', Reach4 F ((.run ⟨1130, [0xface6504, F.self], fun _ => 0, 0⟩, 0), buf) ((.ret out, m'), buf')

/-- `HostEnvG.shake` / `HostEnvG3.shake` from the code route and the image run. -/
theorem shake_of_route (E : Env3) (helper : Nat) (callee : List Nat → Env3) (H : List Nat → List Nat)
    (hcd : ∀ K, (callee K).toEnv.cd = cdOfL K) (hD : ∀ K, DispG (callee K)) (hS : ∀ K, ShakeRouteG (callee K))
    (R : SelfCallG4 E helper callee) (himg : ∀ J, ShakeImgG (callee (wordBytes markG ++ J)) (H J)) :
    ∀ J, E.toEnv.call helper (wordBytes markG ++ J) = some (H J) := by
  intro J
  let K := wordBytes markG ++ J
  have hsel : selector (callee K).toEnv.cd = 0xface6504 := by rw [hcd]; exact selector_mark J
  have d := shake_dispatch (callee K) (hD K) (hS K) hsel (fun _ => 0) 0
  obtain ⟨buf, d4⟩ := reach4_of_reach3 (callee K) _ _ [] d (by intro h; cases h)
  obtain ⟨m', buf', r⟩ := himg J buf
  exact R.ret4 K (H J) m' buf' (reach4_trans d4 r)

end MLDSA.KS.L4d
