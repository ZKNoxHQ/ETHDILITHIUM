/- SPDX-License-Identifier: MIT
   L9: audit of the hypotheses of the headline theorems (`#l9scan`).
   For every theorem of the project whose name matches the headline patterns, the command collects the
   head constants of its hypotheses that are project-defined structures or Prop-valued definitions, then
   closes the set under the fields of those structures (and the bodies of those definitions). For each
   collected constant it reports every binder that is implicit or strict-implicit inside a field type or
   a definition body: an auto-bound implicit (the `termImage` defect of L3/L2b) shows up as such a binder.
   It prints a summary line `L9 scan: <n> theorems, <m> hypothesis constants, <k> implicit binders` and
   one line per suspicious binder. -/
import Lean
set_option autoImplicit false

namespace L9.Scan
open Lean Meta Elab Command

def projectRoots : List Name := [`MLDSA, `L1b, `L1c, `L7, `L9, `Headline, `L4e, `L3c]

def inProject (env : Environment) (n : Name) : Bool :=
  match env.getModuleIdxFor? n with
  | some i => projectRoots.any fun r => r.isPrefixOf (env.header.moduleNames[i.toNat]!)
  | none => env.contains n  -- declared in the file being elaborated

def headline (n : Name) : Bool :=
  let s : String := match n with
    | .str _ s => s
    | _ => ""
  (s.startsWith "dfq65x2_verify" || s.startsWith "dfq65x2_correct" || s.startsWith "dfq65g2_" || s.startsWith "dfq65g3_" ||
   s.startsWith "wire_frontend" || s.startsWith "expandKey" || s.startsWith "helper_")
  && !n.isInternal

/-- Head constants of the hypotheses (binder types) of a type. -/
partial def hypHeads (ty : Expr) : MetaM (Array Name) := do
  forallTelescopeReducing ty fun xs _ => do
    let mut out := #[]
    for x in xs do
      let t ← inferType x
      if (← isProp t) then
        -- go under the ∀ of a Prop binder as well
        let t' ← forallTelescope t fun _ b => pure b
        for e in [t, t'] do
          if let some c := e.getAppFn.constName? then out := out.push c
    return out

/-- Implicit binders anywhere in an expression (name, binder info). -/
partial def implicitBinders (e : Expr) : Array (Name × String) :=
  let rec go (e : Expr) (acc : Array (Name × String)) : Array (Name × String) :=
    match e with
    | .forallE n t b bi =>
      let acc := if bi.isImplicit || bi.isStrictImplicit then acc.push (n, toString t) else acc
      go b (go t acc)
    | .lam n t b bi =>
      let acc := if bi.isImplicit || bi.isStrictImplicit then acc.push (n, toString t) else acc
      go b (go t acc)
    | .app f a => go a (go f acc)
    | .letE _ t v b _ => go b (go v (go t acc))
    | .mdata _ b => go b acc
    | .proj _ _ b => go b acc
    | _ => acc
  go e #[]

/-- Constants that a Prop structure or Prop definition refers to (field types / body), within the project. -/
def deps (env : Environment) (c : Name) : Array Name :=
  match env.find? c with
  | some ci =>
    let es : List Expr :=
      if isStructure env c then
        (getStructureFieldsFlattened env c (includeSubobjectFields := false)).toList.filterMap fun f =>
          (env.find? (c ++ f)).map (·.type)
      else match ci.value? with
        | some v => [v]
        | none => []
    (es.foldl (fun acc e => e.getUsedConstants.foldl (fun a n => if inProject env n then a.push n else a) acc) #[])
  | none => #[]

def isPropConst (c : Name) : MetaM Bool := do
  let env ← getEnv
  let some ci := env.find? c | return false
  match ci with
  | .inductInfo _ => forallTelescopeReducing ci.type fun _ b => return b.isProp
  | .defnInfo _ => forallTelescopeReducing ci.type fun _ b => return b.isProp
  | _ => return false

/-- The body to scan: for a structure, the types of its projections with the parameters instantiated. -/
def scanTargets (env : Environment) (c : Name) : List (String × Expr) :=
  if isStructure env c then
    (getStructureFieldsFlattened env c (includeSubobjectFields := false)).toList.filterMap fun f =>
      (env.find? (c ++ f)).map fun ci => (toString f, ci.type)
  else match env.find? c with
    | some ci => match ci.value? with
      | some v => [("body", v)]
      | none => []
    | none => []

/-- Strip the leading binders of a projection type: parameters of the structure and the instance argument. -/
def fieldBody (e : Expr) (nparams : Nat) : Expr :=
  let rec go : Nat → Expr → Expr
    | 0, e => e
    | n + 1, .forallE _ _ b _ => go n b
    | _, e => e
  go (nparams + 1) e

syntax (name := l9scan) "#l9scan" : command

@[command_elab l9scan] def elabScan : CommandElab := fun _ => do
  let env ← getEnv
  let thms := env.constants.fold (fun acc n ci =>
    match ci with
    | .thmInfo _ => if headline n && inProject env n then acc.push n else acc
    | _ => acc) (#[] : Array Name)
  let thms := thms.qsort (·.toString < ·.toString)
  let mut seen : Std.HashSet Name := {}
  let mut work : Array Name := #[]
  for t in thms do
    let hs ← liftTermElabM <| hypHeads (env.find? t).get!.type
    for h in hs do
      if inProject env h && !seen.contains h && (← liftTermElabM <| isPropConst h) then
        seen := seen.insert h; work := work.push h
  let mut i := 0
  while i < work.size do
    let c := work[i]!
    for d in deps env c do
      if !seen.contains d && (← liftTermElabM <| isPropConst d) then
        seen := seen.insert d; work := work.push d
    i := i + 1
  let mut flagged := 0
  let mut lines : Array String := #[]
  for c in work do
    let np : Nat := match env.find? c with
      | some (.inductInfo v) => v.numParams
      | _ => 0
    for (f, ty) in scanTargets env c do
      let body := if isStructure env c then fieldBody ty np else ty
      for (n, t) in implicitBinders body do
        flagged := flagged + 1
        lines := lines.push s!"IMPLICIT {c}.{f}: \{{n} : {t}}"
  for l in lines do logInfo l
  logInfo m!"L9 scan: {thms.size} theorems, {work.size} hypothesis constants, {flagged} implicit binders"
  logInfo m!"theorems: {thms.toList}"
  logInfo m!"constants: {work.toList}"

end L9.Scan
