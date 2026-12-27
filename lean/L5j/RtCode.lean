/- SPDX-License-Identifier: MIT
   L5j: the code fields of `HostEnv44` (L5f/Verify44.lean) and `KernelCode44` (L5f/H44Decode.lean) from the
   runtime that the constructor of DFQ44X2 returns (`rtOut`, L5j/Deploy.lean), for a frame whose code is
   that runtime and whose jump destinations include the EVM's (`JdOK`):
   * `hostCode_of_rt`: `HostCode E s h hs s` (impl = fw = the address of deployment, helper, its hash);
   * `recCode_of_rt`: `RecCode44 E T` (the challenge stage with the terminal kernel T);
   * `deployed_glue`, `deployed_inv`, `gjd_rt`: the tail (glue, inlined inverse kernel, its jumps);
   * `kernelCode44_of_rt`: `KernelCode44 F` for a frame F of a call of the contract to itself. -/
import L5j.RtRegB
import L5f.Verify44

set_option autoImplicit false
set_option linter.deprecated false

namespace L5j
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (E JdOK)
open MLDSA.KS.H44 (HostCode KernelCode44 hostJD)
open MLDSA.KS.R44 (RecCode44 recJD)

theorem codeAt_append (code : Nat → Nat) (p : Nat) (A B : List Nat) (hA : CodeAt code p A)
    (hB : CodeAt code (p + A.length) B) : CodeAt code p (A ++ B) := by
  intro i hi
  by_cases h : i < A.length
  · rw [hA i h, List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.getElem?_append_left h]
  · rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega), ← List.getD_eq_getElem?_getD,
      show p + i = p + A.length + (i - A.length) by omega]
    exact hB _ (by simp only [List.length_append] at hi; omega)

theorem push32_len (a : Nat) : ((assemble [Op.push 32 a]).map UInt8.toNat).length = 33 := by
  simp [assemble, enc, MLDSA.KS.Deploy.be_length]

theorem dispX44_bytes (a : Nat) : (assemble (L5c.dispX44 a)).map UInt8.toNat =
    (assemble [Op.push 32 a]).map UInt8.toNat ++ [0x30, 0x14, 0x61, 0x03, 0xdd] := by
  simp only [L5c.dispX44, assemble, List.flatMap_cons, List.flatMap_nil, List.map_append, List.append_nil]
  rfl

section
variable (F : Env3) (h s hs T : Nat) (hc : ∀ p, F.toEnv.code p = (rtOut h s hs T).getD p 0) (hj : JdOK F)
include hc

theorem regC {L : List Nat} {b : Nat} (hr : regOK b L = true) : CodeAt F.toEnv.code b L :=
  codeAt_reg h s hs T _ hc L b hr

omit hj in
theorem deployed_glue : CodeAt F.toEnv.code 13267 MLDSA.KS.L5b.glueB44 := regC F h s hs T hc rk_glue

omit hj in
theorem deployed_inv : CodeAt F.toEnv.code 13636 (MLDSA.KS.L5b.invCode44 3328) := by
  rw [L5b.invCode44_deployed]
  exact regC F h s hs T hc rk_inv

include hj

theorem jdC (L : List Nat) (hL : L.all (rtJDs.contains ·) = true) : ∀ d ∈ L, F.toEnv.jd d = true :=
  jd_rt_all F h s hs T hc hj L hL

/-- **The host of DFQ44X2 in the deployed runtime.** -/
theorem hostCode_of_rt (hh : h < 2 ^ 256) (hsl : s < 2 ^ 256) (hhs : hs < 2 ^ 256) : HostCode F s h hs s where
  implLt := hsl
  helperLt := hh
  hashLt := hhs
  fwLt := hsl
  i0 := codeAt_push h s hs T 0 .self rt_push0 hsl _ hc
  i152 := codeAt_push h s hs T 152 .arg rt_push152 hh _ hc
  i448 := codeAt_push h s hs T 448 (.xh .arg) rt_push448 hhs _ hc
  i481 := codeAt_push h s hs T 481 .arg rt_push481 hh _ hc
  i766 := codeAt_push h s hs T 766 (.xh .arg) rt_push766 hhs _ hc
  i799 := codeAt_push h s hs T 799 .arg rt_push799 hh _ hc
  i21751 := codeAt_push h s hs T 21751 .self rt_push21751 hsl _ hc
  i21785 := codeAt_push h s hs T 21785 .arg rt_push21785 hh _ hc
  a := regC F h s hs T hc rk_hA
  k := regC F h s hs T hc rk_hK
  l := regC F h s hs T hc rk_hL
  h := regC F h s hs T hc rk_hH
  i := regC F h s hs T hc rk_hI
  j := regC F h s hs T hc rk_hJ
  m := regC F h s hs T hc rk_hM
  b := regC F h s hs T hc rk_hB
  c := regC F h s hs T hc rk_hC
  d := regC F h s hs T hc rk_hD
  e := regC F h s hs T hc rk_hE
  t := regC F h s hs T hc rk_hT
  f := regC F h s hs T hc rk_hF
  n := regC F h s hs T hc rk_hN
  o := regC F h s hs T hc rk_hO
  g := regC F h s hs T hc rk_hG
  p := regC F h s hs T hc rk_hP
  r := regC F h s hs T hc rk_hR
  s := regC F h s hs T hc rk_hS
  q := regC F h s hs T hc rk_hQ
  jd := jdC F h s hs T hc hj hostJD (by decide +kernel)
  jt := jdC F h s hs T hc hj [22040] (by decide +kernel) 22040 (List.mem_singleton.mpr rfl)
  jk := jdC F h s hs T hc hj [22087] (by decide +kernel) 22087 (List.mem_singleton.mpr rfl)

/-- **The challenge stage of DFQ44X2 in the deployed runtime**, with the terminal kernel T. -/
theorem recCode_of_rt (hT : T < 2 ^ 256) : RecCode44 F T where
  a := regC F h s hs T hc rk_recA
  imm := codeAt_push h s hs T 22146 (.var 0) rt_push22146 hT _ hc
  t := regC F h s hs T hc rk_recT
  b := regC F h s hs T hc rk_recB
  c := regC F h s hs T hc rk_recC
  jd := jdC F h s hs T hc hj recJD (by decide +kernel)
  jt := jdC F h s hs T hc hj [13267] (by decide +kernel) 13267 (List.mem_singleton.mpr rfl)

theorem gjd_rt : ∀ t ∈ ([13399, 13452, 13505, 13558, 13612, 13636] : List Nat), F.toEnv.jd t = true :=
  jdC F h s hs T hc hj _ (by decide +kernel)

/-- **The forward kernel of DFQ44X2 in a frame of a call of the contract to itself.** -/
theorem kernelCode44_of_rt (hself : F.self = s) (hsl : s < 2 ^ 256) : KernelCode44 F where
  disp :=
    { self := hself ▸ hsl
      head := by
        rw [dispX44_bytes, hself]
        refine codeAt_append _ 0 _ _ (codeAt_push h s hs T 0 .self rt_push0 hsl _ hc) ?_
        rw [push32_len]
        intro i hi
        have hi5 : i < 5 := by simp only [List.length_cons, List.length_nil] at hi; omega
        rw [Nat.zero_add, regC F h s hs T hc rk_dHead i (show i < 6 by omega)]
        have e : ([0x30, 0x14, 0x61, 0x03, 0xdd, 0x57] : List Nat) = [0x30, 0x14, 0x61, 0x03, 0xdd] ++ [0x57] := rfl
        rw [e, List.getD_eq_getElem?_getD, List.getElem?_append_left (show i < 5 from hi5),
          ← List.getD_eq_getElem?_getD]
      headJ := by
        have := regC F h s hs T hc rk_dHead 5 (by decide)
        simpa using this
      sel := regC F h s hs T hc rk_sel
      selD := jdC F h s hs T hc hj [989] (by decide +kernel) 989 (List.mem_singleton.mpr rfl)
      kerD := jdC F h s hs T hc hj [1009] (by decide +kernel) 1009 (List.mem_singleton.mpr rfl) }
  kern :=
    { kernA := regC F h s hs T hc rk_kernA
      body := regC F h s hs T hc rk_body
      kernB := regC F h s hs T hc rk_kernB
      jdOther := jdC F h s hs T hc hj [11408] (by decide +kernel) 11408 (List.mem_singleton.mpr rfl)
      jdLift := jdC F h s hs T hc hj [12191] (by decide +kernel) 12191 (List.mem_singleton.mpr rfl)
      jdBody := jdC F h s hs T hc hj [5226] (by decide +kernel) 5226 (List.mem_singleton.mpr rfl) }
  rj := jdC F h s hs T hc hj [11399] (by decide +kernel) 11399 (List.mem_singleton.mpr rfl)
  dj := jdC F h s hs T hc hj [11437] (by decide +kernel) 11437 (List.mem_singleton.mpr rfl)
  hd := jdC F h s hs T hc hj _ (by decide +kernel)

end

end L5j
