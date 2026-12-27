/- SPDX-License-Identifier: MIT
   L16d: the host code (`HCode`) of the deployed DFS44G3C, read from the runtime that its constructor returns
   (`rtO TOP N ps s`, s the address of deployment, which is also impl, helper and forward44): each region is one
   kernel check of a segment of the runtime (`segOK`), the immutables are PUSH32 of s (`pushOK`), the key
   contract size ksz = 47723 and its directory offset kof = 47659 are PUSH2 operands, the jump destinations come from
   the JUMPDEST analysis of the whole runtime (`chain_all`). -/
import L16d.JdC
import L16d.HPaths

set_option autoImplicit false

namespace L16d.C
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Deploy L3c

theorem r_a : segOK TOP N ps 33 H.hA = true := by decide +kernel
theorem r_e : segOK TOP N ps 48416 H.hE = true := by decide +kernel
theorem r_f : segOK TOP N ps 48659 H.hF = true := by decide +kernel
theorem r_g : segOK TOP N ps 48696 H.hG = true := by decide +kernel
theorem r_h : segOK TOP N ps 48715 H.hH = true := by decide +kernel
theorem r_n : segOK TOP N ps 48725 H.hN = true := by decide +kernel
theorem r_ksz : segOK TOP N ps 48712 ((assemble [Op.push 2 47723]).map UInt8.toNat) = true := by decide +kernel
theorem r_kof : segOK TOP N ps 48722 ((assemble [Op.push 2 47659]).map UInt8.toNat) = true := by decide +kernel
theorem r_p1 : pushOK TOP N ps 1 = true := by decide +kernel
theorem r_p2 : pushOK TOP N ps 48627 = true := by decide +kernel
theorem r_p3 : pushOK TOP N ps 48664 = true := by decide +kernel
theorem jd_host : (19049 :: H.hostJD).all (jds.contains ·) = true := by decide

/-- **The host code of the deployed DFS44G3C** (impl = helper = forward44 = the address of deployment). -/
theorem hcode_of_rt (F : Env3) (s : Nat) (hc : ∀ p, F.toEnv.code p = (rtO TOP N ps s).getD p 0) (hj : JdOK F)
    (hs : s < 2 ^ 256) : H.HCode F s s s 47723 47659 where
  implLt := hs
  helperLt := hs
  fwLt := hs
  kszLt := by decide
  kofLt := by decide
  i0 := codeAt_push TOP N ps s _ hc 1 r_p1
  i48626 := codeAt_push TOP N ps s _ hc 48627 r_p2
  i48663 := codeAt_push TOP N ps s _ hc 48664 r_p3
  w48712 := codeAt_seg TOP N ps s _ hc _ _ r_ksz
  w48722 := codeAt_seg TOP N ps s _ hc _ _ r_kof
  a := codeAt_seg TOP N ps s _ hc _ _ r_a
  e := codeAt_seg TOP N ps s _ hc _ _ r_e
  f := codeAt_seg TOP N ps s _ hc _ _ r_f
  g := codeAt_seg TOP N ps s _ hc _ _ r_g
  h := codeAt_seg TOP N ps s _ hc _ _ r_h
  n := codeAt_seg TOP N ps s _ hc _ _ r_n
  jd := fun p hp => jd_of_chain_all TOP N ps s F hc hj jds chain_all _ jd_host p (List.mem_cons_of_mem _ hp)
  jtail := jd_of_chain_all TOP N ps s F hc hj jds chain_all _ jd_host 19049 List.mem_cons_self

end L16d.C
