/- SPDX-License-Identifier: MIT
   L12h: one matrix call of `_matrixRowsAt65`, from the verifier's memory.

   `At2452 cd Bh Z Bc M`: the memory after the forward call on the challenge (pc 2452): the transcript length 98 at
   128, the bytes 0, 0 and the digest at 224..258, the hint answer at 898, the five response answers at
   1090 + 3080 j, the challenge answer at 16490.

   `rowMem P ko to ha`: the memory after the copies of row i (key slots from calldata offset ko, t1 row from to,
   hint word from ha) over P, as the generated pieces `tMx0`..`tMx5` write it.

   `row_call`: the matrix call on this memory answers nist-lean's `evmRow .l65 (decodeBlob .l65 B) z ĉ hR err i`,
   for the response z = `responseE .l65 (fields .l65 sig)` and ĉ = NTT(c) of the forward kernel's answer at 16490. -/
import L12h.Rows

set_option autoImplicit false

namespace L12h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g

/-- The memory at pc 2452. -/
structure At2452 (cd : Nat → UInt8) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (M : Nat → Nat) : Prop where
  len : wordAt M 128 = 98
  z224 : M 224 = 0
  z225 : M 225 = 0
  dig : ∀ i, i < 32 → M (226 + i) = (cd (36 + i)).toNat
  hint : ∀ x, x < 192 → M (898 + x) = Bh.getD x 0
  zs : ∀ j x, j < 5 → x < 3080 → M (1090 + 3080 * j + x) = (Z j).getD x 0
  cs : ∀ x, x < 3080 → M (16490 + x) = Bc.getD x 0

/-- The key row copy (5280 bytes from calldata offset ko) at 19570. -/
def keyCopy (cd : Nat → UInt8) (ko : Nat) : List Nat := (List.range 0x14a0).map fun i => (cd (ko + i)).toNat

/-- The t1 row copy (1024 bytes from calldata offset to) at 24882. -/
def tCopy (cd : Nat → UInt8) (to : Nat) : List Nat := (List.range 0x400).map fun i => (cd (to + i)).toNat

/-- The memory of the matrix call of a row. -/
def rowMem (cd : Nat → UInt8) (P : Nat → Nat) (ko to ha : Nat) : Nat → Nat :=
  writeMem (mstore (writeMem P 0x4c72 (keyCopy cd ko)) 0x4c72 (wordAt (writeMem P 0x4c72 (keyCopy cd ko)) ha)) 0x6132
    (tCopy cd to)

theorem rowMem_low (cd : Nat → UInt8) (P : Nat → Nat) (ko to ha x : Nat) (hx : x < 19570) :
    rowMem cd P ko to ha x = P x := by
  unfold rowMem
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl hx),
    MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl hx)]

theorem wordAt_low (P : Nat → Nat) (a : Nat) (L : List Nat) (ha : a + 32 ≤ 19570) :
    wordAt (writeMem P 0x4c72 L) a = wordAt P a := by
  rw [wordAt_eq, wordAt_eq]
  apply wordN_congr
  intro t ht
  exact MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))

theorem rowMem_mx (cd : Nat → UInt8) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (M P : Nat → Nat)
    (A : At2452 cd Bh Z Bc M) (i ko to ha : Nat) (hko : ko = 132 + 5280 * i) (hto : to = 31844 + 1056 * i)
    (hP : ∀ x, 1090 ≤ x → x < 19570 → P x = M x) :
    MxMem cd Z Bc (wordAt (writeMem P 0x4c72 (keyCopy cd ko)) ha) i (rowMem cd P ko to ha) where
  z j x hj hx := by
    rw [rowMem_low _ _ _ _ _ _ (by omega), hP _ (by omega) (by omega), A.zs j x hj hx]
  c x hx := by
    rw [rowMem_low _ _ _ _ _ _ (by omega), hP _ (by omega) (by omega), A.cs x hx]
  hint x hx := by
    unfold rowMem
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))]
    unfold mstore
    rw [if_pos ⟨by omega, by omega⟩, show 0x4c72 + 31 - (19570 + x) = 31 - x by omega]
  key x h1 h2 := by
    unfold rowMem
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
    unfold keyCopy
    rw [MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), hko]
    congr 2
    omega
  t1 x hx := by
    unfold rowMem tCopy
    rw [MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), hto]
    congr 2
    omega

theorem rm_length' (N : Nat → Nat) (a n : Nat) : (readMem N a n).length = n := by simp [readMem]

/-- **One matrix call**: the answer is nist-lean's `evmRow` of row i. -/
theorem row_call (F : Env3) (hp fw mx : Nat) (SC : SubCalls65 F hp fw mx L12f.img170)
    (B : List UInt8) (dig : List Nat) (sig : Bytes) (hd : dig.length = 32) (hB : B.length = 38112)
    (hs : sig.length = 3309)
    (hcd : F.toEnv.cd = cdOfL (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (hk : KeyBound .l65 B) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (c : Poly) (M P : Nat → Nat)
    (A : At2452 F.toEnv.cd Bh Z Bc M) (hZ : ∀ j, j < 5 → ZOk F.toEnv.cd j (Z j))
    (hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0))
    (hR : Rows) (hbit : ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k)
    (err : PhaseError) (i ko to ha : Nat) (hi : i < 6) (hko : ko = 132 + 5280 * i) (hto : to = 31844 + 1056 * i)
    (hha : ha = 898 + 32 * i) (hP : ∀ x, 322 + 128 * i ≤ x → x < 19570 → P x = M x) :
    ∃ out : List Nat, F.toEnv.call mx (readMem (rowMem F.toEnv.cd P ko to ha) 0x442 0x60f0) = some out ∧
      out.map UInt8.ofNat = evmRow .l65 (decodeBlob .l65 B) (responseE .l65 (fields .l65 sig))
        (transformE false c) hR err i := by
  have SA : MLDSA.KS.Host.SigAt F.toEnv.cd 38276 sig := by rw [hcd]; exact sigAt_vi B dig hd hB sig
  have H := rowMem_mx F.toEnv.cd Bh Z Bc M P A i ko to ha hko hto (fun x h1 h2 => hP x (by omega) h2)
  let V : Nat → Nat → Nat := fun j m => if j < 5 then
    (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn F.toEnv.cd 38276 j)))).getD m 0 else (transformE false c).getD m 0
  have hMI := mxIn_of B dig (sig.map UInt8.toNat) hd hB Z Bc _ i hi _ (by rw [← hcd]; exact H) V
    (fun j hj => by
      show FwdOut65 (Z j) (fun m => if j < 5 then _ else _)
      simp only [hj, if_true]; exact hZ j hj)
    (by show FwdOut65 Bc (fun m => if 5 < 5 then _ else _); simp only [show ¬ (5 < 5) by decide, if_false]; exact hC) hk
  have hMI' := matrixIn65_congr _ _ (Krow (decodeBlob .l65 B) i) _ (Zrow (responseE .l65 (fields .l65 sig)) (transformE false c))
    (fun j m hj hm => (krow_blob B i j m hi hj hm).symm)
    (fun j m hj hm => by
      show (if j < 5 then _ else _) = _
      by_cases hj5 : j < 5
      · rw [if_pos hj5, zrow_resp F.toEnv.cd sig hs SA _ j m hj5 hm]
      · rw [if_neg hj5]; unfold Zrow; rw [if_neg hj5]) hMI
  have hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k =
      (cdword (cdOfL (readMem (rowMem F.toEnv.cd P ko to ha) 1090 24816)) 0x4830).testBit k := by
    intro k hk
    rw [mxBits_of _ _ _ _ _ _ H k hk, wordAt_low _ _ _ (by omega), ← hbit i hi k, wordAt_eq]
    congr 1
    apply wordN_congr'
    intro t ht
    rw [hP _ (by omega) (by omega), hha, show 898 + 32 * i + t = 898 + (32 * i + t) by omega,
      A.hint _ (by omega)]
  obtain ⟨out, h1, h2, -⟩ := mx_row SC (readMem (rowMem F.toEnv.cd P ko to ha) 1090 24816)
    (by rw [rm_length']; decide) (decodeBlob .l65 B) (responseE .l65 (fields .l65 sig)) (transformE false c) hR err i
    hMI' hbits
  exact ⟨out, h1, h2⟩

end L12h
