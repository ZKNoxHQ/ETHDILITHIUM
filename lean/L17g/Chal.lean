/- SPDX-License-Identifier: MIT
   L17g: the refill case of the challenge stage of the generic ML-DSA-87 verifier, and `ChalStage87` proved (the 87
   analog of L12i/Post.lean, L12i/Chal.lean, L12j/Final.lean and L17e/Chal.lean).

   `post87` (4673 -> 3493): the return of the refill routine, the jump back to 3484 and the forward kernel on the
   2048 bytes of the polynomial at 24954 (L17f `fwd_raw_call87`, from L17d `fwd87_raw_full`), its answer at 22906.
   `chal_refill87`: the refill case from `stage_pre87g` (L17g/Pre), `rf_run` (L17g/RRun) and `post87`.
   `chalRefill87_proved`: L17f's `ChalRefill87` holds for every immutables; `chalStage87_proved`: so does
   `ChalStage87`. -/
import L17g.Pre
import L17g.RRun
import L12i.Post

set_option autoImplicit false

namespace L17g
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L17b L17f
open L12g (FwdOut65)
open L12i (raw_words)
open MLDSA.KS.Dec (accepted)
open MLDSA.KS.Q (wm_in wm_out rm_ext rm_length)
open MLDSA.Ball (lane)
open MLDSA.KS.Host (PolyAt shakeK shakeK_length shakeK_lt keccakF keccakF_lt absorb blocks)

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- **After the refill**: from the return of the refill routine at 4673 to 3493, the forward kernel's answer on
    the challenge c (lanes at 24954) written at 22906. -/
theorem post87 (C : VCode87 E hp hh fw mx) (SC : SubCalls87 E hp fw mx L12f.img170) (R : List Nat)
    (M : Nat → Nat) (rds : Nat) (buf : List Nat) (hM : ∀ x, 22906 ≤ x → M x < 256) (c : Nat → Nat)
    (hcq : ∀ k, k < 256 → c k < 8380417) (hpoly : PolyAt M 24954 (fun k => c (lane k))) :
    Run E ⟨4673, fw :: 2048 :: 22906 :: 3080 :: R, M, rds⟩ buf
      ⟨3493, 1 :: R, writeMem M 22906 (L12e.fwdOut fun k => (transformE false c).getD k 0), 3080⟩
      (L12e.fwdOut fun k => (transformE false c).getD k 0) := by
  have s := run_jumpdest E 4673 4674 rfl (fw :: 2048 :: 22906 :: 3080 :: R) M rds buf (C.byte 4673 91 (by decide +kernel))
  replace s := run_trans s (run_segV C 4674 s4674 3 k4674 4677 rfl _ _ _ _ _ _ (r4674 E _ _))
  replace s := run_trans s (run_jump E 4677 3484 _ _ _ _ (C.byte 4677 86 (by decide +kernel)) (C.jd 3484 (by decide)))
  replace s := run_trans s (run_jumpdest E 3484 3485 rfl _ _ _ _ (C.byte 3484 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 3485 s3485 7 k3485 3492 rfl _ _ _ _ _ _ (r3485 E _ _ _ _ _))
  rw [show wadd 22906 0x800 = 24954 by decide] at s
  have hcall := fwd_raw_call87 SC (readMem M 24954 2048) (rm_length _ _ _) c hcq
    (raw_words M 24954 (fun x hx => hM x (by omega)) c hpoly)
  have s2 := run_call E 3492 3493 rfl E.toEnv.gas fw 24954 2048 22906 3080 R M rds buf
    (C.byte 3492 250 (by decide +kernel)) _ hcall
  have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
  rw [hBl, List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)] at s2
  exact run_trans s s2

end

/-- **The refill case of the challenge stage** of the generic ML-DSA-87 verifier. -/
theorem chal_refill87 (F : Env3) (hp hh fw mx : Nat) (I : List Nat) (Fr : Frame87 F hp hh fw mx I)
    (SC : SubCalls87 F hp fw mx L12f.img170) (Bh : List Nat) (Z : Nat → List Nat) (y : Nat) (c : Poly)
    (hc : sampleEvm .l87 (signs (shake256 ((ctIn87 F.toEnv.cd).map UInt8.ofNat) (136 * y)))
      (draws (shake256 ((ctIn87 F.toEnv.cd).map UInt8.ofNat) (136 * y))) = some c)
    (hno : (accepted 60 196 ((shakeK (ctIn87 F.toEnv.cd)).drop 8)).length ≠ 60) :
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
  have cdz : ∀ i, F.cdsize ≤ i → F.toEnv.cd i = 0 := by
    intro i hi
    rw [Fr.cd]
    show UInt8.ofNat (I.getD i 0) = 0
    rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by rw [← Fr.size]; exact hi)]
    rfl
  obtain ⟨M1, hlow1, hb1, s1⟩ := stage_pre87g Fr.code cdz [] (memC87 F.toEnv.cd Bh Z (shakeK (ctIn87 F.toEnv.cd)))
    (shakeK (ctIn87 F.toEnv.cd)) hl (memC87_hi _ _ _ _ hb) (memC87_str _ _ _ _ hl) hno
  obtain ⟨f64, f22906, fct⟩ := memC87_facts F.toEnv.cd Bh Z (shakeK (ctIn87 F.toEnv.cd))
  obtain ⟨n, -, hs⟩ := tape_link87 F.toEnv.cd y c hc
  -- the refill routine
  have HA := helper170Ans87 SC
  have hbz : L17g.J.Bz M1 := by
    intro x hx
    rcases hx with hx | hx
    · rw [hlow1 x (by omega)]; exact memC87_lo _ _ _ _ x hx
    · exact hb1 x hx
  have h64 : wordAt M1 64 = 34434 := by
    rw [Rec.wordAt_congr _ _ 64 (fun j hj => hlow1 _ (by omega))]; exact f64
  have hlen : wordAt M1 22906 = 64 := by
    rw [Rec.wordAt_congr _ _ 22906 (fun j hj => hlow1 _ (by omega))]; exact f22906
  have hct : readMem M1 22938 64 = ctIn87 F.toEnv.cd := by
    rw [rm_ext _ (memC87 F.toEnv.cd Bh Z (shakeK (ctIn87 F.toEnv.cd))) 22938 22938 64
      (fun j hj => hlow1 _ (by omega))]
    exact fct
  have hctb := ctIn87_bytes F.toEnv.cd
  have hctl : (ctIn87 F.toEnv.cd).length = 64 := by simp [ctIn87]
  have hout : F.toEnv.call hp (readMem M1 22938 64) = some (shakeK (ctIn87 F.toEnv.cd)) := by
    rw [hct]
    exact HA.shake _ hctb (by rw [hctl]; decide) (by rw [hctl]; decide)
  obtain ⟨M2, rds2, buf2, s2, hb2, hpoly, hlow2⟩ := L17g.J.rf_run Fr.code keccakF HA.perm
    (fun S _ i => keccakF_lt S i) cdz (fw :: 0x800 :: 22906 :: 0xc08 :: 0x542 :: 0x442 :: 132 :: hp :: 258 :: 0x10904 ::
      786 :: 128 :: 0xfdb52ce7 :: 0x24ad318 :: []) M1 136 (shakeK (ctIn87 F.toEnv.cd))
    hbz h64 hlen (shakeK (ctIn87 F.toEnv.cd)) hout (shakeK_length _) (shakeK_lt _) n c (by rw [hct]; exact hs)
  have s3 := post87 Fr.code SC (0x542 :: 0x442 :: 132 :: hp :: 258 :: 0x10904 :: 786 :: 128 :: 0xfdb52ce7 ::
    0x24ad318 :: []) M2 rds2 buf2 (fun x hx => hb2 x (Or.inr hx)) c
    (fun k _ => MLDSA.KS.H87.sample_lt87 _ _ c hs k) hpoly
  refine ⟨writeMem M2 22906 (L12e.fwdOut fun k => (transformE false c).getD k 0),
    L12e.fwdOut fun k => (transformE false c).getD k 0, ?_, L12h.fwdOut65_ntt c, ?_, ?_⟩
  · rw [hl]
    exact run_trans s1 (run_trans s2 s3)
  · intro x hx
    have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
    rw [wm_in _ _ _ _ (by omega) (by rw [hBl]; omega), show 22906 + x - 22906 = x by omega]
  · intro a h1 h2
    rw [wm_out _ _ _ _ (Or.inl h2), hlow2 a h1 h2, hlow1 a (by omega)]

/-- **L17f's `ChalRefill87` holds**, for every immutables: the refill case of the challenge stage of the generic
    ML-DSA-87 verifier (pc 3483 -> 4648 -> `_refillBall` -> the forward call in raw mode at 3492). -/
theorem chalRefill87_proved (hp hh fw mx : Nat) : ChalRefill87 hp hh fw mx := by
  intro F I Fr SC hno Bh Z y c hc
  exact chal_refill87 F hp hh fw mx I Fr SC Bh Z y c hc hno

/-- **The challenge stage of the generic ML-DSA-87 verifier holds**, for every immutables. -/
theorem chalStage87_proved (hp hh fw mx : Nat) : ChalStage87 hp hh fw mx :=
  chalStage87_of hp hh fw mx (chalRefill87_proved hp hh fw mx)

end L17g
