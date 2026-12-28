/- SPDX-License-Identifier: MIT
   W4: t1 of a verifying key given in the transform domain (14024), and the two entries of A (7784): every polynomial
   explicit, or rho written in the layout of the 4-way state. -/
import W4.ALoop

set_option autoImplicit false
set_option linter.deprecated false

namespace W4
open X4 (weave weave_lt X4Perm)
open L6c MLDSA MLDSA.KS MLDSA.KS.Wire MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host

theorem wordsMem_cons (w : Nat) (L : List Nat) (mem : Nat → Nat) (d : Nat) :
    wordsMem mem d (w :: L) = wordsMem (mstore mem d w) (d + 32) L := rfl

/-- The loop over the explicit polynomials of t1. -/
theorem t0Loop (E : Env3) (K : Imms) (C : W4Code E K) (d p : Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
    (m0 : Nat → Nat) (hd : d < 2^66) (hp : p < 2^64) (k : Nat) (hk : k < 256) (N : Nat) :
    ∀ (i : Nat) (mem : Nat → Nat), i + N = k → (∀ x, mem x < 256) →
      (∀ j, j < i → WordsAt mem (d + 1056 * j) (polyWords E.toEnv.cd (p + 736 * j))) →
      (∀ x, (x < d ∨ d + 1056 * k ≤ x) → mem x = m0 x) →
      ∃ mem', Run E ⟨14052, (d + 1056 * i) :: (d + 1056 * k) :: (p + 736 * i) :: S, mem, rds⟩ buf
          ⟨7784, (p + 736 * k) :: S, mem', rds⟩ buf ∧ (∀ x, mem' x < 256) ∧
        (∀ j, j < k → WordsAt mem' (d + 1056 * j) (polyWords E.toEnv.cd (p + 736 * j))) ∧
        (∀ x, (x < d ∨ d + 1056 * k ≤ x) → mem' x = m0 x) := by
  induction N with
  | zero =>
    intro i mem hi hb hd0 hf
    have : i = k := by omega
    subst this
    exact ⟨mem, wT0Out E K C _ _ _ mem rds buf (by rw [if_neg (Nat.lt_irrefl _)]), hb, hd0, hf⟩
  | succ N ih =>
    intro i mem hi hb hd0 hf
    have hik : i < k := by omega
    have s := wT0 E K C (d + 1056 * i) (d + 1056 * k) (p + 736 * i) S mem rds buf (by rw [if_pos (by omega)]; decide)
    unfold wT0_mem at s
    rw [wadd_small _ _ (by omega), wadd_small _ _ (by omega)] at s
    have u := unpackRun E K C (d + 1056 * i + 1056) 32 (p + 736 * i)
      (0x370d :: (d + 1056 * i + 1056) :: (d + 1056 * k) :: S) rds buf (mstore mem (d + 1056 * i) 32)
      (by omega) (by omega) (by omega) (by omega)
    rw [show d + 1056 * i + 1056 - 32 * 32 = d + 1056 * i + 32 by omega] at u
    have v := wU1T E K C (d + 1056 * i + 1056) (p + 736 * i + 23 * 32) (d + 1056 * i + 1056) (d + 1056 * i + 1056)
      (d + 1056 * k) S (wordsMem (mstore mem (d + 1056 * i) 32) (d + 1056 * i + 32) (grpsL E.toEnv.cd (p + 736 * i) 32))
      rds buf (by rw [if_neg (Nat.lt_irrefl _)])
    have r1 := run_trans s (run_trans u v)
    have em : wordsMem (mstore mem (d + 1056 * i) 32) (d + 1056 * i + 32) (grpsL E.toEnv.cd (p + 736 * i) 32) =
        wordsMem mem (d + 1056 * i) (polyWords E.toEnv.cd (p + 736 * i)) := by
      unfold polyWords; rw [grpsL_range]
      exact (wordsMem_cons _ _ _ _).symm
    rw [em, show d + 1056 * i + 1056 = d + 1056 * (i + 1) by omega,
      show p + 736 * i + 23 * 32 = p + 736 * (i + 1) by omega] at r1
    have F : ∀ x, (x < d + 1056 * i ∨ d + 1056 * i + 1056 ≤ x) →
        wordsMem mem (d + 1056 * i) (polyWords E.toEnv.cd (p + 736 * i)) x = mem x := fun x hx =>
      wordsMem_out _ _ _ _ (by rw [polyWords_length]; omega)
    obtain ⟨m2, r2, R⟩ := ih (i + 1) (wordsMem mem (d + 1056 * i) (polyWords E.toEnv.cd (p + 736 * i))) (by omega)
      (wordsMem_lt _ _ _ hb) (fun j hj => by
        by_cases hji : j = i
        · subst hji
          exact fun a ha => wordsMem_at _ _ _ _ ha (polyWords_lt _ _)
        · exact wordsAt_frame _ _ _ _ (hd0 j (by omega)) (fun x h1 h2 => F x (by rw [polyWords_length] at h2; omega)))
      (fun x hx => by rw [F x (by omega), hf x hx])
    exact ⟨m2, run_trans r1 r2, R⟩

/-- The mask word is full exactly when no polynomial of A is derived. -/
theorem allOnes (n : Nat) (hn : n < 256) (h0 : 0 < n) :
    wadd (wshl n 1) 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff = 2^n - 1 := by
  have h1 : (2:Nat)^n < 2^256 := Nat.pow_lt_pow_right (by decide) hn
  have h2 : 1 ≤ (2:Nat)^n := Nat.one_le_two_pow
  have e : wshl n 1 = 2^n := by unfold wshl W; rw [if_pos hn, Nat.one_mul, Nat.mod_eq_of_lt h1]
  rw [e]
  exact wadd_neg _ 1 _ (by decide) h2 h1

/-- What the loops over A receive: the frame of the front end, the template, and the bytes. -/
structure Pre (P : Par) (mem : Nat → Nat) : Prop where
  bytes : ∀ x, mem x < 256
  spk : wordAt mem 224 = P.pk
  sB : wordAt mem 320 = P.B

theorem weave4 (x : Nat) (hx : x < 2^64) :
    wmul (spr 6 3 (spr 24 12 (spr 96 48 x 0xffff0000000000000000000000000000ffff 0xffff0000000000000000000000000000ffff0000000000000000)
      0xf0000000f0000000f0000000f0000000f0000000f0000000f0000000f
      0xf0000000f0000000f0000000f0000000f0000000f0000000f0000000f0000)
      0x101010101010101010101010101010101010101010101010101010101010101
      0x1010101010101010101010101010101010101010101010101010101010101010) 15 = weave (fun _ => x) := weave_const x hx

/-- The memory of `wAD`: four words above the fills, and the cursor. -/
def adMem (mem : Nat → Nat) (B : Nat) (T : Nat → Nat) : Nat → Nat :=
  mstore (mstore (mstore (mstore (mstore mem (B + 2592) (weave fun _ => T 0)) (B + 2624) (weave fun _ => T 1)) (B + 2656)
    (weave fun _ => T 2)) (B + 2688) (weave fun _ => T 3)) 288 0

theorem wAD_mem_eq (E : Env3) (mem : Nat → Nat) (B : Nat) (T : Nat → Nat) (hB : B < 2^64) (hT : StAt mem (B + 3520) T)
    (hTl : ∀ i, T i < 2^64) : wAD_mem E mem B = adMem mem B T := by
  have a : ∀ c, c < 2^64 → wadd B c = B + c := fun c hc => wadd_small _ _ (by omega)
  have h0 := hT 0 (by decide)
  have h1 := hT 1 (by decide)
  have h2 := hT 2 (by decide)
  have h3 := hT 3 (by decide)
  simp only [Nat.mul_zero, Nat.add_zero, Nat.mul_one, Nat.add_assoc, Nat.reduceMul, Nat.reduceAdd] at h0 h1 h2 h3
  unfold wAD_mem adMem
  rw [a 0xa20 (by decide), a 0xa40 (by decide), a 0xa60 (by decide), a 0xa80 (by decide), a 0xdc0 (by decide),
    a 0xde0 (by decide), a 0xe00 (by decide), a 0xe20 (by decide), h0, h1, h2, h3, weave4 _ (hTl 0), weave4 _ (hTl 1),
    weave4 _ (hTl 2), weave4 _ (hTl 3)]

theorem adMem_out (mem : Nat → Nat) (B : Nat) (T : Nat → Nat) (x : Nat) (h1 : x < 288 ∨ 320 ≤ x)
    (h2 : x < B + 2592 ∨ B + 2720 ≤ x) : adMem mem B T x = mem x := by
  unfold adMem
  rw [Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega),
    Rec.mstore_out _ _ _ _ (by omega), Rec.mstore_out _ _ _ _ (by omega)]

/-- From the derived entry of A to the last loop: every derived polynomial is found. -/
theorem entryD (E : Env3) (K : Imms) (C : W4Code E K) (hx : K.k4 ≠ 0 → X4Perm E K.k4)
    (hcz : ∀ i, E.toEnv.cd (E.cdsize + i) = 0) (P : Par) (H : ParOK P E.toEnv.cd) (helper n a b : Nat) (S : List Nat)
    (hperm : ∀ T, (∀ i, T i < 2^64) → E.toEnv.call helper (encState T) = some (encState (keccakF T)))
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (I : Pre P mem) (hT : StAt mem (P.B + 3520) P.T)
    (hm : maskW E.toEnv.cd (P.nA + 7) P.w ≠ 2^P.nA - 1) (h0 : 0 < P.nA) :
    ∃ mem' rds' buf', Run E ⟨7784, P.cs :: (P.nA + 7) :: P.l :: P.k :: P.w :: n :: helper :: a :: b :: S, mem, rds⟩ buf
        ⟨7887, P.l :: (P.nA + 7) :: P.pk :: P.k :: 0 :: P.w :: n :: (P.cs + rk P.mb P.nA) :: a :: b :: S, mem', rds'⟩ buf' ∧
      GInv P E.toEnv.cd mem P.nA mem' := by
  have hB0 := H.B0
  have hB1 := H.B1
  have hn := H.nA
  have a1 : ∀ c, c < 2^64 → wadd P.B c = P.B + c := fun c hc => wadd_small _ _ (by omega)
  have s := wAD E K C P.cs (P.nA + 7) P.l P.k P.w n helper P.B (a :: b :: S) mem rds buf I.sB
    (by rw [a1 _ (by decide)]; omega) (by rw [a1 _ (by decide), a1 _ (by decide)]; omega) (by rw [a1 _ (by decide)]; omega)
    (by rw [a1 _ (by decide), a1 _ (by decide)]; omega) (by rw [a1 _ (by decide), a1 _ (by decide)]; omega)
    (by rw [a1 _ (by decide)]; omega) (by rw [a1 _ (by decide), a1 _ (by decide)]; omega)
    (by rw [a1 _ (by decide), a1 _ (by decide)]; omega) (by rw [a1 _ (by decide), a1 _ (by decide)]; omega)
    (by
      rw [nA_wmul P _ H, allOnes _ (by omega) h0]
      show wxor (maskW E.toEnv.cd (P.nA + 7) P.w) _ ≠ 0
      intro h
      exact hm (by
        unfold wxor at h
        exact Nat.eq_of_testBit_eq (fun i => by
          have := congrArg (fun z => Nat.testBit z i) h
          simpa [Nat.testBit_xor] using this)))
  rw [wAD_mem_eq E mem P.B P.T hB1 hT H.T] at s
  have fr := adMem_out mem P.B P.T
  have wl : ∀ i, i < 4 → weave (fun _ => P.T i) < 2^256 := fun i _ => weave_lt _
  have G0 : GInv P E.toEnv.cd mem 0 (adMem mem P.B P.T) := by
    refine ⟨?_, ?_, ?_, ?_, ?_, ?_, fun i hi => absurd hi (by omega), fun i hi => absurd hi (by omega), ?_⟩
    · unfold adMem
      exact Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ (Rec.mstore_lt _ _ _ I.bytes))))
    · rw [Rec.wordAt_congr _ mem _ (fun j hj => fr _ (by omega) (by omega))]; exact I.spk
    · unfold adMem; exact Rec.wordAt_mstore _ _ _ (by decide)
    · rw [Rec.wordAt_congr _ mem _ (fun j hj => fr _ (by omega) (by omega))]; exact I.sB
    · exact stAt_frame _ _ _ _ hT (fun x h1 h2 => fr x (by omega) (by omega))
    · intro i hi
      have hi' : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 := by omega
      unfold adMem
      rcases hi' with rfl | rfl | rfl | rfl
      · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega),
          wordAt_mstore_ne _ _ _ _ (by omega)]
        exact Rec.wordAt_mstore _ _ _ (wl 0 hi)
      · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega)]
        exact Rec.wordAt_mstore _ _ _ (wl 1 hi)
      · rw [wordAt_mstore_ne _ _ _ _ (by omega), wordAt_mstore_ne _ _ _ _ (by omega)]
        exact Rec.wordAt_mstore _ _ _ (wl 2 hi)
      · rw [wordAt_mstore_ne _ _ _ _ (by omega)]
        exact Rec.wordAt_mstore _ _ _ (wl 3 hi)
    · intro x hx
      have epk : P.pk = P.B + 4480 := rfl
      exact fr x (by omega) (by omega)
  obtain ⟨m', rd', b', r, G⟩ := groups E K C hx hcz P H mem helper n a b S hperm P.nA 0 (adMem mem P.B P.T) rds buf
    (by omega) (Nat.zero_le _) G0
  exact ⟨m', rd', b', run_trans s r, G⟩

/-- From the explicit entry of A to the last loop. -/
theorem entryF (E : Env3) (K : Imms) (C : W4Code E K) (P : Par) (H : ParOK P E.toEnv.cd) (helper n a b : Nat)
    (S : List Nat) (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (I : Pre P mem)
    (hm : maskW E.toEnv.cd (P.nA + 7) P.w = 2^P.nA - 1) (h0 : 0 < P.nA) :
    Run E ⟨7784, P.cs :: (P.nA + 7) :: P.l :: P.k :: P.w :: n :: helper :: a :: b :: S, mem, rds⟩ buf
      ⟨7887, P.l :: (P.nA + 7) :: P.pk :: P.k :: 0 :: P.w :: n :: P.cs :: a :: b :: S, mem, rds⟩ buf := by
  have hn := H.nA
  exact wAF E K C P.cs (P.nA + 7) P.l P.k P.w n helper P.pk (a :: b :: S) mem rds buf I.spk (by
    rw [nA_wmul P _ H, allOnes _ (by omega) h0]
    show wxor (maskW E.toEnv.cd (P.nA + 7) P.w) _ = 0
    rw [hm]; exact Nat.xor_self _)

/-- **A**: from 7784 to the end of the loop over A, whatever the mask. -/
theorem aRun (E : Env3) (K : Imms) (C : W4Code E K) (hx : K.k4 ≠ 0 → X4Perm E K.k4)
    (hcz : ∀ i, E.toEnv.cd (E.cdsize + i) = 0) (P : Par) (H : ParOK P E.toEnv.cd) (helper n a b : Nat) (S : List Nat)
    (hperm : (∃ f, f < P.nA ∧ P.mb f = false) →
      ∀ T, (∀ i, T i < 2^64) → E.toEnv.call helper (encState T) = some (encState (keccakF T)))
    (mem : Nat → Nat) (rds : Nat) (buf : List Nat) (I : Pre P mem)
    (hT : (∃ f, f < P.nA ∧ P.mb f = false) → StAt mem (P.B + 3520) P.T)
    (hmb : ∀ f, f < P.nA → P.mb f = (maskW E.toEnv.cd (P.nA + 7) P.w).testBit f)
    (hML : maskW E.toEnv.cd (P.nA + 7) P.w < 2^P.nA) (h0 : 0 < P.nA) :
    ∃ mem' rds' buf', Run E ⟨7784, P.cs :: (P.nA + 7) :: P.l :: P.k :: P.w :: n :: helper :: a :: b :: S, mem, rds⟩ buf
        ⟨7887, P.l :: (P.nA + 7) :: (P.pk + 1056 * P.nA) :: P.k :: P.nA :: P.w :: n ::
          pAt P E.toEnv.cd (P.cs + rk P.mb P.nA) P.nA :: a :: b :: S, mem', rds'⟩ buf' ∧
      (∀ x, mem' x < 256) ∧
      (∀ j, j < P.nA → WordsAt mem' (P.pk + 1056 * j) (pW P E.toEnv.cd j (pAt P E.toEnv.cd (P.cs + rk P.mb P.nA) j))) ∧
      (∀ x, ((192 ≤ x ∧ x < 256) ∨ P.pk + 1056 * P.nA ≤ x) → mem' x = mem x) := by
  have hB0 := H.B0
  have hn := H.nA
  have hcs := H.cs
  have hrk := rk_le P.mb P.nA
  have epk : P.pk = P.B + 4480 := rfl
  have fin : ∀ (mB : Nat → Nat) (rd1 : Nat) (bf1 : List Nat), (∀ x, mB x < 256) → wordAt mB 320 = P.B →
      (∀ i, i < P.nA → P.mb i = false → Words mB (P.dst i) (P.acc E.toEnv.cd i)) →
      (∀ i, i < P.nA → P.mb i = false → mB (P.B + 2528 + i) = (P.acc E.toEnv.cd i).length / 8) →
      (∀ x, ((192 ≤ x ∧ x < 256) ∨ P.pk + 1056 * P.nA ≤ x) → mB x = mem x) →
      Run E ⟨7784, P.cs :: (P.nA + 7) :: P.l :: P.k :: P.w :: n :: helper :: a :: b :: S, mem, rds⟩ buf
        ⟨7887, P.l :: (P.nA + 7) :: P.pk :: P.k :: 0 :: P.w :: n :: (P.cs + rk P.mb P.nA) :: a :: b :: S, mB, rd1⟩ bf1 →
      ∃ mem' rds' buf', Run E ⟨7784, P.cs :: (P.nA + 7) :: P.l :: P.k :: P.w :: n :: helper :: a :: b :: S, mem, rds⟩ buf
        ⟨7887, P.l :: (P.nA + 7) :: (P.pk + 1056 * P.nA) :: P.k :: P.nA :: P.w :: n ::
          pAt P E.toEnv.cd (P.cs + rk P.mb P.nA) P.nA :: a :: b :: S, mem', rds'⟩ buf' ∧
      (∀ x, mem' x < 256) ∧
      (∀ j, j < P.nA → WordsAt mem' (P.pk + 1056 * j) (pW P E.toEnv.cd j (pAt P E.toEnv.cd (P.cs + rk P.mb P.nA) j))) ∧
      (∀ x, ((192 ≤ x ∧ x < 256) ∨ P.pk + 1056 * P.nA ≤ x) → mem' x = mem x) := by
    intro mB rd1 bf1 hb hB hw hf hfr r1
    obtain ⟨m2, r2, I2⟩ := aLoop E K C P H (P.cs + rk P.mb P.nA) n (a :: b :: S) (by omega) mB hB hf rd1 bf1 P.nA 0 mB
      (by omega) ⟨hb, fun j hj => absurd hj (by omega), fun i _ h2 h3 => hw i h2 h3, fun x _ => rfl⟩
    rw [show P.pk + 1056 * 0 = P.pk by omega] at r2
    exact ⟨m2, rd1, bf1, run_trans r1 r2, I2.bytes, I2.done, fun x hx => by
      rw [I2.frame x (by omega), hfr x hx]⟩
  by_cases hm : maskW E.toEnv.cd (P.nA + 7) P.w = 2^P.nA - 1
  · have hall : ∀ f, f < P.nA → P.mb f = true := fun f hf => by
      rw [hmb f hf, hm, Nat.testBit_two_pow_sub_one]; exact decide_eq_true hf
    have hr0 : ∀ m, m ≤ P.nA → rk P.mb m = 0 := by
      intro m
      induction m with
      | zero => intro _; rfl
      | succ m ih => intro hm'; unfold rk; rw [ih (by omega), if_pos (hall m (by omega))]
    have r := entryF E K C P H helper n a b S mem rds buf I hm h0
    exact fin mem rds buf I.bytes I.sB (fun i hi h => by rw [hall i hi] at h; cases h)
      (fun i hi h => by rw [hall i hi] at h; cases h) (fun x _ => rfl) (by rw [hr0 _ (Nat.le_refl _)]; exact r)
  · have hex : ∃ f, f < P.nA ∧ P.mb f = false := by
      apply Classical.byContradiction
      intro hc
      apply hm
      apply Nat.eq_of_testBit_eq
      intro i
      rw [Nat.testBit_two_pow_sub_one]
      by_cases hi : i < P.nA
      · rw [decide_eq_true hi, ← hmb i hi]
        cases h : P.mb i with
        | true => rfl
        | false => exact absurd ⟨i, hi, h⟩ hc
      · rw [decide_eq_false hi]
        exact Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hML (Nat.pow_le_pow_right (by decide) (by omega)))
    obtain ⟨mB, rd1, bf1, r, G⟩ := entryD E K C hx hcz P H helper n a b S (hperm hex) mem rds buf I (hT hex) hm h0
    refine fin mB rd1 bf1 G.bytes G.sB G.words G.fill (fun x hx => ?_) r
    by_cases h224 : 224 ≤ x ∧ x < 256
    · have e : wordAt mB 224 = wordAt mem 224 := by rw [G.spk, I.spk]
      have hx' : x = 224 + (x - 224) := by omega
      rw [hx', ← Rec.bt_wordAt mB 224 _ G.bytes (by omega), e, Rec.bt_wordAt mem 224 _ I.bytes (by omega)]
    · exact G.frame x (by omega)

end W4
