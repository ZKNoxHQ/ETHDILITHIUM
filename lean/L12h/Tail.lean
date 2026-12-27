/- SPDX-License-Identifier: MIT
   L12h: the tail of the accept path of the generic ML-DSA-65 verifier, from the answer of the forward call on
   the challenge (pc 2452) to RETURN: the six matrix calls (rows of w1, `row_call`), μ (helper on the 98-byte
   transcript), the helper on μ ‖ w1 and the comparison with c~. -/
import L12h.TailLem
import L12h.Paths
import L12h.Discharge

set_option autoImplicit false

namespace L12h
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g

/-- The memory between the matrix calls: rows 0..i-1 of w1 at 322, the rest as at pc 2452 below 19570. -/
structure Inv (M : Nat → Nat) (W : List UInt8) (i : Nat) (P : Nat → Nat) : Prop where
  lo : ∀ x, x < 322 → P x = M x
  hi : ∀ x, 322 + 128 * i ≤ x → x < 19570 → P x = M x
  w : ∀ x, x < 128 * i → P (322 + x) % 256 = (W.getD x 0).toNat

theorem inv0 (M : Nat → Nat) (W : List UInt8) : Inv M W 0 M :=
  ⟨fun _ _ => rfl, fun _ _ _ => rfl, fun x h => absurd h (by omega)⟩

theorem inv_step (cd : Nat → UInt8) (M : Nat → Nat) (W : List UInt8) (i : Nat) (P : Nat → Nat) (I : Inv M W i P)
    (hi6 : i < 6) (ko to ha : Nat) (out : List Nat) (row : List UInt8) (hrow : out.map UInt8.ofNat = row) (hl : row.length = 128)
    (hW : ∀ t, t < 128 → W.getD (128 * i + t) 0 = row.getD t 0) :
    Inv M W (i + 1) (writeMem (rowMem cd P ko to ha) (322 + 128 * i) (out.take 128)) := by
  have ol : out.length = 128 := by rw [← hl, ← hrow, List.length_map]
  have tl : (out.take 128).length = 128 := by rw [List.length_take]; omega
  refine ⟨fun x hx => ?_, fun x h1 h2 => ?_, fun x hx => ?_⟩
  · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMem_low _ _ _ _ _ _ (by omega)]; exact I.lo x hx
  · rw [writeMem_out _ _ _ _ (Or.inr (by rw [tl]; omega)), rowMem_low _ _ _ _ _ _ h2]; exact I.hi x (by omega) h2
  · by_cases h : x < 128 * i
    · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMem_low _ _ _ _ _ _ (by omega)]; exact I.w x h
    · obtain ⟨t, rfl⟩ : ∃ t, x = 128 * i + t := ⟨x - 128 * i, by omega⟩
      rw [show 322 + (128 * i + t) = 322 + 128 * i + t by omega, writeMem_in _ _ _ _ (by rw [tl]; omega),
        MLDSA.KS.Host.getD_take' _ _ _ _ (by omega), hW t (by omega), ← hrow, MLDSA.KS.Host.getD_map_ofNat,
        toNat_ofNat_mod]

/-- The 98-byte transcript read by the μ call is tr ‖ 0 ‖ 0 ‖ digest. -/
theorem mu_in (B : List UInt8) (dg sig : Bytes) (hd : dg.length = 32) (hB : B.length = 38112)
    (cd : Nat → UInt8) (hcd : cd = cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)))
    (M P : Nat → Nat) (h224 : M 224 = 0) (h225 : M 225 = 0)
    (hdig : ∀ i, i < 32 → M (226 + i) = (cd (36 + i)).toNat)
    (hlo : ∀ x, x < 322 → P x = M x) :
    (readMem (writeMem P 160 ((List.range 64).map fun i => (cd (0x9524 + i)).toNat))
        160 98).map (· % 256) = (msgE (decodeBlob .l65 B).tr [] dg).map UInt8.toNat := by
  subst hcd
  have hm : msgE (decodeBlob .l65 B).tr [] dg = (decodeBlob .l65 B).tr ++ (0 :: 0 :: dg) := by
    simp only [msgE, List.append_nil, List.append_assoc, List.length_nil]; rfl
  have trl : (decodeBlob .l65 B).tr.length = 64 := by rw [tr65, List.length_drop]; omega
  rw [hm]
  have e : (readMem (writeMem P 160 ((List.range 64).map fun i =>
        (cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)) (0x9524 + i)).toNat))
        160 98).map (· % 256) = readMem (fun a => writeMem P 160 ((List.range 64).map fun i =>
        (cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)) (0x9524 + i)).toNat) a
          % 256) 160 98 := by
    simp only [readMem, List.map_map]; rfl
  rw [e]
  apply (rm_eq_iff _ _ _ _ (by simp [trl, hd])).mpr
  intro j hj
  rw [getD_map_toNat]
  by_cases h1 : j < 64
  · have gm : ∀ (f : Nat → Nat), ((List.range 64).map f).getD j 0 = f j := fun f => by
      simp [List.getD_eq_getElem?_getD, h1]
    rw [writeMem_in _ _ _ _ (by simp; omega), gm, List.getD_eq_getElem?_getD (l := (decodeBlob .l65 B).tr ++ _),
      List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD]
    rw [Nat.mod_eq_of_lt (UInt8.toNat_lt _), show 0x9524 + j = 38180 + j from rfl,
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

/-- The 832 bytes read by the final helper call are μ ‖ w1. -/
theorem fin_in (P : Nat → Nat) (T mu W : List UInt8) (om : List Nat) (hom : om = T.map UInt8.toNat)
    (hT : T.take 64 = mu) (hTl : T.length = 136) (hWl : W.length = 768) (TRB : List Nat) (hTRB : TRB.length = 64)
    (hw : ∀ x, x < 768 → P (322 + x) % 256 = (W.getD x 0).toNat) :
    (readMem (writeMem (writeMem P 160 TRB) 258 (om.take 64)) 258 832).map (· % 256) = (mu ++ W).map UInt8.toNat := by
  have ml : mu.length = 64 := by rw [← hT, List.length_take]; omega
  have ol : (om.take 64).length = 64 := by rw [List.length_take, hom, List.length_map]; omega
  have e : (readMem (writeMem (writeMem P 160 TRB) 258 (om.take 64)) 258 832).map (· % 256) =
      readMem (fun a => writeMem (writeMem P 160 TRB) 258 (om.take 64) a % 256) 258 832 := by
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

/-- The final comparison: the two words at 0 and 16 against c~ at 38276 and 38292. -/
theorem cmp_out (cd : Nat → UInt8) (sig : Bytes) (hl : 48 ≤ sig.length) (SA : MLDSA.KS.Host.SigAt cd 38276 sig)
    (mem : Nat → Nat) (T : List UInt8) (hTl : T.length = 136) :
    (wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 48)) 0 = cdword cd 0x9584 ∧
      wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 48)) 16 = cdword cd 0x9594) ↔ sig.take 48 = T.take 48 := by
  have tl : ((T.map UInt8.toNat).take 48).length = 48 := by simp [hTl]
  have rd : ∀ i, i < 48 → writeMem mem 0 ((T.map UInt8.toNat).take 48) i = ((T.map UInt8.toNat).take 48).getD i 0 :=
    fun i hi => by have := writeMem_in mem 0 ((T.map UInt8.toNat).take 48) i (by rw [tl]; exact hi); simpa using this
  have bd : ∀ i, i < 48 → writeMem mem 0 ((T.map UInt8.toNat).take 48) i < 256 := fun i hi => by
    rw [rd i hi, MLDSA.KS.Host.getD_take' _ _ _ _ hi, getD_map_toNat]; exact UInt8.toNat_lt _
  unfold cdword
  rw [word_eq_iff _ _ _ _ (fun i hi => bd _ (by omega)) (fun i _ => UInt8.toNat_lt _),
    word_eq_iff _ _ _ _ (fun i hi => bd _ (by omega)) (fun i _ => UInt8.toNat_lt _)]
  have r0 : readMem (writeMem mem 0 ((T.map UInt8.toNat).take 48)) 0 32 = (T.map UInt8.toNat).take 32 := by
    apply (rm_eq_iff _ _ _ _ (by simp [hTl])).mpr
    intro j hj
    rw [Nat.zero_add, rd j (by omega), MLDSA.KS.Host.getD_take' _ _ _ _ (by omega),
      MLDSA.KS.Host.getD_take' _ _ _ _ hj]
  have r16 : readMem (writeMem mem 0 ((T.map UInt8.toNat).take 48)) 16 32 = ((T.map UInt8.toNat).drop 16).take 32 := by
    apply (rm_eq_iff _ _ _ _ (by simp [hTl])).mpr
    intro j hj
    rw [rd _ (by omega), MLDSA.KS.Host.getD_take' _ _ _ _ (by omega), MLDSA.KS.Host.getD_take' _ _ _ _ hj,
      MLDSA.KS.Host.getD_drop']
  rw [r0, r16, eq_comm (a := (T.map UInt8.toNat).take 32), eq_comm (a := ((T.map UInt8.toNat).drop 16).take 32)]
  have hf : ∀ i, i < 48 → (fun a => (cd a).toNat) (38276 + i) = (sig.getD i 0).toNat := fun i hi => by
    show (cd (38276 + i)).toNat = _; rw [SA i (by omega)]
  rw [MLDSA.KS.Host.cmp48 sig hl (T.map UInt8.toNat) (by simp [hTl]) (fun v hv => by
    obtain ⟨b, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _) _ 38276 hf]
  rw [← List.map_take, List.map_map]
  have : (UInt8.ofNat ∘ UInt8.toNat) = id := funext fun b => MLDSA.KS.Host.ofNat_toNat b
  rw [this, List.map_id]


theorem ite_iff {p q : Prop} [Decidable p] [Decidable q] (h : p ↔ q) (a b : Nat) :
    (if p then a else b) = (if q then a else b) := by
  by_cases hq : q
  · rw [if_pos (h.mpr hq), if_pos hq]
  · rw [if_neg (fun hp => hq (h.mp hp)), if_neg hq]

/-- **The tail of the accept path** (pc 2452, after the forward call on the challenge, to RETURN): the six matrix
    calls give the rows of w1 (`evmRow`), the helper gives μ = SHAKE256(tr ‖ 0 ‖ 0 ‖ digest, 64) and
    SHAKE256(μ ‖ w1, 48), and the verifier returns the wallet word of the comparison with c~. -/
theorem tail65 (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (SC : SubCalls65 F hp fw mx L12f.img170)
    (B : List UInt8) (dg sig : Bytes) (hd : dg.length = 32) (hB : B.length = 38112) (hs : sig.length = 3309)
    (hcd : F.toEnv.cd = cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)))
    (hk : KeyBound .l65 B) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (c : Poly) (M : Nat → Nat)
    (A : At2452 F.toEnv.cd Bh Z Bc M) (hZ : ∀ j, j < 5 → ZOk F.toEnv.cd j (Z j))
    (hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0))
    (hR : Rows) (hbit : ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k =
      (hR[r]?.getD (fun _ => false)) k)
    (err : PhaseError) (S buf : List Nat) :
    RunEnd F ⟨2452, 1 :: 0x442 :: 898 :: 132 :: hp :: 258 :: 0x9584 :: 783 :: 128 :: 0xfdb52ce7 :: 0x24ad318 :: S,
        M, 3080⟩ buf
      (.ret (wbytes ((if sig.take 48 = shake256 (shake256 (msgE (decodeBlob .l65 B).tr [] dg) 64 ++
          wE .l65 (decodeBlob .l65 B) (fields .l65 sig) hR c err) 48 then 0x024ad318 else 0xffffffff) * 2^224))) := by
  have hd' : (dg.map UInt8.toNat).length = 32 := by simp [hd]
  have SA : MLDSA.KS.Host.SigAt F.toEnv.cd 38276 sig := by rw [hcd]; exact sigAt_vi B _ hd' hB sig
  let row : Nat → List UInt8 :=
    evmRow .l65 (decodeBlob .l65 B) (responseE .l65 (fields .l65 sig)) (transformE false c) hR err
  have rl : ∀ i, (row i).length = 128 := fun i => by simp [row, evmRow, emitLE]; rfl
  let W := wE .l65 (decodeBlob .l65 B) (fields .l65 sig) hR c err
  have hW : W = (List.range 6).flatMap row := rfl
  have Wl : W.length = 768 := by rw [hW, flat_len row rl]
  have hWg : ∀ i, i < 6 → ∀ t, t < 128 → W.getD (128 * i + t) 0 = (row i).getD t 0 := fun i hi t ht => by
    rw [hW]; exact flat_getD row 0 rl 6 i t hi ht
  have RC := fun (P : Nat → Nat) => row_call F hp fw mx SC B (dg.map UInt8.toNat) sig hd' hB hs hcd hk Bh Z Bc c M P A hZ hC hR hbit err
  let cd := F.toEnv.cd
  -- row 0
  obtain ⟨o0, hc0, hr0⟩ := RC M 0 132 31844 898 (by decide) rfl rfl rfl (fun _ _ _ => rfl)
  have l0 : o0.length = 128 := by
    have := congrArg List.length hr0; rw [List.length_map] at this; exact this.trans (rl 0)
  have r0 := tMx0 F hp hh fw mx C o0 S M 3080 buf (by decide +kernel) hc0
  let P1 := writeMem (rowMem cd M 132 31844 898) (322 + 128 * 0) (o0.take 128)
  have I1 : Inv M W 1 P1 := inv_step cd M W 0 M (inv0 M W) (by decide) _ _ _ o0 (row 0) hr0 (rl 0) (hWg 0 (by decide))
  -- row 1
  obtain ⟨o1, hc1, hr1⟩ := RC P1 1 0x1524 0x8084 930 (by decide) rfl rfl rfl I1.hi
  have l1 : o1.length = 128 := by
    have := congrArg List.length hr1; rw [List.length_map] at this; exact this.trans (rl 1)
  have r1 := tMx1 F hp hh fw mx C mx hp o1 S P1 o0.length o0 hc1
  let P2 := writeMem (rowMem cd P1 0x1524 0x8084 930) (322 + 128 * 1) (o1.take 128)
  have I2 : Inv M W 2 P2 := inv_step cd M W 1 P1 I1 (by decide) _ _ _ o1 (row 1) hr1 (rl 1) (hWg 1 (by decide))
  -- row 2
  obtain ⟨o2, hc2, hr2⟩ := RC P2 2 0x29c4 0x84a4 962 (by decide) rfl rfl rfl I2.hi
  have l2 : o2.length = 128 := by
    have := congrArg List.length hr2; rw [List.length_map] at this; exact this.trans (rl 2)
  have r2 := tMx2 F hp hh fw mx C (wand (if o0.length = 128 then 1 else 0) 1) mx hp o2 S P2 o1.length o1 hc2
  let P3 := writeMem (rowMem cd P2 0x29c4 0x84a4 962) (322 + 128 * 2) (o2.take 128)
  have I3 : Inv M W 3 P3 := inv_step cd M W 2 P2 I2 (by decide) _ _ _ o2 (row 2) hr2 (rl 2) (hWg 2 (by decide))
  -- row 3
  obtain ⟨o3, hc3, hr3⟩ := RC P3 3 0x3e64 0x88c4 994 (by decide) rfl rfl rfl I3.hi
  have l3 : o3.length = 128 := by
    have := congrArg List.length hr3; rw [List.length_map] at this; exact this.trans (rl 3)
  let f1 := wand (if o1.length = 128 then 1 else 0) (wand 1 (wand (if o0.length = 128 then 1 else 0) 1))
  have r3 := tMx3 F hp hh fw mx C f1 mx hp o3 S P3 o2.length o2 hc3
  let P4 := writeMem (rowMem cd P3 0x3e64 0x88c4 994) (322 + 128 * 3) (o3.take 128)
  have I4 : Inv M W 4 P4 := inv_step cd M W 3 P3 I3 (by decide) _ _ _ o3 (row 3) hr3 (rl 3) (hWg 3 (by decide))
  -- row 4
  obtain ⟨o4, hc4, hr4⟩ := RC P4 4 0x5304 0x8ce4 0x402 (by decide) rfl rfl rfl I4.hi
  have l4 : o4.length = 128 := by
    have := congrArg List.length hr4; rw [List.length_map] at this; exact this.trans (rl 4)
  let f2 := wand (if o2.length = 128 then 1 else 0) (wand 1 f1)
  have r4 := tMx4 F hp hh fw mx C f2 mx hp o4 S P4 o3.length o3 hc4
  let P5 := writeMem (rowMem cd P4 0x5304 0x8ce4 0x402) (322 + 128 * 4) (o4.take 128)
  have I5 : Inv M W 5 P5 := inv_step cd M W 4 P4 I4 (by decide) _ _ _ o4 (row 4) hr4 (rl 4) (hWg 4 (by decide))
  -- row 5
  obtain ⟨o5, hc5, hr5⟩ := RC P5 5 0x67a4 0x9104 0x422 (by decide) rfl rfl rfl I5.hi
  have l5 : o5.length = 128 := by
    have := congrArg List.length hr5; rw [List.length_map] at this; exact this.trans (rl 5)
  let f3 := wand (if o3.length = 128 then 1 else 0) (wand 1 f2)
  have r5 := tMx5 F hp hh fw mx C f3 mx hp o5 S P5 o4.length o4 hc5
  let P6 := writeMem (rowMem cd P5 0x67a4 0x9104 0x422) (322 + 128 * 5) (o5.take 128)
  have I6 : Inv M W 6 P6 := inv_step cd M W 5 P5 I5 (by decide) _ _ _ o5 (row 5) hr5 (rl 5) (hWg 5 (by decide))
  -- μ
  let TRB : List Nat := (List.range 64).map fun i => (cd (0x9524 + i)).toNat
  have hw98 : wordAt (writeMem P6 160 TRB) 128 = 98 := by
    rw [wordAt_eq, ← A.len, wordAt_eq]
    apply wordN_congr'
    intro t ht
    rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
    exact I6.lo _ (by omega)
  let msg := msgE (decodeBlob .l65 B).tr [] dg
  have hmi := mu_in B dg sig hd hB cd hcd M P6 A.z224 A.z225 A.dig I6.lo
  have hcm : F.toEnv.call hp (readMem (writeMem P6 160 TRB) 160 (wordAt (writeMem P6 160 TRB) 128)) =
      some ((shake256 msg 136).map UInt8.toNat) := by
    rw [hw98, helper_shake SC helperSpec170_img _ (by rw [rm_length']; decide) (by rw [rm_length']; decide)]
    show some (MLDSA.KS.Host.shakeK _) = _
    rw [hmi, MLDSA.KS.Host.shakeK_shake256]
  let f4 := wand (if o4.length = 128 then 1 else 0) (wand 1 f3)
  have rmu := tMu F hp hh fw mx C f4 hp _ S P6 o5.length o5
    (by simp only [f4, f3, f2, f1, l0, l1, l2, l3, l4, l5, if_true]; decide +kernel) (by rw [hw98]; decide +kernel) hcm
  -- μ ‖ w1
  let T := shake256 (shake256 msg 64 ++ W) 136
  let Pmu := writeMem (writeMem P6 160 TRB) 258 (((shake256 msg 136).map UInt8.toNat).take 64)
  have hfi := fin_in P6 (shake256 msg 136) (shake256 msg 64) W _ rfl (shake256_take _ _ _ (by decide))
    (shake256_length _ _) Wl TRB (by simp [TRB]) (fun x hx => I6.w x hx)
  have hcf : F.toEnv.call hp (readMem Pmu 258 832) = some (T.map UInt8.toNat) := by
    rw [helper_shake SC helperSpec170_img _ (by rw [rm_length']; decide) (by rw [rm_length']; decide), hfi,
      MLDSA.KS.Host.shakeK_shake256]
  have rfin := tFin F hp hh fw mx C hp (T.map UInt8.toNat) S Pmu ((shake256 msg 136).map UInt8.toNat).length
    ((shake256 msg 136).map UInt8.toNat) (by rw [List.length_map, shake256_length]; decide) hcf
  have rend := tEnd F hp hh fw mx C S (writeMem Pmu 0 ((T.map UInt8.toNat).take 48)) (T.map UInt8.toNat).length (T.map UInt8.toNat)
    (by rw [List.length_map, shake256_length]; decide)
  have hiff := cmp_out F.toEnv.cd sig (by omega) SA Pmu T (shake256_length _ _)
  rw [shake256_take _ _ _ (by decide)] at hiff
  rw [MLDSA.KS.Host.rm_mstore, flag_out] at rend
  rw [ite_iff hiff] at rend
  exact run_end (run_trans r0 (run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 (run_trans r5
    (run_trans rmu rfin))))))) rend

end L12h
