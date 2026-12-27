/- SPDX-License-Identifier: MIT
   L3c: the constructor of DFQ65G2/G3 (solc's constructor with one immutable, `address(this)`).

   init code = `ctorB TOP off` (45 bytes) ++ the runtime image (TOP bytes). The constructor
   * stores the free-memory pointer, reverts if CALLVALUE ≠ 0 (JUMPI to 40: JUMPDEST PUSH0 DUP1 REVERT);
   * stores ADDRESS at 0x80, CODECOPY(0xa0, 45, TOP), MLOAD(0x80), and MSTOREs it at 0xa0 + 1 and 0xa0 + off;
   * RETURN(0xa0, TOP).
   No CREATE, no EXTCODEHASH, no KECCAK256, no constructor argument.

   This file holds the generic part: the memory after the run (`mm5`), and `readMem (mm5 …) 0xa0 TOP` is the
   runtime `rtO TOP N [1, off] s` (`out_eq`). The step-by-step runs are generated per contract (CtorG2/G3). -/
import L3c.Gen

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L3c
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Deploy

/-- The constructor of DFQ65G2/G3 for a runtime of TOP bytes whose second immutable is at off. -/
def ctorB (TOP off : Nat) : List Nat :=
  [0x60, 0xa0, 0x80, 0x60, 0x40, 0x52, 0x34, 0x60, 0x28, 0x57, 0x30, 0x60, 0x80, 0x52, 0x61, TOP / 256, TOP % 256,
   0x90, 0x81, 0x61, 0, 0x2d, 0x82, 0x39, 0x60, 0x80, 0x51, 0x81, 0x81, 0x81, 0x60, 1, 1, 0x52, 0x61, off / 256,
   off % 256, 1, 0x52, 0xf3, 0x5b, 0x5f, 0x80, 0xfd, 0xfe]

/-- The init code: the constructor, then the runtime image (0 past the end). -/
def initG (TOP off N : Nat) (p : Nat) : Nat := if p < 45 then (ctorB TOP off).getD p 0 else imgB TOP N (p - 45)

/-! The memory of the run. -/

def mm1 : Nat → Nat := writeMem (fun _ => 0) 0x40 (be32 0xa0)
def mm2 (s : Nat) : Nat → Nat := writeMem mm1 0x80 (be32 s)
def mm3 (TOP off N s : Nat) : Nat → Nat := writeMem (mm2 s) 0xa0 (codeBytes (initG TOP off N) 0x2d TOP)
/-- The word that MLOAD(0x80) reads back. -/
def vv (TOP off N s : Nat) : Nat := ofBE (readMem (mm3 TOP off N s) 0x80 32)
def mm4 (TOP off N s : Nat) : Nat → Nat := writeMem (mm3 TOP off N s) 0xa1 (be32 (vv TOP off N s))
def mm5 (TOP off N s : Nat) : Nat → Nat :=
  writeMem (mm4 TOP off N s) (0xa0 + off) (be32 (vv TOP off N s))

theorem be32_length (v : Nat) : (be32 v).length = 32 := by simp [be32]

theorem be32_getD (v k : Nat) (hk : k < 32) : (be32 v).getD k 0 = v / 256 ^ (31 - k) % 256 := by
  unfold be32
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hk]
  rfl

theorem be32_lt (v : Nat) : ∀ b ∈ be32 v, b < 256 := by
  intro b hb
  unfold be32 at hb
  obtain ⟨i, -, rfl⟩ := List.mem_map.mp hb
  exact Nat.mod_lt _ (by decide)

theorem writeMem_in (m : Nat → Nat) (a : Nat) (o : List Nat) (x : Nat) (h1 : a ≤ x) (h2 : x < a + o.length) :
    writeMem m a o x = o.getD (x - a) 0 := by
  unfold writeMem; rw [if_pos ⟨h1, h2⟩]

theorem writeMem_out (m : Nat → Nat) (a : Nat) (o : List Nat) (x : Nat) (h : x < a ∨ a + o.length ≤ x) :
    writeMem m a o x = m x := by
  unfold writeMem; rw [if_neg (by omega)]

theorem readMem_mm3 (TOP off N s : Nat) : readMem (mm3 TOP off N s) 0x80 32 = be32 s := by
  apply List.ext_getElem
  · simp [readMem, be32_length]
  · intro i h1 h2
    have hi : i < 32 := by simpa [readMem] using h1
    simp only [readMem, List.getElem_map, List.getElem_range]
    rw [mm3, writeMem_out _ _ _ _ (by omega), mm2, writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega),
      show 0x80 + i - 0x80 = i by omega, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]
    rfl

theorem vv_byte (TOP off N s k : Nat) (hk : k < 32) :
    vv TOP off N s / 256 ^ (31 - k) % 256 = s / 256 ^ (31 - k) % 256 := by
  unfold vv
  rw [readMem_mm3]
  have := nthB_ofBE (be32 s) (be32_lt s) k (by rw [be32_length]; exact hk)
  rw [be32_length, be32_getD s k hk] at this
  rw [← this]
  unfold nthB
  rw [show (256 : Nat) ^ (31 - k) = 2 ^ (8 * (32 - 1 - k)) by
    rw [show 32 - 1 - k = 31 - k by omega, Nat.pow_mul]]

/-- **The output of the constructor is the runtime with both immutables set to s**. -/
theorem out_eq (TOP off N s : Nat) (h1 : 33 ≤ off) :
    readMem (mm5 TOP off N s) 0xa0 TOP = rtO TOP N [1, off] s := by
  apply List.ext_getElem
  · simp [readMem, rtO_length]
  · intro i hi1 hi2
    have hi : i < TOP := by simpa [readMem] using hi1
    simp only [readMem, List.getElem_map, List.getElem_range]
    have e : (rtO TOP N [1, off] s)[i] = (rtO TOP N [1, off] s).getD i 0 := by
      rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi2]; rfl
    rw [e, rtO_getD _ _ _ _ _ hi]
    unfold outV
    by_cases ha : off ≤ i ∧ i < off + 32
    · have hf : [1, off].find? (inW i) = some off := by
        simp only [List.find?, inW]
        rw [show (decide (1 ≤ i) && decide (i < 1 + 32)) = false by
          simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]
        simp only [show (decide (off ≤ i) && decide (i < off + 32)) = true by
          simp only [Bool.and_eq_true, decide_eq_true_eq]; omega]
      rw [hf]
      simp only
      rw [mm5, writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega), be32_getD _ _ (by omega),
        show 0xa0 + i - (0xa0 + off) = i - off by omega, vv_byte _ _ _ _ _ (by omega)]
    · rw [mm5, writeMem_out _ _ _ _ (by rw [be32_length]; omega)]
      by_cases hb : 1 ≤ i ∧ i < 33
      · have hf : [1, off].find? (inW i) = some 1 := by
          simp only [List.find?, inW]
          simp only [show (decide (1 ≤ i) && decide (i < 1 + 32)) = true by
            simp only [Bool.and_eq_true, decide_eq_true_eq]; omega]
        rw [hf]
        simp only
        rw [mm4, writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega), be32_getD _ _ (by omega),
          show 0xa0 + i - 0xa1 = i - 1 by omega, vv_byte _ _ _ _ _ (by omega)]
      · have hf : [1, off].find? (inW i) = none := by
          simp only [List.find?, inW]
          rw [show (decide (1 ≤ i) && decide (i < 1 + 32)) = false by
            simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]
          rw [show (decide (off ≤ i) && decide (i < off + 32)) = false by
            simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]
        rw [hf]
        simp only
        rw [mm4, writeMem_out _ _ _ _ (by rw [be32_length]; omega), mm3,
          writeMem_in _ _ _ _ (by omega) (by simp [codeBytes]; omega), show 0xa0 + i - 0xa0 = i by omega]
        unfold codeBytes
        rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
        simp only [Option.map_some, Option.getD_some]
        unfold initG
        rw [if_neg (by omega), show 0x2d + i - 45 = i by omega, imgB, if_pos hi]

/-- JUMPI in the creation frame. -/
theorem step_jumpi (C : Ctx) (pc d c : Nat) (t : List Nat) (m : Nat → Nat) (made : List (Nat × List Nat))
    (h : C.code pc = 0x57) :
    gstep FI C (.run ⟨pc, d :: c :: t, m, made⟩) =
      if c = 0 then .run ⟨pc + 1, t, m, made⟩ else if isJD C.code d then .run ⟨d, t, m, made⟩ else .fail := by
  show (if FI.okC pc 1 then gbody FI C ⟨pc, d :: c :: t, m, made⟩ (C.code pc) else .fail) = _
  rw [h]
  rfl

/-- A frame that reaches a halted state returns only that. -/
theorem returns_of_reach (C : Ctx) (out : List Nat) (made : List (Nat × List Nat)) (r : Res (Nat → Nat))
    (hr : Reach FI C Deploy.start r) (hh : Halted r) (hret : Returns C out made) : r = .ret out made :=
  reach_halted_unique hr hret hh trivial

end L3c
