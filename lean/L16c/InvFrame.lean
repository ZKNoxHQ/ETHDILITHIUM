/- SPDX-License-Identifier: MIT
   L16c: s_inv in the host frame (Evm3, EIP-8024): the region [39897, 48416) of the runtime is JUMPDEST,
   the bytes of `invProg`, JUMP; from 39898 the segment reaches the JUMP at 48415 with the stack and memory of
   `inv_run`. -/
import L16c.InvRun
set_option autoImplicit false

namespace L16c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deep

def invD : List DOp := invProg.map (TI.inst fun _ _ _ => 0)

theorem invB_eq : invB = [0x5b] ++ asmD invD ++ [0x56] := by decide +kernel
theorem invD_ok : invD.all okD = true := by decide +kernel
theorem invD_len : (asmD invD).length = 8517 := by decide +kernel

theorem invD_eq (C : Nat → Nat → Nat → Nat) : invProg.map (TI.inst C) = invD := by
  unfold invD
  apply List.map_congr_left
  intro t ht
  have hk : ∀ t ∈ invProg, ∃ x, t = .d x := by
    intro t ht
    have : (invProg.all fun t => match t with | .d _ => true | .key _ _ _ => false) = true := by decide +kernel
    have h := List.all_eq_true.mp this t ht
    cases t with
    | d x => exact ⟨x, rfl⟩
    | key _ _ _ => simp at h
  obtain ⟨x, rfl⟩ := hk t ht
  rfl

/-- **s_inv in the host frame.** If the code holds the region at 39897, the run from 39898 (after the
    JUMPDEST) on M, ret, residents reaches the JUMP at 48415 with ret, residents and the stores of the last
    stage (`lastSto` of the extracted words of L16a's `invN` of the junction words at ZS = 3264). -/
theorem inv_reach (E : Env3) (hc : CodeAt E.toEnv.code 39897 invB) (mem : Nat → Nat) (M ret : Nat)
    (acc : Nat → Nat) (R : List Nat) (rds msz : Nat) :
    ∃ msz', Reach3 E (.run ⟨39898, M :: ret :: (resV acc).reverse ++ R, mem, rds⟩, msz)
      (.run ⟨48415, ret :: (resV acc).reverse ++ R,
        mstoreAll mem (lastSto (fun v => extWord (S16a.invN (Dw mem) v) (slotOf v)) M), rds⟩, msz') := by
  have hc' : CodeAt E.toEnv.code 39898 (asmD invD) := by
    intro i hi
    rw [show 39898 + i = 39897 + (i + 1) by omega, hc (i + 1) (by rw [invB_eq]; simp; omega), invB_eq]
    rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.append_assoc, List.getElem?_append_right
      (by simp), List.getElem?_append_left (by simp; omega)]
    simp
  have hr := inv_run E.toEnv.cd (fun _ _ _ => 0) mem M ret acc R
  rw [invD_eq] at hr
  have := reach3_segP E invD invD_ok 39898 _ mem rds msz _ _ hc' hr
  rw [invD_len] at this
  exact this

end L16c
