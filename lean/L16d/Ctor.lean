/- SPDX-License-Identifier: MIT
   L16d: the constructor of DFS44G3 and DFS44G3C (solc's constructor with three immutables, all `address(this)`:
   `f1600Helper`, `terminal`, `forward44`). The two artifacts have the same 68 constructor bytes.

   init code = `ctorS` (68 bytes) ++ the runtime image (TOP = 51091 bytes). The constructor
   * stores the free-memory pointer 0xe0, reverts if CALLVALUE ≠ 0 (JUMPI to 63: JUMPDEST PUSH0 DUP1 REVERT);
   * stores ADDRESS at 0x80, 0xa0 and 0xc0, then CODECOPY(0xe0, 68, TOP);
   * MLOAD(0x80) and MSTOREs it at 0xe0 + 1 and 0xe0 + 48627 (`f1600Helper`), MLOAD(0xa0) and drops it (`terminal`,
     unused by the runtime), MLOAD(0xc0) and MSTOREs it at 0xe0 + 48664 (`forward44`);
   * RETURN(0xe0, TOP).
   No CREATE, no EXTCODEHASH, no KECCAK256, no constructor argument.

   This file holds the generic part: the memory after the run (`m8`), and `readMem (m8 N s) 0xe0 TOP` is the
   runtime `rtO TOP N ps s` (`out_eq`). The step-by-step run is generated (CtorRun). -/
import L3c.Ctor

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option maxRecDepth 200000
set_option linter.deprecated false

namespace L16d
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Deploy L3c

/-- The length of the runtime. -/
def TOP : Nat := 51091

/-- The places of the three immutables in the runtime (operands of PUSH32). -/
def ps : List Nat := [1, 48627, 48664]

/-- The constructor of DFS44G3 / DFS44G3C. -/
def ctorS : List Nat :=
  [0x60, 0xe0, 0x80, 0x60, 0x40, 0x52, 0x34, 0x60, 0x3f, 0x57, 0x30, 0x60, 0x80, 0x52, 0x30, 0x60, 0xa0, 0x52,
   0x30, 0x60, 0xc0, 0x52, 0x61, 0xc7, 0x93, 0x90, 0x81, 0x61, 0x00, 0x44, 0x82, 0x39, 0x60, 0x80,
   0x51, 0x81, 0x81, 0x81, 0x60, 0x01, 0x01, 0x52, 0x61, 0xbd, 0xf3, 0x01, 0x52, 0x60, 0xa0, 0x51, 0x81,
   0x50, 0x50, 0x60, 0xc0, 0x51, 0x81, 0x61, 0xbe, 0x18, 0x01, 0x52, 0xf3, 0x5b, 0x5f, 0x80, 0xfd, 0xfe]

/-- The init code: the constructor, then the runtime image N (0 past the end). -/
def initS (N : Nat) (p : Nat) : Nat := if p < 68 then ctorS.getD p 0 else imgB TOP N (p - 68)

/-! The memory of the run. -/

def m1 : Nat → Nat := writeMem (fun _ => 0) 0x40 (be32 0xe0)
def m2 (s : Nat) : Nat → Nat := writeMem m1 0x80 (be32 s)
def m3 (s : Nat) : Nat → Nat := writeMem (m2 s) 0xa0 (be32 s)
def m4 (s : Nat) : Nat → Nat := writeMem (m3 s) 0xc0 (be32 s)
def m5 (N s : Nat) : Nat → Nat := writeMem (m4 s) 0xe0 (codeBytes (initS N) 0x44 TOP)
/-- The word that MLOAD(0x80) reads back. -/
def vS (N s : Nat) : Nat := ofBE (readMem (m5 N s) 0x80 32)
def m6 (N s : Nat) : Nat → Nat := writeMem (m5 N s) 0xe1 (be32 (vS N s))
def m7 (N s : Nat) : Nat → Nat := writeMem (m6 N s) 0xbed3 (be32 (vS N s))
/-- The word that MLOAD(0xa0) reads (dropped). -/
def uS (N s : Nat) : Nat := ofBE (readMem (m7 N s) 0xa0 32)
/-- The word that MLOAD(0xc0) reads back. -/
def wS (N s : Nat) : Nat := ofBE (readMem (m7 N s) 0xc0 32)
def m8 (N s : Nat) : Nat → Nat := writeMem (m7 N s) 0xbef8 (be32 (wS N s))

theorem readMem_word (m : Nat → Nat) (a : Nat) (s : Nat) (h : ∀ i, i < 32 → m (a + i) = (be32 s).getD i 0) :
    readMem m a 32 = be32 s := by
  apply List.ext_getElem
  · simp [readMem, be32_length]
  · intro i h1 h2
    have hi : i < 32 := by simpa [readMem] using h1
    simp only [readMem, List.getElem_map, List.getElem_range]
    rw [h i hi, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2]
    rfl

theorem ofBE_byte (s k : Nat) (hk : k < 32) :
    ofBE (be32 s) / 256 ^ (31 - k) % 256 = s / 256 ^ (31 - k) % 256 := by
  have := nthB_ofBE (be32 s) (be32_lt s) k (by rw [be32_length]; exact hk)
  rw [be32_length, be32_getD s k hk] at this
  rw [← this]
  unfold nthB
  rw [show (256 : Nat) ^ (31 - k) = 2 ^ (8 * (32 - 1 - k)) by
    rw [show 32 - 1 - k = 31 - k by omega, Nat.pow_mul]]

theorem readMem_m5_80 (N s : Nat) : readMem (m5 N s) 0x80 32 = be32 s := by
  apply readMem_word
  intro i hi
  rw [m5, L3c.writeMem_out _ _ _ _ (by omega), m4, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega), m3,
    L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega), m2, L3c.writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega),
    show 0x80 + i - 0x80 = i by omega]

theorem readMem_m7_c0 (N s : Nat) : readMem (m7 N s) 0xc0 32 = be32 s := by
  apply readMem_word
  intro i hi
  rw [m7, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega), m6, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega),
    m5, L3c.writeMem_out _ _ _ _ (by omega), m4, L3c.writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega),
    show 0xc0 + i - 0xc0 = i by omega]

theorem vS_byte (N s k : Nat) (hk : k < 32) : vS N s / 256 ^ (31 - k) % 256 = s / 256 ^ (31 - k) % 256 := by
  unfold vS; rw [readMem_m5_80]; exact ofBE_byte s k hk

theorem wS_byte (N s k : Nat) (hk : k < 32) : wS N s / 256 ^ (31 - k) % 256 = s / 256 ^ (31 - k) % 256 := by
  unfold wS; rw [readMem_m7_c0]; exact ofBE_byte s k hk

attribute [local irreducible] TOP in
/-- **The output of the constructor is the runtime with its three immutables set to s**. -/
theorem out_eq (N s : Nat) : readMem (m8 N s) 0xe0 TOP = rtO TOP N ps s := by
  apply List.ext_getElem
  · simp [readMem, rtO_length]
  · intro i hi1 hi2
    have hi : i < TOP := by simpa [readMem] using hi1
    simp only [readMem, List.getElem_map, List.getElem_range]
    have e : (rtO TOP N ps s)[i] = (rtO TOP N ps s).getD i 0 := by
      rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem hi2]; rfl
    erw [e, rtO_getD _ _ _ _ _ hi]
    unfold outV
    by_cases hc : 48664 ≤ i ∧ i < 48664 + 32
    · have hf : ps.find? (inW i) = some 48664 := by
        simp only [ps, List.find?, inW]
        rw [show (decide (1 ≤ i) && decide (i < 1 + 32)) = false by
          simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]
        rw [show (decide (48627 ≤ i) && decide (i < 48627 + 32)) = false by
          simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]
        simp only [show (decide (48664 ≤ i) && decide (i < 48664 + 32)) = true by
          simp only [Bool.and_eq_true, decide_eq_true_eq]; omega]
      rw [hf]
      simp only
      rw [m8, L3c.writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega), be32_getD _ _ (by omega),
        show 0xe0 + i - 0xbef8 = i - 48664 by omega, wS_byte _ _ _ (by omega)]
    · rw [m8, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega)]
      by_cases hb : 48627 ≤ i ∧ i < 48627 + 32
      · have hf : ps.find? (inW i) = some 48627 := by
          simp only [ps, List.find?, inW]
          rw [show (decide (1 ≤ i) && decide (i < 1 + 32)) = false by
            simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]
          simp only [show (decide (48627 ≤ i) && decide (i < 48627 + 32)) = true by
            simp only [Bool.and_eq_true, decide_eq_true_eq]; omega]
        rw [hf]
        simp only
        rw [m7, L3c.writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega), be32_getD _ _ (by omega),
          show 0xe0 + i - 0xbed3 = i - 48627 by omega, vS_byte _ _ _ (by omega)]
      · rw [m7, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega)]
        by_cases ha : 1 ≤ i ∧ i < 33
        · have hf : ps.find? (inW i) = some 1 := by
            simp only [ps, List.find?, inW]
            simp only [show (decide (1 ≤ i) && decide (i < 1 + 32)) = true by
              simp only [Bool.and_eq_true, decide_eq_true_eq]; omega]
          rw [hf]
          simp only
          rw [m6, L3c.writeMem_in _ _ _ _ (by omega) (by rw [be32_length]; omega), be32_getD _ _ (by omega),
            show 0xe0 + i - 0xe1 = i - 1 by omega, vS_byte _ _ _ (by omega)]
        · have hf : ps.find? (inW i) = none := by
            simp only [ps, List.find?, inW]
            rw [show (decide (1 ≤ i) && decide (i < 1 + 32)) = false by
              simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]
            rw [show (decide (48627 ≤ i) && decide (i < 48627 + 32)) = false by
              simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]
            rw [show (decide (48664 ≤ i) && decide (i < 48664 + 32)) = false by
              simp only [Bool.and_eq_false_iff, decide_eq_false_iff_not]; omega]
          rw [hf]
          simp only
          rw [m6, L3c.writeMem_out _ _ _ _ (by rw [be32_length]; omega), m5,
            L3c.writeMem_in _ _ _ _ (by omega) (by simp [codeBytes]; omega), show 0xe0 + i - 0xe0 = i by omega]
          unfold codeBytes
          rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hi]
          simp only [Option.map_some, Option.getD_some]
          unfold initS
          rw [if_neg (by omega), show 0x44 + i - 68 = i by omega, imgB, if_pos hi]

end L16d
