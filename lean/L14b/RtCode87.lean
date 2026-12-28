/- SPDX-License-Identifier: MIT
   L14b: the code fields of `HostEnv87` (L5k/Verify87.lean) and `KernelCode87` (L5k/Decode87.lean) from the
   runtime that the constructor of DFQ87X2 returns (`rtOut`, L14b/Deploy87.lean), for a frame whose code is
   that runtime and whose jump destinations include the EVM's (`JdOK`). Port of L5j/RtCode.lean.
   * `hostCode87_of_rt`: `HostCode87 E s h hs s T` (impl = fw = the address of deployment, helper, its hash,
     the terminal kernel T);
   * `deployed_glue87`, `deployed_inv87`, `gjd_rt87`: the tail (glue, inlined inverse kernel, its jumps);
   * `kernelCode87_of_rt`: `KernelCode87 F` for a frame F of a call of the contract to itself. -/
import L14b.RtReg87D
import L5k.Verify87

set_option autoImplicit false
set_option linter.deprecated false

namespace L14b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3
open MLDSA.KS.Deploy (E JdOK)
open MLDSA.KS.H87 (HostCode87 KernelCode87 hostJD hint87JD)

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

theorem dispX87_bytes (a : Nat) : (assemble (L5g.dispX87 a)).map UInt8.toNat =
    (assemble [Op.push 32 a]).map UInt8.toNat ++ [0x30, 0x14, 0x61, 0x03, 0xdd] := by
  simp only [L5g.dispX87, assemble, List.flatMap_cons, List.flatMap_nil, List.map_append, List.append_nil]
  rfl

section
variable (F : Env3) (h s hs T : Nat) (hc : ∀ p, F.toEnv.code p = (rtOut h s hs T).getD p 0) (hj : JdOK F)
include hc

theorem regC {L : List Nat} {b : Nat} (hr : regOK b L = true) : CodeAt F.toEnv.code b L :=
  codeAt_reg h s hs T _ hc L b hr

omit hj in
theorem deployed_glue87 : CodeAt F.toEnv.code 15507 MLDSA.KS.L5d.glueB87 := regC F h s hs T hc rk_glue

omit hj in
theorem deployed_inv87 : CodeAt F.toEnv.code 16187 (MLDSA.KS.L5d.invCode87 MLDSA.KS.L5d.ZS87) := by
  rw [L5d.invCode87_deployed]
  exact regC F h s hs T hc rk_inv

include hj

theorem jdC (L : List Nat) (hL : L.all (rtJDs.contains ·) = true) : ∀ d ∈ L, F.toEnv.jd d = true :=
  jd_rt_all F h s hs T hc hj L hL

/-- **The host of DFQ87X2 in the deployed runtime.** -/
theorem hostCode87_of_rt (hh : h < 2 ^ 256) (hsl : s < 2 ^ 256) (hhs : hs < 2 ^ 256) (hT : T < 2 ^ 256) :
    HostCode87 F s h hs s T where
  implLt := hsl
  helperLt := hh
  hashLt := hhs
  fwLt := hsl
  tLt := hT
  i0 := codeAt_push h s hs T 0 .self rt_push0 hsl _ hc
  i152 := codeAt_push h s hs T 152 .arg rt_push152 hh _ hc
  i448 := codeAt_push h s hs T 448 (.xh .arg) rt_push448 hhs _ hc
  i481 := codeAt_push h s hs T 481 .arg rt_push481 hh _ hc
  i766 := codeAt_push h s hs T 766 (.xh .arg) rt_push766 hhs _ hc
  i799 := codeAt_push h s hs T 799 .arg rt_push799 hh _ hc
  i22021 := codeAt_push h s hs T 22021 .arg rt_push22021 hh _ hc
  i22054 := codeAt_push h s hs T 22054 .self rt_push22054 hsl _ hc
  i22420 := codeAt_push h s hs T 22420 (.var 0) rt_push22420 hT _ hc
  a := regC F h s hs T hc rk_hA
  b := regC F h s hs T hc rk_hB
  c := regC F h s hs T hc rk_hC
  d := regC F h s hs T hc rk_hD
  e := regC F h s hs T hc rk_hE
  f := regC F h s hs T hc rk_hF
  s := regC F h s hs T hc rk_hS
  t := regC F h s hs T hc rk_hT
  u := regC F h s hs T hc rk_hU
  o := regC F h s hs T hc rk_hO
  l := regC F h s hs T hc rk_hL
  jd := jdC F h s hs T hc hj hostJD (by decide +kernel)
  jtail := jdC F h s hs T hc hj [15507] (by decide +kernel) 15507 (List.mem_singleton.mpr rfl)

theorem gjd_rt87 : ∀ t ∈ L5d.jd87, F.toEnv.jd t = true :=
  jdC F h s hs T hc hj _ (by decide +kernel)

/-- **The forward kernel of DFQ87X2 in a frame of a call of the contract to itself.** -/
theorem kernelCode87_of_rt (hself : F.self = s) (hsl : s < 2 ^ 256) : KernelCode87 F where
  disp :=
    { self := hself ▸ hsl
      head := by
        rw [dispX87_bytes, hself]
        refine codeAt_append _ 0 _ _ (codeAt_push h s hs T 0 .self rt_push0 hsl _ hc) ?_
        rw [push32_len]
        intro i hi
        have hi5 : i < 5 := by simp only [List.length_cons, List.length_nil] at hi; omega
        rw [Nat.zero_add, regC F h s hs T hc rk_dHead i (show i < 6 by omega)]
        show L5g.head87c0.getD i 0 = _
        have e : L5g.head87c0 = [0x30, 0x14, 0x61, 0x03, 0xdd] ++ [0x57] := rfl
        rw [e, List.getD_eq_getElem?_getD, List.getElem?_append_left (show i < 5 from hi5),
          ← List.getD_eq_getElem?_getD]
      headJ := by
        have := regC F h s hs T hc rk_dHead 5 (by decide)
        exact this
      sel := regC F h s hs T hc rk_sel
      selD := jdC F h s hs T hc hj [989] (by decide +kernel) 989 (List.mem_singleton.mpr rfl)
      kerD := jdC F h s hs T hc hj [1009] (by decide +kernel) 1009 (List.mem_singleton.mpr rfl) }
  kern :=
    { kernA := regC F h s hs T hc rk_kernA
      body := regC F h s hs T hc rk_body
      kernB := regC F h s hs T hc rk_kernB
      jdOther := jdC F h s hs T hc hj [11012] (by decide +kernel) 11012 (List.mem_singleton.mpr rfl)
      jdLift := jdC F h s hs T hc hj [12174] (by decide +kernel) 12174 (List.mem_singleton.mpr rfl)
      jdBody := jdC F h s hs T hc hj [4830] (by decide +kernel) 4830 (List.mem_singleton.mpr rfl) }
  rj := jdC F h s hs T hc hj [11003] (by decide +kernel) 11003 (List.mem_singleton.mpr rfl)
  dj := jdC F h s hs T hc hj [11041] (by decide +kernel) 11041 (List.mem_singleton.mpr rfl)
  hd := jdC F h s hs T hc hj _ (by decide +kernel)

end

end L14b
