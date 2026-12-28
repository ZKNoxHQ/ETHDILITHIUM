/- SPDX-License-Identifier: MIT
   L13: each `*_unsat` theorem of `L13/Unsat.lean` has exactly the binders of the deprecated theorem it refutes:
   its type is the deprecated theorem's type with the conclusion replaced by `False` (checked up to
   alpha-equivalence; elaboration fails otherwise). -/
import L13.Unsat
import Lean.Elab.Command

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L13
open Lean Meta Elab Command

/-- The pairs (deprecated theorem, its refutation). -/
def unsatPairs : List (Name × Name) :=
  [(``MLDSA.KS.Helper.dfq65x2_verify_nist_code, ``L13.dfq65x2_verify_nist_code_unsat),
   (``MLDSA.KS.Helper.dfq65x2_verify_nist_code2, ``L13.dfq65x2_verify_nist_code2_unsat),
   (``MLDSA.KS.Helper.dfq65x2_verify_ctx_nist_code2, ``L13.dfq65x2_verify_ctx_nist_code2_unsat),
   (``MLDSA.KS.Helper.dfq65x2_verify_nist_code3, ``L13.dfq65x2_verify_nist_code3_unsat),
   (``MLDSA.KS.Helper.dfq65x2_verify_ctx_nist_code3, ``L13.dfq65x2_verify_ctx_nist_code3_unsat),
   (``L9.dfq65x2_verify_nist_deployed5, ``L13.dfq65x2_verify_nist_deployed5_unsat)]

run_cmd liftTermElabM do
  for (o, u) in unsatPairs do
    let env ← getEnv
    let some ci ← pure (env.find? o) | throwError "missing {o}"
    let some cu ← pure (env.find? u) | throwError "missing {u}"
    let expected ← forallTelescope ci.type fun xs _ => mkForallFVars xs (mkConst ``False)
    unless expected == cu.type do
      throwError "L13 binder mismatch: {u} is not {o} with conclusion False"
  logInfo m!"L13 match: {unsatPairs.length} refutations have the binders of their deprecated theorems"

end L13
