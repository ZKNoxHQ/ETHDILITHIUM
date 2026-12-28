/- SPDX-License-Identifier: MIT
   L3c: the code of the deployed DFQ65G3 that the host frame and the self-call frames need, read from the
   runtime that the constructor returns (`rtO TOP N ps s`, s the address of deployment): the host regions and
   their jump destinations (`HostCodeG`), the glue, the dispatch (`DispG`), the terminal, SHAKE and raw routes
   (L4d/L4e), the bytes [870, 18307) of the inlined SHAKE helper (`Helper.G.HCode`). Each region is one kernel
   check of a segment of the artifact's runtime (`segOK`, `natOK`); each jump destination comes from the
   JUMPDEST analysis of the whole runtime (`chain_all`). -/
import L3c.JdG3
import L4e.World

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c.G3
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deploy
open MLDSA.KS.L4d (TermRouteG ShakeRouteG routeA routeB routeC)
open MLDSA.KS.L4e (RawRouteG routeR HelperFrameG)

theorem r_gA : segOK TOP N ps 33 Host.tA = true := by decide +kernel
theorem r_gE : segOK TOP N ps 61200 Host.tE = true := by decide +kernel
theorem r_gN : segOK TOP N ps 61639 Host.tN = true := by decide +kernel
theorem r_glue : segOK TOP N ps 52846 Q.glueBG3 = true := by decide +kernel
theorem r_push1 : pushOK TOP N ps 1 = true := by decide +kernel
theorem r_push2 : pushOK TOP N ps 61607 = true := by decide +kernel
theorem r_disp : segOK TOP N ps 33 ((assemble [Op.dup 1, Op.other 0x30, Op.other 0x14, Op.push 2 802]).map UInt8.toNat) = true := by
  decide +kernel
theorem r_b39 : segOK TOP N ps 39 [0x57] = true := by decide +kernel
theorem r_b802 : segOK TOP N ps 802 [0x5b] = true := by decide +kernel
theorem r_sel : segOK TOP N ps 803 ((assemble Dec.selG).map UInt8.toNat) = true := by decide +kernel
theorem r_b818 : segOK TOP N ps 818 [0x57] = true := by decide +kernel
theorem r_b40161 : segOK TOP N ps 40161 [0x5b] = true := by decide +kernel
theorem r_rA : segOK TOP N ps 819 ((assemble routeA).map UInt8.toNat) = true := by decide +kernel
theorem r_b829 : segOK TOP N ps 829 [0x57] = true := by decide +kernel
theorem r_rB : segOK TOP N ps 830 ((assemble routeB).map UInt8.toNat) = true := by decide +kernel
theorem r_b838 : segOK TOP N ps 838 [0x57] = true := by decide +kernel
theorem r_b844 : segOK TOP N ps 844 [0x5b] = true := by decide +kernel
theorem r_rC : segOK TOP N ps 845 ((assemble routeC).map UInt8.toNat) = true := by decide +kernel
theorem r_b855 : segOK TOP N ps 855 [0x57] = true := by decide +kernel
theorem r_b18307 : segOK TOP N ps 18307 [0x5b] = true := by decide +kernel
theorem r_b1129 : segOK TOP N ps 1129 [0x5b] = true := by decide +kernel
theorem r_rR : segOK TOP N ps 856 ((assemble routeR).map UInt8.toNat) = true := by decide +kernel
theorem r_b864 : segOK TOP N ps 864 [0x57] = true := by decide +kernel
theorem r_term : natOK TOP N ps 18308 21853 imgNat = true := by decide +kernel
theorem r_helper : natOK TOP N ps 870 17437 Helper.G.gN = true := by decide +kernel

theorem jd_host : Host.hostJDT.all (jds.contains ·) = true := by decide
theorem jd_more : ([61846, 61930, 52846, 52949, 53012, 53075, 53138, 53201, 53264, 53364, 53388, 802, 40161, 844,
  18307, 1129, 870] ++ Helper.G.sJds).all (jds.contains ·) = true := by decide

theorem termImage_bytes : QTerm.termImage.map UInt8.toNat = imgLit := by
  rw [← imgLit_image, List.map_map]
  conv => rhs; rw [← List.map_id imgLit]
  apply List.map_congr_left
  intro x hx
  unfold imgLit at hx
  obtain ⟨i, -, rfl⟩ := List.mem_map.mp hx
  simp only [Function.comp_apply, id]
  exact Nat.mod_eq_of_lt (Nat.mod_lt _ (by decide))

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
theorem jdG (d : Nat) (h : jds.contains d = true) : F.toEnv.jd d = true :=
  jd_of_chain TOP N ps s F hc hj jds chain_all d (by simpa using h)

include hj in
theorem jdL (L : List Nat) (hL : L.all (jds.contains ·) = true) : ∀ d ∈ L, F.toEnv.jd d = true :=
  jd_of_chain_all TOP N ps s F hc hj jds chain_all L hL

theorem push0 : CodeAt F.toEnv.code 0 ((assemble [Op.push 32 s]).map UInt8.toNat) :=
  codeAt_push TOP N ps s _ hc 1 r_push1

include hj in
/-- **The host code of the deployed DFQ65G3** (impl = helper = the address of deployment). -/
theorem hostCode_of_rt (hs : s < 2 ^ 256) : Host.HostCodeT F s s where
  implLt := hs
  helperLt := hs
  i0 := push0 F s hc
  i61606 := codeAt_push TOP N ps s _ hc 61607 r_push2
  a := seg F s hc r_gA
  e := seg F s hc r_gE
  n := seg F s hc r_gN
  jd := jdL F s hc hj _ jd_host
  jt := jdL F s hc hj _ jd_more _ (by decide)
  jk := jdL F s hc hj _ jd_more _ (by decide)

include hj in
theorem dispG_of_rt (hself : F.self = s) (hs : s < 2 ^ 256) : Dec.DispG F where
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
  kerJ := byte F s hc r_b40161

include hj in
theorem termRoute_of_rt : TermRouteG F where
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
  term := by
    rw [termImage_bytes]
    intro i hi
    rw [imgLit_length] at hi
    rw [code_nat TOP N ps s _ hc 18308 21853 imgNat r_term i hi]
    unfold imgLit
    rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range (by unfold imgLen; omega)]
    rfl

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

include hj in
/-- **The helper frame of the deployed DFQ65G3** (L4e's `HelperFrameG`). -/
theorem helperFrame_of_rt : HelperFrameG F :=
  ⟨termRoute_of_rt F s hc hj, shakeRoute_of_rt F s hc hj, rawRoute_of_rt F s hc hj, hcode_of_rt F s hc hj⟩

end

end L3c.G3
