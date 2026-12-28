/- SPDX-License-Identifier: MIT
   L20a: **the code facts of the deployed DFQ44G2** (L19e/Code3.lean for the G2 runtime), read from the
   runtime that the constructor returns (`rtO G2.TOP G2.N G2.ps s`), in any frame that runs it with the EVM's
   JUMPDEST analysis. Every region is one kernel check of a segment of the runtime image (`segOK`, `natOK`,
   `pushOK`); every jump destination comes from the JUMPDEST chain of the whole runtime (`G2.chain_all`).
   The regions that the dispatch, route and helper facts read hold the same bytes in DFQ44G2 as in DFQ44G3 (each is
   checked here on the G2 image); the forward kernel differs: DFQ44G2's is DFQ44X2's moved to 37345 (`kern_of_rt`: `Kern44G2`, L20a/X2At.lean and L19e/H2*).
   * `disp_of_rt`, `kern_of_rt`: `Disp44G F` and `Kern44G2 F` (dispatch, forward kernel at 37345);
   * `termRoute_of_rt`: `TermRoute44 F` (routes at 819/830/845, the ML-DSA-44 terminal at 18308);
   * `shakeRoute_of_rt`, `rawRoute_of_rt`: L4d's / L4e's routes (the same bytes as DFQ65G3/DFQ87G3);
   * `hcode_of_rt`: L4e's `Helper.G.HCode F sJds` (the inlined SHAKE helper [870, 18307)). -/
import L19e.Route
import L19e.Jd2
import L19e.H2Kern
import L20a.X2At
import L4e.World

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L20a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (JdOK nthB)
open MLDSA.KS.Dec (selector sizeOps rejectOps)
open MLDSA.KS.Fwd (bodyB liftB)

/-- **The forward kernel of DFQ44G2 in a frame**: DFQ44X2's kernel at 37346 (after its JUMPDEST at 37345) and its
    hint decoder at 48867 (L19e's relocation of L5e's). -/
structure Kern44G2 (E : Env3) : Prop where
  code : X2Code44 E 37346
  hint : L19e.H2.HintCode44 E

namespace G2c
open L19e.G2 (TOP N ps jds chain_all)
open L3c (segOK natOK pushOK rtO codeAt_seg code_seg codeAt_push code_nat jd_of_chain_all)
open MLDSA.KS.L4d (ShakeRouteG routeA routeB)
open MLDSA.KS.L4e (RawRouteG routeR)
open L19e (Disp44G selG44 TermRoute44 routeC44)

set_option maxRecDepth 200000

theorem r_p1 : pushOK TOP N ps 1 = true := by decide +kernel
theorem r_disp : segOK TOP N ps 33 ((assemble [Op.dup 1, Op.other 0x30, Op.other 0x14, Op.push 2 802]).map UInt8.toNat) = true := by
  decide +kernel
theorem r_b39 : segOK TOP N ps 39 [0x57] = true := by decide +kernel
theorem r_b802 : segOK TOP N ps 802 [0x5b] = true := by decide +kernel
theorem r_sel : segOK TOP N ps 803 ((assemble selG44).map UInt8.toNat) = true := by decide +kernel
theorem r_b818 : segOK TOP N ps 818 [0x57] = true := by decide +kernel
theorem r_b37345 : segOK TOP N ps 37345 [0x5b] = true := by decide +kernel
theorem k_entry : segOK TOP N ps 37346 ((assemble (entryOpsX 37346)).map UInt8.toNat) = true := by decide +kernel
theorem k_entryJ : segOK TOP N ps (37346 + 8) [0x57] = true := by decide +kernel
theorem k_dec : segOK TOP N ps (37346 + 9) L5e.dec44B = true := by decide +kernel
theorem k_push : segOK TOP N ps (37346 + 4212) ((assemble [Op.push 2 (37346 + 10389)]).map UInt8.toNat) = true := by
  decide +kernel
theorem k_pushJ : segOK TOP N ps (37346 + 4215) [0x57] = true := by decide +kernel
theorem k_bodyJ : segOK TOP N ps (37346 + 4216) [0x5b] = true := by decide +kernel
theorem k_body : segOK TOP N ps (37346 + 4217) bodyB = true := by decide +kernel
theorem k_bodyR : segOK TOP N ps (37346 + 10388) [0xf3] = true := by decide +kernel
theorem k_rejJ : segOK TOP N ps (37346 + 10389) [0x5b] = true := by decide +kernel
theorem k_rej : segOK TOP N ps (37346 + 10390) ((assemble rejectOps).map UInt8.toNat) = true := by decide +kernel
theorem k_rejR : segOK TOP N ps (37346 + 10397) [0xf3] = true := by decide +kernel
theorem k_otherJ : segOK TOP N ps (37346 + 10398) [0x5b] = true := by decide +kernel
theorem k_hint : segOK TOP N ps (37346 + 10399) ((assemble (sizeOps 116 (37346 + 11521))).map UInt8.toNat) = true := by
  decide +kernel
theorem k_hintJ : segOK TOP N ps (37346 + 10406) [0x57] = true := by decide +kernel
theorem k_draw : segOK TOP N ps (37346 + 10407) ((assemble (sizeOps 160 (37346 + 10427))).map UInt8.toNat) = true := by
  decide +kernel
theorem k_drawJ : segOK TOP N ps (37346 + 10414) [0x57] = true := by decide +kernel
theorem k_raw : segOK TOP N ps (37346 + 10415) ((assemble (rawOpsX 37346)).map UInt8.toNat) = true := by decide +kernel
theorem k_rawJ : segOK TOP N ps (37346 + 10426) [0x56] = true := by decide +kernel
theorem k_recJ : segOK TOP N ps (37346 + 10427) [0x5b] = true := by decide +kernel
theorem k_path : segOK TOP N ps (37346 + 10428) L5e.draw44B = true := by decide +kernel
theorem k_liftJ : segOK TOP N ps (37346 + 11181) [0x5b] = true := by decide +kernel
theorem k_lift : segOK TOP N ps (37346 + 11182) liftB = true := by decide +kernel
theorem k_back : segOK TOP N ps (37346 + 11517) ((assemble [Op.push 2 (37346 + 4216)]).map UInt8.toNat) = true := by
  decide +kernel
theorem k_backJ : segOK TOP N ps (37346 + 11520) [0x56] = true := by decide +kernel
theorem k_hcode : segOK TOP N ps 48867 (Hint.asmN L19e.H2.pieces44.flatten) = true := by decide +kernel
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
/-- The jump destinations of the kernel paths (body, rejection, route, draw, lift) and of the hint decoder. -/
def jdK44G2 : List Nat := [37346 + 4216, 37346 + 10389, 37346 + 10398, 37346 + 10427, 37346 + 11181]

theorem jd_kern : (jdK44G2 ++ L19e.H2.hint44Dests).all (jds.contains ·) = true := by decide +kernel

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
/-- **The dispatch of DFQ44G2** (`Disp44G`) in a frame at the address of deployment. -/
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
/-- **The forward kernel of DFQ44G2** (`Kern44G2`): DFQ44X2's kernel at 37346, the hint decoder at 48867. -/
theorem kern_of_rt : Kern44G2 F where
  code :=
    { entry := seg F s hc k_entry
      entryJ := byte F s hc k_entryJ
      dec := seg F s hc k_dec
      push := seg F s hc k_push
      pushJ := byte F s hc k_pushJ
      bodyD := jdL F s hc hj _ jd_kern _ (by decide)
      bodyJ := byte F s hc k_bodyJ
      body := seg F s hc k_body
      bodyR := byte F s hc k_bodyR
      rejD := jdL F s hc hj _ jd_kern _ (by decide)
      rejJ := byte F s hc k_rejJ
      rej := seg F s hc k_rej
      rejR := byte F s hc k_rejR
      otherD := jdL F s hc hj _ jd_kern _ (by decide)
      otherJ := byte F s hc k_otherJ
      hint := seg F s hc k_hint
      hintJ := byte F s hc k_hintJ
      draw := seg F s hc k_draw
      drawJ := byte F s hc k_drawJ
      raw := seg F s hc k_raw
      rawJ := byte F s hc k_rawJ
      recD := jdL F s hc hj _ jd_kern _ (by decide)
      recJ := byte F s hc k_recJ
      path := seg F s hc k_path
      liftD := jdL F s hc hj _ jd_kern _ (by decide)
      liftJ := byte F s hc k_liftJ
      lift := seg F s hc k_lift
      back := seg F s hc k_back
      backJ := byte F s hc k_backJ }
  hint := ⟨seg F s hc k_hcode, fun p hp => jdL F s hc hj _ jd_kern p (List.mem_append_right _ hp)⟩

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

end G2c

end L20a
