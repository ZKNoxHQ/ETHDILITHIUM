/- SPDX-License-Identifier: MIT
   L4e: kernel check of round 0 from pc 2200 on the state `mid0w` (see L4e/Mid.lean). -/
import L4e.Mid

set_option autoImplicit false

namespace MLDSA.KS.Helper.G
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem round0_restW : stepCheck C0 rawJds ((roundPieces 0).drop 2) 2200 (roundEnd 0) mid0w (outStackS 0) memS = true := by
  decide +kernel

end MLDSA.KS.Helper.G
