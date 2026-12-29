/- SPDX-License-Identifier: MIT
   The end of a transcript shorter than one block goes to memory: CALLDATACOPY with zeros behind the
   calldata, then the suffix 0x1f with MSTORE8. -/
import H4.Call
set_option autoImplicit false

namespace MLDSA.KS.H4
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

def bufOps (start U : Nat) : List Op :=
  [.push 1 0x80, .push 2 start, .push 2 U, .other 55, .push 1 0x1f, .push 2 start, .other 54, .sub, .push 2 U, .add]

/-- The calldata of a frame, zeros behind its end. -/
structure Cd (E : Env3) (D : List Nat) : Prop where
  size : E.cdsize = D.length
  byte : ∀ x, (E.toEnv.cd x).toNat = D.getD x 0

theorem buf_run (E : Env3) (B : List Blk) (J : List Nat) (C : Has E B J) (pc start U : Nat)
    (hb : (⟨pc, 21, 0x5b, bufOps start U ++ [.other 83]⟩ : Blk) ∈ B) (D T : List Nat) (hD : Cd E (D ++ T))
    (hs : D.length = start) (hT : T.length < 128) (hU : U < 2^16)
    (S : List Nat) (m : Nat → Nat) (hm : ∀ x, m x < 256) (rds : Nat) (buf : List Nat) :
    ∃ m', Run E ⟨pc, S, m, rds⟩ buf ⟨pc + 22, S, m', rds⟩ buf ∧ (∀ x, m' x < 256) ∧ BufAt m' U T ∧
      ∀ x, x < U ∨ U + 128 ≤ x → m' x = m x := by
  obtain ⟨c1, c2, c3, c4⟩ := C.blk _ hb
  have hcs : E.cdsize = start + T.length := by rw [hD.size, List.length_append, hs]
  let L : List Nat := (List.range 128).map fun i => (E.toEnv.cd (start + i)).toNat
  have hL : L.length = 128 := by simp [L]
  have hLg : ∀ x, x < 128 → L.getD x 0 = T.getD x 0 := by
    intro x hx
    show ((List.range 128).map _).getD x 0 = _
    rw [getD_range_map 128 _ x hx, hD.byte, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega),
      ← List.getD_eq_getElem?_getD, show start + x - D.length = x by omega]
  have hLb : ∀ v ∈ L, v < 256 := by
    intro v hv
    obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
    exact UInt8.toNat_lt _
  have a1 : assemble (bufOps start U ++ [.other 83]) = assemble (bufOps start U) ++ [0x53] := by
    simp [assemble]; rfl
  have len : (assemble (bufOps start U)).length = 20 := by
    rw [a1, List.length_append] at c3; exact Nat.succ.inj c3
  have hc := codeAt_slice _ _ _ c1 0 ((assemble (bufOps start U)).map UInt8.toNat)
    (by rw [a1]; simp) (by
      intro i hi
      rw [a1, List.map_append, List.getD_eq_getElem?_getD, Nat.zero_add, List.getElem?_append_left hi, ← List.getD_eq_getElem?_getD])
  have h53 : E.toEnv.code (pc + 20) = 0x53 := by
    have := c1 20 (by rw [List.length_map, c3]; exact (by decide : 20 < 21))
    rw [this, a1, List.map_append, List.getD_eq_getElem?_getD, List.getElem?_append_right (by simp [len])]
    simp [len]
  have R1 := seg_run4 E (bufOps start U) (fun op ho => c4 op (List.mem_append_left _ ho)) pc hc S
    (wadd U (wsub E.cdsize start) :: 0x1f :: S) m (writeMem m U L) rds buf (fun ms => ⟨_, rfl⟩)
  rw [len] at R1
  have hw : wadd U (wsub E.cdsize start) = U + T.length := by
    unfold wadd wsub; rw [hcs, show W = 2^256 from rfl]; omega
  rw [hw] at R1
  have R2 := run_mstore8 E (pc + 20) (pc + 21) rfl (U + T.length) 0x1f S (writeMem m U L) rds buf h53
  have R3 := run_jumpdest E (pc + 21) (pc + 22) rfl S (writeMem (writeMem m U L) (U + T.length) [0x1f % 256]) rds buf c2
  refine ⟨_, run_trans R1 (run_trans R2 R3), ?_, ?_, ?_⟩
  · intro x
    by_cases h : x = U + T.length
    · subst h; rw [wm_in _ _ _ _ (Nat.le_refl _) (by simp), Nat.sub_self]; decide
    · rw [wm_out _ _ _ _ (by simp only [List.length_singleton]; omega)]
      by_cases h2 : U ≤ x ∧ x < U + 128
      · rw [wm_in _ _ _ _ h2.1 (by omega)]; exact getD_lt L hLb _
      · rw [wm_out _ _ _ _ (by omega)]; exact hm x
  · intro x hx
    by_cases h : x = T.length
    · rw [if_neg (by omega), if_pos h, h, wm_in _ _ _ _ (Nat.le_refl _) (by simp), Nat.sub_self]; rfl
    · rw [wm_out _ _ _ _ (by simp only [List.length_singleton]; omega), wm_in _ _ _ _ (by omega) (by omega),
        show U + x - U = x by omega, hLg x hx]
      split
      · rfl
      · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by omega)]; rfl
  · intro x hx
    rw [wm_out _ _ _ _ (by simp only [List.length_singleton]; omega), wm_out _ _ _ _ (by omega)]

end MLDSA.KS.H4
