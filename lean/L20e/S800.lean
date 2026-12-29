/- SPDX-License-Identifier: MIT
   L20e: the tail of the context entry when the transcript tr ‖ 0 ‖ |ctx| ‖ ctx ‖ m has 800 bytes (P = 960):
   the eight matrix calls (`rowsG`), μ by the verifier's own sponge on the transcript at 160 (`sInit`,
   `blocks_run8`, `block_last8`; the permutation is the helper on 800 bytes, `Helper170Ans.perm`), the helper on
   μ ‖ w1 and the comparison with c~ (`tEnd`). The state sits at the free pointer left by the challenge stage
   (P + 34176 or P + 34976, `QChalF`). -/
import L20e.QFin
import L20e.SBlock

set_option autoImplicit false

namespace L20e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L17b L17f
open L12g (FwdOut65)
open L12b (KeyBound)
open L12h (ite_iff helperSpec170_img rm_length' wordN_congr')
open MLDSA.KS.Host (StAt encState xorBlock padBlock absorbM absorbN_mem absorbM_congr keccakF keccakF_lt squeeze
  shakeP absorb shakeK_shake256 shake256_shakeP)
open L20e.S (B8 In8)

/-- The facts of the 800-byte tail beyond the rows: the calldata of tr and its zeros past the end, the transcript
    fields, the free pointer left by the challenge stage, the bytes of the transcript. -/
structure Tail8 (F : Env3) (sg : Nat) (tr U : List UInt8) (M : Nat → Nat) : Prop where
  hsg : sg < 2^64
  htr : tr.length = 64
  hcd : ∀ j, j < 64 → (F.toEnv.cd (0x108c4 + j)).toNat = (tr.getD j 0).toNat
  cdz : ∀ i, F.cdsize ≤ i → F.toEnv.cd i = 0
  T : TxMem 960 U M
  hfp : wordAt M 64 = 960 + 34176 ∨ wordAt M 64 = 960 + 34976
  hby : ∀ x, 224 ≤ x → x < 960 → M x < 256

section
variable {F : Env3} {hp hh fw mx : Nat}

instance pb960 : PB 960 := ⟨by decide, by decide⟩

theorem e_wadd_tr : wadd 128 32 = 160 := by decide
theorem e_wadd_cd : wadd 164 0x10820 = 0x108c4 := by decide
theorem e_wadd_160 : wadd 32 128 = 160 := by decide

set_option maxRecDepth 200000 in
/-- **The tail of the context entry** (pc 3493 to RETURN, generic clone, P = 960) when the transcript is 800
    bytes long. -/
theorem tail800 (C : VCode87 F hp hh fw mx) {B : List UInt8} {sig : Bytes} {sg : Nat}
    {Bh : List Nat} {Z : Nat → List Nat} {Bc : List Nat} {c : Poly} {M : Nat → Nat} {hR : Rows}
    (X : RowCtx F hp fw mx L12f.img170 B sig 960 sg Bh Z Bc c M hR) {tr U : List UInt8} (Y : Tail8 F sg tr U M)
    (err : PhaseError) (S buf : List Nat) :
    RunEnd F ⟨3493, 1 :: (960 + 1088) :: (960 + 832) :: 164 :: hp :: 960 :: sg :: 576 :: 128 :: 0x67874cf :: S, M,
        3080⟩ buf
      (.ret (wordBytes (if sig.take 64 = shake256 (shake256 (tr ++ U) 64 ++
        wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err) 64 then 1 else 0))) := by
  let W := wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err
  have Wl : W.length = 1024 := by
    have rl : ∀ i, (evmRow .l87 (decodeBlob .l87 B) (responseE .l87 (fields .l87 sig)) (transformE false c) hR err
      i).length = 128 := fun i => by simp [evmRow, emitLE]; rfl
    show ((List.range 8).flatMap _).length = 1024
    rw [L12h.flat_len _ rl]
  let TRB : List Nat := (List.range 64).map fun i => (F.toEnv.cd (0x108c4 + i)).toNat
  have HA := helper170Ans87 X.SC
  obtain ⟨Pm, o, g, I8, hl, hg, r⟩ := rowsG (P := 960) C X err S buf (by decide)
  subst hg
  -- the free pointer and the memory at the head of the absorb loop
  obtain ⟨st, hstv⟩ : ∃ st, st = wordAt M 64 := ⟨_, rfl⟩
  have hst1 : 960 + 1088 ≤ st := by rcases Y.hfp with h | h <;> omega
  have hst2 : st < 2^32 := by rcases Y.hfp with h | h <;> omega
  generalize hMt : writeMem Pm 160 TRB = Mt
  have hfMt : ∀ x, x < 160 ∨ 224 ≤ x → x < 1024 → Mt x = M x := by
    intro x h1 h2
    rw [← hMt, writeMem_out _ _ _ _ (by simp [TRB]; omega)]
    exact I8.lo x (by omega)
  have hw : wordAt Mt 128 = 800 := by
    have := Y.T.len
    rw [show 960 - 160 = 800 from rfl] at this
    rw [← this]
    exact MLDSA.KS.Rec.wordAt_congr _ _ _ (fun j hj => hfMt _ (by omega) (by omega))
  have hf : wordAt Mt 64 = st := by
    rw [hstv]
    exact MLDSA.KS.Rec.wordAt_congr _ _ _ (fun j hj => hfMt _ (by omega) (by omega))
  have r0 := L20e.S.sInit F hp hh fw mx C 1 hp 960 sg S Pm o.length o (by rw [hl]; decide)
    (by rw [e_wadd_tr, e_wadd_cd, hMt, hw]; decide)
    (by
      rw [e_wadd_tr, e_wadd_cd, hMt, hf, MLDSA.KS.Rec.wadd_small 800 st (by omega), if_neg (by omega),
        if_neg (by omega)]
      decide)
  rw [e_wadd_tr, e_wadd_cd, e_wadd_160, hMt, hf, MLDSA.KS.Rec.wadd_small 800 st (by omega)] at r0
  generalize hM0 : writeMem (mstore Mt 64 (800 + st)) st ((List.range 800).map fun i => (F.toEnv.cd (F.cdsize + i)).toNat)
    = M0 at r0
  have hf0 : ∀ x, (x < 64 ∨ 96 ≤ x) → (x < st ∨ st + 800 ≤ x) → M0 x = Mt x := by
    intro x h1 h2
    rw [← hM0, MLDSA.KS.Host.wm_out_map _ _ _ _ _ h2, MLDSA.KS.Rec.mstore_out _ _ _ _ (by omega)]
  have hw0 : wordAt M0 128 = 800 := by
    rw [← hw]; exact MLDSA.KS.Rec.wordAt_congr _ _ _ (fun j hj => hf0 _ (by omega) (by omega))
  rw [hw0] at r0
  have hB0 : B8 st (st + 800) M0 := by
    intro x hx
    rcases hx with ⟨h1, h2⟩ | ⟨h1, h2⟩
    · rw [hf0 x (by omega) (by omega)]
      by_cases h3 : x < 224
      · rw [← hMt, show writeMem Pm 160 TRB x = writeMem Pm 160 ((List.range 64).map fun i =>
          (F.toEnv.cd (0x108c4 + i)).toNat) x from rfl, MLDSA.KS.Host.wm_in_map _ _ _ _ _ h1 (by omega)]
        exact UInt8.toNat_lt _
      · rw [hfMt x (Or.inr (by omega)) (by omega)]
        exact Y.hby x (by omega) h2
    · rw [← hM0, MLDSA.KS.Host.wm_in_map _ _ _ _ _ h1 (by omega)]
      exact UInt8.toNat_lt _
  have hSt0 : StAt M0 st (fun _ => 0) := by
    intro i hi
    apply MLDSA.KS.Rec.wordAt_bytes _ _ _ (Nat.two_pow_pos _)
    intro j hj
    rw [← hM0, MLDSA.KS.Host.wm_in_map _ _ _ _ _ (by omega) (by omega), Y.cdz _ (by omega),
      MLDSA.KS.Host.bt_zero]
    rfl
  have hfp0 : wordAt M0 64 = st + 800 := by
    rw [show st + 800 = 800 + st by omega]
    apply MLDSA.KS.Rec.wordAt_bytes _ _ _ (by omega)
    intro j hj
    rw [← hM0, MLDSA.KS.Host.wm_out_map _ _ _ _ _ (by omega), MLDSA.KS.Rec.mstore_in _ _ _ _ hj]
  -- five full blocks
  obtain ⟨M5, rds5, buf5, r5, hSt5, hM5, hf5⟩ := L20e.S.blocks_run8 C keccakF HA.perm (fun S _ i => keccakF_lt S i)
    st (hp :: 960 :: sg :: 576 :: st :: 0x67874cf :: S) (by omega) hst2 5 160 800 M0 o.length o (fun _ => 0) hB0 hSt0
    (fun _ => Nat.two_pow_pos _) (by decide) (by decide) (by decide) (by decide)
  have hS5 := L20e.S.absorbM_lt8 keccakF (fun S _ i => keccakF_lt S i) st 5 (fun _ => 0) M0 160 hB0 (by decide)
    (by decide) (fun _ => Nat.two_pow_pos _)
  have hfp5 : wordAt M5 64 = st + 800 := by
    rw [← hfp0]; exact MLDSA.KS.Rec.wordAt_congr _ _ _ (fun j hj => hf5 _ (by omega))
  -- the transcript and μ
  have hb0 : ∀ v ∈ readMem M0 160 800, v < 256 := by
    intro v hv
    simp only [readMem, List.mem_map, List.mem_range] at hv
    obtain ⟨j, hj, rfl⟩ := hv
    exact hB0 _ (Or.inl ⟨by omega, by omega⟩)
  have eTx : readMem M0 160 800 = (tr ++ U).map UInt8.toNat := by
    rw [← MLDSA.KS.Rec.map_mod _ hb0, rm_ext M0 Mt 160 160 800 (fun j hj => hf0 _ (by omega) (by omega)), ← hMt]
    exact muInP 960 (by decide) F.toEnv.cd tr U Y.htr Y.hcd M Pm Y.T I8.lo
  generalize hS' : keccakF (xorBlock (absorbM keccakF 5 (fun _ => 0) M0 160)
    (padBlock (readMem M5 (160 + 136 * 5) (800 - 136 * 5)))) = S'
  have hsq : squeeze S' 64 = (shake256 (tr ++ U) 64).map UInt8.toNat := by
    rw [shake256_shakeP _ _ (by decide), ← eTx, ← hS']
    unfold shakeP absorb
    rw [rm_length, show (800 : Nat) / 136 = 5 from rfl]
    have e := absorbN_mem keccakF 5 (fun _ => 0) M0 160 120
    rw [show 136 * 5 + 120 = 800 from rfl] at e
    rw [e, rm_ext M5 M0 (160 + 136 * 5) (160 + 136 * 5) (800 - 136 * 5) (fun j hj => hf5 _ (by omega))]
  -- the last block, μ at 960 and the helper on μ ‖ w1
  let mu := shake256 (tr ++ U) 64
  let T := shake256 (mu ++ W) 136
  have hml : mu.length = 64 := shake256_length _ _
  have hcall : ∀ N : Nat → Nat, readMem N 960 64 = squeeze S' 64 →
      (∀ x, (x < 960 ∨ 960 + 64 ≤ x) → (x < st ∨ st + 936 ≤ x) → N x = M5 x) →
      F.toEnv.call hp (readMem N 960 0x440) = some (T.map UInt8.toNat) := by
    intro N hN hfrN
    rw [hsq] at hN
    suffices hin : (readMem N 960 0x440).map (· % 256) = (mu ++ W).map UInt8.toNat by
      rw [helper_shake87 X.SC helperSpec170_img _ (by rw [rm_length']; decide) (by rw [rm_length']; decide), hin,
        shakeK_shake256]
    have e : (readMem N 960 0x440).map (· % 256) = readMem (fun a => N a % 256) 960 0x440 := by
      simp only [readMem, List.map_map]; rfl
    rw [e]
    apply (rm_eq_iff _ _ _ _ (by simp [hml, Wl])).mpr
    intro j hj
    rw [L12h.getD_map_toNat]
    by_cases h1 : j < 64
    · have := (rm_eq_iff _ _ _ _ (by rw [List.length_map]; exact hml)).mp hN j h1
      rw [this, L12h.getD_map_toNat, Nat.mod_eq_of_lt (UInt8.toNat_lt _), List.getD_eq_getElem?_getD (l := mu ++ W),
        List.getElem?_append_left (by omega), ← List.getD_eq_getElem?_getD]
    · rw [hfrN _ (Or.inr (by omega)) (Or.inl (by omega)), hf5 _ (Or.inl (by omega)),
        hf0 _ (Or.inr (by omega)) (Or.inl (by omega)), ← hMt, writeMem_out _ _ _ _ (Or.inr (by simp [TRB]; omega)),
        List.getD_eq_getElem?_getD (l := mu ++ W), List.getElem?_append_right (by omega), hml,
        ← List.getD_eq_getElem?_getD, show 960 + j = 960 + 64 + (j - 64) by omega]
      exact I8.w _ (by omega)
  obtain ⟨N, r6, -, -⟩ := L20e.S.block_last8 C keccakF HA.perm (fun S _ i => keccakF_lt S i) Y.cdz st
    (160 + 136 * 5) (800 - 136 * 5) 960 sg 0x67874cf S M5 rds5 buf5 (absorbM keccakF 5 (fun _ => 0) M0 160) hM5 hSt5
    hS5 (by omega) hst2 (Nat.le_refl _) hfp5 (by decide) (by decide) (by decide) (by decide) (T.map UInt8.toNat)
    (by rw [hS']; exact hcall)
  have rend := tEnd F hp hh fw mx C sg Y.hsg S (writeMem N 0 ((T.map UInt8.toNat).take 64)) (T.map UInt8.toNat).length
    (T.map UInt8.toNat) (by rw [List.length_map, shake256_length]; decide)
  have hiff := cmpP F.toEnv.cd sg sig (by rw [X.hs]; decide) X.SA N T (shake256_length _ _)
  rw [shake256_take _ _ _ (by decide)] at hiff
  rw [MLDSA.KS.Host.rm_mstore, flagB, ite_iff hiff] at rend
  exact run_end (run_trans r (run_trans r0 (run_trans r5 r6))) rend

end

end L20e
