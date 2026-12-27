/- SPDX-License-Identifier: MIT
   L2c: kernel check of round 0 from pc 1070 on the state `mid0w` (see T/Mid.lean). -/
import MLDSA.KS.Helper.T.Mid

namespace MLDSA.KS.Helper

theorem round0_restW : stepCheck C0 rawJds ((roundPieces 0).drop 2) 1070 (roundEnd 0) mid0w (outStackS 0) memS = true := by
  decide +kernel

end MLDSA.KS.Helper
