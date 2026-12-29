/- SPDX-License-Identifier: MIT
   L20c: the end of the accept path of the context entry (pc 2747 -> RETURN) when the transcript
   tr ‖ 0 ‖ |ctx| ‖ ctx ‖ m is exactly 800 bytes long. The helper would read 800 bytes as a raw Keccak state, so
   the verifier absorbs it itself (`_shake256Prefix64Compact`): five full blocks and a padded block of 120 bytes on a
   state taken at the free pointer, with the helper as the permutation, then the squeeze of μ into the two words at
   bs, and the final SHAKE256(μ ‖ w1) by the helper.

   With 66 + |ctx| + |m| = 800 the free pointer bs = 226 + |ctx| + |m| is 960: the clamp window of L20c/Mem.lean is
   [bs + 64, bs + 16232) (w1 and the challenge's rows, which are not bytes).

   * `fin_in8`: the 832 bytes at bs are μ ‖ w1 when the first 64 are μ.
   * `tail800P`: pc 2747 -> RETURN with the verdict word of FIPS 204 Alg. 3 (the 800 analogue of `tailMuP`). -/
import L20c.Sp800

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g L12h
open MLDSA.KS.Host (StAt encState keccakF keccakF_lt xorBlock padBlock pack swar squeeze sq_mem absorbM absorbN_mem
  shakeP absorb shake256_shakeP shakeK_shake256)

/-- The 832 bytes at bs are μ ‖ w1 when the first 64 are μ. -/
theorem fin_in8 (Q : Nat → Nat) (bs : Nat) (mu W : List UInt8) (hml : mu.length = 64) (hWl : W.length = 768)
    (h1 : readMem Q bs 64 = mu.map UInt8.toNat)
    (hw : ∀ x, x < 768 → Q (bs + 64 + x) % 256 = (W.getD x 0).toNat) :
    (readMem Q bs 832).map (· % 256) = (mu ++ W).map UInt8.toNat := by
  have e : (readMem Q bs 832).map (· % 256) = readMem (fun a => Q a % 256) bs 832 := by
    simp only [readMem, List.map_map]; rfl
  rw [e]
  apply (rm_eq_iff _ _ _ _ (by simp [hml, hWl])).mpr
  intro j hj
  show Q (bs + j) % 256 = _
  rw [L12h.getD_map_toNat]
  by_cases hj1 : j < 64
  · have h2 := congrArg (fun l => l.getD j 0) h1
    rw [rm_getD _ _ _ _ hj1, L12h.getD_map_toNat] at h2
    rw [h2, Nat.mod_eq_of_lt (UInt8.toNat_lt _), List.getD_eq_getElem?_getD (l := mu ++ W),
      List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD]
  · rw [List.getD_eq_getElem?_getD (l := mu ++ W), List.getElem?_append_right (by omega), hml,
      ← List.getD_eq_getElem?_getD, show bs + j = bs + 64 + (j - 64) by omega]
    exact hw _ (by omega)

/-- **pc 2747 -> RETURN when the transcript is exactly 800 bytes long**: μ by the verifier's own sponge around the
    helper's permutation, SHAKE256(μ ‖ w1, 48) by the helper, the comparison with c~, the verdict word. -/
theorem tail800P (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (SC : SubCalls65 F hp fw mx L12f.img170)
    (cdz : ∀ i, F.cdsize ≤ i → F.toEnv.cd i = 0)
    (B : List UInt8) (sig ctx msg : Bytes) (hB : B.length = 38112) (hs : sig.length = 3309)
    (kb sg : Nat) (hkb : kb < 2^32) (hsg : sg < 2^64)
    (hblob : ∀ k, k < 38112 → (F.toEnv.cd (kb + k)).toNat = (B.getD k 0).toNat)
    (SA : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig) (bs : Nat) (hbs : bs = 226 + ctx.length + msg.length)
    (hL : 66 + ctx.length + msg.length = 800) (W : List UInt8) (hWl : W.length = 768)
    (M N : Nat → Nat) (I : InvP M W bs 6 N) (hlen : wordAt M 128 = 66 + ctx.length + msg.length)
    (hX : ∀ j, j < 2 + ctx.length + msg.length →
      M (224 + j) % 256 = ((([0, UInt8.ofNat ctx.length] ++ ctx) ++ msg).getD j 0).toNat)
    (hMb : ∀ x, x < bs + 64 → M x < 256) (hNb : ∀ x, bs + 16232 ≤ x → N x < 256)
    (hf64 : wordAt M 64 = bs + 25664 ∨ wordAt M 64 = bs + 26464)
    (fl : Nat) (o : List Nat) (hfl : (if (wand (if o.length = 128 then 1 else 0) (wand 1 fl)) = 0 then 1 else 0) = 0)
    (S : List Nat) :
    RunEnd F ⟨2747, 1 :: fl :: kb :: hp :: bs :: sg :: 573 :: 128 :: S, N, o.length⟩ o
      (.ret (wordBytes (if sig.take 48 = shake256 (shake256 (msgE (decodeBlob .l65 B).tr ctx msg) 64 ++ W) 48
        then 1 else 0))) := by
  have h960 : bs = 960 := by omega
  have trl : (decodeBlob .l65 B).tr.length = 64 := by rw [tr65, List.length_drop]; omega
  generalize hTRB : ((List.range 64).map fun i => (F.toEnv.cd (kb + 38048 + i)).toNat) = TRB
  have hTRl : TRB.length = 64 := by rw [← hTRB]; simp
  have hTRb : ∀ v ∈ TRB, v < 256 := by
    rw [← hTRB]; intro v hv; obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv; exact UInt8.toNat_lt _
  have hTRv : ∀ i, i < 64 → TRB.getD i 0 = ((decodeBlob .l65 B).tr.getD i 0).toNat := by
    rw [← hTRB]; exact trB F.toEnv.cd B hB kb hblob
  generalize hmT : writeMem N 160 TRB = memT
  have hfT : ∀ x, (x < 160 ∨ 224 ≤ x) → memT x = N x := by
    intro x hx; rw [← hmT, writeMem_out _ _ _ _ (by rw [hTRl]; omega)]
  have hw : wordAt memT 128 = 800 := by
    rw [← hL, ← hlen]
    exact Rec.wordAt_congr _ _ _ (fun j hj => by rw [hfT _ (by omega), I.lo _ (by omega)])
  have hf : wordAt memT 64 = wordAt M 64 :=
    Rec.wordAt_congr _ _ _ (fun j hj => by rw [hfT _ (by omega), I.lo _ (by omega)])
  generalize hfg : wordAt M 64 = f at hf hf64
  have hf1 : bs + 25664 ≤ f := by omega
  have hf2 : f ≤ bs + 26464 := by omega
  -- the memory at the head of the absorb loop
  generalize hZ8 : ((List.range 800).map fun i => (F.toEnv.cd (F.cdsize + i)).toNat) = Z8
  generalize hmA : writeMem (mstore memT 64 (f + 800)) f Z8 = memA
  have hZl : Z8.length = 800 := by rw [← hZ8]; simp
  have hfA : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < f ∨ f + 800 ≤ x) → memA x = memT x := by
    intro x h1 h2
    rw [← hmA, writeMem_out _ _ _ _ (by rw [hZl]; omega), Rec.mstore_out _ _ _ _ (by omega)]
  have hwA : wordAt memA 128 = 800 := by
    rw [← hw]; exact Rec.wordAt_congr _ _ _ (fun j hj => hfA _ (by omega) (by omega))
  have hfpA : wordAt memA 64 = f + 800 := by
    apply Rec.wordAt_bytes _ _ _ (by omega)
    intro j hj
    rw [← hmA, writeMem_out _ _ _ _ (by rw [hZl]; omega), Rec.mstore_in _ _ _ _ hj]
  have zA : ∀ j, j < 800 → memA (f + j) = 0 := by
    intro j hj
    rw [← hmA, ← hZ8, MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), Nat.add_sub_cancel_left,
      cdz _ (by omega)]
    rfl
  have hStA : StAt memA f (fun _ => 0) := by
    intro i hi
    apply Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos 256)
    intro j hj
    rw [show f + 32 * i + j = f + (32 * i + j) by omega, zA _ (by omega), MLDSA.KS.Host.bt_zero]
  have hBN : Bz (bs + 64) (bs + 16232) N := by
    intro x hx
    rcases hx with h | h
    · rw [I.lo x h]; exact hMb x h
    · exact hNb x h
  have hBA : Bz (bs + 64) (bs + 16232) memA := by
    rw [← hmA, ← hmT, ← hZ8]
    exact bz_wm (bz_mstore (bz_wm hBN _ _ hTRb) _ _) _ _ (zeros_byteP F 800)
  -- pc 2747 -> 4775
  have r0 : Run F ⟨2747, 1 :: fl :: kb :: hp :: bs :: sg :: 573 :: 128 :: S, N, o.length⟩ o
      ⟨4775, 160 :: f :: 0xaf3 :: hp :: 800 :: hp :: bs :: sg :: 573 :: f :: S, memA, o.length⟩ o := by
    have k1 : wadd kb 0x94a0 = kb + 38048 := by dw
    have rmu := tMu8 F hp hh fw mx C fl kb hp bs sg 573 128 S N o.length o hfl
      (by rw [show wadd 128 32 = 160 by decide, k1, hTRB, hmT, hw]; decide)
      (by rw [show wadd 128 32 = 160 by decide, k1, hTRB, hmT, hf]; exact alloc_ok _ (by omega))
    rw [show wadd 128 32 = 160 by decide, show wadd 32 128 = 160 by decide, k1, hTRB, hmT, hf,
      show wadd 800 f = f + 800 by dw, hZ8, hmA, hwA] at rmu
    exact rmu
  -- five full blocks
  have hperm := (helper170Ans_img SC).perm
  have hPl : ∀ S : Nat → Nat, (∀ i, S i < 2^64) → ∀ i, keccakF S i < 2^64 := fun S _ i => keccakF_lt S i
  obtain ⟨M5, rds5, buf5, r5, hSt5, hS5, hM5, hf5⟩ := blocks_runP (lo := bs + 64) (hi := bs + 16232) C keccakF hperm
    hPl f hp bs sg 573 f S (by omega) (by omega) (by omega) 5 160 800 memA o.length o (fun _ => 0) hBA hStA
    (fun _ => Nat.two_pow_pos _) (by omega) (by decide) (by decide)
  rw [show 160 + 136 * 5 = 840 from rfl, show 800 - 136 * 5 = 120 from rfl] at r5
  have hfp5 : wordAt M5 64 = f + 800 := by
    rw [← hfpA]; exact Rec.wordAt_congr _ _ _ (fun j hj => hf5 _ (by omega))
  -- the bytes of the transcript and μ
  let msg' := msgE (decodeBlob .l65 B).tr ctx msg
  have hIA : readMem memA 160 800 = msg'.map UInt8.toNat := by
    have hb := rm_ltZ hBA (a := 160) (n := 800) (Or.inr (by omega))
    have e1 : readMem memA 160 800 = readMem memT 160 800 :=
      rm_ext _ _ _ _ _ (fun j hj => hfA _ (by omega) (by omega))
    have hm := mu_inP N TRB (decodeBlob .l65 B).tr ctx msg trl hTRl hTRv
      (fun j hj => by rw [I.lo _ (by omega)]; exact hX j hj)
    rw [hL, hmT] at hm
    have e2 : (readMem memA 160 800).map (· % 256) = readMem memA 160 800 := by
      exact (List.map_congr_left (g := id) (fun v hv => Nat.mod_eq_of_lt (hb v hv))).trans (List.map_id _)
    rw [← e2, e1, hm]
  let S' := keccakF (xorBlock (absorbM keccakF 5 (fun _ => 0) memA 160) (padBlock (readMem M5 840 120)))
  have hmu : squeeze S' 64 = (shake256 msg' 64).map UInt8.toNat := by
    rw [shake256_shakeP _ 64 (by decide), ← hIA]
    unfold shakeP absorb
    rw [rm_length, show (800 : Nat) / 136 = 5 from rfl]
    have e := absorbN_mem keccakF 5 (fun _ => 0) memA 160 120
    rw [show 136 * 5 + 120 = 800 from rfl] at e
    rw [e]
    show squeeze (keccakF (xorBlock (absorbM keccakF 5 (fun _ => 0) memA 160) (padBlock (readMem M5 840 120)))) 64 = _
    rw [rm_ext M5 memA 840 (160 + 136 * 5) 120 (fun j hj => hf5 _ (by omega))]
  -- the T of the final call
  let T := shake256 (shake256 msg' 64 ++ W) 136
  have hcall : ∀ Mf : Nat → Nat, (∀ x, (x < f ∨ f + 800 ≤ x) → (x < f + 800 ∨ f + 800 + 136 ≤ x) → Mf x = M5 x) →
      F.toEnv.call hp (readMem (mstore (mstore Mf (bs + 32) (swar (pack (S' 4) (S' 5) (S' 6) (S' 7)))) bs
        (swar (pack (S' 0) (S' 1) (S' 2) (S' 3)))) bs 832) = some (T.map UInt8.toNat) := by
    intro Mf hMf
    have hw8 : ∀ x, x < 768 → mstore (mstore Mf (bs + 32) (swar (pack (S' 4) (S' 5) (S' 6) (S' 7)))) bs
        (swar (pack (S' 0) (S' 1) (S' 2) (S' 3))) (bs + 64 + x) % 256 = (W.getD x 0).toNat := by
      intro x hx
      rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), hMf _ (by omega) (by omega),
        hf5 _ (by omega), hfA _ (by omega) (by omega), ← hmT, writeMem_out _ _ _ _ (by rw [hTRl]; omega)]
      exact I.w x (by omega)
    rw [helper_shake SC helperSpec170_img _ (by rw [rm_length']; decide) (by rw [rm_length']; decide)]
    have h1 := sq_mem Mf S' (keccakF_lt _) bs
    rw [hmu] at h1
    rw [fin_in8 _ bs (shake256 msg' 64) W (shake256_length _ _) hWl h1 hw8, shakeK_shake256]
  obtain ⟨Mf, r6, _⟩ := block_lastP (lo := bs + 64) (hi := bs + 16232) C keccakF hperm hPl cdz 840 f 120 (f + 800)
    hp bs sg 573 S M5 rds5 buf5 _ hM5 hSt5 hS5 (by omega) hfp5 (by omega) (by decide) (by decide)
    (Or.inl (by omega)) (Or.inr (by omega)) (by omega) (by omega) (by omega) (Or.inr (by omega)) (by omega) S' rfl
    (T.map UInt8.toNat) hcall
  refine run_end (run_trans r0 (run_trans r5 r6)) ?_
  rw [← shake256_take _ 48 136 (by decide)]
  exact endCmp F hp hh fw mx C sig hs sg hsg SA T (shake256_length _ _) _ S

end L20c
