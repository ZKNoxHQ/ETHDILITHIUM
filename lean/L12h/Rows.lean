/- SPDX-License-Identifier: MIT
   L12h: the matrix kernel's input in nist-lean's terms.

   * `mxBits_of`: the hint word stored at input offset 0x4830 is read back by the kernel (`hbits` of `mx_row`).
   * `krow_blob`: the key fields of row i of `decodeBlob .l65 B` (L12b `Krow`) are the blob's coefficients of
     slots 5 i + j and 30 + i.
   * `zrow_resp`: the NTT values of L12b's `Zrow` for nist-lean's response (`responseE .l65 (fields sig)`) are the
     forward kernel's values on the decoded response polynomials (`zcoef` of the calldata chunks, KS).
   * `matrixIn65_congr`: `MatrixIn65` only reads the values for j < 6, m < 256.
   * `mx_row_mem`: L12g's `mx_row` on a memory `MxMem`: the matrix call answers nist-lean's `evmRow` of row i. -/
import L12h.MxIn

set_option autoImplicit false

namespace L12h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g

theorem mxBits_of (cd : Nat → UInt8) (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (N : Nat → Nat)
    (H : MxMem cd Z Bc hw i N) (k : Nat) (hk : k < 256) :
    (cdword (cdOfL (readMem N 1090 24816)) 0x4830).testBit k = hw.testBit k := by
  rw [cdword_cdOfL]
  have e : wordN 32 (fun x => (readMem N 1090 24816).getD x 0 % 256) 0x4830 =
      wordN 32 (mstore (fun _ => 0) 0 hw) 0 := by
    apply wordN_congr'
    intro t ht
    rw [cdOfL_rm N _ (by omega), show 1090 + (0x4830 + t) = 19570 + t by omega, H.hint t ht, Nat.mod_mod]
    unfold mstore
    rw [if_pos ⟨by omega, by omega⟩, show 0 + 31 - (0 + t) = 31 - t by omega]
  rw [e, wordN_mstore_in 32 _ 0 hw 0 (Nat.le_refl _) (Nat.le_refl _), show 0 + 32 - 0 - 32 = 0 by rfl, Nat.pow_zero,
    Nat.div_one, show (256 : Nat) ^ 32 = 2 ^ 256 by rfl, Nat.testBit_mod_two_pow]
  simp [hk]

theorem krow_blob (B : List UInt8) (i j m : Nat) (hi : i < 6) (hj : j < 6) (hm : m < 256) :
    Krow (decodeBlob .l65 B) i j m = blobCoeff B (slotOf i j) m := by
  unfold Krow slotOf decodeBlob
  by_cases hj5 : j < 5
  · simp [hj5, hi, hm, readBlobPoly, Array.getD, Level.k, Level.l]
    rw [Nat.mul_comm]
  · simp [hj5, hi, hm, readBlobPoly, Array.getD, Level.k, Level.l]

theorem zrow_resp (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 3309) (hs : MLDSA.KS.Host.SigAt cd 38276 sig)
    (c : Array Nat) (j m : Nat) (hj : j < 5) (hm : m < 256) :
    Zrow (responseE .l65 (fields .l65 sig)) c j m =
      (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn cd 38276 j)))).getD m 0 := by
  unfold Zrow
  rw [if_pos hj, response_eq]
  have e : (responseN .l65 (fields .l65 sig)).getD j #[] = transformN false (fun k =>
      (zNoble .l65 (fieldN Level.l65.zBits (fields .l65 sig) (256 * j + k)) % (q : Int)).toNat) := by
    unfold responseN
    simp [Array.getD, hj, Level.l]
  rw [e, ← transform_eq]
  apply L12e.coef_congr _ _ _ m hm
  intro k hk
  rw [MLDSA.KS.Dec.zcoef_noble _ _ j (poly_of cd sig hl hs j hj) k hk]
  rfl

theorem matrixIn65_congr (cd : Nat → UInt8) (K K' Z Z' : Nat → Nat → Nat)
    (hK : ∀ j m, j < 6 → m < 256 → K j m = K' j m) (hZ : ∀ j m, j < 6 → m < 256 → Z j m = Z' j m)
    (h : MatrixIn65 cd K Z) : MatrixIn65 cd K' Z' :=
  ⟨fun n j o hn hj ho => by rw [← hK _ _ hj (by omega), ← hK _ _ hj (by omega)]; exact h.kw n j o hn hj ho,
   fun n j o hn hj ho => by rw [← hZ _ _ hj (by omega), ← hZ _ _ hj (by omega)]; exact h.zw n j o hn hj ho,
   fun j m hj hm => by rw [← hK _ _ hj hm]; exact h.kb j m hj hm,
   fun j m hj hm => by rw [← hZ _ _ hj hm]; exact h.zb j m hj hm⟩

end L12h
