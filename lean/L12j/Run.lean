/- SPDX-License-Identifier: MIT
   L12j: the whole refill routine `_refillBall` of the generic ML-DSA-65 verifier, from its entry (4151) to its
   return (3039): KS `Host/RfRun.lean` `rf_run` on the generic code, and L12i's `RefillRun65` proved. -/
import L12j.Draw
import L12i.Chal

set_option autoImplicit false

namespace L12j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Host L12
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- **The refill routine**, from its entry at 4151 to its return at 3039. `out` is the answer of the helper on
    c~; when the sampler of the base model draws the challenge c from its candidates followed by m blocks of the
    sponge of P on c~, the 256 lanes of the polynomial at 18538 hold c, coefficient k in lane k xor 3. -/
theorem rf_run (C : VCode65 E hp hh fw mx) (P : (Nat → Nat) → Nat → Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : Bz M) (hfp : wordAt M 64 = 25922) (hlen : wordAt M 16490 = 48) (out : List Nat)
    (hout : E.toEnv.call hp (readMem M 16522 48) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256) (m : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l65 (Rec.sgnOf out) (out.drop 8 ++ blocks P m (absorb P (readMem M 16522 48))) = some c) :
    ∃ M' rds' buf', Run E ⟨4151, 16490 :: hp :: 18506 :: 3039 :: R, M, rds⟩ buf ⟨3039, R, M', rds'⟩ buf' ∧
      Bz M' ∧ PolyAt M' 18538 (fun k => c (lane k)) ∧ (∀ x, 96 ≤ x → x < 16490 → M' x = M x) := by
  obtain ⟨M1, r1, hSt, hSl, hb1, hrate, hzero, hfr1⟩ :=
    rf_absorb C P hperm hPl cdz R M rds buf hM hfp hlen out hout hol hob
  generalize hS : absorb P (readMem M 16522 48) = S at hSt hSl hc
  -- the sign register
  have r2 := rev_d C (wordAt M1 18314) (0x7fffffffffffffff8 :: 207 :: 3039 :: hp :: 18346 :: 18506 :: 18338 ::
    25922 :: R) M1 136 out
  have r3 := tRf2 E hp hh fw mx C (swar (wordAt M1 18314)) 207 3039 hp 18346 18506 18338 25922 R M1 136 out
  have esr : wand (wshl 3 (swar (wordAt M1 18314))) 0x7fffffffffffffff8 = 8 * Rec.sgnOf out := by
    rw [sr_val, ← Nat.and_two_pow_sub_one_eq_mod]
    have := (swar_lanesZ hb1 (show 16490 ≤ 18314 by omega)).2.2.2
    rw [show (2^64 - 1 : Nat) = 0xffffffffffffffff from rfl]
    rw [← wand]
    rw [this]
    show 8 * le64 M1 (18314 + 24) = 8 * Rec.sgn8 (fun a => out.getD a 0)
    rw [← le64_sgn, le64_congr M1 (fun a => out.getD a 0) (18314 + 24) 0 (fun t ht => by
      rw [show 18314 + 24 + t = 18338 + t by omega, hrate t (by omega), Nat.zero_add])]
  rw [esr] at r3
  have r4 := tOuter E hp hh fw mx C 18346 207 3039 hp (8 * Rec.sgnOf out) 18506 18338 25922 R M1 136 out
  rw [show wadd 18506 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffe0 = 18474 by decide] at r4
  generalize hM2 : mstore M1 0 0x100000000007fe00000000000000000000000000000000000 = M2 at r4
  have f2 : ∀ x, 32 ≤ x → M2 x = M1 x := fun x hx => by rw [← hM2]; exact Rec.mstore_out _ _ _ _ (Or.inr (by omega))
  have b2 : Bz M2 := by rw [← hM2]; exact bz_mstore hb1 _ _
  have p2 : PolyAt M2 18538 (fun _ => 0) := by
    intro k hk
    apply (Hint.wordN_zero_iff 8 _ _).mpr
    intro t ht
    rw [f2 _ (by omega), show 18538 + 8 * k + t = 18538 + (8 * k + t) by omega, hzero _ (by omega)]
  have s2 : ScrAt M2 := by rw [← hM2]; exact scr_mstore M1
  have t2 : StAt M2 25922 S := stAt_frame M1 M2 25922 S hSt (fun x a1 a2 => f2 x (by omega))
  -- the fold over the tape
  have hT : ∀ v ∈ out.drop 8 ++ blocks P m S, v < 256 := by
    intro v hv
    rcases List.mem_append.mp hv with h | h
    · exact hob v (List.mem_of_mem_drop h)
    · exact blocks_lt P m S v h
  obtain ⟨s', hfold⟩ := sample_fy (Rec.sgnOf out) _ hT c hc
  have erd : readMem M2 18346 (18474 - 18346) = out.drop 8 := by
    rw [show 18474 - 18346 = 128 by omega]
    apply rm_of_getD _ _ _ _ (by rw [List.length_drop, hol])
    intro t ht
    rw [f2 _ (by omega), show 18346 + t = 18338 + (8 + t) by omega, hrate _ (by omega), getD_drop']
  obtain ⟨M3, rds3, buf3, r5, u1, u2, u3⟩ := rf_blocks C P hperm hPl R m 18346 207 (8 * Rec.sgnOf out) (fun _ => 0)
    S M2 136 out (by omega) (by omega) (by decide) b2 p2 s2 t2 hSl s' (fun k => c (lane k))
    (by rw [erd, Nat.mul_div_cancel_left _ (by decide : 0 < 8)]; exact hfold)
  refine ⟨M3, rds3, buf3, run_trans r1 (run_trans r2 (run_trans r3 (run_trans r4 r5))), u2, u1, ?_⟩
  intro x a1 a2
  rw [u3 x (by omega) (by omega) (by omega), f2 x (by omega)]
  exact hfr1 x (Or.inr a1) (by omega) (by omega) (by omega)

end

/-- **`RefillRun65` holds**: the run of the refill routine of the generic runtime (L12i), for every frame running
    the generic runtime whose helper runs the pinned image `img170`. -/
theorem refillRun65 (hp hh fw mx : Nat) : L12i.RefillRun65 hp hh fw mx := by
  intro E C SC cdz R M rds buf ct m c hM h64 h48 hct hc
  have HA := L12h.helper170Ans_img SC
  have hbz : Bz M := fun x hx => hM x hx
  have hctb : ∀ v ∈ ct, v < 256 := by
    rw [← hct]
    exact rm_ltZ hbz (Or.inl (by decide))
  have hctl : ct.length = 48 := by rw [← hct, rm_length]
  have hout : E.toEnv.call hp (readMem M 16522 48) = some (shakeK ct) := by
    rw [hct]
    exact HA.shake ct hctb (by rw [hctl]; decide) (by rw [hctl]; decide)
  obtain ⟨M', rds', buf', r, hb, hP, hf⟩ := rf_run C keccakF HA.perm (fun S _ i => keccakF_lt S i) cdz R M rds buf
    hbz h64 h48 (shakeK ct) hout (shakeK_length ct) (shakeK_lt ct) m c (by rw [hct]; exact hc)
  exact ⟨M', rds', buf', r, fun x hx => hb x (Or.inr hx), hP, hf⟩

end L12j
