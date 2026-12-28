/- SPDX-License-Identifier: MIT
   L16b: the frame hypothesis (the runtime bytes of the regions) and the segments in it. -/
import L16b.Bytes
import L16b.Code
import L16b.Run
set_option autoImplicit false

namespace L16b
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Deep

theorem kernB_eq : kernB = [0x5b] ++ asmD decProg ++ [0x5b] ++ asmD fwdProg ++ [0x56] := by decide +kernel

theorem guardB_eq : guardB = (assemble guardProg).map UInt8.toNat ++ [0x61, 0x5a, 0x9f, 0x57] := by decide +kernel

theorem diffB_eq : diffB = [0x5b] ++ (assemble diffProg).map UInt8.toNat ++ [0xf3] := by decide +kernel

theorem asmD_dec_len : (asmD decProg).length = 9327 := by decide +kernel
theorem asmD_fwd_len : (asmD fwdProg).length = 7265 := by decide +kernel

/-- A frame that executes the runtime of DFS44G3 (in the three regions used here) and whose valid jump
    destinations include the JUMPDEST `differs` at 23199. -/
structure Code44 (E : Env3) : Prop where
  guard : CodeAt E.toEnv.code 21062 guardB
  differs : CodeAt E.toEnv.code 23199 diffB
  kern : CodeAt E.toEnv.code 23302 kernB
  jdDiffers : E.toEnv.jd 23199 = true

/-- Non-vacuity: the frame whose code is the three regions. -/
def code44W (i : Nat) : Nat :=
  if 21062 ≤ i ∧ i < 21192 then guardB.getD (i - 21062) 0
  else if 23199 ≤ i ∧ i < 23210 then diffB.getD (i - 23199) 0
  else kernB.getD (i - 23302) 0

def env44W : Env3 := ⟨⟨code44W, fun _ => true, fun _ => 0, 0, fun _ _ => none⟩, 0, 0, 0, fun _ => 0, fun _ => 0, fun _ _ => 0⟩

theorem code44_witness : Code44 env44W := by
  have hg : guardB.length = 130 := by decide
  have hd : diffB.length = 11 := by decide
  refine ⟨?_, ?_, ?_, rfl⟩
  · intro i hi
    show code44W _ = _
    unfold code44W
    rw [if_pos (by omega), show 21062 + i - 21062 = i by omega]
  · intro i hi
    show code44W _ = _
    unfold code44W
    rw [if_neg (by omega), if_pos (by omega), show 23199 + i - 23199 = i by omega]
  · intro i _
    show code44W _ = _
    unfold code44W
    rw [if_neg (by omega), if_neg (by omega), show 23302 + i - 23302 = i by omega]

theorem codeAt_sub (code : Nat → Nat) (p : Nat) (A B C : List Nat) (h : CodeAt code p (A ++ B ++ C)) :
    CodeAt code (p + A.length) B := by
  intro i hi
  rw [Nat.add_assoc, h _ (by simp; omega)]
  rw [List.getD_eq_getElem?_getD, List.getD_eq_getElem?_getD, List.append_assoc,
    List.getElem?_append_right (by omega), Nat.add_sub_cancel_left, List.getElem?_append_left hi]

theorem codeAt_byte (code : Nat → Nat) (p : Nat) (L : List Nat) (h : CodeAt code p L) (i : Nat) (hi : i < L.length) :
    code (p + i) = L.getD i 0 := h i hi

namespace Code44
variable {E : Env3} (C : Code44 E)
include C

theorem dec_at : CodeAt E.toEnv.code 23303 (asmD decProg) := by
  have h := C.kern
  rw [kernB_eq, List.append_assoc, List.append_assoc] at h
  have := codeAt_sub _ 23302 [0x5b] (asmD decProg) _ (by rw [List.append_assoc]; exact h)
  exact this

theorem fwd_at : CodeAt E.toEnv.code 32631 (asmD fwdProg) := by
  have h := C.kern
  rw [kernB_eq] at h
  have := codeAt_sub _ 23302 ([0x5b] ++ asmD decProg ++ [0x5b]) (asmD fwdProg) [0x56] h
  simp only [List.length_append, asmD_dec_len] at this
  exact this

theorem byte_k (i b : Nat) (h : (decide (i < kernB.length) && kernB.getD i 0 == b) = true) :
    E.toEnv.code (23302 + i) = b := by
  simp only [Bool.and_eq_true, decide_eq_true_eq, beq_iff_eq] at h
  rw [C.kern i h.1, h.2]

theorem jd_dec : E.toEnv.code 23302 = 0x5b := C.byte_k 0 0x5b (by decide)
theorem jd_fwd : E.toEnv.code 32630 = 0x5b := C.byte_k 9328 0x5b (by decide)
theorem jump_fwd : E.toEnv.code 39896 = 0x56 := C.byte_k 16594 0x56 (by decide)

theorem guard_at : CodeAt E.toEnv.code 21062 ((assemble guardProg).map UInt8.toNat) := by
  have h := C.guard
  rw [guardB_eq] at h
  exact codeAt_sub _ 21062 [] _ [0x61, 0x5a, 0x9f, 0x57] (by simpa using h)

theorem guard_push : CodeAt E.toEnv.code 21188 [0x61, 0x5a, 0x9f] := by
  intro i hi
  have h := C.guard (126 + i) (by decide +revert)
  rw [show 21062 + (126 + i) = 21188 + i by omega] at h
  rw [h]
  simp at hi
  rcases (show i = 0 ∨ i = 1 ∨ i = 2 by omega) with rfl | rfl | rfl <;> decide

theorem guard_jumpi : E.toEnv.code 21191 = 0x57 := by
  have h := C.guard 129 (by decide)
  rw [h]; decide

theorem diff_jd : E.toEnv.code 23199 = 0x5b := by
  have h := C.differs 0 (by decide)
  rw [h]; decide

theorem diff_at : CodeAt E.toEnv.code 23200 ((assemble diffProg).map UInt8.toNat) := by
  have h := C.differs
  rw [diffB_eq] at h
  exact codeAt_sub _ 23199 [0x5b] _ [0xf3] h

theorem diff_ret : E.toEnv.code 23209 = 0xf3 := by
  have h := C.differs 10 (by decide)
  rw [h]; decide

end Code44

end L16b
