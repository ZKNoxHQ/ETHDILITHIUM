/- SPDX-License-Identifier: MIT
   L20e: the tail run of the context entry of the generic ML-DSA-87 verifier (pc 3493 -> RETURN), free pointer P
   symbolic: the eight matrix calls in the generic clone (`rowsG`, P ≠ 258) and in the clone specialised to
   P = 258 (`rowsK`), μ by the helper when the transcript is not 800 bytes long (`muG`, `muK`), the helper on
   μ ‖ w1 and the comparison with c~ (`finRun`). -/
import L20e.QRow
import L20e.PathsT

set_option autoImplicit false

namespace L20e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L17b L17f
open L12g (FwdOut65)
open L12b (KeyBound)
open L12h (flat_len flat_getD ite_iff helperSpec170_img)

theorem wsub_ne (a b : Nat) (ha : a < 2^64) (hb : b < 2^64) (h : a ≠ b) : wsub a b ≠ 0 := by
  unfold wsub W
  rw [Nat.mod_eq_of_lt (show b < 2^256 by omega)]
  intro h0
  by_cases hab : b ≤ a
  · rw [show a + (2^256 - b) = (a - b) + 2^256 * 1 by omega, Nat.add_mul_mod_self_left,
      Nat.mod_eq_of_lt (by omega)] at h0
    omega
  · rw [Nat.mod_eq_of_lt (by omega)] at h0
    omega

section
variable {F : Env3} {hp hh fw mx : Nat} {hc : List UInt8}

/-- The common hypotheses of the rows. -/
structure RowCtx (F : Env3) (hp fw mx : Nat) (hc : List UInt8) (B : List UInt8) (sig : Bytes) (P sg : Nat)
    (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (c : Poly) (M : Nat → Nat) (hR : Rows) : Prop where
  SC : SubCalls87 F hp fw mx hc
  hB : B.length = 67680
  hs : sig.length = 4627
  hblob : ∀ k, k < 67680 → (F.toEnv.cd (164 + k)).toNat = (B.getD k 0).toNat
  SA : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig
  hk : KeyBound .l87 B
  A : At3493P P Bh Z Bc M
  hZ : ∀ j, j < 7 → ZOkP F.toEnv.cd sg j (Z j)
  hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0)
  hbit : ∀ r, r < 8 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k

set_option maxRecDepth 200000 in
/-- **The eight matrix calls, generic clone** (P ≠ 258), from pc 3493 to pc 4626. -/
theorem rowsG {P : Nat} [hQ : PB P] (C : VCode87 F hp hh fw mx) {B : List UInt8} {sig : Bytes} {sg : Nat}
    {Bh : List Nat} {Z : Nat → List Nat} {Bc : List Nat} {c : Poly} {M : Nat → Nat} {hR : Rows}
    (X : RowCtx F hp fw mx hc B sig P sg Bh Z Bc c M hR) (err : PhaseError) (S buf : List Nat) (h258 : P ≠ 258) :
    ∃ (Pm : Nat → Nat) (o : List Nat) (g : Nat), InvP P M (wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err) 8 Pm ∧
      o.length = 128 ∧ g = 1 ∧
      Run F ⟨3493, 1 :: (P + 1088) :: (P + 832) :: 164 :: hp :: P :: sg :: 576 :: 128 :: 0x67874cf :: S, M, 3080⟩ buf
        ⟨4626, 1 :: g :: 164 :: hp :: P :: sg :: 576 :: 128 :: 0x67874cf :: S, Pm, o.length⟩ o := by
  have hP : P < 2^64 := by qo
  let row : Nat → List UInt8 :=
    evmRow .l87 (decodeBlob .l87 B) (responseE .l87 (fields .l87 sig)) (transformE false c) hR err
  have rl : ∀ i, (row i).length = 128 := fun i => by simp [row, evmRow, emitLE]; rfl
  let W := wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err
  have hW : W = (List.range 8).flatMap row := rfl
  have hWg : ∀ i, i < 8 → ∀ t, t < 128 → W.getD (128 * i + t) 0 = (row i).getD t 0 := fun i hi t ht => by
    rw [hW]; exact flat_getD row 0 rl 8 i t hi ht
  have RC := fun (Pm : Nat → Nat) => rowCallP F hp fw mx hc X.SC B X.hB sig X.hs P sg X.hblob X.SA X.hk Bh Z Bc c M Pm
    X.A X.hZ X.hC hR X.hbit err
  let cd := F.toEnv.cd
  have ln : ∀ (o : List Nat) (i : Nat), o.map UInt8.ofNat = row i → o.length = 128 := fun o i h => by
    have := congrArg List.length h; rw [List.length_map] at this; exact this.trans (rl i)
  -- row 0
  obtain ⟨o0, hc0, hr0⟩ := RC M 0 (P + 832) 196 0xe7c4 (by decide) (by omega) (by decide) (by decide)
    (fun _ _ _ => rfl)
  have r0 := tG0 F hp hh fw mx C P hP sg o0 S M 3080 buf (by decide +kernel) (wsub_ne P 258 hP (by decide) h258) hc0
  let P1 := writeMem (rowMemP cd M P (P + 832) 196 0xe7c4) (P + 64) (o0.take 128)
  have I1 : InvP P M W 1 P1 := invP_step cd P M W 0 M (invP_0 P M W) (by decide) _ _ _ _ (by omega) o0 (row 0) hr0
    (rl 0) (hWg 0 (by decide))
  -- row 1
  obtain ⟨o1, hc1, hr1⟩ := RC P1 1 (P + 864) 0x1da4 0xebe4 (by decide) (by omega) (by decide) (by decide) I1.hi
  have r1 := tG1 F hp hh fw mx C P hP sg o1 S P1 o0.length o0 hc1
  let g0 := wand (if o0.length = 128 then 1 else 0) 1
  let P2 := writeMem (rowMemP cd P1 P (P + 864) 0x1da4 0xebe4) (P + 192) (o1.take 128)
  have I2 : InvP P M W 2 P2 := invP_step cd P M W 1 P1 I1 (by decide) _ _ _ _ (by omega) o1 (row 1) hr1 (rl 1)
    (hWg 1 (by decide))
  -- row 2
  obtain ⟨o2, hc2, hr2⟩ := RC P2 2 (P + 896) 0x3a84 0xf004 (by decide) (by omega) (by decide) (by decide) I2.hi
  have r2 := tG2 F hp hh fw mx C P hP sg g0 o2 S P2 o1.length o1 hc2
  let g1 := wand (if 128 = o1.length then 1 else 0) (wand 1 g0)
  let P3 := writeMem (rowMemP cd P2 P (P + 896) 0x3a84 0xf004) (P + 320) (o2.take 128)
  have I3 : InvP P M W 3 P3 := invP_step cd P M W 2 P2 I2 (by decide) _ _ _ _ (by omega) o2 (row 2) hr2 (rl 2)
    (hWg 2 (by decide))
  -- row 3
  obtain ⟨o3, hc3, hr3⟩ := RC P3 3 (P + 928) 0x5764 0xf424 (by decide) (by omega) (by decide) (by decide) I3.hi
  have r3 := tG3 F hp hh fw mx C P hP sg g1 o3 S P3 o2.length o2 hc3
  let g2 := wand (if 128 = o2.length then 1 else 0) (wand 1 g1)
  let P4 := writeMem (rowMemP cd P3 P (P + 928) 0x5764 0xf424) (P + 448) (o3.take 128)
  have I4 : InvP P M W 4 P4 := invP_step cd P M W 3 P3 I3 (by decide) _ _ _ _ (by omega) o3 (row 3) hr3 (rl 3)
    (hWg 3 (by decide))
  -- row 4
  obtain ⟨o4, hc4, hr4⟩ := RC P4 4 (P + 960) 0x7444 0xf844 (by decide) (by omega) (by decide) (by decide) I4.hi
  have r4 := tG4 F hp hh fw mx C P hP sg g2 o4 S P4 o3.length o3 hc4
  let g3 := wand (if 128 = o3.length then 1 else 0) (wand 1 g2)
  let P5 := writeMem (rowMemP cd P4 P (P + 960) 0x7444 0xf844) (P + 576) (o4.take 128)
  have I5 : InvP P M W 5 P5 := invP_step cd P M W 4 P4 I4 (by decide) _ _ _ _ (by omega) o4 (row 4) hr4 (rl 4)
    (hWg 4 (by decide))
  -- row 5
  obtain ⟨o5, hc5, hr5⟩ := RC P5 5 (P + 992) 0x9124 0xfc64 (by decide) (by omega) (by decide) (by decide) I5.hi
  have r5 := tG5 F hp hh fw mx C P hP sg g3 o5 S P5 o4.length o4 hc5
  let g4 := wand (if 128 = o4.length then 1 else 0) (wand 1 g3)
  let P6 := writeMem (rowMemP cd P5 P (P + 992) 0x9124 0xfc64) (P + 704) (o5.take 128)
  have I6 : InvP P M W 6 P6 := invP_step cd P M W 5 P5 I5 (by decide) _ _ _ _ (by omega) o5 (row 5) hr5 (rl 5)
    (hWg 5 (by decide))
  -- row 6
  obtain ⟨o6, hc6, hr6⟩ := RC P6 6 (P + 0x400) 0xae04 0x10084 (by decide) (by omega) (by decide) (by decide) I6.hi
  have r6 := tG6 F hp hh fw mx C P hP sg g4 o6 S P6 o5.length o5 hc6
  let g5 := wand (if 128 = o5.length then 1 else 0) (wand 1 g4)
  let P7 := writeMem (rowMemP cd P6 P (P + 0x400) 0xae04 0x10084) (P + 832) (o6.take 128)
  have I7 : InvP P M W 7 P7 := invP_step cd P M W 6 P6 I6 (by decide) _ _ _ _ (by omega) o6 (row 6) hr6 (rl 6)
    (hWg 6 (by decide))
  -- row 7
  obtain ⟨o7, hc7, hr7⟩ := RC P7 7 (P + 0x420) 0xcae4 0x104a4 (by decide) (by omega) (by decide) (by decide) I7.hi
  have r7 := tG7 F hp hh fw mx C P hP sg g5 o7 S P7 o6.length o6 hc7
  let P8 := writeMem (rowMemP cd P7 P (P + 0x420) 0xcae4 0x104a4) (P + 960) (o7.take 128)
  have I8 : InvP P M W 8 P8 := invP_step cd P M W 7 P7 I7 (by decide) _ _ _ _ (by omega) o7 (row 7) hr7 (rl 7)
    (hWg 7 (by decide))
  have l0 := ln o0 0 hr0
  have l1 := ln o1 1 hr1
  have l2 := ln o2 2 hr2
  have l3 := ln o3 3 hr3
  have l4 := ln o4 4 hr4
  have l5 := ln o5 5 hr5
  have l6 := ln o6 6 hr6
  have l7 := ln o7 7 hr7
  refine ⟨P8, o7, _, I8, l7, ?_, run_trans r0 (run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 (run_trans r5
    (run_trans r6 r7))))))⟩
  simp only [g0, g1, g2, g3, g4, g5, l0, l1, l2, l3, l4, l5, l6, if_true]
  decide

set_option maxRecDepth 200000 in
/-- **The eight matrix calls, clone specialised to P = 258**, from pc 3493 to pc 3913. -/
theorem rowsK (C : VCode87 F hp hh fw mx) {B : List UInt8} {sig : Bytes} {sg : Nat}
    {Bh : List Nat} {Z : Nat → List Nat} {Bc : List Nat} {c : Poly} {M : Nat → Nat} {hR : Rows}
    (X : RowCtx F hp fw mx hc B sig 258 sg Bh Z Bc c M hR) (err : PhaseError) (S buf : List Nat) :
    ∃ (Pm : Nat → Nat) (o : List Nat) (g : Nat), InvP 258 M (wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err) 8 Pm ∧
      o.length = 128 ∧ g = 1 ∧
      Run F ⟨3493, 1 :: 1346 :: 1090 :: 164 :: hp :: 258 :: sg :: 576 :: 128 :: 0x67874cf :: S, M, 3080⟩ buf
        ⟨3913, 1 :: g :: 164 :: hp :: 258 :: sg :: 576 :: 128 :: 0x67874cf :: S, Pm, o.length⟩ o := by
  let row : Nat → List UInt8 :=
    evmRow .l87 (decodeBlob .l87 B) (responseE .l87 (fields .l87 sig)) (transformE false c) hR err
  have rl : ∀ i, (row i).length = 128 := fun i => by simp [row, evmRow, emitLE]; rfl
  let W := wE .l87 (decodeBlob .l87 B) (fields .l87 sig) hR c err
  have hW : W = (List.range 8).flatMap row := rfl
  have hWg : ∀ i, i < 8 → ∀ t, t < 128 → W.getD (128 * i + t) 0 = (row i).getD t 0 := fun i hi t ht => by
    rw [hW]; exact flat_getD row 0 rl 8 i t hi ht
  have RC := fun (Pm : Nat → Nat) => rowCallP F hp fw mx hc X.SC B X.hB sig X.hs 258 sg X.hblob X.SA X.hk Bh Z Bc c M Pm
    X.A X.hZ X.hC hR X.hbit err
  let cd := F.toEnv.cd
  have ln : ∀ (o : List Nat) (i : Nat), o.map UInt8.ofNat = row i → o.length = 128 := fun o i h => by
    have := congrArg List.length h; rw [List.length_map] at this; exact this.trans (rl i)
  obtain ⟨o0, hc0, hr0⟩ := RC M 0 0x442 196 0xe7c4 (by decide) (by decide) (by decide) (by decide) (fun _ _ _ => rfl)
  have r0 := tK0 F hp hh fw mx C 258 sg o0 S M 3080 buf (by decide +kernel) hc0
  let P1 := writeMem (rowMemP cd M 258 0x442 196 0xe7c4) 322 (o0.take 128)
  have I1 : InvP 258 M W 1 P1 := invP_step cd 258 M W 0 M (invP_0 258 M W) (by decide) _ _ _ _ (by decide) o0 (row 0)
    hr0 (rl 0) (hWg 0 (by decide))
  obtain ⟨o1, hc1, hr1⟩ := RC P1 1 0x462 0x1da4 0xebe4 (by decide) (by decide) (by decide) (by decide) I1.hi
  have r1 := tK1 F hp hh fw mx C sg o1 S P1 o0.length o0 hc1
  let g0 := wand (if o0.length = 128 then 1 else 0) 1
  let P2 := writeMem (rowMemP cd P1 258 0x462 0x1da4 0xebe4) 450 (o1.take 128)
  have I2 : InvP 258 M W 2 P2 := invP_step cd 258 M W 1 P1 I1 (by decide) _ _ _ _ (by decide) o1 (row 1) hr1 (rl 1)
    (hWg 1 (by decide))
  obtain ⟨o2, hc2, hr2⟩ := RC P2 2 0x482 0x3a84 0xf004 (by decide) (by decide) (by decide) (by decide) I2.hi
  have r2 := tK2 F hp hh fw mx C sg g0 o2 S P2 o1.length o1 hc2
  let g1 := wand (if o1.length = 128 then 1 else 0) (wand 1 g0)
  let P3 := writeMem (rowMemP cd P2 258 0x482 0x3a84 0xf004) 578 (o2.take 128)
  have I3 : InvP 258 M W 3 P3 := invP_step cd 258 M W 2 P2 I2 (by decide) _ _ _ _ (by decide) o2 (row 2) hr2 (rl 2)
    (hWg 2 (by decide))
  obtain ⟨o3, hc3, hr3⟩ := RC P3 3 0x4a2 0x5764 0xf424 (by decide) (by decide) (by decide) (by decide) I3.hi
  have r3 := tK3 F hp hh fw mx C sg g1 o3 S P3 o2.length o2 hc3
  let g2 := wand (if o2.length = 128 then 1 else 0) (wand 1 g1)
  let P4 := writeMem (rowMemP cd P3 258 0x4a2 0x5764 0xf424) 706 (o3.take 128)
  have I4 : InvP 258 M W 4 P4 := invP_step cd 258 M W 3 P3 I3 (by decide) _ _ _ _ (by decide) o3 (row 3) hr3 (rl 3)
    (hWg 3 (by decide))
  obtain ⟨o4, hc4, hr4⟩ := RC P4 4 0x4c2 0x7444 0xf844 (by decide) (by decide) (by decide) (by decide) I4.hi
  have r4 := tK4 F hp hh fw mx C sg g2 o4 S P4 o3.length o3 hc4
  let g3 := wand (if o3.length = 128 then 1 else 0) (wand 1 g2)
  let P5 := writeMem (rowMemP cd P4 258 0x4c2 0x7444 0xf844) 834 (o4.take 128)
  have I5 : InvP 258 M W 5 P5 := invP_step cd 258 M W 4 P4 I4 (by decide) _ _ _ _ (by decide) o4 (row 4) hr4 (rl 4)
    (hWg 4 (by decide))
  obtain ⟨o5, hc5, hr5⟩ := RC P5 5 0x4e2 0x9124 0xfc64 (by decide) (by decide) (by decide) (by decide) I5.hi
  have r5 := tK5 F hp hh fw mx C sg g3 o5 S P5 o4.length o4 hc5
  let g4 := wand (if o4.length = 128 then 1 else 0) (wand 1 g3)
  let P6 := writeMem (rowMemP cd P5 258 0x4e2 0x9124 0xfc64) 962 (o5.take 128)
  have I6 : InvP 258 M W 6 P6 := invP_step cd 258 M W 5 P5 I5 (by decide) _ _ _ _ (by decide) o5 (row 5) hr5 (rl 5)
    (hWg 5 (by decide))
  obtain ⟨o6, hc6, hr6⟩ := RC P6 6 0x502 0xae04 0x10084 (by decide) (by decide) (by decide) (by decide) I6.hi
  have r6 := tK6 F hp hh fw mx C sg g4 o6 S P6 o5.length o5 hc6
  let g5 := wand (if o5.length = 128 then 1 else 0) (wand 1 g4)
  let P7 := writeMem (rowMemP cd P6 258 0x502 0xae04 0x10084) 0x442 (o6.take 128)
  have I7 : InvP 258 M W 7 P7 := invP_step cd 258 M W 6 P6 I6 (by decide) _ _ _ _ (by decide) o6 (row 6) hr6 (rl 6)
    (hWg 6 (by decide))
  obtain ⟨o7, hc7, hr7⟩ := RC P7 7 0x522 0xcae4 0x104a4 (by decide) (by decide) (by decide) (by decide) I7.hi
  have r7 := tK7 F hp hh fw mx C sg g5 o7 S P7 o6.length o6 hc7
  let P8 := writeMem (rowMemP cd P7 258 0x522 0xcae4 0x104a4) 0x4c2 (o7.take 128)
  have I8 : InvP 258 M W 8 P8 := invP_step cd 258 M W 7 P7 I7 (by decide) _ _ _ _ (by decide) o7 (row 7) hr7 (rl 7)
    (hWg 7 (by decide))
  have l0 := ln o0 0 hr0
  have l1 := ln o1 1 hr1
  have l2 := ln o2 2 hr2
  have l3 := ln o3 3 hr3
  have l4 := ln o4 4 hr4
  have l5 := ln o5 5 hr5
  have l6 := ln o6 6 hr6
  have l7 := ln o7 7 hr7
  refine ⟨P8, o7, _, I8, l7, ?_, run_trans r0 (run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 (run_trans r5
    (run_trans r6 r7))))))⟩
  simp only [g0, g1, g2, g3, g4, g5, l0, l1, l2, l3, l4, l5, l6, if_true]
  decide

end

end L20e
