/- SPDX-License-Identifier: MIT
   L20c: the accepting run of a frame of the context entry `verify(bytes,bytes,bytes,bytes)` of the generic
   ML-DSA-65 verifier, from pc 0 to RETURN, with the free pointer P = 226 + |ctx| + |m| symbolic.

   pc 0 -> 2223: L19b's `to_hint4`, `hint_to_z14`, `z_step4_1..3`, `z_step54` (the hint call and the five forward
   calls on z); 2223 -> 2417: L19b's `cDec` (the helper call on c~); 2417 -> 2452: `chalP` (the challenge stage with
   its refills); 2452 -> 2747: `rows65P` (the six matrix rows); 2747 -> RETURN: `tailMuP` (transcript ≠ 800 bytes)
   or `tail800P` (exactly 800 bytes).

   * `frame_acceptC`: the run, with the verdict word of FIPS 204 Alg. 3 on SampleInBall's c. -/
import L20c.Mu800
import L20c.CtxMem
import L20c.Chal

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g
open L19b L19b.C65 L12h

/-- The 48 bytes of c~ read by the helper are the first 48 bytes of the signature. -/
theorem cdB_sig (cd : Nat → UInt8) (sg : Nat) (sig : Bytes) (hl : 48 ≤ sig.length) (SA : MLDSA.KS.Host.SigAt cd sg sig) :
    (cdB cd sg 48).map UInt8.ofNat = sig.take 48 := by
  apply List.ext_getElem
  · simp [cdB]; omega
  · intro i h1 h2
    simp only [cdB, List.getElem_map, List.getElem_range, List.getElem_take]
    rw [MLDSA.KS.Host.ofNat_toNat, SA i (by simp [cdB] at h1; omega), List.getD_eq_getElem?_getD,
      List.getElem?_eq_getElem (by simp [cdB] at h1; omega)]
    rfl

/-- The 48 bytes read by the helper call at pc 2416. -/
theorem ct2416 (cd : Nat → UInt8) (dC dM cl ml sg : Nat) (Bh Z0 Z1 Z2 Z3 Z4 : List Nat) :
    readMem (mstore (mstore (memZ5 cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4) 64 (226 + cl + ml + 25664))
      (226 + cl + ml + 16232) 48) (226 + cl + ml + 16264) 48 = cdB cd sg 48 := by
  unfold readMem cdB
  apply List.map_congr_left
  intro t ht
  rw [List.mem_range] at ht
  rw [MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
    MLDSA.KS.Rec.mstore_out _ _ _ _ (Or.inr (by omega)),
    memZ5_out cd dC dM cl ml sg Bh Z0 Z1 Z2 Z3 Z4 _ (Or.inr (by omega))]
  unfold memZ4
  rw [MLDSA.KS.Q.wm_in _ _ _ _ (by omega) (by simp [cdB]; omega)]
  simp only [cdB]
  rw [show 226 + cl + ml + 16264 + t - (226 + cl + ml + 16264) = t by omega,
    MLDSA.KS.Host.getD_range_map 3248 _ t (by omega)]

theorem wE_len65 (B sig : Bytes) (hR : Rows) (c : Poly) (err : PhaseError) :
    (wE .l65 (decodeBlob .l65 B) (fields .l65 sig) hR c err).length = 768 := by
  let row : Nat → List UInt8 :=
    evmRow .l65 (decodeBlob .l65 B) (responseE .l65 (fields .l65 sig)) (transformE false c) hR err
  have rl : ∀ i, (row i).length = 128 := fun i => by simp [row, evmRow, emitLE]; rfl
  show ((List.range 6).flatMap row).length = 768
  rw [flat_len row rl]

theorem cdB_bytes (cd : Nat → UInt8) (a n : Nat) : (cdB cd a n).map (· % 256) = cdB cd a n :=
  (List.map_congr_left (g := id) (fun v hv => Nat.mod_eq_of_lt (cdB_lt cd a n v hv))).trans (List.map_id _)

/-- **The accepting run of a frame of the context entry**, from pc 0 to RETURN: on well-formed hints and an
    in-range response, whenever SampleInBall on y blocks of SHAKE256(c~) gives c, the frame returns the ABI word of
    c~ = H(μ ‖ w1, 48), μ = H(tr ‖ 0 ‖ |ctx| ‖ ctx ‖ m, 64), w1 = `wE` (FIPS 204 Alg. 3 / 8). -/
theorem frame_acceptC (F : Env3) (hp hh fw mx : Nat) (B msg sig ctx : Bytes)
    (Fr : Frame65 F hp hh fw mx (verifyCtxInput (B.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat)
      (ctx.map UInt8.toNat)))
    (SC : SubCalls65 F hp fw mx L12f.img170)
    (hB : B.length = 38112) (hm : msg.length < 2^31) (hc : ctx.length ≤ 255) (hs : sig.length = 3309)
    (hsh : shape .l65 B = true) (hk : KeyBound .l65 B)
    (hR : Rows) (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hR)
    (hg : goodN .l65 (fields .l65 sig) = true) (y : Nat) (c : Poly)
    (hcS : sampleEvm .l65 (signs (shake256 (sig.take 48) (136 * y))) (draws (shake256 (sig.take 48) (136 * y))) = some c)
    (err : PhaseError) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ []
      (.ret (wordBytes (if sig.take 48 = shake256 (shake256 (msgE (decodeBlob .l65 B).tr ctx msg) 64 ++
          wE .l65 (decodeBlob .l65 B) (fields .l65 sig) hR c err) 48 then 1 else 0))) := by
  have C := Fr.code
  have hsl : (sig.map UInt8.toNat).length = 3309 := by rw [List.length_map, hs]
  have hml : (msg.map UInt8.toNat).length < 2^32 := by rw [List.length_map]; omega
  have hcl : (ctx.map UInt8.toNat).length ≤ 255 := by rw [List.length_map]; exact hc
  have cdz : ∀ i, F.cdsize ≤ i → F.toEnv.cd i = 0 := by
    intro i hi
    rw [Fr.cd]
    show UInt8.ofNat (List.getD _ i 0) = 0
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [← Fr.size]; exact hi)]
    rfl
  -- names
  generalize hsg : dS (B.map UInt8.toNat) (msg.map UInt8.toNat) = sg
  generalize hdC : dC (B.map UInt8.toNat) (msg.map UInt8.toNat) (sig.map UInt8.toNat) = dc
  generalize hdM : dM (B.map UInt8.toNat) = dm
  have kS : sg < 2^64 := by
    rw [← hsg]
    have := (ceil32_le (msg.map UInt8.toNat).length).2
    have c38 : ceil32 38112 = 38112 := by decide
    simp only [dS, offS, offM, List.length_map, hB, c38] at this ⊢; omega
  have SA : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig := by rw [Fr.cd, ← hsg]; exact sigAt_vc _ _ sig _
  have hblob : ∀ k, k < 38112 → (F.toEnv.cd (164 + k)).toNat = (B.getD k 0).toNat := by
    intro k hk; rw [Fr.cd]; exact vc_blob B _ _ _ k (by omega)
  have hctx : ∀ i, i < ctx.length → (F.toEnv.cd (dc + i)).toNat = (ctx.getD i 0).toNat := by
    intro i hi; rw [Fr.cd, ← hdC]; exact vc_ctx _ _ _ ctx i hi
  have hmsg : ∀ i, i < msg.length → (F.toEnv.cd (dm + i)).toNat = (msg.getD i 0).toNat := by
    intro i hi; rw [Fr.cd, ← hdM]; exact vc_msg _ msg _ _ i hi
  generalize hcd : F.toEnv.cd = cd at SA hblob hctx hmsg
  have hP : 226 + ctx.length + msg.length < 3 * 2^30 := by omega
  -- the hints and the five responses
  have hn' := hn
  rw [← hint_idx4 _ _ sig hs SA, ← hint_cnt4 _ _ sig hs SA] at hn'
  obtain ⟨Bh, hcB, hBl, hBr⟩ := fwd_hints_some SC (hintIn cd sg) (hintIn_len _ _) hR hn'
  have gz := (good_iff4 _ _ sig hs SA).mp hg
  have pl : ∀ j, (polyIn cd sg j).length = 644 := fun j => polyIn_len _ _ _
  obtain ⟨Z0, hc0, hO0⟩ := fwd_dec_good SC fwdSpec65 _ (pl 0) (gz 0 (by decide))
  obtain ⟨Z1, hc1, hO1⟩ := fwd_dec_good SC fwdSpec65 _ (pl 1) (gz 1 (by decide))
  obtain ⟨Z2, hc2, hO2⟩ := fwd_dec_good SC fwdSpec65 _ (pl 2) (gz 2 (by decide))
  obtain ⟨Z3, hc3, hO3⟩ := fwd_dec_good SC fwdSpec65 _ (pl 3) (gz 3 (by decide))
  obtain ⟨Z4, hc4, hO4⟩ := fwd_dec_good SC fwdSpec65 _ (pl 4) (gz 4 (by decide))
  -- pc 0 -> 2223
  have r0 := to_hint4 F hp hh fw mx B (msg.map UInt8.toNat) (sig.map UInt8.toNat) (ctx.map UInt8.toNat) Fr hB hml hcl
    hsl hsh Bh (by rw [hcd, hsg]; exact hcB)
  rw [hsg, hdC, hdM, hcd, List.length_map, List.length_map] at r0
  have hP64 : 226 + ctx.length + msg.length < 2^64 := by omega
  have zread := memZ4_read cd dc dm ctx.length msg.length sg Bh
  have r1 := hint_to_z14 F hp hh fw mx C cd hcd dc dm ctx.length msg.length sg hP64 Bh Z0 hBl hc0
  have zr1 := zread4_keep _ _ _ _ zread (226 + ctx.length + msg.length + 832) (by omega) Z0
  have r2 := z_step4_1 F hp hh fw mx C _ _ hP64 _ (by rw [hcd]; exact zr1) Z0 Z1 hO0.1 (by rw [hcd]; exact hc1)
  have zr2 := zread4_keep _ _ _ _ zr1 (226 + ctx.length + msg.length + 832 + 3080 * 1) (by omega) Z1
  have r3 := z_step4_2 F hp hh fw mx C _ _ hP64 _ (by rw [hcd]; exact zr2) Z1 Z2 hO1.1 (by rw [hcd]; exact hc2)
  have zr3 := zread4_keep _ _ _ _ zr2 (226 + ctx.length + msg.length + 832 + 3080 * 2) (by omega) Z2
  have r4 := z_step4_3 F hp hh fw mx C _ _ hP64 _ (by rw [hcd]; exact zr3) Z2 Z3 hO2.1 (by rw [hcd]; exact hc3)
  have zr4 := zread4_keep _ _ _ _ zr3 (226 + ctx.length + msg.length + 832 + 3080 * 3) (by omega) Z3
  have r5 := z_step54 F hp hh fw mx C _ _ hP64 _ (by rw [hcd]; exact zr4) Z3 Z4 hO3.1 (by rw [hcd]; exact hc4)
  -- 2223 -> 2417
  have e1 : wadd (226 + ctx.length + msg.length + 832) 0x6100 = 226 + ctx.length + msg.length + 25664 := by dw
  have e2 : wadd (226 + ctx.length + msg.length + 832) 0x3c28 = 226 + ctx.length + msg.length + 16232 := by dw
  have e3 : wadd (226 + ctx.length + msg.length + 16232) 0x738 = 226 + ctx.length + msg.length + 18080 := by dw
  have e4 : wadd (226 + ctx.length + msg.length + 16232) 32 = 226 + ctx.length + msg.length + 16264 := by dw
  have hct : F.toEnv.call hp (cdB cd sg 48) = some (MLDSA.KS.Host.shakeK (cdB cd sg 48)) := by
    rw [helper_shake SC helperSpec170_img _ (by simp [cdB]) (by simp [cdB]), cdB_bytes]
  have r6 := cDec F hp hh fw mx C (226 + ctx.length + msg.length + 832) fw (226 + ctx.length + msg.length + 832)
    (226 + ctx.length + msg.length + 640) 164 hp (226 + ctx.length + msg.length) sg 128 0x67874cf
    (MLDSA.KS.Host.shakeK (cdB cd sg 48)) []
    (memZ5 cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4) Z4.length Z4 (by rw [hO4.1]; decide)
    (by rw [e2, if_neg (by omega)]) (by rw [e1, e2, e4, ct2416]; exact hct)
  rw [e1, e2, e3, MLDSA.KS.Host.shakeK_length] at r6
  -- 2417 -> 2452
  have hctl : (cdB cd sg 48).length = 48 := by simp [cdB]
  obtain ⟨M', Bc, r7, hC, hcs, hag, h64, hlo, hhi⟩ := chalP F hp hh fw mx C SC cdz (226 + ctx.length + msg.length) hP
    (226 + ctx.length + msg.length + 832) (226 + ctx.length + msg.length + 640) 164
    [226 + ctx.length + msg.length, sg, 573, 128, 0x67874cf]
    (mem2417 cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 (MLDSA.KS.Host.shakeK (cdB cd sg 48)))
    (cdB cd sg 48) (cdB_lt _ _ _) hctl
    (fun a ha => mem2417_bytes cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 _ (MLDSA.KS.Host.shakeK_lt _) a ha)
    (mem2417_64 cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 _ (by omega))
    (mem2417_48 cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 _)
    (mem2417_ct cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 _)
    (fun j hj => mem2417_str cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 _
      (MLDSA.KS.Host.shakeK_length _) j hj)
    y c (by rw [cdB_sig cd sg sig (by omega) SA]; exact hcS)
  -- the memory below P + 16232 at 2452
  have hT : ∀ a, 96 ≤ a → a < 226 + ctx.length + msg.length + 640 →
      M' a = memT4 cd dc dm ctx.length msg.length sg a := by
    intro a h1 h2
    rw [hag a h1 (by omega), mem2417_mid cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 _ a h1 (by omega),
      memZ5_out cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 a (Or.inl (by omega)),
      memZ4_T cd dc dm ctx.length msg.length sg Bh a (by omega)]
  have A : RowsAt (226 + ctx.length + msg.length) Bh (zf Z0 Z1 Z2 Z3 Z4) Bc M' := by
    refine ⟨fun x hx => ?_, fun j x hj hx => ?_, hcs⟩
    · rw [hag _ (by omega) (by omega), mem2417_mid cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 _ _
        (by omega) (by omega)]
      exact memZ5_hint cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 hBl x hx
    · rw [hag _ (by omega) (by omega), mem2417_mid cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 _ _
        (by omega) (by omega)]
      exact memZ5_z cd dc dm ctx.length msg.length sg Bh Z0 Z1 Z2 Z3 Z4 hO0.1 hO1.1 hO2.1 hO3.1 hO4.1 j x hj hx
  have hZ : ∀ j, j < 5 → FwdOut65 (zf Z0 Z1 Z2 Z3 Z4 j)
      (fun k => (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn F.toEnv.cd sg j)))).getD k 0) := by
    intro j hj
    rw [hcd]
    match j, hj with
    | 0, _ => exact hO0
    | 1, _ => exact hO1
    | 2, _ => exact hO2
    | 3, _ => exact hO3
    | 4, _ => exact hO4
  -- 2452 -> 2747
  have SA' : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig := by rw [hcd]; exact SA
  have hblob' : ∀ k, k < 38112 → (F.toEnv.cd (164 + k)).toNat = (B.getD k 0).toNat := by rw [hcd]; exact hblob
  obtain ⟨N, fl, o, r8, hfl, I, hNb⟩ := rows65P F hp hh fw mx C SC B sig hB hs 164 sg (by decide) hblob' SA' hk
    (226 + ctx.length + msg.length) hP Bh (zf Z0 Z1 Z2 Z3 Z4) Bc c M' A hZ hC hR hBr err sg 573 128 [0x67874cf] Bc
    hhi
  have run := run_trans r0 (run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 (run_trans r5 (run_trans r6
    (run_trans r7 r8)))))))
  -- the transcript facts at 2747
  have hlen : wordAt M' 128 = 66 + ctx.length + msg.length := by
    rw [Rec.wordAt_congr M' (memT4 cd dc dm ctx.length msg.length sg) 128 (fun j hj => hT _ (by omega) (by omega))]
    exact memT4_128 cd dc dm ctx.length msg.length sg (by omega)
  have hX : ∀ j, j < 2 + ctx.length + msg.length →
      M' (224 + j) % 256 = ((([0, UInt8.ofNat ctx.length] ++ ctx) ++ msg).getD j 0).toNat := by
    intro j hj
    rw [hT _ (by omega) (by omega)]
    exact memT4_224 cd dc dm ctx.length msg.length sg ctx msg rfl rfl hc hctx hmsg j hj
  by_cases hL : 66 + ctx.length + msg.length = 800
  · refine run_end run (tail800P F hp hh fw mx C SC cdz B sig ctx msg hB hs 164 sg (by decide) kS hblob' SA'
      (226 + ctx.length + msg.length) rfl hL _ (wE_len65 B sig hR c err) M' N I hlen hX ?_ hNb h64 fl o hfl [0x67874cf])
    intro x hx
    by_cases h96 : x < 96
    · exact hlo x h96
    · rw [hT x (by omega) (by omega)]
      exact memT4_bytes cd dc dm ctx.length msg.length sg x trivial
  · exact run_end run (tailMuP F hp hh fw mx C SC B sig ctx msg hB hs 164 sg (by decide) kS hblob' SA'
      (226 + ctx.length + msg.length) rfl hP hL _ (wE_len65 B sig hR c err) M' N I hlen hX fl o hfl [0x67874cf])

end L20c
