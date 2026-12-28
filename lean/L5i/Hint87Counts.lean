/- SPDX-License-Identifier: MIT
   The counts and the unused index bytes of the hint section of DFQ87X2.

   The calldata holds 75 index bytes at 32 and eight running counts at 107.
   head87_ok: the first test of the decoder (F87, header(87)) passes exactly
   when the counts do not decrease, the last one is at most 75 (`CountsOK87`)
   and the index bytes from the last count on are zero (`PadOK87`).
   split87_ok: the test of the wide path (a row of 32 indices or more). -/
import L5i.Hint87Frame
import MLDSA.KS.Hint.Counts

set_option autoImplicit false

namespace MLDSA.KS.L5i
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (bt cdword_bt bt_lt)
open MLDSA.KS.Hint (Dw tb_bit or_zero bit7_lt bit5_lt pow256 cdword_low_zero cdword_lt ones_shl split256)
open MLDSA.KS.L5e (shl3_eq pad_shl)

/-- Running count i of the hint section. -/
def cnt87 (cd : Nat → UInt8) (i : Nat) : Nat := (cd (107 + i)).toNat

theorem cnt87_lt (cd : Nat → UInt8) (i : Nat) : cnt87 cd i < 256 := UInt8.toNat_lt _

/-- The counts do not decrease and the last one is at most 75. -/
def CountsOK87 (cd : Nat → UInt8) : Prop :=
  cnt87 cd 0 ≤ cnt87 cd 1 ∧ cnt87 cd 1 ≤ cnt87 cd 2 ∧ cnt87 cd 2 ≤ cnt87 cd 3 ∧ cnt87 cd 3 ≤ cnt87 cd 4 ∧
    cnt87 cd 4 ≤ cnt87 cd 5 ∧ cnt87 cd 5 ≤ cnt87 cd 6 ∧ cnt87 cd 6 ≤ cnt87 cd 7 ∧ cnt87 cd 7 ≤ 75

/-- The index bytes from the last count on are zero. -/
def PadOK87 (cd : Nat → UInt8) : Prop := ∀ t, 32 + cnt87 cd 7 ≤ t → t < 107 → (cd t).toNat = 0

/-- Row size i: the difference of two consecutive counts. -/
def dlt87 (cd : Nat → UInt8) : Nat → Nat
  | 0 => cnt87 cd 0
  | i + 1 => cnt87 cd (i + 1) - cnt87 cd i

/-- The eight bytes d0 .. d7 as one number. -/
def val8 (d0 d1 d2 d3 d4 d5 d6 d7 : Nat) : Nat :=
  d0 * 256^7 + d1 * 256^6 + d2 * 256^5 + d3 * 256^4 + d4 * 256^3 + d5 * 256^2 + d6 * 256 + d7

theorem cw87_eq (cd : Nat → UInt8) :
    Cw87 cd = val8 (cnt87 cd 0) (cnt87 cd 1) (cnt87 cd 2) (cnt87 cd 3) (cnt87 cd 4) (cnt87 cd 5) (cnt87 cd 6)
      (cnt87 cd 7) := by
  have e := wordN_add 8 24 (fun a => (cd a).toNat) 107
  have hlt := wordN_lt 24 (fun a => (cd a).toNat) (107 + 8) (fun i _ => UInt8.toNat_lt _)
  have h8 : wordN 8 (fun a => (cd a).toNat) 107 =
      ((((((((0 * 256 + cnt87 cd 0) * 256 + cnt87 cd 1) * 256 + cnt87 cd 2) * 256 + cnt87 cd 3) * 256 +
        cnt87 cd 4) * 256 + cnt87 cd 5) * 256 + cnt87 cd 6) * 256 + cnt87 cd 7) := rfl
  show (if 192 < 256 then cdword cd 107 / 2^192 else 0) = _
  rw [if_pos (by decide), cdword_eq, show (32 : Nat) = 8 + 24 from rfl, e, h8]
  unfold val8
  generalize wordN 24 (fun a => (cd a).toNat) (107 + 8) = B at *
  omega

theorem bt24 (x : Nat) : bt 24 x = x / 256^7 % 256 ∧ bt 25 x = x / 256^6 % 256 ∧ bt 26 x = x / 256^5 % 256 ∧
    bt 27 x = x / 256^4 % 256 ∧ bt 28 x = x / 256^3 % 256 ∧ bt 29 x = x / 256^2 % 256 ∧
    bt 30 x = x / 256^1 % 256 ∧ bt 31 x = x / 256^0 % 256 := ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

theorem bytes8 (d0 d1 d2 d3 d4 d5 d6 d7 x : Nat) (h0 : d0 < 256) (h1 : d1 < 256) (h2 : d2 < 256) (h3 : d3 < 256)
    (h4 : d4 < 256) (h5 : d5 < 256) (h6 : d6 < 256) (h7 : d7 < 256) (hx : x = val8 d0 d1 d2 d3 d4 d5 d6 d7) :
    x / 256^7 % 256 = d0 ∧ x / 256^6 % 256 = d1 ∧ x / 256^5 % 256 = d2 ∧ x / 256^4 % 256 = d3 ∧
      x / 256^3 % 256 = d4 ∧ x / 256^2 % 256 = d5 ∧ x / 256^1 % 256 = d6 ∧ x / 256^0 % 256 = d7 := by
  unfold val8 at hx
  omega

theorem cases8 (i : Nat) (hi : i < 8) :
    i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 ∨ i = 6 ∨ i = 7 := by omega

/-- The bytes 24 + i of an eight-byte number. -/
theorem bt8_of (d : Nat → Nat) (x : Nat) (hd : ∀ i, i < 8 → d i < 256)
    (hx : x = val8 (d 0) (d 1) (d 2) (d 3) (d 4) (d 5) (d 6) (d 7)) : ∀ i, i < 8 → bt (24 + i) x = d i := by
  obtain ⟨t0, t1, t2, t3, t4, t5, t6, t7⟩ := bt24 x
  obtain ⟨b0, b1, b2, b3, b4, b5, b6, b7⟩ := bytes8 _ _ _ _ _ _ _ _ x (hd 0 (by decide)) (hd 1 (by decide))
    (hd 2 (by decide)) (hd 3 (by decide)) (hd 4 (by decide)) (hd 5 (by decide)) (hd 6 (by decide))
    (hd 7 (by decide)) hx
  intro i hi
  rcases cases8 i hi with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
  · exact t0.trans b0
  · exact t1.trans b1
  · exact t2.trans b2
  · exact t3.trans b3
  · exact t4.trans b4
  · exact t5.trans b5
  · exact t6.trans b6
  · exact t7.trans b7

theorem cw87_bytes (cd : Nat → UInt8) : ∀ i, i < 8 → bt (24 + i) (Cw87 cd) = cnt87 cd i :=
  bt8_of (cnt87 cd) _ (fun i _ => cnt87_lt cd i) (cw87_eq cd)

theorem dlt87_all (cd : Nat → UInt8) : dlt87 cd 0 = cnt87 cd 0 ∧ dlt87 cd 1 = cnt87 cd 1 - cnt87 cd 0 ∧
    dlt87 cd 2 = cnt87 cd 2 - cnt87 cd 1 ∧ dlt87 cd 3 = cnt87 cd 3 - cnt87 cd 2 ∧
    dlt87 cd 4 = cnt87 cd 4 - cnt87 cd 3 ∧ dlt87 cd 5 = cnt87 cd 5 - cnt87 cd 4 ∧
    dlt87 cd 6 = cnt87 cd 6 - cnt87 cd 5 ∧ dlt87 cd 7 = cnt87 cd 7 - cnt87 cd 6 :=
  ⟨rfl, rfl, rfl, rfl, rfl, rfl, rfl, rfl⟩

theorem dw_eq87 (C : Nat) (hC : C < 2^64) : Dw C = C - C / 256 := by
  show (C + (2^256 - (if 8 < 256 then C / 2^8 else 0) % 2^256)) % 2^256 = _
  rw [if_pos (by decide)]
  omega

theorem cw87_lt (cd : Nat → UInt8) : Cw87 cd < 2^64 := by
  rw [cw87_eq]; unfold val8
  have := cnt87_lt cd 0; have := cnt87_lt cd 1; have := cnt87_lt cd 2; have := cnt87_lt cd 3
  have := cnt87_lt cd 4; have := cnt87_lt cd 5; have := cnt87_lt cd 6; have := cnt87_lt cd 7
  omega

theorem dw87_expand (cd : Nat → UInt8) (h : CountsOK87 cd) :
    Dw (Cw87 cd) = val8 (dlt87 cd 0) (dlt87 cd 1) (dlt87 cd 2) (dlt87 cd 3) (dlt87 cd 4) (dlt87 cd 5)
      (dlt87 cd 6) (dlt87 cd 7) := by
  obtain ⟨m0, m1, m2, m3, m4, m5, m6, m7⟩ := h
  have hc := cw87_eq cd
  obtain ⟨d0, d1, d2, d3, d4, d5, d6, d7⟩ := dlt87_all cd
  rw [dw_eq87 _ (cw87_lt cd), d0, d1, d2, d3, d4, d5, d6, d7]
  unfold val8 at *
  generalize Cw87 cd = C at *
  omega

theorem dlt87_le (cd : Nat → UInt8) (h : CountsOK87 cd) (i : Nat) (hi : i < 8) :
    dlt87 cd i ≤ 75 ∧ dlt87 cd i ≤ cnt87 cd i := by
  obtain ⟨m0, m1, m2, m3, m4, m5, m6, m7⟩ := h
  obtain ⟨d0, d1, d2, d3, d4, d5, d6, d7⟩ := dlt87_all cd
  rcases cases8 i hi with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> omega

theorem dw87_bytes (cd : Nat → UInt8) (h : CountsOK87 cd) : ∀ i, i < 8 → bt (24 + i) (Dw (Cw87 cd)) = dlt87 cd i :=
  bt8_of (dlt87 cd) _ (fun i hi => by have := (dlt87_le cd h i hi).1; omega) (dw87_expand cd h)

/-- When every row has fewer than 32 indices, the bytes of 8D are eight times the row sizes. -/
theorem dw87_8_bytes (cd : Nat → UInt8) (h : CountsOK87 cd) (hs : ∀ i, i < 8 → dlt87 cd i < 32) :
    ∀ i, i < 8 → bt (24 + i) (wshl 3 (Dw (Cw87 cd))) = 8 * dlt87 cd i := by
  have e := dw87_expand cd h
  have s0 := hs 0 (by decide); have s1 := hs 1 (by decide); have s2 := hs 2 (by decide)
  have s3 := hs 3 (by decide); have s4 := hs 4 (by decide); have s5 := hs 5 (by decide)
  have s6 := hs 6 (by decide); have s7 := hs 7 (by decide)
  have e8 : wshl 3 (Dw (Cw87 cd)) = val8 (8 * dlt87 cd 0) (8 * dlt87 cd 1) (8 * dlt87 cd 2) (8 * dlt87 cd 3)
      (8 * dlt87 cd 4) (8 * dlt87 cd 5) (8 * dlt87 cd 6) (8 * dlt87 cd 7) := by
    show (if 3 < 256 then (Dw (Cw87 cd) * 2^3) % 2^256 else 0) = _
    rw [if_pos (by decide), e]
    unfold val8
    omega
  exact bt8_of (fun i => 8 * dlt87 cd i) _ (fun i hi => by have := hs i hi; omega) e8

/-! Masks of one bit per byte, on eight bytes. -/

theorem mask_zero8 (M b x : Nat) (hb : b < 8) (hM : M < 2^64) (hbits : ∀ k, k < 8 → M.testBit (8 * k + b) = true)
    (honly : ∀ t, t < 64 → M.testBit t = true → t % 8 = b) :
    M &&& x = 0 ↔ ∀ k, k < 8 → x / 256^k % 256 / 2^b % 2 = 0 := by
  constructor
  · intro h k hk
    have := congrArg (fun y => y.testBit (8 * k + b)) h
    simp only [Nat.testBit_and, hbits k hk, Bool.true_and, Nat.zero_testBit, tb_bit x k b hb] at this
    have := of_decide_eq_false this
    omega
  · intro h
    apply Nat.eq_of_testBit_eq
    intro t
    rw [Nat.testBit_and, Nat.zero_testBit]
    by_cases hm : M.testBit t = true
    · have ht : t < 64 := by
        apply Nat.lt_of_not_le
        intro hc
        have := Nat.testBit_lt_two_pow (Nat.lt_of_lt_of_le hM (Nat.pow_le_pow_right (by decide) hc))
        rw [this] at hm
        exact absurd hm (by decide)
      have hmod := honly t ht hm
      have e : t = 8 * (t / 8) + b := by omega
      rw [e, tb_bit x (t / 8) b hb, decide_eq_false (by have := h (t / 8) (by omega); omega), Bool.and_false]
    · rw [Bool.not_eq_true] at hm
      rw [hm, Bool.false_and]

theorem m80_bits8 : ∀ k, k < 8 → (0x8080808080808080 : Nat).testBit (8 * k + 7) = true := by decide
theorem m80_only8 : ∀ t, t < 64 → (0x8080808080808080 : Nat).testBit t = true → t % 8 = 7 := by decide
theorem m20_bits8 : ∀ k, k < 8 → (0x2020202020202020 : Nat).testBit (8 * k + 5) = true := by decide
theorem m20_only8 : ∀ t, t < 64 → (0x2020202020202020 : Nat).testBit t = true → t % 8 = 5 := by decide
theorem m40_bits8 : ∀ k, k < 8 → (0x4040404040404040 : Nat).testBit (8 * k + 6) = true := by decide
theorem m40_only8 : ∀ t, t < 64 → (0x4040404040404040 : Nat).testBit t = true → t % 8 = 6 := by decide

theorem expand8 (x : Nat) (hx : x < 2^64) :
    x = val8 (x / 256^7 % 256) (x / 256^6 % 256) (x / 256^5 % 256) (x / 256^4 % 256) (x / 256^3 % 256)
      (x / 256^2 % 256) (x / 256^1 % 256) (x / 256^0 % 256) := by
  unfold val8; omega

/-- No borrow in C - (C >> 8) when every byte of C and of the difference is below 128. -/
theorem digits8 (c0 c1 c2 c3 c4 c5 c6 c7 e0 e1 e2 e3 e4 e5 e6 e7 : Nat)
    (h0 : c0 < 128) (h1 : c1 < 128) (h2 : c2 < 128) (h3 : c3 < 128) (h4 : c4 < 128) (h5 : c5 < 128)
    (h6 : c6 < 128) (h7 : c7 < 128)
    (g0 : e0 < 128) (g1 : e1 < 128) (g2 : e2 < 128) (g3 : e3 < 128) (g4 : e4 < 128) (g5 : e5 < 128)
    (g6 : e6 < 128) (g7 : e7 < 128)
    (h : val8 e0 e1 e2 e3 e4 e5 e6 e7 + val8 0 c0 c1 c2 c3 c4 c5 c6 = val8 c0 c1 c2 c3 c4 c5 c6 c7) :
    e0 = c0 ∧ e1 + c0 = c1 ∧ e2 + c1 = c2 ∧ e3 + c2 = c3 ∧ e4 + c3 = c4 ∧ e5 + c4 = c5 ∧ e6 + c5 = c6 ∧
      e7 + c6 = c7 := by
  unfold val8 at h
  obtain ⟨a7, r7⟩ := split256
    (e0 * 256^6 + e1 * 256^5 + e2 * 256^4 + e3 * 256^3 + e4 * 256^2 + e5 * 256 + e6 +
      (c0 * 256^5 + c1 * 256^4 + c2 * 256^3 + c3 * 256^2 + c4 * 256 + c5))
    (c0 * 256^6 + c1 * 256^5 + c2 * 256^4 + c3 * 256^3 + c4 * 256^2 + c5 * 256 + c6) (e7 + c6) c7
    (by omega) (by omega) (by omega)
  obtain ⟨a6, r6⟩ := split256
    (e0 * 256^5 + e1 * 256^4 + e2 * 256^3 + e3 * 256^2 + e4 * 256 + e5 +
      (c0 * 256^4 + c1 * 256^3 + c2 * 256^2 + c3 * 256 + c4))
    (c0 * 256^5 + c1 * 256^4 + c2 * 256^3 + c3 * 256^2 + c4 * 256 + c5) (e6 + c5) c6 (by omega) (by omega) (by omega)
  obtain ⟨a5, r5⟩ := split256
    (e0 * 256^4 + e1 * 256^3 + e2 * 256^2 + e3 * 256 + e4 + (c0 * 256^3 + c1 * 256^2 + c2 * 256 + c3))
    (c0 * 256^4 + c1 * 256^3 + c2 * 256^2 + c3 * 256 + c4) (e5 + c4) c5 (by omega) (by omega) (by omega)
  obtain ⟨a4, r4⟩ := split256 (e0 * 256^3 + e1 * 256^2 + e2 * 256 + e3 + (c0 * 256^2 + c1 * 256 + c2))
    (c0 * 256^3 + c1 * 256^2 + c2 * 256 + c3) (e4 + c3) c4 (by omega) (by omega) (by omega)
  obtain ⟨a3, r3⟩ := split256 (e0 * 256^2 + e1 * 256 + e2 + (c0 * 256 + c1))
    (c0 * 256^2 + c1 * 256 + c2) (e3 + c2) c3 (by omega) (by omega) (by omega)
  obtain ⟨a2, r2⟩ := split256 (e0 * 256 + e1 + c0) (c0 * 256 + c1) (e2 + c1) c2 (by omega) (by omega) (by omega)
  obtain ⟨a1, r1⟩ := split256 e0 c0 (e1 + c0) c1 (by omega) (by omega) (by omega)
  exact ⟨r1, a1, a2, a3, a4, a5, a6, a7⟩

/-- The arithmetic of the guard bits: C has the bytes n0 .. n7, D = C - (C >> 8). -/
theorem f1_core (n0 n1 n2 n3 n4 n5 n6 n7 D : Nat) (l0 : n0 < 256) (l1 : n1 < 256) (l2 : n2 < 256)
    (l3 : n3 < 256) (l4 : n4 < 256) (l5 : n5 < 256) (l6 : n6 < 256) (l7 : n7 < 256)
    (sh : D + val8 0 n0 n1 n2 n3 n4 n5 n6 = val8 n0 n1 n2 n3 n4 n5 n6 n7) :
    (∀ k, k < 8 → val8 n0 n1 n2 n3 n4 n5 n6 n7 / 256^k % 256 < 128 ∧ D / 256^k % 256 < 128) ↔
      (n0 ≤ n1 ∧ n1 ≤ n2 ∧ n2 ≤ n3 ∧ n3 ≤ n4 ∧ n4 ≤ n5 ∧ n5 ≤ n6 ∧ n6 ≤ n7 ∧ n7 < 128) := by
  constructor
  · intro h
    obtain ⟨c0, c1, c2, c3, c4, c5, c6, c7⟩ := bytes8 n0 n1 n2 n3 n4 n5 n6 n7 _ l0 l1 l2 l3 l4 l5 l6 l7 rfl
    have hD : D < 2^64 := by unfold val8 at sh; omega
    have ex := expand8 D hD
    have q0 := h 0 (by decide); have q1 := h 1 (by decide); have q2 := h 2 (by decide)
    have q3 := h 3 (by decide); have q4 := h 4 (by decide); have q5 := h 5 (by decide)
    have q6 := h 6 (by decide); have q7 := h 7 (by decide)
    rw [c7] at q0; rw [c6] at q1; rw [c5] at q2; rw [c4] at q3; rw [c3] at q4; rw [c2] at q5; rw [c1] at q6
    rw [c0] at q7
    clear h c0 c1 c2 c3 c4 c5 c6 c7
    generalize D / 256^7 % 256 = e0 at *
    generalize D / 256^6 % 256 = e1 at *
    generalize D / 256^5 % 256 = e2 at *
    generalize D / 256^4 % 256 = e3 at *
    generalize D / 256^3 % 256 = e4 at *
    generalize D / 256^2 % 256 = e5 at *
    generalize D / 256^1 % 256 = e6 at *
    generalize D / 256^0 % 256 = e7 at *
    subst ex
    obtain ⟨r0, r1, r2, r3, r4, r5, r6, r7⟩ := digits8 n0 n1 n2 n3 n4 n5 n6 n7 e0 e1 e2 e3 e4 e5 e6 e7
      q7.1 q6.1 q5.1 q4.1 q3.1 q2.1 q1.1 q0.1 q7.2 q6.2 q5.2 q4.2 q3.2 q2.2 q1.2 q0.2 sh
    exact ⟨r1 ▸ Nat.le_add_left _ _, r2 ▸ Nat.le_add_left _ _, r3 ▸ Nat.le_add_left _ _,
      r4 ▸ Nat.le_add_left _ _, r5 ▸ Nat.le_add_left _ _, r6 ▸ Nat.le_add_left _ _, r7 ▸ Nat.le_add_left _ _, q0.1⟩
  · rintro ⟨m0, m1, m2, m3, m4, m5, m6, m7⟩ k hk
    obtain ⟨u1, rfl⟩ := Nat.exists_eq_add_of_le m0
    obtain ⟨u2, rfl⟩ := Nat.exists_eq_add_of_le m1
    obtain ⟨u3, rfl⟩ := Nat.exists_eq_add_of_le m2
    obtain ⟨u4, rfl⟩ := Nat.exists_eq_add_of_le m3
    obtain ⟨u5, rfl⟩ := Nat.exists_eq_add_of_le m4
    obtain ⟨u6, rfl⟩ := Nat.exists_eq_add_of_le m5
    obtain ⟨u7, rfl⟩ := Nat.exists_eq_add_of_le m6
    have de : D = val8 n0 u1 u2 u3 u4 u5 u6 u7 := by unfold val8 at *; omega
    obtain ⟨d0, d1, d2, d3, d4, d5, d6, d7⟩ := bytes8 n0 u1 u2 u3 u4 u5 u6 u7 D (by omega) (by omega)
      (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) de
    clear de sh
    obtain ⟨c0, c1, c2, c3, c4, c5, c6, c7⟩ := bytes8 n0 (n0 + u1) (n0 + u1 + u2) (n0 + u1 + u2 + u3)
      (n0 + u1 + u2 + u3 + u4) (n0 + u1 + u2 + u3 + u4 + u5) (n0 + u1 + u2 + u3 + u4 + u5 + u6)
      (n0 + u1 + u2 + u3 + u4 + u5 + u6 + u7) _ l0 l1 l2 l3 l4 l5 l6 l7 rfl
    rcases cases8 k hk with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
    · rw [c7, d7]; clear c0 c1 c2 c3 c4 c5 c6 c7 d0 d1 d2 d3 d4 d5 d6 d7; omega
    · rw [c6, d6]; clear c0 c1 c2 c3 c4 c5 c6 c7 d0 d1 d2 d3 d4 d5 d6 d7; omega
    · rw [c5, d5]; clear c0 c1 c2 c3 c4 c5 c6 c7 d0 d1 d2 d3 d4 d5 d6 d7; omega
    · rw [c4, d4]; clear c0 c1 c2 c3 c4 c5 c6 c7 d0 d1 d2 d3 d4 d5 d6 d7; omega
    · rw [c3, d3]; clear c0 c1 c2 c3 c4 c5 c6 c7 d0 d1 d2 d3 d4 d5 d6 d7; omega
    · rw [c2, d2]; clear c0 c1 c2 c3 c4 c5 c6 c7 d0 d1 d2 d3 d4 d5 d6 d7; omega
    · rw [c1, d1]; clear c0 c1 c2 c3 c4 c5 c6 c7 d0 d1 d2 d3 d4 d5 d6 d7; omega
    · rw [c0, d0]; clear c0 c1 c2 c3 c4 c5 c6 c7 d0 d1 d2 d3 d4 d5 d6 d7; omega

/-- The guard bits of the counts and of their differences. -/
theorem f1_zero87 (cd : Nat → UInt8) :
    wand 0x8080808080808080 (wor (Cw87 cd) (Dw (Cw87 cd))) = 0 ↔
      (cnt87 cd 0 ≤ cnt87 cd 1 ∧ cnt87 cd 1 ≤ cnt87 cd 2 ∧ cnt87 cd 2 ≤ cnt87 cd 3 ∧ cnt87 cd 3 ≤ cnt87 cd 4 ∧
        cnt87 cd 4 ≤ cnt87 cd 5 ∧ cnt87 cd 5 ≤ cnt87 cd 6 ∧ cnt87 cd 6 ≤ cnt87 cd 7 ∧ cnt87 cd 7 < 128) := by
  have hc := cw87_eq cd
  have hlt := cw87_lt cd
  have hd := dw_eq87 _ hlt
  have sh : Dw (Cw87 cd) + val8 0 (cnt87 cd 0) (cnt87 cd 1) (cnt87 cd 2) (cnt87 cd 3) (cnt87 cd 4) (cnt87 cd 5)
      (cnt87 cd 6) = val8 (cnt87 cd 0) (cnt87 cd 1) (cnt87 cd 2) (cnt87 cd 3) (cnt87 cd 4) (cnt87 cd 5)
      (cnt87 cd 6) (cnt87 cd 7) := by
    have := cnt87_lt cd 7
    rw [hd, ← hc]; unfold val8 at *; generalize Cw87 cd = C at *; omega
  unfold wand wor
  rw [mask_zero8 _ 7 _ (by decide) (by decide) m80_bits8 m80_only8]
  rw [← f1_core _ _ _ _ _ _ _ _ _ (cnt87_lt cd 0) (cnt87_lt cd 1) (cnt87_lt cd 2) (cnt87_lt cd 3) (cnt87_lt cd 4)
    (cnt87_lt cd 5) (cnt87_lt cd 6) (cnt87_lt cd 7) sh, ← hc]
  constructor
  · intro h k hk
    obtain ⟨a, b⟩ := (Hint.or_bit7 _ _ k).mp (h k hk)
    exact ⟨(bit7_lt _).mp a, (bit7_lt _).mp b⟩
  · intro h k hk
    exact (Hint.or_bit7 _ _ k).mpr ⟨(bit7_lt _).mpr (h k hk).1, (bit7_lt _).mpr (h k hk).2⟩

theorem and_or_split8 (x : Nat) : (0x6060606060606060 : Nat) &&& x = 0 ↔
    (0x2020202020202020 : Nat) &&& x = 0 ∧ (0x4040404040404040 : Nat) &&& x = 0 := by
  have e : (0x6060606060606060 : Nat) &&& x = ((0x2020202020202020 : Nat) &&& x) ||| ((0x4040404040404040 : Nat) &&& x) := by
    apply Nat.eq_of_testBit_eq
    intro t
    have m : (0x6060606060606060 : Nat) = 0x2020202020202020 ||| 0x4040404040404040 := by decide
    rw [m, Nat.testBit_or, Nat.testBit_and, Nat.testBit_and, Nat.testBit_and, Nat.testBit_or, Bool.and_or_distrib_right]
  rw [e, or_zero]

/-- The test of the wide path. -/
theorem split87_ok (cd : Nat → UInt8) (h : CountsOK87 cd) :
    wand 0x6060606060606060 (Dw (Cw87 cd)) = 0 ↔ ∀ i, i < 8 → dlt87 cd i < 32 := by
  have e := dw87_expand cd h
  have q := fun i hi => (dlt87_le cd h i hi).1
  have q0 := q 0 (by decide); have q1 := q 1 (by decide); have q2 := q 2 (by decide); have q3 := q 3 (by decide)
  have q4 := q 4 (by decide); have q5 := q 5 (by decide); have q6 := q 6 (by decide); have q7 := q 7 (by decide)
  obtain ⟨b0, b1, b2, b3, b4, b5, b6, b7⟩ := bytes8 _ _ _ _ _ _ _ _ _
    (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) e
  unfold wand
  rw [and_or_split8, mask_zero8 _ 5 _ (by decide) (by decide) m20_bits8 m20_only8,
    mask_zero8 _ 6 _ (by decide) (by decide) m40_bits8 m40_only8]
  clear e
  generalize Dw (Cw87 cd) = D at *
  have key : ∀ y, y ≤ 75 → (y / 2^5 % 2 = 0 ∧ y / 2^6 % 2 = 0 ↔ y < 32) := by intro y hy; omega
  constructor
  · rintro ⟨g, g'⟩ i hi
    rcases cases8 i hi with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
    · have := g 7 (by decide); have := g' 7 (by decide); rw [b0] at *; exact (key _ q0).mp ⟨by assumption, by assumption⟩
    · have := g 6 (by decide); have := g' 6 (by decide); rw [b1] at *; exact (key _ q1).mp ⟨by assumption, by assumption⟩
    · have := g 5 (by decide); have := g' 5 (by decide); rw [b2] at *; exact (key _ q2).mp ⟨by assumption, by assumption⟩
    · have := g 4 (by decide); have := g' 4 (by decide); rw [b3] at *; exact (key _ q3).mp ⟨by assumption, by assumption⟩
    · have := g 3 (by decide); have := g' 3 (by decide); rw [b4] at *; exact (key _ q4).mp ⟨by assumption, by assumption⟩
    · have := g 2 (by decide); have := g' 2 (by decide); rw [b5] at *; exact (key _ q5).mp ⟨by assumption, by assumption⟩
    · have := g 1 (by decide); have := g' 1 (by decide); rw [b6] at *; exact (key _ q6).mp ⟨by assumption, by assumption⟩
    · have := g 0 (by decide); have := g' 0 (by decide); rw [b7] at *; exact (key _ q7).mp ⟨by assumption, by assumption⟩
  · intro g
    have k0 := (key _ q0).mpr (g 0 (by decide)); have k1 := (key _ q1).mpr (g 1 (by decide))
    have k2 := (key _ q2).mpr (g 2 (by decide)); have k3 := (key _ q3).mpr (g 3 (by decide))
    have k4 := (key _ q4).mpr (g 4 (by decide)); have k5 := (key _ q5).mpr (g 5 (by decide))
    have k6 := (key _ q6).mpr (g 6 (by decide)); have k7 := (key _ q7).mpr (g 7 (by decide))
    refine ⟨fun k hk => ?_, fun k hk => ?_⟩ <;> rcases cases8 k hk with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl
    · rw [b7]; exact k7.1
    · rw [b6]; exact k6.1
    · rw [b5]; exact k5.1
    · rw [b4]; exact k4.1
    · rw [b3]; exact k3.1
    · rw [b2]; exact k2.1
    · rw [b1]; exact k1.1
    · rw [b0]; exact k0.1
    · rw [b7]; exact k7.2
    · rw [b6]; exact k6.2
    · rw [b5]; exact k5.2
    · rw [b4]; exact k4.2
    · rw [b3]; exact k3.2
    · rw [b2]; exact k2.2
    · rw [b1]; exact k1.2
    · rw [b0]; exact k0.2

/-! The unused index bytes. -/

theorem pad_lo87 (cd : Nat → UInt8) (c : Nat) (hc : c < 256) :
    wshl (wshl 3 c) (cdword cd 32) = 0 ↔ ∀ t, c ≤ t → t < 32 → (cd (32 + t)).toNat = 0 := by
  rw [shl3_eq c hc]; exact pad_shl cd 32 c

theorem pad_mid87 (cd : Nat → UInt8) (c : Nat) (hc : c < 256) :
    wshl (wmul (if 255 < wshl 3 c then 1 else 0) (wsub (wshl 3 c) 256)) (cdword cd 64) = 0 ↔
      ∀ t, c ≤ 32 + t → t < 32 → (cd (64 + t)).toNat = 0 :=
  L5e.pad_mid44 cd c hc

/-- The index bytes 75 + t from the last count on. -/
theorem pad_hi87 (cd : Nat → UInt8) (c : Nat) (h5 : c ≤ 75) :
    wand (cdword cd 75) (2^256 - 1 - wshl (wsub 600 (wshl 3 c)) (2^256 - 1 - 0)) = 0 ↔
      ∀ t, c ≤ 43 + t → t < 32 → (cd (75 + t)).toNat = 0 := by
  have hs : wsub 600 (wshl 3 c) = 600 - 8 * c := by
    rw [shl3_eq c (by omega)]
    show (600 + (2^256 - (8 * c) % 2^256)) % 2^256 = _
    omega
  rw [hs]
  by_cases hc : 600 - 8 * c < 256
  · have hsh : wshl (600 - 8 * c) (2^256 - 1 - 0) = 2^256 - 2^(600 - 8 * c) := by
      show (if 600 - 8 * c < 256 then ((2^256 - 1 - 0) * 2^(600 - 8 * c)) % 2^256 else 0) = _
      rw [if_pos hc, ones_shl _ hc]
    have hle : (2 : Nat)^(600 - 8 * c) ≤ 2^256 := Nat.pow_le_pow_right (by decide) (by omega)
    have hpos : (1 : Nat) ≤ 2^(600 - 8 * c) := Nat.pow_pos (by decide)
    rw [hsh, show (2 : Nat)^256 - 1 - (2^256 - 2^(600 - 8 * c)) = 2^(600 - 8 * c) - 1 by omega]
    show cdword cd 75 &&& 2^(600 - 8 * c) - 1 = 0 ↔ _
    rw [Nat.and_two_pow_sub_one_eq_mod, show 600 - 8 * c = 8 * (75 - c) by omega, pow256,
      cdword_low_zero cd 75 (75 - c) (by omega)]
    constructor
    · intro h t h1 h2; exact h t (by omega) h2
    · intro h t h1 h2; exact h t (by omega) h2
  · have hsh : wshl (600 - 8 * c) (2^256 - 1 - 0) = 0 := by
      show (if 600 - 8 * c < 256 then ((2^256 - 1 - 0) * 2^(600 - 8 * c)) % 2^256 else 0) = _
      rw [if_neg hc]
    rw [hsh, Nat.sub_zero]
    show cdword cd 75 &&& 2^256 - 1 = 0 ↔ _
    rw [Nat.and_two_pow_sub_one_eq_mod, show (2 : Nat)^256 = 256^32 by decide, cdword_low_zero cd 75 32 (by omega)]
    constructor
    · intro h t h1 h2; exact h t (by omega) h2
    · intro h t h1 h2; exact h t (by omega) h2

/-- The first test of the decoder. -/
theorem head87_ok (cd : Nat → UInt8) : F87 cd = 0 ↔ CountsOK87 cd ∧ PadOK87 cd := by
  have b7 := cw87_bytes cd 7 (by decide)
  rw [show 24 + 7 = 31 from rfl] at b7
  have l7 := cnt87_lt cd 7
  have wz : ∀ a b : Nat, wor a b = 0 ↔ a = 0 ∧ b = 0 := fun a b => or_zero a b
  unfold F87
  rw [b7, wz, wz, wz, wz, f1_zero87, pad_mid87 cd _ l7, pad_lo87 cd _ l7]
  constructor
  · rintro ⟨⟨p1, p2, p3⟩, g, m0, m1, m2, m3, m4, m5, m6, m7⟩
    have h75 : cnt87 cd 7 ≤ 75 := by
      apply Nat.le_of_not_lt
      intro hc; rw [if_pos hc] at g; exact absurd g (by decide)
    refine ⟨⟨m0, m1, m2, m3, m4, m5, m6, h75⟩, fun t h1 h2 => ?_⟩
    by_cases ht : t < 64
    · have := p3 (t - 32) (by omega) (by omega)
      rw [show 32 + (t - 32) = t by omega] at this
      exact this
    · by_cases ht2 : t < 96
      · have := p2 (t - 64) (by omega) (by omega)
        rw [show 64 + (t - 64) = t by omega] at this
        exact this
      · have := (pad_hi87 cd _ h75).mp p1 (t - 75) (by omega) (by omega)
        rw [show 75 + (t - 75) = t by omega] at this
        exact this
  · rintro ⟨⟨m0, m1, m2, m3, m4, m5, m6, h75⟩, hp⟩
    refine ⟨⟨(pad_hi87 cd _ h75).mpr (fun t h1 h2 => hp (75 + t) (by omega) (by omega)),
      fun t h1 h2 => hp (64 + t) (by omega) (by omega), fun t h1 h2 => hp (32 + t) (by omega) (by omega)⟩,
      ?_, m0, m1, m2, m3, m4, m5, m6, by omega⟩
    rw [if_neg (by omega)]

end MLDSA.KS.L5i
