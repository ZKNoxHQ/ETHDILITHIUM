/- SPDX-License-Identifier: MIT
   L20b: **the host code facts of the deployed DFQ44G3** (port of L18f/Code.lean's `hostCode_of_rt`), read from
   the runtime that the constructor returns (`rtO G3.TOP G3.N G3.ps s`, L19e), in any frame that runs it with the
   EVM's JUMPDEST analysis. Every region is one kernel check of a segment of the runtime image (`segOK`,
   `pushOK`); every jump destination comes from L19e's JUMPDEST chain of the whole runtime (`G3.chain_all`).
   * `hostCode_of_rt`: `HostCode44G F s s s s` (host regions, the four immutables = s, host JUMPDESTs, the entry
     of the tail at 50156). -/
import L20b.HPaths
import L19e.Code3

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20b.HC
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (JdOK)
open L19e.G3 (TOP N ps jds chain_all)
open L3c (segOK pushOK rtO codeAt_seg codeAt_push jd_of_chain_all)

set_option maxRecDepth 200000

theorem r_hA : segOK TOP N ps 33 L20b.hA = true := by decide +kernel
theorem r_hE : segOK TOP N ps 58189 L20b.hE = true := by decide +kernel
theorem r_hS : segOK TOP N ps 58592 L20b.hS = true := by decide +kernel
theorem r_hF : segOK TOP N ps 58626 L20b.hF = true := by decide +kernel
theorem r_hN : segOK TOP N ps 59024 L20b.hN = true := by decide +kernel
theorem r_hL : segOK TOP N ps 59690 L20b.hL = true := by decide +kernel
theorem r_hW : segOK TOP N ps 60098 L20b.hW = true := by decide +kernel
theorem r_p1 : pushOK TOP N ps 1 = true := by decide +kernel
theorem r_p58560 : pushOK TOP N ps 58560 = true := by decide +kernel
theorem r_p58594 : pushOK TOP N ps 58594 = true := by decide +kernel
theorem r_p58992 : pushOK TOP N ps 58992 = true := by decide +kernel
theorem jd_host : L20b.hostJD.all (jds.contains ·) = true := by decide +kernel
theorem jd_tail : [50156].all (jds.contains ·) = true := by decide +kernel

section
variable (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO TOP N ps s).getD p 0) (hj : JdOK F)
include hc

theorem seg {a : Nat} {L : List Nat} (h : segOK TOP N ps a L = true) : CodeAt F.toEnv.code a L :=
  codeAt_seg TOP N ps s _ hc a L h

include hj in
theorem jdL (L : List Nat) (hL : L.all (jds.contains ·) = true) : ∀ d ∈ L, F.toEnv.jd d = true :=
  jd_of_chain_all TOP N ps s F hc hj jds chain_all L hL

include hj in
/-- **The host code of the deployed DFQ44G3** (impl = helper = fw = T = the address of deployment). -/
theorem hostCode_of_rt (hs : s < 2 ^ 256) : HostCode44G F s s s s where
  implLt := hs
  helperLt := hs
  fwLt := hs
  tLt := hs
  i0 := codeAt_push TOP N ps s _ hc 1 r_p1
  i58559 := codeAt_push TOP N ps s _ hc 58560 r_p58560
  i58593 := codeAt_push TOP N ps s _ hc 58594 r_p58594
  i58991 := codeAt_push TOP N ps s _ hc 58992 r_p58992
  a := seg F s hc r_hA
  e := seg F s hc r_hE
  s := seg F s hc r_hS
  f := seg F s hc r_hF
  n := seg F s hc r_hN
  l := seg F s hc r_hL
  w := seg F s hc r_hW
  jd := jdL F s hc hj _ jd_host
  jtail := jdL F s hc hj _ jd_tail _ (by decide)

end

end L20b.HC
