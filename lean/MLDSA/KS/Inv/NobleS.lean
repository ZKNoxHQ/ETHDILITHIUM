/- SPDX-License-Identifier: MIT
   Kernel checks: the butterfly of each stage touching each position, and
   the well-formedness of stages 2 to 7. -/
import MLDSA.KS.Inv.Noble0

namespace MLDSA.KS.Inv
open MLDSA MLDSA.KS

set_option maxRecDepth 100000 in
theorem stageOK_true : [2, 3, 4, 5, 6, 7].all stageOK = true := by decide +kernel

set_option maxRecDepth 100000 in
theorem wf2 : WellFormed (stageList 2) := by unfold WellFormed; decide +kernel
set_option maxRecDepth 100000 in
theorem wf3 : WellFormed (stageList 3) := by unfold WellFormed; decide +kernel
set_option maxRecDepth 100000 in
theorem wf4 : WellFormed (stageList 4) := by unfold WellFormed; decide +kernel
set_option maxRecDepth 100000 in
theorem wf5 : WellFormed (stageList 5) := by unfold WellFormed; decide +kernel
set_option maxRecDepth 100000 in
theorem wf6 : WellFormed (stageList 6) := by unfold WellFormed; decide +kernel
set_option maxRecDepth 100000 in
theorem wf7 : WellFormed (stageList 7) := by unfold WellFormed; decide +kernel


end MLDSA.KS.Inv
