/- SPDX-License-Identifier: MIT
   L3b: the inlined inverse kernel of the deployed runtime. The bytes [13745, 21557) of the runtime are
   `invCode 3360` (Q/GlueBase.lean), the JUMPDEST, the inlined body `inlZ 3360` (Inv/InlineInv.lean) and
   SWAP7 JUMP. The kernel compares the image with the assembled body in three chunks: the prefix
   (`preOps`: header, octets, blocks 1 and 0), the eight columns (`colOpsAll`) and the tail (`tailBody`);
   `inl_append` splits the inlining at chunk boundaries that do not start with CALLDATALOAD. -/
import MLDSA.KS.Deploy.Rt

set_option linter.deprecated false

namespace MLDSA.KS.Deploy
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Inv MLDSA.KS.Q

/-- The list does not start with CALLDATALOAD. -/
def noCdlHead : List Op → Bool
  | .cdl :: _ => false
  | _ => true

theorem inl_pc (f : Nat → Nat) (w a : Nat) (L : List Op) :
    inl f (.push w a :: .cdl :: L) = .push 2 (f a) :: .mload :: inl f L := rfl

theorem inl_cons_ne (f : Nat → Nat) (op : Op) (L : List Op)
    (h : (∃ w a, op = .push w a) → noCdlHead L = true) : inl f (op :: L) = op :: inl f L := by
  cases op with
  | push w a =>
    have hL := h ⟨w, a, rfl⟩
    match L, hL with
    | [], _ => rfl
    | b :: L', hb =>
      cases b <;> first | rfl | simp [noCdlHead] at hb
  | _ => rfl

theorem inl_append (f : Nat → Nat) : ∀ (n : Nat) (A B : List Op), A.length ≤ n → noCdlHead B = true →
    inl f (A ++ B) = inl f A ++ inl f B
  | _, [], B, _, _ => rfl
  | 0, _ :: _, _, hn, _ => by simp at hn
  | n + 1, op :: A, B, hn, hB => by
    simp only [List.length_cons] at hn
    rcases A with _ | ⟨b, A'⟩
    · rw [List.cons_append, List.nil_append, inl_cons_ne f op B (fun _ => hB), inl_cons_ne f op [] (fun _ => rfl)]
      rfl
    · by_cases hc : (∃ w a, op = .push w a) ∧ b = .cdl
      · obtain ⟨⟨w, a, rfl⟩, rfl⟩ := hc
        rw [List.cons_append, List.cons_append, inl_pc, inl_pc,
          inl_append f n A' B (by simp only [List.length_cons] at hn; omega) hB]
        rfl
      · have hnc : ∀ T, (∃ w a, op = .push w a) → noCdlHead (b :: T) = true := fun T hp => by
          cases b <;> first | rfl | exact absurd ⟨hp, rfl⟩ hc
        rw [List.cons_append, List.cons_append, inl_cons_ne f op _ (hnc _), inl_cons_ne f op _ (hnc _),
          ← List.cons_append, inl_append f n (b :: A') B (by simp only [List.length_cons] at hn ⊢; omega) hB]
        rfl

/-- The inlined body in three chunks. -/
theorem inlZ_split : inlZ 3360 = inl (rowFZ 3360) preOps ++ inl (rowFZ 3360) colOpsAll ++ inl (rowFZ 3360) tailBody := by
  have h1 : noCdlHead tailBody = true := by decide +kernel
  have h2 : noCdlHead colOpsAll = true := by decide +kernel
  unfold inlZ invBody
  rw [inl_append _ _ _ _ (Nat.le_refl _) h1, inl_append _ _ _ _ (Nat.le_refl _) h2]

/-- Bytes of the chunks. -/
def invPreB : List Nat := (assemble (inl (rowFZ 3360) preOps)).map UInt8.toNat
def invColB : List Nat := (assemble (inl (rowFZ 3360) colOpsAll)).map UInt8.toNat
def invTailB : List Nat := (assemble (inl (rowFZ 3360) tailBody)).map UInt8.toNat

theorem invCode_split : invCode 3360 = 0x5b :: (invPreB ++ invColB ++ invTailB ++ [0x96, 0x56]) := by
  unfold invCode invPreB invColB invTailB
  rw [inlZ_split]
  simp only [assemble, List.flatMap_append, List.map_append, List.append_assoc]

theorem inv_pre : regOK 13746 invPreB = true ∧ invPreB.length = 2786 := by decide +kernel
theorem inv_col : regOK 16532 invColB = true ∧ invColB.length = 2729 := by decide +kernel
theorem inv_tail : regOK 19261 invTailB = true ∧ invTailB.length = 2294 := by decide +kernel
theorem inv_ends : regOK 13745 [0x5b] = true ∧ regOK 21555 [0x96, 0x56] = true := by decide +kernel

theorem regOK_invCode : regOK 13745 (invCode 3360) = true := by
  rw [invCode_split, show 0x5b :: (invPreB ++ invColB ++ invTailB ++ [0x96, 0x56]) =
    [0x5b] ++ (invPreB ++ (invColB ++ (invTailB ++ [0x96, 0x56]))) by simp [List.append_assoc]]
  rw [regOK_append, regOK_append, regOK_append, regOK_append, inv_pre.2, inv_col.2, inv_tail.2]
  simp only [List.length_singleton]
  rw [inv_ends.1, inv_pre.1, inv_col.1, inv_tail.1, inv_ends.2]
  rfl

/-- **The inlined inverse kernel of the deployed runtime**: a code function equal to the runtime that the
    constructor returns holds `invCode 3360` at 13745, whatever the immutables. -/
theorem deployed_inv (h s hs T : Nat) (code : Nat → Nat) (hc : ∀ p, code p = (rtOut h s hs T).getD p 0) :
    CodeAt code 13745 (invCode 3360) :=
  codeAt_reg h s hs T code hc _ _ regOK_invCode

end MLDSA.KS.Deploy
