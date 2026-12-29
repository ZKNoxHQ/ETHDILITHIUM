/- SPDX-License-Identifier: MIT
   L20f: the memory of setKey at its CREATE and at its RETURN (the generated `kSet0_mem`, `kSet1_mem` of
   L20f/Paths.lean): the init code in memory is `Bytecode.creationCodeFor(0x00 ‖ data)` (L19f `sstore2Init`) of
   the 22400 argument bytes (`init_mem`), and the output is `abi.encode(abi.encodePacked(pointer))`
   (`out_mem`). -/
import L20f.Paths
import L19f.Deploy
set_option autoImplicit false
set_option linter.deprecated false

namespace L20f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire L19f

/-- The 22400 bytes of the argument of setKey (canonical head: offset 32, length at 36, bytes from 68). -/
def keyData (E : Env3) : List Nat := (List.range 22400).map fun i => (E.toEnv.cd (68 + i)).toNat

theorem keyData_length (E : Env3) : (keyData E).length = 22400 := by simp [keyData]

/-- The bytes [160, 160 + 22400) after the CALLDATACOPY of the argument and the two MSTOREs above it. -/
theorem rm_r1 (E : Env3) (mem : Nat → Nat) :
    readMem (mstore (mstore (writeMem (mstore (mstore (mstore mem 64 128) 64 0x5820) 128 22400) 160
      ((List.range 22400).map fun i => (E.toEnv.cd (68 + i)).toNat)) 0x5820 0) 0x5840 0) 160 0x5780 = keyData E := by
  rw [rm_mstore_out _ _ _ _ _ (by decide), rm_mstore_out _ _ _ _ _ (by decide)]
  exact rm_wm_exact _ _ _ _ (by simp)

theorem init_mem (E : Env3) (mem : Nat → Nat) :
    readMem (kSet0_mem E mem) 0xb000 0x578f = sstore2Init (keyData E) := by
  unfold kSet0_mem
  simp (disch := first | decide | (simp only [rm_length, List.length_map, List.length_range]; decide)) only
    [rm_mstore_out]
  rw [rm_wm_exact _ 160 _ 0x5780 (by simp)]
  rw [rm_split _ 0xb000 0x578f 14 0x5781 0xb00e (by decide) (by decide),
    rm_wm_exact _ _ _ _ (by rw [rm_length])]
  rw [rm_split _ 0x5840 0x5781 1 0x5780 0x5841 (by decide) (by decide),
    rm_wm_exact _ 0x5841 _ 0x5780 (by simp)]
  rw [rm_wm_out _ _ _ _ _ (by simp [rm_length]), rm_wm_out _ _ _ _ _ (by simp),
    rm_mstore_at _ _ _ _ (by decide)]
  unfold sstore2Init
  rw [show ((List.range 22400).map fun i => (E.toEnv.cd (68 + i)).toNat) = keyData E from rfl, keyData_length]
  rw [rm_split _ 0xb000 14 1 13 0xb001 (by decide) (by decide), rm_split _ 0xb001 13 4 9 0xb005 (by decide) (by decide),
    rm_mstore_out _ _ _ _ _ (by decide), rm_mstore_out _ _ _ _ _ (by decide), rm_mstore_at _ _ _ _ (by decide),
    rm_mstore_out _ _ _ _ _ (by decide), rm_mstore_at _ _ _ _ (by decide), rm_mstore_at _ _ _ _ (by decide)]
  have h1 : List.take 1 (wbytes 0x6300000000000000000000000000000000000000000000000000000000000000) ++
      (List.take 4 (wbytes 0x578100000000000000000000000000000000000000000000000000000000) ++
        List.take 9 (wbytes 0x80600e6000396000f30000000000000000000000000000000000000000000000)) =
      sstore2Hdr (22400 + 1) := by decide +kernel
  have h2 : List.take 1 (wbytes 0) = [0] := by decide +kernel
  rw [h1, h2, List.singleton_append]

theorem lt256 (a : Nat) (ha : a < 2^160) : a * 2^96 < 2^256 := by
  have : a * 2^96 < 2^160 * 2^96 := Nat.mul_lt_mul_of_pos_right ha (Nat.two_pow_pos 96)
  rwa [← Nat.pow_add] at this
theorem mask : (0xffffffffffffffffffffffffffffffffffffffff000000000000000000000000 : Nat) = (2^160 - 1) <<< 96 := by
  rw [Nat.shiftLeft_eq]
theorem wshl_lt (s v : Nat) (hs : s < 256) (h : v * 2^s < 2^256) : wshl s v = v <<< s := by
  unfold wshl W
  rw [if_pos hs, Nat.mod_eq_of_lt h, Nat.shiftLeft_eq]
theorem and_mask (a : Nat) (ha : a < 2^160) : (2^160 - 1) <<< 96 &&& a <<< 96 = a <<< 96 := by
  rw [← Nat.shiftLeft_and_distrib, Nat.and_comm, Nat.and_two_pow_sub_one_eq_mod, Nat.mod_eq_of_lt ha]
theorem wand_def (x y : Nat) : wand x y = x &&& y := rfl

theorem wand_addr_gen (M a : Nat) (hM : M = (2^160 - 1) <<< 96) (ha : a < 2^160) :
    wand M (wshl 96 a) = a * 2^96 := by
  rw [wand_def, hM, wshl_lt 96 a (by decide) (lt256 a ha), and_mask a ha, Nat.shiftLeft_eq]

theorem wand_addr (a : Nat) (ha : a < 2^160) :
    wand 0xffffffffffffffffffffffffffffffffffffffff000000000000000000000000 (wshl 96 a) = a * 2^96 :=
  wand_addr_gen _ a mask ha

theorem out_mem (E : Env3) (mem : Nat → Nat) (a : Nat) (ha : a < 2^160) :
    readMem (kSet1_mem E mem a) 0x107e0 96 = wbytes 32 ++ wbytes 20 ++ (wbytes (a * 2^96)).take 20 ++ List.replicate 12 0 := by
  unfold kSet1_mem
  rw [rm_split _ 0x107e0 96 64 32 0x10820 (by decide) (by decide),
    rm_split _ 0x107e0 64 32 32 0x10800 (by decide) (by decide),
    rm_split _ 0x10820 32 20 12 0x10834 (by decide) (by decide)]
  simp (disch := first | decide | (simp only [rm_length]; decide)) only [rm_mstore_out, rm_wm_out]
  rw [rm_wm_exact _ _ _ _ (by rw [rm_length])]
  rw [rm_mstore_at _ _ _ _ (by decide), rm_mstore_at _ _ _ _ (by decide), rm_mstore_at _ _ _ _ (by decide),
    rm_mstore_at _ _ _ _ (by decide), wand_addr a ha]
  have h0 : List.take 12 (wbytes 0) = List.replicate 12 0 := by decide +kernel
  rw [h0, List.take_of_length_le (by rw [wbytes_length]; exact Nat.le_refl _), List.take_of_length_le (by rw [wbytes_length]; exact Nat.le_refl _)]
  simp only [List.append_assoc]

end L20f
