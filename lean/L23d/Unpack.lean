/- SPDX-License-Identifier: MIT
   L23d: `unpack` (pc 4726, the helper of `_unpackZRotCalldata`), whole: seven iterations of three 27-byte windows
   and the 9-byte tail. It stores the 64 lazy words of one z row (cell `zq − F`, F the 18-bit field) after the
   length word 64 and answers a flag word whose `MASK` bits are clear iff every field is in [β+1, 2γ1−β−1]. -/
import L23d.Slots
import L21d.Loop
set_option autoImplicit false

namespace L23d
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire L19f L21c L21d L22a

/-- Field `n` (< 256) of the row whose windows start at calldata offset `s` (window m at `s + 27 m`, its fields
    from bit 8 on; the tail at `s + 566`, its fields from bit 16 on). -/
def fieldAt (cd : Nat → UInt8) (s n : Nat) : Nat :=
  if n < 252 then Fw cd (s + 27 * (n / 12)) (n % 12) else Ft cd (s + 566) (n - 252)

theorem fieldAt_lt (cd : Nat → UInt8) (s n : Nat) : fieldAt cd s n < 2 ^ 18 := by
  unfold fieldAt; split
  · exact Fw_lt _ _ _
  · exact bitsV_lt _ _

theorem and_or_zero (a b M : Nat) : wand (wor a b) M = 0 ↔ wand a M = 0 ∧ wand b M = 0 := by
  unfold wand wor
  constructor
  · intro h
    constructor
    · apply Nat.eq_of_testBit_eq; intro i
      have := congrArg (fun x => Nat.testBit x i) h
      simp only [Nat.testBit_and, Nat.testBit_or, Nat.zero_testBit] at this ⊢
      cases ha : a.testBit i <;> cases hM : M.testBit i <;> simp_all
    · apply Nat.eq_of_testBit_eq; intro i
      have := congrArg (fun x => Nat.testBit x i) h
      simp only [Nat.testBit_and, Nat.testBit_or, Nat.zero_testBit] at this ⊢
      cases hb : b.testBit i <;> cases hM : M.testBit i <;> simp_all
  · intro ⟨h1, h2⟩
    apply Nat.eq_of_testBit_eq; intro i
    have e1 := congrArg (fun x => Nat.testBit x i) h1
    have e2 := congrArg (fun x => Nat.testBit x i) h2
    simp only [Nat.testBit_and, Nat.testBit_or, Nat.zero_testBit] at e1 e2 ⊢
    cases ha : a.testBit i <;> cases hb : b.testBit i <;> cases hM : M.testBit i <;> simp_all

theorem zLast_mem_eq (E : Env3) (y0 y1 y2 y3 y4 y5 : Nat) (mem : Nat → Nat) :
    zLast_mem E y0 y1 y2 y3 y4 y5 mem = zLoop_mem E y0 y1 y2 y3 y4 y5 mem := rfl

theorem zLast_v11_eq' (E : Env3) (y0 y1 y2 y3 y4 y5 : Nat) (mem : Nat → Nat) :
    zLast_v11 E y0 y1 y2 y3 y4 y5 mem = zLoop_v11 E y0 y1 y2 y3 y4 y5 mem := rfl

/-- Memory and flags after `k` iterations (source `s`, row pointer `p`, return `r`, memory `m0` at the head). -/
def zIt (E : Env3) (s p r : Nat) (m0 : Nat → Nat) : Nat → (Nat → Nat) × Nat
  | 0 => (m0, 0)
  | k + 1 =>
    (zLoop_mem E (s + 81 * k) (p + 32 + 288 * k) (2 ^ 256 - 1) (p + 2048) r (zIt E s p r m0 k).2 (zIt E s p r m0 k).1,
     zLoop_v11 E (s + 81 * k) (p + 32 + 288 * k) (2 ^ 256 - 1) (p + 2048) r (zIt E s p r m0 k).2 (zIt E s p r m0 k).1)

theorem zIt_fst (E : Env3) (s p r : Nat) (m0 : Nat → Nat) (k : Nat) : (zIt E s p r m0 (k + 1)).1 =
    zLoop_mem E (s + 81 * k) (p + 32 + 288 * k) (2 ^ 256 - 1) (p + 2048) r (zIt E s p r m0 k).2 (zIt E s p r m0 k).1 :=
  rfl

theorem zIt_snd (E : Env3) (s p r : Nat) (m0 : Nat → Nat) (k : Nat) : (zIt E s p r m0 (k + 1)).2 =
    zLoop_v11 E (s + 81 * k) (p + 32 + 288 * k) (2 ^ 256 - 1) (p + 2048) r (zIt E s p r m0 k).2 (zIt E s p r m0 k).1 :=
  rfl

/-- The loop head after `k` iterations. -/
def zSt (E : Env3) (s p r : Nat) (m0 : Nat → Nat) (S : List Nat) (rds k : Nat) : St :=
  ⟨4751, (s + 81 * k) :: 81 :: 288 :: (p + 32 + 288 * k) :: (2 ^ 256 - 1) :: (p + 2048) :: r ::
    (zIt E s p r m0 k).2 :: S, (zIt E s p r m0 k).1, rds⟩

section
variable (E : Env3) (C : ECode E) (s p r : Nat) (m0 : Nat → Nat) (S : List Nat) (rds : Nat) (buf : List Nat)
  (hs : s + 600 < 2 ^ 32) (hp : 64 ≤ p) (hp2 : p + 2080 < 2 ^ 32)

include C hs hp2 in
theorem zIt_step (k : Nat) (hk : k < 6) :
    Run E (zSt E s p r m0 S rds k) buf (zSt E s p r m0 S rds (k + 1)) buf := by
  have h := zLoop E C (s + 81 * k) (p + 32 + 288 * k) (2 ^ 256 - 1) (p + 2048) r (zIt E s p r m0 k).2 S
    (zIt E s p r m0 k).1 rds buf (by rw [wadd_c _ _ (by omega), if_neg (by omega)])
  rw [wadd_c _ _ (by omega), wadd_c _ _ (by omega), show s + 81 * k + 81 = s + 81 * (k + 1) by omega,
    show p + 32 + 288 * k + 288 = p + 32 + 288 * (k + 1) by omega, ← zIt_fst, ← zIt_snd] at h
  exact h

include C hs hp2 in
theorem zIt_run : Run E (zSt E s p r m0 S rds 0) buf (zSt E s p r m0 S rds 6) buf :=
  L21d.run_iter E buf (zSt E s p r m0 S rds) 6 (fun k hk => zIt_step E C s p r m0 S rds buf hs hp2 k hk)

include hp hp2 in
theorem zIt_frame (k : Nat) (hk : k ≤ 7) (x : Nat) (ho : x < p + 32 ∨ p + 32 + 288 * k ≤ x) :
    (zIt E s p r m0 k).1 x = m0 x := by
  induction k with
  | zero => rfl
  | succ k ih =>
    rw [zIt_fst, zLoop_mem_fr _ _ _ _ _ _ _ _ (by omega) (by omega) x ?_ (Nat.zero_le _)]
    · exact ih (by omega) (by omega)
    · intro c hc
      simp only [List.mem_cons, List.mem_nil_iff, or_false] at hc
      rcases hc with h | h | h | h | h | h | h | h | h <;> subst h <;> omega

include hp hp2 hs in
theorem zIt_lanes (k : Nat) (hk : k ≤ 7) (w : Nat) (hw : w < 9 * k) (l : Nat) (hl : l < 4) :
    lane (wordAt (zIt E s p r m0 k).1 (p + 32 + 32 * w)) l = zq - fieldAt E.toEnv.cd s (4 * w + l) := by
  induction k with
  | zero => omega
  | succ k ih =>
    rw [zIt_fst]
    by_cases hw' : w < 9 * k
    · rw [wordAt_ext _ (zIt E s p r m0 k).1 _ (fun x h1 h2 => by
        rw [zLoop_mem_fr _ _ _ _ _ _ _ _ (by omega) (by omega) x ?_ (by omega)]
        intro c hc
        simp only [List.mem_cons, List.mem_nil_iff, or_false] at hc
        rcases hc with h | h | h | h | h | h | h | h | h <;> subst h <;> omega)]
      exact ih (by omega) hw'
    · rw [show p + 32 + 32 * w = (p + 32 + 288 * k) + 32 * (w - 9 * k) by omega,
        zLoop_lanes E (s + 81 * k) (p + 32 + 288 * k) _ _ _ _ (by omega) (by omega) _ (by omega) l hl]
      unfold fieldAt
      rw [if_pos (by omega), show s + 27 * ((4 * w + l) / 12) = s + 81 * k + 27 * ((w - 9 * k) / 3) by omega,
        show (4 * w + l) % 12 = 4 * ((w - 9 * k) % 3) + l by omega]

/-- The flag test of one window. -/
theorem win_flag (cd : Nat → UInt8) (a : Nat) (ha : a + 2 < 2 ^ 256) :
    wand (Xw (grp (wv cd a (a + 2)) (2 ^ 256 - 1))) MASK = 0 ↔ ∀ f, f < 12 → good (Fw cd a f) := by
  rw [(win_vals cd a ha).1]
  exact win_bad (Fw cd a) (fun f _ => Fw_lt cd a f)

include hs in
theorem zIt_flags (k : Nat) (hk : k ≤ 7) :
    wand (zIt E s p r m0 k).2 MASK = 0 ↔ ∀ n, n < 36 * k → good (fieldAt E.toEnv.cd s n) := by
  induction k with
  | zero =>
    constructor
    · intro _ n hn; omega
    · intro _; show wand 0 MASK = 0; unfold wand; exact Nat.zero_and _
  | succ k ih =>
    rw [zIt_snd, zLoop_v11_eq, and_or_zero, and_or_zero, and_or_zero, ih (by omega),
      L21d.wadd_s _ 2 (by omega), L21d.wadd_s _ 27 (by omega), L21d.wadd_s _ 29 (by omega),
      L21d.wadd_s _ 54 (by omega), L21d.wadd_s _ 56 (by omega),
      show s + 81 * k + 29 = s + 81 * k + 27 + 2 by omega, show s + 81 * k + 56 = s + 81 * k + 54 + 2 by omega,
      win_flag _ _ (by omega), win_flag _ _ (by omega), win_flag _ _ (by omega)]
    have e : ∀ n, n < 36 * (k + 1) → 36 * k ≤ n → ∃ w f, w < 3 ∧ f < 12 ∧ n = 36 * k + 12 * w + f :=
      fun n h1 h2 => ⟨(n - 36 * k) / 12, (n - 36 * k) % 12, by omega, by omega, by omega⟩
    have v : ∀ w f, w < 3 → f < 12 → fieldAt E.toEnv.cd s (36 * k + 12 * w + f) = Fw E.toEnv.cd (s + 81 * k + 27 * w) f :=
      fun w f hw hf => by
        unfold fieldAt
        rw [if_pos (by omega), show (36 * k + 12 * w + f) / 12 = 3 * k + w by omega,
          show (36 * k + 12 * w + f) % 12 = f by omega, show s + 27 * (3 * k + w) = s + 81 * k + 27 * w by omega]
    constructor
    · intro ⟨⟨⟨h0, hI⟩, h1⟩, h2⟩ n hn
      by_cases hn' : n < 36 * k
      · exact hI n hn'
      · obtain ⟨w, f, hw, hf, rfl⟩ := e n hn (by omega)
        rw [v w f hw hf]
        rcases (show w = 0 ∨ w = 1 ∨ w = 2 by omega) with rfl | rfl | rfl
        · exact h0 f hf
        · exact h1 f hf
        · exact h2 f hf
    · intro h
      refine ⟨⟨⟨fun f hf => ?_, fun n hn => h n (by omega)⟩, fun f hf => ?_⟩, fun f hf => ?_⟩
      · have := h (36 * k + 12 * 0 + f) (by omega); rwa [v 0 f (by omega) hf] at this
      · have := h (36 * k + 12 * 1 + f) (by omega); rwa [v 1 f (by omega) hf] at this
      · have := h (36 * k + 12 * 2 + f) (by omega); rwa [v 2 f (by omega) hf] at this

end

theorem wadd_m1 (x : Nat) (h1 : 1 ≤ x) (h2 : x < 2 ^ 256) :
    wadd x 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff = x - 1 :=
  by unfold wadd W; rw [show x + 0xffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffffff = (x - 1) + 2 ^ 256 by omega,
    Nat.add_mod_right, Nat.mod_eq_of_lt (by omega)]

/-- The tail flag test. -/
theorem tail_flag (cd : Nat → UInt8) (a : Nat) (ha : a + 2 < 2 ^ 256) :
    wand (Xt (tgrp (wv cd a (a + 2)) (2 ^ 256 - 1))) MASK = 0 ↔ ∀ l, l < 4 → good (Ft cd a l) := by
  rw [(tail_vals cd a ha).1]
  exact tail_bad (Ft cd a) (fun l _ => bitsV_lt _ _)

/-- **`unpack`, whole** (pc 4726 → the return address `r`): source `s`, row pointer `p`. -/
theorem unpack_run (E : Env3) (C : ECode E) (s p r : Nat) (S : List Nat) (mem : Nat → Nat) (rds : Nat)
    (buf : List Nat) (hs : s + 600 < 2 ^ 32) (hp : 64 ≤ p) (hp2 : p + 2080 < 2 ^ 32)
    (hN : wordAt mem 0 = 2 ^ 256 - 1) (hjd : E.toEnv.jd r = true) :
    ∃ (mem' : Nat → Nat) (fl : Nat),
      Run E ⟨4726, s :: p :: r :: S, mem, rds⟩ buf ⟨r, fl :: S, mem', rds⟩ buf ∧
      (∀ x, x < p ∨ p + 2080 ≤ x → mem' x = mem x) ∧
      (wand fl MASK = 0 ↔ ∀ n, n < 256 → good (fieldAt E.toEnv.cd s n)) ∧
      Packed mem' p (fun k => zq - fieldAt E.toEnv.cd s k) := by
  let m0 := mstore mem p 64
  have r0 := zFn E C s p r S mem rds buf
  rw [wadd_c _ _ (by omega), wadd_c _ _ (by omega), rd_ne _ _ _ _ (by omega), hN] at r0
  have r0' : Run E ⟨4726, s :: p :: r :: S, mem, rds⟩ buf (zSt E s p r m0 S rds 0) buf := r0
  have r1 := zIt_run E C s p r m0 S rds buf hs hp2
  have r2 := zLast E C (s + 81 * 6) (p + 32 + 288 * 6) (2 ^ 256 - 1) (p + 2048) r (zIt E s p r m0 6).2 S
    (zIt E s p r m0 6).1 rds buf (by rw [wadd_c _ _ (by omega), if_pos (by omega)]; decide)
  rw [zLast_mem_eq, zLast_v11_eq', ← zIt_fst, ← zIt_snd, wadd_c _ _ (by omega), wadd_c _ _ (by omega),
    show s + 81 * 6 + 81 = s + 567 by omega, show p + 32 + 288 * 6 + 288 = p + 2048 by omega] at r2
  have r3 := zTail E C (s + 567) (p + 2048) (2 ^ 256 - 1) (p + 2048) r (zIt E s p r m0 7).2 S (zIt E s p r m0 7).1
    rds buf
  have r4 := run_jump E 7365 r (zTail_v1 E (s + 567) (p + 2048) (2 ^ 256 - 1) (p + 2048) r (zIt E s p r m0 7).2
    (zIt E s p r m0 7).1 :: S) (zTail_mem E (s + 567) (p + 2048) (2 ^ 256 - 1) (p + 2048) r (zIt E s p r m0 7).2
    (zIt E s p r m0 7).1) rds buf (C.byte 7365 86 (by decide +kernel)) hjd
  refine ⟨_, _, run_trans (run_trans (run_trans (run_trans r0' r1) r2) r3) r4, ?_, ?_, ?_⟩
  · intro x ho
    rw [zTail_mem, zTail_m2_fr _ _ _ _ _ _ _ _ (by omega) (by omega) x
      (fun c hc => by simp only [List.mem_cons, List.mem_nil_iff, or_false] at hc; subst hc; omega) (Nat.zero_le _),
      zIt_frame E s p r m0 hp hp2 7 (by omega) x (by omega)]
    exact mstore_out _ _ _ _ (by omega)
  · rw [zTail_v1_eq, and_or_zero, zIt_flags E s p r m0 hs 7 (by omega), wadd_m1 _ (by omega) (by omega),
      L21d.wadd_s _ 1 (by omega), show s + 567 + 1 = s + 567 - 1 + 2 by omega, tail_flag _ _ (by omega)]
    constructor
    · intro ⟨ht, hI⟩ n hn
      by_cases hn' : n < 36 * 7
      · exact hI n hn'
      · have := ht (n - 252) (by omega)
        unfold fieldAt; rw [if_neg (by omega), show s + 566 = s + 567 - 1 by omega]; exact this
    · intro h
      refine ⟨fun l hl => ?_, fun n hn => h n (by omega)⟩
      have := h (252 + l) (by omega)
      unfold fieldAt at this
      rwa [if_neg (by omega), show 252 + l - 252 = l by omega, show s + 566 = s + 567 - 1 by omega] at this
  · have fr7 : ∀ a, a + 32 ≤ p + 2048 → 64 ≤ a →
        wordAt (zTail_mem E (s + 567) (p + 2048) (2 ^ 256 - 1) (p + 2048) r (zIt E s p r m0 7).2
          (zIt E s p r m0 7).1) a = wordAt (zIt E s p r m0 7).1 a := fun a h1 h2 =>
      wordAt_ext _ _ a (fun x hx1 hx2 => by
        rw [zTail_mem, zTail_m2_fr _ _ _ _ _ _ _ _ (by omega) (by omega) x
          (fun c hc => by simp only [List.mem_cons, List.mem_nil_iff, or_false] at hc; subst hc; omega) (by omega)])
    constructor
    · rw [fr7 p (by omega) hp, wordAt_ext _ m0 p (fun x hx1 hx2 => zIt_frame E s p r m0 hp hp2 7 (by omega) x
        (by omega)), rd_same]
    · intro k hk
      by_cases hk' : k / 4 < 63
      · rw [fr7 _ (by omega) (by omega), zIt_lanes E s p r m0 hs hp hp2 7 (by omega) (k / 4) (by omega) (k % 4)
          (Nat.mod_lt _ (by decide)), show 4 * (k / 4) + k % 4 = k by omega]
      · rw [show p + 32 + 32 * (k / 4) = p + 2048 by omega, zTail_slot, wadd_m1 _ (by omega) (by omega),
          L21d.wadd_s _ 1 (by omega), show s + 567 + 1 = s + 567 - 1 + 2 by omega,
          (tail_vals _ _ (by omega)).2 (k % 4) (Nat.mod_lt _ (by decide))]
        show _ = zq - fieldAt E.toEnv.cd s k
        unfold fieldAt
        rw [if_neg (by omega), show k - 252 = k % 4 by omega, show s + 566 = s + 567 - 1 by omega]

end L23d
