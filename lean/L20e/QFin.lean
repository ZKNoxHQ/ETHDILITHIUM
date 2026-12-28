/- SPDX-License-Identifier: MIT
   L20e: the end of the tail of the context entry (free pointer P symbolic): μ by the helper on the transcript
   tr ‖ 0 ‖ |ctx| ‖ ctx ‖ m when it is not 800 bytes long (`tailP`, both clones), the helper on μ ‖ w1 and the
   comparison of its first 64 bytes with c~ at sg, the returned bool word (`finRun`). -/
import L20e.QTail

set_option autoImplicit false

namespace L20e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L17b L17f
open L12g (FwdOut65)
open L12b (KeyBound)
open L12h (ite_iff helperSpec170_img rm_length' wordN_congr')

section
variable {F : Env3} {hp hh fw mx : Nat}

/-- **From pc 4160 to RETURN**: the helper on μ ‖ w1 (1088 bytes at P) and the comparison with c~ at sg. -/
theorem finRun (C : VCode87 F hp hh fw mx) (SC : SubCalls87 F hp fw mx L12f.img170) (P sg : Nat) (hsg : sg < 2^64)
    (sig : Bytes) (hsl : 64 ≤ sig.length) (SA : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig) (S : List Nat)
    (mem : Nat → Nat) (mu W : List UInt8) (hml : mu.length = 64) (hWl : W.length = 1024)
    (hin : (readMem mem P 0x440).map (· % 256) = (mu ++ W).map UInt8.toNat) (rds : Nat) (hr : rds = 136)
    (buf : List Nat) :
    RunEnd F ⟨4160, 1 :: P :: hp :: sg :: 576 :: 0x67874cf :: S, mem, rds⟩ buf
      (.ret (wordBytes (if sig.take 64 = shake256 (mu ++ W) 64 then 1 else 0))) := by
  let T := shake256 (mu ++ W) 136
  have hcf : F.toEnv.call hp (readMem mem P 0x440) = some (T.map UInt8.toNat) := by
    rw [helper_shake87 SC helperSpec170_img _ (by rw [rm_length']; decide) (by rw [rm_length']; decide), hin,
      MLDSA.KS.Host.shakeK_shake256]
  have rfin := tFin F hp hh fw mx C P sg (T.map UInt8.toNat) S mem rds buf (by rw [hr]; decide) hcf
  have rend := tEnd F hp hh fw mx C sg hsg S (writeMem mem 0 ((T.map UInt8.toNat).take 64)) (T.map UInt8.toNat).length
    (T.map UInt8.toNat) (by rw [List.length_map, shake256_length]; decide)
  have hiff := cmpP F.toEnv.cd sg sig hsl SA mem T (shake256_length _ _)
  rw [shake256_take _ _ _ (by decide)] at hiff
  rw [MLDSA.KS.Host.rm_mstore, flagB, ite_iff hiff] at rend
  exact run_end rfin rend

/-- The facts of the tail of the context entry beyond the rows: the calldata of tr (at 164 + 67616) and of c~
    (at sg), the transcript fields of the memory. -/
structure TailCtx (F : Env3) (P sg : Nat) (sig : Bytes) (tr U : List UInt8) (M : Nat → Nat) : Prop where
  hsg : sg < 2^64
  htr : tr.length = 64
  hcd : ∀ j, j < 64 → (F.toEnv.cd (0x108c4 + j)).toNat = (tr.getD j 0).toNat
  T : TxMem P U M
  h800 : P ≠ 960

set_option maxRecDepth 200000 in
/-- **The tail of the context entry** (pc 3493 to RETURN, both clones), when the transcript is not 800 bytes long. -/
theorem tailP {P : Nat} [hQ : PB P] (C : VCode87 F hp hh fw mx) {B : List UInt8} {sig : Bytes} {sg : Nat}
    {Bh : List Nat} {Z : Nat → List Nat} {Bc : List Nat} {c : Poly} {M : Nat → Nat} {hR : Rows}
    (X : RowCtx F hp fw mx L12f.img170 B sig P sg Bh Z Bc c M hR) {tr U : List UInt8} (Y : TailCtx F P sg sig tr U M)
    (err : PhaseError) (S buf : List Nat) :
    RunEnd F ⟨3493, 1 :: (P + 1088) :: (P + 832) :: 164 :: hp :: P :: sg :: 576 :: 128 :: 0x67874cf :: S, M, 3080⟩ buf
      (.ret (wordBytes (if sig.take 64 = shake256 (shake256 (tr ++ U) 64 ++
        wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err) 64 then 1 else 0))) := by
  have hP : P < 2^64 := by qo
  have hP2 : 226 ≤ P := hQ.lo
  have hP3 : P + 2^21 < 2^32 := hQ.hi
  let W := wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err
  have Wl : W.length = 1024 := by
    have rl : ∀ i, (evmRow .l87 (decodeBlob .l87 B) (responseE .l87 (fields .l87 sig)) (transformE false c) hR err
      i).length = 128 := fun i => by simp [evmRow, emitLE]; rfl
    show ((List.range 8).flatMap _).length = 1024
    rw [L12h.flat_len _ rl]
  let cd := F.toEnv.cd
  let TRB : List Nat := (List.range 64).map fun i => (cd (0x108c4 + i)).toNat
  let msg := tr ++ U
  -- the common end, from the memory after the rows
  have tailMu : ∀ (Pm : Nat → Nat), InvP P M W 8 Pm →
      (wordAt (writeMem Pm 160 TRB) 128 = P - 160) ∧
      F.toEnv.call hp (readMem (writeMem Pm 160 TRB) 160 (wordAt (writeMem Pm 160 TRB) 128)) =
        some ((shake256 msg 136).map UInt8.toNat) ∧
      (readMem (writeMem (writeMem Pm 160 TRB) P (((shake256 msg 136).map UInt8.toNat).take 64)) P 0x440).map
        (· % 256) = (shake256 msg 64 ++ W).map UInt8.toNat := by
    intro Pm I8
    have hw : wordAt (writeMem Pm 160 TRB) 128 = P - 160 := by
      rw [wordAt_eq, ← Y.T.len, wordAt_eq]
      apply wordN_congr'
      intro t ht
      rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
      exact I8.lo _ (by omega)
    refine ⟨hw, ?_, ?_⟩
    · rw [hw, helper_shake87 X.SC helperSpec170_img _ (by rw [rm_length']; omega) (by rw [rm_length']; have := Y.h800; omega),
        muInP P (by omega) cd tr U Y.htr Y.hcd M Pm Y.T I8.lo, MLDSA.KS.Host.shakeK_shake256]
    · exact finInP P Pm (shake256 msg 136) (shake256 msg 64) W _ rfl (shake256_take _ _ _ (by decide))
        (shake256_length _ _) Wl TRB (by simp [TRB]) (by omega) (fun x hx => I8.w x hx)
  have hb : ∀ (Pm : Nat → Nat), wordAt (writeMem Pm 160 TRB) 128 = P - 160 →
      wsub (wordAt (writeMem Pm 160 TRB) 128) 800 ≠ 0 := fun Pm hw => by
    rw [hw]; exact wsub_ne _ _ (by omega) (by decide) (by have := Y.h800; omega)
  have hol : ((shake256 msg 136).map UInt8.toNat).length = 136 := by rw [List.length_map, shake256_length]
  by_cases h258 : P = 258
  · subst h258
    obtain ⟨Pm, o, g, I8, hl, hg, r⟩ := rowsK C X err S buf
    subst hg
    obtain ⟨hw, hcm, hin⟩ := tailMu Pm I8
    have rmu := tKMu F hp hh fw mx C sg 1 _ S Pm o.length o (by rw [hl]; decide) (hb Pm hw) hcm
    have rf := finRun C X.SC 258 sg Y.hsg sig (by rw [X.hs]; decide) X.SA S _ (shake256 msg 64) W
      (shake256_length _ _) Wl hin _ hol ((shake256 msg 136).map UInt8.toNat)
    exact run_end (run_trans r rmu) rf
  · obtain ⟨Pm, o, g, I8, hl, hg, r⟩ := rowsG C X err S buf h258
    subst hg
    obtain ⟨hw, hcm, hin⟩ := tailMu Pm I8
    have rmu := tGMu F hp hh fw mx C P sg 1 _ S Pm o.length o (by rw [hl]; decide) (hb Pm hw) hcm
    have rf := finRun C X.SC P sg Y.hsg sig (by rw [X.hs]; decide) X.SA S _ (shake256 msg 64) W
      (shake256_length _ _) Wl hin _ hol ((shake256 msg 136).map UInt8.toNat)
    exact run_end (run_trans r rmu) rf

end

end L20e
