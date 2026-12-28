/- SPDX-License-Identifier: MIT
   L17e: the tail of the accept path of the generic ML-DSA-44 verifier (the ML-DSA-44 instance of L12h/MxIn.lean,
   Rows.lean, RowStep.lean and Tail.lean), from the answer of the forward call on the challenge (pc 2004) to
   RETURN: the four matrix calls (rows of w1, 192 bytes each, `row_call`), μ (helper on the 98-byte transcript),
   the helper on μ ‖ w1 and the one-word comparison with c~.

   * `MxMem cd Z Bc hw i N`: the memory of the matrix kernel's input for row i (at 1090 + 3080 j the forward
     kernel's answers on z_j, at 13410 its answer on c, at 16490 the hint word of row i, then the key slots
     4 i .. 4 i + 3 copied from the calldata, at 20746 the t1 row); `mxIn_of`: L17a's `MatrixIn44`.
   * `row_call`: the matrix call answers nist-lean's `evmRow .l44 (decodeBlob .l44 B) z ĉ hR err i`.
   * `tail44`: pc 2004 → RETURN of the wallet word of `sig.take 32 = SHAKE256(μ ‖ w1, 32)`. -/
import L17e.Reject
import L17e.PathsH
import L12h.Accept
import L17a.KeyBound44
set_option autoImplicit false

namespace L17e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire
open L12 (vi_word vi_blob)
open L12b (KeyBound DME)
open L12g (FwdOut65 M0)
open L12h (wand_dme_word cdword_cdOfL wordN_congr' field_word getD_lt256 rm_length' wordN_byte_loc word_eq_iff
  getD_map_toNat toNat_ofNat_mod fin_in ite_iff reply_eq vi_dig)
open L17a (VCode44 MatrixIn44 Krow44 Zrow44 kaddr zaddr KB44)
open MLDSA.KS.L5e (zcoef44)
open MLDSA.KS.Q (cdOfL)
open L17e.H (tMx0 tMx1 tMx2 tMx3 tMu tFin tEnd)

/-! ### The matrix kernel's input -/

/-- The memory of the matrix kernel's input for row i (hint word hw). -/
structure MxMem (cd : Nat → UInt8) (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (N : Nat → Nat) : Prop where
  z : ∀ j x, j < 4 → x < 3080 → N (1090 + 3080 * j + x) = (Z j).getD x 0
  c : ∀ x, x < 3080 → N (13410 + x) = Bc.getD x 0
  hint : ∀ x, x < 32 → N (16490 + x) = hw / 256 ^ (31 - x) % 256
  key : ∀ x, 32 ≤ x → x < 4224 → N (16490 + x) = (cd (132 + 4224 * i + x)).toNat
  t1 : ∀ x, x < 1024 → N (20746 + x) = (cd (17060 + 1056 * i + x)).toNat

/-- The key slot of column j of row i: 4 i + j for the matrix, 16 + i for t1. -/
def slotOf (i j : Nat) : Nat := if j < 4 then 4 * i + j else 16 + i

/-- The key fields of the calldata blob. -/
theorem blobCoeff_cd (B : List UInt8) (dig sig : List Nat) (hd : dig.length = 32) (hB : B.length = 21216)
    (s m : Nat) (hs : s < 20) (hm : m < 256) :
    blobCoeff B s m = wordN 4 (fun x => (cdOfL (verifyInput (B.map UInt8.toNat) dig sig) x).toNat)
      (132 + 1056 * s + 32 + 32 * (m / 8) + (28 - 4 * (m % 8))) := by
  unfold blobCoeff
  rw [← vi_word dig sig hd B (1056 * s + (32 + 32 * (m / 8))) (by rw [hB]; omega)]
  unfold cdword
  rw [wordAt_eq, field_word _ _ _ (Nat.mod_lt _ (by decide)) (fun i _ => UInt8.toNat_lt _)]
  congr 1
  omega

theorem cdOfL_rm (N : Nat → Nat) (x : Nat) (hx : x < 20680) :
    (readMem N 1090 20680).getD x 0 % 256 = N (1090 + x) % 256 := by
  rw [MLDSA.KS.Q.rm_getD N 1090 20680 x hx]

/-- **The matrix kernel's input**: a memory `MxMem` gives L17a's `MatrixIn44` for row i of the blob and the values
    of the forward kernel's answers. -/
theorem mxIn_of (B : List UInt8) (dig sig : List Nat) (hd : dig.length = 32) (hB : B.length = 21216)
    (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (hi : i < 4) (N : Nat → Nat)
    (H : MxMem (cdOfL (verifyInput (B.map UInt8.toNat) dig sig)) Z Bc hw i N)
    (V : Nat → Nat → Nat) (hZ : ∀ j, j < 4 → FwdOut65 (Z j) (V j)) (hC : FwdOut65 Bc (V 4))
    (hk : KeyBound .l44 B) :
    MatrixIn44 (cdOfL (readMem N 1090 20680)) (fun j m => blobCoeff B (slotOf i j) m) V := by
  refine ⟨fun n j o hn hj ho => ?_, fun n j o hn hj ho => ?_, fun j m hj hm => ?_, fun j m hj hm => ?_⟩
  · show wand DME (cdword _ (kaddr n j o)) = blobCoeff B (slotOf i j) (4 * n + o) +
      blobCoeff B (slotOf i j) (4 * n + 2 + o) * 2^64
    rw [cdword_cdOfL, wand_dme_word _ _ (fun _ _ => Nat.mod_lt _ (by decide))]
    have hs : slotOf i j < 20 := by unfold slotOf; split <;> omega
    have side : ∀ m u, ((m = 4 * n + o ∧ u = 28) ∨ (m = 4 * n + 2 + o ∧ u = 20)) →
        wordN 4 (fun x => (readMem N 1090 20680).getD x 0 % 256) (kaddr n j o + u) = blobCoeff B (slotOf i j) m := by
      intro m u hmu
      rw [blobCoeff_cd B dig sig hd hB _ _ hs (by omega)]
      apply wordN_congr'
      intro t ht
      have hk : kaddr n j o + u + t < 20680 := by unfold kaddr; omega
      rw [cdOfL_rm N _ hk]
      by_cases hj4 : j < 4
      · have e : 1090 + (kaddr n j o + u + t) = 16490 + (kaddr n j o + u + t - 15400) := by unfold kaddr; omega
        rw [e, H.key _ (by unfold kaddr; omega) (by unfold kaddr; omega), Nat.mod_eq_of_lt (UInt8.toNat_lt _)]
        unfold slotOf
        rw [if_pos hj4]
        congr 2
        unfold kaddr
        omega
      · have e : 1090 + (kaddr n j o + u + t) = 20746 + (kaddr n j o + u + t - 19656) := by unfold kaddr; omega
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
    rw [cdOfL_rm N _ (by omega)]
    have hlt := getD_lt256 _ hZj.2.1 (48 * n + 24 * o + t)
    by_cases hj4 : j < 4
    · rw [if_pos hj4] at hlt ⊢
      rw [show 1090 + (j * 3080 + n * 48 + 24 * o + t) = 1090 + 3080 * j + (48 * n + 24 * o + t) by omega,
        H.z j _ hj4 (by omega)]
      exact Nat.mod_eq_of_lt hlt
    · rw [if_neg hj4] at hlt ⊢
      rw [show 1090 + (j * 3080 + n * 48 + 24 * o + t) = 13410 + (48 * n + 24 * o + t) by omega, H.c _ (by omega)]
      exact Nat.mod_eq_of_lt hlt
  · exact L17a.keyBound44_sufficient _ (hk _ _ (by unfold slotOf; show _ < 4 * (4 + 1); split <;> omega) hm)
  · by_cases hj4 : j < 4
    · exact (hZ j hj4).2.2.1 m hm
    · rw [show j = 4 by omega]; exact hC.2.2.1 m hm

theorem mxBits_of (cd : Nat → UInt8) (Z : Nat → List Nat) (Bc : List Nat) (hw i : Nat) (N : Nat → Nat)
    (H : MxMem cd Z Bc hw i N) (k : Nat) (hk : k < 256) :
    (cdword (cdOfL (readMem N 1090 20680)) 0x3c28).testBit k = hw.testBit k := by
  rw [cdword_cdOfL]
  have e : wordN 32 (fun x => (readMem N 1090 20680).getD x 0 % 256) 0x3c28 =
      wordN 32 (mstore (fun _ => 0) 0 hw) 0 := by
    apply wordN_congr'
    intro t ht
    rw [cdOfL_rm N _ (by omega), show 1090 + (0x3c28 + t) = 16490 + t by omega, H.hint t ht, Nat.mod_mod]
    unfold mstore
    rw [if_pos ⟨by omega, by omega⟩, show 0 + 31 - (0 + t) = 31 - t by omega]
  rw [e, wordN_mstore_in 32 _ 0 hw 0 (Nat.le_refl _) (Nat.le_refl _), show 0 + 32 - 0 - 32 = 0 by rfl,
    Nat.pow_zero, Nat.div_one, show (256 : Nat) ^ 32 = 2 ^ 256 by rfl, Nat.testBit_mod_two_pow]
  simp [hk]

theorem krow_blob (B : List UInt8) (i j m : Nat) (hi : i < 4) (hj : j < 5) (hm : m < 256) :
    Krow44 (decodeBlob .l44 B) i j m = blobCoeff B (slotOf i j) m := by
  unfold Krow44 slotOf decodeBlob
  by_cases hj4 : j < 4
  · simp [hj4, hi, hm, readBlobPoly, Array.getD, Level.k, Level.l]
    rw [Nat.mul_comm]
  · simp [hj4, hi, hm, readBlobPoly, Array.getD, Level.k, Level.l]

theorem zrow_resp (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 2420) (hs : MLDSA.KS.Host.SigAt cd 21380 sig)
    (c : Array Nat) (j m : Nat) (hj : j < 4) (hm : m < 256) :
    Zrow44 (responseE .l44 (fields .l44 sig)) c j m =
      (transformE false (zcoef44 (cdOfL (polyIn44 cd 21380 j)))).getD m 0 := by
  unfold Zrow44
  rw [if_pos hj, response_eq]
  have e : (responseN .l44 (fields .l44 sig)).getD j #[] = transformN false (fun k =>
      (zNoble .l44 (fieldN Level.l44.zBits (fields .l44 sig) (256 * j + k)) % (q : Int)).toNat) := by
    unfold responseN
    simp [Array.getD, hj, Level.l]
  rw [e, ← transform_eq]
  apply L12e.coef_congr _ _ _ m hm
  intro k hk
  rw [MLDSA.KS.L5e.zcoef44_noble _ _ j (poly_of cd sig hl hs j hj) k hk]
  rfl

theorem matrixIn44_congr (cd : Nat → UInt8) (K K' Z Z' : Nat → Nat → Nat)
    (hK : ∀ j m, j < 5 → m < 256 → K j m = K' j m) (hZ : ∀ j m, j < 5 → m < 256 → Z j m = Z' j m)
    (h : MatrixIn44 cd K Z) : MatrixIn44 cd K' Z' :=
  ⟨fun n j o hn hj ho => by rw [← hK _ _ hj (by omega), ← hK _ _ hj (by omega)]; exact h.kw n j o hn hj ho,
   fun n j o hn hj ho => by rw [← hZ _ _ hj (by omega), ← hZ _ _ hj (by omega)]; exact h.zw n j o hn hj ho,
   fun j m hj hm => by rw [← hK _ _ hj hm]; exact h.kb j m hj hm,
   fun j m hj hm => by rw [← hZ _ _ hj hm]; exact h.zb j m hj hm⟩

/-! ### One matrix call -/

/-- The memory at pc 2004. -/
structure At2004 (cd : Nat → UInt8) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (M : Nat → Nat) : Prop where
  len : wordAt M 128 = 98
  z224 : M 224 = 0
  z225 : M 225 = 0
  dig : ∀ i, i < 32 → M (226 + i) = (cd (36 + i)).toNat
  hint : ∀ x, x < 128 → M (962 + x) = Bh.getD x 0
  zs : ∀ j x, j < 4 → x < 3080 → M (1090 + 3080 * j + x) = (Z j).getD x 0
  cs : ∀ x, x < 3080 → M (13410 + x) = Bc.getD x 0

/-- The key row copy (4224 bytes from calldata offset ko) at 16490. -/
def keyCopy (cd : Nat → UInt8) (ko : Nat) : List Nat := (List.range 0x1080).map fun i => (cd (ko + i)).toNat

/-- The t1 row copy (1024 bytes from calldata offset to) at 20746. -/
def tCopy (cd : Nat → UInt8) (to : Nat) : List Nat := (List.range 0x400).map fun i => (cd (to + i)).toNat

/-- The memory of the matrix call of a row. -/
def rowMem (cd : Nat → UInt8) (P : Nat → Nat) (ko to ha : Nat) : Nat → Nat :=
  writeMem (mstore (writeMem P 0x406a (keyCopy cd ko)) 0x406a (wordAt (writeMem P 0x406a (keyCopy cd ko)) ha)) 0x510a
    (tCopy cd to)

theorem rowMem_low (cd : Nat → UInt8) (P : Nat → Nat) (ko to ha x : Nat) (hx : x < 16490) :
    rowMem cd P ko to ha x = P x := by
  unfold rowMem
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl hx),
    MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl hx)]

theorem wordAt_low (P : Nat → Nat) (a : Nat) (L : List Nat) (ha : a + 32 ≤ 16490) :
    wordAt (writeMem P 0x406a L) a = wordAt P a := by
  rw [wordAt_eq, wordAt_eq]
  apply wordN_congr
  intro t ht
  exact MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))

theorem rowMem_mx (cd : Nat → UInt8) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (M P : Nat → Nat)
    (A : At2004 cd Bh Z Bc M) (i ko to ha : Nat) (hko : ko = 132 + 4224 * i) (hto : to = 17060 + 1056 * i)
    (hP : ∀ x, 1090 ≤ x → x < 16490 → P x = M x) :
    MxMem cd Z Bc (wordAt (writeMem P 0x406a (keyCopy cd ko)) ha) i (rowMem cd P ko to ha) where
  z j x hj hx := by
    rw [rowMem_low _ _ _ _ _ _ (by omega), hP _ (by omega) (by omega), A.zs j x hj hx]
  c x hx := by
    rw [rowMem_low _ _ _ _ _ _ (by omega), hP _ (by omega) (by omega), A.cs x hx]
  hint x hx := by
    unfold rowMem
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))]
    unfold mstore
    rw [if_pos ⟨by omega, by omega⟩, show 0x406a + 31 - (16490 + x) = 31 - x by omega]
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
    (B : List UInt8) (dig : List Nat) (sig : Bytes) (hd : dig.length = 32) (hB : B.length = 21216)
    (hs : sig.length = 2420)
    (hcd : F.toEnv.cd = cdOfL (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (hk : KeyBound .l44 B) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (c : Poly) (M P : Nat → Nat)
    (A : At2004 F.toEnv.cd Bh Z Bc M) (hZ : ∀ j, j < 4 → ZOk F.toEnv.cd j (Z j))
    (hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0))
    (hR : Rows) (hbit : ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k)
    (err : PhaseError) (i ko to ha : Nat) (hi : i < 4) (hko : ko = 132 + 4224 * i) (hto : to = 17060 + 1056 * i)
    (hha : ha = 962 + 32 * i) (hP : ∀ x, 322 + 192 * i ≤ x → x < 16490 → P x = M x) :
    ∃ out : List Nat, F.toEnv.call mx (readMem (rowMem F.toEnv.cd P ko to ha) 0x442 0x50c8) = some out ∧
      out.map UInt8.ofNat = evmRow .l44 (decodeBlob .l44 B) (responseE .l44 (fields .l44 sig))
        (transformE false c) hR err i := by
  have SA : MLDSA.KS.Host.SigAt F.toEnv.cd 21380 sig := by rw [hcd]; exact sigAt_vi B dig hd hB sig
  have H := rowMem_mx F.toEnv.cd Bh Z Bc M P A i ko to ha hko hto (fun x h1 h2 => hP x (by omega) h2)
  let V : Nat → Nat → Nat := fun j m => if j < 4 then
    (transformE false (zcoef44 (cdOfL (polyIn44 F.toEnv.cd 21380 j)))).getD m 0 else (transformE false c).getD m 0
  have hMI := mxIn_of B dig (sig.map UInt8.toNat) hd hB Z Bc _ i hi _ (by rw [← hcd]; exact H) V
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
      · rw [if_pos hj4, zrow_resp F.toEnv.cd sig hs SA _ j m hj4 hm]
      · rw [if_neg hj4]; unfold Zrow44; rw [if_neg hj4]) hMI
  have hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k =
      (cdword (cdOfL (readMem (rowMem F.toEnv.cd P ko to ha) 1090 20680)) 0x3c28).testBit k := by
    intro k hk
    rw [mxBits_of _ _ _ _ _ _ H k hk, wordAt_low _ _ _ (by omega), ← hbit i hi k, wordAt_eq]
    congr 1
    apply wordN_congr'
    intro t ht
    rw [hP _ (by omega) (by omega), hha, show 962 + 32 * i + t = 962 + (32 * i + t) by omega,
      A.hint _ (by omega)]
  obtain ⟨out, h1, h2, -⟩ := mx_row SC (readMem (rowMem F.toEnv.cd P ko to ha) 1090 20680)
    (by rw [rm_length']; decide) (decodeBlob .l44 B) (responseE .l44 (fields .l44 sig)) (transformE false c) hR err i
    hMI' hbits
  exact ⟨out, h1, h2⟩

/-! ### The rows of w1 -/

theorem flat_len {α : Type} (f : Nat → List α) (b : Nat) (hf : ∀ i, (f i).length = b) :
    ∀ n, ((List.range n).flatMap f).length = b * n
  | 0 => rfl
  | n+1 => by
    rw [List.range_succ, List.flatMap_append, List.length_append, flat_len f b hf n]
    simp [hf]
    rw [Nat.mul_succ]

theorem flat_getD {α : Type} (f : Nat → List α) (d : α) (b : Nat) (hf : ∀ i, (f i).length = b) :
    ∀ n i t, i < n → t < b → ((List.range n).flatMap f).getD (b * i + t) d = (f i).getD t d
  | 0, _, _, h, _ => absurd h (Nat.not_lt_zero _)
  | n+1, i, t, h, ht => by
    rw [List.range_succ, List.flatMap_append]
    have hl := flat_len f b hf n
    by_cases hi : i < n
    · have : b * i + t < b * n := by
        have := Nat.mul_le_mul_left b (show i + 1 ≤ n by omega)
        rw [Nat.mul_succ] at this; omega
      rw [List.getD_eq_getElem?_getD, List.getElem?_append_left (by rw [hl]; omega), ← List.getD_eq_getElem?_getD]
      exact flat_getD f d b hf n i t hi ht
    · have e : i = n := by omega
      subst e
      rw [List.getD_eq_getElem?_getD, List.getElem?_append_right (by rw [hl]; omega), hl,
        show b * i + t - b * i = t by omega, ← List.getD_eq_getElem?_getD]
      simp

/-- The memory between the matrix calls: rows 0..i-1 of w1 at 322, the rest as at pc 2004 below 16490. -/
structure Inv (M : Nat → Nat) (W : List UInt8) (i : Nat) (P : Nat → Nat) : Prop where
  lo : ∀ x, x < 322 → P x = M x
  hi : ∀ x, 322 + 192 * i ≤ x → x < 16490 → P x = M x
  w : ∀ x, x < 192 * i → P (322 + x) % 256 = (W.getD x 0).toNat

theorem inv0 (M : Nat → Nat) (W : List UInt8) : Inv M W 0 M :=
  ⟨fun _ _ => rfl, fun _ _ _ => rfl, fun x h => absurd h (by omega)⟩

theorem inv_step (cd : Nat → UInt8) (M : Nat → Nat) (W : List UInt8) (i : Nat) (P : Nat → Nat) (I : Inv M W i P)
    (hi4 : i < 4) (ko to ha : Nat) (out : List Nat) (row : List UInt8) (hrow : out.map UInt8.ofNat = row)
    (hl : row.length = 192) (hW : ∀ t, t < 192 → W.getD (192 * i + t) 0 = row.getD t 0) :
    Inv M W (i + 1) (writeMem (rowMem cd P ko to ha) (322 + 192 * i) (out.take 192)) := by
  have ol : out.length = 192 := by rw [← hl, ← hrow, List.length_map]
  have tl : (out.take 192).length = 192 := by rw [List.length_take]; omega
  refine ⟨fun x hx => ?_, fun x h1 h2 => ?_, fun x hx => ?_⟩
  · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMem_low _ _ _ _ _ _ (by omega)]; exact I.lo x hx
  · rw [writeMem_out _ _ _ _ (Or.inr (by rw [tl]; omega)), rowMem_low _ _ _ _ _ _ h2]; exact I.hi x (by omega) h2
  · by_cases h : x < 192 * i
    · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMem_low _ _ _ _ _ _ (by omega)]; exact I.w x h
    · obtain ⟨t, rfl⟩ : ∃ t, x = 192 * i + t := ⟨x - 192 * i, by omega⟩
      rw [show 322 + (192 * i + t) = 322 + 192 * i + t by omega, writeMem_in _ _ _ _ (by rw [tl]; omega),
        MLDSA.KS.Host.getD_take' _ _ _ _ (by omega), hW t (by omega), ← hrow, MLDSA.KS.Host.getD_map_ofNat,
        toNat_ofNat_mod]

/-! ### μ, the final hash and the comparison -/

theorem tr44 (B : List UInt8) : (decodeBlob .l44 B).tr = B.drop 21152 := rfl

/-- The bytes of tr in the calldata. -/
theorem vi_tr (dig sig : List Nat) (hd : dig.length = 32) (B : List UInt8) (hB : B.length = 21216) (j : Nat)
    (hj : j < 64) :
    (cdOfL (verifyInput (B.map UInt8.toNat) dig sig) (21284 + j)).toNat = ((decodeBlob .l44 B).tr.getD j 0).toNat := by
  rw [show 21284 + j = 132 + (21152 + j) by omega, vi_blob _ _ _ hd B rfl _ (by omega), tr44,
    MLDSA.KS.Host.getD_drop']

/-- The 98-byte transcript read by the μ call is tr ‖ 0 ‖ 0 ‖ digest. -/
theorem mu_in (B : List UInt8) (dg sig : Bytes) (hd : dg.length = 32) (hB : B.length = 21216)
    (cd : Nat → UInt8) (hcd : cd = cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)))
    (M P : Nat → Nat) (h224 : M 224 = 0) (h225 : M 225 = 0)
    (hdig : ∀ i, i < 32 → M (226 + i) = (cd (36 + i)).toNat)
    (hlo : ∀ x, x < 322 → P x = M x) :
    (readMem (writeMem P 160 ((List.range 64).map fun i => (cd (0x5324 + i)).toNat))
        160 98).map (· % 256) = (msgE (decodeBlob .l44 B).tr [] dg).map UInt8.toNat := by
  subst hcd
  have hm : msgE (decodeBlob .l44 B).tr [] dg = (decodeBlob .l44 B).tr ++ (0 :: 0 :: dg) := by
    simp only [msgE, List.append_nil, List.append_assoc, List.length_nil]; rfl
  have trl : (decodeBlob .l44 B).tr.length = 64 := by rw [tr44, List.length_drop]; omega
  rw [hm]
  have e : (readMem (writeMem P 160 ((List.range 64).map fun i =>
        (cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)) (0x5324 + i)).toNat))
        160 98).map (· % 256) = readMem (fun a => writeMem P 160 ((List.range 64).map fun i =>
        (cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)) (0x5324 + i)).toNat) a
          % 256) 160 98 := by
    simp only [readMem, List.map_map]; rfl
  rw [e]
  apply (MLDSA.KS.Q.rm_eq_iff _ _ _ _ (by simp [trl, hd])).mpr
  intro j hj
  rw [getD_map_toNat]
  by_cases h1 : j < 64
  · have gm : ∀ (f : Nat → Nat), ((List.range 64).map f).getD j 0 = f j := fun f => by
      simp [List.getD_eq_getElem?_getD, h1]
    rw [writeMem_in _ _ _ _ (by simp; omega), gm, List.getD_eq_getElem?_getD (l := (decodeBlob .l44 B).tr ++ _),
      List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD]
    rw [Nat.mod_eq_of_lt (UInt8.toNat_lt _), show 0x5324 + j = 21284 + j from rfl,
      vi_tr _ _ (by simp [hd]) B hB j h1]
  · rw [writeMem_out _ _ _ _ (Or.inr (by simp; omega)), hlo _ (by omega), List.getD_eq_getElem?_getD,
      List.getElem?_append_right (by omega), trl, ← List.getD_eq_getElem?_getD]
    obtain ⟨k, rfl⟩ : ∃ k, j = 64 + k := ⟨j - 64, by omega⟩
    rw [show 64 + k - 64 = k by omega]
    match k, hj with
    | 0, _ => rw [h224]; rfl
    | 1, _ => rw [h225]; rfl
    | k + 2, hj =>
      rw [show 160 + (64 + (k + 2)) = 226 + k by omega, hdig k (by omega), vi_dig _ _ dg hd k (by omega),
        Nat.mod_eq_of_lt (UInt8.toNat_lt _)]
      rfl

/-- The final comparison: the word at 0 against c~ at 21380. -/
theorem cmp_out (cd : Nat → UInt8) (sig : Bytes) (hl : 32 ≤ sig.length) (SA : MLDSA.KS.Host.SigAt cd 21380 sig)
    (mem : Nat → Nat) (T : List UInt8) (hTl : T.length = 136) :
    wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 32)) 0 = cdword cd 0x5384 ↔ sig.take 32 = T.take 32 := by
  have tl : ((T.map UInt8.toNat).take 32).length = 32 := by simp [hTl]
  have rd : ∀ i, i < 32 → writeMem mem 0 ((T.map UInt8.toNat).take 32) i = ((T.map UInt8.toNat).take 32).getD i 0 :=
    fun i hi => by have := writeMem_in mem 0 ((T.map UInt8.toNat).take 32) i (by rw [tl]; exact hi); simpa using this
  have bd : ∀ i, i < 32 → writeMem mem 0 ((T.map UInt8.toNat).take 32) i < 256 := fun i hi => by
    rw [rd i hi, MLDSA.KS.Host.getD_take' _ _ _ _ hi, getD_map_toNat]; exact UInt8.toNat_lt _
  unfold cdword
  rw [word_eq_iff _ _ _ _ (fun i hi => bd _ (by omega)) (fun i _ => UInt8.toNat_lt _)]
  have r0 : readMem (writeMem mem 0 ((T.map UInt8.toNat).take 32)) 0 32 = (T.map UInt8.toNat).take 32 := by
    apply (MLDSA.KS.Q.rm_eq_iff _ _ _ _ (by simp [hTl])).mpr
    intro j hj
    rw [Nat.zero_add, rd j (by omega)]
  rw [r0, eq_comm (a := (T.map UInt8.toNat).take 32)]
  have hf : ∀ i, i < 32 → (fun a => (cd a).toNat) (21380 + i) = (sig.getD i 0).toNat := fun i hi => by
    show (cd (21380 + i)).toNat = _; rw [SA i (by omega)]
  rw [MLDSA.KS.H44.cmp32 sig hl (T.map UInt8.toNat) (by simp [hTl]) (fun v hv => by
    obtain ⟨b, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _) _ 21380 hf]
  rw [← List.map_take, List.map_map]
  have : (UInt8.ofNat ∘ UInt8.toNat) = id := funext fun b => MLDSA.KS.Host.ofNat_toNat b
  rw [this, List.map_id]

/-- The return word of the final comparison. -/
theorem flag_out (A B : Nat) :
    wshl 224 (wxor 0xffffffff (wmul (if (if (if A = B then 1 else 0) = 0 then 1 else 0) = 0
      then 1 else 0) 0xfdb52ce7)) = (if A = B then 0x024ad318 else 0xffffffff) * 2^224 := by
  by_cases h : A = B
  · rw [if_pos h, if_pos h]
    unfold wshl wxor wmul; rfl
  · rw [if_neg h, if_neg h]
    unfold wshl wxor wmul; rfl

/-- **The tail of the accept path** (pc 2004, after the forward call on the challenge, to RETURN): the four
    matrix calls give the rows of w1 (`evmRow`), the helper gives μ = SHAKE256(tr ‖ 0 ‖ 0 ‖ digest, 64) and
    SHAKE256(μ ‖ w1, 32), and the verifier returns the wallet word of the comparison with c~. -/
theorem tail44 (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (SC : SubCalls44 F hp fw mx L12f.img170)
    (B : List UInt8) (dg sig : Bytes) (hd : dg.length = 32) (hB : B.length = 21216) (hs : sig.length = 2420)
    (hcd : F.toEnv.cd = cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)))
    (hk : KeyBound .l44 B) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (c : Poly) (M : Nat → Nat)
    (A : At2004 F.toEnv.cd Bh Z Bc M) (hZ : ∀ j, j < 4 → ZOk F.toEnv.cd j (Z j))
    (hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0))
    (hR : Rows) (hbit : ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k =
      (hR[r]?.getD (fun _ => false)) k)
    (err : PhaseError) (S buf : List Nat) :
    RunEnd F ⟨2004, 1 :: 0x442 :: 962 :: 132 :: hp :: 258 :: 0x5384 :: 783 :: 128 :: 0xfdb52ce7 :: 0x24ad318 :: S,
        M, 3080⟩ buf
      (.ret (wbytes ((if sig.take 32 = shake256 (shake256 (msgE (decodeBlob .l44 B).tr [] dg) 64 ++
          wE .l44 (decodeBlob .l44 B) (fields .l44 sig) hR c err) 32 then 0x024ad318 else 0xffffffff) * 2^224))) := by
  have hd' : (dg.map UInt8.toNat).length = 32 := by simp [hd]
  have SA : MLDSA.KS.Host.SigAt F.toEnv.cd 21380 sig := by rw [hcd]; exact sigAt_vi B _ hd' hB sig
  let row : Nat → List UInt8 :=
    evmRow .l44 (decodeBlob .l44 B) (responseE .l44 (fields .l44 sig)) (transformE false c) hR err
  have rl : ∀ i, (row i).length = 192 := fun i => by simp [row, evmRow, emitLE]; rfl
  let W := wE .l44 (decodeBlob .l44 B) (fields .l44 sig) hR c err
  have hW : W = (List.range 4).flatMap row := rfl
  have Wl : W.length = 768 := by rw [hW, flat_len row 192 rl]
  have hWg : ∀ i, i < 4 → ∀ t, t < 192 → W.getD (192 * i + t) 0 = (row i).getD t 0 := fun i hi t ht => by
    rw [hW]; exact flat_getD row 0 192 rl 4 i t hi ht
  have RC := fun (P : Nat → Nat) => row_call F hp fw mx _ SC B (dg.map UInt8.toNat) sig hd' hB hs hcd hk Bh Z Bc c M P
    A hZ hC hR hbit err
  let cd := F.toEnv.cd
  -- row 0
  obtain ⟨o0, hc0, hr0⟩ := RC M 0 132 17060 962 (by decide) rfl rfl rfl (fun _ _ _ => rfl)
  have l0 : o0.length = 192 := by
    have := congrArg List.length hr0; rw [List.length_map] at this; exact this.trans (rl 0)
  have r0 := tMx0 F hp hh fw mx C o0 S M 3080 buf (by decide +kernel) hc0
  let P1 := writeMem (rowMem cd M 132 17060 962) (322 + 192 * 0) (o0.take 192)
  have I1 : Inv M W 1 P1 := inv_step cd M W 0 M (inv0 M W) (by decide) _ _ _ o0 (row 0) hr0 (rl 0) (hWg 0 (by decide))
  -- row 1
  obtain ⟨o1, hc1, hr1⟩ := RC P1 1 0x1104 0x46c4 994 (by decide) rfl rfl rfl I1.hi
  have l1 : o1.length = 192 := by
    have := congrArg List.length hr1; rw [List.length_map] at this; exact this.trans (rl 1)
  have r1 := tMx1 F hp hh fw mx C mx hp o1 S P1 o0.length o0 hc1
  let P2 := writeMem (rowMem cd P1 0x1104 0x46c4 994) (322 + 192 * 1) (o1.take 192)
  have I2 : Inv M W 2 P2 := inv_step cd M W 1 P1 I1 (by decide) _ _ _ o1 (row 1) hr1 (rl 1) (hWg 1 (by decide))
  -- row 2
  obtain ⟨o2, hc2, hr2⟩ := RC P2 2 0x2184 0x4ae4 0x402 (by decide) rfl rfl rfl I2.hi
  have l2 : o2.length = 192 := by
    have := congrArg List.length hr2; rw [List.length_map] at this; exact this.trans (rl 2)
  let f1 := wand (if o0.length = 192 then 1 else 0) 1
  have r2 := tMx2 F hp hh fw mx C f1 mx hp o2 S P2 o1.length o1 hc2
  let P3 := writeMem (rowMem cd P2 0x2184 0x4ae4 0x402) (322 + 192 * 2) (o2.take 192)
  have I3 : Inv M W 3 P3 := inv_step cd M W 2 P2 I2 (by decide) _ _ _ o2 (row 2) hr2 (rl 2) (hWg 2 (by decide))
  -- row 3
  obtain ⟨o3, hc3, hr3⟩ := RC P3 3 0x3204 0x4f04 0x422 (by decide) rfl rfl rfl I3.hi
  have l3 : o3.length = 192 := by
    have := congrArg List.length hr3; rw [List.length_map] at this; exact this.trans (rl 3)
  let f2 := wand (if o1.length = 192 then 1 else 0) (wand 1 f1)
  have r3 := tMx3 F hp hh fw mx C f2 mx hp o3 S P3 o2.length o2 hc3
  let P4 := writeMem (rowMem cd P3 0x3204 0x4f04 0x422) (322 + 192 * 3) (o3.take 192)
  have I4 : Inv M W 4 P4 := inv_step cd M W 3 P3 I3 (by decide) _ _ _ o3 (row 3) hr3 (rl 3) (hWg 3 (by decide))
  -- μ
  let TRB : List Nat := (List.range 64).map fun i => (cd (0x5324 + i)).toNat
  have hw98 : wordAt (writeMem P4 160 TRB) 128 = 98 := by
    rw [wordAt_eq, ← A.len, wordAt_eq]
    apply wordN_congr'
    intro t ht
    rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
    exact I4.lo _ (by omega)
  let msg := msgE (decodeBlob .l44 B).tr [] dg
  have hmi := mu_in B dg sig hd hB cd hcd M P4 A.z224 A.z225 A.dig I4.lo
  have hcm : F.toEnv.call hp (readMem (writeMem P4 160 TRB) 160 (wordAt (writeMem P4 160 TRB) 128)) =
      some ((shake256 msg 136).map UInt8.toNat) := by
    rw [hw98, helper_shake SC L12h.helperSpec170_img _ (by rw [rm_length']; decide) (by rw [rm_length']; decide)]
    show some (MLDSA.KS.Host.shakeK _) = _
    rw [hmi, MLDSA.KS.Host.shakeK_shake256]
  let f3 := wand (if o2.length = 192 then 1 else 0) (wand 1 f2)
  have rmu := tMu F hp hh fw mx C f3 hp _ S P4 o3.length o3
    (by simp only [f3, f2, f1, l0, l1, l2, l3, if_true]; decide +kernel) (by rw [hw98]; decide +kernel) hcm
  -- μ ‖ w1
  let T := shake256 (shake256 msg 64 ++ W) 136
  let Pmu := writeMem (writeMem P4 160 TRB) 258 (((shake256 msg 136).map UInt8.toNat).take 64)
  have hfi := fin_in P4 (shake256 msg 136) (shake256 msg 64) W _ rfl (shake256_take _ _ _ (by decide))
    (shake256_length _ _) Wl TRB (by simp [TRB]) (fun x hx => I4.w x hx)
  have hcf : F.toEnv.call hp (readMem Pmu 258 832) = some (T.map UInt8.toNat) := by
    rw [helper_shake SC L12h.helperSpec170_img _ (by rw [rm_length']; decide) (by rw [rm_length']; decide), hfi,
      MLDSA.KS.Host.shakeK_shake256]
  have rfin := tFin F hp hh fw mx C hp (T.map UInt8.toNat) S Pmu ((shake256 msg 136).map UInt8.toNat).length
    ((shake256 msg 136).map UInt8.toNat) (by rw [List.length_map, shake256_length]; decide) hcf
  have rend := tEnd F hp hh fw mx C S (writeMem Pmu 0 ((T.map UInt8.toNat).take 32)) (T.map UInt8.toNat).length
    (T.map UInt8.toNat) (by rw [List.length_map, shake256_length]; decide)
  have hiff := cmp_out F.toEnv.cd sig (by omega) SA Pmu T (shake256_length _ _)
  rw [shake256_take _ _ _ (by decide)] at hiff
  rw [MLDSA.KS.Host.rm_mstore, flag_out] at rend
  rw [ite_iff hiff] at rend
  exact run_end (run_trans r0 (run_trans r1 (run_trans r2 (run_trans r3 (run_trans rmu rfin))))) rend

end L17e
