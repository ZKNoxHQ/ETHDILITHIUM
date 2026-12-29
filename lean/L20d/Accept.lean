/- SPDX-License-Identifier: MIT
   L20d: the accept path of the context entry of the generic ML-DSA-44 verifier assembled, with the free pointer
   P = 226 + |ctx| + |m| symbolic: `frame_ctx` (0 -> 1969), `chal44s` (1969 -> 2004), `rows44` (2004 -> 2216),
   μ (`mu_std` for transcripts of any length but 800, `Mu800` for 800 bytes), `end_ret` (2419 -> RETURN).

   `Mu800 hp hh fw mx` is the 800-byte transcript path (pc 2216 -> 2419 through `_shake256Prefix64Compact`), a
   closed statement about the bytecode and the installed kernels; L20d/Mu800.lean proves it. -/
import L20d.MemT
import L20d.TailE
import L20d.Spec
import L19b.Early44
set_option autoImplicit false

namespace L20d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Host (SigAt shakeK shakeK_lt shakeK_length)
open L12b (KeyBound)
open L12g (FwdOut65)
open L17a (Frame44 VCode44)
open L17e (SubCalls44)
open L19b (verifyCtxInput)
open L19b.C44 (dS dC dM cdB sigAt_vc)

/-- **The 800-byte transcript path** (pc 2216 -> 2419): on a transcript Tr of exactly 800 bytes at 160 (its first
    64 bytes, tr, copied there by the code from the key at calldata 21316), the rows of w1 at q + 64 = 1024 and the
    free pointer at or beyond q + 832, the run reaches the final comparison with the first 32 bytes of
    SHAKE256(SHAKE256(Tr, 64) ‖ w1) at 0. -/
def Mu800 (hp hh fw mx : Nat) : Prop :=
  ∀ (F : Env3), VCode44 F hp hh fw mx → SubCalls44 F hp fw mx L12f.img170 → (∀ i, F.cdsize ≤ i → F.toEnv.cd i = 0) →
  ∀ (q sg sel : Nat) (S : List Nat) (M4 : Nat → Nat) (o3 : List Nat) (Tr : List UInt8), Tr.length = 800 →
    160 + Tr.length = q → wordAt M4 128 = Tr.length →
    (∀ i, 64 ≤ i → i < Tr.length → M4 (160 + i) = (Tr.getD i 0).toNat) →
    (∀ i, i < 64 → (F.toEnv.cd (21316 + i)).toNat = (Tr.getD i 0).toNat) →
    ∀ W : List UInt8, W.length = 768 → (∀ x, x < 768 → M4 ((q + 64) + x) % 256 = (W.getD x 0).toNat) →
    q + 832 ≤ wordAt M4 64 → wordAt M4 64 + 2^20 < 2^32 →
    ∃ Pm : Nat → Nat, Run F ⟨2216, 1 :: 1 :: 164 :: hp :: q :: sg :: 573 :: 128 :: sel :: S, M4, 192⟩ o3
      ⟨2419, 1 :: sg :: 573 :: sel :: S,
        writeMem Pm 0 (((shake256 (shake256 Tr 64 ++ W) 136).map UInt8.toNat).take 32), 136⟩
      ((shake256 (shake256 Tr 64 ++ W) 136).map UInt8.toNat)

theorem cdB_sig (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : 32 ≤ sig.length) (SA : SigAt cd sg sig) :
    (cdB cd sg 32).map UInt8.ofNat = sig.take 32 := by
  apply List.ext_getElem
  · simp [cdB]; omega
  · intro i h1 h2
    simp only [cdB, List.getElem_map, List.getElem_range, List.getElem_take]
    rw [MLDSA.KS.Host.ofNat_toNat, SA i (by simp [cdB] at h1; omega), List.getD_eq_getElem?_getD,
      List.getElem?_eq_getElem (by simp [cdB] at h1; omega)]
    rfl

theorem getD_msgE (tr ctx msg : Bytes) (htr : tr.length = 64) (i : Nat) :
    (msgE tr ctx msg).getD i 0 =
      if i < 64 then tr.getD i 0 else if i = 64 then 0 else if i = 65 then UInt8.ofNat ctx.length
      else if i < 66 + ctx.length then ctx.getD (i - 66) 0 else msg.getD (i - 66 - ctx.length) 0 := by
  unfold msgE
  simp only [List.getD_eq_getElem?_getD]
  by_cases h1 : i < 64
  · rw [if_pos h1, List.getElem?_append_left (by simp; omega), List.getElem?_append_left (by simp; omega),
      List.getElem?_append_left (by omega)]
  rw [if_neg h1]
  by_cases h2 : i = 64
  · subst h2
    rw [if_pos rfl, List.getElem?_append_left (by simp; omega), List.getElem?_append_left (by simp; omega),
      List.getElem?_append_right (by omega), htr]; rfl
  rw [if_neg h2]
  by_cases h3 : i = 65
  · subst h3
    rw [if_pos rfl, List.getElem?_append_left (by simp; omega), List.getElem?_append_left (by simp; omega),
      List.getElem?_append_right (by omega), htr]; rfl
  rw [if_neg h3]
  by_cases h4 : i < 66 + ctx.length
  · rw [if_pos h4, List.getElem?_append_left (by simp; omega), List.getElem?_append_right (by simp; omega)]
    simp [htr]
  · rw [if_neg h4, List.getElem?_append_right (by simp; omega)]
    simp only [List.length_append, List.length_cons, List.length_nil, htr]
    congr 2
    omega

/-- **The accept path of the context entry** (pc 0 -> RETURN), given the 800-byte transcript path. -/
theorem frame_accept_ctx (F : Env3) (hp hh fw mx : Nat) (B msgB sig ctxB : Bytes)
    (Fr : Frame44 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) (msgB.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctxB.map UInt8.toNat)))
    (SC : SubCalls44 F hp fw mx L12f.img170) (H8 : Mu800 hp hh fw mx)
    (hB : B.length = 21216) (hm : msgB.length < 2^31) (hcl : ctxB.length ≤ 255) (hs : sig.length = 2420)
    (hsh : shape .l44 B = true) (hk : KeyBound .l44 B) (hR : Rows)
    (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hR) (hg : goodN .l44 (fields .l44 sig) = true)
    (y : Nat) (c : Poly)
    (hc : sampleEvm .l44 (signs (shake256 (sig.take 32) (136 * y))) (draws (shake256 (sig.take 32) (136 * y))) = some c)
    (err : PhaseError) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ []
      (.ret (wordBytes (if sig.take 32 = shake256 (shake256 (msgE (decodeBlob .l44 B).tr ctxB msgB) 64 ++
        wE .l44 (decodeBlob .l44 B) (fields .l44 sig) hR c err) 32 then 1 else 0))) := by
  have C := Fr.code
  have HA := L17e.helper170Ans_img SC
  obtain ⟨Bh, Z0, Z1, Z2, Z3, hBl, hBr, hO0, hO1, hO2, hO3, r0⟩ := frame_ctx F hp hh fw mx _ B (msgB.map UInt8.toNat)
    (ctxB.map UInt8.toNat) sig Fr SC HA hB (by simpa using hm) (by simpa using hcl) hs hsh hR hn hg
  have eml : (msgB.map UInt8.toNat).length = msgB.length := List.length_map _
  have ecl : (ctxB.map UInt8.toNat).length = ctxB.length := List.length_map _
  rw [eml, ecl] at r0
  -- names
  obtain ⟨sg, esg⟩ : ∃ v, v = dS (B.map UInt8.toNat) (msgB.map UInt8.toNat) := ⟨_, rfl⟩
  obtain ⟨dc, edc⟩ : ∃ v, v = dC (B.map UInt8.toNat) (msgB.map UInt8.toNat) (sig.map UInt8.toNat) := ⟨_, rfl⟩
  obtain ⟨dm, edm⟩ : ∃ v, v = dM (B.map UInt8.toNat) := ⟨_, rfl⟩
  rw [← esg, ← edc, ← edm] at r0
  rw [← esg] at hO0 hO1 hO2 hO3
  have SA : SigAt F.toEnv.cd sg sig := by rw [Fr.cd, esg]; exact sigAt_vc _ _ sig _
  have cdz : ∀ i, F.cdsize ≤ i → F.toEnv.cd i = 0 := by
    intro i hi
    rw [Fr.cd]
    show UInt8.ofNat ((verifyCtxInput _ _ _ _).getD i 0) = 0
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [← Fr.size]; exact hi)]
    rfl
  obtain ⟨cl, ecl'⟩ : ∃ v, v = ctxB.length := ⟨_, rfl⟩
  obtain ⟨ml, eml'⟩ : ∃ v, v = msgB.length := ⟨_, rfl⟩
  rw [← ecl', ← eml'] at r0
  have hP : 226 + cl + ml < 2^31 + 482 := by omega
  -- the challenge stage
  have hctb : ∀ v ∈ cdB F.toEnv.cd sg 32, v < 256 := fun v hv => by
    unfold cdB at hv; obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _
  have hcts := cdB_sig F.toEnv.cd sg sig (by omega) SA
  obtain ⟨M', r1, hcs, hlow, hf1, hf2⟩ := chal44s C SC cdz ((226 + cl + ml) + 13152) (by omega) (by omega)
    ((226 + cl + ml) + 832) ((226 + cl + ml) + 704) 164 [226 + cl + ml, sg, 573, 128, 0x67874cf]
    (memC4 F.toEnv.cd dc dm cl ml sg Bh Z0 Z1 Z2 Z3) (cdB F.toEnv.cd sg 32) hctb (by simp [cdB])
    (memC4_hi _ _ _ _ _ _ _ _ _ _ _ (by omega)) (memC4_lo _ _ _ _ _ _ _ _ _ _ _)
    (memC4_str _ _ _ _ _ _ _ _ _ _ _) (memC4_f64 _ _ _ _ _ _ _ _ _ _ _ (by omega)) (memC4_f32 _ _ _ _ _ _ _ _ _ _ _)
    (memC4_ct _ _ _ _ _ _ _ _ _ _ _ hO0.1 hO1.1 hO2.1 hO3.1) y c (by rw [hcts]; exact hc)
  -- the memory at 2004
  let Zf : Nat → List Nat := fun j => [Z0, Z1, Z2, Z3].getD j []
  let Bc := L12e.fwdOut fun k => (transformE false c).getD k 0
  have A : At2004 (226 + cl + ml) F.toEnv.cd Bh Zf Bc M' :=
    ⟨fun x hx => by
      rw [hlow _ (by omega) (by omega)]; exact memC4_hint _ _ _ _ _ _ _ _ _ _ _ hBl x hx,
     fun j x hj hx => by
      rw [hlow _ (by omega) (by omega)]; exact memC4_z _ _ _ _ _ _ _ _ _ _ _ hO0.1 hO1.1 hO2.1 hO3.1 j x hj hx,
     hcs⟩
  have hZ : ∀ j, j < 4 → ZOkS F.toEnv.cd sg j (Zf j) := by
    intro j hj
    rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 by omega) with e | e | e | e <;> subst e
    · exact hO0
    · exact hO1
    · exact hO2
    · exact hO3
  obtain ⟨M4, o3, r2, I4⟩ := rows44 F hp hh fw mx C _ SC (226 + cl + ml) (by omega) B (msgB.map UInt8.toNat)
    (ctxB.map UInt8.toNat) sig hB hs Fr.cd sg SA hk Bh Zf Bc c M' A hZ (L12h.fwdOut65_ntt c) hR hBr err 0x67874cf []
    Bc
  -- the transcript
  let tr := (decodeBlob .l44 B).tr
  have htrl : tr.length = 64 := by show (B.drop 21152).length = 64; rw [List.length_drop]; omega
  let Tr := msgE tr ctxB msgB
  have hTrl : Tr.length = 66 + cl + ml := by
    simp only [Tr, msgE, List.length_append, List.length_cons, List.length_nil, htrl]; omega
  have m4 : ∀ a, 96 ≤ a → a < 226 + cl + ml + 64 → M4 a = memC4 F.toEnv.cd dc dm cl ml sg Bh Z0 Z1 Z2 Z3 a :=
    fun a h1 h2 => by rw [I4.lo a h2, hlow a h1 (by omega)]
  have hw : wordAt M4 128 = Tr.length := by
    rw [hTrl, Rec.wordAt_congr _ _ 128 (fun j hj => m4 _ (by omega) (by omega)),
      memC4_len _ _ _ _ _ _ _ _ _ _ _ (by omega)]
    omega
  have hTr : ∀ i, 64 ≤ i → i < Tr.length → M4 (160 + i) = (Tr.getD i 0).toNat := by
    intro i h1 h2
    rw [hTrl] at h2
    rw [m4 _ (by omega) (by omega), getD_msgE tr ctxB msgB htrl i, if_neg (by omega)]
    by_cases e64 : i = 64
    · subst e64; rw [if_pos rfl, memC4_224 _ _ _ _ _ _ _ _ _ _ _ (by omega)]; rfl
    rw [if_neg e64]
    by_cases e65 : i = 65
    · subst e65
      rw [if_pos rfl, memC4_225 _ _ _ _ _ _ _ _ _ _ _ (by omega), ← ecl', L12h.toNat_ofNat_mod,
        Nat.mod_eq_of_lt (by omega)]
    rw [if_neg e65]
    by_cases ec : i < 66 + ctxB.length
    · rw [if_pos ec, show 160 + i = 226 + (i - 66) by omega,
        memC4_ctx _ _ _ _ _ _ _ _ _ _ _ (i - 66) (by omega), edc, Fr.cd]
      exact L19b.vc_ctx _ _ _ ctxB (i - 66) (by omega)
    · rw [if_neg ec, show 160 + i = (226 + cl) + (i - 66 - ctxB.length) by omega,
        memC4_msg _ _ _ _ _ _ _ _ _ _ _ (i - 66 - ctxB.length) (by omega), edm, Fr.cd]
      exact L19b.vc_msg _ msgB _ _ (i - 66 - ctxB.length) (by omega)
  have htr : ∀ i, i < 64 → (F.toEnv.cd (21316 + i)).toNat = (Tr.getD i 0).toNat := by
    intro i hi
    rw [getD_msgE tr ctxB msgB htrl i, if_pos hi, Fr.cd, show 21316 + i = 164 + (21152 + i) by omega,
      L19b.vc_blob B _ _ _ (21152 + i) (by omega)]
    show _ = ((B.drop 21152).getD i 0).toNat
    rw [MLDSA.KS.Host.getD_drop']
  have htl : 160 + Tr.length = 226 + cl + ml := by omega
  let W := wE .l44 (decodeBlob .l44 B) (fields .l44 sig) hR c err
  have hWl : W.length = 768 := by
    show ((List.range 4).flatMap _).length = 768
    rw [L17e.flat_len _ 192 (fun i => by simp [evmRow, emitLE]; rfl)]
  have hW : ∀ x, x < 768 → M4 ((226 + cl + ml + 64) + x) % 256 = (W.getD x 0).toNat := fun x hx => I4.w x hx
  have h64a : wordAt M4 64 = wordAt M' 64 := Rec.wordAt_congr _ _ 64 (fun j hj => I4.lo _ (by omega))
  -- μ, then the comparison
  have hmu : ∃ Pm : Nat → Nat, Run F ⟨2216, 1 :: 1 :: 164 :: hp :: (226 + cl + ml) :: sg :: 573 :: 128 :: 0x67874cf :: [],
      M4, 192⟩ o3 ⟨2419, 1 :: sg :: 573 :: 0x67874cf :: [],
        writeMem Pm 0 (((shake256 (shake256 Tr 64 ++ W) 136).map UInt8.toNat).take 32), 136⟩
      ((shake256 (shake256 Tr 64 ++ W) 136).map UInt8.toNat) := by
    by_cases h8 : Tr.length = 800
    · exact H8 F C SC cdz (226 + cl + ml) sg 0x67874cf [] M4 o3 Tr h8 htl hw hTr htr W hWl hW (by omega) (by omega)
    · exact mu_std F hp hh fw mx C SC (226 + cl + ml) sg 0x67874cf (by omega) [] M4 o3 Tr htl (by omega) h8 hw hTr
        htr W hWl hW
  obtain ⟨Pm, r3⟩ := hmu
  have rend := end_ret F hp hh fw mx C sg 0x67874cf [] (writeMem Pm 0
    (((shake256 (shake256 Tr 64 ++ W) 136).map UInt8.toNat).take 32))
    ((shake256 (shake256 Tr 64 ++ W) 136).map UInt8.toNat)
  have hiff := cmp_outS F.toEnv.cd sig (by omega) sg SA Pm (shake256 (shake256 Tr 64 ++ W) 136)
    (shake256_length _ _)
  rw [shake256_take _ _ _ (by decide)] at hiff
  rw [L12h.ite_iff hiff] at rend
  exact run_end (run_trans r0 (run_trans r1 (run_trans r2 r3))) rend

end L20d
