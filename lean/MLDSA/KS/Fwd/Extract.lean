/- SPDX-License-Identifier: MIT
   Exactness of a phase extraction on signed lanes.

   A word holds four integer lanes P0..P3 modulo 2^256. The extraction
   (AND with the high halves, MULMOD by q·2^192 modulo 2^256 − 1, AND with
   the low halves) reads lane i as X = (P_i + c) mod 2^64, c the carry of
   the lower lanes, and returns ⌊⌊X / 2^32⌋ q / 2^32⌋. If
   P_i q = 2^64 A + R with 0 ≤ R + c q − ρ q < 2^64 for every 32-bit ρ, the
   result is the canonical residue of A modulo q. -/
import MLDSA.KS.Fwd.Form

namespace MLDSA.KS.Fwd
open MLDSA MLDSA.KS MLDSA.KS.Inv

theorem core (P c A R X : Int) (hX : X = (P + c) % 18446744073709551616)
    (hq : P * 8380417 = 18446744073709551616 * A + R)
    (h1 : 0 ≤ R + c * 8380417 - 4294967295 * 8380417) (h2 : R + c * 8380417 < 18446744073709551616) :
    (8380417 * (X / 4294967296 * 4294967296) / 18446744073709551616) % 8380417 = A % 8380417 ∧
    0 ≤ 8380417 * (X / 4294967296 * 4294967296) / 18446744073709551616 ∧
    8380417 * (X / 4294967296 * 4294967296) / 18446744073709551616 ≤ 8380416 := by
  generalize hd : (P + c) / 18446744073709551616 = d at *
  have hXd : X = P + c - 18446744073709551616 * d := by omega
  generalize hi : X / 4294967296 = i
  generalize hr : X % 4294967296 = r
  have hXi : X = 4294967296 * i + r := by omega
  have hr0 : 0 ≤ r ∧ r < 4294967296 := by omega
  have hX0 : 0 ≤ X ∧ X < 18446744073709551616 := by omega
  have hi0 : 0 ≤ i ∧ i < 4294967296 := by omega
  generalize hE : R + c * 8380417 - 8380417 * r = E
  have hE0 : 0 ≤ E ∧ E < 18446744073709551616 := by omega
  generalize hT : A - 8380417 * d = T
  have key : 8380417 * (i * 4294967296) = 18446744073709551616 * T + E := by omega
  rw [key]
  have hg : (18446744073709551616 * T + E) / 18446744073709551616 = T := by omega
  rw [hg]
  refine ⟨by omega, by omega, by omega⟩

/-! Digits of a word of four signed lanes. -/

abbrev B1 : Int := 18446744073709551616
abbrev B2 : Int := 340282366920938463463374607431768211456
abbrev B3 : Int := 6277101735386680763835789423207666416102355444464034512896
abbrev B4 : Int := 115792089237316195423570985008687907853269984665640564039457584007913129639936

theorem dig0 (P0 P1 P2 P3 : Int) :
    ((P0 + B1*P1 + B2*P2 + B3*P3) % B4) % B1 = (P0 + 0) % B1 := by
  unfold B1 B2 B3 B4; omega

theorem dig1 (P0 P1 P2 P3 : Int) :
    ((P0 + B1*P1 + B2*P2 + B3*P3) % B4) / B1 % B1 = (P1 + P0 / B1) % B1 := by
  unfold B1 B2 B3 B4; omega

theorem dig2 (P0 P1 P2 P3 : Int) :
    ((P0 + B1*P1 + B2*P2 + B3*P3) % B4) / B2 % B1 = (P2 + (P0 + B1*P1) / B2) % B1 := by
  unfold B1 B2 B3 B4; omega

theorem dig3 (P0 P1 P2 P3 : Int) :
    ((P0 + B1*P1 + B2*P2 + B3*P3) % B4) / B3 % B1 = (P3 + (P0 + B1*P1 + B2*P2) / B3) % B1 := by
  unfold B1 B2 B3 B4; omega

/-! Carries of the lower lanes. -/

theorem car1 (P0 lo hi : Int) (h0 : lo ≤ P0 ∧ P0 ≤ hi) :
    min lo 0 / 18446744073709551615 ≤ P0 / B1 ∧ P0 / B1 ≤ max hi 0 / 18446744073709551615 := by
  unfold B1; omega

theorem car2 (P0 P1 lo hi : Int) (h0 : lo ≤ P0 ∧ P0 ≤ hi) (h1 : lo ≤ P1 ∧ P1 ≤ hi) :
    min lo 0 / 18446744073709551615 ≤ (P0 + B1*P1) / B2 ∧ (P0 + B1*P1) / B2 ≤ max hi 0 / 18446744073709551615 := by
  unfold B1 B2; omega

theorem car3 (P0 P1 P2 lo hi : Int) (h0 : lo ≤ P0 ∧ P0 ≤ hi) (h1 : lo ≤ P1 ∧ P1 ≤ hi) (h2 : lo ≤ P2 ∧ P2 ≤ hi) :
    min lo 0 / 18446744073709551615 ≤ (P0 + B1*P1 + B2*P2) / B3 ∧
    (P0 + B1*P1 + B2*P2) / B3 ≤ max hi 0 / 18446744073709551615 := by
  unfold B1 B2 B3; omega

/-! One lane of the extracted word. -/

/-- The value the recovery leaves for a 64-bit digit d. -/
def tOf (d : Nat) : Nat := 8380417 * (d / 2^32 * 2^32) / 2^64

theorem lane_core (d : Nat) (P c A R lo hi : Int) (hd : (d : Int) = (P + c) % B1)
    (hc : min lo 0 / 18446744073709551615 ≤ c ∧ c ≤ max hi 0 / 18446744073709551615)
    (hq : P * 8380417 = 18446744073709551616 * A + R)
    (h1 : 0 ≤ R + min lo 0 / 18446744073709551615 * 8380417 - 4294967295 * 8380417)
    (h2 : R + max hi 0 / 18446744073709551615 * 8380417 < 18446744073709551616) :
    ((tOf d : Nat) : Int) % 8380417 = A % 8380417 ∧ tOf d ≤ 8380416 := by
  have h := core P c A R (d : Int) hd hq (by omega) (by omega)
  have e : ((tOf d : Nat) : Int) = 8380417 * ((d : Int) / 4294967296 * 4294967296) / 18446744073709551616 := by
    unfold tOf
    rw [Int.natCast_ediv, Int.natCast_mul, Int.natCast_mul, Int.natCast_ediv]
    rfl
  rw [e]
  refine ⟨h.1, ?_⟩
  have h3 := h.2.2
  rw [← e] at h3
  omega

theorem ext0 (W : Nat) (P0 P1 P2 P3 A R lo hi : Int) (hW : (W : Int) = (P0 + B1*P1 + B2*P2 + B3*P3) % B4)
    (hq : P0 * 8380417 = 18446744073709551616 * A + R)
    (h1 : 0 ≤ R + min lo 0 / 18446744073709551615 * 8380417 - 4294967295 * 8380417)
    (h2 : R + max hi 0 / 18446744073709551615 * 8380417 < 18446744073709551616) :
    ((tOf (W % 2^64) : Nat) : Int) % 8380417 = A % 8380417 ∧ tOf (W % 2^64) ≤ 8380416 := by
  have hd : ((W % 2^64 : Nat) : Int) = (P0 + 0) % B1 := by
    rw [← dig0 P0 P1 P2 P3, ← hW]; unfold B1; omega
  exact lane_core _ P0 0 A R lo hi hd (by omega) hq h1 h2

theorem ext1 (W : Nat) (P0 P1 P2 P3 A R lo hi : Int) (hW : (W : Int) = (P0 + B1*P1 + B2*P2 + B3*P3) % B4)
    (b0 : lo ≤ P0 ∧ P0 ≤ hi)
    (hq : P1 * 8380417 = 18446744073709551616 * A + R)
    (h1 : 0 ≤ R + min lo 0 / 18446744073709551615 * 8380417 - 4294967295 * 8380417)
    (h2 : R + max hi 0 / 18446744073709551615 * 8380417 < 18446744073709551616) :
    ((tOf (W / 2^64 % 2^64) : Nat) : Int) % 8380417 = A % 8380417 ∧ tOf (W / 2^64 % 2^64) ≤ 8380416 := by
  have hd : ((W / 2^64 % 2^64 : Nat) : Int) = (P1 + P0 / B1) % B1 := by
    rw [← dig1 P0 P1 P2 P3, ← hW]; unfold B1; omega
  exact lane_core _ P1 _ A R lo hi hd (car1 P0 lo hi b0) hq h1 h2

theorem ext2 (W : Nat) (P0 P1 P2 P3 A R lo hi : Int) (hW : (W : Int) = (P0 + B1*P1 + B2*P2 + B3*P3) % B4)
    (b0 : lo ≤ P0 ∧ P0 ≤ hi) (b1 : lo ≤ P1 ∧ P1 ≤ hi)
    (hq : P2 * 8380417 = 18446744073709551616 * A + R)
    (h1 : 0 ≤ R + min lo 0 / 18446744073709551615 * 8380417 - 4294967295 * 8380417)
    (h2 : R + max hi 0 / 18446744073709551615 * 8380417 < 18446744073709551616) :
    ((tOf (W / 2^128 % 2^64) : Nat) : Int) % 8380417 = A % 8380417 ∧ tOf (W / 2^128 % 2^64) ≤ 8380416 := by
  have hd : ((W / 2^128 % 2^64 : Nat) : Int) = (P2 + (P0 + B1*P1) / B2) % B1 := by
    rw [← dig2 P0 P1 P2 P3, ← hW]; unfold B1 B2; omega
  exact lane_core _ P2 _ A R lo hi hd (car2 P0 P1 lo hi b0 b1) hq h1 h2

theorem ext3 (W : Nat) (P0 P1 P2 P3 A R lo hi : Int) (hW : (W : Int) = (P0 + B1*P1 + B2*P2 + B3*P3) % B4)
    (b0 : lo ≤ P0 ∧ P0 ≤ hi) (b1 : lo ≤ P1 ∧ P1 ≤ hi) (b2 : lo ≤ P2 ∧ P2 ≤ hi)
    (hq : P3 * 8380417 = 18446744073709551616 * A + R)
    (h1 : 0 ≤ R + min lo 0 / 18446744073709551615 * 8380417 - 4294967295 * 8380417)
    (h2 : R + max hi 0 / 18446744073709551615 * 8380417 < 18446744073709551616) :
    ((tOf (W / 2^192 % 2^64) : Nat) : Int) % 8380417 = A % 8380417 ∧ tOf (W / 2^192 % 2^64) ≤ 8380416 := by
  have hd : ((W / 2^192 % 2^64 : Nat) : Int) = (P3 + (P0 + B1*P1 + B2*P2) / B3) % B1 := by
    rw [← dig3 P0 P1 P2 P3, ← hW]; unfold B1 B3; omega
  exact lane_core _ P3 _ A R lo hi hd (car3 P0 P1 P2 lo hi b0 b1 b2) hq h1 h2

/-! The decomposition P·q = 2^64·A + R of a form. -/

def aOf (a : Int) : Int := (a * 8380417 + 9223372036854775808) / 18446744073709551616
def rOf (a : Int) : Int := a * 8380417 - aOf a * 18446744073709551616

def formA (f : Form) : Form := ⟨aOf f.c, f.t.map fun p => (p.1, aOf p.2)⟩
def formR (f : Form) : Form := ⟨rOf f.c, f.t.map fun p => (p.1, rOf p.2)⟩

theorem split_one (a : Int) : a * 8380417 = 18446744073709551616 * aOf a + rOf a := by
  unfold rOf; omega

theorem split_evT (ρ : Nat → Int) (L : List (Nat × Int)) :
    evT ρ L * 8380417 = 18446744073709551616 * evT ρ (L.map fun p => (p.1, aOf p.2)) +
      evT ρ (L.map fun p => (p.1, rOf p.2)) := by
  induction L with
  | nil => simp [evT]
  | cons p L ih =>
    simp only [List.map_cons, evT, Int.add_mul, Int.mul_add]
    rw [ih, Int.mul_right_comm, split_one p.2, Int.add_mul, Int.mul_assoc]
    omega

theorem split_eval (f : Form) (ρ : Nat → Int) :
    f.eval ρ * 8380417 = 18446744073709551616 * (formA f).eval ρ + (formR f).eval ρ := by
  simp only [Form.eval, formA, formR, Int.add_mul, Int.mul_add]
  rw [split_evT, split_one f.c]
  omega

end MLDSA.KS.Fwd
