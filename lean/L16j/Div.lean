/- SPDX-License-Identifier: MIT
   L16j: the refill of DFS44G3 / DFS44G3C does not end when the draws never complete (port of L5h/Loop44.lean):
   rf_loop_divJ / rf_loop_divJ': the loop over the blocks at its head 50409; rf_run_divJ: from the refill branch at
   49016, when the sampler of the base model fails on the candidates of the helper's block followed by k blocks of the
   sponge, for every k. -/
import L16j.Rf
import L5h.Loop44

set_option autoImplicit false

namespace L16j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q
open MLDSA.KS.Dec (bt)
open MLDSA.Ball (Packed insertE lane)
open MLDSA.KS.Host (NoHalt reach4_det div_of_run stackOf4 PolyAt ScrAt StAt absorb blocks blocks_lt encState fy fy_le
  getD_drop' le64 le64_congr le64_sgn poly_frame rm_of_getD scr_mstore sr_val stAt_frame sub32 swar swar_lanes)
open MLDSA.KS.H44 (sample_of_fy44)
open L16d.H (HCode MARK pJRf2 pJOuter)

set_option maxHeartbeats 1000000 in
/-- The loop on the candidates, from its head 50409 with the cursor `pos` inside the current block: when
    the fold over the rest of the block and k more blocks of the sponge of P stays below the index 256
    for every k, no halted state is reachable in K steps, for every K. -/
theorem rf_loop_divJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (st poly b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat)
    (hd : poly + 2080 ≤ st) (hpl : 200 ≤ poly) (hst : st < 2^32) :
    ∀ (K pos i sr : Nat) (e : Packed) (S : Nat → Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat) (m : Nat),
      poly - 168 ≤ pos → pos < poly - 32 → i < 256 → (∀ x, M x < 256) → PolyAt M (poly + 32) e → ScrAt M →
      StAt M st S → (∀ k, S k < 2^64) →
      (∀ k, ((readMem M pos (poly - 32 - pos) ++ blocks P k S).foldl fy (i, sr / 8, e)).1 ≠ 256) →
      ∀ (r : Res) (m' : Nat) (b' : List Nat), Halted r →
        runN4 E K ((.run ⟨50409, pos :: (poly - 32) :: i :: 0xbf8f :: hp :: sr :: st :: poly :: (poly - 168) :: b1 ::
          b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩, m), buf) ≠ ((r, m'), b') := by
  intro K
  induction K using Nat.strongRecOn with
  | _ K ih =>
  intro pos i sr e S M rds buf m h1 h2 hi hM hP hSc hSt hS hnv r m' b' hr hK
  obtain ⟨pos', sr', M1, r1, g1, g2, g3, g4, g5, g6, g7⟩ := rf_innerJ E impl helper fw ksz kof C (poly - 32) 0xbf8f hp st
    poly (poly - 168) b1 b2 b3 b4 b5 b6 T rds buf (by omega) (by omega) (poly - 32 - pos) pos i sr e M (by omega) hi
    hM hP hSc
  have hle := fy_le (readMem M pos (poly - 32 - pos)) i (sr / 8) e (by omega)
  have hnv' := hnv
  generalize hF : (readMem M pos (poly - 32 - pos)).foldl fy (i, sr / 8, e) = F at r1 g3 g4 hle
  obtain ⟨i1, s1, e1⟩ := F
  have hdone : i1 ≠ 256 := by
    have := hnv 0
    rw [show blocks P 0 S = [] from rfl, List.append_nil, hF] at this
    exact this
  have hi1 : i1 < 256 := by
    have : i1 ≤ 256 := hle
    omega
  have hSt1 : StAt M1 st S := stAt_frame M M1 st S hSt (fun x a1 a2 => g7 x (Or.inr (by omega)))
  obtain ⟨M2, r2, t1, t2, t3, t4, t5⟩ := rf_squeezeJ E impl helper fw ksz kof C P hp hperm hPl pos' i1 0xbf8f sr' st poly
    b1 b2 b3 b4 b5 b6 T M1 rds buf S g6 hSt1 hS g1 hdone hd hpl hst
  have p2 : PolyAt M2 (poly + 32) e1 :=
    poly_frame M1 M2 (poly + 32) e1 g4 (fun x a1 a2 => t5 x (by omega) (Or.inr (by omega)) (Or.inl (by omega)))
  have hnv2 : ∀ k, ((readMem M2 (poly - 168) (poly - 32 - (poly - 168)) ++ blocks P k (P S)).foldl fy
      (i1, sr' / 8, e1)).1 ≠ 256 := by
    intro k
    rw [show poly - 32 - (poly - 168) = 136 by omega, t4, show sr' / 8 = s1 from g3]
    have := hnv' (k + 1)
    rw [List.foldl_append, hF] at this
    exact this
  -- the two runs, with their numbers of steps
  obtain ⟨m1, j1, hj1⟩ := r1 m
  obtain ⟨m2, j2, hj2⟩ := r2 m1
  have hj1p : j1 ≠ 0 := by
    intro h0
    subst h0
    have := congrArg stackOf4 hj1
    simp only [stackOf4, runN4] at this
    have := (List.cons.inj this).1
    omega
  by_cases hlt : K < j1 + j2
  · -- the halted state comes first: then the state after the turn is halted, which it is not
    have e : runN4 E (j1 + j2) ((.run ⟨50409, pos :: (poly - 32) :: i :: 0xbf8f :: hp :: sr :: st :: poly :: (poly - 168) ::
        b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩, m), buf) = ((r, m'), b') := by
      rw [show j1 + j2 = K + (j1 + j2 - K) by omega, runN4_add, hK, runN4_halted E _ r m' b' hr]
    rw [runN4_add, hj1, hj2] at e
    have := congrArg (fun x => x.1.1) e
    simp only at this
    rw [← this] at hr
    exact hr
  · have e : runN4 E (K - (j1 + j2)) ((.run ⟨50409, (poly - 168) :: (poly - 32) :: i1 :: 0xbf8f :: hp :: sr' :: st ::
        poly :: (poly - 168) :: b1 :: b2 :: b3 :: b4 :: b5 :: b6 :: T, M2, 800⟩, m2), encState (P S)) = ((r, m'), b') := by
      rw [← hj2, ← runN4_add, ← hj1, ← runN4_add, show j1 + (j2 + (K - (j1 + j2))) = K by omega]
      exact hK
    exact ih (K - (j1 + j2)) (by omega) (poly - 168) i1 sr' e1 (P S) M2 800 (encState (P S)) m2 (Nat.le_refl _)
      (by omega) hi1 t2 p2 t3 t1 (hPl S hS) hnv2 r m' b' hr e

/-- The same as a `NoHalt`. -/
theorem rf_loop_divJ' (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (st poly b1 b2 b3 b4 b5 b6 : Nat) (T : List Nat)
    (hd : poly + 2080 ≤ st) (hpl : 200 ≤ poly) (hst : st < 2^32)
    (pos i sr : Nat) (e : Packed) (S : Nat → Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (h1 : poly - 168 ≤ pos) (h2 : pos < poly - 32) (hi : i < 256) (hM : ∀ x, M x < 256) (hP : PolyAt M (poly + 32) e)
    (hSc : ScrAt M) (hSt : StAt M st S) (hS : ∀ k, S k < 2^64)
    (hnv : ∀ k, ((readMem M pos (poly - 32 - pos) ++ blocks P k S).foldl fy (i, sr / 8, e)).1 ≠ 256) :
    NoHalt E ⟨50409, pos :: (poly - 32) :: i :: 0xbf8f :: hp :: sr :: st :: poly :: (poly - 168) :: b1 ::
          b2 :: b3 :: b4 :: b5 :: b6 :: T, M, rds⟩ buf := by
  intro m r m' b' hr ⟨K, hK⟩
  exact rf_loop_divJ E impl helper fw ksz kof C P hp hperm hPl st poly b1 b2 b3 b4 b5 b6 T hd hpl hst K pos i sr e S M rds
    buf m h1 h2 hi hM hP hSc hSt hS hnv r m' b' hr hK

/-- **The refill does not end** when the sampler of the base model fails on the candidates of `out` (the helper's
    block on the marker word and c̃) followed by k blocks of the sponge of P on c̃, for every k. -/
theorem rf_run_divJ (E : Env3) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (P : (Nat → Nat) → Nat → Nat) (hp : Nat)
    (hperm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call hp (encState S) = some (encState (P S)))
    (hPl : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64)
    (cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (b3 b4 b5 b6 fp : Nat) (R : List Nat) (M : Nat → Nat) (rds : Nat) (buf : List Nat)
    (hM : ∀ x, M x < 256) (hfp : wordAt M 64 = fp) (hf1 : 0x3cc0 ≤ fp) (hf2 : fp < 2^32)
    (hlen : wordAt M 0xcc0 = 32) (out : List Nat)
    (hout : E.toEnv.call hp (wordBytes MARK ++ readMem M 0xce0 32) = some out) (hol : out.length = 136)
    (hob : ∀ v ∈ out, v < 256)
    (hnv : ∀ k c, sampleNoble .l44 (Rec.sgnOf out) (out.drop 8 ++ blocks P k (absorb P (readMem M 0xce0 32))) ≠
      some c) :
    NoHalt E ⟨49016, 0x2cc0 :: 128 :: hp :: b3 :: b4 :: b5 :: b6 :: R, M, rds⟩ buf := by
  obtain ⟨M1, r1, hSt, hSl, hb1, hrate, hzero, hfr1⟩ := rf_absorbJ E impl helper fw ksz kof C P hp hperm hPl cdz
    b3 b4 b5 b6 fp R M rds buf hM hfp hf1 hf2 hlen out hout hol hob
  generalize hS : absorb P (readMem M 0xce0 32) = S at hSt hSl hnv
  -- the sign register
  have r2 := rev_dJ E impl helper fw ksz kof C (wordAt M1 0x33e0) (0x7fffffffffffffff8 :: 217 :: 0xbf8f :: hp ::
    0x3400 :: fp :: 0x34a0 :: 0x33f8 :: 0x800 :: hp :: b3 :: b4 :: b5 :: b6 :: R) M1 136 out
  have r3 := pJRf2 E impl helper fw ksz kof C (swar (wordAt M1 0x33e0)) hp 0x3400 fp 0x34a0 0x33f8 0x800 hp b3 b4 b5
    b6 R M1 136 out
  have esr : wand (wshl 3 (swar (wordAt M1 0x33e0))) 0x7fffffffffffffff8 = 8 * Rec.sgnOf out := by
    rw [sr_val, ← Nat.and_two_pow_sub_one_eq_mod]
    have := (swar_lanes M1 hb1 0x33e0).2.2.2
    rw [show (2^64 - 1 : Nat) = 0xffffffffffffffff from rfl]
    rw [← wand]
    rw [this]
    show 8 * le64 M1 (0x33e0 + 24) = 8 * Rec.sgn8 (fun a => out.getD a 0)
    rw [← le64_sgn, le64_congr M1 (fun a => out.getD a 0) (0x33e0 + 24) 0 (fun t ht => by
      rw [show 0x33e0 + 24 + t = 0x33f8 + t by omega, hrate t (by omega), Nat.zero_add])]
  rw [esr] at r3
  have r4 := pJOuter E impl helper fw ksz kof C 0x3400 217 0xbf8f hp (8 * Rec.sgnOf out) fp 0x34a0 0x33f8 0x800 hp
    b3 b4 b5 b6 R M1 136 out
  rw [sub32 0x34a0 (by decide) (by decide)] at r4
  generalize hM2 : mstore M1 0 0x100000000007fe00000000000000000000000000000000000 = M2 at r4
  have f2 : ∀ x, 32 ≤ x → M2 x = M1 x := fun x hx => by rw [← hM2]; exact Rec.mstore_out _ _ _ _ (Or.inr (by omega))
  have b2 : ∀ x, M2 x < 256 := by rw [← hM2]; exact Rec.mstore_lt _ _ _ hb1
  have p2 : PolyAt M2 (0x34a0 + 32) (fun _ => 0) := by
    intro k hk
    apply (Hint.wordN_zero_iff 8 _ _).mpr
    intro t ht
    rw [f2 _ (by omega), show 0x34a0 + 32 + 8 * k + t = 0x34c0 + (8 * k + t) by omega, hzero _ (by omega)]
  have s2 : ScrAt M2 := by rw [← hM2]; exact scr_mstore M1
  have t2 : StAt M2 fp S := stAt_frame M1 M2 fp S hSt (fun x a1 a2 => f2 x (by omega))
  have erd : readMem M2 0x3400 (0x34a0 - 32 - 0x3400) = out.drop 8 := by
    rw [show (0x34a0 - 32 - 0x3400 : Nat) = 128 by decide]
    apply rm_of_getD _ _ _ _ (by rw [List.length_drop, hol])
    intro t ht
    rw [f2 _ (by omega), show 0x3400 + t = 0x33f8 + (8 + t) by omega, hrate _ (by omega), getD_drop']
  have hnv2 : ∀ k, ((readMem M2 0x3400 (0x34a0 - 32 - 0x3400) ++ blocks P k S).foldl fy
      (217, 8 * Rec.sgnOf out / 8, fun _ => 0)).1 ≠ 256 := by
    intro k hk
    rw [erd, Nat.mul_div_cancel_left _ (by decide : 0 < 8)] at hk
    have hT : ∀ v ∈ out.drop 8 ++ blocks P k S, v < 256 := by
      intro v hv
      rcases List.mem_append.mp hv with h | h
      · exact hob v (List.mem_of_mem_drop h)
      · exact blocks_lt P k S v h
    obtain ⟨c, hc⟩ := sample_of_fy44 (Rec.sgnOf out) _ hT _ hk
    exact hnv k c hc
  have D := rf_loop_divJ' E impl helper fw ksz kof C P hp hperm hPl fp 0x34a0 0x800 hp b3 b4 b5 b6 R (by omega)
    (by decide) hf2 0x3400 217 (8 * Rec.sgnOf out) (fun _ => 0) S M2 136 out (by decide) (by decide) (by decide)
    b2 p2 s2 t2 hSl hnv2
  rw [show (0x34a0 - 168 : Nat) = 0x33f8 from rfl, show (0x34a0 - 32 : Nat) = 0x3480 from rfl] at D
  exact div_of_run r1 (div_of_run r2 (div_of_run r3 (div_of_run r4 D)))

end L16j
