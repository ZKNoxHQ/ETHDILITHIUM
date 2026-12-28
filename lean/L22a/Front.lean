/- SPDX-License-Identifier: MIT
   L22a: the memory at pc 4425 (entry of `_parseHintCalldata44`) on the accept path of
   `verify(bytes,bytes,bytes,bytes)`: `dA_mem` (L22a/Paths.lean) is `dAc_mem` (plain offsets) for |ctx| ≤ 255 and
   |m| < 2^30 (`dA_mem_eq`); below 0x5d00 it is `dTab` (the key read, `dAc_lo`); at 0x5d00 the `bytes memory`
   mPrime = 0 ‖ |ctx| ‖ ctx ‖ m (`dAc_L`, `dAc_mp`); the free pointer is P + 128 with P = `mpP cl ml`, the end of
   mPrime rounded up to a word (`dAc_fp`). -/
import L22a.DAMem
import L22a.Key
import L22a.Arith
set_option autoImplicit false

namespace L22a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L19f.EthMLDSA L20f
open L21c

/-- The free pointer after mPrime (|ctx| = cl, |m| = ml): 0x5d00 + ⌈(32 + 2 + cl + ml) / 32⌉ · 32. -/
def mpP (cl ml : Nat) : Nat := 0x5d00 + (65 + cl + ml) / 32 * 32

theorem dA_mem_eq (E : Env3) (mem : Nat → Nat) (y0 y2 y5 cl ml : Nat) (hcl : cl ≤ 255) (hml : ml < 2 ^ 30) :
    dA_mem E mem y0 ml y2 cl y5 = dAc_mem E mem y0 ml y2 cl y5 := by
  have e1 : wadd 0x5d20 cl = 0x5d20 + cl := wadd_s _ _ (by omega)
  have e2 : wadd (0x5d20 + cl) 2 = 0x5d22 + cl := by rw [wadd_s _ _ (by omega)]; omega
  have e3 : wadd (0x5d20 + cl) ml = 0x5d20 + cl + ml := wadd_s _ _ (by omega)
  have e4 : wadd (0x5d20 + cl + ml) 2 = 0x5d22 + cl + ml := by rw [wadd_s _ _ (by omega)]; omega
  have e5 : wsub (0x5d22 + cl + ml) 0x5d00 = 34 + cl + ml := by rw [wsub_s _ _ (by omega) (by omega)]; omega
  have e6 : wadd (34 + cl + ml) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = 2 + cl + ml := by
    unfold wadd W
    rw [show 34 + cl + ml + 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = (2 + cl + ml) + 2 ^ 256 by omega, Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]
  have e7 : wadd (34 + cl + ml) 31 = 65 + cl + ml := by rw [wadd_s _ _ (by omega)]; omega
  have e8 : wand (65 + cl + ml) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = (65 + cl + ml) / 32 * 32 := wand_mask _ (by omega)
  have e9 : wadd 0x5d00 ((65 + cl + ml) / 32 * 32) = 0x5d00 + (65 + cl + ml) / 32 * 32 := wadd_s _ _ (by omega)
  have e10 : (0x5d00 + (65 + cl + ml) / 32 * 32) % 2 ^ 256 = 0x5d00 + (65 + cl + ml) / 32 * 32 :=
    Nat.mod_eq_of_lt (by omega)
  have e11 : wadd (0x5d00 + (65 + cl + ml) / 32 * 32) 128 = 0x5d00 + (65 + cl + ml) / 32 * 32 + 128 :=
    wadd_s _ _ (by omega)
  unfold dA_mem dAc_mem
  rw [e1, e2, e3, e4, e5, e6, e7, e8, e9, e10, e11]

theorem mstore_app_in (m : Nat → Nat) (a v y : Nat) (h1 : a ≤ y) (h2 : y < a + 32) :
    mstore m a v y = v / 256 ^ (a + 31 - y) % 256 := by
  unfold mstore
  rw [if_pos ⟨h1, h2⟩]

theorem wm_range_out (m : Nat → Nat) (d n : Nat) (f : Nat → Nat) (y : Nat) (h : y < d ∨ d + n ≤ y) :
    writeMem m d ((List.range n).map f) y = m y :=
  writeMem_out m d _ y (by simp only [List.length_map, List.length_range]; omega)

theorem wm_range_in (m : Nat → Nat) (d n : Nat) (f : Nat → Nat) (y : Nat) (h1 : d ≤ y) (h2 : y < d + n) :
    writeMem m d ((List.range n).map f) y = f (y - d) := by
  unfold writeMem
  rw [if_pos (by simp only [List.length_map, List.length_range]; omega), List.getD_eq_getElem?_getD,
    List.getElem?_map, List.getElem?_range (by omega)]
  rfl

section
variable (E : Env3) (mem : Nat → Nat) (y0 y2 y5 cl ml : Nat) (hcl : cl ≤ 255) (hml : ml < 2 ^ 30)

include hcl hml in
/-- Below 0x5d00 (and from 96 on) the memory at pc 4425 is the memory after the key read. -/
theorem dAc_lo (y : Nat) (h1 : 96 ≤ y) (h2 : y < 0x5d00) : dAc_mem E mem y0 ml y2 cl y5 y = dTab E mem y0 y := by
  unfold dAc_mem
  simp (disch := omega) only [mstore_app_out, wm_range_out]
  rfl

include hcl hml in
theorem dAc_fp : wordAt (dAc_mem E mem y0 ml y2 cl y5) 64 = mpP cl ml + 128 := by
  unfold dAc_mem mpP
  rw [rd_wm _ _ _ _ (by simp only [List.length_map, List.length_range]; omega), rd_same]
  exact Nat.mod_eq_of_lt (by omega)

include hcl hml in
theorem dAc_L : wordAt (dAc_mem E mem y0 ml y2 cl y5) 0x5d00 = 2 + cl + ml := by
  unfold dAc_mem
  rw [rd_wm _ _ _ _ (by simp only [List.length_map, List.length_range]; omega), rd_ne _ 64 _ _ (by omega),
    rd_ne _ 64 _ _ (by omega), rd_same]
  exact Nat.mod_eq_of_lt (by omega)

include hcl hml in
/-- The bytes of mPrime at 0x5d20. -/
theorem dAc_mp (ctx M : Bytes) (hctx : ctx = (List.range cl).map fun i => E.toEnv.cd (y2 + i))
    (hM : M = (List.range ml).map fun i => E.toEnv.cd (y5 + i)) :
    readMem (dAc_mem E mem y0 ml y2 cl y5) 0x5d20 (2 + cl + ml) = (mPrime ctx M).map UInt8.toNat := by
  have lc : ctx.length = cl := by rw [hctx]; simp
  have lm : M.length = ml := by rw [hM]; simp
  unfold readMem
  apply List.ext_getElem (by simp [mPrime, lc, lm]; omega)
  intro k h1 h2
  rw [List.length_map, List.length_range] at h1
  rw [List.getElem_map, List.getElem_map, List.getElem_range]
  unfold dAc_mem
  simp (disch := omega) only [mstore_app_out, wm_range_out]
  unfold mPrime
  match k, h1 with
  | 0, _ =>
    rw [wm_range_out _ _ _ _ _ (by omega), mstore_app_out _ _ _ _ (by omega), wm_range_out _ _ _ _ _ (by omega),
      mstore_app_out _ _ _ _ (by omega), mstore_app_in _ _ _ _ (by omega) (by omega)]
    simp
  | 1, _ =>
    rw [wm_range_out _ _ _ _ _ (by omega), mstore_app_out _ _ _ _ (by omega), wm_range_out _ _ _ _ _ (by omega),
      mstore_app_in _ _ _ _ (by omega) (by omega), show 0x5d21 + 31 - (0x5d20 + 1) = 31 by rfl,
      wbyte_tab cl (by omega)]
    simp only [List.getElem_cons_succ, List.getElem_cons_zero, lc, UInt8.toNat_ofNat]
    exact (Nat.mod_eq_of_lt (by omega)).symm
  | j + 2, _ =>
    simp only [List.getElem_cons_succ]
    by_cases hj : cl ≤ j
    · rw [wm_range_in _ _ _ _ _ (by omega) (by omega), List.getElem_append_right (by rw [lc]; omega)]
      subst hM
      rw [List.getElem_map, List.getElem_range, lc, show 0x5d20 + (j + 2) - (0x5d22 + cl) = j - cl by omega]
    · rw [wm_range_out _ _ _ _ _ (by omega), mstore_app_out _ _ _ _ (by omega),
        wm_range_in _ _ _ _ _ (by omega) (by omega), List.getElem_append_left (by rw [lc]; omega)]
      subst hctx
      rw [List.getElem_map, List.getElem_range, show 0x5d20 + (j + 2) - 0x5d22 = j by omega]

end

end L22a
