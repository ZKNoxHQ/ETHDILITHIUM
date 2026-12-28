/- SPDX-License-Identifier: MIT
   L20b: **every field of the host environment of DFQ44G3 from the deployment, the tail as a hypothesis**
   (port of L18f/Env.lean's `hostEnvS_env`).

   * `TailRt44G3`: the tail of DFQ44G3 [50156, 58189) in every frame that runs the deployed runtime
     `rtO G3.TOP G3.N G3.ps s` with its JUMPDEST analysis is `TailSpec44G3S` (for every key and helper function).
     **This is the statement of L20a's `L20a.tailSpec44G3S_rt`** (L20a/Code.lean; L20a's `TailSpec44G3S` is
     `TailSpecAt44S E 50156 key Hm`, which unfolds to L20b's `TailSpec44G3S`). Here it is a hypothesis; at the merge
     of L20a and L20b it is discharged by `fun E s hc hjd key Hm => L20a.tailSpec44G3S_rt E s hc hjd key Hm`.
   * `selfCall_env`: `SelfCall44G E s L19e.KC44 (selfOfG V.cm)` (the Evm3 clause of `CallModelG.self`).
   * `hostEnvS_env`: `HostEnv44G3S E xs key L16i.hS s s s s L19e.KC44 (selfOfG V.cm) addr dir` from L19e's
     `Env44G` and `TailRt44G3` (host code `HC.hostCode_of_rt`, helper / terminal / self-calls from L19e/Calls,
     key fields from `KeyReg44G`). -/
import L20b.Code
import L20b.Verify
import L19e.Calls

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Deploy
open L3c (selfOfG rtO)
open L19e (Env44G)

/-- **The tail of the deployed DFQ44G3 runtime** (the statement of L20a's `tailSpec44G3S_rt`). -/
def TailRt44G3 : Prop :=
  ∀ (E : Env3) (s : Nat), (∀ p, E.toEnv.code p = (rtO L19e.G3.TOP L19e.G3.N L19e.G3.ps s).getD p 0) →
    (∀ d ∈ L19e.G3.jds, E.toEnv.jd d = true) → ∀ (key : Key) (Hm : List Nat → List Nat), TailSpec44G3S E key Hm

section
variable {E : Env3} {xs : Nat → Nat} {W : Codes} {s : Nat} {key : Key} {addr : Nat → Nat}
  {dir : Nat → List UInt8} (V : Env44G L19e.G3.TOP L19e.G3.N L19e.G3.ps E xs W s key addr dir)
include V

/-- **`SelfCall44G` of the deployed DFQ44G3.** -/
theorem selfCall_env : SelfCall44G E s L19e.KC44 (selfOfG V.cm) :=
  ⟨fun K => (V.selfFrame K).cd, fun K => (V.selfFrame K).size, L19e.selfKC V, fun K B m' h => V.selfRet3 K B m' h⟩

/-- **The tail of the deployed DFQ44G3**, from `TailRt44G3`. -/
theorem tail_env (TR : TailRt44G3) (Hm : List Nat → List Nat) : TailSpec44G3S E key Hm :=
  TR E s V.code (L19e.env3_jd V) key Hm

/-- **The host environment of the deployed DFQ44G3**, every field from `Env44G` but the tail (`TailRt44G3`). -/
theorem hostEnvS_env (TR : TailRt44G3) :
    HostEnv44G3S E xs key L16i.hS s s s s L19e.KC44 (selfOfG V.cm) addr dir where
  host := HC.hostCode_of_rt E s V.code V.jdOK V.selfLt256
  helper := L19e.helperCallM_env V
  self := selfCall_env V
  tail := tail_env V TR L16i.hS
  term := L19e.term_env V
  root := V.root
  rootSize := by have h := V.rootSize; rwa [V.root] at h
  addrLt := V.key.addrLt
  codeBytes := V.codeBytes
  dirTr := V.dirTr
  trLen := V.key.trLen
  slab := V.slabCall

end

end L20b
