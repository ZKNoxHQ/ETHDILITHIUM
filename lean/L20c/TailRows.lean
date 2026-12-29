/- SPDX-License-Identifier: MIT
   L20c: the six matrix calls of the accept path (pc 2452 -> 2747) with the free pointer bs and the key's calldata
   offset kb symbolic (L12h's `tail65` rows are the case bs = 258, kb = 132).

   `InvP M W bs i N`: rows 0..i-1 of w1 at bs + 64, the memory below bs + 64 and in [bs + 64 + 128 i, bs + 19312)
   as in M. `rows65P`: the generated pieces `tMx0`..`tMx5` with `row_callP`. -/
import L20c.Rows
import L20c.Paths

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Wire L12 L12b L12g L12h

/-- The memory between the matrix calls (P-generic `L12h.Inv`). -/
structure InvP (M : Nat → Nat) (W : List UInt8) (bs i : Nat) (N : Nat → Nat) : Prop where
  lo : ∀ x, x < bs + 64 → N x = M x
  hi : ∀ x, bs + 64 + 128 * i ≤ x → x < bs + 19312 → N x = M x
  w : ∀ x, x < 128 * i → N (bs + 64 + x) % 256 = (W.getD x 0).toNat

theorem invP0 (M : Nat → Nat) (W : List UInt8) (bs : Nat) : InvP M W bs 0 M :=
  ⟨fun _ _ => rfl, fun _ _ _ => rfl, fun x h => absurd h (by omega)⟩

theorem invP_step (cd : Nat → UInt8) (M : Nat → Nat) (W : List UInt8) (bs i : Nat) (N : Nat → Nat)
    (I : InvP M W bs i N) (hi6 : i < 6) (ko to ha : Nat) (out : List Nat) (row : List UInt8)
    (hrow : out.map UInt8.ofNat = row) (hl : row.length = 128)
    (hW : ∀ t, t < 128 → W.getD (128 * i + t) 0 = row.getD t 0) :
    InvP M W bs (i + 1) (writeMem (rowMemP cd N bs ko to ha) (bs + 64 + 128 * i) (out.take 128)) := by
  have ol : out.length = 128 := by rw [← hl, ← hrow, List.length_map]
  have tl : (out.take 128).length = 128 := by rw [List.length_take]; omega
  refine ⟨fun x hx => ?_, fun x h1 h2 => ?_, fun x hx => ?_⟩
  · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMemP_low _ _ _ _ _ _ _ (by omega)]; exact I.lo x hx
  · rw [writeMem_out _ _ _ _ (Or.inr (by rw [tl]; omega)), rowMemP_low _ _ _ _ _ _ _ h2]; exact I.hi x (by omega) h2
  · by_cases h : x < 128 * i
    · rw [writeMem_out _ _ _ _ (Or.inl (by omega)), rowMemP_low _ _ _ _ _ _ _ (by omega)]; exact I.w x h
    · obtain ⟨t, rfl⟩ : ∃ t, x = 128 * i + t := ⟨x - 128 * i, by omega⟩
      rw [show bs + 64 + (128 * i + t) = bs + 64 + 128 * i + t by omega, writeMem_in _ _ _ _ (by rw [tl]; omega),
        MLDSA.KS.Host.getD_take' _ _ _ _ (by omega), hW t (by omega), ← hrow, MLDSA.KS.Host.getD_map_ofNat,
        toNat_ofNat_mod]

theorem wm_ltR (M : Nat → Nat) (b : Nat) (L : List Nat) {lo : Nat} (hM : ∀ x, lo ≤ x → M x < 256)
    (hL : ∀ v ∈ L, v < 256) : ∀ x, lo ≤ x → writeMem M b L x < 256 := by
  intro x hx
  by_cases h : b ≤ x ∧ x < b + L.length
  · rw [MLDSA.KS.Q.wm_in _ _ _ _ h.1 h.2]; exact L12h.getD_lt256 L hL _
  · rw [MLDSA.KS.Q.wm_out _ _ _ _ (by omega)]; exact hM x hx

theorem ms_ltR (M : Nat → Nat) (b v : Nat) {lo : Nat} (hM : ∀ x, lo ≤ x → M x < 256) :
    ∀ x, lo ≤ x → mstore M b v x < 256 := by
  intro x hx
  unfold mstore
  split
  · exact Nat.mod_lt _ (by decide)
  · exact hM x hx

theorem copy_lt (cd : Nat → UInt8) (n a : Nat) : ∀ v ∈ (List.range n).map (fun i => (cd (a + i)).toNat), v < 256 := by
  intro v hv
  simp only [List.mem_map] at hv
  obtain ⟨_, _, rfl⟩ := hv
  exact UInt8.toNat_lt _

/-- The rows keep the memory bytes from bs + 16232 on. -/
theorem rowB (cd : Nat → UInt8) (N : Nat → Nat) (bs ko to ha i : Nat) (hi : i < 6) (o : List Nat)
    (hN : ∀ x, bs + 16232 ≤ x → N x < 256) :
    ∀ x, bs + 16232 ≤ x → writeMem (rowMemP cd N bs ko to ha) (bs + 64 + 128 * i) (o.take 128) x < 256 := by
  intro x hx
  rw [writeMem_out _ _ _ _ (Or.inr (by have := List.length_take_le 128 o; omega))]
  unfold rowMemP
  exact wm_ltR _ _ _ (ms_ltR _ _ _ (wm_ltR _ _ _ hN (copy_lt _ _ _))) (copy_lt _ _ _) x hx

/-- **The six matrix calls, P-generic**: from pc 2452 (answer of the forward call on c) to pc 2747, with the rows of
    w1 = `wE` at bs + 64 (`InvP … 6`). -/
theorem rows65P (F : Env3) (hp hh fw mx : Nat) (C : VCode65 F hp hh fw mx) (SC : SubCalls65 F hp fw mx L12f.img170)
    (B : List UInt8) (sig : Bytes) (hB : B.length = 38112) (hs : sig.length = 3309)
    (kb sg : Nat) (hkb : kb < 2^32) (hblob : ∀ k, k < 38112 → (F.toEnv.cd (kb + k)).toNat = (B.getD k 0).toNat)
    (SA : MLDSA.KS.Host.SigAt F.toEnv.cd sg sig)
    (hk : KeyBound .l65 B) (bs : Nat) (hbs : bs < 3 * 2^30) (Bh : List Nat) (Z : Nat → List Nat) (Bc : List Nat)
    (c : Poly) (M : Nat → Nat) (A : RowsAt bs Bh Z Bc M)
    (hZ : ∀ j, j < 5 → FwdOut65 (Z j) (fun k => (transformE false (MLDSA.KS.Dec.zcoef (cdOfL (polyIn F.toEnv.cd sg j)))).getD k 0))
    (hC : FwdOut65 Bc (fun k => (transformE false c).getD k 0))
    (hR : Rows) (hbit : ∀ r, r < 6 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k)
    (err : PhaseError) (y5 y6 y7 : Nat) (S buf : List Nat) (hMb : ∀ x, bs + 16232 ≤ x → M x < 256) :
    ∃ (N : Nat → Nat) (fl : Nat) (o : List Nat),
      Run F ⟨2452, 1 :: (bs + 832) :: (bs + 640) :: kb :: hp :: bs :: y5 :: y6 :: y7 :: S, M, 3080⟩ buf
        ⟨2747, 1 :: fl :: kb :: hp :: bs :: y5 :: y6 :: y7 :: S, N, o.length⟩ o ∧
      (if (wand (if o.length = 128 then 1 else 0) (wand 1 fl)) = 0 then 1 else 0) = 0 ∧
      InvP M (wE .l65 (decodeBlob .l65 B) (fields .l65 sig) hR c err) bs 6 N ∧ (∀ x, bs + 16232 ≤ x → N x < 256) := by
  let row : Nat → List UInt8 :=
    evmRow .l65 (decodeBlob .l65 B) (responseE .l65 (fields .l65 sig)) (transformE false c) hR err
  have rl : ∀ i, (row i).length = 128 := fun i => by simp [row, evmRow, emitLE]; rfl
  let W := wE .l65 (decodeBlob .l65 B) (fields .l65 sig) hR c err
  have hW : W = (List.range 6).flatMap row := rfl
  have hWg : ∀ i, i < 6 → ∀ t, t < 128 → W.getD (128 * i + t) 0 = (row i).getD t 0 := fun i hi t ht => by
    rw [hW]; exact flat_getD row 0 rl 6 i t hi ht
  have RC := fun (N : Nat → Nat) => row_callP F hp fw mx SC B sig hB hs kb sg hblob SA hk bs Bh Z Bc c M N A hZ hC
    hR hbit err
  let cd := F.toEnv.cd
  have a1 : wadd bs 0x4b70 = bs + 19312 := by dw
  have a2 : wadd bs 0x6030 = bs + 24624 := by dw
  have a3 : wadd bs 64 = bs + 64 + 128 * 0 := by dw
  have k0 : wadd kb 0x7be0 = kb + 31712 := by dw
  -- row 0
  obtain ⟨o0, hc0, hr0⟩ := RC M 0 kb (kb + 31712) (bs + 640) (by decide) (by omega) (by omega) (by omega)
    (fun _ _ _ => rfl)
  have l0 : o0.length = 128 := by
    have := congrArg List.length hr0; rw [List.length_map] at this; exact this.trans (rl 0)
  have r0 := tMx0 F hp hh fw mx C (bs + 832) (bs + 640) kb hp bs y5 y6 y7 S M 3080 buf o0
    (by decide +kernel) (by rw [a1, a2, k0]; exact hc0)
  rw [a1, a2, a3, k0] at r0
  let P1 := writeMem (rowMemP cd M bs kb (kb + 31712) (bs + 640)) (bs + 64 + 128 * 0) (o0.take 128)
  have I1 : InvP M W bs 1 P1 := invP_step cd M W bs 0 M (invP0 M W bs) (by decide) _ _ _ o0 (row 0) hr0 (rl 0)
    (hWg 0 (by decide))
  -- row 1
  obtain ⟨o1, hc1, hr1⟩ := RC P1 1 (kb + 5280) (kb + 32768) (bs + 672) (by decide) (by omega) (by omega) (by omega) I1.hi
  have l1 : o1.length = 128 := by
    have := congrArg List.length hr1; rw [List.length_map] at this; exact this.trans (rl 1)
  have r1 := tMx1 F hp hh fw mx C 0x400 mx (bs + 832) 0x60f0 (bs + 24624) 128 (bs + 19312) kb hp bs y5 y6 y7 S P1 o0.length o0 o1 (by rw [show wadd kb 0x14a0 = kb + 5280 by dw, show wadd bs 672 = bs + 672 by dw, show wadd kb 0x8000 = kb + 32768 by dw]; exact hc1)
  rw [show wadd kb 0x14a0 = kb + 5280 by dw, show wadd bs 672 = bs + 672 by dw, show wadd kb 0x8000 = kb + 32768 by dw, show wadd bs 192 = bs + 64 + 128 * 1 by dw] at r1
  let P2 := writeMem (rowMemP cd P1 bs (kb + 5280) (kb + 32768) (bs + 672)) (bs + 64 + 128 * 1) (o1.take 128)
  have I2 : InvP M W bs 2 P2 := invP_step cd M W bs 1 P1 I1 (by decide) _ _ _ o1 (row 1) hr1 (rl 1)
    (hWg 1 (by decide))
  -- row 2
  obtain ⟨o2, hc2, hr2⟩ := RC P2 2 (kb + 10560) (kb + 33824) (bs + 704) (by decide) (by omega) (by omega) (by omega) I2.hi
  have l2 : o2.length = 128 := by
    have := congrArg List.length hr2; rw [List.length_map] at this; exact this.trans (rl 2)
  have r2 := tMx2 F hp hh fw mx C (wand (if o0.length = 128 then 1 else 0) 1) 0x400 mx (bs + 832) 0x60f0 (bs + 24624) 128 (bs + 19312) kb hp bs y5 y6 y7 S P2 o1.length o1 o2 (by rw [show wadd kb 0x2940 = kb + 10560 by dw, show wadd bs 704 = bs + 704 by dw, show wadd kb 0x8420 = kb + 33824 by dw]; exact hc2)
  rw [show wadd kb 0x2940 = kb + 10560 by dw, show wadd bs 704 = bs + 704 by dw, show wadd kb 0x8420 = kb + 33824 by dw, show wadd bs 320 = bs + 64 + 128 * 2 by dw] at r2
  let P3 := writeMem (rowMemP cd P2 bs (kb + 10560) (kb + 33824) (bs + 704)) (bs + 64 + 128 * 2) (o2.take 128)
  have I3 : InvP M W bs 3 P3 := invP_step cd M W bs 2 P2 I2 (by decide) _ _ _ o2 (row 2) hr2 (rl 2)
    (hWg 2 (by decide))
  -- row 3
  obtain ⟨o3, hc3, hr3⟩ := RC P3 3 (kb + 15840) (kb + 34880) (bs + 736) (by decide) (by omega) (by omega) (by omega) I3.hi
  have l3 : o3.length = 128 := by
    have := congrArg List.length hr3; rw [List.length_map] at this; exact this.trans (rl 3)
  have r3 := tMx3 F hp hh fw mx C (wand (if o1.length = 128 then 1 else 0) (wand 1 (wand (if o0.length = 128 then 1 else 0) 1))) (bs + 24624) 0x400 mx (bs + 832) 0x60f0 (bs + 704) 128 (bs + 19312) kb hp bs y5 y6 y7 S P3 o2.length o2 o3 (by rw [show wadd kb 0x3de0 = kb + 15840 by dw, show wadd bs 736 = bs + 736 by dw, show wadd kb 0x8840 = kb + 34880 by dw]; exact hc3)
  rw [show wadd kb 0x3de0 = kb + 15840 by dw, show wadd bs 736 = bs + 736 by dw, show wadd kb 0x8840 = kb + 34880 by dw, show wadd bs 448 = bs + 64 + 128 * 3 by dw] at r3
  let P4 := writeMem (rowMemP cd P3 bs (kb + 15840) (kb + 34880) (bs + 736)) (bs + 64 + 128 * 3) (o3.take 128)
  have I4 : InvP M W bs 4 P4 := invP_step cd M W bs 3 P3 I3 (by decide) _ _ _ o3 (row 3) hr3 (rl 3)
    (hWg 3 (by decide))
  -- row 4
  obtain ⟨o4, hc4, hr4⟩ := RC P4 4 (kb + 21120) (kb + 35936) (bs + 768) (by decide) (by omega) (by omega) (by omega) I4.hi
  have l4 : o4.length = 128 := by
    have := congrArg List.length hr4; rw [List.length_map] at this; exact this.trans (rl 4)
  have r4 := tMx4 F hp hh fw mx C (wand (if o2.length = 128 then 1 else 0) (wand 1 (wand (if o1.length = 128 then 1 else 0) (wand 1 (wand (if o0.length = 128 then 1 else 0) 1))))) (bs + 24624) 0x400 mx (bs + 832) 0x60f0 (bs + 704) 128 (bs + 19312) kb hp bs y5 y6 y7 S P4 o3.length o3 o4 (by rw [show wadd kb 0x5280 = kb + 21120 by dw, show wadd bs 768 = bs + 768 by dw, show wadd kb 0x8c60 = kb + 35936 by dw]; exact hc4)
  rw [show wadd kb 0x5280 = kb + 21120 by dw, show wadd bs 768 = bs + 768 by dw, show wadd kb 0x8c60 = kb + 35936 by dw, show wadd bs 576 = bs + 64 + 128 * 4 by dw] at r4
  let P5 := writeMem (rowMemP cd P4 bs (kb + 21120) (kb + 35936) (bs + 768)) (bs + 64 + 128 * 4) (o4.take 128)
  have I5 : InvP M W bs 5 P5 := invP_step cd M W bs 4 P4 I4 (by decide) _ _ _ o4 (row 4) hr4 (rl 4)
    (hWg 4 (by decide))
  -- row 5
  obtain ⟨o5, hc5, hr5⟩ := RC P5 5 (kb + 26400) (kb + 36992) (bs + 800) (by decide) (by omega) (by omega) (by omega) I5.hi
  have l5 : o5.length = 128 := by
    have := congrArg List.length hr5; rw [List.length_map] at this; exact this.trans (rl 5)
  have r5 := tMx5 F hp hh fw mx C (wand (if o3.length = 128 then 1 else 0) (wand 1 (wand (if o2.length = 128 then 1 else 0) (wand 1 (wand (if o1.length = 128 then 1 else 0) (wand 1 (wand (if o0.length = 128 then 1 else 0) 1))))))) (bs + 24624) 0x400 mx (bs + 832) 0x60f0 (bs + 704) 128 (bs + 19312) kb hp bs y5 y6 y7 S P5 o4.length o4 o5 (by rw [show wadd kb 0x6720 = kb + 26400 by dw, show wadd bs 800 = bs + 800 by dw, show wadd kb 0x9080 = kb + 36992 by dw]; exact hc5)
  rw [show wadd kb 0x6720 = kb + 26400 by dw, show wadd bs 800 = bs + 800 by dw, show wadd kb 0x9080 = kb + 36992 by dw] at r5
  have I6 := invP_step cd M W bs 5 P5 I5 (by decide) (kb + 26400) (kb + 36992) (bs + 800) o5 (row 5) hr5 (rl 5) (hWg 5 (by decide))
  have B1 := rowB cd M bs kb (kb + 31712) (bs + 640) 0 (by decide) o0 hMb
  have B2 := rowB cd P1 bs (kb + 5280) (kb + 32768) (bs + 672) 1 (by decide) o1 B1
  have B3 := rowB cd P2 bs (kb + 10560) (kb + 33824) (bs + 704) 2 (by decide) o2 B2
  have B4 := rowB cd P3 bs (kb + 15840) (kb + 34880) (bs + 736) 3 (by decide) o3 B3
  have B5 := rowB cd P4 bs (kb + 21120) (kb + 35936) (bs + 768) 4 (by decide) o4 B4
  have B6 := rowB cd P5 bs (kb + 26400) (kb + 36992) (bs + 800) 5 (by decide) o5 B5
  rw [show bs + 64 + 128 * 5 = bs + 704 by omega] at I6 B6
  refine ⟨_, _, o5, run_trans r0 (run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 r5)))), ?_, I6, B6⟩
  simp only [l0, l1, l2, l3, l4, l5, if_true]
  decide

end L20c
