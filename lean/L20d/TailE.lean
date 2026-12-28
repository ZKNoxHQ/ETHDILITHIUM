/- SPDX-License-Identifier: MIT
   L20d: the end of the tail of the context entry for any free pointer q: μ on a transcript of any length but 800
   (`mu_std`, pc 2216 -> 2419: the helper hashes the transcript, then μ ‖ w1), the comparison (`cmp_outS`) and the
   return of the ABI bool (`end_ret`, pc 2419 -> RETURN at 581). -/
import L20d.Rows
import L19b.Spec
set_option autoImplicit false

namespace L20d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire
open L12h (getD_map_toNat word_eq_iff)
open L17a (VCode44)
open MLDSA.KS.Q (cdOfL rm_eq_iff wordBytes)
open L17e (SubCalls44 helper_shake)
open L20d.J (wa)

/-- The final comparison: the word at 0 against c~ at sg. -/
theorem cmp_outS (cd : Nat → UInt8) (sig : Bytes) (hl : 32 ≤ sig.length) (sg : Nat)
    (SA : MLDSA.KS.Host.SigAt cd sg sig) (mem : Nat → Nat) (T : List UInt8) (hTl : T.length = 136) :
    wordAt (writeMem mem 0 ((T.map UInt8.toNat).take 32)) 0 = cdword cd sg ↔ sig.take 32 = T.take 32 := by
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
  have hf : ∀ i, i < 32 → (fun a => (cd a).toNat) (sg + i) = (sig.getD i 0).toNat := fun i hi => by
    show (cd (sg + i)).toNat = _; rw [SA i (by omega)]
  rw [MLDSA.KS.H44.cmp32 sig hl (T.map UInt8.toNat) (by simp [hTl]) (fun v hv => by
    obtain ⟨b, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _) _ sg hf]
  rw [← List.map_take, List.map_map]
  have : (UInt8.ofNat ∘ UInt8.toNat) = id := funext fun b => MLDSA.KS.Host.ofNat_toNat b
  rw [this, List.map_id]


/-- **The return of the ABI bool** of the comparison of the word at 0 with c~ at sg. -/
theorem end_ret (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (sg sel : Nat) (S : List Nat)
    (mem : Nat → Nat) (buf : List Nat) :
    RunEnd F ⟨2419, 1 :: sg :: 573 :: sel :: S, mem, 136⟩ buf
      (.ret (wordBytes (if wordAt mem 0 = cdword F.toEnv.cd sg then 1 else 0))) := by
  have r := L20d.T.cEnd F hp hh fw mx C 1 sg sel S mem 136 buf (by decide)
  have e : readMem (mstore mem 0 (if (if (if wordAt mem 0 = cdword F.toEnv.cd sg then 1 else 0) = 0 then 1 else 0)
      = 0 then 1 else 0)) 0 32 = wordBytes (if wordAt mem 0 = cdword F.toEnv.cd sg then 1 else 0) := by
    rw [MLDSA.KS.Host.rm_mstore]
    by_cases h : wordAt mem 0 = cdword F.toEnv.cd sg <;> simp [h]
  rw [← e]
  exact run_end r (end_return F 581 0 32 (sel :: S) _ _ _ (C.byte 581 243 (by decide +kernel)))

/-- The transcript read by the μ call. -/
theorem mu_inS (Tr : List UInt8) (TRB : List Nat) (hTRB : TRB.length = 64)
    (hTR : ∀ i, i < 64 → TRB.getD i 0 = (Tr.getD i 0).toNat) (M : Nat → Nat) (h64 : 64 ≤ Tr.length)
    (hM : ∀ i, 64 ≤ i → i < Tr.length → M (160 + i) = (Tr.getD i 0).toNat) :
    readMem (writeMem M 160 TRB) 160 Tr.length = Tr.map UInt8.toNat := by
  apply (rm_eq_iff _ _ _ _ (by simp)).mpr
  intro j hj
  rw [getD_map_toNat]
  by_cases h1 : j < 64
  · rw [writeMem_in _ _ _ _ (by rw [hTRB]; exact h1), hTR j h1]
  · rw [writeMem_out _ _ _ _ (Or.inr (by rw [hTRB]; omega)), hM j (by omega) hj]

/-- The input of the final hash: μ at q, the rows of w1 at q + 64. -/
theorem fin_inG (q : Nat) (Pm : Nat → Nat) (mu W : List UInt8) (ml : mu.length = 64) (hWl : W.length = 768)
    (hmu : ∀ j, j < 64 → Pm (q + j) = (mu.getD j 0).toNat)
    (hw : ∀ x, x < 768 → Pm ((q + 64) + x) % 256 = (W.getD x 0).toNat) :
    (readMem Pm q 832).map (· % 256) = (mu ++ W).map UInt8.toNat := by
  have e : (readMem Pm q 832).map (· % 256) = readMem (fun a => Pm a % 256) q 832 := by
    simp only [readMem, List.map_map]; rfl
  rw [e]
  apply (rm_eq_iff _ _ _ _ (by simp [ml, hWl])).mpr
  intro j hj
  rw [getD_map_toNat]
  by_cases h1 : j < 64
  · show Pm (q + j) % 256 = _
    rw [hmu j h1, Nat.mod_eq_of_lt (UInt8.toNat_lt _), List.getD_eq_getElem?_getD (l := mu ++ W),
      List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD]
  · show Pm (q + j) % 256 = _
    rw [List.getD_eq_getElem?_getD (l := mu ++ W), List.getElem?_append_right (by omega), ml,
      ← List.getD_eq_getElem?_getD, show q + j = (q + 64) + (j - 64) by omega]
    exact hw _ (by omega)

theorem wsub_ne (a : Nat) (ha : a < 2^256) (h : a ≠ 800) : wsub a 800 ≠ 0 := by
  unfold wsub W
  omega

/-- **μ on a transcript of any length but 800** (pc 2216 -> 2419): the helper on the transcript Tr (its first 64
    bytes, tr, copied from the key at calldata 21316), μ = its first 64 bytes at q, then the helper on μ ‖ w1 and
    its first 32 bytes at 0. -/
theorem mu_std (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (SC : SubCalls44 F hp fw mx L12f.img170)
    (q sg sel : Nat) (hq : q + 2^20 < 2^32) (S : List Nat) (M4 : Nat → Nat) (o3 : List Nat)
    (Tr : List UInt8) (htl : 160 + Tr.length = q) (h64 : 64 ≤ Tr.length) (h800 : Tr.length ≠ 800)
    (hw : wordAt M4 128 = Tr.length)
    (hTr : ∀ i, 64 ≤ i → i < Tr.length → M4 (160 + i) = (Tr.getD i 0).toNat)
    (htr : ∀ i, i < 64 → (F.toEnv.cd (21316 + i)).toNat = (Tr.getD i 0).toNat)
    (W : List UInt8) (hWl : W.length = 768) (hW : ∀ x, x < 768 → M4 ((q + 64) + x) % 256 = (W.getD x 0).toNat) :
    ∃ Pm : Nat → Nat, Run F ⟨2216, 1 :: 1 :: 164 :: hp :: q :: sg :: 573 :: 128 :: sel :: S, M4, 192⟩ o3
      ⟨2419, 1 :: sg :: 573 :: sel :: S,
        writeMem Pm 0 (((shake256 (shake256 Tr 64 ++ W) 136).map UInt8.toNat).take 32), 136⟩
      ((shake256 (shake256 Tr 64 ++ W) 136).map UInt8.toNat) := by
  let TRB : List Nat := (List.range 64).map fun i => (F.toEnv.cd (21316 + i)).toNat
  have hTRB : TRB.length = 64 := by simp [TRB]
  have k1 : wadd 128 32 = 160 := by decide
  have k2 : wadd 164 0x52a0 = 21316 := by decide
  have hw' : wordAt (writeMem M4 160 TRB) 128 = Tr.length := by
    rw [wordAt_eq, ← hw, wordAt_eq]
    apply L12h.wordN_congr'
    intro t ht
    rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
  have hmi := mu_inS Tr TRB hTRB (fun i hi => by
    simp only [TRB]; rw [MLDSA.KS.Host.getD_range_map 64 _ i hi]; exact htr i hi) M4 h64 hTr
  have hrb : ∀ v ∈ Tr.map UInt8.toNat, v < 256 := fun v hv => by
    obtain ⟨b, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _
  have hmod : (Tr.map UInt8.toNat).map (· % 256) = Tr.map UInt8.toNat :=
    (List.map_congr_left (fun v hv => Nat.mod_eq_of_lt (hrb v hv))).trans (List.map_id _)
  have hcm : F.toEnv.call hp (readMem (writeMem M4 160 TRB) 160 (wordAt (writeMem M4 160 TRB) 128)) =
      some ((shake256 Tr 136).map UInt8.toNat) := by
    rw [hw', helper_shake SC L12h.helperSpec170_img _ (by rw [hmi, List.length_map]; omega)
      (by rw [hmi, List.length_map]; exact h800), hmi, hmod, MLDSA.KS.Host.shakeK_shake256]
  have rmu := L20d.T.cMu F hp hh fw mx C 1 1 hp q sg sel S M4 192 o3 ((shake256 Tr 136).map UInt8.toNat)
    (by decide) (by rw [k1, k2, hw']; exact wsub_ne _ (by omega) h800) (by rw [k1, k2]; exact hcm)
  rw [k1, k2] at rmu
  have ol : ((shake256 Tr 136).map UInt8.toNat).length = 136 := by rw [List.length_map, shake256_length]
  rw [ol] at rmu
  let Pmu := writeMem (writeMem M4 160 TRB) q (((shake256 Tr 136).map UInt8.toNat).take 64)
  let T := shake256 (shake256 Tr 64 ++ W) 136
  have ml : (shake256 Tr 64).length = 64 := shake256_length _ _
  have hfi := fin_inG q Pmu (shake256 Tr 64) W ml hWl (fun j hj => by
      show writeMem _ q _ (q + j) = _
      rw [writeMem_in _ _ _ _ (by simp [shake256_length]; omega), MLDSA.KS.Host.getD_take' _ _ _ _ hj, getD_map_toNat,
        ← shake256_take Tr 64 136 (by decide), MLDSA.KS.Host.getD_take' _ _ _ _ hj])
    (fun x hx => by
      show writeMem _ q _ ((q + 64) + x) % 256 = _
      rw [writeMem_out _ _ _ _ (Or.inr (by simp [shake256_length])), writeMem_out _ _ _ _ (Or.inr (by rw [hTRB]; omega))]
      exact hW x hx)
  have hrb2 : ∀ v ∈ (shake256 Tr 64 ++ W).map UInt8.toNat, v < 256 := fun v hv => by
    obtain ⟨b, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _
  have hcf : F.toEnv.call hp (readMem Pmu q 832) = some (T.map UInt8.toNat) := by
    rw [helper_shake SC L12h.helperSpec170_img _ (by rw [L12h.rm_length']; decide) (by rw [L12h.rm_length']; decide), hfi, MLDSA.KS.Host.shakeK_shake256]
  have rfin := L20d.T.cFin F hp hh fw mx C 1 q hp sg sel S Pmu 136 ((shake256 Tr 136).map UInt8.toNat)
    (T.map UInt8.toNat) (by decide) hcf
  have tl : (T.map UInt8.toNat).length = 136 := by rw [List.length_map, shake256_length]
  rw [tl] at rfin
  exact ⟨Pmu, run_trans rmu rfin⟩

end L20d
