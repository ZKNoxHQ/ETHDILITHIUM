/- SPDX-License-Identifier: MIT
   The byte reversal of the wire bytecode: the 32 bytes of rho, read as one big-endian word of the
   calldata, become the four little-endian lanes 0..3 of the Keccak state (`lane_rev`). -/
import L6c.Tpl

set_option autoImplicit false
set_option linter.deprecated false

namespace L6c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Wire MLDSA.KS.Host

/-- Byte t of x, from the least significant one. -/
def bOf (x t : Nat) : Nat := x / 2^(8*t) % 2^8

theorem bOf_lt (x t : Nat) : bOf x t < 256 := Nat.mod_lt _ (by decide)

theorem bOf_and (x y t : Nat) : bOf (x &&& y) t = bOf x t &&& bOf y t := by
  unfold bOf; rw [Nat.and_div_two_pow, Nat.and_mod_two_pow]

theorem bOf_or (x y t : Nat) : bOf (x ||| y) t = bOf x t ||| bOf y t := by
  unfold bOf; rw [Nat.or_div_two_pow, Nat.or_mod_two_pow]

theorem bOf_succ (x t : Nat) : bOf x (t + 1) = bOf (x / 256) t := by
  unfold bOf
  rw [Nat.div_div_eq_div_mul, show 8 * (t + 1) = 8 + 8 * t by omega, Nat.pow_add]

theorem bOf_zero (x : Nat) : bOf x 0 = x % 256 := by
  unfold bOf; simp

theorem bOf_wshr (x k t : Nat) (hk : 8 * k < 256) : bOf (wshr (8 * k) x) t = bOf x (t + k) := by
  unfold wshr bOf
  rw [if_pos hk, Nat.div_div_eq_div_mul, ← Nat.pow_add, show 8 * k + 8 * t = 8 * (t + k) by omega]

theorem mod_hi (y t : Nat) (ht : t < 32) : y % 2^256 / 2^(8*t) % 2^8 = y / 2^(8*t) % 2^8 := by
  rw [show (2:Nat)^256 = 2^(8*t) * 2^(256 - 8*t) by rw [← Nat.pow_add]; congr 1; omega,
    Nat.mod_mul_right_div_self, Nat.mod_mod_of_dvd _ (Nat.pow_dvd_pow 2 (by omega))]

theorem bOf_wshl (x k t : Nat) (hk : 8 * k < 256) (ht : t < 32) :
    bOf (wshl (8 * k) x) t = if k ≤ t then bOf x (t - k) else 0 := by
  unfold wshl bOf W
  rw [if_pos hk, mod_hi _ _ ht]
  split
  · rename_i h
    rw [show (2:Nat)^(8*t) = 2^(8*k) * 2^(8*(t-k)) by rw [← Nat.pow_add]; congr 1; omega,
      Nat.mul_comm x, Nat.mul_div_mul_left _ _ (Nat.pow_pos (by decide))]
  · rename_i h
    rw [show (2:Nat)^(8*k) = 2^(8*t) * 2^(8*(k-t)) by rw [← Nat.pow_add]; congr 1; omega,
      ← Nat.mul_assoc, Nat.mul_comm x, Nat.mul_assoc, Nat.mul_div_cancel_left _ (Nat.pow_pos (by decide))]
    exact Nat.mod_eq_zero_of_dvd (Nat.dvd_mul_left_of_dvd (Nat.pow_dvd_pow 2 (by omega)) _)

theorem bOf_wshl' (x s k t : Nat) (hs : s = 8 * k) (hk : 8 * k < 256) (ht : t < 32) :
    bOf (wshl s x) t = if k ≤ t then bOf x (t - k) else 0 := by
  subst hs; exact bOf_wshl x k t hk ht

theorem bOf_wshr' (x s k t : Nat) (hs : s = 8 * k) (hk : 8 * k < 256) : bOf (wshr s x) t = bOf x (t + k) := by
  subst hs; exact bOf_wshr x k t hk

theorem bOf_wordN (f : Nat → Nat) (off : Nat) : ∀ n, (∀ i, i < n → f (off + i) < 256) →
    ∀ t, t < n → bOf (wordN n f off) t = f (off + (n - 1 - t)) := by
  intro n
  induction n with
  | zero => intro _ t ht; omega
  | succ n ih =>
    intro hf t ht
    rw [wordN_succ]
    have hc := hf n (by omega)
    cases t with
    | zero =>
      rw [bOf_zero, show n + 1 - 1 - 0 = n by omega]
      omega
    | succ t =>
      rw [bOf_succ, show (wordN n f off * 256 + f (off + n)) / 256 = wordN n f off by omega,
        ih (fun i hi => hf i (by omega)) t (by omega)]
      congr 2
      omega

theorem bOf_ext : ∀ n (x y : Nat), x < 2^(8*n) → y < 2^(8*n) → (∀ t, t < n → bOf x t = bOf y t) → x = y := by
  intro n
  induction n with
  | zero => intro x y hx hy _; simp at hx hy; omega
  | succ n ih =>
    intro x y hx hy h
    have h0 := h 0 (by omega)
    rw [bOf_zero, bOf_zero] at h0
    have hp : (2:Nat)^(8*(n+1)) = 2^(8*n) * 256 := by
      rw [show 8 * (n+1) = 8 * n + 8 by omega, Nat.pow_add]
    have e := ih (x / 256) (y / 256) (by rw [hp] at hx; omega) (by rw [hp] at hy; omega)
      (fun t ht => by rw [← bOf_succ, ← bOf_succ]; exact h (t+1) (by omega))
    omega

theorem and255 (a : Nat) (h : a < 256) : a &&& 255 = a := by
  rw [show (255:Nat) = 2^8 - 1 from rfl, Nat.and_two_pow_sub_one_eq_mod]; exact Nat.mod_eq_of_lt h

theorem bOf_mask (a M t : Nat) (hM : bOf M t = 255 ∨ bOf M t = 0) :
    bOf (wand a M) t = if bOf M t = 255 then bOf a t else 0 := by
  unfold wand
  rw [bOf_and]
  rcases hM with h | h
  · rw [h, if_pos (rfl : (255:Nat) = 255), and255 _ (bOf_lt _ _)]
  · rw [h, if_neg (by decide), Nat.and_zero]

/-! ### the three swaps -/

def M8a : Nat := 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00
def M8b : Nat := 0xff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff00ff
def M16a : Nat := 0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000
def M16b : Nat := 0xffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff0000ffff
def M32a : Nat := 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff00000000
def M32b : Nat := 0xffffffff00000000ffffffff00000000ffffffff00000000ffffffff
def M32c : Nat := 0xffffffff00000000
def M32d : Nat := 0xffffffff
def M64 : Nat := 0xffffffffffffffff

theorem m8a (t : Nat) (ht : t < 32) : bOf M8a t = if t % 2 = 1 then 255 else 0 := by
  revert t; unfold M8a bOf; decide +kernel
theorem m8b (t : Nat) (ht : t < 32) : bOf M8b t = if t % 2 = 0 then 255 else 0 := by
  revert t; unfold M8b bOf; decide +kernel
theorem m16a (t : Nat) (ht : t < 32) : bOf M16a t = if t / 2 % 2 = 1 then 255 else 0 := by
  revert t; unfold M16a bOf; decide +kernel
theorem m16b (t : Nat) (ht : t < 32) : bOf M16b t = if t / 2 % 2 = 0 then 255 else 0 := by
  revert t; unfold M16b bOf; decide +kernel
theorem m32a (t : Nat) (ht : t < 32) : bOf M32a t = if t / 4 % 2 = 1 then 255 else 0 := by
  revert t; unfold M32a bOf; decide +kernel
theorem m32b (t : Nat) (ht : t < 32) : bOf M32b t = if t / 4 % 2 = 0 then 255 else 0 := by
  revert t; unfold M32b bOf; decide +kernel
theorem m32c (t : Nat) (ht : t < 32) : bOf M32c t = if 4 ≤ t ∧ t < 8 then 255 else 0 := by
  revert t; unfold M32c bOf; decide +kernel
theorem m32d (t : Nat) (ht : t < 32) : bOf M32d t = if t < 4 then 255 else 0 := by
  revert t; unfold M32d bOf; decide +kernel
theorem m64 (t : Nat) (ht : t < 32) : bOf M64 t = if t < 8 then 255 else 0 := by
  revert t; unfold M64 bOf; decide +kernel

def sw8 (X : Nat) : Nat := wor (wand (wshl 8 X) M8a) (wand (wshr 8 X) M8b)
def sw16 (X : Nat) : Nat := wor (wand (wshl 16 X) M16a) (wand (wshr 16 X) M16b)
def sw32 (X : Nat) : Nat := wor (wand (wshl 32 X) M32a) (wand (wshr 32 X) M32b)
def sw32lo (X : Nat) : Nat := wor (wand (wshl 32 X) M32c) (wand (wshr 32 X) M32d)

theorem ite01 (c : Prop) [Decidable c] : (if c then (255:Nat) else 0) = 255 ∨ (if c then (255:Nat) else 0) = 0 := by
  split <;> simp

theorem bOf_sw8 (X t : Nat) (ht : t < 32) :
    bOf (sw8 X) t = bOf X (if t % 2 = 1 then t - 1 else t + 1) := by
  rw [sw8, wor]
  rw [bOf_or, bOf_mask _ _ _ (by rw [m8a t ht]; exact ite01 _), bOf_mask _ _ _ (by rw [m8b t ht]; exact ite01 _),
    m8a t ht, m8b t ht, bOf_wshl' X 8 1 t rfl (by decide) ht, bOf_wshr' X 8 1 t rfl (by decide)]
  have hc2 : t % 2 < 2 := Nat.mod_lt _ (by decide)
  have hk : t % 2 = 1 → 1 ≤ t := fun h => by omega
  generalize t % 2 = c at hc2 hk ⊢
  by_cases h : c = 1
  · have h1 : 1 ≤ t := hk h
    have h2 : ¬ c = 0 := by omega
    conv => rhs; rw [if_pos h]
    rw [if_pos h]
    rw [if_pos (rfl : (255:Nat) = 255)]
    rw [if_pos h1]
    rw [if_neg h2]
    rw [if_neg (show ¬ ((0:Nat) = 255) by decide)]
    rw [Nat.or_zero]
  · have h2 : c = 0 := by omega
    conv => rhs; rw [if_neg h]
    rw [if_neg h]
    rw [if_neg (show ¬ ((0:Nat) = 255) by decide)]
    rw [if_pos h2]
    rw [if_pos (rfl : (255:Nat) = 255)]
    rw [Nat.zero_or]

theorem bOf_sw16 (X t : Nat) (ht : t < 32) :
    bOf (sw16 X) t = bOf X (if t / 2 % 2 = 1 then t - 2 else t + 2) := by
  rw [sw16, wor]
  rw [bOf_or, bOf_mask _ _ _ (by rw [m16a t ht]; exact ite01 _), bOf_mask _ _ _ (by rw [m16b t ht]; exact ite01 _),
    m16a t ht, m16b t ht, bOf_wshl' X 16 2 t rfl (by decide) ht, bOf_wshr' X 16 2 t rfl (by decide)]
  have hc2 : t / 2 % 2 < 2 := Nat.mod_lt _ (by decide)
  have hk : t / 2 % 2 = 1 → 2 ≤ t := fun h => by omega
  generalize t / 2 % 2 = c at hc2 hk ⊢
  by_cases h : c = 1
  · have h1 : 2 ≤ t := hk h
    have h2 : ¬ c = 0 := by omega
    conv => rhs; rw [if_pos h]
    rw [if_pos h]
    rw [if_pos (rfl : (255:Nat) = 255)]
    rw [if_pos h1]
    rw [if_neg h2]
    rw [if_neg (show ¬ ((0:Nat) = 255) by decide)]
    rw [Nat.or_zero]
  · have h2 : c = 0 := by omega
    conv => rhs; rw [if_neg h]
    rw [if_neg h]
    rw [if_neg (show ¬ ((0:Nat) = 255) by decide)]
    rw [if_pos h2]
    rw [if_pos (rfl : (255:Nat) = 255)]
    rw [Nat.zero_or]

theorem bOf_sw32 (X t : Nat) (ht : t < 32) :
    bOf (sw32 X) t = bOf X (if t / 4 % 2 = 1 then t - 4 else t + 4) := by
  rw [sw32, wor]
  rw [bOf_or, bOf_mask _ _ _ (by rw [m32a t ht]; exact ite01 _), bOf_mask _ _ _ (by rw [m32b t ht]; exact ite01 _),
    m32a t ht, m32b t ht, bOf_wshl' X 32 4 t rfl (by decide) ht, bOf_wshr' X 32 4 t rfl (by decide)]
  have hc2 : t / 4 % 2 < 2 := Nat.mod_lt _ (by decide)
  have hk : t / 4 % 2 = 1 → 4 ≤ t := fun h => by omega
  generalize t / 4 % 2 = c at hc2 hk ⊢
  by_cases h : c = 1
  · have h1 : 4 ≤ t := hk h
    have h2 : ¬ c = 0 := by omega
    conv => rhs; rw [if_pos h]
    rw [if_pos h]
    rw [if_pos (rfl : (255:Nat) = 255)]
    rw [if_pos h1]
    rw [if_neg h2]
    rw [if_neg (show ¬ ((0:Nat) = 255) by decide)]
    rw [Nat.or_zero]
  · have h2 : c = 0 := by omega
    conv => rhs; rw [if_neg h]
    rw [if_neg h]
    rw [if_neg (show ¬ ((0:Nat) = 255) by decide)]
    rw [if_pos h2]
    rw [if_pos (rfl : (255:Nat) = 255)]
    rw [Nat.zero_or]

theorem bOf_sw32lo (X t : Nat) (ht : t < 32) :
    bOf (sw32lo X) t = if t < 8 then bOf X (if 4 ≤ t then t - 4 else t + 4) else 0 := by
  rw [sw32lo, wor]
  rw [bOf_or, bOf_mask _ _ _ (by rw [m32c t ht]; exact ite01 _), bOf_mask _ _ _ (by rw [m32d t ht]; exact ite01 _),
    m32c t ht, m32d t ht, bOf_wshl' X 32 4 t rfl (by decide) ht, bOf_wshr' X 32 4 t rfl (by decide)]
  by_cases h1 : t < 4
  · conv => rhs; rw [if_pos (show t < 8 by omega), if_neg (show ¬ 4 ≤ t by omega)]
    rw [if_neg (show ¬(4 ≤ t ∧ t < 8) by omega)]
    rw [if_neg (show ¬ ((0:Nat) = 255) by decide)]
    rw [if_pos h1]
    rw [if_pos (rfl : (255:Nat) = 255)]
    rw [Nat.zero_or]
  · by_cases h2 : t < 8
    · conv => rhs; rw [if_pos h2, if_pos (show 4 ≤ t by omega)]
      rw [if_pos (show 4 ≤ t ∧ t < 8 by omega)]
      rw [if_pos (rfl : (255:Nat) = 255)]
      rw [if_pos (show 4 ≤ t by omega)]
      rw [if_neg h1]
      rw [if_neg (show ¬ ((0:Nat) = 255) by decide)]
      rw [Nat.or_zero]
    · conv => rhs; rw [if_neg h2]
      rw [if_neg (show ¬(4 ≤ t ∧ t < 8) by omega)]
      rw [if_neg (show ¬ ((0:Nat) = 255) by decide)]
      rw [if_neg h1]
      rw [if_neg (show ¬ ((0:Nat) = 255) by decide)]
      rw [Nat.or_zero]

theorem rev_idx (t : Nat) (ht : t < 32) :
    (let u := (if t / 4 % 2 = 1 then t - 4 else t + 4)
     let v := (if u / 2 % 2 = 1 then u - 2 else u + 2)
     if v % 2 = 1 then v - 1 else v + 1) = 8 * (t / 8) + 7 - t % 8 := by
  revert t; decide

theorem bOf_rev (X t : Nat) (ht : t < 32) :
    bOf (sw32 (sw16 (sw8 X))) t = bOf X (8 * (t / 8) + 7 - t % 8) := by
  rw [bOf_sw32 _ _ ht, bOf_sw16 _ _ (by split <;> omega), bOf_sw8 _ _ (by split <;> split <;> omega), ← rev_idx t ht]

theorem bOf_revlo (X t : Nat) (ht : t < 32) :
    bOf (sw32lo (sw16 (sw8 X))) t = if t < 8 then bOf X (7 - t) else 0 := by
  rw [bOf_sw32lo _ _ ht]
  split
  · rename_i h8
    rw [bOf_sw16 _ _ (by split <;> omega), bOf_sw8 _ _ (by split <;> split <;> omega)]
    have := rev_idx t ht
    simp only at this
    congr 1
    revert t; decide
  · rfl

/-! ### the lanes of rho -/

theorem bOf_cdword (cd : Nat → UInt8) (a t : Nat) (ht : t < 32) : bOf (cdword cd a) t = (cd (a + (31 - t))).toNat := by
  rw [cdword_eq, bOf_wordN _ _ 32 (fun i _ => UInt8.toNat_lt _) t ht]

theorem bOf_le64 (f : Nat → Nat) (a u : Nat) (hf : ∀ x, f x < 256) (hu : u < 8) : bOf (le64 f a) u = f (a + u) := by
  unfold le64
  rw [bOf_wordN (fun t => f (a + 7 - t)) 0 8 (fun i _ => hf _) u hu]
  congr 1; omega

theorem lt_of_bytes (x : Nat) (hx : x < 2^256) (h : ∀ t, t < 32 → 8 ≤ t → bOf x t = 0) : x < 2^64 := by
  have := bOf_ext 32 x (x % 2^64) hx (by have := Nat.mod_lt x (show 0 < 2^64 by decide); omega) (by
    intro t ht
    by_cases h8 : t < 8
    · unfold bOf
      rw [show (2:Nat)^64 = 2^(8*t) * 2^(64 - 8*t) by rw [← Nat.pow_add]; congr 1; omega,
        Nat.mod_mul_right_div_self, Nat.mod_mod_of_dvd _ (Nat.pow_dvd_pow 2 (by omega))]
    · rw [h t ht (by omega)]
      unfold bOf
      rw [Nat.div_eq_of_lt (Nat.lt_of_lt_of_le (Nat.mod_lt _ (by decide)) (Nat.pow_le_pow_right (by decide) (by omega)))])
  rw [this]; exact Nat.mod_lt _ (by decide)

theorem sw_lt (X : Nat) : sw32 X < 2^256 ∧ sw16 X < 2^256 ∧ sw8 X < 2^256 ∧ sw32lo X < 2^256 := by
  have k : ∀ a b M N : Nat, M < 2^256 → N < 2^256 → wor (wand a M) (wand b N) < 2^256 := by
    intro a b M N hM hN
    unfold wor wand
    exact Nat.or_lt_two_pow (Nat.lt_of_le_of_lt Nat.and_le_right hM) (Nat.lt_of_le_of_lt Nat.and_le_right hN)
  exact ⟨k _ _ _ _ (by unfold M32a; decide) (by unfold M32b; decide), k _ _ _ _ (by unfold M16a; decide)
    (by unfold M16b; decide), k _ _ _ _ (by unfold M8a; decide) (by unfold M8b; decide),
    k _ _ _ _ (by unfold M32c; decide) (by unfold M32d; decide)⟩

theorem wshr_le (s x : Nat) : wshr s x ≤ x := by
  unfold wshr; split
  · exact Nat.div_le_self _ _
  · exact Nat.zero_le _

theorem wand_le (a b : Nat) : wand a b ≤ b := by
  unfold wand; exact Nat.and_le_right

theorem m64_lt : M64 < 2^256 := by rw [M64]; decide

/-- The calldata bytes from a, as a function. -/
def cdf (cd : Nat → UInt8) (a : Nat) : Nat → Nat := fun x => (cd (a + x)).toNat

theorem lane_rev (cd : Nat → UInt8) (a : Nat) :
    wshr 192 (sw32 (sw16 (sw8 (cdword cd a)))) = le64 (cdf cd a) 0 ∧
    wand (wshr 128 (sw32 (sw16 (sw8 (cdword cd a))))) M64 = le64 (cdf cd a) 8 ∧
    wand (wshr 64 (sw32 (sw16 (sw8 (cdword cd a))))) M64 = le64 (cdf cd a) 16 ∧
    sw32lo (sw16 (sw8 (cdword cd a))) = le64 (cdf cd a) 24 := by
  have hf : ∀ x, cdf cd a x < 256 := fun x => UInt8.toNat_lt _
  have hR := (sw_lt (sw16 (sw8 (cdword cd a)))).1
  have hL : ∀ o, le64 (cdf cd a) o < 2^256 := fun o => Nat.lt_trans (le64_lt _ _ hf) (by decide)
  have hm : ∀ t, t < 32 → bOf M64 t = 255 ∨ bOf M64 t = 0 := fun t ht => by rw [m64 t ht]; exact ite01 _
  have hl0 : ∀ o t, t < 32 → 8 ≤ t → bOf (le64 (cdf cd a) o) t = 0 := by
    intro o t _ ht
    unfold bOf
    rw [Nat.div_eq_of_lt (Nat.lt_of_lt_of_le (le64_lt _ _ hf) (Nat.pow_le_pow_right (by decide) (by omega)))]
  refine ⟨?_, ?_, ?_, ?_⟩
  · apply bOf_ext 32 _ _ (Nat.lt_of_le_of_lt (wshr_le _ _) hR) (hL 0)
    intro t ht
    rw [bOf_wshr' _ 192 24 t rfl (by decide)]
    by_cases h8 : t < 8
    · rw [bOf_rev _ _ (by omega), bOf_cdword _ _ _ (by omega), bOf_le64 _ _ _ hf h8]
      unfold cdf; congr 2; omega
    · rw [hl0 0 t ht (by omega)]
      unfold bOf
      rw [Nat.div_eq_of_lt (Nat.lt_of_lt_of_le hR (Nat.pow_le_pow_right (by decide) (by omega)))]
  · apply bOf_ext 32 _ _ (Nat.lt_of_le_of_lt (wand_le _ _) m64_lt) (hL 8)
    intro t ht
    rw [bOf_mask _ _ _ (hm t ht), m64 t ht, bOf_wshr' _ 128 16 t rfl (by decide)]
    by_cases h8 : t < 8
    · rw [if_pos (by simp [h8]), bOf_rev _ _ (by omega), bOf_cdword _ _ _ (by omega), bOf_le64 _ _ _ hf h8]
      unfold cdf; congr 2; omega
    · rw [if_neg (by simp [h8]), hl0 8 t ht (by omega)]
  · apply bOf_ext 32 _ _ (Nat.lt_of_le_of_lt (wand_le _ _) m64_lt) (hL 16)
    intro t ht
    rw [bOf_mask _ _ _ (hm t ht), m64 t ht, bOf_wshr' _ 64 8 t rfl (by decide)]
    by_cases h8 : t < 8
    · rw [if_pos (by simp [h8]), bOf_rev _ _ (by omega), bOf_cdword _ _ _ (by omega), bOf_le64 _ _ _ hf h8]
      unfold cdf; congr 2; omega
    · rw [if_neg (by simp [h8]), hl0 16 t ht (by omega)]
  · apply bOf_ext 32 _ _ (sw_lt _).2.2.2 (hL 24)
    intro t ht
    rw [bOf_revlo _ _ ht]
    by_cases h8 : t < 8
    · rw [if_pos h8, bOf_cdword _ _ _ (by omega), bOf_le64 _ _ _ hf h8]
      unfold cdf; congr 2; omega
    · rw [if_neg h8, hl0 24 t ht (by omega)]

end L6c
