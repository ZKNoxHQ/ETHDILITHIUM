/- SPDX-License-Identifier: MIT
   L18d: L18b's headlines of DFQ87G3 without the tail hypothesis.

   L18b's `HostEnv87G3` has a field `tail : TailSpec87G3 E key Hm`. For a frame that runs the deployed runtime
   image of DFQ87G3 (any immutables s) with its JUMPDESTs as jump destinations, that field is a theorem
   (`tailSpec87G3_rt`). `hostEnv87G3_of` builds L18b's environment from the other fields;
   `dfq87g3_verify_iff_full_T` / `dfq87g3_verify_iff_full_ctx_T` are L18b's `dfq87g3_verify_iff_full` /
   `dfq87g3_verify_iff_full_ctx` with `X` given as a function of the tail (a `HostEnv87G3` without its `tail`). -/
import L18d.Code
import L18b.CtxFull

set_option autoImplicit false
set_option linter.deprecated false

namespace L18d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict verdictC keccakF)
open L16i (hS)

/-- L18b's environment of DFQ87G3 from its fields other than the tail and the runtime image. -/
theorem hostEnv87G3_of {E : Env3} {xs : Nat → Nat} {key : Key} {Hm : List Nat → List Nat} {impl helper fw T : Nat}
    {KC : Env3 → Prop} {callee : List Nat → Env3} {addr : Nat → Nat} {dir : Nat → List UInt8} (s : Nat)
    (hc : ∀ p, E.toEnv.code p = (L3c.rtO L18c.G3.TOP L18c.G3.N L18c.G3.ps s).getD p 0)
    (hjd : ∀ d ∈ L18c.G3.jds, E.toEnv.jd d = true)
    (X : L18b.TailSpec87G3 E key Hm → L18b.HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir) :
    L18b.HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir :=
  X (tailSpec87G3_rt E s hc hjd key Hm)

/-- **L18b's `dfq87g3_verify_iff_full` without the tail hypothesis** (the frame runs the runtime image). -/
theorem dfq87g3_verify_iff_full_T (KC : Env3 → Prop) (FS : L18b.FwdSpec87G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (s : Nat)
    (hc : ∀ p, E.toEnv.code p = (L3c.rtO L18c.G3.TOP L18c.G3.N L18c.G3.ps s).getD p 0)
    (hjd : ∀ d ∈ L18c.G3.jds, E.toEnv.jd d = true)
    (X : L18b.TailSpec87G3 E key hS → L18b.HostEnv87G3 E xs key hS impl helper fw T KC callee addr dir)
    (RS : L18b.RefillSpec87G E key hS keccakF fw helper dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true :=
  L18b.dfq87g3_verify_iff_full KC FS pk key hkey hpk E xs impl helper fw T callee addr dir
    (hostEnv87G3_of s hc hjd X) RS po so msg sig A hml hm hs

/-- **L18b's `dfq87g3_verify_iff_full_ctx` without the tail hypothesis.** -/
theorem dfq87g3_verify_iff_full_ctx_T (KC : Env3 → Prop) (FS : L18b.FwdSpec87G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (s : Nat)
    (hc : ∀ p, E.toEnv.code p = (L3c.rtO L18c.G3.TOP L18c.G3.N L18c.G3.ps s).getD p 0)
    (hjd : ∀ d ∈ L18c.G3.jds, E.toEnv.jd d = true)
    (X : L18b.TailSpec87G3 E key hS → L18b.HostEnv87G3 E xs key hS impl helper fw T KC callee addr dir)
    (RS : L18b.RefillSpec87G E key hS keccakF fw helper dir) (M8 : L18b.Mu800Spec87G E xs hS key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hcc : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends5 E xs (.ret (verdictC true)) ↔ FIPS204.Verdict .l87 pk msg sig ctx true :=
  L18b.dfq87g3_verify_iff_full_ctx KC FS pk key hkey hpk E xs impl helper fw T callee addr dir
    (hostEnv87G3_of s hc hjd X) RS M8 po mo so co msg sig ctx A hsl hcl hm hs hcc

end L18d
