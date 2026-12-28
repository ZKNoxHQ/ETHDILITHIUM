/- SPDX-License-Identifier: MIT
   L17f: the tail run of the generic ML-DSA-87 verifier (pc 3493 -> RETURN), the 87 analog of L12h's `tail65`. -/
import L17f.Tail

set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L17b
open L12g (FwdOut65)
open L12b (KeyBound)
open L12h (flat_len flat_getD flag_out ite_iff helperSpec170_img)

set_option maxRecDepth 200000 in
/-- **The tail of the accept path** (pc 3493, after the forward call on the challenge, to RETURN): the eight matrix
    calls give the rows of w1 (`evmRow .l87`), the helper gives μ = SHAKE256(tr ‖ 0 ‖ 0 ‖ digest, 64) and
    SHAKE256(μ ‖ w1, 64), and the verifier returns the wallet word of the comparison with c~. -/
theorem tail87 (F : Env3) (hp hh fw mx : Nat) (C : VCode87 F hp hh fw mx) (SC : SubCalls87 F hp fw mx L12f.img170)
    (B : List UInt8) (dg sig : Bytes) (hd : dg.length = 32) (hB : B.length = 67680) (hs : sig.length = 4627)
    (hcd : F.toEnv.cd = cdOfL (verifyInput (B.map UInt8.toNat) (dg.map UInt8.toNat) (sig.map UInt8.toNat)))
    (hk : KeyBound .l87 B) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (c : Poly) (M : Nat → Nat)
    (A : At3493 F.toEnv.cd Bh Z Bc M) (hZ : ∀ j, j < 7 → ZOk87 F.toEnv.cd j (Z j))
    (hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0))
    (hR : Rows) (hbit : ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k =
      (hR[r]?.getD (fun _ => false)) k)
    (err : PhaseError) (S buf : List Nat) :
    RunEnd F ⟨3493, 1 :: 0x542 :: 0x442 :: 132 :: hp :: 258 :: 0x10904 :: 786 :: 128 :: 0xfdb52ce7 :: 0x24ad318 :: S,
        M, 3080⟩ buf
      (.ret (wbytes ((if sig.take 64 = shake256 (shake256 (msgE (decodeBlob .l87 B).tr [] dg) 64 ++
          wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err) 64 then 0x024ad318 else 0xffffffff) * 2^224))) := by
  have hd' : (dg.map UInt8.toNat).length = 32 := by simp [hd]
  have SA : MLDSA.KS.Host.SigAt F.toEnv.cd 67844 sig := by rw [hcd]; exact sigAt_vi87 B _ hd' hB sig
  let row : Nat → List UInt8 :=
    evmRow .l87 (decodeBlob .l87 B) (responseE .l87 (fields .l87 sig)) (transformE false c) hR err
  have rl : ∀ i, (row i).length = 128 := fun i => by simp [row, evmRow, emitLE]; rfl
  let W := wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err
  have hW : W = (List.range 8).flatMap row := rfl
  have Wl : W.length = 1024 := by rw [hW, flat_len row rl]
  have hWg : ∀ i, i < 8 → ∀ t, t < 128 → W.getD (128 * i + t) 0 = (row i).getD t 0 := fun i hi t ht => by
    rw [hW]; exact flat_getD row 0 rl 8 i t hi ht
  have RC := fun (P : Nat → Nat) => row_call87 F hp fw mx L12f.img170 SC B (dg.map UInt8.toNat) sig hd' hB hs hcd hk
    Bh Z Bc c M P A hZ hC hR hbit err
  let cd := F.toEnv.cd
  -- row 0
  obtain ⟨o0, hc0, hr0⟩ := RC M 0 0x442 0xa4 0xe7a4 (by decide) rfl rfl rfl (fun _ _ _ => rfl)
  have l0 : o0.length = 128 := by
    have := congrArg List.length hr0; rw [List.length_map] at this; exact this.trans (rl 0)
  have r0 := tMx0 F hp hh fw mx C o0 S M 3080 buf (by decide +kernel) hc0
  let P1 := writeMem (rowMem87 cd M 0x442 0xa4 0xe7a4) (322 + 128 * 0) (o0.take 128)
  have I1 : Inv87 M W 1 P1 := inv87_step cd M W 0 M (inv87_0 M W) (by decide) _ _ _ o0 (row 0) hr0 (rl 0) (hWg 0 (by decide))
  let g0 := wand (if o0.length = 128 then 1 else 0) 1
  -- row 1
  obtain ⟨o1, hc1, hr1⟩ := RC P1 1 0x462 0x1d84 0xebc4 (by decide) rfl rfl rfl I1.hi
  have l1 : o1.length = 128 := by
    have := congrArg List.length hr1; rw [List.length_map] at this; exact this.trans (rl 1)
  have r1 := tMx1 F hp hh fw mx C mx hp o1 S P1 o0.length o0 hc1
  let P2 := writeMem (rowMem87 cd P1 0x462 0x1d84 0xebc4) (322 + 128 * 1) (o1.take 128)
  have I2 : Inv87 M W 2 P2 := inv87_step cd M W 1 P1 I1 (by decide) _ _ _ o1 (row 1) hr1 (rl 1) (hWg 1 (by decide))
  let g1 := wand (if o1.length = 128 then 1 else 0) (wand 1 g0)
  -- row 2
  obtain ⟨o2, hc2, hr2⟩ := RC P2 2 0x482 0x3a64 0xefe4 (by decide) rfl rfl rfl I2.hi
  have l2 : o2.length = 128 := by
    have := congrArg List.length hr2; rw [List.length_map] at this; exact this.trans (rl 2)
  have r2 := tMx2 F hp hh fw mx C g0 mx hp o2 S P2 o1.length o1 hc2
  let P3 := writeMem (rowMem87 cd P2 0x482 0x3a64 0xefe4) (322 + 128 * 2) (o2.take 128)
  have I3 : Inv87 M W 3 P3 := inv87_step cd M W 2 P2 I2 (by decide) _ _ _ o2 (row 2) hr2 (rl 2) (hWg 2 (by decide))
  let g2 := wand (if o2.length = 128 then 1 else 0) (wand 1 g1)
  -- row 3
  obtain ⟨o3, hc3, hr3⟩ := RC P3 3 0x4a2 0x5744 0xf404 (by decide) rfl rfl rfl I3.hi
  have l3 : o3.length = 128 := by
    have := congrArg List.length hr3; rw [List.length_map] at this; exact this.trans (rl 3)
  have r3 := tMx3 F hp hh fw mx C g1 mx hp o3 S P3 o2.length o2 hc3
  let P4 := writeMem (rowMem87 cd P3 0x4a2 0x5744 0xf404) (322 + 128 * 3) (o3.take 128)
  have I4 : Inv87 M W 4 P4 := inv87_step cd M W 3 P3 I3 (by decide) _ _ _ o3 (row 3) hr3 (rl 3) (hWg 3 (by decide))
  let g3 := wand (if o3.length = 128 then 1 else 0) (wand 1 g2)
  -- row 4
  obtain ⟨o4, hc4, hr4⟩ := RC P4 4 0x4c2 0x7424 0xf824 (by decide) rfl rfl rfl I4.hi
  have l4 : o4.length = 128 := by
    have := congrArg List.length hr4; rw [List.length_map] at this; exact this.trans (rl 4)
  have r4 := tMx4 F hp hh fw mx C g2 mx hp o4 S P4 o3.length o3 hc4
  let P5 := writeMem (rowMem87 cd P4 0x4c2 0x7424 0xf824) (322 + 128 * 4) (o4.take 128)
  have I5 : Inv87 M W 5 P5 := inv87_step cd M W 4 P4 I4 (by decide) _ _ _ o4 (row 4) hr4 (rl 4) (hWg 4 (by decide))
  let g4 := wand (if o4.length = 128 then 1 else 0) (wand 1 g3)
  -- row 5
  obtain ⟨o5, hc5, hr5⟩ := RC P5 5 0x4e2 0x9104 0xfc44 (by decide) rfl rfl rfl I5.hi
  have l5 : o5.length = 128 := by
    have := congrArg List.length hr5; rw [List.length_map] at this; exact this.trans (rl 5)
  have r5 := tMx5 F hp hh fw mx C g3 mx hp o5 S P5 o4.length o4 hc5
  let P6 := writeMem (rowMem87 cd P5 0x4e2 0x9104 0xfc44) (322 + 128 * 5) (o5.take 128)
  have I6 : Inv87 M W 6 P6 := inv87_step cd M W 5 P5 I5 (by decide) _ _ _ o5 (row 5) hr5 (rl 5) (hWg 5 (by decide))
  let g5 := wand (if o5.length = 128 then 1 else 0) (wand 1 g4)
  -- row 6
  obtain ⟨o6, hc6, hr6⟩ := RC P6 6 0x502 0xade4 0x10064 (by decide) rfl rfl rfl I6.hi
  have l6 : o6.length = 128 := by
    have := congrArg List.length hr6; rw [List.length_map] at this; exact this.trans (rl 6)
  have r6 := tMx6 F hp hh fw mx C g4 mx hp o6 S P6 o5.length o5 hc6
  let P7 := writeMem (rowMem87 cd P6 0x502 0xade4 0x10064) (322 + 128 * 6) (o6.take 128)
  have I7 : Inv87 M W 7 P7 := inv87_step cd M W 6 P6 I6 (by decide) _ _ _ o6 (row 6) hr6 (rl 6) (hWg 6 (by decide))
  let g6 := wand (if o6.length = 128 then 1 else 0) (wand 1 g5)
  -- row 7
  obtain ⟨o7, hc7, hr7⟩ := RC P7 7 0x522 0xcac4 0x10484 (by decide) rfl rfl rfl I7.hi
  have l7 : o7.length = 128 := by
    have := congrArg List.length hr7; rw [List.length_map] at this; exact this.trans (rl 7)
  have r7 := tMx7 F hp hh fw mx C g5 mx hp o7 S P7 o6.length o6 hc7
  let P8 := writeMem (rowMem87 cd P7 0x522 0xcac4 0x10484) (322 + 128 * 7) (o7.take 128)
  have I8 : Inv87 M W 8 P8 := inv87_step cd M W 7 P7 I7 (by decide) _ _ _ o7 (row 7) hr7 (rl 7) (hWg 7 (by decide))

  -- μ
  let TRB : List Nat := (List.range 64).map fun i => (cd (0x108a4 + i)).toNat
  have hw98 : wordAt (writeMem P8 160 TRB) 128 = 98 := by
    rw [wordAt_eq, ← A.len, wordAt_eq]
    apply L12h.wordN_congr'
    intro t ht
    rw [writeMem_out _ _ _ _ (Or.inl (by omega))]
    exact I8.lo _ (by omega)
  let msg := msgE (decodeBlob .l87 B).tr [] dg
  have hmi := mu_in87 B dg sig hd hB cd hcd M P8 A.z224 A.z225 A.dig I8.lo
  have hcm : F.toEnv.call hp (readMem (writeMem P8 160 TRB) 160 (wordAt (writeMem P8 160 TRB) 128)) =
      some ((shake256 msg 136).map UInt8.toNat) := by
    rw [hw98, helper_shake87 SC helperSpec170_img _ (by rw [L12h.rm_length']; decide)
      (by rw [L12h.rm_length']; decide)]
    rw [hmi, MLDSA.KS.Host.shakeK_shake256]
  have rmu := tMu F hp hh fw mx C g6 hp _ S P8 o7.length o7
    (by simp only [g6, g5, g4, g3, g2, g1, g0, l0, l1, l2, l3, l4, l5, l6, l7, if_true]; decide +kernel)
    (by rw [hw98]; decide +kernel) hcm
  -- μ ‖ w1
  let T := shake256 (shake256 msg 64 ++ W) 136
  let Pmu := writeMem (writeMem P8 160 TRB) 258 (((shake256 msg 136).map UInt8.toNat).take 64)
  have hfi := fin_in87 P8 (shake256 msg 136) (shake256 msg 64) W _ rfl (shake256_take _ _ _ (by decide))
    (shake256_length _ _) Wl TRB (by simp [TRB]) (fun x hx => I8.w x hx)
  have hcf : F.toEnv.call hp (readMem Pmu 258 0x440) = some (T.map UInt8.toNat) := by
    rw [helper_shake87 SC helperSpec170_img _ (by rw [L12h.rm_length']; decide) (by rw [L12h.rm_length']; decide), hfi,
      MLDSA.KS.Host.shakeK_shake256]
  have rfin := tFin F hp hh fw mx C hp (T.map UInt8.toNat) S Pmu ((shake256 msg 136).map UInt8.toNat).length
    ((shake256 msg 136).map UInt8.toNat) (by rw [List.length_map, shake256_length]; decide) hcf
  have rend := tEnd F hp hh fw mx C S (writeMem Pmu 0 ((T.map UInt8.toNat).take 64)) (T.map UInt8.toNat).length
    (T.map UInt8.toNat) (by rw [List.length_map, shake256_length]; decide)
  have hiff := cmp_out87 F.toEnv.cd sig (by omega) SA Pmu T (shake256_length _ _)
  rw [shake256_take _ _ _ (by decide)] at hiff
  rw [MLDSA.KS.Host.rm_mstore, flag_out] at rend
  rw [ite_iff hiff] at rend
  exact run_end (run_trans r0 (run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 (run_trans r5
    (run_trans r6 (run_trans r7 (run_trans rmu rfin))))))))) rend

end L17f
