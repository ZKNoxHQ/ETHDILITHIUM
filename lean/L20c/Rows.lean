/- SPDX-License-Identifier: MIT
   L20c: one matrix call of `_matrixRowsAt65` with the free pointer bs and the key's calldata offset kb symbolic
   (L12h's `row_call` is the case bs = 258, kb = 132 of the digest entry).

   The proof goes through a *virtual digest frame*: the memory `shM bs N` (N read 258 - bs bytes lower) and the
   calldata `cdV B sig` of the digest entry on the same key and signature. L12h's `mxIn_of` / `mx_row` apply there
   unchanged, and `rm_row` moves the kernel's input back to the real frame. -/
import L12h.Tail
import L20c.Base

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g L12h

/-- The memory N seen from a frame whose free pointer is 258 instead of bs. -/
def shM (bs : Nat) (N : Nat → Nat) : Nat → Nat := fun a => N (a + bs - 258)

/-- The digest entry's calldata on the key B and the signature sig (digest 0). -/
def cdV (B : List UInt8) (sig : Bytes) : Nat → UInt8 :=
  cdOfL (verifyInput (B.map UInt8.toNat) ((List.replicate 32 (0 : UInt8)).map UInt8.toNat) (sig.map UInt8.toNat))

theorem dig0_len : ((List.replicate 32 (0 : UInt8)).map UInt8.toNat).length = 32 := by simp

/-- The facts of pc 2452 that the matrix calls read (P-generic). -/
structure RowsAt (bs : Nat) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (M : Nat → Nat) : Prop where
  hint : ∀ x, x < 192 → M (bs + 640 + x) = Bh.getD x 0
  zs : ∀ j x, j < 5 → x < 3080 → M (bs + 832 + 3080 * j + x) = (Z j).getD x 0
  cs : ∀ x, x < 3080 → M (bs + 16232 + x) = Bc.getD x 0

/-- The memory of the matrix call of a row (key slots from calldata offset ko, t1 row from to, hint word at ha). -/
def rowMemP (cd : Nat → UInt8) (N : Nat → Nat) (bs ko to ha : Nat) : Nat → Nat :=
  writeMem (mstore (writeMem N (bs + 19312) (keyCopy cd ko)) (bs + 19312)
    (wordAt (writeMem N (bs + 19312) (keyCopy cd ko)) ha)) (bs + 24624) (tCopy cd to)

theorem rowMemP_low (cd : Nat → UInt8) (N : Nat → Nat) (bs ko to ha x : Nat) (hx : x < bs + 19312) :
    rowMemP cd N bs ko to ha x = N x := by
  unfold rowMemP
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl hx),
    MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl hx)]

theorem keyCopy_len (cd : Nat → UInt8) (ko : Nat) : (keyCopy cd ko).length = 5280 := by simp [keyCopy]
theorem tCopy_len (cd : Nat → UInt8) (to : Nat) : (tCopy cd to).length = 1024 := by simp [tCopy]

theorem wm_eq (X Y : Nat → Nat) (a b : Nat) (L : List Nat) (x y : Nat) (hx : x - a = y - b)
    (hin : (a ≤ x ∧ x < a + L.length) ↔ (b ≤ y ∧ y < b + L.length))
    (hout : ¬ (a ≤ x ∧ x < a + L.length) → X x = Y y) : writeMem X a L x = writeMem Y b L y := by
  unfold writeMem
  by_cases h : a ≤ x ∧ x < a + L.length
  · rw [if_pos h, if_pos (hin.mp h), hx]
  · rw [if_neg h, if_neg (fun h' => h (hin.mpr h'))]; exact hout h

theorem ms_eq (X Y : Nat → Nat) (a b v x y : Nat) (hx : x - a = y - b)
    (hin : (a ≤ x ∧ x < a + 32) ↔ (b ≤ y ∧ y < b + 32))
    (hout : ¬ (a ≤ x ∧ x < a + 32) → X x = Y y) : mstore X a v x = mstore Y b v y := by
  unfold mstore
  by_cases h : a ≤ x ∧ x < a + 32
  · rw [if_pos h, if_pos (hin.mp h), show a + 31 - x = b + 31 - y by omega]
  · rw [if_neg h, if_neg (fun h' => h (hin.mpr h'))]; exact hout h

/-- The virtual frame's row memory is the real one, 258 - bs bytes lower. -/
theorem rowMem_sh (cd cd' : Nat → UInt8) (N : Nat → Nat) (bs ko to ha ko' to' ha' : Nat)
    (hK : keyCopy cd' ko' = keyCopy cd ko) (hT : tCopy cd' to' = tCopy cd to) (hha : ha' + bs = ha + 258)
    (hh1 : 258 ≤ ha') (hh2 : ha' + 32 ≤ 19570) (t : Nat) (ht : t < 24816) :
    L12h.rowMem cd' (shM bs N) ko' to' ha' (1090 + t) = rowMemP cd N bs ko to ha (bs + 832 + t) := by
  have hw : wordAt (writeMem (shM bs N) 0x4c72 (keyCopy cd' ko')) ha' =
      wordAt (writeMem N (bs + 19312) (keyCopy cd ko)) ha := by
    rw [wordAt_eq, wordAt_eq]
    apply wordN_congr'
    intro u hu
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))]
    show N (ha' + u + bs - 258) = _
    congr 1; omega
  unfold L12h.rowMem rowMemP
  rw [hw, hK, hT]
  apply wm_eq _ _ _ _ _ _ _ (by omega) (by rw [tCopy_len]; omega)
  intro h1
  apply ms_eq _ _ _ _ _ _ _ (by omega) (by omega)
  intro h2
  apply wm_eq _ _ _ _ _ _ _ (by omega) (by rw [keyCopy_len]; omega)
  intro _
  show N (1090 + t + bs - 258) = N (bs + 832 + t)
  congr 1; omega

theorem rm_row (cd cd' : Nat → UInt8) (N : Nat → Nat) (bs ko to ha ko' to' ha' : Nat)
    (hK : keyCopy cd' ko' = keyCopy cd ko) (hT : tCopy cd' to' = tCopy cd to) (hha : ha' + bs = ha + 258)
    (hh1 : 258 ≤ ha') (hh2 : ha' + 32 ≤ 19570) :
    readMem (L12h.rowMem cd' (shM bs N) ko' to' ha') 0x442 0x60f0 = readMem (rowMemP cd N bs ko to ha) (bs + 832) 24816 := by
  unfold readMem
  apply List.map_congr_left
  intro t ht
  rw [List.mem_range] at ht
  exact rowMem_sh cd cd' N bs ko to ha ko' to' ha' hK hT hha hh1 hh2 t ht

/-- The rows of the key in the virtual calldata. -/
theorem keyCopy_V (B : List UInt8) (sig : Bytes) (hB : B.length = 38112) (cd : Nat → UInt8) (kb : Nat)
    (hblob : ∀ k, k < 38112 → (cd (kb + k)).toNat = (B.getD k 0).toNat) (i : Nat) (hi : i < 6) :
    keyCopy (cdV B sig) (132 + 5280 * i) = keyCopy cd (kb + 5280 * i) := by
  unfold keyCopy
  apply List.map_congr_left
  intro j hj
  rw [List.mem_range] at hj
  rw [show 132 + 5280 * i + j = 132 + (5280 * i + j) by omega, show kb + 5280 * i + j = kb + (5280 * i + j) by omega,
    hblob _ (by omega)]
  exact vi_blob _ _ (sig.map UInt8.toNat) dig0_len B rfl _ (by omega)

theorem tCopy_V (B : List UInt8) (sig : Bytes) (hB : B.length = 38112) (cd : Nat → UInt8) (kb : Nat)
    (hblob : ∀ k, k < 38112 → (cd (kb + k)).toNat = (B.getD k 0).toNat) (i : Nat) (hi : i < 6) :
    tCopy (cdV B sig) (31844 + 1056 * i) = tCopy cd (kb + 31712 + 1056 * i) := by
  unfold tCopy
  apply List.map_congr_left
  intro j hj
  rw [List.mem_range] at hj
  rw [show 31844 + 1056 * i + j = 132 + (31712 + 1056 * i + j) by omega,
    show kb + 31712 + 1056 * i + j = kb + (31712 + 1056 * i + j) by omega, hblob _ (by omega)]
  exact vi_blob _ _ (sig.map UInt8.toNat) dig0_len B rfl _ (by omega)

/-- The response polynomials' inputs agree in the two calldatas. -/
theorem polyIn_V (B : List UInt8) (sig : Bytes) (hB : B.length = 38112) (hs : sig.length = 3309)
    (cd : Nat → UInt8) (sg : Nat) (SA : MLDSA.KS.Host.SigAt cd sg sig) (j : Nat) (hj : j < 5) :
    polyIn (cdV B sig) 38276 j = polyIn cd sg j := by
  have SV : MLDSA.KS.Host.SigAt (cdV B sig) 38276 sig := sigAt_vi B _ dig0_len hB sig
  unfold polyIn
  apply List.map_congr_left
  intro t ht
  rw [List.mem_range] at ht
  rw [show 38276 + 44 + 640 * j + t = 38276 + (44 + 640 * j + t) by omega,
    show sg + 44 + 640 * j + t = sg + (44 + 640 * j + t) by omega, SV _ (by omega), SA _ (by omega)]

/-- The row memory of the virtual frame is L12h's `MxMem`. -/
theorem rowMem_mxV (cd : Nat → UInt8) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (bs : Nat)
    (N : Nat → Nat) (hzs : ∀ j x, j < 5 → x < 3080 → N (bs + 832 + 3080 * j + x) = (Z j).getD x 0)
    (hcs : ∀ x, x < 3080 → N (bs + 16232 + x) = Bc.getD x 0) (i ko to ha : Nat) (hko : ko = 132 + 5280 * i)
    (hto : to = 31844 + 1056 * i) :
    MxMem cd Z Bc (wordAt (writeMem (shM bs N) 0x4c72 (keyCopy cd ko)) ha) i (L12h.rowMem cd (shM bs N) ko to ha) where
  z j x hj hx := by
    rw [rowMem_low _ _ _ _ _ _ (by omega)]
    show N (1090 + 3080 * j + x + bs - 258) = _
    rw [show 1090 + 3080 * j + x + bs - 258 = bs + 832 + 3080 * j + x by omega, hzs j x hj hx]
  c x hx := by
    rw [rowMem_low _ _ _ _ _ _ (by omega)]
    show N (16490 + x + bs - 258) = _
    rw [show 16490 + x + bs - 258 = bs + 16232 + x by omega, hcs x hx]
  hint x hx := by
    unfold L12h.rowMem
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))]
    unfold mstore
    rw [if_pos ⟨by omega, by omega⟩, show 0x4c72 + 31 - (19570 + x) = 31 - x by omega]
  key x h1 h2 := by
    unfold L12h.rowMem
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega))]
    unfold keyCopy
    rw [MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), hko]
    congr 2
    omega
  t1 x hx := by
    unfold L12h.rowMem tCopy
    rw [MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), hto]
    congr 2
    omega

/-- **One matrix call, P-generic**: the answer is nist-lean's `evmRow` of row i. -/
theorem row_callP (F : Env3) (hp fw mx : Nat) (SC : SubCalls65 F hp fw mx L12f.img170)
    (B : List UInt8) (sig : Bytes) (hB : B.length = 38112) (hs : sig.length = 3309)
    (kb sg : Nat) (hblob : ∀ k, k < 38112 → (F.toEnv.cd (kb + k)).toNat = (B.getD k 0).toNat)
    (SA : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig)
    (hk : KeyBound .l65 B) (bs : Nat) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (c : Poly)
    (M N : Nat → Nat) (A : RowsAt bs Bh Z Bc M)
    (hZ : ∀ j, j < 5 → FwdOut65 (Z j) (fun k => (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn F.toEnv.cd sg j)))).getD k 0))
    (hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0))
    (hR : Rows) (hbit : ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k)
    (err : PhaseError) (i ko to ha : Nat) (hi : i < 6) (hko : ko = kb + 5280 * i) (hto : to = kb + 31712 + 1056 * i)
    (hha : ha = bs + 640 + 32 * i) (hN : ∀ x, bs + 64 + 128 * i ≤ x → x < bs + 19312 → N x = M x) :
    ∃ out : List Nat, F.toEnv.call mx (readMem (rowMemP F.toEnv.cd N bs ko to ha) (bs + 832) 24816) = some out ∧
      out.map UInt8.ofNat = evmRow .l65 (decodeBlob .l65 B) (responseE .l65 (fields .l65 sig))
        (transformE false c) hR err i := by
  have hd' := dig0_len
  have SV : MLDSA.KS.Host.SigAt (cdV B sig) 38276 sig := sigAt_vi B _ dig0_len hB sig
  have H := rowMem_mxV (cdV B sig) Bh Z Bc bs N
    (fun j x hj hx => by rw [hN _ (by omega) (by omega)]; exact A.zs j x hj hx)
    (fun x hx => by rw [hN _ (by omega) (by omega)]; exact A.cs x hx) i (132 + 5280 * i) (31844 + 1056 * i) (898 + 32 * i) rfl rfl
  let V : Nat → Nat → Nat := fun j m => if j < 5 then
    (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn (cdV B sig) 38276 j)))).getD m 0 else (transformE false c).getD m 0
  have hMI := mxIn_of B _ (sig.map UInt8.toNat) hd' hB Z Bc _ i hi _ H V
    (fun j hj => by
      show FwdOut65 (Z j) (fun m => if j < 5 then _ else _)
      simp only [hj, if_true]
      rw [polyIn_V B sig hB hs F.toEnv.cd sg SA j hj]
      exact hZ j hj)
    (by show FwdOut65 Bc (fun m => if 5 < 5 then _ else _); simp only [show ¬ (5 < 5) by decide, if_false]; exact hC) hk
  have hMI' := matrixIn65_congr _ _ (Krow (decodeBlob .l65 B) i) _ (Zrow (responseE .l65 (fields .l65 sig)) (transformE false c))
    (fun j m hj hm => (krow_blob B i j m hi hj hm).symm)
    (fun j m hj hm => by
      show (if j < 5 then _ else _) = _
      by_cases hj5 : j < 5
      · rw [if_pos hj5, zrow_resp (cdV B sig) sig hs SV _ j m hj5 hm]
      · rw [if_neg hj5]; unfold Zrow; rw [if_neg hj5]) hMI
  have hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k =
      (cdword (cdOfL (readMem (L12h.rowMem (cdV B sig) (shM bs N) (132 + 5280 * i) (31844 + 1056 * i) (898 + 32 * i)) 1090 24816)) 0x4830).testBit k := by
    intro k hk
    rw [mxBits_of _ _ _ _ _ _ H k hk, wordAt_low _ _ _ (by omega), ← hbit i hi k, wordAt_eq]
    congr 1
    apply wordN_congr'
    intro t ht
    show _ = N (898 + 32 * i + t + bs - 258)
    rw [show 898 + 32 * i + t + bs - 258 = bs + 640 + (32 * i + t) by omega, hN _ (by omega) (by omega),
      A.hint _ (by omega)]
  obtain ⟨out, h1, h2, -⟩ := mx_row SC (readMem (L12h.rowMem (cdV B sig) (shM bs N) (132 + 5280 * i) (31844 + 1056 * i) (898 + 32 * i)) 1090 24816)
    (by rw [rm_length']; decide) (decodeBlob .l65 B) (responseE .l65 (fields .l65 sig)) (transformE false c) hR err i
    hMI' hbits
  refine ⟨out, ?_, h2⟩
  rw [← h1, hko, hto, hha]
  congr 1
  exact (rm_row F.toEnv.cd (cdV B sig) N bs _ _ _ _ _ _ (keyCopy_V B sig hB _ kb hblob i hi)
    (tCopy_V B sig hB _ kb hblob i hi) (by omega) (by omega) (by omega)).symm

end L20c
