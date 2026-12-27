/- SPDX-License-Identifier: MIT
   L17f: the challenge stage of the generic ML-DSA-87 verifier when the first SHAKE256 block of c~ supplies the 60
   draws (`chal_first87`, the 87 analog of L12i's `chal_first`), the tape link of nist-lean's SampleInBall for
   ML-DSA-87 (`tape_link87`, `tape_first87`), and `ChalStage87` from its refill case `ChalRefill87`. -/
import L17f.Stage

set_option autoImplicit false

namespace L17f
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host L17b
open MLDSA.KS.Dec (accepted)
open MLDSA.KS.Q (wm_in wm_out)
open L12g (FwdOut65 VerifierCallV)
open L12i (wm_hi map_bytes take_len_le mstore_lt_hi)

theorem ctIn87_map (cd : Nat → UInt8) : ((ctIn87 cd).map UInt8.ofNat).map UInt8.toNat = ctIn87 cd :=
  map_toNat_ofNat _ (ctIn87_bytes cd)

/-- **nist-lean's challenge (ML-DSA-87) on y blocks is the challenge of the verifier's tape.** -/
theorem tape_link87 (cd : Nat → UInt8) (y : Nat) (c : Nat → Nat)
    (hc : sampleEvm .l87 (signs (shake256 ((ctIn87 cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn87 cd).map UInt8.ofNat) (136 * y))) = some c) :
    ∃ n, y = n + 1 ∧ sampleNoble .l87 (Rec.sgnOf (shakeK (ctIn87 cd)))
      ((shakeK (ctIn87 cd)).drop 8 ++ blocks keccakF n (absorb keccakF (ctIn87 cd))) = some c := by
  rw [sample_eq] at hc
  cases y with
  | zero =>
    exfalso
    have e : shake256 ((ctIn87 cd).map UInt8.ofNat) (136 * 0) = [] :=
      List.eq_nil_of_length_eq_zero (by rw [shake256_length])
    rw [e] at hc
    unfold sampleNoble Ball.runN at hc
    cases hn : Ball.noble Level.l87.tau (256 - Level.l87.tau) (signs []) Ball.zero ((draws []).map (· % 256)) with
    | none => rw [hn] at hc; cases hc
    | some r =>
      have := MLDSA.KS.Rec.noble_len _ _ _ _ _ r hn
      have e0 : (accepted Level.l87.tau (256 - Level.l87.tau) []).length = 0 := by
        cases h : Level.l87.tau with
        | zero => simp [Level.tau] at h
        | succ k => rfl
      rw [show (List.map (fun x => x % 256) (draws [])) = ([] : List Nat) from rfl, e0] at this
      exact absurd this (by decide)
  | succ n =>
    refine ⟨n, rfl, ?_⟩
    have ht := shake256_tape ((ctIn87 cd).map UInt8.ofNat) n
    rw [ctIn87_map] at ht
    have ht' : shake256 ((ctIn87 cd).map UInt8.ofNat) (136 * (n + 1)) =
        (tapeN shakeK keccakF n (ctIn87 cd)).map UInt8.ofNat := by
      rw [← ht, map_ofNat_toNat]
    have hb : ∀ v ∈ tapeN shakeK keccakF n (ctIn87 cd), v < 256 := tapeN_lt _ _ n _ (shakeK_lt _)
    rw [ht', signs_of _ hb (by unfold tapeN; rw [List.length_append, shakeK_length]; omega), draws_of _ hb] at hc
    have e1 : Rec.sgnOf (tapeN shakeK keccakF n (ctIn87 cd)) = Rec.sgnOf (shakeK (ctIn87 cd)) :=
      sgn8_congr _ _ (fun a ha => getD_append_l _ _ _ _ (by rw [shakeK_length]; omega))
    have e2 : (tapeN shakeK keccakF n (ctIn87 cd)).drop 8 =
        (shakeK (ctIn87 cd)).drop 8 ++ blocks keccakF n (absorb keccakF (ctIn87 cd)) :=
      List.drop_append_of_le_length (by rw [shakeK_length]; decide)
    rw [e1, e2] at hc
    exact hc

/-- When the first block supplies the 60 draws, the challenge is the one of the first block. -/
theorem tape_first87 (cd : Nat → UInt8) (y : Nat) (c : Nat → Nat)
    (hc : sampleEvm .l87 (signs (shake256 ((ctIn87 cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn87 cd).map UInt8.ofNat) (136 * y))) = some c)
    (hno : (accepted 60 196 ((shakeK (ctIn87 cd)).drop 8)).length = 60) :
    sampleNoble .l87 (Rec.sgnOf (shakeK (ctIn87 cd))) ((shakeK (ctIn87 cd)).drop 8) = some c := by
  obtain ⟨n, _, h⟩ := tape_link87 cd y c hc
  exact MLDSA.KS.H87.sample_first87 _ _ _ (fun v hv => shakeK_lt _ v (List.mem_of_mem_drop hv)) c hno h

/-- The memory at 3458 holds bytes from 22906 on. -/
theorem memC87_hi (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) (T : List Nat) (hT : ∀ v ∈ T, v < 256) :
    ∀ a, 22906 ≤ a → memC87 cd B Z T a < 256 := by
  have h0 : ∀ x, 22906 ≤ x → (fun _ => 0 : Nat → Nat) x < 256 := fun _ _ => show (0 : Nat) < 256 by decide
  have hTm : ∀ x, 22906 ≤ x → memT87 cd x < 256 := by
    unfold memT87 hintIn87
    refine wm_hi _ _ _ _ ?_ (Or.inr (map_bytes _ _))
    exact mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _
      (mstore_lt_hi _ _ _ _ h0))))
  have hZ : ∀ x, 22906 ≤ x → memZ87 cd B x < 256 := by
    unfold memZ87 sigIn87
    exact wm_hi _ _ _ _ (wm_hi _ _ _ _ hTm (Or.inl (by have := take_len_le B 256; omega))) (Or.inr (map_bytes _ _))
  have hD : ∀ x, 22906 ≤ x → memD87 cd B Z x < 256 := by
    unfold memD87
    have t0 := take_len_le (Z 0) 3080
    have t1 := take_len_le (Z 1) 3080
    have t2 := take_len_le (Z 2) 3080
    have t3 := take_len_le (Z 3) 3080
    have t4 := take_len_le (Z 4) 3080
    have t5 := take_len_le (Z 5) 3080
    have t6 := take_len_le (Z 6) 3080
    refine wm_hi _ _ _ _ (wm_hi _ _ _ _ (wm_hi _ _ _ _ (wm_hi _ _ _ _ (wm_hi _ _ _ _ (wm_hi _ _ _ _
      (wm_hi _ _ _ _ hZ ?_) ?_) ?_) ?_) ?_) ?_) ?_ <;> exact Or.inl (by omega)
  unfold memC87
  refine wm_hi _ _ _ _ (mstore_lt_hi _ _ _ _ (mstore_lt_hi _ _ _ _ hD)) (Or.inr ?_)
  intro v hv
  exact hT v (List.mem_of_mem_take hv)

theorem memC87_str (cd : Nat → UInt8) (B : List Nat) (Z : Nat → List Nat) (T : List Nat) (hl : T.length = 136)
    (j : Nat) (hj : j < 136) : memC87 cd B Z T (24754 + j) = T.getD j 0 := by
  unfold memC87
  rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take]; omega), show 24754 + j - 24754 = j by omega,
    List.take_of_length_le (by omega)]

/-- **The challenge stage when the first block supplies the draws** (the conclusion of `ChalStage87`). -/
theorem chal_first87 (F : Env3) (hp hh fw mx : Nat) (I : List Nat) (Fr : Frame87 F hp hh fw mx I)
    (SC : SubCalls87 F hp fw mx L12f.img170) (Bh : List Nat) (Z : Nat → List Nat) (y : Nat) (c : Poly)
    (hc : sampleEvm .l87 (signs (shake256 ((ctIn87 F.toEnv.cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn87 F.toEnv.cd).map UInt8.ofNat) (136 * y))) = some c)
    (hno : (accepted 60 196 ((shakeK (ctIn87 F.toEnv.cd)).drop 8)).length = 60) :
    ∃ (M' : Nat → Nat) (Bc : List Nat),
      Run F ⟨3458, stC87 fw hp, memC87 F.toEnv.cd Bh Z (shakeK (ctIn87 F.toEnv.cd)),
          (shakeK (ctIn87 F.toEnv.cd)).length⟩
        (shakeK (ctIn87 F.toEnv.cd))
        ⟨3493, [1, 0x542, 0x442, 132, hp, 258, 0x10904, 786, 128, 0xfdb52ce7, 0x24ad318], M', 3080⟩ Bc ∧
      FwdOut65 Bc (fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (22906 + x) = Bc.getD x 0) ∧
      ∀ a, 96 ≤ a → a < 22906 → M' a = memC87 F.toEnv.cd Bh Z (shakeK (ctIn87 F.toEnv.cd)) a := by
  have hl := shakeK_length (ctIn87 F.toEnv.cd)
  have hb := shakeK_lt (ctIn87 F.toEnv.cd)
  obtain ⟨M7, ⟨hKl, _, hrec⟩, hlow, s⟩ := stage1_87 Fr.code [] (memC87 F.toEnv.cd Bh Z (shakeK (ctIn87 F.toEnv.cd)))
    (shakeK (ctIn87 F.toEnv.cd)) hl hb (memC87_hi _ _ _ _ hb) (memC87_str _ _ _ _ hl) hno
  have hcall := fwd_draw_call87 SC _ hKl _ _ hrec
  have hs := tape_first87 F.toEnv.cd y c hc hno
  have eC : MLDSA.KS.L5g.drawC87 (fun i => (accepted 60 196 ((shakeK (ctIn87 F.toEnv.cd)).drop 8)).getD i 0)
      (fun i => MLDSA.KS.Rec.sgnOf (shakeK (ctIn87 F.toEnv.cd)) / 2 ^ i % 2) = c := by
    funext k
    have := MLDSA.KS.H87.draw87_sample _ _ c hs k
    rw [MLDSA.KS.Rec.map_mod _ (fun v hv => hb v (List.mem_of_mem_drop hv))] at this
    exact this
  rw [eC] at hcall
  have s2 := s _ hcall
  have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
  rw [hBl] at s2
  refine ⟨writeMem M7 22906 ((L12e.fwdOut fun k => (transformE false c).getD k 0).take 3080),
    L12e.fwdOut fun k => (transformE false c).getD k 0, ?_, L12h.fwdOut65_ntt c, ?_, ?_⟩
  · rw [hl]
    exact s2
  · intro x hx
    rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take, hBl]; omega), show 22906 + x - 22906 = x by omega,
      List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)]
  · intro a _ ha
    rw [wm_out _ _ _ _ (Or.inl ha), hlow a (by omega)]

/-- **The refill case of the challenge stage**: `ChalStage87` for the inputs whose first SHAKE256 block of c~
    yields fewer than 60 accepted draws (the runtime then takes the JUMPI at pc 3483 to the refill at 4648). -/
def ChalRefill87 (hp hh fw mx : Nat) : Prop :=
  ∀ (F : Env3) (I : List Nat), Frame87 F hp hh fw mx I → SubCalls87 F hp fw mx L12f.img170 →
  (accepted 60 196 ((shakeK (ctIn87 F.toEnv.cd)).drop 8)).length ≠ 60 →
  ∀ (Bh : List Nat) (Z : Nat → List Nat) (y : Nat) (c : Poly),
    sampleEvm .l87 (signs (shake256 ((ctIn87 F.toEnv.cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn87 F.toEnv.cd).map UInt8.ofNat) (136 * y))) = some c →
    ∃ (M' : Nat → Nat) (Bc : List Nat),
      Run F ⟨3458, stC87 fw hp, memC87 F.toEnv.cd Bh Z (shakeK (ctIn87 F.toEnv.cd)),
          (shakeK (ctIn87 F.toEnv.cd)).length⟩
        (shakeK (ctIn87 F.toEnv.cd))
        ⟨3493, [1, 0x542, 0x442, 132, hp, 258, 0x10904, 786, 128, 0xfdb52ce7, 0x24ad318], M', 3080⟩ Bc ∧
      FwdOut65 Bc (fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (22906 + x) = Bc.getD x 0) ∧
      ∀ a, 96 ≤ a → a < 22906 → M' a = memC87 F.toEnv.cd Bh Z (shakeK (ctIn87 F.toEnv.cd)) a

/-- `ChalStage87` from its refill case: the first-block case is `chal_first87`. -/
theorem chalStage87_of (hp hh fw mx : Nat) (CR : ChalRefill87 hp hh fw mx) : ChalStage87 hp hh fw mx := by
  intro F I Fr SC Bh Z y c hc
  by_cases hno : (accepted 60 196 ((shakeK (ctIn87 F.toEnv.cd)).drop 8)).length = 60
  · exact chal_first87 F hp hh fw mx I Fr SC Bh Z y c hc hno
  · exact CR F I Fr SC hno Bh Z y c hc

/-- **`VerifierCallV` for ML-DSA-87** from the bytecode model and the refill case of the challenge stage. -/
theorem verifierCallV87_R (E : Env3) (v hp hh fw mx : Nat) (M : VerifierModel87S E v hp hh fw mx L12f.img170)
    (CR : ChalRefill87 hp hh fw mx) (x y : Nat) (err : PhaseError) (a b : Nat) : VerifierCallV E v .l87 x y err a b :=
  verifierCallV87_stage E v hp hh fw mx M (chalStage87_of hp hh fw mx CR) x y err a b

end L17f
