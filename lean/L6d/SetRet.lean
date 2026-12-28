/- SPDX-License-Identifier: MIT
   L6d: the end of `setKey(bytes)` (`wSetExit`, L6b): `return key` copies the calldata key to memory and
   returns its ABI encoding. `setExit_ret`: for any free memory pointer F above the scratch space, the
   returned bytes are `wbytes 32 ++ wbytes n ++ key ++ 0^(ceil32 n - n)`. -/
import L6d.Shift

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L6d
open MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L6c

/-- The ABI encoding of a `bytes` return value. -/
def abiBytes (K : List Nat) : List Nat := wbytes 32 ++ (wbytes K.length ++ (K ++ List.replicate (ceil32 K.length - K.length) 0))

theorem wordAt_wm_out (m : Nat → Nat) (d : Nat) (L : List Nat) (a : Nat) (h : a + 32 ≤ d ∨ d + L.length ≤ a) :
    wordAt (writeMem m d L) a = wordAt m a :=
  Rec.wordAt_congr _ _ _ (fun j hj => Q.wm_out _ _ _ _ (by omega))

theorem ceil32_ceil (n : Nat) : ceil32 (ceil32 n + 32) = ceil32 n + 32 := by unfold ceil32; omega

theorem wsub_add (x c : Nat) (h : x + c < 2^256) : wsub (x + c) x = c := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt (show x < 2^256 by omega), show x + c + (2^256 - x) = c + 2^256 by omega, Nat.add_mod_right,
    Nat.mod_eq_of_lt (by omega)]

theorem wbytes_zero_take (k : Nat) (hk : k ≤ 32) : (wbytes 0).take k = List.replicate k 0 := by
  have : wbytes 0 = List.replicate 32 0 := by decide
  rw [this, List.take_replicate, Nat.min_eq_left hk]

theorem setExit_ret (E : Env3) (mem : Nat → Nat) (F a n : Nat) (hF : wordAt mem 64 = F) (hF1 : 96 ≤ F)
    (hb : F + 2 * n + 256 < 2^64) :
    readMem (wSetExit_mem E mem a n) (wordAt (mstore (writeMem (mstore (mstore mem 64 (wadd (wordAt mem 64) (wand (wadd (wadd (wand (wadd n 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0) 32) 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0))) (wordAt mem 64) n) (wadd (wordAt mem 64) 32) ((List.range n).map fun i => (E.toEnv.cd (a + i)).toNat)) (wadd (wadd (wordAt mem 64) n) 32) 0) 64) (wadd (wsub (wadd (wordAt (mstore (writeMem (mstore (mstore mem 64 (wadd (wordAt mem 64) (wand (wadd (wadd (wand (wadd n 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0) 32) 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0))) (wordAt mem 64) n) (wadd (wordAt mem 64) 32) ((List.range n).map fun i => (E.toEnv.cd (a + i)).toNat)) (wadd (wadd (wordAt mem 64) n) 32) 0) 64) (wand (wadd (wordAt (mstore (mstore (writeMem (mstore (mstore mem 64 (wadd (wordAt mem 64) (wand (wadd (wadd (wand (wadd n 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0) 32) 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0))) (wordAt mem 64) n) (wadd (wordAt mem 64) 32) ((List.range n).map fun i => (E.toEnv.cd (a + i)).toNat)) (wadd (wadd (wordAt mem 64) n) 32) 0) (wordAt (mstore (writeMem (mstore (mstore mem 64 (wadd (wordAt mem 64) (wand (wadd (wadd (wand (wadd n 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0) 32) 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0))) (wordAt mem 64) n) (wadd (wordAt mem 64) 32) ((List.range n).map fun i => (E.toEnv.cd (a + i)).toNat)) (wadd (wadd (wordAt mem 64) n) 32) 0) 64) 32) (wordAt mem 64)) 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0)) (wordAt (mstore (writeMem (mstore (mstore mem 64 (wadd (wordAt mem 64) (wand (wadd (wadd (wand (wadd n 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0) 32) 31) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0))) (wordAt mem 64) n) (wadd (wordAt mem 64) 32) ((List.range n).map fun i => (E.toEnv.cd (a + i)).toNat)) (wadd (wadd (wordAt mem 64) n) 32) 0) 64)) 64) =
      abiBytes ((List.range n).map fun i => (E.toEnv.cd (a + i)).toNat) := by
  have hc := ceil32_le n
  have hn : n < 2^64 := by omega
  unfold wSetExit_mem
  rw [hF, pad_eq n hn, wadd_of_lt (ceil32 n) 32 (by omega), pad_eq _ (by omega), ceil32_ceil,
    wadd_of_lt F (ceil32 n + 32) (by omega), wadd_of_lt F 32 (by omega), wadd_of_lt F n (by omega),
    wadd_of_lt (F + n) 32 (by omega)]
  generalize hK : ((List.range n).map fun i => (E.toEnv.cd (a + i)).toNat) = K
  have hKl : K.length = n := by rw [← hK]; simp
  generalize hM2 : mstore (writeMem (mstore (mstore mem 64 (F + (ceil32 n + 32))) F n) (F + 32) K) (F + n + 32) 0 = M2
  have h64 : wordAt M2 64 = F + (ceil32 n + 32) := by
    rw [← hM2, rd_ne _ _ _ _ (by omega), wordAt_wm_out _ _ _ _ (by omega), rd_ne _ _ _ _ (by omega), rd_same,
      Nat.mod_eq_of_lt (by omega)]
  have hFn : wordAt (mstore M2 (F + (ceil32 n + 32)) 32) F = n := by
    rw [rd_ne _ _ _ _ (by omega), ← hM2, rd_ne _ _ _ _ (by omega), wordAt_wm_out _ _ _ _ (by omega), rd_same,
      Nat.mod_eq_of_lt (by omega)]
  rw [h64, hFn, pad_eq n hn, wadd_of_lt _ (ceil32 n) (by omega),
    wsub_add _ _ (by omega), wadd_of_lt (ceil32 n) 64 (by omega)]
  generalize hG : F + (ceil32 n + 32) = G
  rw [wadd_of_lt G 32 (by omega), wadd_of_lt G 64 (by omega), wadd_of_lt G n (by omega), wadd_of_lt (G + n) 64 (by omega)]
  have hKr : readMem (mstore (mstore M2 G 32) (G + 32) n) (F + 32) n = K := by
    rw [mstore_wm, mstore_wm, readMem_disj _ _ _ _ _ (by left; omega), readMem_disj _ _ _ _ _ (by left; omega), ← hM2,
      mstore_wm, readMem_disj _ _ _ _ _ (by left; omega), readMem_exact2 _ _ _ _ hKl]
  rw [hKr, show ceil32 n + 64 = 32 + (32 + (n + (ceil32 n - n))) by omega, readMem_add, readMem_add, readMem_add]
  unfold abiBytes
  rw [hKl, mstore_wm, mstore_wm, mstore_wm]
  rw [readMem_disj _ (G + n + 64) _ G 32 (by left; omega), readMem_disj _ (G + 64) _ G 32 (by left; omega),
    readMem_disj _ (G + 32) _ G 32 (by left; omega), readMem_exact2 _ _ _ _ (wbytes_length _),
    readMem_disj _ (G + n + 64) _ (G + 32) 32 (by left; omega), readMem_disj _ (G + 64) _ (G + 32) 32 (by left; omega),
    readMem_exact2 _ _ _ _ (wbytes_length _),
    readMem_disj _ (G + n + 64) _ (G + 32 + 32) n (by left; omega), show G + 32 + 32 = G + 64 by omega,
    readMem_exact2 _ _ _ _ hKl, show G + 64 + n = G + n + 64 by omega,
    readMem_sub _ _ _ _ _ (Nat.le_refl _) (by rw [wbytes_length]; omega), Nat.sub_self, List.drop_zero,
    wbytes_zero_take _ (by omega)]

end L6d
