/- SPDX-License-Identifier: MIT
   L19e: **the code facts of the deployed DFQ44G3** (port of L18f/Code.lean without the host), read from the
   runtime that the constructor returns (`rtO G3.TOP G3.N G3.ps s`), in any frame that runs it with the EVM's
   JUMPDEST analysis. Every region is one kernel check of a segment of the runtime image (`segOK`, `natOK`,
   `pushOK`); every jump destination comes from the JUMPDEST chain of the whole runtime (`G3.chain_all`).
   * `disp_of_rt`, `kern_of_rt`: `Disp44G F` and `Kern44G3 F.toEnv` (dispatch, forward kernel at 37345);
   * `termRoute_of_rt`: `TermRoute44 F` (routes at 819/830/845, the ML-DSA-44 terminal at 18308);
   * `shakeRoute_of_rt`, `rawRoute_of_rt`: L4d's / L4e's routes (the same bytes as DFQ65G3/DFQ87G3);
   * `hcode_of_rt`: L4e's `Helper.G.HCode F sJds` (the inlined SHAKE helper [870, 18307)). -/
import L19e.Route
import L19e.Jd3
import L4e.World

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L19e.G3c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (JdOK nthB)
open L19e.G3 (TOP N ps jds chain_all)
open L3c (segOK natOK pushOK rtO codeAt_seg code_seg codeAt_push code_nat jd_of_chain_all)
open MLDSA.KS.L4d (ShakeRouteG routeA routeB)
open MLDSA.KS.L4e (RawRouteG routeR)
open L19e (Disp44G Kern44G3 selG44 kern44G3 jd44G3 TermRoute44 routeC44)

set_option maxRecDepth 200000

theorem r_p1 : pushOK TOP N ps 1 = true := by decide +kernel
theorem r_disp : segOK TOP N ps 33 ((assemble [Op.dup 1, Op.other 0x30, Op.other 0x14, Op.push 2 802]).map UInt8.toNat) = true := by
  decide +kernel
theorem r_b39 : segOK TOP N ps 39 [0x57] = true := by decide +kernel
theorem r_b802 : segOK TOP N ps 802 [0x5b] = true := by decide +kernel
theorem r_sel : segOK TOP N ps 803 ((assemble selG44).map UInt8.toNat) = true := by decide +kernel
theorem r_b818 : segOK TOP N ps 818 [0x57] = true := by decide +kernel
theorem r_b37345 : segOK TOP N ps 37345 [0x5b] = true := by decide +kernel
theorem r_kern : segOK TOP N ps 37345 kern44G3 = true := by decide +kernel
theorem r_rA : segOK TOP N ps 819 ((assemble routeA).map UInt8.toNat) = true := by decide +kernel
theorem r_b829 : segOK TOP N ps 829 [0x57] = true := by decide +kernel
theorem r_rB : segOK TOP N ps 830 ((assemble routeB).map UInt8.toNat) = true := by decide +kernel
theorem r_b838 : segOK TOP N ps 838 [0x57] = true := by decide +kernel
theorem r_b844 : segOK TOP N ps 844 [0x5b] = true := by decide +kernel
theorem r_rC : segOK TOP N ps 845 ((assemble routeC44).map UInt8.toNat) = true := by decide +kernel
theorem r_b855 : segOK TOP N ps 855 [0x57] = true := by decide +kernel
theorem r_b18307 : segOK TOP N ps 18307 [0x5b] = true := by decide +kernel
theorem r_b1129 : segOK TOP N ps 1129 [0x5b] = true := by decide +kernel
theorem r_rR : segOK TOP N ps 856 ((assemble routeR).map UInt8.toNat) = true := by decide +kernel
theorem r_b864 : segOK TOP N ps 864 [0x57] = true := by decide +kernel
theorem r_term : segOK TOP N ps 18308 QT44.templateB = true := by decide +kernel
theorem r_helper : natOK TOP N ps 870 17437 Helper.G.gN = true := by decide +kernel

theorem jd_more : ([802, 37345, 844, 18307, 1129, 870] ++ Helper.G.sJds).all (jds.contains ·) = true := by
  decide +kernel
theorem jd_kern : jd44G3.all (jds.contains ·) = true := by decide +kernel

theorem push_bytes (a : Nat) : (assemble (Dec.dispG a)).map UInt8.toNat =
    (assemble [Op.push 32 a]).map UInt8.toNat ++
      (assemble [Op.dup 1, Op.other 0x30, Op.other 0x14, Op.push 2 802]).map UInt8.toNat := by
  simp only [Dec.dispG, assemble, List.flatMap_cons, List.flatMap_nil, List.map_append, List.append_nil]

theorem push32_len (a : Nat) : ((assemble [Op.push 32 a]).map UInt8.toNat).length = 33 := by
  simp [assemble, enc, Evm.be_length]

section
variable (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO TOP N ps s).getD p 0) (hj : JdOK F)
include hc

theorem seg {a : Nat} {L : List Nat} (h : segOK TOP N ps a L = true) : CodeAt F.toEnv.code a L :=
  codeAt_seg TOP N ps s _ hc a L h

theorem byte {a b : Nat} (h : segOK TOP N ps a [b] = true) : F.toEnv.code a = b :=
  code_seg TOP N ps s _ hc a b h

include hj in
theorem jdL (L : List Nat) (hL : L.all (jds.contains ·) = true) : ∀ d ∈ L, F.toEnv.jd d = true :=
  jd_of_chain_all TOP N ps s F hc hj jds chain_all L hL

theorem push0 : CodeAt F.toEnv.code 0 ((assemble [Op.push 32 s]).map UInt8.toNat) :=
  codeAt_push TOP N ps s _ hc 1 r_p1

include hj in
/-- **The dispatch of DFQ44G3** (`Disp44G`) in a frame at the address of deployment. -/
theorem disp_of_rt (hself : F.self = s) (hs : s < 2 ^ 256) : Disp44G F where
  self := hself ▸ hs
  head := by
    rw [push_bytes, hself]
    apply MLDSA.KS.Deploy.codeAt_append
    · exact push0 F s hc
    · rw [push32_len]; exact seg F s hc r_disp
  headJ := byte F s hc r_b39
  selD := jdL F s hc hj _ jd_more _ (by decide)
  selJ := byte F s hc r_b802
  sel := seg F s hc r_sel
  selI := byte F s hc r_b818
  kerD := jdL F s hc hj _ jd_more _ (by decide)
  kerJ := byte F s hc r_b37345

include hj in
/-- **The forward kernel of DFQ44G3** (`Kern44G3`). -/
theorem kern_of_rt : Kern44G3 F.toEnv where
  code := seg F s hc r_kern
  jd := jdL F s hc hj _ jd_kern

include hj in
theorem termRoute_of_rt : TermRoute44 F where
  a := seg F s hc r_rA
  aJ := byte F s hc r_b829
  b := seg F s hc r_rB
  bJ := byte F s hc r_b838
  cD := jdL F s hc hj _ jd_more _ (by decide)
  cJ := byte F s hc r_b844
  c := seg F s hc r_rC
  cI := byte F s hc r_b855
  tD := jdL F s hc hj _ jd_more _ (by decide)
  tJ := byte F s hc r_b18307
  term := by rw [QT44.template_eq]; exact seg F s hc r_term

include hj in
theorem shakeRoute_of_rt : ShakeRouteG F where
  a := seg F s hc r_rA
  aJ := byte F s hc r_b829
  sD := jdL F s hc hj _ jd_more _ (by decide)
  sJ := byte F s hc r_b1129

include hj in
theorem rawRoute_of_rt : RawRouteG F where
  r := seg F s hc r_rR
  rJ := byte F s hc r_b864
  rD := jdL F s hc hj _ jd_more _ (by decide)

include hj in
theorem hcode_of_rt : Helper.G.HCode F Helper.G.sJds where
  code p h1 h2 := by
    have e := code_nat TOP N ps s _ hc 870 17437 Helper.G.gN r_helper (p - 870)
      (by simp only [Helper.G.gBase, Helper.G.gLen] at h1 h2; omega)
    rw [show 870 + (p - 870) = p by simp only [Helper.G.gBase] at h1; omega] at e
    rw [e]
    unfold nthB Helper.G.gByte
    simp only [Helper.G.gBase, Helper.G.gLen] at h1 h2 ⊢
    rw [show 870 + 17437 - 1 - p = 17437 - 1 - (p - 870) by omega, Nat.pow_mul]
  jd d hd := jdL F s hc hj _ jd_more d (List.mem_append_right _ hd)

end

end L19e.G3c
