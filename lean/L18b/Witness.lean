/- SPDX-License-Identifier: MIT
   L18b: non-vacuity of the hypotheses introduced by L18b that are not discharged here.

   * `fwdSpec87G_none`: `FwdSpec87G KC` holds for the code predicate that no frame satisfies (the hypothesis is
     consistent); for the deployed runtime it is the conjunction of L18a's `fwd87g3_hints_noble`, `fwd87g3_resp`
     and `fwd87g3_draw` with `KC E := Disp87G E ∧ Kern87G3 E.toEnv` (see REPORT.md).
   * `stageTail87G_of_first`: `StageTail87G` holds for every challenge that the first block of the helper gives
     (`stageTail_first87G`), so the hypothesis `ST` of `dfq87g3_verify_gen` is satisfiable.
   * `refillSpec87G_sat` (L18b/Full.lean): `RefillSpec87G` for the helper function answering 136 zero bytes. -/
import L18b.Full

set_option autoImplicit false

namespace L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm3

/-- `FwdSpec87G` is consistent: it holds for the predicate that no frame satisfies. -/
theorem fwdSpec87G_none : FwdSpec87G (fun _ => False) where
  hint _ h := h.elim
  resp _ h := h.elim
  draw _ h := h.elim

/-- `StageTail87G` is satisfiable: it holds whenever the first block of the helper gives the challenge. -/
theorem stageTail87G_of_first (KC : Env3 → Prop) (FS : FwdSpec87G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir) (sg : Nat)
    (ct : List Nat) (c : Nat → Nat)
    (hc : sampleNoble .l87 (Rec.sgnOf (L16d.H.hOf Hm ct)) ((L16d.H.hOf Hm ct).drop 8) = some c) :
    StageTail87G E key Hm fw helper sg dir ct c :=
  stageTail_first87G KC FS key Hm E xs impl helper fw T callee addr dir X sg ct c hc

end L18b
