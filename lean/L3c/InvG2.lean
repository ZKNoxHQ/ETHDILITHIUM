/- SPDX-License-Identifier: MIT
   L3c: the inlined inverse kernel of the deployed DFQ65G2: the bytes [52849, …) of the runtime are
   `invCode 3296` (checked in three chunks with L3b's `inl_append`, as `Deploy.RtInv` does for DFQ65X2). -/
import L3c.ImgG2
import MLDSA.KS.Deploy.RtInv
import MLDSA.KS.Deploy.RtCode

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q MLDSA.KS.Deploy

/-- The inlined body in three chunks (for any base of the z table). -/
theorem inlZ_split' (zs : Nat) :
    inlZ zs = inl (rowFZ zs) preOps ++ inl (rowFZ zs) colOpsAll ++ inl (rowFZ zs) tailBody := by
  have h1 : noCdlHead tailBody = true := by decide +kernel
  have h2 : noCdlHead colOpsAll = true := by decide +kernel
  unfold inlZ invBody
  rw [inl_append _ _ _ _ (Nat.le_refl _) h1, inl_append _ _ _ _ (Nat.le_refl _) h2]

def invPre (zs : Nat) : List Nat := (assemble (inl (rowFZ zs) preOps)).map UInt8.toNat
def invCol (zs : Nat) : List Nat := (assemble (inl (rowFZ zs) colOpsAll)).map UInt8.toNat
def invTail (zs : Nat) : List Nat := (assemble (inl (rowFZ zs) tailBody)).map UInt8.toNat

theorem invCode_split' (zs : Nat) :
    invCode zs = [0x5b] ++ (invPre zs ++ (invCol zs ++ (invTail zs ++ [0x96, 0x56]))) := by
  unfold invCode invPre invCol invTail
  rw [inlZ_split']
  simp only [assemble, List.flatMap_append, List.map_append, List.append_assoc, List.singleton_append]

theorem codeAt_app4 (code : Nat → Nat) (p : Nat) (A B C D E : List Nat) (hA : CodeAt code p A)
    (hB : CodeAt code (p + A.length) B) (hC : CodeAt code (p + A.length + B.length) C)
    (hD : CodeAt code (p + A.length + B.length + C.length) D)
    (hE : CodeAt code (p + A.length + B.length + C.length + D.length) E) :
    CodeAt code p (A ++ (B ++ (C ++ (D ++ E)))) := by
  apply codeAt_append _ _ _ _ hA
  apply codeAt_append _ _ _ _ hB
  apply codeAt_append _ _ _ _ hC
  apply codeAt_append _ _ _ _ hD
  exact hE

end L3c

namespace L3c.G2
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q MLDSA.KS.Deploy

theorem inv_pre : segOK TOP N ps 52850 (invPre 3296) = true ∧ (invPre 3296).length = 2786 := by decide +kernel
theorem inv_col : segOK TOP N ps (52850 + 2786) (invCol 3296) = true ∧ (invCol 3296).length = 2729 := by
  decide +kernel
theorem inv_tail : segOK TOP N ps (52850 + 2786 + 2729) (invTail 3296) = true ∧ (invTail 3296).length = 2294 := by
  decide +kernel
theorem inv_ends : segOK TOP N ps 52849 [0x5b] = true ∧ segOK TOP N ps (52850 + 2786 + 2729 + 2294) [0x96, 0x56] = true := by
  decide +kernel

/-- **The inlined inverse kernel of the deployed DFQ65G2.** -/
theorem deployed_invG2 (s : Nat) (code : Nat → Nat) (hc : ∀ p, code p = (rtO TOP N ps s).getD p 0) :
    CodeAt code 52849 (invCode 3296) := by
  rw [invCode_split']
  apply codeAt_app4
  · exact codeAt_seg TOP N ps s code hc _ _ inv_ends.1
  · exact codeAt_seg TOP N ps s code hc _ _ inv_pre.1
  · rw [inv_pre.2]; exact codeAt_seg TOP N ps s code hc _ _ inv_col.1
  · rw [inv_pre.2, inv_col.2]; exact codeAt_seg TOP N ps s code hc _ _ inv_tail.1
  · rw [inv_pre.2, inv_col.2, inv_tail.2]; exact codeAt_seg TOP N ps s code hc _ _ inv_ends.2

end L3c.G2
