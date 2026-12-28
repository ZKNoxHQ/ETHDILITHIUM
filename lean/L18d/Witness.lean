/- SPDX-License-Identifier: MIT
   L18d: non-vacuity.

   * `rowInvG_nonvacuous`: a memory satisfying `RowInvG` (the only new Prop structure, the state of the glue before
     a kernel call).
   * `glueOK_G3`/`glueOK_G2` (L18d/Tail.lean) decide `glueOK` on the deployed glues.
   * `tailSpec87G3_fires` / `tailSpec87G2_fires`: in L18c's deployed environment of DFQ87G3 / DFQ87G2 with the ACVP
     key (closed, `L18c.W.env87g3_nonvacuous`), every code hypothesis of `tailSpec87G3_of` holds and
     `TailSpec87G3` (resp. the tail statement at 50276) holds, for every helper function.
   * `keyReg87G_compiled_nonvacuous`: the hypotheses of `keyReg87G_compiled` (the three accounts hold the compiler's
     output, then the directory) hold together, in L18c's witness world. -/
import L18d.Code
import L18d.Acvp
import L18c.Witness

set_option autoImplicit false
set_option linter.deprecated false

namespace L18d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Inv MLDSA.KS.Q

theorem wordAt_zero (a : Nat) : wordAt (fun _ => 0) a = 0 := by
  rw [wordAt_eq]; exact S87.wordN_zero 32 _ a (fun _ _ => rfl)

theorem rowInvG_nonvacuous (t0 : Nat) (ht0 : t0 + 1000 < 2 ^ 256) :
    RowInvG t0 (mstore (fun _ => 0) 2104 (retL t0 0)) (mstore (fun _ => 0) 2104 (retL t0 0)) (fun _ _ _ => 0) 0
      (mstore (fun _ => 0) 2104 (retL t0 0)) := by
  refine ⟨mstore_bytes _ (fun _ => by decide) _ _, ?_, fun _ _ _ _ => rfl, fun k hk => absurd hk (by omega), ?_, ?_⟩
  · intro c hc m _
    have := retAK_lt c hc
    rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_zero]; rfl
  · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_zero, wordAt_zero]
  · rw [wordAt_mstore_same, Nat.mod_eq_of_lt (by unfold retL; omega)]

/-- **DFQ87G3: the code hypotheses of `tailSpec87G3_of` hold in the deployed environment, and the tail holds.** -/
theorem tailSpec87G3_fires (Hm : List Nat → List Nat) :
    ∃ (E : Env3) (xs : Nat → Nat) (W : Deploy.Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
      L18c.Env87G L18c.G3.TOP L18c.G3.N L18c.G3.ps E xs W s L14b.K.keyLit addr dir ∧
      CodeAt E.toEnv.code 50815 glueG3 ∧ CodeAt E.toEnv.code 51503 invCodeG ∧ (∀ t ∈ jdG 50815, E.toEnv.jd t = true) ∧
      L18b.TailSpec87G3 E L14b.K.keyLit Hm := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := L18c.W.env87g3_nonvacuous
  exact ⟨E, xs, W, s, addr, dir, V, V.seg _ _ seg3_glue, V.seg _ _ seg3_inv,
    jd_of_sub _ _ jd3_sub _ (L18c.env3_jd V), tailSpec87G3_env V _ Hm⟩

/-- **DFQ87G2: the same at 50276.** -/
theorem tailSpec87G2_fires (Hm : List Nat → List Nat) :
    ∃ (E : Env3) (xs : Nat → Nat) (W : Deploy.Codes) (s : Nat) (addr : Nat → Nat) (dir : Nat → List UInt8),
      L18c.Env87G L18c.G2.TOP L18c.G2.N L18c.G2.ps E xs W s L14b.K.keyLit addr dir ∧
      CodeAt E.toEnv.code 50276 glueG2 ∧ CodeAt E.toEnv.code 50964 invCodeG ∧ (∀ t ∈ jdG 50276, E.toEnv.jd t = true) ∧
      TailSpecAt E 50276 L14b.K.keyLit Hm := by
  obtain ⟨E, xs, W, s, addr, dir, V⟩ := L18c.W.env87g2_nonvacuous
  exact ⟨E, xs, W, s, addr, dir, V, V.seg _ _ seg2_glue, V.seg _ _ seg2_inv,
    jd_of_sub _ _ jd2_sub _ (L18c.env2_jd V), tailSpec87G2_env V _ Hm⟩

/-- **The hypotheses of `keyReg87G_compiled` hold together** (in L18c's witness world, whose key accounts hold
    L5's model of the ACVP key contracts, which is the compiler's output by `acvp_slabG`). -/
theorem keyReg87G_compiled_nonvacuous :
    ∃ (E : Env3) (W : Deploy.Codes) (addr : Nat → Nat) (dir : Nat → List UInt8),
      E.sload 0 = addr 0 ∧ (∀ k, addr k < 2 ^ 256) ∧
      (∀ k, k < 3 → W (addr k) = Acvp.code k ++ (dir k).map UInt8.toNat) ∧ (dir 0).length = 128 ∧
      (∀ k, k < 2 → ∀ i, i < 32 → ((dir 0).getD (32 * k + i) 0).toNat = Dec.bt i (addr (k + 1))) ∧
      (∀ i, i < 64 → ((dir 0).getD (64 + i) 0).toNat = Acvp.tr.getD i 0) := by
  obtain ⟨E, W, addr, dir, K⟩ := L18c.W.keyReg87G_nonvacuous.2
  refine ⟨E, W, addr, dir, K.root, K.addrLt, ?_, K.dirLen, K.dirAddr, ?_⟩
  · intro k hk
    rw [K.code k hk, List.map_append, Acvp.acvp_slabG k hk]
  · intro i hi
    rw [K.dirTr i hi, Acvp.tr_getD]

end L18d
