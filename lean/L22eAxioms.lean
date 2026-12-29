/- SPDX-License-Identifier: MIT -/
import L22e.MvAcc
import L22e.IvRes
import L22e.IvBlk
import L22e.IvCol
import L22e.IvLoop
import L22e.IvMain
-- Theorems of L22e: the arithmetic of ZKNOX_ethdilithium's _matvecRowDotMem (AccRM -> AccM) and
-- nttInvPhaseTailTb + inverse (TabM, AccM -> PhaseLane of NTT^-1 / 256), and L21d's ArithOK from the
-- two remaining per-routine obligations (tables, forward NTT).
-- Each must depend on propext, Classical.choice, Quot.sound at most.
set_option autoImplicit false
#print axioms L22e.arith_matvec
#print axioms L22e.arith_matvec_inverse
#print axioms L22e.ivResid_eq
#print axioms L22e.iv1Next_eq
#print axioms L22e.iv1Last_eq
#print axioms L22e.iv2Next_eq
#print axioms L22e.iv2Last_eq
#print axioms L22e.ivOut_spec
#print axioms L22e.arith_inv
#print axioms L22e.mvIvOK
#print axioms L22e.arithOK_of
#print axioms L22e.kernelSpecs_of
