/- SPDX-License-Identifier: MIT
   L12h: the input of the matrix kernel that the verifier assembles in memory, as L12b's `MatrixIn65`.

   `_matrixRowsAt65` (pcs 2463..2746) calls the matrix kernel six times on the 24816 bytes at 1090. For row i the
   memory there holds (`MxMem`):
   * at 1090 + 3080 j (j < 5) the forward kernel's answer on response polynomial j, at 16490 its answer on the
     challenge (left there by `decode` and by the challenge stage);
   * at 19570 (input offset 0x4830) the hint word of row i;
   * at 19570 + 32 .. 19570 + 5280 the bytes of the key slots 5 i .. 5 i + 4 (the matrix row, headers included,
     copied from the calldata), at 24882 the 1024 data bytes of slot 30 + i (t1 row i).
   `mxIn_of`: such a memory gives `MatrixIn65` for `Krow (decodeBlob .l65 B) i` and the forward kernel's values;
   `mxBits_of`: the hint word reaches 0x4830 (`hbits` of L12d `matrix65_row`). -/
import L12h.Words
import L12h.Discharge

set_option autoImplicit false

namespace L12h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g

/-- The memory of the matrix kernel's input for row i (hint word hw). -/
structure MxMem (cd : Nat → UInt8) (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (N : Nat → Nat) : Prop where
  z : ∀ j x, j < 5 → x < 3080 → N (1090 + 3080 * j + x) = (Z j).getD x 0
  c : ∀ x, x < 3080 → N (16490 + x) = Bc.getD x 0
  hint : ∀ x, x < 32 → N (19570 + x) = hw / 256 ^ (31 - x) % 256
  key : ∀ x, 32 ≤ x → x < 5280 → N (19570 + x) = (cd (132 + 5280 * i + x)).toNat
  t1 : ∀ x, x < 1024 → N (24882 + x) = (cd (31844 + 1056 * i + x)).toNat

/-- The key slot of column j of row i: 5 i + j for the matrix, 30 + i for t1. -/
def slotOf (i j : Nat) : Nat := if j < 5 then 5 * i + j else 30 + i

theorem getD_lt256 (B : List Nat) (h : ∀ v ∈ B, v < 256) (x : Nat) : B.getD x 0 < 256 := by
  rw [List.getD_eq_getElem?_getD]
  cases hx : B[x]? with
  | none => decide
  | some v => exact h v (List.mem_of_getElem? hx)

/-- The key fields of the calldata blob. -/
theorem blobCoeff_cd (B : List UInt8) (dig sig : List Nat) (hd : dig.length = 32) (hB : B.length = 38112)
    (s m : Nat) (hs : s < 36) (hm : m < 256) :
    blobCoeff B s m = wordN 4 (fun x => (cdOfL (verifyInput (B.map UInt8.toNat) dig sig) x).toNat)
      (132 + 1056 * s + 32 + 32 * (m / 8) + (28 - 4 * (m % 8))) := by
  unfold blobCoeff
  rw [← vi_word dig sig hd B (1056 * s + (32 + 32 * (m / 8))) (by rw [hB]; omega)]
  unfold cdword
  rw [wordAt_eq, field_word _ _ _ (Nat.mod_lt _ (by decide)) (fun i _ => UInt8.toNat_lt _)]
  congr 1
  omega

theorem cdOfL_rm (N : Nat → Nat) (x : Nat) (hx : x < 24816) :
    (readMem N 1090 24816).getD x 0 % 256 = N (1090 + x) % 256 := by
  rw [MLDSA.KS.Q.rm_getD N 1090 24816 x hx]

/-- **The matrix kernel's input**: a memory `MxMem` gives L12b's `MatrixIn65` for row i of the decoded key and the
    values of the forward kernel's answers. -/
theorem mxIn_of (B : List UInt8) (dig sig : List Nat) (hd : dig.length = 32) (hB : B.length = 38112)
    (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (hi : i < 6) (N : Nat → Nat)
    (H : MxMem (cdOfL (verifyInput (B.map UInt8.toNat) dig sig)) Z Bc hw i N)
    (V : Nat → Nat → Nat) (hZ : ∀ j, j < 5 → FwdOut65 (Z j) (V j)) (hC : FwdOut65 Bc (V 5))
    (hk : KeyBound .l65 B) :
    MatrixIn65 (cdOfL (readMem N 1090 24816)) (fun j m => blobCoeff B (slotOf i j) m) V := by
  refine ⟨fun n j o hn hj ho => ?_, fun n j o hn hj ho => ?_, fun j m hj hm => ?_, fun j m hj hm => ?_⟩
  · -- key words
    show wand DME (cdword _ (kaddr n j o)) = blobCoeff B (slotOf i j) (4 * n + o) +
      blobCoeff B (slotOf i j) (4 * n + 2 + o) * 2^64
    rw [cdword_cdOfL, wand_dme_word _ _ (fun _ _ => Nat.mod_lt _ (by decide))]
    have hs : slotOf i j < 36 := by unfold slotOf; split <;> omega
    have side : ∀ m u, ((m = 4 * n + o ∧ u = 28) ∨ (m = 4 * n + 2 + o ∧ u = 20)) →
        wordN 4 (fun x => (readMem N 1090 24816).getD x 0 % 256) (kaddr n j o + u) = blobCoeff B (slotOf i j) m := by
      intro m u hmu
      rw [blobCoeff_cd B dig sig hd hB _ _ hs (by omega)]
      apply wordN_congr'
      intro t ht
      have hk : kaddr n j o + u + t < 24816 := by unfold kaddr; omega
      rw [cdOfL_rm N _ hk]
      by_cases hj5 : j < 5
      · have e : 1090 + (kaddr n j o + u + t) = 19570 + (kaddr n j o + u + t - 18480) := by unfold kaddr; omega
        rw [e, H.key _ (by unfold kaddr; omega) (by unfold kaddr; omega), Nat.mod_eq_of_lt (UInt8.toNat_lt _)]
        unfold slotOf
        rw [if_pos hj5]
        congr 2
        unfold kaddr
        omega
      · have e : 1090 + (kaddr n j o + u + t) = 24882 + (kaddr n j o + u + t - 23792) := by unfold kaddr; omega
        rw [e, H.t1 _ (by unfold kaddr; omega), Nat.mod_eq_of_lt (UInt8.toNat_lt _)]
        unfold slotOf
        rw [if_neg hj5]
        congr 2
        unfold kaddr
        omega
    rw [side (4 * n + o) 28 (Or.inl ⟨rfl, rfl⟩), side (4 * n + 2 + o) 20 (Or.inr ⟨rfl, rfl⟩)]
  · -- response and challenge words
    rw [cdword_cdOfL]
    have hZj : FwdOut65 (if j < 5 then Z j else Bc) (V j) := by
      by_cases hj5 : j < 5
      · rw [if_pos hj5]; exact hZ j hj5
      · rw [if_neg hj5, show j = 5 by omega]; exact hC
    rw [← hZj.2.2.2 n o hn ho]
    congr 1
    apply wordN_congr'
    intro t ht
    unfold zaddr
    rw [cdOfL_rm N _ (by omega)]
    have hlt := getD_lt256 _ hZj.2.1 (48 * n + 24 * o + t)
    by_cases hj5 : j < 5
    · rw [if_pos hj5] at hlt ⊢
      rw [show 1090 + (j * 3080 + n * 48 + 24 * o + t) = 1090 + 3080 * j + (48 * n + 24 * o + t) by omega,
        H.z j _ hj5 (by omega)]
      exact Nat.mod_eq_of_lt hlt
    · rw [if_neg hj5] at hlt ⊢
      rw [show 1090 + (j * 3080 + n * 48 + 24 * o + t) = 16490 + (48 * n + 24 * o + t) by omega, H.c _ (by omega)]
      exact Nat.mod_eq_of_lt hlt
  · exact hk _ _ (by unfold slotOf; show _ < 6 * (5 + 1); split <;> omega) hm
  · by_cases hj5 : j < 5
    · exact (hZ j hj5).2.2.1 m hm
    · rw [show j = 5 by omega]; exact hC.2.2.1 m hm

end L12h
