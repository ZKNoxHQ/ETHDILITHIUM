/- SPDX-License-Identifier: MIT
   L12i: the challenge stage after the refill routine: from its return at pc 3039 to 2452, the forward call on
   the 2048 bytes of the polynomial (the forward kernel's raw mode, L12e `fwd65_raw_full`).

   `fwd_raw_call`: the forward kernel's answer on 2048 bytes whose 64 words pack the challenge (KS `pk`).
   `raw_words`: the 256 lanes of 8 bytes of the polynomial (KS `PolyAt`, coefficient k in lane k xor 3) give
   these words. `post65`: the run 3039 -> 2452. -/
import L12i.First
import MLDSA.KS.Host.RfRun
import MLDSA.KS.Host.BallN

set_option autoImplicit false

namespace L12i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 L12 L12b L12g L12h
open MLDSA.KS.Inv (pk)
open MLDSA.Ball (lane)
open MLDSA.KS.Host (PolyAt lane_quad)
open MLDSA.KS.Q (wm_in wm_out rm_length rm_getD cdOfL)

/-- The coefficients of the challenge are residues. -/
theorem sample_lt65 (sg : Nat) (T : List Nat) (c : Nat → Nat) (h : sampleNoble .l65 sg T = some c) (k : Nat) :
    c k < 8380417 := by
  unfold sampleNoble Ball.runN at h
  cases hn : Ball.noble Level.l65.tau (256 - Level.l65.tau) sg Ball.zero (T.map (· % 256)) with
  | none => rw [hn] at h; cases h
  | some r =>
    rw [hn] at h
    have e : c = fun k => Ball.repr (r.2.1 k) := (Option.some.inj h).symm
    rw [e]
    show ((r.2.1 k) % (MLDSA.q : Int)).toNat < 8380417
    have h1 := Int.emod_nonneg (r.2.1 k) (show (MLDSA.q : Int) ≠ 0 by decide)
    have h2 := Int.emod_lt_of_pos (r.2.1 k) (show (0 : Int) < MLDSA.q by decide)
    have : (MLDSA.q : Int) = 8380417 := rfl
    omega

/-- The forward kernel on 2048 bytes that pack a polynomial of residues (raw mode). -/
theorem fwd_raw_call {F : Env3} {hp fw mx : Nat} {hc : List UInt8} (S : SubCalls65 F hp fw mx hc) (K : List Nat)
    (hK : K.length = 2048) (c : Nat → Nat) (hcq : ∀ k, k < 256 → c k < 8380417)
    (hraw : ∀ n, n < 64 → cdword (cdOfL K) (32 * n) = pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3))) :
    F.toEnv.call fw K = some (L12e.fwdOut fun k => (transformE false c).getD k 0) := by
  obtain ⟨G, FC, KF, R⟩ := S.fwd K (by omega)
  obtain ⟨m', h⟩ := L12e.fwd65_raw_full G FC (by rw [KF.size, hK]; decide) (by rw [KF.size, hK]; decide)
    (by rw [KF.size, hK]; decide) c hcq (fun n hn => by rw [KF.cd]; exact hraw n hn) [] (fun _ => 0) 0
  exact ans_of_reach3 R _ m' h

/-- The 64 words of the polynomial at `base`, as the calldata of the kernel. -/
theorem raw_words (M : Nat → Nat) (base : Nat) (hM : ∀ x, base ≤ x → M x < 256) (c : Nat → Nat)
    (hpoly : PolyAt M base (fun k => c (lane k))) :
    ∀ n, n < 64 → cdword (cdOfL (readMem M base 2048)) (32 * n) =
      pk (c (4 * n)) (c (4 * n + 1)) (c (4 * n + 2)) (c (4 * n + 3)) := by
  intro n' hn'
  have hKb : ∀ v ∈ readMem M base 2048, v < 256 := rm_lt_hi M base base 2048 hM (Nat.le_refl _)
  have e : cdword (cdOfL (readMem M base 2048)) (32 * n') = wordN 32 M (base + 32 * n') := by
    show wordAt (fun a => ((cdOfL (readMem M base 2048)) a).toNat) (32 * n') = _
    rw [wordAt_eq]
    apply wordN_shift
    intro i hi
    show ((cdOfL (readMem M base 2048)) (32 * n' + i)).toNat = M (base + 32 * n' + i)
    rw [MLDSA.KS.Rec.cdOfL_toNat _ hKb, rm_getD _ _ _ _ (by omega), Nat.add_assoc]
  have l : ∀ t, t < 4 → wordN 8 M (base + 32 * n' + 8 * t) = c (4 * n' + (3 - t)) := by
    intro t ht
    have := hpoly (4 * n' + t) (by omega)
    rw [show base + 8 * (4 * n' + t) = base + 32 * n' + 8 * t by omega] at this
    rw [this]
    show c (lane (4 * n' + t)) = _
    rw [lane_quad _ (by omega), show (4 * n' + t) / 4 = n' by omega, show (4 * n' + t) % 4 = t by omega]
  have l0 : wordN 8 M (base + 32 * n') = c (4 * n' + 3) := l 0 (by decide)
  have l1 : wordN 8 M (base + 32 * n' + 8 * 1) = c (4 * n' + 2) := l 1 (by decide)
  have l2 : wordN 8 M (base + 32 * n' + 8 * 2) = c (4 * n' + 1) := l 2 (by decide)
  have l3 : wordN 8 M (base + 32 * n' + 8 * 3) = c (4 * n') := l 3 (by decide)
  rw [e, show (32 : Nat) = 8 + (8 + (8 + 8)) from rfl, wordN_add, wordN_add, wordN_add, l0,
    show base + 32 * n' + 8 = base + 32 * n' + 8 * 1 from rfl, l1,
    show base + 32 * n' + 8 * 1 + 8 = base + 32 * n' + 8 * 2 from rfl, l2,
    show base + 32 * n' + 8 * 2 + 8 = base + 32 * n' + 8 * 3 from rfl, l3]
  unfold pk
  omega

section
variable {E : Env3} {hp hh fw mx : Nat}

/-- **After the refill**: from the return of the refill routine at 3039 to 2452, the forward kernel's answer on
    the challenge c (lanes at 18538) written at 16490. -/
theorem post65 (C : VCode65 E hp hh fw mx) (SC : SubCalls65 E hp fw mx L12f.img170) (R : List Nat)
    (M : Nat → Nat) (rds : Nat) (buf : List Nat) (hM : ∀ x, 16490 ≤ x → M x < 256) (c : Nat → Nat)
    (hcq : ∀ k, k < 256 → c k < 8380417) (hpoly : PolyAt M 18538 (fun k => c (lane k))) :
    Run E ⟨3039, fw :: 2048 :: 16490 :: 3080 :: R, M, rds⟩ buf
      ⟨2452, 1 :: R, writeMem M 16490 (L12e.fwdOut fun k => (transformE false c).getD k 0), 3080⟩
      (L12e.fwdOut fun k => (transformE false c).getD k 0) := by
  have s := run_jumpdest E 3039 3040 rfl (fw :: 2048 :: 16490 :: 3080 :: R) M rds buf (C.byte 3039 91 (by decide +kernel))
  replace s := run_trans s (run_segV C 3040 s3040 3 k3040 3043 rfl _ _ _ _ _ _ (r3040 E _ _))
  replace s := run_trans s (run_jump E 3043 2443 _ _ _ _ (C.byte 3043 86 (by decide +kernel)) (C.jd 2443 (by decide)))
  replace s := run_trans s (run_jumpdest E 2443 2444 rfl _ _ _ _ (C.byte 2443 91 (by decide +kernel)))
  replace s := run_trans s (run_segV C 2444 s2444 7 k2444 2451 rfl _ _ _ _ _ _ (r2444 E _ _ _ _ _))
  rw [show wadd 16490 0x800 = 18538 by decide] at s
  have hcall := fwd_raw_call SC (readMem M 18538 2048) (rm_length _ _ _) c hcq
    (raw_words M 18538 (fun x hx => hM x (by omega)) c hpoly)
  have s2 := run_call E 2451 2452 rfl E.toEnv.gas fw 18538 2048 16490 3080 R M rds buf
    (C.byte 2451 250 (by decide +kernel)) _ hcall
  have hBl := L12e.fwdOut_length (fun k => (transformE false c).getD k 0)
  rw [hBl, List.take_of_length_le (by rw [hBl]; exact Nat.le_refl _)] at s2
  exact run_trans s s2

end

end L12i
