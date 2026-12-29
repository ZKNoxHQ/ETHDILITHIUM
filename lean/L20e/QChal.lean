/- SPDX-License-Identifier: MIT
   L20e: the challenge stage of the context entry of the generic ML-DSA-87 verifier, free pointer P symbolic
   (`L20e.PB P`), from pc 3458 (helper answer on c~ at P + 24496) to pc 3493 (forward kernel's answer on c at
   P + 22648): the first-block case (`stage1P` and the forward call in draw mode) and the refill case
   (`stagePreP`, the refill routine `L20e.J.rf_run` at the slot Q = P + 22648 and `qE`, the forward call in raw
   mode). The memory at 3458 is described by `ChalMem` only (bytes outside [96, P + 22648), the free pointer,
   the length word and c~ at the slot, the helper's answer at P + 24496). -/
import L20e.QStage
import L20e.QPre
import L20e.QRRun
import L17g.Chal

set_option autoImplicit false

namespace L20e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L17b L17f
open L12g (FwdOut65)
open L12i (raw_words)
open MLDSA.KS.Dec (accepted)
open MLDSA.KS.Q (wm_in wm_out rm_ext rm_length)
open MLDSA.Ball (lane)
open MLDSA.KS.Host (PolyAt shakeK shakeK_length shakeK_lt keccakF keccakF_lt absorb blocks)

/-- The memory at pc 3458 of the context entry (slot P + 22648). -/
structure ChalMem (P : Nat) (ct : List Nat) (mem : Nat → Nat) : Prop where
  lo : ∀ a, a < 96 → mem a < 256
  hi : ∀ a, P + 22648 ≤ a → mem a < 256
  fp : wordAt mem 64 = P + 34176
  len : wordAt mem (P + 22648) = 64
  rct : readMem mem (P + 22680) 64 = ct
  str : ∀ j, j < 136 → mem (P + 24496 + j) = (shakeK ct).getD j 0

/-- A calldata whose c~ (at 67844) is the list ct: L17f's tape lemmas are stated on `ctIn87`. -/
def cdCt (ct : List Nat) : Nat → UInt8 := fun a => UInt8.ofNat (ct.getD (a - 67844) 0)

theorem ctIn87_cdCt (ct : List Nat) (hl : ct.length = 64) (hb : ∀ v ∈ ct, v < 256) : ctIn87 (cdCt ct) = ct := by
  apply List.ext_getElem
  · simp [ctIn87, hl]
  · intro i h1 h2
    simp only [ctIn87, List.getElem_map, List.getElem_range, cdCt]
    rw [show 67844 + i - 67844 = i by omega, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h2,
      Option.getD_some, UInt8.toNat_ofNat', Nat.mod_eq_of_lt (hb _ (List.getElem_mem h2))]

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- **The challenge stage of the context entry**, both cases. -/
theorem chalP {P : Nat} [hQ : PB P] (C : VCode87 E hp hh fw mx) (SC : SubCalls87 E hp fw mx L12f.img170)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (S : List Nat) (ct : List Nat) (hctl : ct.length = 64)
    (hctb : ∀ v ∈ ct, v < 256) (mem : Nat → Nat) (H : ChalMem P ct mem) (y : Nat) (c : Poly)
    (hc : sampleEvm .l87 (signs (shake256 (ct.map UInt8.ofNat) (136 * y)))
      (draws (shake256 (ct.map UInt8.ofNat) (136 * y))) = some c) :
    ∃ (M' : Nat → Nat) (Bc : List Nat),
      Run E ⟨3458, 1 :: (P + 24496) :: fw :: 128 :: (P + 22648) :: 0 :: (P + 1088) :: (P + 832) :: 164 :: hp :: S,
          mem, 136⟩ (shakeK ct)
        ⟨3493, 1 :: (P + 1088) :: (P + 832) :: 164 :: hp :: S, M', 3080⟩ Bc ∧
      FwdOut65 Bc (fun k => (transformE false c).getD k 0) ∧
      (∀ x, x < 3080 → M' (P + 22648 + x) = Bc.getD x 0) ∧
      ∀ a, 96 ≤ a → a < P + 22648 → M' a = mem a := by
  have hl := shakeK_length ct
  have hb := shakeK_lt ct
  have ect := ctIn87_cdCt ct hctl hctb
  have hstr : ∀ j, j < 136 → mem ((P + 24496) + j) = (shakeK ct).getD j 0 := H.str
  by_cases hno : (accepted 60 196 ((shakeK ct).drop 8)).length = 60
  · -- the first block
    obtain ⟨M7, ⟨hKl, _, hrec⟩, hlow, s⟩ := stage1P (P := P) C S mem (shakeK ct) hl hb H.hi hstr hno
    have hcall := fwd_draw_call87 SC _ hKl _ _ hrec
    have hs := tape_first87 (cdCt ct) y c (by rw [ect]; exact hc) (by rw [ect]; exact hno)
    rw [ect] at hs
    have eC : MLDSA.KS.L5g.drawC87 (fun i => (accepted 60 196 ((shakeK ct).drop 8)).getD i 0)
        (fun i => MLDSA.KS.Rec.sgnOf (shakeK ct) / 2 ^ i % 2) = c := by
      funext k
      have := MLDSA.KS.H87.draw87_sample _ _ c hs k
      rw [MLDSA.KS.Rec.map_mod _ (fun v hv => hb v (List.mem_of_mem_drop hv))] at this
      exact this
    rw [eC] at hcall
    have s2 := s _ hcall
    have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
    rw [hBl] at s2
    refine ⟨writeMem M7 (P + 22648) ((L12e.fwdOut fun k => (transformE false c).getD k 0).take 3080),
      L12e.fwdOut fun k => (transformE false c).getD k 0, s2, L12h.fwdOut65_ntt c, ?_, ?_⟩
    · intro x hx
      rw [wm_in _ _ _ _ (by omega) (by rw [List.length_take, hBl]; omega), show P + 22648 + x - (P + 22648) = x by omega,
        List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)]
    · intro a _ ha
      rw [wm_out _ _ _ _ (Or.inl ha), hlow a (by omega)]
  · -- the refill
    obtain ⟨M1, hlow1, hb1, s1⟩ := stagePreP (P := P) C cdz S mem (shakeK ct) hl H.hi hstr hno
    obtain ⟨n, -, hs⟩ := tape_link87 (cdCt ct) y c (by rw [ect]; exact hc)
    rw [ect] at hs
    have HA := helper170Ans87 SC
    have hbz : L20e.J.Bz (P + 22648) M1 := by
      intro x hx
      rcases hx with hx | hx
      · rw [hlow1 x (by omega)]; exact H.lo x hx
      · exact hb1 x hx
    have h64 : wordAt M1 64 = (P + 22648) + 11528 := by
      rw [MLDSA.KS.Rec.wordAt_congr _ _ 64 (fun j hj => hlow1 _ (by omega)), H.fp]
    have hlen : wordAt M1 (P + 22648) = 64 := by
      rw [MLDSA.KS.Rec.wordAt_congr _ _ (P + 22648) (fun j hj => hlow1 _ (by omega))]; exact H.len
    have hct : readMem M1 (P + 22648 + 32) 64 = ct := by
      rw [rm_ext _ mem (P + 22648 + 32) (P + 22680) 64 (fun j hj => by rw [hlow1 _ (by omega)])]
      exact H.rct
    have hout : E.toEnv.call hp (readMem M1 (P + 22648 + 32) 64) = some (shakeK ct) := by
      rw [hct]
      exact HA.shake _ hctb (by rw [hctl]; decide) (by rw [hctl]; decide)
    obtain ⟨M2, rds2, buf2, s2, hb2, hpoly, hlow2⟩ := L20e.J.rf_run (Q := P + 22648) C keccakF HA.perm
      (fun S _ i => keccakF_lt S i) cdz (fw :: 0x800 :: (P + 22648) :: 0xc08 :: (P + 1088) :: (P + 832) :: 164 :: hp :: S)
      M1 136 (shakeK ct) hbz h64 hlen (shakeK ct) hout (shakeK_length _) (shakeK_lt _) n c (by rw [hct]; exact hs)
    rw [show P + 22648 + 2016 = P + 24664 by omega] at s2
    have hcq : ∀ k, k < 256 → c k < 8380417 := fun k _ => MLDSA.KS.H87.sample_lt87 _ _ c hs k
    have hcall := fwd_raw_call87 SC (readMem M2 (P + 22648 + 2048) 2048) (rm_length _ _ _) c hcq
      (raw_words M2 (P + 22648 + 2048) (fun x hx => hb2 x (Or.inr (by omega))) c hpoly)
    rw [show P + 22648 + 2048 = P + 0x6078 by omega] at hcall
    have s3 := qE E hp hh fw mx C P (by qo) _ ((P + 1088) :: (P + 832) :: 164 :: hp :: S) M2 rds2 buf2 hcall
    have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
    rw [hBl, List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)] at s3
    refine ⟨writeMem M2 (P + 22648) (L12e.fwdOut fun k => (transformE false c).getD k 0),
      L12e.fwdOut fun k => (transformE false c).getD k 0, ?_, L12h.fwdOut65_ntt c, ?_, ?_⟩
    · rw [← hl]
      exact run_trans s1 (run_trans s2 s3)
    · intro x hx
      rw [wm_in _ _ _ _ (by omega) (by rw [hBl]; omega), show P + 22648 + x - (P + 22648) = x by omega]
    · intro a h1 h2
      rw [wm_out _ _ _ _ (Or.inl h2), hlow2 a h1 h2, hlow1 a (by omega)]

end

end L20e
