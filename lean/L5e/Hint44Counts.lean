/- SPDX-License-Identifier: MIT
   The counts and the unused index bytes of the hint section of DFQ44X2.

   The calldata holds 80 index bytes at 32 and four running counts at 112.
   head44_ok: the first test of the decoder (F44) passes exactly when the
   counts do not decrease, the last one is at most 80 (`CountsOK44`) and
   the index bytes from the last count on are zero (`PadOK44`).
   split44_ok: the test of the path for rows of 32 indices or more. -/
import L5e.Hint44Frame
import MLDSA.KS.Hint.Counts

set_option autoImplicit false

namespace MLDSA.KS.L5e
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (bt cdword_bt bt_lt)
open MLDSA.KS.Hint (Dw dw_eq tb_bit or_zero bit7_lt bit5_lt pow256 cdword_low_zero cdword_lt ones_shl split256)

/-- Running count i of the hint section. -/
def cnt44 (cd : Nat → UInt8) (i : Nat) : Nat := (cd (112 + i)).toNat

theorem cnt44_lt (cd : Nat → UInt8) (i : Nat) : cnt44 cd i < 256 := UInt8.toNat_lt _

/-- The counts do not decrease and the last one is at most 80. -/
def CountsOK44 (cd : Nat → UInt8) : Prop :=
  cnt44 cd 0 ≤ cnt44 cd 1 ∧ cnt44 cd 1 ≤ cnt44 cd 2 ∧ cnt44 cd 2 ≤ cnt44 cd 3 ∧ cnt44 cd 3 ≤ 80

/-- The index bytes from the last count on are zero. -/
def PadOK44 (cd : Nat → UInt8) : Prop := ∀ t, 32 + cnt44 cd 3 ≤ t → t < 112 → (cd t).toNat = 0

/-- Row size i: the difference of two consecutive counts. -/
def dlt44 (cd : Nat → UInt8) : Nat → Nat
  | 0 => cnt44 cd 0
  | i + 1 => cnt44 cd (i + 1) - cnt44 cd i

theorem cw44_eq (cd : Nat → UInt8) :
    Cw44 cd = cnt44 cd 0 * 256^3 + cnt44 cd 1 * 256^2 + cnt44 cd 2 * 256 + cnt44 cd 3 := by
  have e := wordN_add 4 28 (fun a => (cd a).toNat) 112
  have hlt := wordN_lt 28 (fun a => (cd a).toNat) (112 + 4) (fun i _ => UInt8.toNat_lt _)
  have h4 : wordN 4 (fun a => (cd a).toNat) 112 =
      ((((0 * 256 + cnt44 cd 0) * 256 + cnt44 cd 1) * 256 + cnt44 cd 2) * 256 + cnt44 cd 3) := rfl
  show (if 224 < 256 then cdword cd 112 / 2^224 else 0) = _
  rw [if_pos (by decide), cdword_eq, show (32 : Nat) = 4 + 28 from rfl, e, h4]
  generalize wordN 28 (fun a => (cd a).toNat) (112 + 4) = B at *
  omega

theorem bt28 (x : Nat) : bt 28 x = x / 256^3 % 256 ∧ bt 29 x = x / 256^2 % 256 ∧ bt 30 x = x / 256^1 % 256 ∧
    bt 31 x = x / 256^0 % 256 := ⟨rfl, rfl, rfl, rfl⟩

theorem bytes4 (d0 d1 d2 d3 x : Nat) (h0 : d0 < 256) (h1 : d1 < 256) (h2 : d2 < 256) (h3 : d3 < 256)
    (hx : x = d0 * 256^3 + d1 * 256^2 + d2 * 256 + d3) :
    x / 256^3 % 256 = d0 ∧ x / 256^2 % 256 = d1 ∧ x / 256^1 % 256 = d2 ∧ x / 256^0 % 256 = d3 := by
  omega

theorem bt4_of (d0 d1 d2 d3 x : Nat) (h0 : d0 < 256) (h1 : d1 < 256) (h2 : d2 < 256) (h3 : d3 < 256)
    (hx : x = d0 * 256^3 + d1 * 256^2 + d2 * 256 + d3) :
    bt 28 x = d0 ∧ bt 29 x = d1 ∧ bt 30 x = d2 ∧ bt 31 x = d3 := by
  obtain ⟨t0, t1, t2, t3⟩ := bt28 x
  obtain ⟨b0, b1, b2, b3⟩ := bytes4 d0 d1 d2 d3 x h0 h1 h2 h3 hx
  exact ⟨t0.trans b0, t1.trans b1, t2.trans b2, t3.trans b3⟩

theorem cases4 (i : Nat) (hi : i < 4) : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 := by omega

theorem cw44_bytes (cd : Nat → UInt8) : ∀ i, i < 4 → bt (28 + i) (Cw44 cd) = cnt44 cd i := by
  obtain ⟨b0, b1, b2, b3⟩ := bt4_of _ _ _ _ _ (cnt44_lt cd 0) (cnt44_lt cd 1) (cnt44_lt cd 2) (cnt44_lt cd 3)
    (cw44_eq cd)
  intro i hi
  rcases cases4 i hi with rfl | rfl | rfl | rfl
  · exact b0
  · exact b1
  · exact b2
  · exact b3

theorem dlt44_all (cd : Nat → UInt8) : dlt44 cd 0 = cnt44 cd 0 ∧ dlt44 cd 1 = cnt44 cd 1 - cnt44 cd 0 ∧
    dlt44 cd 2 = cnt44 cd 2 - cnt44 cd 1 ∧ dlt44 cd 3 = cnt44 cd 3 - cnt44 cd 2 := ⟨rfl, rfl, rfl, rfl⟩

theorem dw44_expand (cd : Nat → UInt8) (h : CountsOK44 cd) :
    Dw (Cw44 cd) = dlt44 cd 0 * 256^3 + dlt44 cd 1 * 256^2 + dlt44 cd 2 * 256 + dlt44 cd 3 := by
  obtain ⟨m0, m1, m2, m3⟩ := h
  have hc := cw44_eq cd
  have l0 := cnt44_lt cd 0; have l1 := cnt44_lt cd 1; have l2 := cnt44_lt cd 2
  have hlt : Cw44 cd < 2^48 := by omega
  obtain ⟨d0, d1, d2, d3⟩ := dlt44_all cd
  rw [dw_eq _ hlt, d0, d1, d2, d3]
  generalize Cw44 cd = C at *
  omega

theorem dlt44_le (cd : Nat → UInt8) (h : CountsOK44 cd) (i : Nat) (hi : i < 4) :
    dlt44 cd i ≤ 80 ∧ dlt44 cd i ≤ cnt44 cd i := by
  obtain ⟨m0, m1, m2, m3⟩ := h
  obtain ⟨d0, d1, d2, d3⟩ := dlt44_all cd
  rcases cases4 i hi with rfl | rfl | rfl | rfl <;> omega

theorem dw44_bytes (cd : Nat → UInt8) (h : CountsOK44 cd) : ∀ i, i < 4 → bt (28 + i) (Dw (Cw44 cd)) = dlt44 cd i := by
  have q := fun i hi => (dlt44_le cd h i hi).1
  obtain ⟨b0, b1, b2, b3⟩ := bt4_of _ _ _ _ _ (by have := q 0 (by decide); omega) (by have := q 1 (by decide); omega)
    (by have := q 2 (by decide); omega) (by have := q 3 (by decide); omega) (dw44_expand cd h)
  intro i hi
  rcases cases4 i hi with rfl | rfl | rfl | rfl
  · exact b0
  · exact b1
  · exact b2
  · exact b3

/-- When every row has fewer than 32 indices, the bytes of 8D are eight times the row sizes. -/
theorem dw44_8_bytes (cd : Nat → UInt8) (h : CountsOK44 cd) (hs : ∀ i, i < 4 → dlt44 cd i < 32) :
    ∀ i, i < 4 → bt (28 + i) (wshl 3 (Dw (Cw44 cd))) = 8 * dlt44 cd i := by
  have e := dw44_expand cd h
  have s0 := hs 0 (by decide); have s1 := hs 1 (by decide); have s2 := hs 2 (by decide)
  have s3 := hs 3 (by decide)
  have e8 : wshl 3 (Dw (Cw44 cd)) = (8 * dlt44 cd 0) * 256^3 + (8 * dlt44 cd 1) * 256^2 + (8 * dlt44 cd 2) * 256 +
      8 * dlt44 cd 3 := by
    show (if 3 < 256 then (Dw (Cw44 cd) * 2^3) % 2^256 else 0) = _
    rw [if_pos (by decide), e]
    omega
  obtain ⟨b0, b1, b2, b3⟩ := bt4_of _ _ _ _ _ (by omega) (by omega) (by omega) (by omega) e8
  intro i hi
  rcases cases4 i hi with rfl | rfl | rfl | rfl
  · exact b0
  · exact b1
  · exact b2
  · exact b3

/-! Masks of one bit per byte, on four bytes. -/

theorem mask_zero4 (M b x : Nat) (hb : b < 8) (hM : M < 2^32) (hbits : ∀ k, k < 4 → M.testBit (8 * k + b) = true)
    (honly : ∀ t, t < 32 → M.testBit t = true → t % 8 = b) :
    M &&& x = 0 ↔ ∀ k, k < 4 → x / 256^k % 256 / 2^b % 2 = 0 := by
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
    · have ht : t < 32 := by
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

theorem m80_bits4 : ∀ k, k < 4 → (0x80808080 : Nat).testBit (8 * k + 7) = true := by decide
theorem m80_only4 : ∀ t, t < 32 → (0x80808080 : Nat).testBit t = true → t % 8 = 7 := by decide
theorem m20_bits4 : ∀ k, k < 4 → (0x20202020 : Nat).testBit (8 * k + 5) = true := by decide
theorem m20_only4 : ∀ t, t < 32 → (0x20202020 : Nat).testBit t = true → t % 8 = 5 := by decide
theorem m40_bits4 : ∀ k, k < 4 → (0x40404040 : Nat).testBit (8 * k + 6) = true := by decide
theorem m40_only4 : ∀ t, t < 32 → (0x40404040 : Nat).testBit t = true → t % 8 = 6 := by decide

theorem or_bit7' (a b k : Nat) :
    (a ||| b) / 256^k % 256 / 2^7 % 2 = 0 ↔ a / 256^k % 256 / 2^7 % 2 = 0 ∧ b / 256^k % 256 / 2^7 % 2 = 0 :=
  Hint.or_bit7 a b k

theorem expand4 (x : Nat) (hx : x < 2^32) :
    x = (x / 256^3 % 256) * 256^3 + (x / 256^2 % 256) * 256^2 + (x / 256^1 % 256) * 256 + x / 256^0 % 256 := by
  omega

/-- No borrow in C - (C >> 8) when every byte of C and of the difference is below 128. -/
theorem digits4 (c0 c1 c2 c3 e0 e1 e2 e3 : Nat)
    (h0 : c0 < 128) (h1 : c1 < 128) (h2 : c2 < 128) (h3 : c3 < 128)
    (g0 : e0 < 128) (g1 : e1 < 128) (g2 : e2 < 128) (g3 : e3 < 128)
    (h : e0 * 256^3 + e1 * 256^2 + e2 * 256 + e3 + (c0 * 256^2 + c1 * 256 + c2) =
         c0 * 256^3 + c1 * 256^2 + c2 * 256 + c3) :
    e0 = c0 ∧ e1 + c0 = c1 ∧ e2 + c1 = c2 ∧ e3 + c2 = c3 := by
  obtain ⟨a3, r3⟩ := split256 (e0 * 256^2 + e1 * 256 + e2 + (c0 * 256 + c1))
    (c0 * 256^2 + c1 * 256 + c2) (e3 + c2) c3 (by omega) (by omega) (by omega)
  obtain ⟨a2, r2⟩ := split256 (e0 * 256 + e1 + c0) (c0 * 256 + c1) (e2 + c1) c2 (by omega) (by omega) (by omega)
  obtain ⟨a1, r1⟩ := split256 e0 c0 (e1 + c0) c1 (by omega) (by omega) (by omega)
  exact ⟨r1, a1, a2, a3⟩

/-- The guard bits of the counts and of their differences. -/
theorem f1_zero44 (cd : Nat → UInt8) :
    wand 0x80808080 (wor (Cw44 cd) (Dw (Cw44 cd))) = 0 ↔
      (cnt44 cd 0 ≤ cnt44 cd 1 ∧ cnt44 cd 1 ≤ cnt44 cd 2 ∧ cnt44 cd 2 ≤ cnt44 cd 3 ∧ cnt44 cd 3 < 128) := by
  have hc := cw44_eq cd
  have l0 := cnt44_lt cd 0; have l1 := cnt44_lt cd 1; have l2 := cnt44_lt cd 2; have l3 := cnt44_lt cd 3
  have hlt : Cw44 cd < 2^48 := by omega
  have hd := dw_eq _ hlt
  obtain ⟨c0, c1, c2, c3⟩ := bytes4 (cnt44 cd 0) (cnt44 cd 1) (cnt44 cd 2) (cnt44 cd 3) _ l0 l1 l2 l3 hc
  have sh : Dw (Cw44 cd) + (cnt44 cd 0 * 256^2 + cnt44 cd 1 * 256 + cnt44 cd 2) =
      cnt44 cd 0 * 256^3 + cnt44 cd 1 * 256^2 + cnt44 cd 2 * 256 + cnt44 cd 3 := by
    rw [hd]; generalize Cw44 cd = C at *; omega
  have hD : Dw (Cw44 cd) < 2^32 := by omega
  unfold wand wor
  rw [mask_zero4 _ 7 _ (by decide) (by decide) m80_bits4 m80_only4]
  clear hc hd hlt
  generalize Dw (Cw44 cd) = D at *
  generalize Cw44 cd = C at *
  generalize cnt44 cd 0 = n0 at *
  generalize cnt44 cd 1 = n1 at *
  generalize cnt44 cd 2 = n2 at *
  generalize cnt44 cd 3 = n3 at *
  have ex := expand4 D hD
  constructor
  · intro h
    obtain ⟨a0, b0⟩ := (or_bit7' _ _ 0).mp (h 0 (by decide))
    obtain ⟨a1, b1⟩ := (or_bit7' _ _ 1).mp (h 1 (by decide))
    obtain ⟨a2, b2⟩ := (or_bit7' _ _ 2).mp (h 2 (by decide))
    obtain ⟨a3, b3⟩ := (or_bit7' _ _ 3).mp (h 3 (by decide))
    rw [bit7_lt] at a0 a1 a2 a3 b0 b1 b2 b3
    rw [c3] at a0; rw [c2] at a1; rw [c1] at a2; rw [c0] at a3
    generalize D / 256^3 % 256 = e0 at *
    generalize D / 256^2 % 256 = e1 at *
    generalize D / 256^1 % 256 = e2 at *
    generalize D / 256^0 % 256 = e3 at *
    subst ex
    obtain ⟨r0, r1, r2, r3⟩ := digits4 n0 n1 n2 n3 e0 e1 e2 e3 a3 a2 a1 a0 b3 b2 b1 b0 sh
    omega
  · rintro ⟨m0, m1, m2, m3⟩ k hk
    have de : D = n0 * 256^3 + (n1 - n0) * 256^2 + (n2 - n1) * 256 + (n3 - n2) := by clear ex c0 c1 c2 c3; omega
    obtain ⟨d0, d1, d2, d3⟩ := bytes4 n0 (n1 - n0) (n2 - n1) (n3 - n2) D (by omega) (by omega) (by omega) (by omega) de
    rw [or_bit7', bit7_lt, bit7_lt]
    rcases cases4 k hk with rfl | rfl | rfl | rfl
    · rw [c3, d3]; omega
    · rw [c2, d2]; omega
    · rw [c1, d1]; omega
    · rw [c0, d0]; omega

theorem and_or_split (x : Nat) : (0x60606060 : Nat) &&& x = 0 ↔ (0x20202020 : Nat) &&& x = 0 ∧ (0x40404040 : Nat) &&& x = 0 := by
  have e : (0x60606060 : Nat) &&& x = ((0x20202020 : Nat) &&& x) ||| ((0x40404040 : Nat) &&& x) := by
    apply Nat.eq_of_testBit_eq
    intro t
    have m : (0x60606060 : Nat) = 0x20202020 ||| 0x40404040 := by decide
    rw [m, Nat.testBit_or, Nat.testBit_and, Nat.testBit_and, Nat.testBit_and, Nat.testBit_or, Bool.and_or_distrib_right]
  rw [e, or_zero]

/-- The test of the path for rows of 32 indices or more. -/
theorem split44_ok (cd : Nat → UInt8) (h : CountsOK44 cd) :
    wand 0x60606060 (Dw (Cw44 cd)) = 0 ↔ ∀ i, i < 4 → dlt44 cd i < 32 := by
  have e := dw44_expand cd h
  have q := fun i hi => (dlt44_le cd h i hi).1
  have q0 := q 0 (by decide); have q1 := q 1 (by decide); have q2 := q 2 (by decide); have q3 := q 3 (by decide)
  obtain ⟨b0, b1, b2, b3⟩ := bytes4 (dlt44 cd 0) (dlt44 cd 1) (dlt44 cd 2) (dlt44 cd 3) _
    (by omega) (by omega) (by omega) (by omega) e
  unfold wand
  rw [and_or_split, mask_zero4 _ 5 _ (by decide) (by decide) m20_bits4 m20_only4,
    mask_zero4 _ 6 _ (by decide) (by decide) m40_bits4 m40_only4]
  clear e
  generalize Dw (Cw44 cd) = D at *
  have key : ∀ y, y ≤ 80 → (y / 2^5 % 2 = 0 ∧ y / 2^6 % 2 = 0 ↔ y < 32) := by intro y hy; omega
  constructor
  · rintro ⟨g, g'⟩ i hi
    rcases cases4 i hi with rfl | rfl | rfl | rfl
    · have := g 3 (by decide); have := g' 3 (by decide); rw [b0] at *; exact (key _ q0).mp ⟨by assumption, by assumption⟩
    · have := g 2 (by decide); have := g' 2 (by decide); rw [b1] at *; exact (key _ q1).mp ⟨by assumption, by assumption⟩
    · have := g 1 (by decide); have := g' 1 (by decide); rw [b2] at *; exact (key _ q2).mp ⟨by assumption, by assumption⟩
    · have := g 0 (by decide); have := g' 0 (by decide); rw [b3] at *; exact (key _ q3).mp ⟨by assumption, by assumption⟩
  · intro g
    have k0 := (key _ q0).mpr (g 0 (by decide)); have k1 := (key _ q1).mpr (g 1 (by decide))
    have k2 := (key _ q2).mpr (g 2 (by decide)); have k3 := (key _ q3).mpr (g 3 (by decide))
    refine ⟨fun k hk => ?_, fun k hk => ?_⟩ <;> rcases cases4 k hk with rfl | rfl | rfl | rfl
    · rw [b3]; exact k3.1
    · rw [b2]; exact k2.1
    · rw [b1]; exact k1.1
    · rw [b0]; exact k0.1
    · rw [b3]; exact k3.2
    · rw [b2]; exact k2.2
    · rw [b1]; exact k1.2
    · rw [b0]; exact k0.2

/-! The unused index bytes. -/

theorem shl3_eq (c : Nat) (hc : c < 256) : wshl 3 c = 8 * c := by
  show (if 3 < 256 then (c * 2^3) % 2^256 else 0) = _
  rw [if_pos (by decide)]; omega

/-- The bytes off + t, c ≤ t < 32, of a word shifted left by 8c. -/
theorem pad_shl (cd : Nat → UInt8) (off c : Nat) :
    wshl (8 * c) (cdword cd off) = 0 ↔ ∀ t, c ≤ t → t < 32 → (cd (off + t)).toNat = 0 := by
  show (if 8 * c < 256 then (cdword cd off * 2^(8 * c)) % 2^256 else 0) = 0 ↔ _
  by_cases hc : 8 * c < 256
  · rw [if_pos hc]
    have e : (2 : Nat)^256 = 256^(32 - c) * 2^(8 * c) := by
      rw [← pow256, ← Nat.pow_add]; congr 1; omega
    have hpos : (0 : Nat) < 2^(8 * c) := Nat.pow_pos (by decide)
    rw [e, Nat.mul_mod_mul_right]
    have z : cdword cd off % 256^(32 - c) * 2^(8 * c) = 0 ↔ cdword cd off % 256^(32 - c) = 0 := by
      constructor
      · intro h
        rcases Nat.mul_eq_zero.mp h with h | h
        · exact h
        · omega
      · intro h; rw [h, Nat.zero_mul]
    rw [z, cdword_low_zero cd off (32 - c) (by omega), show 32 - (32 - c) = c by omega]
  · rw [if_neg hc]
    exact ⟨fun _ t h1 h2 => absurd h2 (by omega), fun _ => rfl⟩

/-- The index bytes 32 + t from the last count on. -/
theorem pad_lo44 (cd : Nat → UInt8) (c : Nat) (hc : c < 256) :
    wshl (wshl 3 c) (cdword cd 32) = 0 ↔ ∀ t, c ≤ t → t < 32 → (cd (32 + t)).toNat = 0 := by
  rw [shl3_eq c hc]; exact pad_shl cd 32 c

/-- The index bytes 64 + t from the last count on. -/
theorem pad_mid44 (cd : Nat → UInt8) (c : Nat) (hc : c < 256) :
    wshl (wmul (if 255 < wshl 3 c then 1 else 0) (wsub (wshl 3 c) 256)) (cdword cd 64) = 0 ↔
      ∀ t, c ≤ 32 + t → t < 32 → (cd (64 + t)).toNat = 0 := by
  rw [shl3_eq c hc]
  by_cases h : 255 < 8 * c
  · rw [if_pos h]
    have e : wmul 1 (wsub (8 * c) 256) = 8 * (c - 32) := by
      show (1 * ((8 * c + (2^256 - 256 % 2^256)) % 2^256)) % 2^256 = _
      omega
    rw [e, pad_shl cd 64 (c - 32)]
    constructor
    · intro h t h1 h2; exact h t (by omega) h2
    · intro h t h1 h2; exact h t (by omega) h2
  · rw [if_neg h]
    have e : wmul 0 (wsub (8 * c) 256) = 8 * 0 := by show (0 * _) % 2^256 = 0; rw [Nat.zero_mul]
    rw [e, pad_shl cd 64 0]
    constructor
    · intro h t h1 h2; exact h t (by omega) h2
    · intro h t h1 h2; exact h t (by omega) h2

/-- The index bytes 80 + t from the last count on. -/
theorem pad_hi44 (cd : Nat → UInt8) (c : Nat) (h5 : c ≤ 80) :
    wand (cdword cd 80) (2^256 - 1 - wshl (wsub 640 (wshl 3 c)) (2^256 - 1 - 0)) = 0 ↔
      ∀ t, c ≤ 48 + t → t < 32 → (cd (80 + t)).toNat = 0 := by
  have hs : wsub 640 (wshl 3 c) = 640 - 8 * c := by
    rw [shl3_eq c (by omega)]
    show (640 + (2^256 - (8 * c) % 2^256)) % 2^256 = _
    omega
  rw [hs]
  by_cases hc : 640 - 8 * c < 256
  · have hsh : wshl (640 - 8 * c) (2^256 - 1 - 0) = 2^256 - 2^(640 - 8 * c) := by
      show (if 640 - 8 * c < 256 then ((2^256 - 1 - 0) * 2^(640 - 8 * c)) % 2^256 else 0) = _
      rw [if_pos hc, ones_shl _ hc]
    have hle : (2 : Nat)^(640 - 8 * c) ≤ 2^256 := Nat.pow_le_pow_right (by decide) (by omega)
    have hpos : (1 : Nat) ≤ 2^(640 - 8 * c) := Nat.pow_pos (by decide)
    rw [hsh, show (2 : Nat)^256 - 1 - (2^256 - 2^(640 - 8 * c)) = 2^(640 - 8 * c) - 1 by omega]
    show cdword cd 80 &&& 2^(640 - 8 * c) - 1 = 0 ↔ _
    rw [Nat.and_two_pow_sub_one_eq_mod, show 640 - 8 * c = 8 * (80 - c) by omega, pow256,
      cdword_low_zero cd 80 (80 - c) (by omega)]
    constructor
    · intro h t h1 h2; exact h t (by omega) h2
    · intro h t h1 h2; exact h t (by omega) h2
  · have hsh : wshl (640 - 8 * c) (2^256 - 1 - 0) = 0 := by
      show (if 640 - 8 * c < 256 then ((2^256 - 1 - 0) * 2^(640 - 8 * c)) % 2^256 else 0) = _
      rw [if_neg hc]
    rw [hsh, Nat.sub_zero]
    show cdword cd 80 &&& 2^256 - 1 = 0 ↔ _
    rw [Nat.and_two_pow_sub_one_eq_mod, show (2 : Nat)^256 = 256^32 by decide, cdword_low_zero cd 80 32 (by omega)]
    constructor
    · intro h t h1 h2; exact h t (by omega) h2
    · intro h t h1 h2; exact h t (by omega) h2

/-- The first test of the decoder. -/
theorem head44_ok (cd : Nat → UInt8) : F44 cd = 0 ↔ CountsOK44 cd ∧ PadOK44 cd := by
  have b3 := cw44_bytes cd 3 (by decide)
  rw [show 28 + 3 = 31 from rfl] at b3
  have l3 := cnt44_lt cd 3
  have wz : ∀ a b : Nat, wor a b = 0 ↔ a = 0 ∧ b = 0 := fun a b => or_zero a b
  unfold F44
  rw [b3, wz, wz, wz, wz, f1_zero44, pad_mid44 cd _ l3, pad_lo44 cd _ l3]
  constructor
  · rintro ⟨⟨p1, p2, p3⟩, g, m0, m1, m2, m3⟩
    have h80 : cnt44 cd 3 ≤ 80 := by
      apply Nat.le_of_not_lt
      intro hc; rw [if_pos hc] at g; exact absurd g (by decide)
    refine ⟨⟨m0, m1, m2, h80⟩, fun t h1 h2 => ?_⟩
    by_cases ht : t < 64
    · have := p3 (t - 32) (by omega) (by omega)
      rw [show 32 + (t - 32) = t by omega] at this
      exact this
    · by_cases ht2 : t < 96
      · have := p2 (t - 64) (by omega) (by omega)
        rw [show 64 + (t - 64) = t by omega] at this
        exact this
      · have := (pad_hi44 cd _ h80).mp p1 (t - 80) (by omega) (by omega)
        rw [show 80 + (t - 80) = t by omega] at this
        exact this
  · rintro ⟨⟨m0, m1, m2, h80⟩, hp⟩
    refine ⟨⟨(pad_hi44 cd _ h80).mpr (fun t h1 h2 => hp (80 + t) (by omega) (by omega)),
      fun t h1 h2 => hp (64 + t) (by omega) (by omega), fun t h1 h2 => hp (32 + t) (by omega) (by omega)⟩,
      ?_, m0, m1, m2, by omega⟩
    rw [if_neg (by omega)]

end MLDSA.KS.L5e
