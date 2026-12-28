/- SPDX-License-Identifier: MIT
   L20d: the matrix calls of the tail of the context entry of the generic ML-DSA-44 verifier, for any free pointer q
   (L17e/Tail.lean's matrix part is the case q = 258 of the digest entry, with the key at calldata 132 instead of 164):
   the matrix kernel's input (`MxMem`, `mxIn_of`), one call (`row_call`) and the rows of w1 (`Inv`, `inv_step`). -/
import L17e.Tail
import L19b.Decode44
set_option autoImplicit false

namespace L20d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire
open L12 (vi_word vi_blob)
open L12b (KeyBound DME)
open L12g (FwdOut65 M0)
open L12h (wand_dme_word cdword_cdOfL wordN_congr' field_word getD_lt256 rm_length' wordN_byte_loc word_eq_iff
  getD_map_toNat toNat_ofNat_mod fin_in ite_iff reply_eq vi_dig)
open L17a (VCode44 MatrixIn44 Krow44 Zrow44 kaddr zaddr KB44)
open MLDSA.KS.L5e (zcoef44)
open MLDSA.KS.Q (cdOfL)
open L19b (verifyCtxInput)
open L17e (SubCalls44 slotOf krow_blob matrixIn44_congr flat_len flat_getD keyCopy tCopy polyIn44 mx_row)

/-- The forward kernel's answer on response polynomial j of the signature at sg. -/
def ZOkS (cd : Nat → UInt8) (sg j : Nat) (Z : List Nat) : Prop :=
  FwdOut65 Z (fun k => (transformE false (zcoef44 (cdOfL (polyIn44 cd sg j)))).getD k 0)

section
variable (q : Nat)

/-! ### The matrix kernel's input -/

/-- The memory of the matrix kernel's input for row i (hint word hw). -/
structure MxMem (cd : Nat → UInt8) (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (N : Nat → Nat) : Prop where
  z : ∀ j x, j < 4 → x < 3080 → N ((q + 832) + 3080 * j + x) = (Z j).getD x 0
  c : ∀ x, x < 3080 → N ((q + 13152) + x) = Bc.getD x 0
  hint : ∀ x, x < 32 → N ((q + 16232) + x) = hw / 256 ^ (31 - x) % 256
  key : ∀ x, 32 ≤ x → x < 4224 → N ((q + 16232) + x) = (cd (164 + 4224 * i + x)).toNat
  t1 : ∀ x, x < 1024 → N ((q + 20488) + x) = (cd (17092 + 1056 * i + x)).toNat

/-- The key fields of the calldata blob. -/
theorem blobCoeff_cd (B : List UInt8) (msg sig ctx : List Nat) (hB : B.length = 21216)
    (s m : Nat) (hs : s < 20) (hm : m < 256) :
    blobCoeff B s m = wordN 4 (fun x => (cdOfL (verifyCtxInput (B.map UInt8.toNat) msg sig ctx) x).toNat)
      (164 + 1056 * s + 32 + 32 * (m / 8) + (28 - 4 * (m % 8))) := by
  unfold blobCoeff
  rw [← L19b.C44.vc_word msg sig ctx B (1056 * s + (32 + 32 * (m / 8))) (by rw [hB]; omega)]
  unfold cdword
  rw [wordAt_eq, field_word _ _ _ (Nat.mod_lt _ (by decide)) (fun i _ => UInt8.toNat_lt _)]
  congr 1
  omega

theorem cdOfL_rm (N : Nat → Nat) (x : Nat) (hx : x < 20680) :
    (readMem N (q + 832) 20680).getD x 0 % 256 = N ((q + 832) + x) % 256 := by
  rw [MLDSA.KS.Q.rm_getD N (q + 832) 20680 x hx]

/-- **The matrix kernel's input**: a memory `MxMem` gives L17a's `MatrixIn44` for row i of the blob and the values
    of the forward kernel's answers. -/
theorem mxIn_of (B : List UInt8) (msg sig ctx : List Nat) (hB : B.length = 21216)
    (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (hi : i < 4) (N : Nat → Nat)
    (H : MxMem q (cdOfL (verifyCtxInput (B.map UInt8.toNat) msg sig ctx)) Z Bc hw i N)
    (V : Nat → Nat → Nat) (hZ : ∀ j, j < 4 → FwdOut65 (Z j) (V j)) (hC : FwdOut65 Bc (V 4))
    (hk : KeyBound .l44 B) :
    MatrixIn44 (cdOfL (readMem N (q + 832) 20680)) (fun j m => blobCoeff B (slotOf i j) m) V := by
  refine ⟨fun n j o hn hj ho => ?_, fun n j o hn hj ho => ?_, fun j m hj hm => ?_, fun j m hj hm => ?_⟩
  · show wand DME (cdword _ (kaddr n j o)) = blobCoeff B (slotOf i j) (4 * n + o) +
      blobCoeff B (slotOf i j) (4 * n + 2 + o) * 2^64
    rw [cdword_cdOfL, wand_dme_word _ _ (fun _ _ => Nat.mod_lt _ (by decide))]
    have hs : slotOf i j < 20 := by unfold slotOf; split <;> omega
    have side : ∀ m u, ((m = 4 * n + o ∧ u = 28) ∨ (m = 4 * n + 2 + o ∧ u = 20)) →
        wordN 4 (fun x => (readMem N (q + 832) 20680).getD x 0 % 256) (kaddr n j o + u) = blobCoeff B (slotOf i j) m := by
      intro m u hmu
      rw [blobCoeff_cd B msg sig ctx hB _ _ hs (by omega)]
      apply wordN_congr'
      intro t ht
      have hk : kaddr n j o + u + t < 20680 := by unfold kaddr; omega
      rw [cdOfL_rm q N _ hk]
      by_cases hj4 : j < 4
      · have e : (q + 832) + (kaddr n j o + u + t) = (q + 16232) + (kaddr n j o + u + t - 15400) := by unfold kaddr; omega
        rw [e, H.key _ (by unfold kaddr; omega) (by unfold kaddr; omega), Nat.mod_eq_of_lt (UInt8.toNat_lt _)]
        unfold slotOf
        rw [if_pos hj4]
        congr 2
        unfold kaddr
        omega
      · have e : (q + 832) + (kaddr n j o + u + t) = (q + 20488) + (kaddr n j o + u + t - 19656) := by unfold kaddr; omega
        rw [e, H.t1 _ (by unfold kaddr; omega), Nat.mod_eq_of_lt (UInt8.toNat_lt _)]
        unfold slotOf
        rw [if_neg hj4]
        congr 2
        unfold kaddr
        omega
    rw [side (4 * n + o) 28 (Or.inl ⟨rfl, rfl⟩), side (4 * n + 2 + o) 20 (Or.inr ⟨rfl, rfl⟩)]
  · rw [cdword_cdOfL]
    have hZj : FwdOut65 (if j < 4 then Z j else Bc) (V j) := by
      by_cases hj4 : j < 4
      · rw [if_pos hj4]; exact hZ j hj4
      · rw [if_neg hj4, show j = 4 by omega]; exact hC
    rw [← hZj.2.2.2 n o hn ho]
    congr 1
    apply wordN_congr'
    intro t ht
    unfold zaddr
    rw [cdOfL_rm q N _ (by omega)]
    have hlt := getD_lt256 _ hZj.2.1 (48 * n + 24 * o + t)
    by_cases hj4 : j < 4
    · rw [if_pos hj4] at hlt ⊢
      rw [show (q + 832) + (j * 3080 + n * 48 + 24 * o + t) = (q + 832) + 3080 * j + (48 * n + 24 * o + t) by omega,
        H.z j _ hj4 (by omega)]
      exact Nat.mod_eq_of_lt hlt
    · rw [if_neg hj4] at hlt ⊢
      rw [show (q + 832) + (j * 3080 + n * 48 + 24 * o + t) = (q + 13152) + (48 * n + 24 * o + t) by omega, H.c _ (by omega)]
      exact Nat.mod_eq_of_lt hlt
  · exact L17a.keyBound44_sufficient _ (hk _ _ (by unfold slotOf; show _ < 4 * (4 + 1); split <;> omega) hm)
  · by_cases hj4 : j < 4
    · exact (hZ j hj4).2.2.1 m hm
    · rw [show j = 4 by omega]; exact hC.2.2.1 m hm

theorem mxBits_of (cd : Nat → UInt8) (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (N : Nat → Nat)
    (H : MxMem q cd Z Bc hw i N) (k : Nat) (hk : k < 256) :
    (cdword (cdOfL (readMem N (q + 832) 20680)) 0x3c28).testBit k = hw.testBit k := by
  rw [cdword_cdOfL]
  have e : wordN 32 (fun x => (readMem N (q + 832) 20680).getD x 0 % 256) 0x3c28 =
      wordN 32 (mstore (fun _ => 0) 0 hw) 0 := by
    apply wordN_congr'
    intro t ht
    rw [cdOfL_rm q N _ (by omega), show (q + 832) + (0x3c28 + t) = (q + 16232) + t by omega, H.hint t ht, Nat.mod_mod]
    unfold mstore
    rw [if_pos ⟨by omega, by omega⟩, show 0 + 31 - (0 + t) = 31 - t by omega]
  rw [e, wordN_mstore_in 32 _ 0 hw 0 (Nat.le_refl _) (Nat.le_refl _), show 0 + 32 - 0 - 32 = 0 by rfl,
    Nat.pow_zero, Nat.div_one, show (256 : Nat) ^ 32 = 2 ^ 256 by rfl, Nat.testBit_mod_two_pow]
  simp [hk]

theorem zrow_resp (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 2420) (hs : MLDSA.KS.Host.SigAt cd sg sig)
    (c : Array Nat) (j m : Nat) (hj : j < 4) (hm : m < 256) :
    Zrow44 (responseE .l44 (fields .l44 sig)) c j m =
      (transformE false (zcoef44 (cdOfL (polyIn44 cd sg j)))).getD m 0 := by
  unfold Zrow44
  rw [if_pos hj, response_eq]
  have e : (responseN .l44 (fields .l44 sig)).getD j #[] = transformN false (fun k =>
      (zNoble .l44 (fieldN Level.l44.zBits (fields .l44 sig) (256 * j + k)) % (q : Int)).toNat) := by
    unfold responseN
    simp [Array.getD, hj, Level.l]
  rw [e, ← transform_eq]
  apply L12e.coef_congr _ _ _ m hm
  intro k hk
  rw [MLDSA.KS.L5e.zcoef44_noble _ _ j (L19b.C44.poly_of4 cd sg sig hl hs j hj) k hk]
  rfl

/-! ### One matrix call -/

/-- The memory at pc 2004. -/
structure At2004 (cd : Nat → UInt8) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (M : Nat → Nat) : Prop where
  hint : ∀ x, x < 128 → M ((q + 704) + x) = Bh.getD x 0
  zs : ∀ j x, j < 4 → x < 3080 → M ((q + 832) + 3080 * j + x) = (Z j).getD x 0
  cs : ∀ x, x < 3080 → M ((q + 13152) + x) = Bc.getD x 0

/-- The memory of the matrix call of a row. -/
def rowMem (cd : Nat → UInt8) (P : Nat → Nat) (ko to ha : Nat) : Nat → Nat :=
  writeMem (mstore (writeMem P (q + 16232) (keyCopy cd ko)) (q + 16232) (wordAt (writeMem P (q + 16232) (keyCopy cd ko)) ha)) (q + 20488)
    (tCopy cd to)

theorem rowMem_low (cd : Nat → UInt8) (P : Nat → Nat) (ko to ha x : Nat) (hx : x < (q + 16232)) :
    rowMem q cd P ko to ha x = P x := by
  unfold rowMem
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl hx),
    MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl hx)]

theorem wordAt_low (P : Nat → Nat) (a : Nat) (L : List Nat) (ha : a + 32 ≤ (q + 16232)) :
    wordAt (writeMem P (q + 16232) L) a = wordAt P a := by
  rw [wordAt_eq, wordAt_eq]
  apply wordN_congr
  intro t ht
  exact MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))

theorem rowMem_mx (cd : Nat → UInt8) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (M P : Nat → Nat)
    (A : At2004 q cd Bh Z Bc M) (i ko to ha : Nat) (hko : ko = 164 + 4224 * i) (hto : to = 17092 + 1056 * i)
    (hP : ∀ x, (q + 832) ≤ x → x < (q + 16232) → P x = M x) :
    MxMem q cd Z Bc (wordAt (writeMem P (q + 16232) (keyCopy cd ko)) ha) i (rowMem q cd P ko to ha) where
  z j x hj hx := by
    rw [rowMem_low q _ _ _ _ _ _ (by omega), hP _ (by omega) (by omega), A.zs j x hj hx]
  c x hx := by
    rw [rowMem_low q _ _ _ _ _ _ (by omega), hP _ (by omega) (by omega), A.cs x hx]
  hint x hx := by
    unfold rowMem
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))]
    unfold mstore
    rw [if_pos ⟨by omega, by omega⟩, show (q + 16232) + 31 - ((q + 16232) + x) = 31 - x by omega]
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

/-- **One matrix call**: the answer is nist-lean's `evmRow` of row i. -/
theorem row_call (F : Env3) (hp fw mx : Nat) (hc : List UInt8) (SC : SubCalls44 F hp fw mx hc)
    (B : List UInt8) (msg ctx : List Nat) (sig : Bytes) (hB : B.length = 21216)
    (hs : sig.length = 2420)
    (hcd : F.toEnv.cd = cdOfL (verifyCtxInput (B.map UInt8.toNat) msg (sig.map UInt8.toNat) ctx))
    (sg : Nat) (SA : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig)
    (hk : KeyBound .l44 B) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (c : Poly) (M P : Nat → Nat)
    (A : At2004 q F.toEnv.cd Bh Z Bc M) (hZ : ∀ j, j < 4 → ZOkS F.toEnv.cd sg j (Z j))
    (hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0))
    (hR : Rows) (hbit : ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k)
    (err : PhaseError) (i ko to ha : Nat) (hi : i < 4) (hko : ko = 164 + 4224 * i) (hto : to = 17092 + 1056 * i)
    (hha : ha = (q + 704) + 32 * i) (hP : ∀ x, (q + 64) + 192 * i ≤ x → x < (q + 16232) → P x = M x) :
    ∃ out : List Nat, F.toEnv.call mx (readMem (rowMem q F.toEnv.cd P ko to ha) (q + 832) 0x50c8) = some out ∧
      out.map UInt8.ofNat = evmRow .l44 (decodeBlob .l44 B) (responseE .l44 (fields .l44 sig))
        (transformE false c) hR err i := by
  have H := rowMem_mx q F.toEnv.cd Bh Z Bc M P A i ko to ha hko hto (fun x h1 h2 => hP x (by omega) h2)
  let V : Nat → Nat → Nat := fun j m => if j < 4 then
    (transformE false (zcoef44 (cdOfL (polyIn44 F.toEnv.cd sg j)))).getD m 0 else (transformE false c).getD m 0
  have hMI := mxIn_of q B msg (sig.map UInt8.toNat) ctx hB Z Bc _ i hi _ (by rw [← hcd]; exact H) V
    (fun j hj => by
      show FwdOut65 (Z j) (fun m => if j < 4 then _ else _)
      simp only [hj, if_true]; exact hZ j hj)
    (by show FwdOut65 Bc (fun m => if 4 < 4 then _ else _); simp only [show ¬ (4 < 4) by decide, if_false]; exact hC) hk
  have hMI' := matrixIn44_congr _ _ (Krow44 (decodeBlob .l44 B) i) _
    (Zrow44 (responseE .l44 (fields .l44 sig)) (transformE false c))
    (fun j m hj hm => (krow_blob B i j m hi hj hm).symm)
    (fun j m hj hm => by
      show (if j < 4 then _ else _) = _
      by_cases hj4 : j < 4
      · rw [if_pos hj4, zrow_resp F.toEnv.cd sg sig hs SA _ j m hj4 hm]
      · rw [if_neg hj4]; unfold Zrow44; rw [if_neg hj4]) hMI
  have hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k =
      (cdword (cdOfL (readMem (rowMem q F.toEnv.cd P ko to ha) (q + 832) 20680)) 0x3c28).testBit k := by
    intro k hk
    rw [mxBits_of q _ _ _ _ _ _ H k hk, wordAt_low q _ _ _ (by omega), ← hbit i hi k, wordAt_eq]
    congr 1
    apply wordN_congr'
    intro t ht
    rw [hP _ (by omega) (by omega), hha, show (q + 704) + 32 * i + t = (q + 704) + (32 * i + t) by omega,
      A.hint _ (by omega)]
  obtain ⟨out, h1, h2, -⟩ := mx_row SC (readMem (rowMem q F.toEnv.cd P ko to ha) (q + 832) 20680)
    (by rw [rm_length']; decide) (decodeBlob .l44 B) (responseE .l44 (fields .l44 sig)) (transformE false c) hR err i
    hMI' hbits
  exact ⟨out, h1, h2⟩

/-! ### The rows of w1 -/

/-- The memory between the matrix calls: rows 0..i-1 of w1 at (q + 64), the rest as at pc 2004 below 16490. -/
structure Inv (M : Nat → Nat) (W : List UInt8) (i : Nat) (P : Nat → Nat) : Prop where
  lo : ∀ x, x < (q + 64) → P x = M x
  hi : ∀ x, (q + 64) + 192 * i ≤ x → x < (q + 16232) → P x = M x
  w : ∀ x, x < 192 * i → P ((q + 64) + x) % 256 = (W.getD x 0).toNat

theorem inv0 (M : Nat → Nat) (W : List UInt8) : Inv q M W 0 M :=
  ⟨fun _ _ => rfl, fun _ _ _ => rfl, fun x h => absurd h (by omega)⟩

theorem inv_step (cd : Nat → UInt8) (M : Nat → Nat) (W : List UInt8) (i : Nat) (P : Nat → Nat) (I : Inv q M W i P)
    (hi4 : i < 4) (ko to ha : Nat) (out : List Nat) (row : List UInt8) (hrow : out.map UInt8.ofNat = row)
    (hl : row.length = 192) (hW : ∀ t, t < 192 → W.getD (192 * i + t) 0 = row.getD t 0) :
    Inv q M W (i + 1) (writeMem (rowMem q cd P ko to ha) ((q + 64) + 192 * i) (out.take 192)) := by
  have ol : out.length = 192 := by rw [← hl, ← hrow, List.length_map]
  have tl : (out.take 192).length = 192 := by rw [List.length_take]; omega
  refine ⟨fun x hx => ?_, fun x h1 h2 => ?_, fun x hx => ?_⟩
  · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMem_low q _ _ _ _ _ _ (by omega)]; exact I.lo x hx
  · rw [writeMem_out _ _ _ _ (Or.inr (by rw [tl]; omega)), rowMem_low q _ _ _ _ _ _ h2]; exact I.hi x (by omega) h2
  · by_cases h : x < 192 * i
    · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMem_low q _ _ _ _ _ _ (by omega)]; exact I.w x h
    · obtain ⟨t, rfl⟩ : ∃ t, x = 192 * i + t := ⟨x - 192 * i, by omega⟩
      rw [show (q + 64) + (192 * i + t) = (q + 64) + 192 * i + t by omega, writeMem_in _ _ _ _ (by rw [tl]; omega),
        MLDSA.KS.Host.getD_take' _ _ _ _ (by omega), hW t (by omega), ← hrow, MLDSA.KS.Host.getD_map_ofNat,
        toNat_ofNat_mod]


end

end L20d
