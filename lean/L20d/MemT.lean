/- SPDX-License-Identifier: MIT
   L20d: the transcript in the memory at pc 1969 of the context entry: its length word at 128 and its bytes
   0 ‖ |ctx| ‖ ctx ‖ m at 224 (`memC4_len`, `memC4_224`, `memC4_225`, `memC4_ctx`, `memC4_msg`), the hint words at
   P + 704 and the forward answers at P + 832 (`memC4_hint`, `memC4_z`). -/
import L20d.Frame
set_option autoImplicit false

namespace L20d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open L19b.C44 (cdB memT4 memZ4)
open L17e (hintIn44_len)

section
variable (cd : Nat → UInt8) (dC dM cl ml sg : Nat) (Bh Z0 Z1 Z2 Z3 : List Nat)

/-- Below the slot, outside the hint words and the forward answers, the memory at 1969 is `memT4`. -/
theorem memC4_T (a : Nat) (h1 : 96 ≤ a) (h2 : a < 226 + cl + ml + 704) :
    memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 a = memT4 cd dC dM cl ml sg a := by
  unfold memC4 memF memZ4
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega)),
    Rec.mstore_out _ _ _ _ (Or.inr (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega))]

theorem memT4_lo (a : Nat) (h1 : 160 ≤ a) (h2 : a < 226 + cl + ml + 704) :
    memT4 cd dC dM cl ml sg a = writeMem (writeMem (mstore L12g.M0 224 (wshl 240 cl)) 226 (cdB cd dC cl)) (226 + cl)
      (cdB cd dM ml) a := by
  unfold memT4
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
    Rec.mstore_out _ _ _ _ (Or.inr (by omega))]

theorem memC4_len (hP : 226 + cl + ml < 2^32) :
    wordAt (memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3) 128 = 66 + (cl + ml) := by
  rw [Rec.wordAt_congr _ (mstore (mstore (writeMem (writeMem (mstore L12g.M0 224 (wshl 240 cl)) 226 (cdB cd dC cl))
    (226 + cl) (cdB cd dM ml)) 128 (66 + (cl + ml))) 64 (226 + cl + ml)) 128 (fun j hj => by
      rw [memC4_T _ _ _ _ _ _ _ _ _ _ _ _ (by omega) (by omega)]
      unfold memT4
      rw [writeMem_out _ _ _ _ (Or.inl (by omega))])]
  rw [Rec.wordAt_congr _ (mstore (writeMem (writeMem (mstore L12g.M0 224 (wshl 240 cl)) 226 (cdB cd dC cl))
    (226 + cl) (cdB cd dM ml)) 128 (66 + (cl + ml))) 128 (fun j hj => Rec.mstore_out _ _ _ _ (Or.inr (by omega)))]
  exact Rec.wordAt_mstore _ _ _ (by omega)

theorem memC4_224 (hcl : cl ≤ 255) : memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 224 = 0 := by
  rw [memC4_T _ _ _ _ _ _ _ _ _ _ _ _ (by omega) (by omega), memT4_lo _ _ _ _ _ _ _ (by omega) (by omega),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega))]
  unfold mstore wshl W
  rw [if_pos (by omega), if_pos (by omega), Nat.mod_eq_of_lt (by omega)]
  omega

theorem memC4_225 (hcl : cl ≤ 255) : memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 225 = cl := by
  rw [memC4_T _ _ _ _ _ _ _ _ _ _ _ _ (by omega) (by omega), memT4_lo _ _ _ _ _ _ _ (by omega) (by omega),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega))]
  unfold mstore wshl W
  rw [if_pos (by omega), if_pos (by omega), Nat.mod_eq_of_lt (by omega)]
  omega

theorem memC4_ctx (i : Nat) (hi : i < cl) :
    memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 (226 + i) = (cd (dC + i)).toNat := by
  rw [memC4_T _ _ _ _ _ _ _ _ _ _ _ _ (by omega) (by omega), memT4_lo _ _ _ _ _ _ _ (by omega) (by omega),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_in _ _ _ _ (by simp [cdB]; omega)]
  simp only [cdB]
  rw [MLDSA.KS.Host.getD_range_map cl _ i hi]

theorem memC4_msg (i : Nat) (hi : i < ml) :
    memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 ((226 + cl) + i) = (cd (dM + i)).toNat := by
  rw [memC4_T _ _ _ _ _ _ _ _ _ _ _ _ (by omega) (by omega), memT4_lo _ _ _ _ _ _ _ (by omega) (by omega),
    writeMem_in _ _ _ _ (by simp [cdB]; omega)]
  simp only [cdB]
  rw [MLDSA.KS.Host.getD_range_map ml _ i hi]

theorem memC4_hint (hBl : Bh.length = 128) (x : Nat) (hx : x < 128) :
    memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 ((226 + cl + ml + 704) + x) = Bh.getD x 0 := by
  unfold memC4 memF memZ4
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega)),
    Rec.mstore_out _ _ _ _ (Or.inr (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
    writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega))]
  rw [writeMem_in _ _ _ _ (by rw [List.length_take]; omega), MLDSA.KS.Host.getD_take' _ _ _ _ hx]

theorem memC4_z (h0 : Z0.length = 3080) (h1 : Z1.length = 3080) (h2 : Z2.length = 3080) (h3 : Z3.length = 3080)
    (j x : Nat) (hj : j < 4) (hx : x < 3080) :
    memC4 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 ((226 + cl + ml + 832) + 3080 * j + x) = ([Z0, Z1, Z2, Z3].getD j []).getD x 0 := by
  unfold memC4 memF
  rw [writeMem_out _ _ _ _ (Or.inl (by omega)), Rec.mstore_out _ _ _ _ (Or.inl (by omega)),
    Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
  rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 by omega) with e | e | e | e <;> subst e
  · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
      writeMem_out _ _ _ _ (Or.inl (by omega)), show 226 + cl + ml + 832 + 3080 * 0 + x = (226 + cl + ml + 832) + x by omega,
      writeMem_in _ _ _ _ (by rw [List.length_take]; omega), MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), writeMem_out _ _ _ _ (Or.inl (by omega)),
      writeMem_in _ _ _ _ (by rw [List.length_take]; omega), MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  · rw [writeMem_out _ _ _ _ (Or.inl (by omega)),
      writeMem_in _ _ _ _ (by rw [List.length_take]; omega), MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl
  · rw [writeMem_in _ _ _ _ (by rw [List.length_take]; omega), MLDSA.KS.Host.getD_take' _ _ _ _ hx]; rfl

end

end L20d
