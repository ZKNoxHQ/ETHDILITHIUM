/- SPDX-License-Identifier: MIT
   The abstract run of the forward NTT body and its checks: definitions. -/
import MLDSA.KS.Fwd.Abs
import MLDSA.KS.Fwd.Stages0
import MLDSA.KS.Fwd.BodyData
import MLDSA.KS.Terminal

namespace MLDSA.KS.Fwd
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Term

/-- Lifts of the eight rows of input words (row = word / 8), as left by the
    response decoder (q + γ1 − f, f below 2^20) or by the challenge lift (a
    canonical coefficient): the interval covers both. -/
def loRow : List Int := [58662919, 17163094016, 17163094016, 0, 0, 0, 0, 0]
def hiRow : List Int := [67567624, 17171998721, 17171998721, 8904705, 8904705, 8904705, 8904705, 8904705]

def inVar (n : Nat) : Var := ⟨loRow.getD (n / 8) 0, hiRow.getD (n / 8) 0, PB ^ n, 1, 0⟩

/-- Words 32 and 33 carry the phase correction DELTA. -/
def inAV (n : Nat) : AV := if n = 32 ∨ n = 33 then .linD ⟨0, [(n, 1)]⟩ else .lin ⟨0, [(n, 1)]⟩

def s0 : AS := ⟨(List.range 64).map inVar, [], (List.range 64).map fun n => (32 * (n + 1), inAV n)⟩

def arunP : AS → List (List Op) → Option AS
  | s, [] => some s
  | s, P :: Ps =>
    match arun s P with
    | some s' => arunP s' Ps
    | none => none

/-- Output word n: lanes inside [0, bound n], and sigma n times a lane is
    the coefficient of the six forward stages at that position. -/
def outOK (s : AS) (n : Nat) : Bool :=
  match s.mem.lookup (32 * (n + 1)) with
  | some (.lin f) =>
    scopedT s.vars.length f.t &&
    decide (0 ≤ (iv s.vars f).1) && decide ((iv s.vars f).2 ≤ (bound n : Int)) &&
    decide ((iv s.vars f).2 < 18446744073709551616) &&
    decide (((sigma n : Int) * ((meanP s.vars f.t).2.2 + f.c)) % 8380417 = 0) &&
    decide ((meanP s.vars f.t).2.1 < PB) &&
    congP 64 (sigma n) (meanP s.vars f.t).1 ((gtab 6).getD n 0)
  | _ => false

def bodyOK : Bool :=
  match arunP s0 bodyParts with
  | some s => (List.range 64).all (outOK s)
  | none => false

end MLDSA.KS.Fwd
