/- SPDX-License-Identifier: MIT
   L20e: the semantics of the tail of the context entry (free pointer P symbolic): the memory of the matrix call
   of row i (`rowMemP`), its answer (`rowCallP`, via L17f's `mxIn87_of` on a digest-entry calldata carrying the
   same blob), the invariant of the eight rows (`InvP`), the transcript read by the μ call (`muInP`), the 1088
   bytes μ ‖ w1 (`finInP`) and the final comparison with c~ at sg (`cmpP`). -/
import L17f.Tail
import L19b.Decode87
import L20e.Aff

set_option autoImplicit false

namespace L20e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L17b L17f
open L12g (FwdOut65)
open L12b (KeyBound)
open L12h (wordN_congr' toNat_ofNat_mod getD_map_toNat word_eq_iff)

/-- The memory of the matrix call of a row: the hint word from ha at P + 25728, the key row (7360 bytes from
    calldata ko) at P + 25760, the t1 row (1024 bytes from calldata to) at P + 33152. -/
def rowMemP (cd : Nat → UInt8) (Pm : Nat → Nat) (P ha ko to : Nat) : Nat → Nat :=
  writeMem (writeMem (mstore Pm (P + 0x6480) (wordAt Pm ha)) (P + 0x64a0) (keyCopy87 cd ko)) (P + 0x8180) (tCopy87 cd to)

theorem rowMemP_low (cd : Nat → UInt8) (Pm : Nat → Nat) (P ha ko to x : Nat) (hx : x < P + 25728) :
    rowMemP cd Pm P ha ko to x = Pm x := by
  unfold rowMemP
  rw [wm_out _ _ _ _ (Or.inl (by omega)), wm_out _ _ _ _ (Or.inl (by omega)),
    MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inl hx)]

/-- The memory at pc 3493 of the context entry: the hint answer at P + 832, the seven response answers at
    P + 1088 + 3080 j, the challenge answer at P + 22648. -/
structure At3493P (P : Nat) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (M : Nat → Nat) : Prop where
  hint : ∀ x, x < 256 → M (P + 832 + x) = Bh.getD x 0
  zs : ∀ j x, j < 7 → x < 3080 → M (P + 1088 + 3080 * j + x) = (Z j).getD x 0
  cs : ∀ x, x < 3080 → M (P + 22648 + x) = Bc.getD x 0

/-- The forward kernel's answer on response polynomial j (signature at sg). -/
def ZOkP (cd : Nat → UInt8) (sg j : Nat) (Z : List Nat) : Prop :=
  FwdOut65 Z (fun k => (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn87 cd sg j)))).getD k 0)

/-- A digest-entry calldata with the same blob (L17f's matrix-input lemmas are stated on it). -/
def cdK (B : List UInt8) : Nat → UInt8 := cdOfL (verifyInput (B.map UInt8.toNat) (List.replicate 32 0) [])

theorem cdK_blob (B : List UInt8) (k : Nat) (hk : k < B.length) : (cdK B (132 + k)).toNat = (B.getD k 0).toNat :=
  L12.vi_blob (B.map UInt8.toNat) (List.replicate 32 0) [] (by simp) B rfl k hk

theorem zrow_respP (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : sig.length = 4627)
    (hs : MLDSA.KS.Host.SigAt cd sg sig) (c : Array Nat) (j m : Nat) (hj : j < 7) (hm : m < 256) :
    L17d.Zrow87 (responseE .l87 (fields .l87 sig)) c j m =
      (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn87 cd sg j)))).getD m 0 := by
  unfold L17d.Zrow87
  rw [if_pos hj, response_eq]
  have e : (responseN .l87 (fields .l87 sig)).getD j #[] = transformN false (fun k =>
      (zNoble .l87 (fieldN Level.l87.zBits (fields .l87 sig) (256 * j + k)) % (q : Int)).toNat) := by
    unfold responseN
    simp [Array.getD, hj, Level.l]
  rw [e, ← transform_eq]
  apply L12e.coef_congr _ _ _ m hm
  intro k hk
  rw [MLDSA.KS.L5g.zcoef87_noble _ _ j (L19b.C87.poly_of4 cd sg sig hl hs j hj) k hk]
  rfl

/-- **One matrix call of the context entry**: the answer is nist-lean's `evmRow .l87` of row i. -/
theorem rowCallP (F : Env3) (hp fw mx : Nat) (hc : List UInt8) (SC : SubCalls87 F hp fw mx hc)
    (B : List UInt8) (hB : B.length = 67680) (sig : Bytes) (hs : sig.length = 4627) (P sg : Nat)
    (hblob : ∀ k, k < 67680 → (F.toEnv.cd (164 + k)).toNat = (B.getD k 0).toNat)
    (SA : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig)
    (hk : KeyBound .l87 B) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (c : Poly) (M Pm : Nat → Nat)
    (A : At3493P P Bh Z Bc M) (hZ : ∀ j, j < 7 → ZOkP F.toEnv.cd sg j (Z j))
    (hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0))
    (hR : Rows) (hbit : ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k =
      (hR[r]?.getD (fun _ => false)) k)
    (err : PhaseError) (i ha ko to : Nat) (hi : i < 8) (hha : ha = P + 832 + 32 * i) (hko : ko = 196 + 7392 * i)
    (hto : to = 59332 + 1056 * i) (hPm : ∀ x, P + 64 + 128 * i ≤ x → x < P + 25728 → Pm x = M x) :
    ∃ out : List Nat, F.toEnv.call mx (readMem (rowMemP F.toEnv.cd Pm P ha ko to) (P + 1088) 0x8140) = some out ∧
      out.map UInt8.ofNat = evmRow .l87 (decodeBlob .l87 B) (responseE .l87 (fields .l87 sig))
        (transformE false c) hR err i := by
  let R := rowMemP F.toEnv.cd Pm P ha ko to
  let N : Nat → Nat := fun x => R (x + (P + 1088) - 1346)
  have eN : readMem N 1346 33088 = readMem R (P + 1088) 33088 :=
    rm_ext N R 1346 (P + 1088) 33088 (fun j _ => by
      show R (1346 + j + (P + 1088) - 1346) = R (P + 1088 + j)
      rw [show 1346 + j + (P + 1088) - 1346 = P + 1088 + j by omega])
  have H : MxMem87 (cdK B) Z Bc (wordAt Pm ha) i N := {
    z := fun j x hj hx => by
      show R (1346 + 3080 * j + x + (P + 1088) - 1346) = _
      rw [show 1346 + 3080 * j + x + (P + 1088) - 1346 = P + 1088 + 3080 * j + x by omega]
      show rowMemP F.toEnv.cd Pm P ha ko to _ = _
      rw [rowMemP_low _ _ _ _ _ _ _ (by omega), hPm _ (by omega) (by omega), A.zs j x hj hx]
    c := fun x hx => by
      show R (22906 + x + (P + 1088) - 1346) = _
      rw [show 22906 + x + (P + 1088) - 1346 = P + 22648 + x by omega]
      show rowMemP F.toEnv.cd Pm P ha ko to _ = _
      rw [rowMemP_low _ _ _ _ _ _ _ (by omega), hPm _ (by omega) (by omega), A.cs x hx]
    hint := fun x hx => by
      show R (25986 + x + (P + 1088) - 1346) = _
      rw [show 25986 + x + (P + 1088) - 1346 = P + 25728 + x by omega]
      show rowMemP F.toEnv.cd Pm P ha ko to (P + 25728 + x) = _
      unfold rowMemP
      rw [wm_out _ _ _ _ (Or.inl (by omega)), wm_out _ _ _ _ (Or.inl (by omega))]
      unfold mstore
      rw [if_pos ⟨by omega, by omega⟩, show P + 0x6480 + 31 - (P + 25728 + x) = 31 - x by omega]
    key := fun x h1 h2 => by
      show R (25986 + x + (P + 1088) - 1346) = _
      rw [show 25986 + x + (P + 1088) - 1346 = P + 25728 + x by omega]
      show rowMemP F.toEnv.cd Pm P ha ko to (P + 25728 + x) = _
      unfold rowMemP
      rw [wm_out _ _ _ _ (Or.inl (by omega))]
      unfold keyCopy87
      rw [MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), hko,
        show 196 + 7392 * i + (P + 25728 + x - (P + 0x64a0)) = 164 + (7392 * i + x) by omega,
        hblob _ (by omega), show 132 + 7392 * i + x = 132 + (7392 * i + x) by omega, cdK_blob B _ (by omega)]
    t1 := fun x hx => by
      show R (33410 + x + (P + 1088) - 1346) = _
      rw [show 33410 + x + (P + 1088) - 1346 = P + 33152 + x by omega]
      show rowMemP F.toEnv.cd Pm P ha ko to (P + 33152 + x) = _
      unfold rowMemP tCopy87
      rw [MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), hto,
        show 59332 + 1056 * i + (P + 33152 + x - (P + 0x8180)) = 164 + (59168 + 1056 * i + x) by omega,
        hblob _ (by omega), show 59300 + 1056 * i + x = 132 + (59168 + 1056 * i + x) by omega,
        cdK_blob B _ (by omega)] }
  let V : Nat → Nat → Nat := fun j m => if j < 7 then
    (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn87 F.toEnv.cd sg j)))).getD m 0
    else (transformE false c).getD m 0
  have hMI := mxIn87_of B (List.replicate 32 0) [] (by simp) hB Z Bc _ i hi N H V
    (fun j hj => by
      show FwdOut65 (Z j) (fun m => if j < 7 then _ else _)
      simp only [hj, if_true]; exact hZ j hj)
    (by show FwdOut65 Bc (fun m => if 7 < 7 then _ else _); simp only [show ¬ (7 < 7) by decide, if_false]; exact hC)
    hk
  rw [eN] at hMI
  have hMI' := matrixIn87_congr _ _ (L17d.Krow87 (decodeBlob .l87 B) i) _
    (L17d.Zrow87 (responseE .l87 (fields .l87 sig)) (transformE false c))
    (fun j m hj hm => (krow_blob87 B i j m hi hj hm).symm)
    (fun j m hj hm => by
      show (if j < 7 then _ else _) = _
      by_cases hj7 : j < 7
      · rw [if_pos hj7, zrow_respP F.toEnv.cd sg sig hs SA _ j m hj7 hm]
      · rw [if_neg hj7]; unfold L17d.Zrow87; rw [if_neg hj7]) hMI
  have hbits : ∀ k, k < 256 → (hR[i]?.getD (fun _ => false)) k =
      (cdword (cdOfL (readMem R (P + 1088) 33088)) 24640).testBit k := by
    intro k hk
    rw [← eN, mxBits87_of _ _ _ _ _ _ H k hk, ← hbit i hi k, wordAt_eq]
    congr 1
    apply wordN_congr'
    intro t ht
    rw [hPm _ (by omega) (by omega), hha, show P + 832 + 32 * i + t = P + 832 + (32 * i + t) by omega,
      A.hint _ (by omega)]
  obtain ⟨out, h1, h2, -⟩ := mx_row87 SC (readMem R (P + 1088) 33088)
    (by rw [L12h.rm_length']; decide) (decodeBlob .l87 B) (responseE .l87 (fields .l87 sig)) (transformE false c) hR err i
    hMI' hbits
  exact ⟨out, h1, h2⟩

/-- The memory between the matrix calls: rows 0 .. i-1 of w1 at P + 64, the rest as at pc 3493 below P + 25728. -/
structure InvP (P : Nat) (M : Nat → Nat) (W : List UInt8) (i : Nat) (Pm : Nat → Nat) : Prop where
  lo : ∀ x, x < P + 64 → Pm x = M x
  hi : ∀ x, P + 64 + 128 * i ≤ x → x < P + 25728 → Pm x = M x
  w : ∀ x, x < 128 * i → Pm (P + 64 + x) % 256 = (W.getD x 0).toNat

theorem invP_0 (P : Nat) (M : Nat → Nat) (W : List UInt8) : InvP P M W 0 M :=
  ⟨fun _ _ => rfl, fun _ _ _ => rfl, fun x h => absurd h (by omega)⟩

theorem invP_step (cd : Nat → UInt8) (P : Nat) (M : Nat → Nat) (W : List UInt8) (i : Nat) (Pm : Nat → Nat)
    (I : InvP P M W i Pm) (hi8 : i < 8) (ha ko to wa : Nat) (hwa : wa = P + 64 + 128 * i) (out : List Nat)
    (row : List UInt8) (hrow : out.map UInt8.ofNat = row)
    (hl : row.length = 128) (hW : ∀ t, t < 128 → W.getD (128 * i + t) 0 = row.getD t 0) :
    InvP P M W (i + 1) (writeMem (rowMemP cd Pm P ha ko to) wa (out.take 128)) := by
  subst hwa
  have ol : out.length = 128 := by rw [← hl, ← hrow, List.length_map]
  have tl : (out.take 128).length = 128 := by rw [List.length_take]; omega
  refine ⟨fun x hx => ?_, fun x h1 h2 => ?_, fun x hx => ?_⟩
  · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMemP_low _ _ _ _ _ _ _ (by omega)]; exact I.lo x hx
  · rw [writeMem_out _ _ _ _ (Or.inr (by rw [tl]; omega)), rowMemP_low _ _ _ _ _ _ _ h2]
    exact I.hi x (by omega) h2
  · by_cases h : x < 128 * i
    · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMemP_low _ _ _ _ _ _ _ (by omega)]; exact I.w x h
    · obtain ⟨t, rfl⟩ : ∃ t, x = 128 * i + t := ⟨x - 128 * i, by omega⟩
      rw [show P + 64 + (128 * i + t) = P + 64 + 128 * i + t by omega, writeMem_in _ _ _ _ (by rw [tl]; omega),
        MLDSA.KS.Host.getD_take' _ _ _ _ (by omega), hW t (by omega), ← hrow, MLDSA.KS.Host.getD_map_ofNat,
        toNat_ofNat_mod]

/-- The transcript fields of the memory at pc 3493: its length P - 160 at 128 and 0 ‖ |ctx| ‖ ctx ‖ m at 224. -/
structure TxMem (P : Nat) (U : List UInt8) (M : Nat → Nat) : Prop where
  len : wordAt M 128 = P - 160
  ulen : U.length = P - 224
  tx : ∀ i, i < P - 224 → M (224 + i) % 256 = (U.getD i 0).toNat

/-- The transcript read by the μ call is tr ‖ U. -/
theorem muInP (P : Nat) (hP : 224 ≤ P) (cd : Nat → UInt8) (tr U : List UInt8) (htr : tr.length = 64)
    (hcd : ∀ j, j < 64 → (cd (0x108c4 + j)).toNat = (tr.getD j 0).toNat)
    (M Pm : Nat → Nat) (T : TxMem P U M) (hlo : ∀ x, x < P + 64 → Pm x = M x) :
    (readMem (writeMem Pm 160 ((List.range 64).map fun i => (cd (0x108c4 + i)).toNat)) 160 (P - 160)).map (· % 256) =
      (tr ++ U).map UInt8.toNat := by
  have e : (readMem (writeMem Pm 160 ((List.range 64).map fun i => (cd (0x108c4 + i)).toNat)) 160 (P - 160)).map
      (· % 256) = readMem (fun a => writeMem Pm 160 ((List.range 64).map fun i => (cd (0x108c4 + i)).toNat) a % 256)
        160 (P - 160) := by
    simp only [readMem, List.map_map]; rfl
  rw [e]
  apply (rm_eq_iff _ _ _ _ (by simp [htr, T.ulen]; omega)).mpr
  intro j hj
  rw [getD_map_toNat]
  by_cases h1 : j < 64
  · rw [MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), show 160 + j - 160 = j by omega,
      List.getD_eq_getElem?_getD (l := tr ++ U), List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD,
      Nat.mod_eq_of_lt (UInt8.toNat_lt _), hcd j h1]
  · rw [writeMem_out _ _ _ _ (Or.inr (by simp; omega)), hlo _ (by omega), List.getD_eq_getElem?_getD,
      List.getElem?_append_right (by omega), htr, ← List.getD_eq_getElem?_getD,
      show 160 + j = 224 + (j - 64) by omega]
    exact T.tx _ (by omega)

/-- The 1088 bytes read by the final helper call are μ ‖ w1. -/
theorem finInP (P : Nat) (Pm : Nat → Nat) (T mu W : List UInt8) (om : List Nat) (hom : om = T.map UInt8.toNat)
    (hT : T.take 64 = mu) (hTl : T.length = 136) (hWl : W.length = 1024) (TRB : List Nat) (hTRB : TRB.length = 64)
    (hP : 224 ≤ P) (hw : ∀ x, x < 1024 → Pm (P + 64 + x) % 256 = (W.getD x 0).toNat) :
    (readMem (writeMem (writeMem Pm 160 TRB) P (om.take 64)) P 1088).map (· % 256) = (mu ++ W).map UInt8.toNat := by
  have ml : mu.length = 64 := by rw [← hT, List.length_take]; omega
  have ol : (om.take 64).length = 64 := by rw [List.length_take, hom, List.length_map]; omega
  have e : (readMem (writeMem (writeMem Pm 160 TRB) P (om.take 64)) P 1088).map (· % 256) =
      readMem (fun a => writeMem (writeMem Pm 160 TRB) P (om.take 64) a % 256) P 1088 := by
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
      ← List.getD_eq_getElem?_getD, show P + j = P + 64 + (j - 64) by omega]
    exact hw _ (by omega)

/-- The final comparison: the two words at 0 and 32 against c~ at sg and sg + 32. -/
theorem cmpP (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : 64 ≤ sig.length) (SA : MLDSA.KS.Host.SigAt cd sg sig)
    (mem : Nat → Nat) (T : List UInt8) (hTl : T.length = 136) :
    (wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 64)) 0 = cdword cd sg ∧
      wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 64)) 32 = cdword cd (sg + 32)) ↔ sig.take 64 = T.take 64 := by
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
  rw [r0, r32, eq_comm (a := (T.map UInt8.toNat).take 32), eq_comm (a := ((T.map UInt8.toNat).drop 32).take 32)]
  have hf : ∀ i, i < 64 → (fun a => (cd a).toNat) (sg + i) = (sig.getD i 0).toNat := fun i hi => by
    show (cd (sg + i)).toNat = _; rw [SA i (by omega)]
  rw [MLDSA.KS.H87.cmp64 sig hl (T.map UInt8.toNat) (by simp [hTl]) (fun v hv => by
    obtain ⟨b, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _) _ sg hf]
  rw [← List.map_take, List.map_map]
  have : (UInt8.ofNat ∘ UInt8.toNat) = id := funext fun b => MLDSA.KS.Host.ofNat_toNat b
  rw [this, List.map_id]

/-- The returned flag: ISZERO ISZERO ISZERO of the OR of the two XORs. -/
theorem flagB (A B C D : Nat) :
    (if (if (if wor (wxor A B) (wxor C D) = 0 then 1 else 0) = 0 then 1 else 0) = 0 then 1 else 0) =
      if A = B ∧ C = D then 1 else 0 := by
  by_cases h : A = B ∧ C = D
  · obtain ⟨rfl, rfl⟩ := h
    have e1 : wor (wxor A A) (wxor C C) = 0 := by simp [wor, wxor]
    rw [if_pos e1, if_pos (⟨rfl, rfl⟩ : A = A ∧ C = C)]
    decide
  · have hw : wor (wxor A B) (wxor C D) ≠ 0 := by
      intro hz
      obtain ⟨h1, h2⟩ := L12h.lor_eq_zero _ _ hz
      exact h ⟨xor_eq_zero' _ _ h1, xor_eq_zero' _ _ h2⟩
    rw [if_neg hw, if_neg h]
    decide

end L20e
