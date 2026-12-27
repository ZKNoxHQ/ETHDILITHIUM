/- SPDX-License-Identifier: MIT
   L16i port (tools/l16i_hk.py) of L4e/Round0W.lean to the helper of DFS44G3 at 1135 (pcs +5).
   L4e: kernel check of round 0 from pc 2205 on the state `mid0w` (see L4e/Mid.lean). -/
import L16i.HK.Mid

set_option autoImplicit false

namespace MLDSA.KS.Helper.GS
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem round0_restW : stepCheck C0 rawJds ((roundPieces 0).drop 2) 2205 (roundEnd 0) mid0w (outStackS 0) memS = true := by
  decide +kernel

end MLDSA.KS.Helper.GS
