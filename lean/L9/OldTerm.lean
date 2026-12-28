/- SPDX-License-Identifier: MIT
   L9: the field `term` of L3's `RuntimeRest` and of L2b's `HostEnvC`, as they were elaborated before the
   L9 fix (`termImage` was not in scope, so Lean bound it as an implicit variable of the field):
     term : ∀ {termImage : List UInt8}, ∃ pad, ∀ I, E.toEnv.call T I = runCode (termImage ++ pad) I
   No frame satisfies it (`oldTerm_unsat`): with termImage = [0xfe] (INVALID) every call of T fails, with
   the terminal kernel's image the call returns. Hence every theorem with one of these structures as a
   hypothesis was vacuous before the fix. -/
import MLDSA.KS.Host.Verify
set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L9
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q

theorem run_failed (cd : Nat → UInt8) : ∀ P : List Op, run cd P .failed = .failed
  | [] => rfl
  | _ :: P => run_failed cd P

theorem exec_invalid (pad : List UInt8) (cd : Nat → UInt8) : exec ([0xfe] ++ pad) cd = .failed := by
  unfold exec
  show run cd (decode (pad.length + 1) (0xfe :: pad)) _ = _
  simp only [decode]
  exact run_failed cd _

theorem runCode_invalid (pad : List UInt8) (I : List Nat) : runCode ([0xfe] ++ pad) I = none := by
  unfold runCode
  rw [exec_invalid]

/-- **The old field `term` is unsatisfiable.** -/
theorem oldTerm_unsat (E : Env3) (T : Nat)
    (term : ∀ {termImage : List UInt8}, ∃ pad : List UInt8, ∀ I, E.toEnv.call T I = runCode (termImage ++ pad) I) :
    False := by
  obtain ⟨p1, h1⟩ := @term [0xfe]
  obtain ⟨p2, h2⟩ := @term QTerm.termImage
  have a := h1 []
  have b := h2 []
  rw [runCode_invalid] at a
  rw [Host.runCode_term, runCode_of _ _ _ (QTerm.term_exec _)] at b
  rw [a] at b
  cases b

end L9
