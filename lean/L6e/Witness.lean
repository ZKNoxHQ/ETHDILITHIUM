/- SPDX-License-Identifier: MIT
   L6e: non-vacuity. The hypothesis of `nttTurn` / `nttLoop` on memory (the table _TW_WIRE at 0x160) is
   satisfiable: the memory holding the 80 words big-endian at 0x160 satisfies it. The new structures `Sim`
   and `Env` (Abs.lean, Ops.lean) are instantiated inside the proof of `nttTurn` (`hsim`) for every stack,
   calldata and memory meeting its hypotheses; the other hypotheses are bounds on stack words. -/
import L6e.Loop

set_option autoImplicit false

namespace L6e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-- Byte y of a memory holding _TW_WIRE at 0x160 (zero elsewhere). -/
def tabBytes (y : Nat) : Nat :=
  if 0x160 ≤ y ∧ y < 0xb60 then twWords.getD ((y - 0x160) / 32) 0 / 256 ^ (31 - (y - 0x160) % 32) % 256 else 0

theorem tabBytes_ok : ∀ j, j < 80 → wordAt tabBytes (0x160 + 32 * j) = twWords.getD j 0 := by
  decide +kernel

theorem table_hyp_satisfiable : ∃ mem : Nat → Nat, ∀ j, j < 80 → wordAt mem (0x160 + 32 * j) = twWords.getD j 0 :=
  ⟨tabBytes, tabBytes_ok⟩

end L6e
