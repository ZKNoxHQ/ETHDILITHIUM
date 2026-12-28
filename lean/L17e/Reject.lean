/- SPDX-License-Identifier: MIT
   L17e: the early rejections of the generic ML-DSA-44 verifier and its accepting path up to the challenge seed
   (the ML-DSA-44 instance of L12g/Reject.lean and L12g/Challenge.lean).

   * `frame_early`: on malformed hints (`hintsNoble … = none`) or an out-of-range response (`goodN … = false`) the
     frame returns the failure word; `wallet_early`: nist-lean's `walletCall` answers `walletCode false` there;
     `verifier_early`: the verifier's answer on these inputs is `(walletCall …).bind replyOut`.
   * `frame_challenge`: on well-formed hints and an in-range response, the frame runs from pc 0 to pc 1969, after
     `_prepareChallenge`'s helper call on c~, with the 128-byte hint rows at 962, the forward kernel's NTT of
     response polynomial j at 1090 + 3080 j (`ZOk`) and the first SHAKE256 block of c~ at 15258. -/
import L17e.Early
import MLDSA.KS.Host.Model
import L5f.Model44
set_option autoImplicit false

namespace L17e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q
open L12 (vi_short)
open L12g (vi_sig failW FwdOut65 Helper170Ans)
open L17a (Frame44 VCode44)
open MLDSA.KS.L5e (idxOf44 cntOf44 ZRange44 zcoef44 PolyOf44)
open MLDSA.KS.Host (SigAt bytes_ext slice_getD ofNat_toNat getD_take' getD_drop' getD_range_map)

/-! ### The calldata of the sub-calls and the signature -/

theorem sigAt_vi (B : List UInt8) (dig : List Nat) (hd : dig.length = 32) (hB : B.length = 21216) (sig : Bytes) :
    SigAt (cdOfL (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat))) 21380 sig := by
  intro i hi
  have h := vi_sig (B.map UInt8.toNat) dig hd sig i hi
  rw [List.length_map, hB] at h
  exact UInt8.toNat_inj.mp h

theorem hint_idx (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 2420) (hs : SigAt cd 21380 sig) :
    idxOf44 (cdOfL (hintIn44 cd 21380)) = indices .l44 sig := by
  rw [MLDSA.KS.H44.indices44]
  apply bytes_ext _ _ 80 (Hint.slice_length _ _ _) (by rw [List.length_take, List.length_drop, hl]; rfl)
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((hintIn44 cd 21380).getD (32 + i) 0) = _
  unfold hintIn44
  rw [getD_range_map 116 _ (32 + i) (by omega), ofNat_toNat, getD_take' _ _ _ _ hi, getD_drop',
    show 21380 + 2304 + (32 + i) = 21380 + (2336 + i) by omega, hs _ (by rw [hl]; omega)]

theorem hint_cnt (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 2420) (hs : SigAt cd 21380 sig) :
    cntOf44 (cdOfL (hintIn44 cd 21380)) = counts .l44 sig := by
  rw [MLDSA.KS.H44.counts44]
  apply bytes_ext _ _ 4 (Hint.slice_length _ _ _) (by rw [List.length_drop, hl])
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((hintIn44 cd 21380).getD (112 + i) 0) = _
  unfold hintIn44
  rw [getD_range_map 116 _ (112 + i) (by omega), ofNat_toNat, getD_drop',
    show 21380 + 2304 + (112 + i) = 21380 + (2416 + i) by omega, hs _ (by rw [hl]; omega)]

theorem poly_of (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 2420) (hs : SigAt cd 21380 sig)
    (j : Nat) (hj : j < 4) : PolyOf44 (cdOfL (polyIn44 cd 21380 j)) ((sig.drop 32).take 2304) j := by
  intro i hi
  show UInt8.ofNat ((polyIn44 cd 21380 j).getD (6 + i) 0) = _
  unfold polyIn44
  rw [getD_range_map 582 _ (6 + i) (by omega), ofNat_toNat, getD_take' _ _ _ _ (by omega),
    getD_drop', show 21380 + 26 + 576 * j + (6 + i) = 21380 + (32 + (576 * j + i)) by omega, hs _ (by rw [hl]; omega)]

/-- The range checks of the four forward calls are the norm check of the response. -/
theorem good_iff (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 2420) (hs : SigAt cd 21380 sig) :
    goodN .l44 (fields .l44 sig) = true ↔ ∀ j, j < 4 → ZRange44 (cdOfL (polyIn44 cd 21380 j)) := by
  have zr := fun j (hj : j < 4) => MLDSA.KS.L5e.zrange44_noble _ _ j (poly_of cd sig hl hs j hj)
  rw [MLDSA.KS.H44.fields44]
  unfold goodN
  rw [List.all_eq_true]
  constructor
  · intro h j hj
    apply (zr j hj).mpr
    intro k hk
    exact h (256 * j + k) (List.mem_range.mpr (by show 256 * j + k < 4 * 256; omega))
  · intro h i hi
    have hi' : i < 4 * 256 := List.mem_range.mp hi
    have := (zr (i / 256) (by omega)).mp (h _ (by omega)) (i % 256) (Nat.mod_lt _ (by decide))
    rw [show 256 * (i / 256) + i % 256 = i from Nat.div_add_mod i 256] at this
    exact this

/-! ### The frame -/

/-- **The frame on malformed hints or an out-of-range response returns the failure word.** -/
theorem frame_early (F : Env3) (hp hh fw mx : Nat) (hc : List UInt8) (B : List UInt8) (dig : List Nat) (sig : Bytes)
    (Fr : Frame44 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (SC : SubCalls44 F hp fw mx hc)
    (hd : dig.length = 32) (hB : B.length = 21216) (hs : sig.length = 2420) (hsh : shape .l44 B = true)
    (hbad : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = none ∨ goodN .l44 (fields .l44 sig) = false) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.ret failW) := by
  have SA : SigAt F.toEnv.cd 21380 sig := by rw [Fr.cd]; exact sigAt_vi B dig hd hB sig
  have C := Fr.code
  rw [← hint_idx _ sig hs SA, ← hint_cnt _ sig hs SA] at hbad
  cases hn : hintsNoble .l44 (idxOf44 (cdOfL (hintIn44 F.toEnv.cd 21380))) (cntOf44 (cdOfL (hintIn44 F.toEnv.cd 21380))) with
  | none => exact hint_bad F hp hh fw mx hc B dig sig Fr SC hd hB hs hsh hn
  | some hR =>
    have hg : ¬ ∀ j, j < 4 → ZRange44 (cdOfL (polyIn44 F.toEnv.cd 21380 j)) := by
      rw [← good_iff _ sig hs SA]
      rcases hbad with h | h
      · rw [hn] at h; exact absurd h (by simp)
      · rw [h]; decide
    obtain ⟨Bh, hcB, hBl, -⟩ := fwd_hints_some SC _ (hintIn44_len _ _) hR hn
    have r0 := to_hint F hp hh fw mx B dig sig Fr hd hB hs hsh Bh hcB
    have pl : ∀ j, (polyIn44 F.toEnv.cd 21380 j).length = 582 := fun j => polyIn44_len _ _ _
    have zread := memZ_read F.toEnv.cd Bh
    rcases (Classical.em (ZRange44 (cdOfL (polyIn44 F.toEnv.cd 21380 0)))).symm with g0 | g0
    · have r1 := run_trans r0 (hint_to_z1 F hp hh fw mx C Bh _ hBl (fwd_dec_bad SC _ (pl 0) g0))
      exact run_end r1 (z_bad1 F hp hh fw mx C _)
    obtain ⟨Z0, hc0, hZ0, -⟩ := fwd_dec_good SC _ (pl 0) g0
    have r1 := run_trans r0 (hint_to_z1 F hp hh fw mx C Bh _ hBl hc0)
    have zr1 := zread_keep _ _ zread 1090 (by omega) Z0
    rcases (Classical.em (ZRange44 (cdOfL (polyIn44 F.toEnv.cd 21380 1)))).symm with g1 | g1
    · have r2 := run_trans r1 (z_step2 F hp hh fw mx C _ zr1 Z0 _ hZ0 (fwd_dec_bad SC _ (pl 1) g1))
      exact run_end r2 (z_bad2 F hp hh fw mx C _)
    obtain ⟨Z1, hc1, hZ1, -⟩ := fwd_dec_good SC _ (pl 1) g1
    have r2 := run_trans r1 (z_step2 F hp hh fw mx C _ zr1 Z0 _ hZ0 hc1)
    have zr2 := zread_keep _ _ zr1 4170 (by omega) Z1
    rcases (Classical.em (ZRange44 (cdOfL (polyIn44 F.toEnv.cd 21380 2)))).symm with g2 | g2
    · have r3 := run_trans r2 (z_step3 F hp hh fw mx C _ zr2 Z1 _ hZ1 (fwd_dec_bad SC _ (pl 2) g2))
      exact run_end r3 (z_bad3 F hp hh fw mx C _)
    obtain ⟨Z2, hc2, hZ2, -⟩ := fwd_dec_good SC _ (pl 2) g2
    have r3 := run_trans r2 (z_step3 F hp hh fw mx C _ zr2 Z1 _ hZ1 hc2)
    have zr3 := zread_keep _ _ zr2 7250 (by omega) Z2
    rcases (Classical.em (ZRange44 (cdOfL (polyIn44 F.toEnv.cd 21380 3)))).symm with g3 | g3
    · have r4 := run_trans r3 (z_step4 F hp hh fw mx C _ zr3 Z2 _ hZ2 (fwd_dec_bad SC _ (pl 3) g3))
      exact run_end r4 (z_bad4 F hp hh fw mx C _)
    exfalso
    apply hg
    intro j hj
    rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 by omega) with e | e | e | e <;> subst e <;> assumption

/-- The verifier's answer from its frames' ends (`VerifierModel44S`). -/
theorem call_of_endS {E : Env3} {v hp hh fw mx : Nat} {hc : List UInt8} (M : VerifierModel44S E v hp hh fw mx hc)
    (I : List Nat) (hI : I.length < 2^64) (r : Res) (hr : Halted r)
    (hrun : ∀ F, Frame44 F hp hh fw mx I → SubCalls44 F hp fw mx hc → RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] r) :
    E.toEnv.call v I = L12.resOut r := by
  obtain ⟨F, Fr, SC, hF⟩ := M.frame I hI
  obtain ⟨m', bb, h⟩ := hrun F Fr SC 0
  exact hF r m' bb hr h

theorem shape_len (blob : Bytes) (h : shape .l44 blob = true) : blob.length = 21216 := by
  unfold shape at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  exact h.1.1

/-- **`walletCall` on malformed hints or an out-of-range response** answers `walletCode false`. -/
theorem wallet_early (x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hs : sig.length = 2420) (hsh : shape .l44 blob = true)
    (hbad : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = none ∨ goodN .l44 (fields .l44 sig) = false) :
    walletCall .l44 (fips x y) blob digest sig err a b = some (walletCode false) := by
  unfold walletCall publicCore
  rw [show Level.l44.sigBytes = 2420 by decide, if_neg (by rw [hs]; decide), if_neg (by rw [hsh]; decide),
    if_pos hsh]
  unfold coreWith
  rw [← hints_eq] at hbad
  have hn : goodPacked .l44 (fields .l44 sig) = goodN .l44 (fields .l44 sig) := by
    rw [packed_evm_eq, good_eq]
  rcases hbad with h | h
  · simp [hs, h]
  · cases hh : hintsEvm .l44 (indices .l44 sig) (counts .l44 sig) with
    | none => simp [hs, hh]
    | some hR => simp [hs, hh, hn, h]

/-- **The verifier's answer on malformed hints or an out-of-range response**, from the bytecode and its
    sub-calls. -/
theorem verifier_early (E : Env3) (v hp hh fw mx : Nat) (hc : List UInt8) (M : VerifierModel44S E v hp hh fw mx hc)
    (x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hb : blob.length < 2^32) (hs : sig.length = 2420) (hsh : shape .l44 blob = true)
    (hbad : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = none ∨ goodN .l44 (fields .l44 sig) = false) :
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l44 (fips x y) blob digest sig err a b).bind replyOut := by
  have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
  have hI := vi_short (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) hd
    (by rw [List.length_map]; omega) (by rw [List.length_map]; omega)
  rw [wallet_early x y err a b blob digest sig hs hsh hbad]
  show _ = some (wbytes ((0xffffffff : UInt32).toNat * 2^224))
  exact call_of_endS M _ hI (.ret _) trivial
    (fun F Fr SC => frame_early F hp hh fw mx hc blob _ sig Fr SC hd (shape_len blob hsh) hs hsh hbad)

/-! ### Up to the challenge seed -/

/-- The forward kernel's answer on response polynomial j. -/
def ZOk (cd : Nat → UInt8) (j : Nat) (Z : List Nat) : Prop :=
  FwdOut65 Z (fun k => (transformE false (zcoef44 (cdOfL (polyIn44 cd 21380 j)))).getD k 0)

/-- **From pc 0 to pc 1969** on well-formed hints and an in-range response. -/
theorem frame_challenge (F : Env3) (hp hh fw mx : Nat) (hc : List UInt8) (B : List UInt8) (dig : List Nat)
    (sig : Bytes) (Fr : Frame44 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (SC : SubCalls44 F hp fw mx hc) (HA : Helper170Ans F.toEnv.call hp)
    (hd : dig.length = 32) (hB : B.length = 21216) (hs : sig.length = 2420) (hsh : shape .l44 B = true)
    (hR : Rows) (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hR)
    (hg : goodN .l44 (fields .l44 sig) = true) :
    ∃ Bh Z0 Z1 Z2 Z3 : List Nat, Bh.length = 128 ∧
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => Bh.getD x 0) (32 * r)).testBit k = (hR[r]?.getD (fun _ => false)) k) ∧
      ZOk F.toEnv.cd 0 Z0 ∧ ZOk F.toEnv.cd 1 Z1 ∧ ZOk F.toEnv.cd 2 Z2 ∧ ZOk F.toEnv.cd 3 Z3 ∧
      Run F ⟨0, [], fun _ => 0, 0⟩ []
        ⟨1969, stC fw hp, writeMem (mstore (mstore (memD F.toEnv.cd Bh Z0 Z1 Z2 Z3) 64 21794) 13410 32) 15258
          ((MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).take 136),
          (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)).length⟩
        (MLDSA.KS.Host.shakeK (ctIn F.toEnv.cd)) := by
  have SA : SigAt F.toEnv.cd 21380 sig := by rw [Fr.cd]; exact sigAt_vi B dig hd hB sig
  have C := Fr.code
  rw [← hint_idx _ sig hs SA, ← hint_cnt _ sig hs SA] at hn
  have hz := (good_iff _ sig hs SA).mp hg
  obtain ⟨Bh, hcB, hBl, hBr⟩ := fwd_hints_some SC _ (hintIn44_len _ _) hR hn
  have pl : ∀ j, (polyIn44 F.toEnv.cd 21380 j).length = 582 := fun j => polyIn44_len _ _ _
  obtain ⟨Z0, hc0, hO0⟩ := fwd_dec_good SC _ (pl 0) (hz 0 (by decide))
  obtain ⟨Z1, hc1, hO1⟩ := fwd_dec_good SC _ (pl 1) (hz 1 (by decide))
  obtain ⟨Z2, hc2, hO2⟩ := fwd_dec_good SC _ (pl 2) (hz 2 (by decide))
  obtain ⟨Z3, hc3, hO3⟩ := fwd_dec_good SC _ (pl 3) (hz 3 (by decide))
  have hT := HA.shake (ctIn F.toEnv.cd)
    (fun v hv => by
      obtain ⟨i, _, rfl⟩ := List.mem_map.mp hv
      exact UInt8.toNat_lt _) (by simp [ctIn]) (by simp [ctIn])
  refine ⟨Bh, Z0, Z1, Z2, Z3, hBl, hBr, hO0, hO1, hO2, hO3, ?_⟩
  have r0 := to_hint F hp hh fw mx B dig sig Fr hd hB hs hsh Bh hcB
  have zr0 := memZ_read F.toEnv.cd Bh
  have r1 := run_trans r0 (hint_to_z1 F hp hh fw mx C Bh _ hBl hc0)
  have zr1 := zread_keep _ _ zr0 1090 (by omega) Z0
  have r2 := run_trans r1 (z_step2 F hp hh fw mx C _ zr1 Z0 _ hO0.1 hc1)
  have zr2 := zread_keep _ _ zr1 4170 (by omega) Z1
  have r3 := run_trans r2 (z_step3 F hp hh fw mx C _ zr2 Z1 _ hO1.1 hc2)
  have zr3 := zread_keep _ _ zr2 7250 (by omega) Z2
  have r4 := run_trans r3 (z_step4 F hp hh fw mx C _ zr3 Z2 _ hO2.1 hc3)
  exact run_trans r4 (z_dec F hp hh fw mx C F.toEnv.cd Bh Z0 Z1 Z2 Z3 _ hO3.1 hT)

end L17e
