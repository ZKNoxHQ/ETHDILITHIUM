/- SPDX-License-Identifier: MIT
   L20d: the four matrix calls of the tail of the context entry (pc 2004 -> 2216) for any free pointer q, from the
   generated pieces `cMx0` .. `cMx3` (L20d/PathsT.lean): the rows of w1 land at q + 64 (`Inv q M W 4`). -/
import L20d.TailM
import L20d.PathsT
import L20d.RMem
set_option autoImplicit false

namespace L20d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire
open L12b (KeyBound)
open L12g (FwdOut65)
open L17a (VCode44)
open MLDSA.KS.Q (cdOfL)
open L19b (verifyCtxInput)
open L17e (SubCalls44)
open L20d.J (wa)

/-- **The four matrix calls**: from pc 2004 (after the forward call on c) to pc 2216, the rows of w1 written at
    q + 64, the memory below q + 64 unchanged. -/
theorem rows44 (F : Env3) (hp hh fw mx : Nat) (C : VCode44 F hp hh fw mx) (hc : List UInt8)
    (SC : SubCalls44 F hp fw mx hc) (q : Nat) (hq : q + 2^20 < 2^32)
    (B : List UInt8) (msg ctx : List Nat) (sig : Bytes) (hB : B.length = 21216) (hs : sig.length = 2420)
    (hcd : F.toEnv.cd = cdOfL (verifyCtxInput (B.map UInt8.toNat) msg (sig.map UInt8.toNat) ctx))
    (sg : Nat) (SA : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig)
    (hk : KeyBound .l44 B) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat) (c : Poly) (M : Nat → Nat)
    (A : At2004 q F.toEnv.cd Bh Z Bc M) (hZ : ∀ j, j < 4 → ZOkS F.toEnv.cd sg j (Z j))
    (hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0))
    (hR : Rows) (hbit : ∀ r, r < 4 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k =
      (hR[r]?.getD (fun _ => false)) k)
    (err : PhaseError) (y5 : Nat) (S buf : List Nat) :
    ∃ (M4 : Nat → Nat) (o3 : List Nat),
      Run F ⟨2004, 1 :: (q + 832) :: (q + 704) :: 164 :: hp :: q :: sg :: 573 :: 128 :: y5 :: S, M, 3080⟩ buf
        ⟨2216, 1 :: 1 :: 164 :: hp :: q :: sg :: 573 :: 128 :: y5 :: S, M4, 192⟩ o3 ∧
      Inv q M (wE .l44 (decodeBlob .l44 B) (fields .l44 sig) hR c err) 4 M4 := by
  let row : Nat → List UInt8 :=
    evmRow .l44 (decodeBlob .l44 B) (responseE .l44 (fields .l44 sig)) (transformE false c) hR err
  have rl : ∀ i, (row i).length = 192 := fun i => by simp [row, evmRow, emitLE]; rfl
  let W := wE .l44 (decodeBlob .l44 B) (fields .l44 sig) hR c err
  have hW : W = (List.range 4).flatMap row := rfl
  have hWg : ∀ i, i < 4 → ∀ t, t < 192 → W.getD (192 * i + t) 0 = (row i).getD t 0 := fun i hi t ht => by
    rw [hW]; exact L17e.flat_getD row 0 192 rl 4 i t hi ht
  have RC := fun (P : Nat → Nat) => row_call q F hp fw mx _ SC B msg ctx sig hB hs hcd sg SA hk Bh Z Bc c M P
    A hZ hC hR hbit err
  let cd := F.toEnv.cd
  have k1 : wadd q 0x3f68 = q + 16232 := wa (by omega) (by omega)
  have k2 : wadd q 0x5008 = q + 20488 := wa (by omega) (by omega)
  have k3 : wadd 164 0x4220 = 17092 := by decide
  have k4 : wadd 164 0x1080 = 4388 := by decide
  have k5 : wadd 164 0x4640 = 18148 := by decide
  have k6 : wadd 164 0x2100 = 8612 := by decide
  have k7 : wadd 164 0x4a60 = 19204 := by decide
  have k8 : wadd 164 0x3180 = 12836 := by decide
  have k9 : wadd 164 0x4e80 = 20260 := by decide
  have h0 : wadd q 64 = (q + 64) + 192 * 0 := wa (by omega) (by omega)
  have h1 : wadd q 256 = (q + 64) + 192 * 1 := wa (by omega) (by omega)
  have h2 : wadd q 448 = (q + 64) + 192 * 2 := wa (by omega) (by omega)
  have h3 : wadd q 640 = (q + 64) + 192 * 3 := wa (by omega) (by omega)
  have a1 : wadd q 736 = (q + 704) + 32 * 1 := wa (by omega) (by omega)
  have a2 : wadd q 768 = (q + 704) + 32 * 2 := wa (by omega) (by omega)
  have a3 : wadd q 800 = (q + 704) + 32 * 3 := wa (by omega) (by omega)
  -- row 0
  obtain ⟨o0, hc0, hr0⟩ := RC M 0 164 17092 (q + 704) (by decide) rfl rfl (by omega) (fun _ _ _ => rfl)
  have l0 : o0.length = 192 := by
    have := congrArg List.length hr0; rw [List.length_map] at this; exact this.trans (rl 0)
  have r0 := L20d.T.cMx0 F hp hh fw mx C (q + 832) (q + 704) hp q sg y5 S M 3080 buf o0 (by decide)
    (by rw [k1, k2, k3]; exact hc0)
  rw [k1, k2, k3, h0] at r0
  let P1 := writeMem (rowMem q cd M 164 17092 (q + 704)) ((q + 64) + 192 * 0) (o0.take 192)
  have I1 : Inv q M W 1 P1 :=
    inv_step q cd M W 0 M (inv0 q M W) (by decide) _ _ _ o0 (row 0) hr0 (rl 0) (hWg 0 (by decide))
  -- row 1
  obtain ⟨o1, hc1, hr1⟩ := RC P1 1 4388 18148 ((q + 704) + 32 * 1) (by decide) rfl rfl rfl I1.hi
  have l1 : o1.length = 192 := by
    have := congrArg List.length hr1; rw [List.length_map] at this; exact this.trans (rl 1)
  have r1 := L20d.T.cMx1 F hp hh fw mx C 1 (q + 20488) 0x400 (q + 832) 0x50c8 mx 192 (q + 16232) hp q sg 128 y5 S
    P1 o0.length o0 o1 (by rw [k4, k5, a1]; exact hc1)
  rw [k4, k5, a1, h1] at r1
  let P2 := writeMem (rowMem q cd P1 4388 18148 ((q + 704) + 32 * 1)) ((q + 64) + 192 * 1) (o1.take 192)
  have I2 : Inv q M W 2 P2 :=
    inv_step q cd M W 1 P1 I1 (by decide) _ _ _ o1 (row 1) hr1 (rl 1) (hWg 1 (by decide))
  -- row 2
  obtain ⟨o2, hc2, hr2⟩ := RC P2 2 8612 19204 ((q + 704) + 32 * 2) (by decide) rfl rfl rfl I2.hi
  have l2 : o2.length = 192 := by
    have := congrArg List.length hr2; rw [List.length_map] at this; exact this.trans (rl 2)
  let f1 := wand (if o0.length = 192 then 1 else 0) 1
  have r2 := L20d.T.cMx2 F hp hh fw mx C 1 f1 (q + 20488) 0x400 (q + 832) 0x50c8 mx 192 (q + 16232) hp q sg 128 y5
    S P2 o1.length o1 o2 (by rw [k6, k7, a2]; exact hc2)
  rw [k6, k7, a2, h2] at r2
  let P3 := writeMem (rowMem q cd P2 8612 19204 ((q + 704) + 32 * 2)) ((q + 64) + 192 * 2) (o2.take 192)
  have I3 : Inv q M W 3 P3 :=
    inv_step q cd M W 2 P2 I2 (by decide) _ _ _ o2 (row 2) hr2 (rl 2) (hWg 2 (by decide))
  -- row 3
  obtain ⟨o3, hc3, hr3⟩ := RC P3 3 12836 20260 ((q + 704) + 32 * 3) (by decide) rfl rfl rfl I3.hi
  let f2 := wand (if o1.length = 192 then 1 else 0) (wand 1 f1)
  have r3 := L20d.T.cMx3 F hp hh fw mx C 1 f2 (q + 20488) 0x400 (q + 832) 0x50c8 mx 192 (q + 16232) hp q sg 128 y5
    S P3 o2.length o2 o3 (by rw [k8, k9, a3]; exact hc3)
  rw [k8, k9, a3, h3] at r3
  have l3 : o3.length = 192 := by
    have := congrArg List.length hr3; rw [List.length_map] at this; exact this.trans (rl 3)
  let P4 := writeMem (rowMem q cd P3 12836 20260 ((q + 704) + 32 * 3)) ((q + 64) + 192 * 3) (o3.take 192)
  have I4 : Inv q M W 4 P4 :=
    inv_step q cd M W 3 P3 I3 (by decide) _ _ _ o3 (row 3) hr3 (rl 3) (hWg 3 (by decide))
  have ef : wand (if o2.length = 192 then 1 else 0) (wand 1 f2) = 1 := by
    simp only [f2, f1, l0, l1, l2, if_true]; decide
  have rr := run_trans r0 (run_trans r1 (run_trans r2 r3))
  rw [ef, l3] at rr
  exact ⟨_, o3, rr, I4⟩

end L20d
