/- SPDX-License-Identifier: MIT
   L12g: the early rejections of the generic ML-DSA-65 verifier, from its bytecode and its sub-calls.

   On a 3309-byte signature and a key of the right shape, the verifier first sends the hint section to the forward
   kernel and then the five response polynomials. When the hints are malformed (`hintsEvm … = none`) or a
   coefficient of the response is out of range (`goodPacked … = false`), nist-lean's `walletCall` answers
   `walletCode false` and the frame returns the failure word:

   * `wallet_early`: `walletCall … = some (walletCode false)` on these inputs;
   * `verifier_early`: from `VerifierModel65S` (the frame runs the verifier's code and its sub-calls run the
     installed kernels, `SubCalls65`) and `FwdSpec65` (lot L12e), the verifier's answer on these inputs is
     `(walletCall …).bind replyOut`;
   * `AcceptRest65`: what is left of `VerifierAccept65V`, the inputs with well-formed hints and an in-range
     response (the challenge, the matrix rows, w1 and the final hash comparison);
   * `verifierAccept65V_of_rest`: `VerifierModel65S`, `FwdSpec65` and `AcceptRest65` give `VerifierAccept65V`. -/
import L12g.Chain
import L12g.Spec
import L12g.Budget
import MLDSA.KS.Host.Model

set_option autoImplicit false

namespace L12g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Q L12 L12b L12d
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Host (SigAt bytes_ext slice_getD ofNat_toNat getD_take' getD_drop' getD_range_map indices65 counts65
  fields65)

/-! ### The calldata of the sub-calls and the signature -/

theorem sigAt_vi (B : List UInt8) (dig : List Nat) (hd : dig.length = 32) (hB : B.length = 38112) (sig : Bytes) :
    SigAt (cdOfL (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat))) 38276 sig := by
  intro i hi
  have h := vi_sig (B.map UInt8.toNat) dig hd sig i hi
  rw [List.length_map, hB] at h
  exact UInt8.toNat_inj.mp h

theorem hint_idx (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd 38276 sig) :
    idxOf (cdOfL (hintIn cd 38276)) = indices .l65 sig := by
  rw [indices65]
  apply bytes_ext _ _ 55 (Hint.slice_length _ _ _) (by rw [List.length_take, List.length_drop, hl]; rfl)
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((hintIn cd 38276).getD (32 + i) 0) = _
  unfold hintIn
  rw [getD_range_map 93 _ (32 + i) (by omega), ofNat_toNat, getD_take' _ _ _ _ hi, getD_drop',
    show 38276 + 3216 + (32 + i) = 38276 + (3248 + i) by omega, hs _ (by rw [hl]; omega)]

theorem hint_cnt (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd 38276 sig) :
    cntOf (cdOfL (hintIn cd 38276)) = counts .l65 sig := by
  rw [counts65]
  apply bytes_ext _ _ 6 (Hint.slice_length _ _ _) (by rw [List.length_drop, hl])
  intro i hi
  rw [slice_getD _ _ _ _ hi]
  show UInt8.ofNat ((hintIn cd 38276).getD (87 + i) 0) = _
  unfold hintIn
  rw [getD_range_map 93 _ (87 + i) (by omega), ofNat_toNat, getD_drop',
    show 38276 + 3216 + (87 + i) = 38276 + (3303 + i) by omega, hs _ (by rw [hl]; omega)]

theorem poly_of (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd 38276 sig)
    (j : Nat) (hj : j < 5) : MLDSA.KS.Dec.PolyOf (cdOfL (polyIn cd 38276 j)) ((sig.drop 48).take 3200) j := by
  intro i hi
  show UInt8.ofNat ((polyIn cd 38276 j).getD (4 + i) 0) = _
  unfold polyIn
  rw [getD_range_map 644 _ (4 + i) (by omega), ofNat_toNat, getD_take' _ _ _ _ (by omega),
    getD_drop', show 38276 + 44 + 640 * j + (4 + i) = 38276 + (48 + (640 * j + i)) by omega, hs _ (by rw [hl]; omega)]

/-- The range checks of the five forward calls are the norm check of the response. -/
theorem good_iff65 (cd : Nat → UInt8) (sig : Bytes) (hl : sig.length = 3309) (hs : SigAt cd 38276 sig) :
    goodN .l65 (fields .l65 sig) = true ↔ ∀ j, j < 5 → MLDSA.KS.Dec.ZRange (cdOfL (polyIn cd 38276 j)) := by
  have zr := fun j (hj : j < 5) => MLDSA.KS.Dec.zrange_noble _ _ j (poly_of cd sig hl hs j hj)
  rw [fields65]
  unfold goodN
  rw [List.all_eq_true]
  constructor
  · intro h j hj
    apply (zr j hj).mpr
    intro k hk
    exact h (256 * j + k) (List.mem_range.mpr (by show 256 * j + k < 5 * 256; omega))
  · intro h i hi
    have hi' : i < 5 * 256 := List.mem_range.mp hi
    have := (zr (i / 256) (by omega)).mp (h _ (by omega)) (i % 256) (Nat.mod_lt _ (by decide))
    rw [show 256 * (i / 256) + i % 256 = i from Nat.div_add_mod i 256] at this
    exact this

/-! ### The frame -/

/-- **The frame on malformed hints or an out-of-range response returns the failure word.** -/
theorem frame_early (F : Env3) (hp hh fw mx : Nat) (hc : List UInt8) (B : List UInt8) (dig : List Nat) (sig : Bytes)
    (Fr : Frame65 F hp hh fw mx (verifyInput (B.map UInt8.toNat) dig (sig.map UInt8.toNat)))
    (SC : SubCalls65 F hp fw mx hc) (FS : FwdSpec65)
    (hd : dig.length = 32) (hB : B.length = 38112) (hs : sig.length = 3309) (hsh : shape .l65 B = true)
    (hbad : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = none ∨ goodN .l65 (fields .l65 sig) = false) :
    RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] (.ret failW) := by
  have SA : SigAt F.toEnv.cd 38276 sig := by rw [Fr.cd]; exact sigAt_vi B dig hd hB sig
  have C := Fr.code
  rw [← hint_idx _ sig hs SA, ← hint_cnt _ sig hs SA] at hbad
  cases hn : hintsNoble .l65 (idxOf (cdOfL (hintIn F.toEnv.cd 38276))) (cntOf (cdOfL (hintIn F.toEnv.cd 38276))) with
  | none => exact hint_bad F hp hh fw mx hc B dig sig Fr SC hd hB hs hsh hn
  | some hR =>
    have hg : ¬ ∀ j, j < 5 → MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd 38276 j)) := by
      rw [← good_iff65 _ sig hs SA]
      rcases hbad with h | h
      · rw [hn] at h; exact absurd h (by simp)
      · rw [h]; decide
    obtain ⟨Bh, hcB, hBl, -⟩ := fwd_hints_some SC _ (hintIn_len _ _) hR hn
    have r0 := to_hint F hp hh fw mx B dig sig Fr hd hB hs hsh Bh hcB
    have pl : ∀ j, (polyIn F.toEnv.cd 38276 j).length = 644 := fun j => by simp [polyIn]
    have zread := memZ_read F.toEnv.cd Bh
    -- call 1
    rcases (Classical.em (MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd 38276 0)))).symm with g0 | g0
    · have r1 := run_trans r0 (hint_to_z1 F hp hh fw mx C Bh _ hBl (fwd_dec_bad SC _ (pl 0) g0))
      exact run_end r1 (z_bad1 F hp hh fw mx C _)
    obtain ⟨Z0, hc0, hZ0, -⟩ := fwd_dec_good SC FS _ (pl 0) g0
    have r1 := run_trans r0 (hint_to_z1 F hp hh fw mx C Bh _ hBl hc0)
    have zr1 := zread_keep _ _ zread 1090 (by omega) Z0
    -- call 2
    rcases (Classical.em (MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd 38276 1)))).symm with g1 | g1
    · have r2 := run_trans r1 (z_step2 F hp hh fw mx C _ zr1 Z0 _ hZ0 (fwd_dec_bad SC _ (pl 1) g1))
      exact run_end r2 (z_bad2 F hp hh fw mx C _)
    obtain ⟨Z1, hc1, hZ1, -⟩ := fwd_dec_good SC FS _ (pl 1) g1
    have r2 := run_trans r1 (z_step2 F hp hh fw mx C _ zr1 Z0 _ hZ0 hc1)
    have zr2 := zread_keep _ _ zr1 4170 (by omega) Z1
    -- call 3
    rcases (Classical.em (MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd 38276 2)))).symm with g2 | g2
    · have r3 := run_trans r2 (z_step3 F hp hh fw mx C _ zr2 Z1 _ hZ1 (fwd_dec_bad SC _ (pl 2) g2))
      exact run_end r3 (z_bad3 F hp hh fw mx C _)
    obtain ⟨Z2, hc2, hZ2, -⟩ := fwd_dec_good SC FS _ (pl 2) g2
    have r3 := run_trans r2 (z_step3 F hp hh fw mx C _ zr2 Z1 _ hZ1 hc2)
    have zr3 := zread_keep _ _ zr2 7250 (by omega) Z2
    -- call 4
    rcases (Classical.em (MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd 38276 3)))).symm with g3 | g3
    · have r4 := run_trans r3 (z_step4 F hp hh fw mx C _ zr3 Z2 _ hZ2 (fwd_dec_bad SC _ (pl 3) g3))
      exact run_end r4 (z_bad4 F hp hh fw mx C _)
    obtain ⟨Z3, hc3, hZ3, -⟩ := fwd_dec_good SC FS _ (pl 3) g3
    have r4 := run_trans r3 (z_step4 F hp hh fw mx C _ zr3 Z2 _ hZ2 hc3)
    have zr4 := zread_keep _ _ zr3 10330 (by omega) Z3
    -- call 5
    rcases (Classical.em (MLDSA.KS.Dec.ZRange (cdOfL (polyIn F.toEnv.cd 38276 4)))).symm with g4 | g4
    · have r5 := run_trans r4 (z_step5 F hp hh fw mx C _ zr4 Z3 _ hZ3 (fwd_dec_bad SC _ (pl 4) g4))
      exact run_end r5 (z_bad5 F hp hh fw mx C _)
    exfalso
    apply hg
    intro j hj
    rcases (show j = 0 ∨ j = 1 ∨ j = 2 ∨ j = 3 ∨ j = 4 by omega) with e | e | e | e | e <;> subst e <;> assumption

/-- The verifier's answer from its frames' ends (`VerifierModel65S`). -/
theorem call_of_endS {E : Env3} {v hp hh fw mx : Nat} {hc : List UInt8} (M : VerifierModel65S E v hp hh fw mx hc)
    (I : List Nat) (hI : I.length < 2^64) (r : Res) (hr : Halted r)
    (hrun : ∀ F, Frame65 F hp hh fw mx I → SubCalls65 F hp fw mx hc → RunEnd F ⟨0, [], fun _ => 0, 0⟩ [] r) :
    E.toEnv.call v I = resOut r := by
  obtain ⟨F, Fr, SC, hF⟩ := M.frame I hI
  obtain ⟨m', bb, h⟩ := hrun F Fr SC 0
  exact hF r m' bb hr h

/-! ### nist-lean's answer -/

theorem shape_len (blob : Bytes) (h : shape .l65 blob = true) : blob.length = 38112 := by
  unfold shape at h
  simp only [Bool.and_eq_true, decide_eq_true_eq] at h
  exact h.1.1

/-- **`walletCall` on malformed hints or an out-of-range response** answers `walletCode false`. -/
theorem wallet_early (x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hs : sig.length = 3309) (hsh : shape .l65 blob = true)
    (hbad : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = none ∨ goodN .l65 (fields .l65 sig) = false) :
    walletCall .l65 (fips x y) blob digest sig err a b = some (walletCode false) := by
  unfold walletCall publicCore
  rw [show Level.l65.sigBytes = 3309 by decide, if_neg (by rw [hs]; decide), if_neg (by rw [hsh]; decide),
    if_pos hsh]
  unfold coreWith
  rw [← hints_eq] at hbad
  have hn : goodPacked .l65 (fields .l65 sig) = goodN .l65 (fields .l65 sig) := by
    rw [packed_evm_eq, good_eq]
  rcases hbad with h | h
  · simp [hs, h]
  · cases hh : hintsEvm .l65 (indices .l65 sig) (counts .l65 sig) with
    | none => simp [hs, hh]
    | some hR => simp [hs, hh, hn, h]

/-- **The verifier's answer on malformed hints or an out-of-range response**, from the bytecode, its sub-calls
    and the forward kernel's output contract. -/
theorem verifier_early (E : Env3) (v hp hh fw mx : Nat) (hc : List UInt8) (M : VerifierModel65S E v hp hh fw mx hc)
    (FS : FwdSpec65) (x y : Nat) (err : PhaseError) (a b : Nat) (blob : Bytes) (digest : Digest) (sig : Bytes)
    (hb : blob.length < 2^32) (hs : sig.length = 3309) (hsh : shape .l65 blob = true)
    (hbad : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = none ∨ goodN .l65 (fields .l65 sig) = false) :
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l65 (fips x y) blob digest sig err a b).bind replyOut := by
  have hd : (digest.val.map UInt8.toNat).length = 32 := by rw [List.length_map, digest.property]
  have hI := vi_short (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat) hd
    (by rw [List.length_map]; omega) (by rw [List.length_map]; omega)
  rw [wallet_early x y err a b blob digest sig hs hsh hbad]
  show _ = some (wbytes ((0xffffffff : UInt32).toNat * 2^224))
  exact call_of_endS M _ hI (.ret _) trivial
    (fun F Fr SC => frame_early F hp hh fw mx hc blob _ sig Fr SC FS hd (shape_len blob hsh) hs hsh hbad)

/-! ### What is left -/

/-- **The rest of the accepting part (hypothesis)**: `VerifierAccept65V` on the inputs with well-formed hints and
    an in-range response. This covers the challenge (SampleInBall and its refills), the matrix rows, w1, μ and the
    final hash comparison; the early rejections are `verifier_early`. -/
structure AcceptRest65 (E : Env3) (v : Nat) (x y : Nat) (err : PhaseError) (a b : Nat) : Prop where
  spec : ∀ (blob : Bytes) (digest : Digest) (sig : Bytes), blob.length < 2^32 → sig.length = 3309 →
    shape .l65 blob = true → KeyBound .l65 blob → (walletCall .l65 (fips x y) blob digest sig err a b).isSome = true →
    (hintsNoble .l65 (indices .l65 sig) (counts .l65 sig)).isSome = true → goodN .l65 (fields .l65 sig) = true →
    E.toEnv.call v (verifyInput (blob.map UInt8.toNat) (digest.val.map UInt8.toNat) (sig.map UInt8.toNat)) =
      (walletCall .l65 (fips x y) blob digest sig err a b).bind replyOut

theorem acceptRest65_of_V (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat)
    (A : VerifierAccept65V E v x y err a b) : AcceptRest65 E v x y err a b :=
  ⟨fun blob digest sig hb hs hsh hk hw _ _ => A.spec blob digest sig hb hs hsh hk hw⟩

/-- **`AcceptRest65` is satisfiable** (L9's witness world). -/
theorem acceptRest65_nonvacuous (E : Env3) (v x y : Nat) (err : PhaseError) (a b : Nat) :
    AcceptRest65 { E with toEnv := { E.toEnv with call := fun _ I => verifierAns .l65 x y err a b I } }
      v x y err a b :=
  acceptRest65_of_V _ _ _ _ _ _ _ (verifierAccept65V_nonvacuous E v x y err a b)

/-- **`VerifierAccept65V` from the bytecode, the sub-calls, the forward kernel's contract and `AcceptRest65`.** -/
theorem verifierAccept65V_of_rest (E : Env3) (v hp hh fw mx : Nat) (hc : List UInt8)
    (M : VerifierModel65S E v hp hh fw mx hc) (FS : FwdSpec65) (x y : Nat) (err : PhaseError) (a b : Nat)
    (R : AcceptRest65 E v x y err a b) : VerifierAccept65V E v x y err a b := by
  refine ⟨fun blob digest sig hb hs hsh hk hw => ?_⟩
  by_cases h : (hintsNoble .l65 (indices .l65 sig) (counts .l65 sig)).isSome = true ∧
      goodN .l65 (fields .l65 sig) = true
  · exact R.spec blob digest sig hb hs hsh hk hw h.1 h.2
  · apply verifier_early E v hp hh fw mx hc M FS x y err a b blob digest sig hb hs hsh
    cases hh : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) with
    | none => exact .inl rfl
    | some hR =>
      right
      cases hg : goodN .l65 (fields .l65 sig)
      · rfl
      · exact absurd ⟨by rw [hh]; rfl, hg⟩ h

/-- **`VerifierCallV` for ML-DSA-65** from the bytecode (L12's rejections and `verifier_early`), the sub-calls,
    the forward kernel's contract and `AcceptRest65`. -/
theorem verifierCallV_of_rest (E : Env3) (v hp hh fw mx : Nat) (hc : List UInt8)
    (M : VerifierModel65S E v hp hh fw mx hc) (FS : FwdSpec65) (x y : Nat) (err : PhaseError) (a b : Nat)
    (R : AcceptRest65 E v x y err a b) : VerifierCallV E v .l65 x y err a b :=
  verifierCallV_of E v hp hh fw mx M.toModel x y err a b (verifierAccept65V_of_rest E v hp hh fw mx hc M FS x y err a b R)

end L12g
