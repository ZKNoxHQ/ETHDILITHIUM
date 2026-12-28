/- SPDX-License-Identifier: MIT
   L20c: the refill routine `_refillBall` of the generic ML-DSA-65 verifier, from its entry (4151) to its return
   (3039), with the free pointer bs symbolic (L12j/Run.lean is bs = 258): `rf_runP` and `refillRunP`, the form of
   L12i's `RefillRun65` for every bs. -/
import L20c.RfDraw
import L12h.Discharge

set_option autoImplicit false

namespace L20c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L12
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)
open L12j (tRf2 tOuter)

section
variable {E : Env3} {hp hh fw mx : Nat} {bs : Nat}

/-- **The refill routine**, from its entry at 4151 to its return at 3039. `out` is the answer of the helper on
    c~; when the sampler of the base model draws the challenge c from its candidates followed by m blocks of the
    sponge of P on c~, the 256 lanes of the polynomial at 18538 hold c, coefficient k in lane k xor 3. -/
theorem rf_runP (C : VCode65 E hp hh fw mx) (hbs : bs < 3 * 2^30) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : Bz 96 (bs + 16232) M) (hfp : wordAt M 64 = (bs + 25664)) (hlen : wordAt M (bs + 16232) = 48) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M (bs + 16264) 48) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) (m : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l65 (Rec.sgnOf out) (out.drop 8 ++ blocks P m (absorb P (readMem M (bs + 16264) 48))) = some c) :
    ∃ M' rds' buf', Run E ⟨4151, (bs + 16232) :: hp :: (bs + 18248) :: 3039 :: R, M, rds⟩ buf ⟨3039, R, M', rds'⟩ buf' ∧
      Bz 96 (bs + 16232) M' ∧ PolyAt M' (bs + 18280) (fun k => c (lane k)) ∧ (∀ x, 96 ≤ x → x < (bs + 16232) → M' x = M x) ∧
      (∀ x, 64 ≤ x → x < 96 → M' x = mstore M 64 (bs + 26464) x) := by
  obtain ⟨M1, r1, hSt, hSl, hb1, hrate, hzero, hfr1, hfa⟩ :=
    rf_absorbP C hbs P hperm hPl cdz R M rds buf hM hfp hlen out hout hol hob
  generalize hS : absorb P (readMem M (bs + 16264) 48) = S at hSt hSl hc
  -- the sign register
  have r2 := rev_dP C (wordAt M1 (bs + 18056)) (0x7fffffffffffffff8 :: 207 :: 3039 :: hp :: (bs + 18088) :: (bs + 18248) :: (bs + 18080) ::
    (bs + 25664) :: R) M1 136 out
  have r3 := tRf2 E hp hh fw mx C (swar (wordAt M1 (bs + 18056))) 207 3039 hp (bs + 18088) (bs + 18248) (bs + 18080) (bs + 25664) R M1 136 out
  have esr : wand (wshl 3 (swar (wordAt M1 (bs + 18056)))) 0x7fffffffffffffff8 = 8 * Rec.sgnOf out := by
    rw [sr_val, ← Nat.and_two_pow_sub_one_eq_mod]
    have := (swar_lanesZ hb1 (show bs + 16232 ≤ (bs + 18056) by omega)).2.2.2
    rw [show (2^64 - 1 : Nat) = 0xffffffffffffffff from rfl]
    rw [← wand]
    rw [this]
    show 8 * le64 M1 ((bs + 18056) + 24) = 8 * Rec.sgn8 (fun a => out.getD a 0)
    rw [← le64_sgn, le64_congr M1 (fun a => out.getD a 0) ((bs + 18056) + 24) 0 (fun t ht => by
      rw [show (bs + 18056) + 24 + t = (bs + 18080) + t by omega, hrate t (by omega), Nat.zero_add])]
  rw [esr] at r3
  have r4 := tOuter E hp hh fw mx C (bs + 18088) 207 3039 hp (8 * Rec.sgnOf out) (bs + 18248) (bs + 18080) (bs + 25664) R M1 136 out
  rw [show wadd (bs + 18248) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = (bs + 18216) by dw] at r4
  generalize hM2 : mstore M1 0 0x100000000007fe00000000000000000000000000000000000 = M2 at r4
  have f2 : ∀ x, 32 ≤ x → M2 x = M1 x := fun x hx => by rw [← hM2]; exact Rec.mstore_out _ _ _ _ (Or.inr (by omega))
  have b2 : Bz 96 (bs + 16232) M2 := by rw [← hM2]; exact bz_mstore hb1 _ _
  have p2 : PolyAt M2 (bs + 18280) (fun _ => 0) := by
    intro k hk
    apply (Hint.wordN_zero_iff 8 _ _).mpr
    intro t ht
    rw [f2 _ (by omega), show (bs + 18280) + 8 * k + t = (bs + 18280) + (8 * k + t) by omega, hzero _ (by omega)]
  have s2 : ScrAt M2 := by rw [← hM2]; exact scr_mstore M1
  have t2 : StAt M2 (bs + 25664) S := stAt_frame M1 M2 (bs + 25664) S hSt (fun x a1 a2 => f2 x (by omega))
  -- the fold over the tape
  have hT : ∀ v ∈ out.drop 8 ++ blocks P m S, v < 256 := by
    intro v hv
    rcases List.mem_append.mp hv with h | h
    · exact hob v (List.mem_of_mem_drop h)
    · exact blocks_lt P m S v h
  obtain ⟨s', hfold⟩ := sample_fy (Rec.sgnOf out) _ hT c hc
  have erd : readMem M2 (bs + 18088) ((bs + 18216) - (bs + 18088)) = out.drop 8 := by
    rw [show (bs + 18216) - (bs + 18088) = 128 by omega]
    apply rm_of_getD _ _ _ _ (by rw [List.length_drop, hol])
    intro t ht
    rw [f2 _ (by omega), show (bs + 18088) + t = (bs + 18080) + (8 + t) by omega, hrate _ (by omega), getD_drop']
  obtain ⟨M3, rds3, buf3, r5, u1, u2, u3⟩ := rf_blocksP C hbs P hperm hPl R m (bs + 18088) 207 (8 * Rec.sgnOf out) (fun _ => 0)
    S M2 136 out (by omega) (by omega) (by dw) b2 p2 s2 t2 hSl s' (fun k => c (lane k))
    (by rw [erd, Nat.mul_div_cancel_left _ (by dw : 0 < 8)]; exact hfold)
  refine ⟨M3, rds3, buf3, run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 r5))), u2, u1, ?_, ?_⟩
  · intro x a1 a2
    rw [u3 x (by omega) (by omega) (by omega), f2 x (by omega)]
    exact hfr1 x (Or.inr a1) (by omega) (by omega) (by omega)
  · intro x a1 a2
    rw [u3 x (by omega) (by omega) (by omega), f2 x (by omega)]
    exact hfa x a1 a2

end

/-- **The refill routine for every free pointer bs** (L12i's `RefillRun65` is the case bs = 258): in a frame
    running the generic runtime whose helper runs the pinned image `img170`, from a memory holding bytes on
    [0, 96) ∪ [bs + 16232, ∞), the free pointer bs + 25664, the length 48 at bs + 16232 and c~ = ct at bs + 16264,
    when nist-lean's sampler draws c from the first block of SHAKE256(ct) and m further blocks, the routine returns
    to 3039 with the lanes of c at bs + 18280, bytes from bs + 16232 on, and [96, bs + 16232) unchanged. -/
theorem refillRunP (hp hh fw mx : Nat) (E : Env3) (C : VCode65 E hp hh fw mx) (SC : L12g.SubCalls65 E hp fw mx L12f.img170)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (bs : Nat) (hbs : bs < 3 * 2^30)
    (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (ct : List Nat) (m : Nat) (c : Nat → Nat)
    (hM : ∀ x, (x < 96 ∨ bs + 16232 ≤ x) → M x < 256) (h64 : wordAt M 64 = bs + 25664)
    (h48 : wordAt M (bs + 16232) = 48) (hct : readMem M (bs + 16264) 48 = ct)
    (hc : sampleNoble .l65 (Rec.sgnOf (shakeK ct)) ((shakeK ct).drop 8 ++ blocks keccakF m (absorb keccakF ct)) = some c) :
    ∃ (M' : Nat → Nat) (rds' : Nat) (buf' : List Nat),
      Run E ⟨4151, (bs + 16232) :: hp :: (bs + 18248) :: 0xbdf :: R, M, rds⟩ buf ⟨3039, R, M', rds'⟩ buf' ∧
      (∀ x, bs + 16232 ≤ x → M' x < 256) ∧ PolyAt M' (bs + 18280) (fun k => c (lane k)) ∧
      (∀ x, 96 ≤ x → x < bs + 16232 → M' x = M x) ∧ wordAt M' 64 = bs + 26464 ∧ (∀ x, x < 96 → M' x < 256) := by
  have HA := L12h.helper170Ans_img SC
  have hbz : Bz 96 (bs + 16232) M := fun x hx => hM x hx
  have hctb : ∀ v ∈ ct, v < 256 := by
    rw [← hct]
    exact rm_ltZ hbz (Or.inl (by omega))
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  have hout : E.toEnv.call hp (readMem M (bs + 16264) 48) = some (shakeK ct) := by
    rw [hct]
    exact HA.shake ct hctb (by rw [hctl]; decide) (by rw [hctl]; decide)
  obtain ⟨M', rds', buf', r, hb, hP, hf, ha⟩ := rf_runP C hbs keccakF HA.perm (fun S _ i => keccakF_lt S i) cdz R M rds buf
    hbz h64 h48 (shakeK ct) hout (shakeK_length ct) (shakeK_lt ct) m c (by rw [hct]; exact hc)
  refine ⟨M', rds', buf', r, fun x hx => hb x (Or.inr hx), hP, hf, ?_, fun x hx => hb x (Or.inl hx)⟩
  rw [Rec.wordAt_congr _ _ 64 (fun j hj => ha _ (by omega) (by omega)), MLDSA.KS.Wire.rd_same]
  exact Nat.mod_eq_of_lt (by omega)

end L20c
