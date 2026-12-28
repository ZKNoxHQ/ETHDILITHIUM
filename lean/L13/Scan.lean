/- SPDX-License-Identifier: MIT
   L13: a scan of every hypothesis structure and Prop definition of the project (`#l13scan`).

   L9's scan (`#l9scan`) covers the constants reachable from the headline theorems. This one takes every
   Prop-valued structure, inductive and definition declared in a project module that is loaded, and reports:
   - `IMPLICIT`: an implicit or strict-implicit binder inside a field type or a definition body (the shape of
     an auto-bound implicit, as `termImage` in L3/L2b);
   - `UNBOUNDED`: a field that quantifies over an input list (`List Nat`) and constrains `Env.call` with no
     upper bound `List.length _ < _` / `≤ _` written in the field (bounds hidden in a definition such as
     `CoveredLen` are not seen, so such fields are listed too). Those are the fields that produced the vacuity of `code`/`code2`/`code3`/
     `deployed5`/`VerifierCall`: a statement on every input, including lengths that wrap modulo 2^256. Each
     hit has to be read by hand: it is vacuous only if another hypothesis fixes the answer on the same huge
     inputs differently.
   Output: one line per hit and `L13 scan: <n> constants, <i> implicit binders, <u> unbounded call fields`. -/
import L9.Scan
set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L13.Scan
open Lean Meta Elab Command L9.Scan

def roots : List Name := [`MLDSA, `L1b, `L1c, `L7, `L9, `Headline, `L4c, `L4d, `L4e, `L5, `L5b, `L5c, `L5d, `L5e,
  `L5f, `L5g, `L3c, `L11, `L13]

def inProj (env : Environment) (n : Name) : Bool :=
  match env.getModuleIdxFor? n with
  | some i => roots.any fun r => r.isPrefixOf (env.header.moduleNames[i.toNat]!)
  | none => false

def listNat : Expr := mkApp (mkConst ``List [levelZero]) (mkConst ``Nat)

/-- A `∀ (_ : List Nat)` binder somewhere in the expression. -/
partial def hasListBinder : Expr → Bool
  | .forallE _ t b _ => t == listNat || hasListBinder t || hasListBinder b
  | .lam _ t b _ => hasListBinder t || hasListBinder b
  | .app f a => hasListBinder f || hasListBinder a
  | .mdata _ b => hasListBinder b
  | _ => false

def callName : Name := `MLDSA.KS.Evm2.Env.call

/-- An upper bound on a length: `a < b` or `a ≤ b` with `List.length` inside `a`. -/
partial def hasLenUpper : Expr → Bool
  | e@(.app f a) =>
    let fn := e.getAppFn
    let args := e.getAppArgs
    ((fn.isConstOf ``LT.lt || fn.isConstOf ``LE.le) && args.size == 4 &&
      (args[2]!).getUsedConstants.contains ``List.length) || hasLenUpper f || hasLenUpper a
  | .forallE _ t b _ => hasLenUpper t || hasLenUpper b
  | .lam _ t b _ => hasLenUpper t || hasLenUpper b
  | .mdata _ b => hasLenUpper b
  | _ => false

syntax (name := l13scan) "#l13scan" : command

@[command_elab l13scan] def elabScan : CommandElab := fun _ => do
  let env ← getEnv
  let cands := env.constants.fold (fun acc n ci =>
    if n.isInternal || !inProj env n then acc else
    match ci with
    | .inductInfo _ | .defnInfo _ => acc.push n
    | _ => acc) (#[] : Array Name)
  let cands := cands.qsort (·.toString < ·.toString)
  let mut nconst := 0
  let mut nimp := 0
  let mut nunb := 0
  let mut lines : Array String := #[]
  for c in cands do
    unless (← liftTermElabM <| isPropConst c) do continue
    -- skip auxiliary definitions (match_, proof_, eq_ lemmas are internal; instances are not Prop structures)
    nconst := nconst + 1
    let np : Nat := match env.find? c with
      | some (.inductInfo v) => v.numParams
      | _ => 0
    for (f, ty) in scanTargets env c do
      let body := if isStructure env c then fieldBody ty np else ty
      for (n, t) in implicitBinders body do
        nimp := nimp + 1
        lines := lines.push s!"IMPLICIT {c}.{f}: \{{n} : {t}}"
      if isStructure env c then
        let used := body.getUsedConstants
        if hasListBinder body && used.contains callName && !hasLenUpper body then
          nunb := nunb + 1
          lines := lines.push s!"UNBOUNDED {c}.{f}"
  for l in lines do logInfo l
  logInfo m!"L13 scan: {nconst} constants, {nimp} implicit binders, {nunb} unbounded call fields"

end L13.Scan
