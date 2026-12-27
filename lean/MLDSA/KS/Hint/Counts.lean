/- SPDX-License-Identifier: MIT
   The checks on the six running counts and on the unused index bytes of the
   hint section, as the hint decoder of the forward kernel computes them.

   The calldata holds the 55 index bytes at 32 and the six running counts
   at 87 (`cnt cd i`). The decoder forms C, the six counts as one 48-bit
   number, and D = C - (C >> 8), whose bytes are the row sizes when the
   counts do not decrease.

   head_ok: the word tested by the first JUMPI (`F3`) is zero exactly when
   the counts do not decrease, the last one is at most 55 (`CountsOK`) and
   every index byte from the last count on is zero (`PadOK`).
   dw_bytes, dw8_bytes: the bytes of D and of 8D are the row sizes and
   eight times the row sizes. split_ok: the test that selects the path of
   rows of 32 indices or more. -/
import MLDSA.KS.Hint.Carry
import MLDSA.KS.Dec.Draw

namespace MLDSA.KS.Hint
open MLDSA MLDSA.KS MLDSA.KS.Evm
open MLDSA.KS.Dec (bt cdword_bt bt_lt)

/-- Running count i of the hint section. -/
def cnt (cd : Nat → UInt8) (i : Nat) : Nat := (cd (87 + i)).toNat

theorem cnt_lt (cd : Nat → UInt8) (i : Nat) : cnt cd i < 256 := UInt8.toNat_lt _

/-- The six counts as one number. -/
def Cw (cd : Nat → UInt8) : Nat := wshr 208 (cdword cd 87)

/-- C - (C >> 8). -/
def Dw (C : Nat) : Nat := wsub C (wshr 8 C)

/-- The counts do not decrease and the last one is at most 55. -/
def CountsOK (cd : Nat → UInt8) : Prop :=
  cnt cd 0 ≤ cnt cd 1 ∧ cnt cd 1 ≤ cnt cd 2 ∧ cnt cd 2 ≤ cnt cd 3 ∧ cnt cd 3 ≤ cnt cd 4 ∧ cnt cd 4 ≤ cnt cd 5 ∧
    cnt cd 5 ≤ 55

/-- The index bytes from the last count on are zero. -/
def PadOK (cd : Nat → UInt8) : Prop := ∀ t, 32 + cnt cd 5 ≤ t → t < 87 → (cd t).toNat = 0

/-- The word tested by the first JUMPI of the decoder. -/
def F3 (cd : Nat → UInt8) : Nat :=
  wor (wor (wand (cdword cd 55) (2^256 - 1 - wshl (wsub 440 (wshl 3 (bt 31 (Cw cd)))) (2^256 - 1 - 0)))
      (wshl (wshl 3 (bt 31 (Cw cd))) (cdword cd 32)))
    (wor (if 55 < bt 31 (Cw cd) then 1 else 0) (wand 0x808080808080 (wor (Cw cd) (Dw (Cw cd)))))

/-! The counts. -/

theorem cw_eq (cd : Nat → UInt8) :
    Cw cd = cnt cd 0 * 256^5 + cnt cd 1 * 256^4 + cnt cd 2 * 256^3 + cnt cd 3 * 256^2 + cnt cd 4 * 256 + cnt cd 5 := by
  have e := wordN_add 6 26 (fun a => (cd a).toNat) 87
  have hlt := wordN_lt 26 (fun a => (cd a).toNat) (87 + 6) (fun i _ => UInt8.toNat_lt _)
  have h6 : wordN 6 (fun a => (cd a).toNat) 87 =
      ((((((0 * 256 + cnt cd 0) * 256 + cnt cd 1) * 256 + cnt cd 2) * 256 + cnt cd 3) * 256 + cnt cd 4) * 256 +
        cnt cd 5) := rfl
  show (if 208 < 256 then cdword cd 87 / 2^208 else 0) = _
  rw [if_pos (by decide), cdword_eq, show (32 : Nat) = 6 + 26 from rfl, e, h6]
  generalize wordN 26 (fun a => (cd a).toNat) (87 + 6) = B at *
  omega

theorem cw_bytes (cd : Nat → UInt8) : ∀ i, i < 6 → bt (26 + i) (Cw cd) = cnt cd i := by
  have h := cw_eq cd
  have l0 := cnt_lt cd 0; have l1 := cnt_lt cd 1; have l2 := cnt_lt cd 2
  have l3 := cnt_lt cd 3; have l4 := cnt_lt cd 4; have l5 := cnt_lt cd 5
  generalize Cw cd = C at *
  intro i hi
  have c : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 := by omega
  rcases c with rfl | rfl | rfl | rfl | rfl | rfl
  · show C / 256^5 % 256 = _; omega
  · show C / 256^4 % 256 = _; omega
  · show C / 256^3 % 256 = _; omega
  · show C / 256^2 % 256 = _; omega
  · show C / 256^1 % 256 = _; omega
  · show C / 256^0 % 256 = _; omega

theorem dw_eq (C : Nat) (hC : C < 2^48) : Dw C = C - C / 256 := by
  show (C + (2^256 - (if 8 < 256 then C / 2^8 else 0) % 2^256)) % 2^256 = _
  rw [if_pos (by decide)]
  omega

theorem split256 (X Y a b : Nat) (ha : a < 256) (hb : b < 256) (h : X * 256 + a = Y * 256 + b) : a = b ∧ X = Y := by
  omega

/-- No borrow in C - (C >> 8) when every byte of C and of the difference is below 128. -/
theorem digits (c0 c1 c2 c3 c4 c5 e0 e1 e2 e3 e4 e5 : Nat)
    (h0 : c0 < 128) (h1 : c1 < 128) (h2 : c2 < 128) (h3 : c3 < 128) (h4 : c4 < 128) (h5 : c5 < 128)
    (g0 : e0 < 128) (g1 : e1 < 128) (g2 : e2 < 128) (g3 : e3 < 128) (g4 : e4 < 128) (g5 : e5 < 128)
    (h : e0 * 256^5 + e1 * 256^4 + e2 * 256^3 + e3 * 256^2 + e4 * 256 + e5 +
         (c0 * 256^4 + c1 * 256^3 + c2 * 256^2 + c3 * 256 + c4) =
         c0 * 256^5 + c1 * 256^4 + c2 * 256^3 + c3 * 256^2 + c4 * 256 + c5) :
    e0 = c0 ∧ e1 + c0 = c1 ∧ e2 + c1 = c2 ∧ e3 + c2 = c3 ∧ e4 + c3 = c4 ∧ e5 + c4 = c5 := by
  obtain ⟨a5, r5⟩ := split256 (e0 * 256^4 + e1 * 256^3 + e2 * 256^2 + e3 * 256 + e4 + (c0 * 256^3 + c1 * 256^2 + c2 * 256 + c3))
    (c0 * 256^4 + c1 * 256^3 + c2 * 256^2 + c3 * 256 + c4) (e5 + c4) c5 (by omega) (by omega) (by omega)
  obtain ⟨a4, r4⟩ := split256 (e0 * 256^3 + e1 * 256^2 + e2 * 256 + e3 + (c0 * 256^2 + c1 * 256 + c2))
    (c0 * 256^3 + c1 * 256^2 + c2 * 256 + c3) (e4 + c3) c4 (by omega) (by omega) (by omega)
  obtain ⟨a3, r3⟩ := split256 (e0 * 256^2 + e1 * 256 + e2 + (c0 * 256 + c1))
    (c0 * 256^2 + c1 * 256 + c2) (e3 + c2) c3 (by omega) (by omega) (by omega)
  obtain ⟨a2, r2⟩ := split256 (e0 * 256 + e1 + c0) (c0 * 256 + c1) (e2 + c1) c2 (by omega) (by omega) (by omega)
  obtain ⟨a1, r1⟩ := split256 e0 c0 (e1 + c0) c1 (by omega) (by omega) (by omega)
  exact ⟨r1, a1, a2, a3, a4, a5⟩

theorem expand6 (x : Nat) (hx : x < 2^48) :
    x = (x / 256^5 % 256) * 256^5 + (x / 256^4 % 256) * 256^4 + (x / 256^3 % 256) * 256^3 +
      (x / 256^2 % 256) * 256^2 + (x / 256^1 % 256) * 256 + x / 256^0 % 256 := by
  omega

/-- Row size i: the difference of two consecutive counts. -/
def dlt (cd : Nat → UInt8) : Nat → Nat
  | 0 => cnt cd 0
  | i + 1 => cnt cd (i + 1) - cnt cd i

theorem dlt_all (cd : Nat → UInt8) : dlt cd 0 = cnt cd 0 ∧ dlt cd 1 = cnt cd 1 - cnt cd 0 ∧
    dlt cd 2 = cnt cd 2 - cnt cd 1 ∧ dlt cd 3 = cnt cd 3 - cnt cd 2 ∧ dlt cd 4 = cnt cd 4 - cnt cd 3 ∧
    dlt cd 5 = cnt cd 5 - cnt cd 4 := ⟨rfl, rfl, rfl, rfl, rfl, rfl⟩

theorem dw_expand (cd : Nat → UInt8) (h : CountsOK cd) :
    Dw (Cw cd) = dlt cd 0 * 256^5 + dlt cd 1 * 256^4 + dlt cd 2 * 256^3 + dlt cd 3 * 256^2 + dlt cd 4 * 256 +
      dlt cd 5 := by
  obtain ⟨m0, m1, m2, m3, m4, m5⟩ := h
  have hc := cw_eq cd
  have hlt : Cw cd < 2^48 := by omega
  obtain ⟨d0, d1, d2, d3, d4, d5⟩ := dlt_all cd
  rw [dw_eq _ hlt, d0, d1, d2, d3, d4, d5]
  generalize Cw cd = C at *
  omega

theorem dlt_le (cd : Nat → UInt8) (h : CountsOK cd) (i : Nat) (hi : i < 6) : dlt cd i ≤ 55 ∧ dlt cd i ≤ cnt cd i := by
  obtain ⟨m0, m1, m2, m3, m4, m5⟩ := h
  obtain ⟨d0, d1, d2, d3, d4, d5⟩ := dlt_all cd
  have c : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 := by omega
  rcases c with rfl | rfl | rfl | rfl | rfl | rfl <;> omega

theorem bytes_of (d0 d1 d2 d3 d4 d5 x : Nat) (h0 : d0 < 256) (h1 : d1 < 256) (h2 : d2 < 256) (h3 : d3 < 256)
    (h4 : d4 < 256) (h5 : d5 < 256)
    (hx : x = d0 * 256^5 + d1 * 256^4 + d2 * 256^3 + d3 * 256^2 + d4 * 256 + d5) :
    x / 256^5 % 256 = d0 ∧ x / 256^4 % 256 = d1 ∧ x / 256^3 % 256 = d2 ∧ x / 256^2 % 256 = d3 ∧
      x / 256^1 % 256 = d4 ∧ x / 256^0 % 256 = d5 := by
  omega

theorem bt26 (x : Nat) : bt 26 x = x / 256^5 % 256 ∧ bt 27 x = x / 256^4 % 256 ∧ bt 28 x = x / 256^3 % 256 ∧
    bt 29 x = x / 256^2 % 256 ∧ bt 30 x = x / 256^1 % 256 ∧ bt 31 x = x / 256^0 % 256 :=
  ⟨rfl, rfl, rfl, rfl, rfl, rfl⟩

/-- The bytes of D are the row sizes. -/
theorem dw_bytes (cd : Nat → UInt8) (h : CountsOK cd) : ∀ i, i < 6 → bt (26 + i) (Dw (Cw cd)) = dlt cd i := by
  have e := dw_expand cd h
  have b := bytes_of (dlt cd 0) (dlt cd 1) (dlt cd 2) (dlt cd 3) (dlt cd 4) (dlt cd 5) _
    (by have := (dlt_le cd h 0 (by decide)).1; omega) (by have := (dlt_le cd h 1 (by decide)).1; omega)
    (by have := (dlt_le cd h 2 (by decide)).1; omega) (by have := (dlt_le cd h 3 (by decide)).1; omega)
    (by have := (dlt_le cd h 4 (by decide)).1; omega) (by have := (dlt_le cd h 5 (by decide)).1; omega) e
  obtain ⟨b0, b1, b2, b3, b4, b5⟩ := b
  obtain ⟨t0, t1, t2, t3, t4, t5⟩ := bt26 (Dw (Cw cd))
  intro i hi
  have c : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 := by omega
  rcases c with rfl | rfl | rfl | rfl | rfl | rfl
  · exact t0.trans b0
  · exact t1.trans b1
  · exact t2.trans b2
  · exact t3.trans b3
  · exact t4.trans b4
  · exact t5.trans b5

/-- When every row has fewer than 32 indices, the bytes of 8D are eight times the row sizes. -/
theorem dw8_bytes (cd : Nat → UInt8) (h : CountsOK cd) (hs : ∀ i, i < 6 → dlt cd i < 32) :
    ∀ i, i < 6 → bt (26 + i) (wshl 3 (Dw (Cw cd))) = 8 * dlt cd i := by
  have e := dw_expand cd h
  have s0 := hs 0 (by decide); have s1 := hs 1 (by decide); have s2 := hs 2 (by decide)
  have s3 := hs 3 (by decide); have s4 := hs 4 (by decide); have s5 := hs 5 (by decide)
  have e8 : wshl 3 (Dw (Cw cd)) = (8 * dlt cd 0) * 256^5 + (8 * dlt cd 1) * 256^4 + (8 * dlt cd 2) * 256^3 +
      (8 * dlt cd 3) * 256^2 + (8 * dlt cd 4) * 256 + 8 * dlt cd 5 := by
    show (if 3 < 256 then (Dw (Cw cd) * 2^3) % 2^256 else 0) = _
    rw [if_pos (by decide), e]
    omega
  have b := bytes_of (8 * dlt cd 0) (8 * dlt cd 1) (8 * dlt cd 2) (8 * dlt cd 3) (8 * dlt cd 4) (8 * dlt cd 5) _
    (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) e8
  obtain ⟨b0, b1, b2, b3, b4, b5⟩ := b
  obtain ⟨t0, t1, t2, t3, t4, t5⟩ := bt26 (wshl 3 (Dw (Cw cd)))
  intro i hi
  have c : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 := by omega
  rcases c with rfl | rfl | rfl | rfl | rfl | rfl
  · exact t0.trans b0
  · exact t1.trans b1
  · exact t2.trans b2
  · exact t3.trans b3
  · exact t4.trans b4
  · exact t5.trans b5

/-! Masks of one bit per byte. -/

theorem tb_bit (x k b : Nat) (hb : b < 8) : x.testBit (8 * k + b) = decide (x / 256^k % 256 / 2^b % 2 = 1) := by
  rw [Nat.testBit_eq_decide_div_mod_eq, Nat.pow_add, pow256, ← Nat.div_div_eq_div_mul]
  generalize x / 256^k = y
  have c : b = 0 ∨ b = 1 ∨ b = 2 ∨ b = 3 ∨ b = 4 ∨ b = 5 ∨ b = 6 ∨ b = 7 := by omega
  rcases c with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;> (congr 1; apply propext; omega)

theorem m80_bits : ∀ k, k < 6 → (0x808080808080 : Nat).testBit (8 * k + 7) = true := by decide

theorem m80_only : ∀ t, t < 48 → (0x808080808080 : Nat).testBit t = true → t % 8 = 7 := by decide

theorem m20_bits : ∀ k, k < 6 → (0x202020202020 : Nat).testBit (8 * k + 5) = true := by decide

theorem m20_only : ∀ t, t < 48 → (0x202020202020 : Nat).testBit t = true → t % 8 = 5 := by decide

/-- A mask of bit b of the six low bytes selects nothing exactly when bit b of each byte is clear. -/
theorem mask_zero (M b x : Nat) (hb : b < 8) (hM : M < 2^48) (hbits : ∀ k, k < 6 → M.testBit (8 * k + b) = true)
    (honly : ∀ t, t < 48 → M.testBit t = true → t % 8 = b) :
    M &&& x = 0 ↔ ∀ k, k < 6 → x / 256^k % 256 / 2^b % 2 = 0 := by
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
    · have ht : t < 48 := by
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

theorem or_zero (a b : Nat) : a ||| b = 0 ↔ a = 0 ∧ b = 0 := by
  constructor
  · intro h
    have h1 : a ≤ a ||| b := Nat.left_le_or
    have h2 : b ≤ a ||| b := Nat.right_le_or
    omega
  · rintro ⟨rfl, rfl⟩; rfl

theorem or_bit7 (a b k : Nat) :
    (a ||| b) / 256^k % 256 / 2^7 % 2 = 0 ↔ a / 256^k % 256 / 2^7 % 2 = 0 ∧ b / 256^k % 256 / 2^7 % 2 = 0 := by
  have ta := tb_bit a k 7 (by decide)
  have tb := tb_bit b k 7 (by decide)
  have to := tb_bit (a ||| b) k 7 (by decide)
  rw [Nat.testBit_or, ta, tb] at to
  have ha := Nat.mod_two_eq_zero_or_one (a / 256^k % 256 / 2^7)
  have hb := Nat.mod_two_eq_zero_or_one (b / 256^k % 256 / 2^7)
  have ho := Nat.mod_two_eq_zero_or_one ((a ||| b) / 256^k % 256 / 2^7)
  generalize a / 256^k % 256 / 2^7 % 2 = x at *
  generalize b / 256^k % 256 / 2^7 % 2 = y at *
  generalize (a ||| b) / 256^k % 256 / 2^7 % 2 = z at *
  rcases ha with rfl | rfl <;> rcases hb with rfl | rfl <;> rcases ho with rfl | rfl <;>
    first | decide | exact absurd to (by decide)

theorem bit7_lt (y : Nat) : y % 256 / 2^7 % 2 = 0 ↔ y % 256 < 128 := by omega

theorem bit5_lt (y : Nat) (hy : y < 64) : y / 2^5 % 2 = 0 ↔ y < 32 := by omega

/-- From the bytes of C and of D = C - (C >> 8) below 128 to counts that do not decrease. -/
theorem mono_of_bytes (c0 c1 c2 c3 c4 c5 D : Nat)
    (h0 : c0 < 128) (h1 : c1 < 128) (h2 : c2 < 128) (h3 : c3 < 128) (h4 : c4 < 128) (h5 : c5 < 128)
    (hD : D + (c0 * 256^4 + c1 * 256^3 + c2 * 256^2 + c3 * 256 + c4) =
      c0 * 256^5 + c1 * 256^4 + c2 * 256^3 + c3 * 256^2 + c4 * 256 + c5)
    (g0 : D / 256^5 % 256 < 128) (g1 : D / 256^4 % 256 < 128) (g2 : D / 256^3 % 256 < 128)
    (g3 : D / 256^2 % 256 < 128) (g4 : D / 256^1 % 256 < 128) (g5 : D / 256^0 % 256 < 128) :
    c0 ≤ c1 ∧ c1 ≤ c2 ∧ c2 ≤ c3 ∧ c3 ≤ c4 ∧ c4 ≤ c5 := by
  have hlt : D < 2^48 := by clear g0 g1 g2 g3 g4 g5; omega
  have ex := expand6 D hlt
  generalize D / 256^5 % 256 = e0 at *
  generalize D / 256^4 % 256 = e1 at *
  generalize D / 256^3 % 256 = e2 at *
  generalize D / 256^2 % 256 = e3 at *
  generalize D / 256^1 % 256 = e4 at *
  generalize D / 256^0 % 256 = e5 at *
  subst ex
  obtain ⟨r0, r1, r2, r3, r4, r5⟩ := digits c0 c1 c2 c3 c4 c5 e0 e1 e2 e3 e4 e5 h0 h1 h2 h3 h4 h5 g0 g1 g2 g3 g4 g5 hD
  exact ⟨Nat.le.intro (Nat.add_comm _ _ ▸ r1), Nat.le.intro (Nat.add_comm _ _ ▸ r2),
    Nat.le.intro (Nat.add_comm _ _ ▸ r3), Nat.le.intro (Nat.add_comm _ _ ▸ r4), Nat.le.intro (Nat.add_comm _ _ ▸ r5)⟩

/-- The converse: the bytes of the difference are the differences of the counts. -/
theorem bytes_of_mono (c0 c1 c2 c3 c4 c5 D : Nat)
    (m0 : c0 ≤ c1) (m1 : c1 ≤ c2) (m2 : c2 ≤ c3) (m3 : c3 ≤ c4) (m4 : c4 ≤ c5) (h5 : c5 < 128)
    (hD : D + (c0 * 256^4 + c1 * 256^3 + c2 * 256^2 + c3 * 256 + c4) =
      c0 * 256^5 + c1 * 256^4 + c2 * 256^3 + c3 * 256^2 + c4 * 256 + c5) :
    D / 256^5 % 256 < 128 ∧ D / 256^4 % 256 < 128 ∧ D / 256^3 % 256 < 128 ∧ D / 256^2 % 256 < 128 ∧
      D / 256^1 % 256 < 128 ∧ D / 256^0 % 256 < 128 := by
  have de : D = c0 * 256^5 + (c1 - c0) * 256^4 + (c2 - c1) * 256^3 + (c3 - c2) * 256^2 + (c4 - c3) * 256 +
      (c5 - c4) := by omega
  have f0 : c0 < 128 := by omega
  have f1 : c1 - c0 < 128 := by omega
  have f2 : c2 - c1 < 128 := by omega
  have f3 : c3 - c2 < 128 := by omega
  have f4 : c4 - c3 < 128 := by omega
  have f5 : c5 - c4 < 128 := by omega
  obtain ⟨b0, b1, b2, b3, b4, b5⟩ := bytes_of c0 (c1 - c0) (c2 - c1) (c3 - c2) (c4 - c3) (c5 - c4) D
    (Nat.lt_trans f0 (by decide)) (Nat.lt_trans f1 (by decide)) (Nat.lt_trans f2 (by decide))
    (Nat.lt_trans f3 (by decide)) (Nat.lt_trans f4 (by decide)) (Nat.lt_trans f5 (by decide)) de
  rw [b0, b1, b2, b3, b4, b5]
  exact ⟨f0, f1, f2, f3, f4, f5⟩

theorem cd_shift (C c0 c1 c2 c3 c4 c5 : Nat) (h5 : c5 < 256)
    (hC : C = c0 * 256^5 + c1 * 256^4 + c2 * 256^3 + c3 * 256^2 + c4 * 256 + c5) :
    C - C / 256 + (c0 * 256^4 + c1 * 256^3 + c2 * 256^2 + c3 * 256 + c4) =
      c0 * 256^5 + c1 * 256^4 + c2 * 256^3 + c3 * 256^2 + c4 * 256 + c5 := by
  omega

/-- The guard bits of the counts and of their differences. -/
theorem f1_zero (cd : Nat → UInt8) :
    wand 0x808080808080 (wor (Cw cd) (Dw (Cw cd))) = 0 ↔
      (cnt cd 0 ≤ cnt cd 1 ∧ cnt cd 1 ≤ cnt cd 2 ∧ cnt cd 2 ≤ cnt cd 3 ∧ cnt cd 3 ≤ cnt cd 4 ∧ cnt cd 4 ≤ cnt cd 5 ∧
        cnt cd 5 < 128) := by
  have hc := cw_eq cd
  have l0 := cnt_lt cd 0; have l1 := cnt_lt cd 1; have l2 := cnt_lt cd 2
  have l3 := cnt_lt cd 3; have l4 := cnt_lt cd 4; have l5 := cnt_lt cd 5
  have hlt : Cw cd < 2^48 := by omega
  have hd := dw_eq _ hlt
  obtain ⟨c0, c1, c2, c3, c4, c5⟩ :=
    bytes_of (cnt cd 0) (cnt cd 1) (cnt cd 2) (cnt cd 3) (cnt cd 4) (cnt cd 5) _ l0 l1 l2 l3 l4 l5 hc
  have sh := cd_shift (Cw cd) (cnt cd 0) (cnt cd 1) (cnt cd 2) (cnt cd 3) (cnt cd 4) (cnt cd 5) l5 hc
  rw [← hd] at sh
  unfold wand wor
  rw [mask_zero _ 7 _ (by decide) (by decide) m80_bits m80_only]
  clear hc hd hlt
  constructor
  · intro h
    obtain ⟨a0, b0⟩ := (or_bit7 _ _ 0).mp (h 0 (by decide))
    obtain ⟨a1, b1⟩ := (or_bit7 _ _ 1).mp (h 1 (by decide))
    obtain ⟨a2, b2⟩ := (or_bit7 _ _ 2).mp (h 2 (by decide))
    obtain ⟨a3, b3⟩ := (or_bit7 _ _ 3).mp (h 3 (by decide))
    obtain ⟨a4, b4⟩ := (or_bit7 _ _ 4).mp (h 4 (by decide))
    obtain ⟨a5, b5⟩ := (or_bit7 _ _ 5).mp (h 5 (by decide))
    rw [bit7_lt] at a0 a1 a2 a3 a4 a5 b0 b1 b2 b3 b4 b5
    rw [c5] at a0; rw [c4] at a1; rw [c3] at a2; rw [c2] at a3; rw [c1] at a4; rw [c0] at a5
    obtain ⟨m0, m1, m2, m3, m4⟩ := mono_of_bytes _ _ _ _ _ _ _ a5 a4 a3 a2 a1 a0 sh b5 b4 b3 b2 b1 b0
    exact ⟨m0, m1, m2, m3, m4, a0⟩
  · rintro ⟨m0, m1, m2, m3, m4, m5⟩ k hk
    obtain ⟨d5, d4, d3, d2, d1, d0⟩ := bytes_of_mono _ _ _ _ _ _ _ m0 m1 m2 m3 m4 m5 sh
    have n4 := Nat.lt_of_le_of_lt m4 m5
    have n3 := Nat.lt_of_le_of_lt m3 n4
    have n2 := Nat.lt_of_le_of_lt m2 n3
    have n1 := Nat.lt_of_le_of_lt m1 n2
    have n0 := Nat.lt_of_le_of_lt m0 n1
    rw [or_bit7, bit7_lt, bit7_lt]
    have c : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 := by clear sh c0 c1 c2 c3 c4 c5 d0 d1 d2 d3 d4 d5; omega
    rcases c with rfl | rfl | rfl | rfl | rfl | rfl
    · rw [c5]; exact ⟨m5, d0⟩
    · rw [c4]; exact ⟨n4, d1⟩
    · rw [c3]; exact ⟨n3, d2⟩
    · rw [c2]; exact ⟨n2, d3⟩
    · rw [c1]; exact ⟨n1, d4⟩
    · rw [c0]; exact ⟨n0, d5⟩

/-- The test of the path for rows of 32 indices or more. -/
theorem split_ok (cd : Nat → UInt8) (h : CountsOK cd) :
    wand 0x202020202020 (Dw (Cw cd)) = 0 ↔ ∀ i, i < 6 → dlt cd i < 32 := by
  have e := dw_expand cd h
  have q0 := (dlt_le cd h 0 (by decide)).1; have q1 := (dlt_le cd h 1 (by decide)).1
  have q2 := (dlt_le cd h 2 (by decide)).1; have q3 := (dlt_le cd h 3 (by decide)).1
  have q4 := (dlt_le cd h 4 (by decide)).1; have q5 := (dlt_le cd h 5 (by decide)).1
  obtain ⟨b0, b1, b2, b3, b4, b5⟩ := bytes_of (dlt cd 0) (dlt cd 1) (dlt cd 2) (dlt cd 3) (dlt cd 4) (dlt cd 5) _
    (by omega) (by omega) (by omega) (by omega) (by omega) (by omega) e
  unfold wand
  rw [mask_zero _ 5 _ (by decide) (by decide) m20_bits m20_only]
  clear e
  constructor
  · intro g i hi
    have g0 := g 5 (by decide); have g1 := g 4 (by decide); have g2 := g 3 (by decide)
    have g3 := g 2 (by decide); have g4 := g 1 (by decide); have g5 := g 0 (by decide)
    rw [b0, bit5_lt _ (by omega)] at g0; rw [b1, bit5_lt _ (by omega)] at g1; rw [b2, bit5_lt _ (by omega)] at g2
    rw [b3, bit5_lt _ (by omega)] at g3; rw [b4, bit5_lt _ (by omega)] at g4; rw [b5, bit5_lt _ (by omega)] at g5
    have c : i = 0 ∨ i = 1 ∨ i = 2 ∨ i = 3 ∨ i = 4 ∨ i = 5 := by omega
    rcases c with rfl | rfl | rfl | rfl | rfl | rfl
    · exact g0
    · exact g1
    · exact g2
    · exact g3
    · exact g4
    · exact g5
  · intro g k hk
    have c : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 := by omega
    rcases c with rfl | rfl | rfl | rfl | rfl | rfl
    · rw [b5, bit5_lt _ (by omega)]; exact g 5 (by decide)
    · rw [b4, bit5_lt _ (by omega)]; exact g 4 (by decide)
    · rw [b3, bit5_lt _ (by omega)]; exact g 3 (by decide)
    · rw [b2, bit5_lt _ (by omega)]; exact g 2 (by decide)
    · rw [b1, bit5_lt _ (by omega)]; exact g 1 (by decide)
    · rw [b0, bit5_lt _ (by omega)]; exact g 0 (by decide)

/-! The unused index bytes. -/

theorem wordN_zero_iff (k : Nat) (f : Nat → Nat) (a : Nat) : wordN k f a = 0 ↔ ∀ i, i < k → f (a + i) = 0 := by
  induction k with
  | zero => exact ⟨fun _ i hi => absurd hi (by omega), fun _ => rfl⟩
  | succ k ih =>
    rw [wordN_succ]
    constructor
    · intro h i hi
      have h1 : wordN k f a = 0 := by omega
      have h2 : f (a + k) = 0 := by omega
      by_cases e : i = k
      · subst e; exact h2
      · exact ih.mp h1 i (by omega)
    · intro h
      rw [ih.mpr (fun i hi => h i (by omega)), h k (by omega)]

/-- The low r bytes of a calldata word. -/
theorem cdword_low_zero (cd : Nat → UInt8) (off r : Nat) (hr : r ≤ 32) :
    cdword cd off % 256^r = 0 ↔ ∀ t, 32 - r ≤ t → t < 32 → (cd (off + t)).toNat = 0 := by
  have e := wordN_add (32 - r) r (fun a => (cd a).toNat) off
  rw [show 32 - r + r = 32 by omega] at e
  have hlt := wordN_lt r (fun a => (cd a).toNat) (off + (32 - r)) (fun i _ => UInt8.toNat_lt _)
  rw [cdword_eq, e, Nat.mul_add_mod_self_right, Nat.mod_eq_of_lt hlt, wordN_zero_iff]
  constructor
  · intro h t h1 h2
    have := h (t - (32 - r)) (by omega)
    rw [show off + (32 - r) + (t - (32 - r)) = off + t by omega] at this
    exact this
  · intro h i hi
    have := h (32 - r + i) (by omega) (by omega)
    rw [show off + (32 - r + i) = off + (32 - r) + i by omega] at this
    exact this

theorem cdword_lt (cd : Nat → UInt8) (off : Nat) : cdword cd off < 2^256 := by
  rw [cdword_eq]
  exact wordN_lt 32 _ off (fun i _ => UInt8.toNat_lt _)

theorem pred_mul (A B : Nat) (hA : 1 ≤ A) : (A - 1) * B + B = A * B := by
  rw [← Nat.succ_mul, Nat.succ_eq_add_one, Nat.sub_add_cancel hA]

theorem mul_pred (A B : Nat) (hB : 1 ≤ B) : A * (B - 1) + A = A * B := by
  rw [← Nat.mul_succ, Nat.succ_eq_add_one, Nat.sub_add_cancel hB]

theorem ones_shl (s : Nat) (hs : s < 256) : ((2^256 - 1 - 0) * 2^s) % 2^256 = 2^256 - 2^s := by
  have hB : (1 : Nat) ≤ 2^s := Nat.pow_pos (by decide)
  have hBA : (2 : Nat)^s ≤ 2^256 := Nat.pow_le_pow_right (by decide) (by omega)
  have e1 := pred_mul (2^256) (2^s) (by decide)
  have e2 := mul_pred (2^256) (2^s) hB
  rw [Nat.sub_zero]
  have e3 : (2^256 - 1) * 2^s = 2^256 * (2^s - 1) + (2^256 - 2^s) := by omega
  rw [e3, Nat.mul_add_mod]
  exact Nat.mod_eq_of_lt (by omega)

/-- The index bytes 32 + t, t < 32, from the last count on. -/
theorem pad_lo (cd : Nat → UInt8) (c5 : Nat) (h5 : c5 ≤ 55) :
    wshl (wshl 3 c5) (cdword cd 32) = 0 ↔ ∀ t, c5 ≤ t → t < 32 → (cd (32 + t)).toNat = 0 := by
  have hs : wshl 3 c5 = 8 * c5 := by
    show (if 3 < 256 then (c5 * 2^3) % 2^256 else 0) = _
    rw [if_pos (by decide)]; omega
  rw [hs]
  show (if 8 * c5 < 256 then (cdword cd 32 * 2^(8 * c5)) % 2^256 else 0) = 0 ↔ _
  by_cases hc : 8 * c5 < 256
  · rw [if_pos hc]
    have e : (2 : Nat)^256 = 256^(32 - c5) * 2^(8 * c5) := by
      rw [← pow256, ← Nat.pow_add]; congr 1; omega
    have hpos : (0 : Nat) < 2^(8 * c5) := Nat.pow_pos (by decide)
    rw [e, Nat.mul_mod_mul_right]
    have z : cdword cd 32 % 256^(32 - c5) * 2^(8 * c5) = 0 ↔ cdword cd 32 % 256^(32 - c5) = 0 := by
      constructor
      · intro h
        rcases Nat.mul_eq_zero.mp h with h | h
        · exact h
        · omega
      · intro h; rw [h, Nat.zero_mul]
    rw [z, cdword_low_zero cd 32 (32 - c5) (by omega), show 32 - (32 - c5) = c5 by omega]
  · rw [if_neg hc]
    exact ⟨fun _ t h1 h2 => absurd h2 (by omega), fun _ => rfl⟩

/-- The index bytes 55 + t, t < 32, from the last count on. -/
theorem pad_hi (cd : Nat → UInt8) (c5 : Nat) (h5 : c5 ≤ 55) :
    wand (cdword cd 55) (2^256 - 1 - wshl (wsub 440 (wshl 3 c5)) (2^256 - 1 - 0)) = 0 ↔
      ∀ t, c5 ≤ 23 + t → t < 32 → (cd (55 + t)).toNat = 0 := by
  have hs : wsub 440 (wshl 3 c5) = 440 - 8 * c5 := by
    show (440 + (2^256 - (if 3 < 256 then (c5 * 2^3) % 2^256 else 0) % 2^256)) % 2^256 = _
    rw [if_pos (by decide)]; omega
  rw [hs]
  have hw := cdword_lt cd 55
  by_cases hc : 440 - 8 * c5 < 256
  · have hsh : wshl (440 - 8 * c5) (2^256 - 1 - 0) = 2^256 - 2^(440 - 8 * c5) := by
      show (if 440 - 8 * c5 < 256 then ((2^256 - 1 - 0) * 2^(440 - 8 * c5)) % 2^256 else 0) = _
      rw [if_pos hc, ones_shl _ hc]
    have hle : (2 : Nat)^(440 - 8 * c5) ≤ 2^256 := Nat.pow_le_pow_right (by decide) (by omega)
    have hpos : (1 : Nat) ≤ 2^(440 - 8 * c5) := Nat.pow_pos (by decide)
    rw [hsh, show (2 : Nat)^256 - 1 - (2^256 - 2^(440 - 8 * c5)) = 2^(440 - 8 * c5) - 1 by omega]
    show cdword cd 55 &&& 2^(440 - 8 * c5) - 1 = 0 ↔ _
    rw [Nat.and_two_pow_sub_one_eq_mod, show 440 - 8 * c5 = 8 * (55 - c5) by omega, pow256,
      cdword_low_zero cd 55 (55 - c5) (by omega)]
    constructor
    · intro h t h1 h2; exact h t (by omega) h2
    · intro h t h1 h2; exact h t (by omega) h2
  · have hsh : wshl (440 - 8 * c5) (2^256 - 1 - 0) = 0 := by
      show (if 440 - 8 * c5 < 256 then ((2^256 - 1 - 0) * 2^(440 - 8 * c5)) % 2^256 else 0) = _
      rw [if_neg hc]
    rw [hsh, Nat.sub_zero]
    show cdword cd 55 &&& 2^256 - 1 = 0 ↔ _
    rw [Nat.and_two_pow_sub_one_eq_mod, show (2 : Nat)^256 = 256^32 by decide, cdword_low_zero cd 55 32 (by omega)]
    constructor
    · intro h t h1 h2; exact h t (by omega) h2
    · intro h t h1 h2; exact h t (by omega) h2

/-- The first test of the decoder. -/
theorem head_ok (cd : Nat → UInt8) : F3 cd = 0 ↔ CountsOK cd ∧ PadOK cd := by
  have b5 := (cw_bytes cd 5 (by decide))
  rw [show 26 + 5 = 31 from rfl] at b5
  unfold F3
  rw [b5]
  show (wand (cdword cd 55) (2^256 - 1 - wshl (wsub 440 (wshl 3 (cnt cd 5))) (2^256 - 1 - 0)) |||
      wshl (wshl 3 (cnt cd 5)) (cdword cd 32)) |||
    ((if 55 < cnt cd 5 then 1 else 0) ||| wand 0x808080808080 (wor (Cw cd) (Dw (Cw cd)))) = 0 ↔ _
  rw [or_zero, or_zero, or_zero, f1_zero]
  constructor
  · rintro ⟨⟨p1, p2⟩, g, m0, m1, m2, m3, m4, m5⟩
    have h55 : cnt cd 5 ≤ 55 := by
      apply Nat.le_of_not_lt
      intro hc; rw [if_pos hc] at g; exact absurd g (by decide)
    refine ⟨⟨m0, m1, m2, m3, m4, h55⟩, fun t h1 h2 => ?_⟩
    by_cases ht : t < 64
    · have := (pad_lo cd _ h55).mp p2 (t - 32) (by omega) (by omega)
      rw [show 32 + (t - 32) = t by omega] at this
      exact this
    · have := (pad_hi cd _ h55).mp p1 (t - 55) (by omega) (by omega)
      rw [show 55 + (t - 55) = t by omega] at this
      exact this
  · rintro ⟨⟨m0, m1, m2, m3, m4, h55⟩, hp⟩
    refine ⟨⟨(pad_hi cd _ h55).mpr (fun t h1 h2 => hp (55 + t) (by omega) (by omega)),
      (pad_lo cd _ h55).mpr (fun t h1 h2 => hp (32 + t) (by omega) (by omega))⟩, ?_, m0, m1, m2, m3, m4, by omega⟩
    rw [if_neg (by omega)]

end MLDSA.KS.Hint
