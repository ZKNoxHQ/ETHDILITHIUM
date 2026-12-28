/- SPDX-License-Identifier: MIT
   L22c: one word of `writePhaseHint44` lane by lane. `codeW_ln`: the coded word (bias add, high 32 bits, ×88,
   high 32 bits) has in each lane, cut to 32 bits, `code1` of the input lane (carry ≤ 1 from the lane below).
   `adjW_L4`: the hint adjustment of a coded word (±2 on the cell mod 88, through the SPREAD masks and the
   ×187 >> 14 reduction) is lane-wise `adjL` (`lane_ok`, from a kernel-checked table over the 88 cells). -/
import L22c.Lane
import L22c.Hint44
set_option autoImplicit false

namespace L22c
open MLDSA MLDSA.KS

def B4 : Nat := 0x2e8ba2c8ba2e8ba02e8ba2c8ba2e8ba02e8ba2c8ba2e8ba02e8ba2c8ba2e8ba
def M32 : Nat := 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff

/-- The coding of one word by `writePhaseHint44`: each 64-bit lane x becomes ⌊((x + bias) mod 2^64)/2^32⌋·88/2^32. -/
def codeW (X : Nat) : Nat := wshr 32 (wmul (wand (wshr 32 (wadd X B4)) M32) 88)

theorem B4_L4 : B4 = L4 0x02e8ba2c8ba2e8ba 0x02e8ba2c8ba2e8ba 0x02e8ba2c8ba2e8ba 0x02e8ba2c8ba2e8ba := by decide
theorem M32_L4 : M32 = L4 (2 ^ 32 - 1) (2 ^ 32 - 1) (2 ^ 32 - 1) (2 ^ 32 - 1) := by decide

theorem add_carry (x0 x1 x2 x3 b : Nat) (h0 : x0 < 2 ^ 64) (h1 : x1 < 2 ^ 64) (h2 : x2 < 2 ^ 64) (h3 : x3 < 2 ^ 64)
    (hb : b < 2 ^ 64) :
    wadd (L4 x0 x1 x2 x3) (L4 b b b b) =
      L4 ((x0 + b) % 2 ^ 64) ((x1 + b + (x0 + b) / 2 ^ 64) % 2 ^ 64)
        ((x2 + b + (x1 + b + (x0 + b) / 2 ^ 64) / 2 ^ 64) % 2 ^ 64)
        ((x3 + b + (x2 + b + (x1 + b + (x0 + b) / 2 ^ 64) / 2 ^ 64) / 2 ^ 64) % 2 ^ 64) := by
  unfold wadd W L4
  omega


theorem lo32 (a b : Nat) (ha : a < 2 ^ 64) : (a / 2 ^ 32 + b % 2 ^ 32 * 2 ^ 32) &&& (2 ^ 32 - 1) = a / 2 ^ 32 := by
  rw [Nat.and_two_pow_sub_one_eq_mod]; omega

theorem codeW_L4 (y0 y1 y2 y3 : Nat) (h0 : y0 < 2 ^ 64) (h1 : y1 < 2 ^ 64) (h2 : y2 < 2 ^ 64) (h3 : y3 < 2 ^ 64) :
    wshr 32 (wmul (wand (wshr 32 (L4 y0 y1 y2 y3)) M32) 88) =
      L4 (y0 / 2 ^ 32 * 88 / 2 ^ 32 + y1 / 2 ^ 32 * 88 % 2 ^ 32 * 2 ^ 32)
        (y1 / 2 ^ 32 * 88 / 2 ^ 32 + y2 / 2 ^ 32 * 88 % 2 ^ 32 * 2 ^ 32)
        (y2 / 2 ^ 32 * 88 / 2 ^ 32 + y3 / 2 ^ 32 * 88 % 2 ^ 32 * 2 ^ 32) (y3 / 2 ^ 32 * 88 / 2 ^ 32) := by
  rewrite [shr32_L4, M32_L4, and_L4 _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by omega) (by omega) (by omega),
    lo32 _ _ h0, lo32 _ _ h1, lo32 _ _ h2, Nat.and_two_pow_sub_one_eq_mod,
    show y3 / 2 ^ 32 % 2 ^ 32 = y3 / 2 ^ 32 by omega,
    mul_L4 _ _ _ _ _ (by omega) (by omega) (by omega) (by omega), shr32_L4]
  rfl

theorem codeW_lt (X : Nat) : codeW X < 2 ^ 256 := by
  unfold codeW wshr; rw [if_pos (by decide)]
  have : wmul (wand (wshr 32 (wadd X B4)) M32) 88 < 2 ^ 256 := Nat.mod_lt _ (by decide)
  exact Nat.lt_of_le_of_lt (Nat.div_le_self _ _) this

/-- **Lanes of the coded word**: lane i, cut to 32 bits, is `code1` of lane i of X with a carry c ≤ 1. -/
theorem codeW_ln (X : Nat) (hX : X < 2 ^ 256) (i : Nat) (hi : i < 4) :
    ∃ c, c ≤ 1 ∧ ln (codeW X) i % 2 ^ 32 = code1 (ln X i) c := by
  have hl : ∀ j, ln X j < 2 ^ 64 := fun j => Nat.mod_lt _ (by decide)
  have e := L4_ln X hX
  have hx0 := hl 0
  have hx1 := hl 1
  have hx2 := hl 2
  have hx3 := hl 3
  unfold codeW
  rewrite [e, B4_L4, add_carry _ _ _ _ _ (hl 0) (hl 1) (hl 2) (hl 3) (by decide)]
  rewrite [codeW_L4 _ _ _ _ (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide))
    (Nat.mod_lt _ (by decide))]
  rewrite [← e]
  generalize hxe0 : ln X 0 = x0 at *
  generalize hxe1 : ln X 1 = x1 at *
  generalize hxe2 : ln X 2 = x2 at *
  generalize hxe3 : ln X 3 = x3 at *
  have k1 : ∀ y, y < 2 ^ 64 → y / 2 ^ 32 * 88 / 2 ^ 32 < 2 ^ 32 := by intro y hy; omega
  have k2 : ∀ y y', y < 2 ^ 64 → y / 2 ^ 32 * 88 / 2 ^ 32 + y' / 2 ^ 32 * 88 % 2 ^ 32 * 2 ^ 32 < 2 ^ 64 := by
    intro y y' hy; omega
  have k3 : ∀ y y', y < 2 ^ 64 → (y / 2 ^ 32 * 88 / 2 ^ 32 + y' / 2 ^ 32 * 88 % 2 ^ 32 * 2 ^ 32) % 2 ^ 32
      = y / 2 ^ 32 * 88 / 2 ^ 32 := by
    intro y y' hy; rw [Nat.add_mul_mod_self_right, Nat.mod_eq_of_lt (k1 y hy)]
  have P : 0 < 2 ^ 64 := by decide
  have cl0 : ∀ a b : Nat, a < 2 ^ 64 → b < 2 ^ 64 → (a + b) / 2 ^ 64 ≤ 1 := by intro a b ha hb; omega
  have cl1 : ∀ a b c : Nat, a < 2 ^ 64 → b < 2 ^ 64 → c ≤ 1 → (a + b + c) / 2 ^ 64 ≤ 1 := by
    intro a b c ha hb hc; omega
  have c1 := cl0 x0 0x02e8ba2c8ba2e8ba hx0 (by decide)
  have c2 := cl1 x1 0x02e8ba2c8ba2e8ba _ hx1 (by decide) c1
  have c3 := cl1 x2 0x02e8ba2c8ba2e8ba _ hx2 (by decide) c2
  rcases i with _ | _ | _ | _ | i
  · exact ⟨0, Nat.zero_le _, by rw [show ln X 0 = x0 from hxe0, (ln_L4 _ _ _ _ (k2 _ _ (Nat.mod_lt _ P)) (k2 _ _ (Nat.mod_lt _ P)) (k2 _ _ (Nat.mod_lt _ P)) (Nat.lt_trans (k1 _ (Nat.mod_lt _ P)) (by decide))).1, k3 _ _ (Nat.mod_lt _ P)]; unfold code1; rw [Nat.add_zero]⟩
  · exact ⟨_, c1, by rw [show ln X (0 + 1) = x1 from hxe1, (ln_L4 _ _ _ _ (k2 _ _ (Nat.mod_lt _ P)) (k2 _ _ (Nat.mod_lt _ P)) (k2 _ _ (Nat.mod_lt _ P)) (Nat.lt_trans (k1 _ (Nat.mod_lt _ P)) (by decide))).2.1, k3 _ _ (Nat.mod_lt _ P)]; unfold code1; rfl⟩
  · exact ⟨_, c2, by rw [show ln X (0 + 1 + 1) = x2 from hxe2, (ln_L4 _ _ _ _ (k2 _ _ (Nat.mod_lt _ P)) (k2 _ _ (Nat.mod_lt _ P)) (k2 _ _ (Nat.mod_lt _ P)) (Nat.lt_trans (k1 _ (Nat.mod_lt _ P)) (by decide))).2.2.1, k3 _ _ (Nat.mod_lt _ P)]; unfold code1; rfl⟩
  · exact ⟨_, c3, by rw [show ln X (0 + 1 + 1 + 1) = x3 from hxe3, (ln_L4 _ _ _ _ (k2 _ _ (Nat.mod_lt _ P)) (k2 _ _ (Nat.mod_lt _ P)) (k2 _ _ (Nat.mod_lt _ P)) (Nat.lt_trans (k1 _ (Nat.mod_lt _ P)) (by decide))).2.2.2, Nat.mod_eq_of_lt (k1 _ (Nat.mod_lt _ P))]; unfold code1; rfl⟩
  · omega


def M7F : Nat := 0x7f000000000000007f000000000000007f000000000000007f
def SPREAD : Nat := 0x200000000000000040000000000000008000000000000001
def M4 : Nat := 0x4000000000000000400000000000000040000000000000004
def M1FC : Nat := 0x1fc00000000000001fc00000000000001fc00000000000001fc
def M2 : Nat := 0x2000000000000000200000000000000020000000000000002
def M58 : Nat := 0x58000000000000005800000000000000580000000000000058
def M3 : Nat := 0x3000000000000000300000000000000030000000000000003

theorem M7F_L4 : M7F = L4 127 127 127 127 := by decide
theorem M4_L4 : M4 = L4 4 4 4 4 := by decide
theorem M1FC_L4 : M1FC = L4 508 508 508 508 := by decide
theorem M58_L4 : M58 = L4 88 88 88 88 := by decide
theorem M3_L4 : M3 = L4 3 3 3 3 := by decide

/-- The hint part of the adjustment (before the reduction mod 88). -/
def adjT (V n : Nat) : Nat :=
  wsub (wadd (wand V M7F) (wand (wand (wshl 2 (wand V (wmul n SPREAD))) M4) M1FC)) (wand (wshl 1 (wmul n SPREAD)) M2)

/-- The adjustment of a coded word with the four hint bits n (`writePhaseHint44`). -/
def adjW (V n : Nat) : Nat :=
  wadd (wsub (adjT V n) (wmul (wand (wshr 14 (wmul (wadd (adjT V n) M58) 187)) M3) 88)) M58

theorem hR_all (n : Nat) (hn : n < 16) :
    wand (wshl 1 (wmul n SPREAD)) M2 = L4 (2 * (n % 2)) (2 * (n / 2 % 2)) (2 * (n / 4 % 2)) (2 * (n / 8 % 2)) := by
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  omega

theorem hH_all (n : Nat) (hn : n < 16) :
    ln (wmul n SPREAD) 0 % 2 = n % 2 ∧ ln (wmul n SPREAD) 1 % 2 = n / 2 % 2 ∧
      ln (wmul n SPREAD) 2 % 2 = n / 4 % 2 ∧ ln (wmul n SPREAD) 3 % 2 = n / 8 % 2 := by
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  rcases n with _ | n
  · decide +kernel
  omega

theorem shl2_L4 (a b c d : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64) (hd : d < 2 ^ 64) :
    wshl 2 (L4 a b c d) = L4 (a * 4 % 2 ^ 64) (b * 4 % 2 ^ 64 + a / 2 ^ 62) (c * 4 % 2 ^ 64 + b / 2 ^ 62)
      (d * 4 % 2 ^ 64 + c / 2 ^ 62) := by
  unfold wshl W L4; rw [if_pos (by decide)]; omega

theorem q_lane (u t : Nat) (ht : t < 4) : (u * 4 % 2 ^ 64 + t) &&& 4 &&& 508 = 4 * (u % 2) := by
  generalize hx : u * 4 % 2 ^ 64 + t = x
  have e1 : x &&& 4 = (x % 8) &&& 4 := by
    have h := Nat.and_mod_two_pow (a := x) (b := 4) (n := 3)
    rw [Nat.mod_eq_of_lt (Nat.lt_of_le_of_lt Nat.and_le_right (by decide))] at h
    exact h
  have e2 : x % 8 = 4 * (u % 2) + t := by omega
  rw [e1, e2]
  have hu : u % 2 < 2 := Nat.mod_lt _ (by decide)
  generalize u % 2 = a at *
  rcases a with _ | _ | a <;> rcases t with _ | _ | _ | _ | t <;> first | decide | omega

theorem comp1 (X Y Z U : Nat) (hX : X < 2 ^ 256) (hY : Y < 2 ^ 256) (hZ : Z < 2 ^ 256) (hU : U < 2 ^ 256)
    (h : Z ≤ X + Y + U) (h2 : X + Y + U - Z < 2 ^ 256) : wadd (wsub (wadd X Y) Z) U = X + Y + U - Z := by
  unfold wadd wsub W; omega

theorem comp2 (X Y Z K U : Nat) (hX : X < 2 ^ 256) (hY : Y < 2 ^ 256) (hZ : Z < 2 ^ 256) (hK : K < 2 ^ 256)
    (hU : U < 2 ^ 256) (h : Z + K ≤ X + Y + U) (h2 : X + Y + U - Z - K < 2 ^ 256) :
    wadd (wsub (wsub (wadd X Y) Z) K) U = X + Y + U - Z - K := by
  unfold wadd wsub W; omega


/-- Lane of `wadd (adjT V n) M58`: v the lane of V, b the hint bit. -/
def tL (v b : Nat) : Nat := v % 128 + 4 * (v % 2 &&& b) + 88 - 2 * b
def kL (t : Nat) : Nat := t * 187 / 2 ^ 14 % 4

theorem lane_table : ∀ f, f < 88 → ∀ b, b < 2 → 2 * b ≤ f + 4 * (f % 2 &&& b) + 88 ∧
    f + 4 * (f % 2 &&& b) + 88 - 2 * b < 512 ∧
    88 * kL (f + 4 * (f % 2 &&& b) + 88 - 2 * b) ≤ f + 4 * (f % 2 &&& b) + 88 - 2 * b ∧
    f + 4 * (f % 2 &&& b) + 88 - 2 * b - 88 * kL (f + 4 * (f % 2 &&& b) + 88 - 2 * b) = adjL f (b == 1) := by
  decide +kernel

theorem and_mod2 (u h : Nat) : (u &&& h) % 2 = u % 2 &&& h % 2 := Nat.and_mod_two_pow (n := 1)

theorem shr14_and3 (a b : Nat) : (a / 2 ^ 14 + b % 2 ^ 14 * 2 ^ 50) &&& 3 = a / 2 ^ 14 % 4 := by
  rw [show (3 : Nat) = 2 ^ 2 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod]; omega

theorem L4_sub3 (p0 p1 p2 p3 q0 q1 q2 q3 s0 s1 s2 s3 r0 r1 r2 r3 : Nat) (h0 : r0 ≤ p0 + q0 + s0)
    (h1 : r1 ≤ p1 + q1 + s1) (h2 : r2 ≤ p2 + q2 + s2) (h3 : r3 ≤ p3 + q3 + s3) :
    L4 r0 r1 r2 r3 ≤ L4 p0 p1 p2 p3 + L4 q0 q1 q2 q3 + L4 s0 s1 s2 s3 ∧
    L4 p0 p1 p2 p3 + L4 q0 q1 q2 q3 + L4 s0 s1 s2 s3 - L4 r0 r1 r2 r3 =
      L4 (p0 + q0 + s0 - r0) (p1 + q1 + s1 - r1) (p2 + q2 + s2 - r2) (p3 + q3 + s3 - r3) := by
  unfold L4; omega

theorem L4_sub4 (p0 p1 p2 p3 q0 q1 q2 q3 s0 s1 s2 s3 r0 r1 r2 r3 k0 k1 k2 k3 : Nat) (h0 : r0 + k0 ≤ p0 + q0 + s0)
    (h1 : r1 + k1 ≤ p1 + q1 + s1) (h2 : r2 + k2 ≤ p2 + q2 + s2) (h3 : r3 + k3 ≤ p3 + q3 + s3) :
    L4 r0 r1 r2 r3 + L4 k0 k1 k2 k3 ≤ L4 p0 p1 p2 p3 + L4 q0 q1 q2 q3 + L4 s0 s1 s2 s3 ∧
    L4 p0 p1 p2 p3 + L4 q0 q1 q2 q3 + L4 s0 s1 s2 s3 - L4 r0 r1 r2 r3 - L4 k0 k1 k2 k3 =
      L4 (p0 + q0 + s0 - r0 - k0) (p1 + q1 + s1 - r1 - k1) (p2 + q2 + s2 - r2 - k2) (p3 + q3 + s3 - r3 - k3) := by
  unfold L4; omega

theorem m187 (t : Nat) (h : t < 512) : t * 187 < 2 ^ 64 := by omega
theorem k88 (t : Nat) : kL t * 88 < 2 ^ 64 := by have : kL t < 4 := Nat.mod_lt _ (by decide); omega

theorem sub4_aux (v b K : Nat) (h1 : 2 * b ≤ v % 128 + 4 * (v % 2 &&& b) + 88) (h : 88 * K ≤ tL v b) :
    2 * b + K * 88 ≤ v % 128 + 4 * (v % 2 &&& b) + 88 := by unfold tL at h; omega

theorem lane_ok (v b : Nat) (hv : v % 128 < 88) (hb : b < 2) :
    2 * b ≤ v % 128 + 4 * (v % 2 &&& b) + 88 ∧ tL v b < 512 ∧ 88 * kL (tL v b) ≤ tL v b ∧
      tL v b - 88 * kL (tL v b) = adjL (v % 128) (b == 1) := by
  have e : v % 2 = v % 128 % 2 := (Nat.mod_mod_of_dvd v (by decide)).symm
  unfold tL; rw [e]; exact lane_table _ hv b hb

theorem shr14_lt (a b : Nat) (ha : a < 2 ^ 64) : a / 2 ^ 14 + b % 2 ^ 14 * 2 ^ 50 < 2 ^ 64 := by omega

theorem shl_lt (a b : Nat) (ha : a < 2 ^ 64) : b * 4 % 2 ^ 64 + a / 2 ^ 62 < 2 ^ 64 := by omega

theorem adjW_L4 (v0 v1 v2 v3 n : Nat) (h0 : v0 < 2 ^ 64) (h1 : v1 < 2 ^ 64) (h2 : v2 < 2 ^ 64) (h3 : v3 < 2 ^ 64)
    (hn : n < 16) (f0 : v0 % 128 < 88) (f1 : v1 % 128 < 88) (f2 : v2 % 128 < 88) (f3 : v3 % 128 < 88) :
    adjW (L4 v0 v1 v2 v3) n =
      L4 (tL v0 (n % 2) - 88 * kL (tL v0 (n % 2))) (tL v1 (n / 2 % 2) - 88 * kL (tL v1 (n / 2 % 2)))
        (tL v2 (n / 4 % 2) - 88 * kL (tL v2 (n / 4 % 2))) (tL v3 (n / 8 % 2) - 88 * kL (tL v3 (n / 8 % 2))) := by
  have P64 : 0 < 2 ^ 64 := by decide
  have hHlt : wmul n SPREAD < 2 ^ 256 := Nat.mod_lt _ (by decide)
  have eH := L4_ln _ hHlt
  obtain ⟨b0, b1, b2, b3⟩ := hH_all n hn
  have hl : ∀ j, ln (wmul n SPREAD) j < 2 ^ 64 := fun j => Nat.mod_lt _ P64
  have hP : wand (L4 v0 v1 v2 v3) M7F = L4 (v0 % 128) (v1 % 128) (v2 % 128) (v3 % 128) := by
    rewrite [M7F_L4, and_L4 _ _ _ _ _ _ _ _ h0 h1 h2 (by decide) (by decide) (by decide)]
    simp only [show (127 : Nat) = 2 ^ 7 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod]
  have hQ : wand (wand (wshl 2 (wand (L4 v0 v1 v2 v3) (wmul n SPREAD))) M4) M1FC =
      L4 (4 * (v0 % 2 &&& n % 2)) (4 * (v1 % 2 &&& n / 2 % 2)) (4 * (v2 % 2 &&& n / 4 % 2))
        (4 * (v3 % 2 &&& n / 8 % 2)) := by
    rewrite [eH, and_L4 _ _ _ _ _ _ _ _ h0 h1 h2 (hl 0) (hl 1) (hl 2),
      shl2_L4 _ _ _ _ (Nat.and_lt_two_pow _ (hl 0)) (Nat.and_lt_two_pow _ (hl 1)) (Nat.and_lt_two_pow _ (hl 2))
        (Nat.and_lt_two_pow _ (hl 3)), M4_L4,
      and_L4 _ _ _ _ _ _ _ _ (by omega) (shl_lt _ _ (Nat.and_lt_two_pow _ (hl 0)))
        (shl_lt _ _ (Nat.and_lt_two_pow _ (hl 1))) (by decide) (by decide) (by decide), M1FC_L4,
      and_L4 _ _ _ _ _ _ _ _ (Nat.lt_of_le_of_lt Nat.and_le_left (by omega))
        (Nat.lt_of_le_of_lt Nat.and_le_left (shl_lt _ _ (Nat.and_lt_two_pow _ (hl 0))))
        (Nat.lt_of_le_of_lt Nat.and_le_left (shl_lt _ _ (Nat.and_lt_two_pow _ (hl 1))))
        (by decide) (by decide) (by decide)]
    rewrite [show ∀ x, x * 4 % 2 ^ 64 &&& 4 &&& 508 = 4 * (x % 2) from fun x => by have := q_lane x 0 (by decide); simpa using this,
      q_lane _ _ (Nat.div_lt_of_lt_mul (Nat.and_lt_two_pow _ (hl 0))), q_lane _ _ (Nat.div_lt_of_lt_mul (Nat.and_lt_two_pow _ (hl 1))),
      q_lane _ _ (Nat.div_lt_of_lt_mul (Nat.and_lt_two_pow _ (hl 2)))]
    rewrite [and_mod2, and_mod2, and_mod2, and_mod2, b0, b1, b2, b3]
    rfl
  have bq : ∀ x y, y < 2 → x &&& y ≤ 1 := fun x y hy => Nat.le_trans Nat.and_le_right (by omega)
  have o0 := lane_ok v0 (n % 2) f0 (by omega)
  have o1 := lane_ok v1 (n / 2 % 2) f1 (by omega)
  have o2 := lane_ok v2 (n / 4 % 2) f2 (by omega)
  have o3 := lane_ok v3 (n / 8 % 2) f3 (by omega)
  have q0 := bq (v0 % 2) (n % 2) (by omega)
  have q1 := bq (v1 % 2) (n / 2 % 2) (by omega)
  have q2 := bq (v2 % 2) (n / 4 % 2) (by omega)
  have q3 := bq (v3 % 2) (n / 8 % 2) (by omega)
  have lP := L4_lt (v0 % 128) (v1 % 128) (v2 % 128) (v3 % 128) (by omega) (by omega) (by omega) (by omega)
  have lQ := L4_lt (4 * (v0 % 2 &&& n % 2)) (4 * (v1 % 2 &&& n / 2 % 2)) (4 * (v2 % 2 &&& n / 4 % 2))
    (4 * (v3 % 2 &&& n / 8 % 2)) (by omega) (by omega) (by omega) (by omega)
  have lR := L4_lt (2 * (n % 2)) (2 * (n / 2 % 2)) (2 * (n / 4 % 2)) (2 * (n / 8 % 2)) (by omega) (by omega)
    (by omega) (by omega)
  have l58 := L4_lt 88 88 88 88 (by decide) (by decide) (by decide) (by decide)
  have hT58 : wadd (adjT (L4 v0 v1 v2 v3) n) M58 =
      L4 (tL v0 (n % 2)) (tL v1 (n / 2 % 2)) (tL v2 (n / 4 % 2)) (tL v3 (n / 8 % 2)) := by
    unfold adjT
    have S3 := L4_sub3 (v0 % 128) (v1 % 128) (v2 % 128) (v3 % 128) (4 * (v0 % 2 &&& n % 2))
      (4 * (v1 % 2 &&& n / 2 % 2)) (4 * (v2 % 2 &&& n / 4 % 2)) (4 * (v3 % 2 &&& n / 8 % 2)) 88 88 88 88
      (2 * (n % 2)) (2 * (n / 2 % 2)) (2 * (n / 4 % 2)) (2 * (n / 8 % 2)) o0.1 o1.1 o2.1 o3.1
    have lT := L4_lt (tL v0 (n % 2)) (tL v1 (n / 2 % 2)) (tL v2 (n / 4 % 2)) (tL v3 (n / 8 % 2))
      (by omega) (by omega) (by omega) (by omega)
    rewrite [hP, hQ, hR_all n hn, M58_L4, comp1 _ _ _ _ lP lQ lR l58 S3.1 (by rw [S3.2]; exact lT), S3.2]
    rfl
  have km : ∀ t, kL t < 4 := fun t => Nat.mod_lt _ (by decide)
  have hK : wmul (wand (wshr 14 (wmul (L4 (tL v0 (n % 2)) (tL v1 (n / 2 % 2)) (tL v2 (n / 4 % 2))
      (tL v3 (n / 8 % 2))) 187)) M3) 88 = L4 (kL (tL v0 (n % 2)) * 88) (kL (tL v1 (n / 2 % 2)) * 88)
        (kL (tL v2 (n / 4 % 2)) * 88) (kL (tL v3 (n / 8 % 2)) * 88) := by
    rewrite [mul_L4 _ _ _ _ _ (m187 _ o0.2.1) (m187 _ o1.2.1) (m187 _ o2.2.1) (m187 _ o3.2.1), shr14_L4, M3_L4,
      and_L4 _ _ _ _ _ _ _ _ (shr14_lt _ _ (m187 _ o0.2.1)) (shr14_lt _ _ (m187 _ o1.2.1))
        (shr14_lt _ _ (m187 _ o2.2.1)) (by decide) (by decide) (by decide), shr14_and3, shr14_and3, shr14_and3,
      show (3 : Nat) = 2 ^ 2 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod]
    exact mul_L4 _ _ _ _ _ (k88 _) (k88 _) (k88 _) (k88 _)
  unfold adjW
  rewrite [hT58, hK]
  unfold adjT
  have lK := L4_lt _ _ _ _ (k88 (tL v0 (n % 2))) (k88 (tL v1 (n / 2 % 2))) (k88 (tL v2 (n / 4 % 2)))
    (k88 (tL v3 (n / 8 % 2)))
  have S4 := L4_sub4 (v0 % 128) (v1 % 128) (v2 % 128) (v3 % 128) (4 * (v0 % 2 &&& n % 2))
      (4 * (v1 % 2 &&& n / 2 % 2)) (4 * (v2 % 2 &&& n / 4 % 2)) (4 * (v3 % 2 &&& n / 8 % 2)) 88 88 88 88
      (2 * (n % 2)) (2 * (n / 2 % 2)) (2 * (n / 4 % 2)) (2 * (n / 8 % 2))
      (kL (tL v0 (n % 2)) * 88) (kL (tL v1 (n / 2 % 2)) * 88) (kL (tL v2 (n / 4 % 2)) * 88)
      (kL (tL v3 (n / 8 % 2)) * 88) (sub4_aux _ _ _ o0.1 o0.2.2.1)
      (sub4_aux _ _ _ o1.1 o1.2.2.1) (sub4_aux _ _ _ o2.1 o2.2.2.1)
      (sub4_aux _ _ _ o3.1 o3.2.2.1)
  have lF := L4_lt (tL v0 (n % 2) - 88 * kL (tL v0 (n % 2))) (tL v1 (n / 2 % 2) - 88 * kL (tL v1 (n / 2 % 2)))
    (tL v2 (n / 4 % 2) - 88 * kL (tL v2 (n / 4 % 2))) (tL v3 (n / 8 % 2) - 88 * kL (tL v3 (n / 8 % 2)))
    (by have := o0.2.1; omega) (by have := o1.2.1; omega) (by have := o2.2.1; omega) (by have := o3.2.1; omega)
  have eF : L4 (v0 % 128 + 4 * (v0 % 2 &&& n % 2) + 88 - 2 * (n % 2) - kL (tL v0 (n % 2)) * 88)
      (v1 % 128 + 4 * (v1 % 2 &&& n / 2 % 2) + 88 - 2 * (n / 2 % 2) - kL (tL v1 (n / 2 % 2)) * 88)
      (v2 % 128 + 4 * (v2 % 2 &&& n / 4 % 2) + 88 - 2 * (n / 4 % 2) - kL (tL v2 (n / 4 % 2)) * 88)
      (v3 % 128 + 4 * (v3 % 2 &&& n / 8 % 2) + 88 - 2 * (n / 8 % 2) - kL (tL v3 (n / 8 % 2)) * 88) =
      L4 (tL v0 (n % 2) - 88 * kL (tL v0 (n % 2))) (tL v1 (n / 2 % 2) - 88 * kL (tL v1 (n / 2 % 2)))
        (tL v2 (n / 4 % 2) - 88 * kL (tL v2 (n / 4 % 2))) (tL v3 (n / 8 % 2) - 88 * kL (tL v3 (n / 8 % 2))) := by
    unfold tL; simp only [Nat.mul_comm 88]
  rewrite [hP, hQ, hR_all n hn, M58_L4, comp2 _ _ _ _ _ lP lQ lR lK l58 S4.1 (by rw [S4.2, eF]; exact lF), S4.2, eF]
  rfl
