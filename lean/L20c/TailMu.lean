/- SPDX-License-Identifier: MIT
   L20c: the end of the accept path of the context entry (pc 2747 -> RETURN) with the free pointer bs symbolic,
   when the transcript tr ‖ 0 ‖ |ctx| ‖ ctx ‖ m is not 800 bytes long (the 800-byte sponge is L20c/Mu800).

   * `mu_inP`: the L = 66 + |ctx| + |m| bytes at 160 that the helper reads are `msgE tr ctx m`.
   * `fin_inP`: the 832 bytes at bs are μ ‖ w1.
   * `endCmp`: from pc 2950 (first 48 bytes of SHAKE256(μ ‖ w1) at 0), the comparison with c~ at the signature's
     offset sg and the context entry's ending (pc 573: ISZERO ISZERO, the ABI word of the bool).
   * `tailMuP`: pc 2747 -> RETURN, with the word of the verdict of FIPS 204 Alg. 3. -/
import L20c.TailRows
import L19b.Code65

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g L12h

/-- The verdict word of the context entry: two ISZERO of the comparison flag. -/
theorem flag_ctx (A B C D : Nat) :
    (if (if (if wor (wxor A B) (wxor C D) = 0 then 1 else 0) = 0 then 1 else 0) = 0 then 1 else 0) =
      (if A = B ∧ C = D then 1 else 0) := by
  by_cases h : A = B ∧ C = D
  · obtain ⟨rfl, rfl⟩ := h
    have e1 : wor (wxor A A) (wxor C C) = 0 := by simp [wor, wxor]
    rw [if_pos e1, if_pos (⟨rfl, rfl⟩ : A = A ∧ C = C)]; decide
  · have hw : wor (wxor A B) (wxor C D) ≠ 0 := by
      intro hz
      obtain ⟨h1, h2⟩ := lor_eq_zero _ _ hz
      exact h ⟨xor_eq_zero' _ _ h1, xor_eq_zero' _ _ h2⟩
    rw [if_neg hw, if_neg h]; decide

/-- **The ending of the context entry** (pc 2977 `JUMP` to 573: ISZERO ISZERO PUSH0 MSTORE, RETURN of the word). -/
theorem ctxEnd (E : Env3) (hp hh fw mx : Nat) (C : VCode65 E hp hh fw mx) (f : Nat) (S : List Nat)
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) :
    RunEnd E ⟨2977, 573 :: f :: S, mem, rds⟩ buf
      (.ret (readMem (mstore mem 0 (if (if f = 0 then 1 else 0) = 0 then 1 else 0)) 0 32)) := by
  have s := run_jump E 2977 573 (f :: S) mem rds buf (C.byte 2977 86 (by decide +kernel)) (C.jd 573 (by decide))
  replace s := run_trans s (run_jumpdest E 573 574 rfl _ _ _ _ (C.byte 573 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 574 L19b.C65.s574 7 L19b.C65.k574 581 rfl _ _ _ _ _ _ (L19b.C65.r574 E _ _ _))
  exact run_end s (end_return E 581 _ _ _ _ _ _ (C.byte 581 243 (by decide +kernel)))

/-- The comparison with c~ at a signature offset sg. -/
theorem cmp_outP (cd : Nat → UInt8) (sig : Bytes) (hl : 48 ≤ sig.length) (sg : Nat)
    (SA : MLDSA.KS.Host.SigAt cd sg sig) (mem : Nat → Nat) (T : List UInt8) (hTl : T.length = 136) :
    (wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 48)) 0 = cdword cd sg ∧
      wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 48)) 16 = cdword cd (sg + 16)) ↔ sig.take 48 = T.take 48 := by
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
  have hf : ∀ i, i < 48 → (fun a => (cd a).toNat) (sg + i) = (sig.getD i 0).toNat := fun i hi => by
    show (cd (sg + i)).toNat = _; rw [SA i (by omega)]
  rw [MLDSA.KS.Host.cmp48 sig hl (T.map UInt8.toNat) (by simp [hTl]) (fun v hv => by
    obtain ⟨b, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _) _ sg hf]
  rw [← List.map_take, List.map_map]
  have : (UInt8.ofNat ∘ UInt8.toNat) = id := funext fun b => MLDSA.KS.Host.ofNat_toNat b
  rw [this, List.map_id]

/-- **From pc 2950 to RETURN**: the comparison of the helper's 48 bytes with c~ and the verdict word. -/
theorem endCmp (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (sig : Bytes) (hs : sig.length = 3309)
    (sg : Nat) (hsg : sg < 2^64) (SA : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig) (T : List UInt8) (hTl : T.length = 136)
    (mem : Nat → Nat) (S : List Nat) :
    RunEnd F ⟨2950, 1 :: sg :: 573 :: S, writeMem mem 0 ((T.map UInt8.toNat).take 48), (T.map UInt8.toNat).length⟩
      (T.map UInt8.toNat) (.ret (wordBytes (if sig.take 48 = T.take 48 then 1 else 0))) := by
  have r := tCmp F hp hh fw mx C sg 573 S (writeMem mem 0 ((T.map UInt8.toNat).take 48)) (T.map UInt8.toNat).length (T.map UInt8.toNat)
    (by rw [List.length_map, hTl]; decide)
  have e := ctxEnd F hp hh fw mx C (if wor (wxor (wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 48)) 0)
    (cdword F.toEnv.cd sg)) (wxor (wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 48)) 16)
      (cdword F.toEnv.cd (wadd sg 16))) = 0 then 1 else 0) S (writeMem mem 0 ((T.map UInt8.toNat).take 48))
    (T.map UInt8.toNat).length (T.map UInt8.toNat)
  rw [flag_ctx, show wadd sg 16 = sg + 16 by dw, ite_iff (cmp_outP F.toEnv.cd sig (by omega) sg SA _ T hTl),
    MLDSA.KS.Host.rm_mstore] at e
  rw [show wadd sg 16 = sg + 16 by dw] at r
  exact run_end r e

/-- The L bytes at 160 read by the μ call: tr (copied from the key) ‖ 0 ‖ |ctx| ‖ ctx ‖ m. -/
theorem mu_inP (N : Nat → Nat) (TRB : List Nat) (tr ctx msg : Bytes) (htr : tr.length = 64) (hTl : TRB.length = 64)
    (hT : ∀ i, i < 64 → TRB.getD i 0 = (tr.getD i 0).toNat)
    (hX : ∀ j, j < 2 + ctx.length + msg.length →
      N (224 + j) % 256 = ((([0, UInt8.ofNat ctx.length] ++ ctx) ++ msg).getD j 0).toNat) :
    (readMem (writeMem N 160 TRB) 160 (66 + ctx.length + msg.length)).map (· % 256) =
      (msgE tr ctx msg).map UInt8.toNat := by
  have hm : msgE tr ctx msg = tr ++ (([0, UInt8.ofNat ctx.length] ++ ctx) ++ msg) := by
    simp only [msgE, List.append_assoc, List.cons_append, List.nil_append]
  rw [hm]
  have e : (readMem (writeMem N 160 TRB) 160 (66 + ctx.length + msg.length)).map (· % 256) =
      readMem (fun a => writeMem N 160 TRB a % 256) 160 (66 + ctx.length + msg.length) := by
    simp only [readMem, List.map_map]; rfl
  rw [e]
  apply (rm_eq_iff _ _ _ _ (by simp [htr]; omega)).mpr
  intro j hj
  rw [getD_map_toNat]
  by_cases h1 : j < 64
  · rw [writeMem_in _ _ _ _ (by rw [hTl]; exact h1), hT j h1, List.getD_eq_getElem?_getD (l := tr ++ _),
      List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD, Nat.mod_eq_of_lt (UInt8.toNat_lt _)]
  · rw [writeMem_out _ _ _ _ (Or.inr (by rw [hTl]; omega)), List.getD_eq_getElem?_getD (l := tr ++ _),
      List.getElem?_append_right (by omega), htr, ← List.getD_eq_getElem?_getD,
      show 160 + j = 224 + (j - 64) by omega]
    exact hX _ (by omega)

/-- The 832 bytes read by the final helper call are μ ‖ w1 (P-generic `L12h.fin_in`). -/
theorem fin_inP (P : Nat → Nat) (bs : Nat) (T mu W : List UInt8) (om : List Nat) (hom : om = T.map UInt8.toNat)
    (hT : T.take 64 = mu) (hTl : T.length = 136) (hWl : W.length = 768)
    (hw : ∀ x, x < 768 → P (bs + 64 + x) % 256 = (W.getD x 0).toNat) :
    (readMem (writeMem P bs (om.take 64)) bs 832).map (· % 256) = (mu ++ W).map UInt8.toNat := by
  have ml : mu.length = 64 := by rw [← hT, List.length_take]; omega
  have ol : (om.take 64).length = 64 := by rw [List.length_take, hom, List.length_map]; omega
  have e : (readMem (writeMem P bs (om.take 64)) bs 832).map (· % 256) =
      readMem (fun a => writeMem P bs (om.take 64) a % 256) bs 832 := by
    simp only [readMem, List.map_map]; rfl
  rw [e]
  apply (rm_eq_iff _ _ _ _ (by simp [ml, hWl])).mpr
  intro j hj
  rw [getD_map_toNat]
  by_cases h1 : j < 64
  · rw [writeMem_in _ _ _ _ (by rw [ol]; exact h1), MLDSA.KS.Host.getD_take' _ _ _ _ h1, hom, getD_map_toNat,
      Nat.mod_eq_of_lt (UInt8.toNat_lt _), List.getD_eq_getElem?_getD (l := mu ++ W),
      List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD, ← hT, MLDSA.KS.Host.getD_take' _ _ _ _ h1]
  · rw [writeMem_out _ _ _ _ (Or.inr (by rw [ol]; omega)),
      List.getD_eq_getElem?_getD (l := mu ++ W), List.getElem?_append_right (by omega), ml,
      ← List.getD_eq_getElem?_getD, show bs + j = bs + 64 + (j - 64) by omega]
    exact hw _ (by omega)

/-- tr in the calldata, from the key's bytes at kb. -/
theorem trB (cd : Nat → UInt8) (B : List UInt8) (hB : B.length = 38112) (kb : Nat)
    (hblob : ∀ k, k < 38112 → (cd (kb + k)).toNat = (B.getD k 0).toNat) (i : Nat) (hi : i < 64) :
    ((List.range 64).map fun i => (cd (kb + 38048 + i)).toNat).getD i 0 = ((decodeBlob .l65 B).tr.getD i 0).toNat := by
  rw [MLDSA.KS.Host.getD_range_map 64 _ i hi, show kb + 38048 + i = kb + (38048 + i) by omega, hblob _ (by omega), tr65,
    MLDSA.KS.Host.getD_drop']

/-- **pc 2747 -> RETURN when the transcript is not 800 bytes long**: μ = SHAKE256(tr ‖ 0 ‖ |ctx| ‖ ctx ‖ m, 64)
    by the helper, SHAKE256(μ ‖ w1, 48) by the helper, the comparison with c~, the verdict word. -/
theorem tailMuP (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (SC : SubCalls65 F hp fw mx L12f.img170)
    (B : List UInt8) (sig ctx msg : Bytes) (hB : B.length = 38112) (hs : sig.length = 3309)
    (kb sg : Nat) (hkb : kb < 2^32) (hsg : sg < 2^64)
    (hblob : ∀ k, k < 38112 → (F.toEnv.cd (kb + k)).toNat = (B.getD k 0).toNat)
    (SA : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig) (bs : Nat) (hbs : bs = 226 + ctx.length + msg.length)
    (hbs2 : bs < 3 * 2^30) (hL : 66 + ctx.length + msg.length ≠ 800) (W : List UInt8) (hWl : W.length = 768)
    (M N : Nat → Nat) (I : InvP M W bs 6 N) (hlen : wordAt M 128 = 66 + ctx.length + msg.length)
    (hX : ∀ j, j < 2 + ctx.length + msg.length →
      M (224 + j) % 256 = ((([0, UInt8.ofNat ctx.length] ++ ctx) ++ msg).getD j 0).toNat)
    (fl : Nat) (o : List Nat) (hfl : (if (wand (if o.length = 128 then 1 else 0) (wand 1 fl)) = 0 then 1 else 0) = 0)
    (S : List Nat) :
    RunEnd F ⟨2747, 1 :: fl :: kb :: hp :: bs :: sg :: 573 :: 128 :: S, N, o.length⟩ o
      (.ret (wordBytes (if sig.take 48 = shake256 (shake256 (msgE (decodeBlob .l65 B).tr ctx msg) 64 ++ W) 48
        then 1 else 0))) := by
  let TRB : List Nat := (List.range 64).map fun i => (F.toEnv.cd (kb + 38048 + i)).toNat
  have hTRl : TRB.length = 64 := by simp [TRB]
  have trl : (decodeBlob .l65 B).tr.length = 64 := by rw [tr65, List.length_drop]; omega
  have k1 : wadd kb 0x94a0 = kb + 38048 := by dw
  have h160 : wadd 128 32 = 160 := by decide
  have hw : wordAt (writeMem N 160 TRB) 128 = 66 + ctx.length + msg.length := by
    rw [wordAt_eq, ← hlen, wordAt_eq]
    apply wordN_congr'
    intro t ht
    rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
    exact I.lo _ (by omega)
  let msg' := msgE (decodeBlob .l65 B).tr ctx msg
  have hmi := mu_inP N TRB (decodeBlob .l65 B).tr ctx msg trl hTRl (trB F.toEnv.cd B hB kb hblob)
    (fun j hj => by rw [I.lo _ (by omega)]; exact hX j hj)
  have hcm : F.toEnv.call hp (readMem (writeMem N 160 TRB) 160 (wordAt (writeMem N 160 TRB) 128)) =
      some ((shake256 msg' 136).map UInt8.toNat) := by
    rw [hw, helper_shake SC helperSpec170_img _ (by rw [rm_length']; omega) (by rw [rm_length']; exact hL)]
    show some (MLDSA.KS.Host.shakeK _) = _
    rw [hmi, MLDSA.KS.Host.shakeK_shake256]
  have rmu := tMu F hp hh fw mx C fl kb hp bs sg 573 128 S N o.length o _ hfl
    (by rw [h160, k1, hw]; unfold wsub MLDSA.KS.W; omega) (by rw [h160, k1]; exact hcm)
  rw [h160, k1] at rmu
  let T := shake256 (shake256 msg' 64 ++ W) 136
  let Pmu := writeMem (writeMem N 160 TRB) bs (((shake256 msg' 136).map UInt8.toNat).take 64)
  have hfi := fin_inP (writeMem N 160 TRB) bs (shake256 msg' 136) (shake256 msg' 64) W _ rfl
    (shake256_take _ _ _ (by decide)) (shake256_length _ _) hWl
    (fun x hx => by rw [writeMem_out _ _ _ _ (Or.inr (by rw [hTRl]; omega))]; exact I.w x hx)
  have hcf : F.toEnv.call hp (readMem Pmu bs 832) = some (T.map UInt8.toNat) := by
    rw [helper_shake SC helperSpec170_img _ (by rw [rm_length']; decide) (by rw [rm_length']; decide), hfi,
      MLDSA.KS.Host.shakeK_shake256]
  have rfin := tFin F hp hh fw mx C bs hp sg 573 S Pmu ((shake256 msg' 136).map UInt8.toNat).length
    ((shake256 msg' 136).map UInt8.toNat) (T.map UInt8.toNat)
    (by rw [List.length_map, shake256_length]; decide) hcf
  have hend := endCmp F hp hh fw mx C sig hs sg hsg SA T (shake256_length _ _) Pmu S
  rw [shake256_take _ _ _ (by decide)] at hend
  exact run_end (run_trans rmu rfin) hend

end L20c
