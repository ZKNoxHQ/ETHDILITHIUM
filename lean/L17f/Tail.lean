/- SPDX-License-Identifier: MIT
   L17f: the tail of the accept path of the generic ML-DSA-87 verifier, from the answer of the forward call on
   the challenge (pc 3493) to RETURN: the eight matrix calls (rows of w1, `row_call87`), μ (helper on the 98-byte
   transcript), the helper on μ ‖ w1 and the comparison with c~ (the 87 analog of L12h's RowStep and Tail).

   `At3493 cd Bh Z Bc M`: the memory after the forward call on the challenge: the transcript length 98 at 128, the
   bytes 0, 0 and the digest at 224..258, the hint answer at 1090, the seven response answers at 1346 + 3080 j, the
   challenge answer at 22906. -/
import L17f.MxIn
import L17f.Chain
import L17f.PathsT

set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L17b
open L12g (FwdOut65)
open L12b (KeyBound)
open L12h (wordN_congr' rm_length' vi_dig getD_map_toNat toNat_ofNat_mod flat_len flat_getD wordN_byte_loc
  word_eq_iff flag_out ite_iff)

/-- The memory at pc 3493. -/
structure At3493 (cd : Nat → UInt8) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (M : Nat → Nat) : Prop where
  len : wordAt M 128 = 98
  z224 : M 224 = 0
  z225 : M 225 = 0
  dig : ∀ i, i < 32 → M (226 + i) = (cd (36 + i)).toNat
  hint : ∀ x, x < 256 → M (1090 + x) = Bh.getD x 0
  zs : ∀ j x, j < 7 → x < 3080 → M (1346 + 3080 * j + x) = (Z j).getD x 0
  cs : ∀ x, x < 3080 → M (22906 + x) = Bc.getD x 0

/-- The key row copy (7360 bytes from calldata offset ko) at 26018. -/
def keyCopy87 (cd : Nat → UInt8) (ko : Nat) : List Nat := (List.range 0x1cc0).map fun i => (cd (ko + i)).toNat

/-- The t1 row copy (1024 bytes from calldata offset to) at 33410. -/
def tCopy87 (cd : Nat → UInt8) (to : Nat) : List Nat := (List.range 0x400).map fun i => (cd (to + i)).toNat

/-- The memory of the matrix call of a row: the hint word from ha at 25986, the key row, the t1 row. -/
def rowMem87 (cd : Nat → UInt8) (P : Nat → Nat) (ha ko to : Nat) : Nat → Nat :=
  writeMem (writeMem (mstore P 0x6582 (wordAt P ha)) 0x65a2 (keyCopy87 cd ko)) 0x8282 (tCopy87 cd to)

theorem rowMem87_low (cd : Nat → UInt8) (P : Nat → Nat) (ha ko to x : Nat) (hx : x < 25986) :
    rowMem87 cd P ha ko to x = P x := by
  unfold rowMem87
  rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)),
    MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl hx)]

theorem rowMem87_mx (cd : Nat → UInt8) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (M P : Nat → Nat)
    (A : At3493 cd Bh Z Bc M) (i ha ko to : Nat) (hko : ko = 164 + 7392 * i) (hto : to = 59300 + 1056 * i)
    (hP : ∀ x, 1346 ≤ x → x < 25986 → P x = M x) :
    MxMem87 cd Z Bc (wordAt P ha) i (rowMem87 cd P ha ko to) where
  z j x hj hx := by
    rw [rowMem87_low _ _ _ _ _ _ (by omega), hP _ (by omega) (by omega), A.zs j x hj hx]
  c x hx := by
    rw [rowMem87_low _ _ _ _ _ _ (by omega), hP _ (by omega) (by omega), A.cs x hx]
  hint x hx := by
    unfold rowMem87
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega)), MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))]
    unfold mstore
    rw [if_pos ⟨by omega, by omega⟩, show 0x6582 + 31 - (25986 + x) = 31 - x by omega]
  key x h1 h2 := by
    unfold rowMem87
    rw [MLDSA.KS.Q.wm_out _ _ _ _ (Or.inl (by omega))]
    unfold keyCopy87
    rw [MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), hko]
    congr 2
    omega
  t1 x hx := by
    unfold rowMem87 tCopy87
    rw [MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), hto]
    congr 2
    omega

/-- **One matrix call**: the answer is nist-lean's `evmRow .l87` of row i. -/
theorem row_call87 (F : Env3) (hp fw mx : Nat) (hc : List UInt8) (SC : SubCalls87 F hp fw mx hc)
    (B : List UInt8) (dig : List Nat) (sig : Bytes) (hd : dig.length = 32) (hB : B.length = 67680)
    (hs : sig.length = 4627)
    (hcd : F.toEnv.cd = cdOfL (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (hk : KeyBound .l87 B) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (c : Poly) (M P : Nat → Nat)
    (A : At3493 F.toEnv.cd Bh Z Bc M) (hZ : ∀ j, j < 7 → ZOk87 F.toEnv.cd j (Z j))
    (hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0))
    (hR : Rows) (hbit : ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k =
      (hR[r]?.getD (fun _ => false)) k)
    (err : PhaseError) (i ha ko to : Nat) (hi : i < 8) (hko : ko = 164 + 7392 * i) (hto : to = 59300 + 1056 * i)
    (hha : ha = 1090 + 32 * i) (hP : ∀ x, 322 + 128 * i ≤ x → x < 25986 → P x = M x) :
    ∃ out : List Nat, F.toEnv.call mx (readMem (rowMem87 F.toEnv.cd P ha ko to) 0x542 0x8140) = some out ∧
      out.map UInt8.ofNat = evmRow .l87 (decodeBlob .l87 B) (responseE .l87 (fields .l87 sig))
        (transformE false c) hR err i := by
  have SA : MLDSA.KS.Host.SigAt F.toEnv.cd 67844 sig := by rw [hcd]; exact sigAt_vi87 B dig hd hB sig
  have H := rowMem87_mx F.toEnv.cd Bh Z Bc M P A i ha ko to hko hto (fun x h1 h2 => hP x (by omega) h2)
  let V : Nat → Nat → Nat := fun j m => if j < 7 then
    (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn87 F.toEnv.cd 67844 j)))).getD m 0
    else (transformE false c).getD m 0
  have hMI := mxIn87_of B dig (sig.map UInt8.toNat) hd hB Z Bc _ i hi _ (by rw [← hcd]; exact H) V
    (fun j hj => by
      show FwdOut65 (Z j) (fun m => if j < 7 then _ else _)
      simp only [hj, if_true]; exact hZ j hj)
    (by show FwdOut65 Bc (fun m => if 7 < 7 then _ else _); simp only [show ¬ (7 < 7) by decide, if_false]; exact hC)
    hk
  have hMI' := matrixIn87_congr _ _ (L17d.Krow87 (decodeBlob .l87 B) i) _
    (L17d.Zrow87 (responseE .l87 (fields .l87 sig)) (transformE false c))
    (fun j m hj hm => (krow_blob87 B i j m hi hj hm).symm)
    (fun j m hj hm => by
      show (if j < 7 then _ else _) = _
      by_cases hj7 : j < 7
      · rw [if_pos hj7, zrow_resp87 F.toEnv.cd sig hs SA _ j m hj7 hm]
      · rw [if_neg hj7]; unfold L17d.Zrow87; rw [if_neg hj7]) hMI
  have hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k =
      (cdword (cdOfL (readMem (rowMem87 F.toEnv.cd P ha ko to) 1346 33088)) 24640).testBit k := by
    intro k hk
    rw [mxBits87_of _ _ _ _ _ _ H k hk, ← hbit i hi k, wordAt_eq]
    congr 1
    apply wordN_congr'
    intro t ht
    rw [hP _ (by omega) (by omega), hha, show 1090 + 32 * i + t = 1090 + (32 * i + t) by omega,
      A.hint _ (by omega)]
  obtain ⟨out, h1, h2, -⟩ := mx_row87 SC (readMem (rowMem87 F.toEnv.cd P ha ko to) 1346 33088)
    (by rw [rm_length']; decide) (decodeBlob .l87 B) (responseE .l87 (fields .l87 sig)) (transformE false c) hR err i
    hMI' hbits
  exact ⟨out, h1, h2⟩

/-- The memory between the matrix calls: rows 0..i-1 of w1 at 322, the rest as at pc 3493 below 25986. -/
structure Inv87 (M : Nat → Nat) (W : List UInt8) (i : Nat) (P : Nat → Nat) : Prop where
  lo : ∀ x, x < 322 → P x = M x
  hi : ∀ x, 322 + 128 * i ≤ x → x < 25986 → P x = M x
  w : ∀ x, x < 128 * i → P (322 + x) % 256 = (W.getD x 0).toNat

theorem inv87_0 (M : Nat → Nat) (W : List UInt8) : Inv87 M W 0 M :=
  ⟨fun _ _ => rfl, fun _ _ _ => rfl, fun x h => absurd h (by omega)⟩

theorem inv87_step (cd : Nat → UInt8) (M : Nat → Nat) (W : List UInt8) (i : Nat) (P : Nat → Nat) (I : Inv87 M W i P)
    (hi8 : i < 8) (ha ko to : Nat) (out : List Nat) (row : List UInt8) (hrow : out.map UInt8.ofNat = row)
    (hl : row.length = 128) (hW : ∀ t, t < 128 → W.getD (128 * i + t) 0 = row.getD t 0) :
    Inv87 M W (i + 1) (writeMem (rowMem87 cd P ha ko to) (322 + 128 * i) (out.take 128)) := by
  have ol : out.length = 128 := by rw [← hl, ← hrow, List.length_map]
  have tl : (out.take 128).length = 128 := by rw [List.length_take]; omega
  refine ⟨fun x hx => ?_, fun x h1 h2 => ?_, fun x hx => ?_⟩
  · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMem87_low _ _ _ _ _ _ (by omega)]; exact I.lo x hx
  · rw [writeMem_out _ _ _ _ (Or.inr (by rw [tl]; omega)), rowMem87_low _ _ _ _ _ _ h2]; exact I.hi x (by omega) h2
  · by_cases h : x < 128 * i
    · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMem87_low _ _ _ _ _ _ (by omega)]; exact I.w x h
    · obtain ⟨t, rfl⟩ : ∃ t, x = 128 * i + t := ⟨x - 128 * i, by omega⟩
      rw [show 322 + (128 * i + t) = 322 + 128 * i + t by omega, writeMem_in _ _ _ _ (by rw [tl]; omega),
        MLDSA.KS.Host.getD_take' _ _ _ _ (by omega), hW t (by omega), ← hrow, MLDSA.KS.Host.getD_map_ofNat,
        toNat_ofNat_mod]

theorem tr87 (B : List UInt8) : (decodeBlob .l87 B).tr = B.drop 67616 := rfl

/-- The bytes of tr in the calldata. -/
theorem vi_tr87 (dig sig : List Nat) (hd : dig.length = 32) (B : List UInt8) (hB : B.length = 67680) (j : Nat)
    (hj : j < 64) :
    (cdOfL (verifyInput (B.map UInt8.toNat) dig sig) (67748 + j)).toNat = ((decodeBlob .l87 B).tr.getD j 0).toNat := by
  rw [show 67748 + j = 132 + (67616 + j) by omega, L12.vi_blob _ _ _ hd B rfl _ (by omega), tr87,
    MLDSA.KS.Host.getD_drop']

/-- The 98-byte transcript read by the μ call is tr ‖ 0 ‖ 0 ‖ digest. -/
theorem mu_in87 (B : List UInt8) (dg sig : Bytes) (hd : dg.length = 32) (hB : B.length = 67680)
    (cd : Nat → UInt8) (hcd : cd = cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)))
    (M P : Nat → Nat) (h224 : M 224 = 0) (h225 : M 225 = 0)
    (hdig : ∀ i, i < 32 → M (226 + i) = (cd (36 + i)).toNat)
    (hlo : ∀ x, x < 322 → P x = M x) :
    (readMem (writeMem P 160 ((List.range 64).map fun i => (cd (0x108a4 + i)).toNat))
        160 98).map (· % 256) = (msgE (decodeBlob .l87 B).tr [] dg).map UInt8.toNat := by
  subst hcd
  have hm : msgE (decodeBlob .l87 B).tr [] dg = (decodeBlob .l87 B).tr ++ (0 :: 0 :: dg) := by
    simp only [msgE, List.append_nil, List.append_assoc, List.length_nil]; rfl
  have trl : (decodeBlob .l87 B).tr.length = 64 := by rw [tr87, List.length_drop]; omega
  rw [hm]
  have e : (readMem (writeMem P 160 ((List.range 64).map fun i =>
        (cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)) (0x108a4 + i)).toNat))
        160 98).map (· % 256) = readMem (fun a => writeMem P 160 ((List.range 64).map fun i =>
        (cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)) (0x108a4 + i)).toNat) a
          % 256) 160 98 := by
    simp only [readMem, List.map_map]; rfl
  rw [e]
  apply (rm_eq_iff _ _ _ _ (by simp [trl, hd])).mpr
  intro j hj
  rw [getD_map_toNat]
  by_cases h1 : j < 64
  · have gm : ∀ (f : Nat → Nat), ((List.range 64).map f).getD j 0 = f j := fun f => by
      simp [List.getD_eq_getElem?_getD, h1]
    rw [writeMem_in _ _ _ _ (by simp; omega), gm, List.getD_eq_getElem?_getD (l := (decodeBlob .l87 B).tr ++ _),
      List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD]
    rw [Nat.mod_eq_of_lt (UInt8.toNat_lt _), show 0x108a4 + j = 67748 + j from rfl,
      vi_tr87 _ _ (by simp [hd]) B hB j h1]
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

/-- The 1088 bytes read by the final helper call are μ ‖ w1. -/
theorem fin_in87 (P : Nat → Nat) (T mu W : List UInt8) (om : List Nat) (hom : om = T.map UInt8.toNat)
    (hT : T.take 64 = mu) (hTl : T.length = 136) (hWl : W.length = 1024) (TRB : List Nat) (hTRB : TRB.length = 64)
    (hw : ∀ x, x < 1024 → P (322 + x) % 256 = (W.getD x 0).toNat) :
    (readMem (writeMem (writeMem P 160 TRB) 258 (om.take 64)) 258 1088).map (· % 256) = (mu ++ W).map UInt8.toNat := by
  have ml : mu.length = 64 := by rw [← hT, List.length_take]; omega
  have ol : (om.take 64).length = 64 := by rw [List.length_take, hom, List.length_map]; omega
  have e : (readMem (writeMem (writeMem P 160 TRB) 258 (om.take 64)) 258 1088).map (· % 256) =
      readMem (fun a => writeMem (writeMem P 160 TRB) 258 (om.take 64) a % 256) 258 1088 := by
    simp only [readMem, List.map_map]; rfl
  rw [e]
  apply (rm_eq_iff _ _ _ _ (by simp [ml, hWl])).mpr
  intro j hj
  rw [getD_map_toNat]
  by_cases h1 : j < 64
  · rw [writeMem_in _ _ _ _ (by rw [ol]; exact h1), MLDSA.KS.Host.getD_take' _ _ _ _ h1, hom, getD_map_toNat,
      Nat.mod_eq_of_lt (UInt8.toNat_lt _), List.getD_eq_getElem?_getD (l := mu ++ W),
      List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD, ← hT, MLDSA.KS.Host.getD_take' _ _ _ _ h1]
  · rw [writeMem_out _ _ _ _ (Or.inr (by rw [ol]; omega)), writeMem_out _ _ _ _ (Or.inr (by rw [hTRB]; omega)),
      List.getD_eq_getElem?_getD (l := mu ++ W), List.getElem?_append_right (by omega), ml,
      ← List.getD_eq_getElem?_getD, show 258 + j = 322 + (j - 64) by omega]
    exact hw _ (by omega)

/-- The final comparison: the two words at 0 and 32 against c~ at 67844 and 67876. -/
theorem cmp_out87 (cd : Nat → UInt8) (sig : Bytes) (hl : 64 ≤ sig.length) (SA : MLDSA.KS.Host.SigAt cd 67844 sig)
    (mem : Nat → Nat) (T : List UInt8) (hTl : T.length = 136) :
    (wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 64)) 0 = cdword cd 0x10904 ∧
      wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 64)) 32 = cdword cd 0x10924) ↔ sig.take 64 = T.take 64 := by
  have tl : ((T.map UInt8.toNat).take 64).length = 64 := by simp [hTl]
  have rd : ∀ i, i < 64 → writeMem mem 0 ((T.map UInt8.toNat).take 64) i = ((T.map UInt8.toNat).take 64).getD i 0 :=
    fun i hi => by have := writeMem_in mem 0 ((T.map UInt8.toNat).take 64) i (by rw [tl]; exact hi); simpa using this
  have bd : ∀ i, i < 64 → writeMem mem 0 ((T.map UInt8.toNat).take 64) i < 256 := fun i hi => by
    rw [rd i hi, MLDSA.KS.Host.getD_take' _ _ _ _ hi, getD_map_toNat]; exact UInt8.toNat_lt _
  unfold cdword
  rw [word_eq_iff _ _ _ _ (fun i hi => bd _ (by omega)) (fun i _ => UInt8.toNat_lt _),
    word_eq_iff _ _ _ _ (fun i hi => bd _ (by omega)) (fun i _ => UInt8.toNat_lt _)]
  have r0 : readMem (writeMem mem 0 ((T.map UInt8.toNat).take 64)) 0 32 = (T.map UInt8.toNat).take 32 := by
    apply (rm_eq_iff _ _ _ _ (by simp [hTl])).mpr
    intro j hj
    rw [Nat.zero_add, rd j (by omega), MLDSA.KS.Host.getD_take' _ _ _ _ (by omega),
      MLDSA.KS.Host.getD_take' _ _ _ _ hj]
  have r32 : readMem (writeMem mem 0 ((T.map UInt8.toNat).take 64)) 32 32 =
      ((T.map UInt8.toNat).drop 32).take 32 := by
    apply (rm_eq_iff _ _ _ _ (by simp [hTl])).mpr
    intro j hj
    rw [rd _ (by omega), MLDSA.KS.Host.getD_take' _ _ _ _ (by omega), MLDSA.KS.Host.getD_take' _ _ _ _ hj,
      MLDSA.KS.Host.getD_drop']
  rw [r0, r32, eq_comm (a := (T.map UInt8.toNat).take 32), eq_comm (a := ((T.map UInt8.toNat).drop 32).take 32),
    show (0x10924 : Nat) = 67844 + 32 from rfl]
  have hf : ∀ i, i < 64 → (fun a => (cd a).toNat) (67844 + i) = (sig.getD i 0).toNat := fun i hi => by
    show (cd (67844 + i)).toNat = _; rw [SA i (by omega)]
  rw [MLDSA.KS.H87.cmp64 sig hl (T.map UInt8.toNat) (by simp [hTl]) (fun v hv => by
    obtain ⟨b, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _) _ 67844 hf]
  rw [← List.map_take, List.map_map]
  have : (UInt8.ofNat ∘ UInt8.toNat) = id := funext fun b => MLDSA.KS.Host.ofNat_toNat b
  rw [this, List.map_id]

end L17f
