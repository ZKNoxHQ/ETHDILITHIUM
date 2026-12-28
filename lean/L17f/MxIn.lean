/- SPDX-License-Identifier: MIT
   L17f: the input of the ML-DSA-87 matrix kernel that the verifier assembles in memory, as L17b's `MatrixIn87`
   (the 87 analog of L12h's MxIn and Rows).

   `_matrixRowsAt87` (pcs 3493..3913) calls the matrix kernel eight times on the 33088 bytes at 1346. For row i the
   memory there holds (`MxMem87`):
   * at 1346 + 3080 j (j < 7) the forward kernel's answer on response polynomial j, at 22906 its answer on the
     challenge;
   * at 25986 (input offset 24640) the hint word of row i;
   * at 25986 + 32 .. 25986 + 7392 the bytes of the key slots 7 i .. 7 i + 6 (headers of slots 7 i + 1 .. included),
     at 33410 the 1024 data bytes of slot 56 + i (t1 row i).
   `mxIn87_of`: such a memory gives `MatrixIn87` for `Krow87 (decodeBlob .l87 B) i` and the forward kernel's values;
   `mxBits87_of`: the hint word reaches offset 24640. -/
import L17f.Early
import L12h.Tail

set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Wire L17b
open L12 (vi_word)
open L12g (FwdOut65)
open L12b (KeyBound DME)
open L12h (cdword_cdOfL wand_dme_word field_word wordN_congr' getD_lt256)

/-- The memory of the matrix kernel's input for row i (hint word hw). -/
structure MxMem87 (cd : Nat → UInt8) (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (N : Nat → Nat) : Prop where
  z : ∀ j x, j < 7 → x < 3080 → N (1346 + 3080 * j + x) = (Z j).getD x 0
  c : ∀ x, x < 3080 → N (22906 + x) = Bc.getD x 0
  hint : ∀ x, x < 32 → N (25986 + x) = hw / 256 ^ (31 - x) % 256
  key : ∀ x, 32 ≤ x → x < 7392 → N (25986 + x) = (cd (132 + 7392 * i + x)).toNat
  t1 : ∀ x, x < 1024 → N (33410 + x) = (cd (59300 + 1056 * i + x)).toNat

/-- The key slot of column j of row i: 7 i + j for the matrix, 56 + i for t1. -/
def slotOf87 (i j : Nat) : Nat := if j < 7 then 7 * i + j else 56 + i

/-- The key fields of the calldata blob. -/
theorem blobCoeff_cd87 (B : List UInt8) (dig sig : List Nat) (hd : dig.length = 32) (hB : B.length = 67680)
    (s m : Nat) (hs : s < 64) (hm : m < 256) :
    blobCoeff B s m = wordN 4 (fun x => (cdOfL (verifyInput (B.map UInt8.toNat) dig sig) x).toNat)
      (132 + 1056 * s + 32 + 32 * (m / 8) + (28 - 4 * (m % 8))) := by
  unfold blobCoeff
  rw [← vi_word dig sig hd B (1056 * s + (32 + 32 * (m / 8))) (by rw [hB]; omega)]
  unfold cdword
  rw [wordAt_eq, field_word _ _ _ (Nat.mod_lt _ (by decide)) (fun i _ => UInt8.toNat_lt _)]
  congr 1
  omega

theorem cdOfL_rm87 (N : Nat → Nat) (x : Nat) (hx : x < 33088) :
    (readMem N 1346 33088).getD x 0 % 256 = N (1346 + x) % 256 := by
  rw [MLDSA.KS.Q.rm_getD N 1346 33088 x hx]

/-- **The matrix kernel's input**: a memory `MxMem87` gives L17b's `MatrixIn87` for row i of the decoded key and
    the values of the forward kernel's answers. -/
theorem mxIn87_of (B : List UInt8) (dig sig : List Nat) (hd : dig.length = 32) (hB : B.length = 67680)
    (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (hi : i < 8) (N : Nat → Nat)
    (H : MxMem87 (cdOfL (verifyInput (B.map UInt8.toNat) dig sig)) Z Bc hw i N)
    (V : Nat → Nat → Nat) (hZ : ∀ j, j < 7 → FwdOut65 (Z j) (V j)) (hC : FwdOut65 Bc (V 7))
    (hk : KeyBound .l87 B) :
    MatrixIn87 (cdOfL (readMem N 1346 33088)) (fun j m => blobCoeff B (slotOf87 i j) m) V := by
  refine ⟨fun n j o hn hj ho => ?_, fun n j o hn hj ho => ?_, fun j m hj hm => ?_, fun j m hj hm => ?_⟩
  · -- key words
    show wand DME (cdword _ (kaddr87 n j o)) = blobCoeff B (slotOf87 i j) (4 * n + o) +
      blobCoeff B (slotOf87 i j) (4 * n + 2 + o) * 2^64
    rw [cdword_cdOfL, wand_dme_word _ _ (fun _ _ => Nat.mod_lt _ (by decide))]
    have hs : slotOf87 i j < 64 := by unfold slotOf87; split <;> omega
    have side : ∀ m u, ((m = 4 * n + o ∧ u = 28) ∨ (m = 4 * n + 2 + o ∧ u = 20)) →
        wordN 4 (fun x => (readMem N 1346 33088).getD x 0 % 256) (kaddr87 n j o + u) =
          blobCoeff B (slotOf87 i j) m := by
      intro m u hmu
      rw [blobCoeff_cd87 B dig sig hd hB _ _ hs (by omega)]
      apply wordN_congr'
      intro t ht
      have hk : kaddr87 n j o + u + t < 33088 := by unfold kaddr87; omega
      rw [cdOfL_rm87 N _ hk]
      by_cases hj7 : j < 7
      · have e : 1346 + (kaddr87 n j o + u + t) = 25986 + (kaddr87 n j o + u + t - 24640) := by
          unfold kaddr87; omega
        rw [e, H.key _ (by unfold kaddr87; omega) (by unfold kaddr87; omega), Nat.mod_eq_of_lt (UInt8.toNat_lt _)]
        unfold slotOf87
        rw [if_pos hj7]
        congr 2
        unfold kaddr87
        omega
      · have e : 1346 + (kaddr87 n j o + u + t) = 33410 + (kaddr87 n j o + u + t - 32064) := by
          unfold kaddr87; omega
        rw [e, H.t1 _ (by unfold kaddr87; omega), Nat.mod_eq_of_lt (UInt8.toNat_lt _)]
        unfold slotOf87
        rw [if_neg hj7]
        congr 2
        unfold kaddr87
        omega
    rw [side (4 * n + o) 28 (Or.inl ⟨rfl, rfl⟩), side (4 * n + 2 + o) 20 (Or.inr ⟨rfl, rfl⟩)]
  · -- response and challenge words
    rw [cdword_cdOfL]
    have hZj : FwdOut65 (if j < 7 then Z j else Bc) (V j) := by
      by_cases hj7 : j < 7
      · rw [if_pos hj7]; exact hZ j hj7
      · rw [if_neg hj7, show j = 7 by omega]; exact hC
    rw [← hZj.2.2.2 n o hn ho]
    congr 1
    apply wordN_congr'
    intro t ht
    unfold zaddr87
    rw [cdOfL_rm87 N _ (by omega)]
    have hlt := getD_lt256 _ hZj.2.1 (48 * n + 24 * o + t)
    by_cases hj7 : j < 7
    · rw [if_pos hj7] at hlt ⊢
      rw [show 1346 + (j * 3080 + n * 48 + 24 * o + t) = 1346 + 3080 * j + (48 * n + 24 * o + t) by omega,
        H.z j _ hj7 (by omega)]
      exact Nat.mod_eq_of_lt hlt
    · rw [if_neg hj7] at hlt ⊢
      rw [show 1346 + (j * 3080 + n * 48 + 24 * o + t) = 22906 + (48 * n + 24 * o + t) by omega, H.c _ (by omega)]
      exact Nat.mod_eq_of_lt hlt
  · exact Nat.lt_trans (hk _ _ (by unfold slotOf87; show _ < 8 * (7 + 1); split <;> omega) hm) (by decide)
  · by_cases hj7 : j < 7
    · exact (hZ j hj7).2.2.1 m hm
    · rw [show j = 7 by omega]; exact hC.2.2.1 m hm

theorem mxBits87_of (cd : Nat → UInt8) (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (N : Nat → Nat)
    (H : MxMem87 cd Z Bc hw i N) (k : Nat) (hk : k < 256) :
    (cdword (cdOfL (readMem N 1346 33088)) 24640).testBit k = hw.testBit k := by
  rw [cdword_cdOfL]
  have e : wordN 32 (fun x => (readMem N 1346 33088).getD x 0 % 256) 24640 =
      wordN 32 (mstore (fun _ => 0) 0 hw) 0 := by
    apply wordN_congr'
    intro t ht
    rw [cdOfL_rm87 N _ (by omega), show 1346 + (24640 + t) = 25986 + t by omega, H.hint t ht, Nat.mod_mod]
    unfold mstore
    rw [if_pos ⟨by omega, by omega⟩, show 0 + 31 - (0 + t) = 31 - t by omega]
  rw [e, wordN_mstore_in 32 _ 0 hw 0 (Nat.le_refl _) (Nat.le_refl _), show 0 + 32 - 0 - 32 = 0 by rfl, Nat.pow_zero,
    Nat.div_one, show (256 : Nat) ^ 32 = 2 ^ 256 by rfl, Nat.testBit_mod_two_pow]
  simp [hk]

theorem krow_blob87 (B : List UInt8) (i j m : Nat) (hi : i < 8) (hj : j < 8) (hm : m < 256) :
    L17d.Krow87 (decodeBlob .l87 B) i j m = blobCoeff B (slotOf87 i j) m := by
  unfold L17d.Krow87 slotOf87 decodeBlob
  by_cases hj7 : j < 7
  · simp [hj7, hi, hm, readBlobPoly, Array.getD, Level.k, Level.l]
    rw [Nat.mul_comm]
  · simp [hj7, hi, hm, readBlobPoly, Array.getD, Level.k, Level.l]

theorem zrow_resp87 (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 4627) (hs : MLDSA.KS.Host.SigAt cd 67844 sig)
    (c : Array Nat) (j m : Nat) (hj : j < 7) (hm : m < 256) :
    L17d.Zrow87 (responseE .l87 (fields .l87 sig)) c j m =
      (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn87 cd 67844 j)))).getD m 0 := by
  unfold L17d.Zrow87
  rw [if_pos hj, response_eq]
  have e : (responseN .l87 (fields .l87 sig)).getD j #[] = transformN false (fun k =>
      (zNoble .l87 (fieldN Level.l87.zBits (fields .l87 sig) (256 * j + k)) % (q : Int)).toNat) := by
    unfold responseN
    simp [Array.getD, hj, Level.l]
  rw [e, ← transform_eq]
  apply L12e.coef_congr _ _ _ m hm
  intro k hk
  rw [MLDSA.KS.L5g.zcoef87_noble _ _ j (poly_of87 cd sig hl hs j hj) k hk]
  rfl

theorem matrixIn87_congr (cd : Nat → UInt8) (K K' Z Z' : Nat → Nat → Nat)
    (hK : ∀ j m, j < 8 → m < 256 → K j m = K' j m) (hZ : ∀ j m, j < 8 → m < 256 → Z j m = Z' j m)
    (h : MatrixIn87 cd K Z) : MatrixIn87 cd K' Z' :=
  ⟨fun n j o hn hj ho => by rw [← hK _ _ hj (by omega), ← hK _ _ hj (by omega)]; exact h.kw n j o hn hj ho,
   fun n j o hn hj ho => by rw [← hZ _ _ hj (by omega), ← hZ _ _ hj (by omega)]; exact h.zw n j o hn hj ho,
   fun j m hj hm => by rw [← hK _ _ hj hm]; exact h.kb j m hj hm,
   fun j m hj hm => by rw [← hZ _ _ hj hm]; exact h.zb j m hj hm⟩

end L17f
