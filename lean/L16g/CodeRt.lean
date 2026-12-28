/- SPDX-License-Identifier: MIT
   L16g: the code hypotheses of the tail (`TCode`, L16b's `Code44`, s_inv at 39897) hold for the runtimes that the
   constructors of DFS44G3 and DFS44G3C return (`rtO L16d.TOP N L16d.ps s`): one kernel check per region (`segOK`), the jump
   destinations from L16d's JUMPDEST chains. Non-vacuity of `tail_run`'s hypotheses. -/
import L16g.Tail
import L16d.CodeS
import L16d.CodeC

set_option autoImplicit false

namespace L16g.RtS
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deploy L3c
open L16d.S (N jds chain_all)

theorem r0 : segOK L16d.TOP N L16d.ps 19049 L16g.T.t0 = true := by decide +kernel
theorem r1 : segOK L16d.TOP N L16d.ps 19727 L16g.T.t1 = true := by decide +kernel
theorem r2 : segOK L16d.TOP N L16d.ps 20065 L16g.T.t2 = true := by decide +kernel
theorem r3 : segOK L16d.TOP N L16d.ps 20403 L16g.T.t3 = true := by decide +kernel
theorem r4 : segOK L16d.TOP N L16d.ps 20741 L16g.T.t4 = true := by decide +kernel
theorem r5 : segOK L16d.TOP N L16d.ps 21062 L16g.T.t5 = true := by decide +kernel
theorem r6 : segOK L16d.TOP N L16d.ps 21192 L16g.T.t6 = true := by decide +kernel
theorem r7 : segOK L16d.TOP N L16d.ps 21508 L16g.T.t7 = true := by decide +kernel
theorem r8 : segOK L16d.TOP N L16d.ps 21737 L16g.T.t8 = true := by decide +kernel
theorem r9 : segOK L16d.TOP N L16d.ps 21967 L16g.T.t9 = true := by decide +kernel
theorem r10 : segOK L16d.TOP N L16d.ps 22229 L16g.T.t10 = true := by decide +kernel
theorem r11 : segOK L16d.TOP N L16d.ps 22660 L16g.T.t11 = true := by decide +kernel
theorem r12 : segOK L16d.TOP N L16d.ps 23021 L16g.T.t12 = true := by decide +kernel
theorem rG : segOK L16d.TOP N L16d.ps 21062 L16b.guardB = true := by decide +kernel
theorem rD : segOK L16d.TOP N L16d.ps 23199 L16b.diffB = true := by decide +kernel
theorem rK : segOK L16d.TOP N L16d.ps 23302 L16b.kernB = true := by decide +kernel
theorem rI : segOK L16d.TOP N L16d.ps 39897 L16c.invB = true := by decide +kernel
theorem jd_tail : (23199 :: L16g.T.tailJD).all (jds.contains ·) = true := by decide

/-- **The code hypotheses of the tail hold for the deployed runtime of DFS44G3.** -/
theorem tail_code (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP N L16d.ps s).getD p 0) (hj : JdOK F) :
    L16g.T.TCode F ∧ L16b.Code44 F ∧ CodeAt F.toEnv.code 39897 L16c.invB := by
  have J := jd_of_chain_all L16d.TOP N L16d.ps s F hc hj jds chain_all _ jd_tail
  refine ⟨⟨fun p hp => J p (List.mem_cons_of_mem _ hp), codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r0, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r1, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r2, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r3, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r4, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r5, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r6, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r7, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r8, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r9, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r10, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r11, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r12⟩, ⟨codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ rG, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ rD, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ rK, J 23199 List.mem_cons_self⟩, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ rI⟩

end L16g.RtS

namespace L16g.RtC
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deploy L3c
open L16d.C (N jds chain_all)

theorem r0 : segOK L16d.TOP N L16d.ps 19049 L16g.T.t0 = true := by decide +kernel
theorem r1 : segOK L16d.TOP N L16d.ps 19727 L16g.T.t1 = true := by decide +kernel
theorem r2 : segOK L16d.TOP N L16d.ps 20065 L16g.T.t2 = true := by decide +kernel
theorem r3 : segOK L16d.TOP N L16d.ps 20403 L16g.T.t3 = true := by decide +kernel
theorem r4 : segOK L16d.TOP N L16d.ps 20741 L16g.T.t4 = true := by decide +kernel
theorem r5 : segOK L16d.TOP N L16d.ps 21062 L16g.T.t5 = true := by decide +kernel
theorem r6 : segOK L16d.TOP N L16d.ps 21192 L16g.T.t6 = true := by decide +kernel
theorem r7 : segOK L16d.TOP N L16d.ps 21508 L16g.T.t7 = true := by decide +kernel
theorem r8 : segOK L16d.TOP N L16d.ps 21737 L16g.T.t8 = true := by decide +kernel
theorem r9 : segOK L16d.TOP N L16d.ps 21967 L16g.T.t9 = true := by decide +kernel
theorem r10 : segOK L16d.TOP N L16d.ps 22229 L16g.T.t10 = true := by decide +kernel
theorem r11 : segOK L16d.TOP N L16d.ps 22660 L16g.T.t11 = true := by decide +kernel
theorem r12 : segOK L16d.TOP N L16d.ps 23021 L16g.T.t12 = true := by decide +kernel
theorem rG : segOK L16d.TOP N L16d.ps 21062 L16b.guardB = true := by decide +kernel
theorem rD : segOK L16d.TOP N L16d.ps 23199 L16b.diffB = true := by decide +kernel
theorem rK : segOK L16d.TOP N L16d.ps 23302 L16b.kernB = true := by decide +kernel
theorem rI : segOK L16d.TOP N L16d.ps 39897 L16c.invB = true := by decide +kernel
theorem jd_tail : (23199 :: L16g.T.tailJD).all (jds.contains ·) = true := by decide

/-- **The code hypotheses of the tail hold for the deployed runtime of DFS44G3C.** -/
theorem tail_code (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO L16d.TOP N L16d.ps s).getD p 0) (hj : JdOK F) :
    L16g.T.TCode F ∧ L16b.Code44 F ∧ CodeAt F.toEnv.code 39897 L16c.invB := by
  have J := jd_of_chain_all L16d.TOP N L16d.ps s F hc hj jds chain_all _ jd_tail
  refine ⟨⟨fun p hp => J p (List.mem_cons_of_mem _ hp), codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r0, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r1, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r2, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r3, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r4, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r5, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r6, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r7, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r8, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r9, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r10, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r11, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ r12⟩, ⟨codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ rG, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ rD, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ rK, J 23199 List.mem_cons_self⟩, codeAt_seg L16d.TOP N L16d.ps s _ hc _ _ rI⟩

end L16g.RtC
namespace L16g.RtS
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deploy L3c

/-- The frame whose code is the deployed runtime of DFS44G3 (s = 1) and every byte a jump destination. -/
def envW : Env3 :=
  ⟨⟨fun p => (rtO L16d.TOP L16d.S.N L16d.ps 1).getD p 0, fun _ => true, fun _ => 0, 0, fun _ _ => none⟩,
    0, 0, 0, fun _ => 0, fun _ => 0, fun _ _ => 0⟩

def memW (a : Nat) : Nat := if a = 0x87f then 128 else 0

/-- **Non-vacuity of `tail_run`'s hypotheses**: a frame running the deployed runtime and a memory meeting them. -/
theorem tail_hyps_witness : ∃ (F : Env3) (M : Nat → Nat), L16g.T.TCode F ∧ L16b.Code44 F ∧
    CodeAt F.toEnv.code 39897 L16c.invB ∧ (∀ x, M x < 256) ∧ (∀ x, 154 ≤ x → x < 160 → M x = 0) ∧
    wordAt M 0x860 = 128 := by
  obtain ⟨h1, h2, h3⟩ := tail_code envW 1 (fun _ => rfl) (fun _ _ => rfl)
  refine ⟨envW, memW, h1, h2, h3, fun x => ?_, fun x h1 h2 => ?_, ?_⟩
  · unfold memW; split <;> omega
  · unfold memW; rw [if_neg (by omega)]
  · decide

end L16g.RtS
