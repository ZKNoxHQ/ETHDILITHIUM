/- SPDX-License-Identifier: MIT
   L6e: the word arithmetic of `nttFwWire` (src/ZKNOX_mldsa_wire_ntt.sol) that the forward kernel of
   MLDSA.KS.Fwd does not have.

   * `t1w_eq`: `and(mul(shr(216, calldataload(at)), T1MUL), T1MASK)` puts the four 10-bit fields of the
     group of 5 bytes at `at` (least significant field first), times 2^13, in the four 64-bit lanes.
   * `xr_eq`: XOR with X13 complements the 27-bit lanes 0 and 2.
   * `wmul_exact`: MUL of a word of four integer lanes by a constant K keeps, modulo 2^256, the integer
     Σ_l y_l · ((2^(64 l) K) mod 2^256), when that integer is in [0, 2^256).
   * `pkv`: words of 32-bit slots; OR of words with disjoint slots, SHL by a multiple of 32.

   No bit-blasting: the masks are split into ranges of bits (`land_split` of Wire/Swar.lean and its XOR
   and OR analogues below), and the rest is linear arithmetic (`omega`). -/
import MLDSA.KS.Wire.Base
import MLDSA.KS.Fwd.Abs

set_option autoImplicit false

namespace L6e
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv MLDSA.KS.Wire

/-! ## Calldata words -/

theorem cdword_lt' (cd : Nat → UInt8) (a : Nat) : cdword cd a < 2^256 := by
  unfold cdword
  rw [wordAt_eq]
  have h : ∀ (k : Nat) (f : Nat → Nat) (off : Nat), (∀ x, f x < 256) → wordN k f off < 256 ^ k := by
    intro k
    induction k with
    | zero => intro f off _; simp [wordN]
    | succ k ih =>
      intro f off hf
      rw [wordN_add]
      have h1 := ih f off hf
      have h2 : wordN 1 f (off + k) < 256 := by
        simp only [wordN, show List.range 1 = [0] from rfl, List.foldl, Nat.zero_mul, Nat.zero_add,
          Nat.add_zero]
        exact hf _
      rw [Nat.pow_succ]
      have : wordN k f off * 256 + wordN 1 f (off + k) < 256 ^ k * 256 := by
        have := Nat.mul_le_mul_right 256 (show wordN k f off + 1 ≤ 256 ^ k by omega)
        rw [Nat.add_mul] at this
        omega
      exact this
  have := h 32 (fun x => (cd x).toNat) a (fun x => (cd x).toNat_lt)
  exact Nat.lt_of_lt_of_le this (by decide)

/-! ## The ten-bit fields of t1 -/

def T1MUL : Nat := 0x80000000000002000000000000080000000000002000
def T1MASK : Nat := 0x7fe00000000000007fe00000000000007fe00000000000007fe000

/-- Field i of ten bits of a group (least significant first). -/
def fld (x i : Nat) : Nat := x / 2 ^ (10 * i) % 2 ^ 10

theorem t1mul_eq : T1MUL = 2^13 + 2^67 + 2^121 + 2^175 := by decide

theorem t1mask_split : T1MASK = 2^64 * (2^64 * (2^64 * (2^13 * (2^10 - 1)) + 2^13 * (2^10 - 1)) +
    2^13 * (2^10 - 1)) + 2^13 * (2^10 - 1) := by decide

theorem land_t1mask (y : Nat) : y &&& T1MASK =
    2^64 * (2^64 * (2^64 * (2^13 * (y / 2^64 / 2^64 / 2^64 / 2^13 % 2^10)) +
      2^13 * (y / 2^64 / 2^64 / 2^13 % 2^10)) + 2^13 * (y / 2^64 / 2^13 % 2^10)) +
      2^13 * (y / 2^13 % 2^10) := by
  rw [t1mask_split, land_split _ _ _ 64 (by decide), land_split _ _ _ 64 (by decide),
    land_split _ _ _ 64 (by decide), land_range, land_range, land_range, land_range]

theorem fld_ext (lo hi c : Nat) (h : lo < 2^c) : (lo + 2^c * hi) / 2^c % 2^10 = hi % 2^10 := by
  rw [Nat.add_mul_div_left _ _ (Nat.two_pow_pos c), Nat.div_eq_of_lt h, Nat.zero_add]

theorem fld_ext2 (lo f R c : Nat) (h : lo < 2^c) (hf : f < 2^10) :
    (lo + 2^c * (f + 2^10 * R)) / 2^c % 2^10 = f := by
  rw [fld_ext _ _ _ h, Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt hf]

theorem t1w_lane (f0 f1 f2 f3 : Nat) (b0 : f0 < 2^10) (b1 : f1 < 2^10) (b2 : f2 < 2^10) (b3 : f3 < 2^10) :
    (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) * (2^13 + 2^67 + 2^121 + 2^175) / 2^13 % 2^10 = f0 ∧
    (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) * (2^13 + 2^67 + 2^121 + 2^175) / 2^64 / 2^13 % 2^10 = f1 ∧
    (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) * (2^13 + 2^67 + 2^121 + 2^175) / 2^64 / 2^64 / 2^13 % 2^10 = f2 ∧
    (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) * (2^13 + 2^67 + 2^121 + 2^175) / 2^64 / 2^64 / 2^64 / 2^13 % 2^10 = f3 := by
  refine ⟨?_, ?_, ?_, ?_⟩
  · have e : (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) * (2^13 + 2^67 + 2^121 + 2^175) = 0 + 2^13 * (f0 + 2^10 * (f1 + 2^10 * f2 + 2^20 * f3 + 2^44 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) + 2^98 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) +
        2^152 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3))) := by omega
    rw [e]
    exact fld_ext2 _ _ _ _ (Nat.two_pow_pos 13) b0
  · have e : (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) * (2^13 + 2^67 + 2^121 + 2^175) = (2^13 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) + 2^67 * f0) + 2^77 * (f1 + 2^10 * (f2 + 2^10 * f3 + 2^34 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) +
        2^88 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3))) := by omega
    rw [Nat.div_div_eq_div_mul, show 2^64 * 2^13 = 2^77 by rw [← Nat.pow_add], e]
    exact fld_ext2 _ _ _ _ (by omega) b1
  · have e : (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) * (2^13 + 2^67 + 2^121 + 2^175) = (2^13 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) + 2^67 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) + 2^121 * (f0 + 2^10 * f1)) + 2^141 * (f2 + 2^10 * (f3 +
        2^24 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3))) := by omega
    rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul, show 2^64 * 2^64 * 2^13 = 2^141 by
      rw [← Nat.pow_add, ← Nat.pow_add], e]
    exact fld_ext2 _ _ _ _ (by omega) b2
  · have e : (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) * (2^13 + 2^67 + 2^121 + 2^175) = (2^13 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) + 2^67 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) + 2^121 * (f0 + 2^10 * f1 + 2^20 * f2 + 2^30 * f3) + 2^175 * (f0 + 2^10 * f1 + 2^20 * f2)) +
        2^205 * (f3 + 2^10 * 0) := by omega
    rw [Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul, Nat.div_div_eq_div_mul,
      show 2^64 * 2^64 * 2^64 * 2^13 = 2^205 by rw [← Nat.pow_add, ← Nat.pow_add, ← Nat.pow_add], e]
    exact fld_ext2 _ _ _ _ (by omega) b3

theorem wand_eq' (a b : Nat) : wand a b = a &&& b := rfl

theorem t1w_fields (x : Nat) (hx : x < 2^40) :
    wand (wmul x T1MUL) T1MASK =
      pk (8192 * fld x 0) (8192 * fld x 1) (8192 * fld x 2) (8192 * fld x 3) := by
  have hm : wmul x T1MUL = x * (2^13 + 2^67 + 2^121 + 2^175) := by
    unfold wmul W
    rw [t1mul_eq]
    apply Nat.mod_eq_of_lt
    have : x * (2^13 + 2^67 + 2^121 + 2^175) < 2^40 * (2^13 + 2^67 + 2^121 + 2^175) :=
      Nat.mul_lt_mul_of_pos_right hx (by decide)
    exact Nat.lt_of_lt_of_le this (by decide)
  have d : x = fld x 0 + 2^10 * fld x 1 + 2^20 * fld x 2 + 2^30 * fld x 3 := by
    simp only [fld, Nat.mul_zero, Nat.pow_zero, Nat.div_one, Nat.mul_one, Nat.reduceMul]
    omega
  have b0 : fld x 0 < 2^10 := Nat.mod_lt _ (by decide)
  have b1 : fld x 1 < 2^10 := Nat.mod_lt _ (by decide)
  have b2 : fld x 2 < 2^10 := Nat.mod_lt _ (by decide)
  have b3 : fld x 3 < 2^10 := Nat.mod_lt _ (by decide)
  rw [wand_eq', hm, land_t1mask]
  generalize fld x 0 = f0 at *
  generalize fld x 1 = f1 at *
  generalize fld x 2 = f2 at *
  generalize fld x 3 = f3 at *
  subst d
  obtain ⟨h0, h1, h2, h3⟩ := t1w_lane f0 f1 f2 f3 b0 b1 b2 b3
  rw [h0, h1, h2, h3]
  unfold pk
  omega

/-! ## XOR with the 27-bit lanes 0 and 2 -/

theorem lxor_split (x A B i : Nat) (hA : A < 2^i) :
    x ^^^ (2^i * B + A) = 2^i * (x / 2^i ^^^ B) + (x % 2^i ^^^ A) := by
  have hxA : x % 2^i ^^^ A < 2^i := Nat.xor_lt_two_pow (Nat.mod_lt _ (Nat.two_pow_pos i)) hA
  apply Nat.eq_of_testBit_eq
  intro j
  rw [Nat.testBit_xor, Nat.testBit_two_pow_mul_add _ hA, Nat.testBit_two_pow_mul_add _ hxA]
  by_cases hj : j < i
  · rw [if_pos hj, if_pos hj, Nat.testBit_xor, Nat.testBit_mod_two_pow]
    simp [hj]
  · rw [if_neg hj, if_neg hj, Nat.testBit_xor, Nat.testBit_div_two_pow, Nat.sub_add_cancel (by omega)]

theorem xor_ones (n : Nat) : ∀ x, x < 2^n → x ^^^ (2^n - 1) = 2^n - 1 - x := by
  induction n with
  | zero => intro x hx; simp at hx; subst hx; rfl
  | succ n ih =>
    intro x hx
    have hp : 2^(n+1) = 2 * 2^n := by rw [Nat.pow_succ, Nat.mul_comm]
    generalize hy : x ^^^ (2^(n+1) - 1) = y
    have h1 : y / 2 = x / 2 ^^^ (2^n - 1) := by
      rw [← hy, Nat.xor_div_two]
      congr 1
      omega
    have h2 : y % 2 = (x % 2) ^^^ 1 := by
      have e := Nat.xor_mod_two_pow (a := x) (b := 2^(n+1) - 1) (n := 1)
      rw [hy] at e
      simp only [Nat.pow_one] at e
      rw [e]
      congr 1
      omega
    rw [ih (x / 2) (by omega)] at h1
    have hx2 : x % 2 = 0 ∨ x % 2 = 1 := by omega
    have h3 : (x % 2) ^^^ 1 = 1 - x % 2 := by rcases hx2 with h | h <;> rw [h] <;> rfl
    rw [h3] at h2
    omega

def X13 : Nat := 0x00000000000000000000000007ffffff00000000000000000000000007ffffff

theorem x13_split : X13 = 2^128 * (2^64 * 0 + (2^27 - 1)) + (2^64 * 0 + (2^27 - 1)) := by decide

theorem xr_eq (w0 w1 w2 w3 : Nat) (h0 : w0 < 2^27) (h1 : w1 < 2^64) (h2 : w2 < 2^27) (h3 : w3 < 2^64) :
    wxor (pk w0 w1 w2 w3) X13 = pk (2^27 - 1 - w0) w1 (2^27 - 1 - w2) w3 := by
  unfold wxor
  rw [x13_split, lxor_split _ _ _ 128 (by decide)]
  have ea : pk w0 w1 w2 w3 / 2^128 = 2^64 * w3 + w2 := by unfold pk; omega
  have eb : pk w0 w1 w2 w3 % 2^128 = 2^64 * w1 + w0 := by unfold pk; omega
  rw [ea, eb, lxor_split _ _ _ 64 (by decide), lxor_split _ _ _ 64 (by decide)]
  have e1 : (2^64 * w3 + w2) / 2^64 = w3 := by omega
  have e2 : (2^64 * w3 + w2) % 2^64 = w2 := by omega
  have e3 : (2^64 * w1 + w0) / 2^64 = w1 := by omega
  have e4 : (2^64 * w1 + w0) % 2^64 = w0 := by omega
  rw [e1, e2, e3, e4, Nat.xor_zero, Nat.xor_zero, xor_ones 27 w0 h0, xor_ones 27 w2 h2]
  unfold pk
  omega

/-! ## MUL by a constant of four 64-bit digits, then MOD -/

/-- (2^(64 l) K) mod 2^256: the weight of lane l in the product by K modulo 2^256. -/
def cpw (K l : Nat) : Nat := 2 ^ (64 * l) * K % 2^256

theorem emod_mul_cong (a b M : Int) (c : Int) (h : b % M = c % M) : (a * b) % M = (a * c) % M := by
  rw [Int.mul_emod, h, ← Int.mul_emod]

theorem emod_add_cong (a b c d M : Int) (h1 : a % M = c % M) (h2 : b % M = d % M) :
    (a + b) % M = (c + d) % M := by
  rw [Int.add_emod, h1, h2, ← Int.add_emod]

theorem cpw_cong (K l : Nat) : ((2 ^ (64 * l) * K : Nat) : Int) % 2^256 = ((cpw K l : Nat) : Int) % 2^256 := by
  unfold cpw
  have e : ((2^256 : Nat) : Int) = 2^256 := by norm_cast
  rw [Int.natCast_emod, e, Int.emod_emod]

theorem wmul_exact (Wd K : Nat) (y0 y1 y2 y3 : Int)
    (hW : (Wd : Int) = y0 + 2^64 * y1 + 2^128 * y2 + 2^192 * y3)
    (P : Int) (hP : P = y0 * (cpw K 0 : Int) + y1 * (cpw K 1 : Int) + y2 * (cpw K 2 : Int) + y3 * (cpw K 3 : Int))
    (h0 : 0 ≤ P) (h1 : P < 2^256) : ((wmul Wd K : Nat) : Int) = P := by
  have e : ((2^256 : Nat) : Int) = 2^256 := by norm_cast
  have c0 := cpw_cong K 0
  have c1 := cpw_cong K 1
  have c2 := cpw_cong K 2
  have c3 := cpw_cong K 3
  simp only [Nat.mul_zero, Nat.pow_zero, Nat.one_mul] at c0
  have q1 : ((2 ^ (64 * 1) * K : Nat) : Int) = 2^64 * (K : Int) := by norm_cast
  have q2 : ((2 ^ (64 * 2) * K : Nat) : Int) = 2^128 * (K : Int) := by norm_cast
  have q3 : ((2 ^ (64 * 3) * K : Nat) : Int) = 2^192 * (K : Int) := by norm_cast
  rw [q1] at c1; rw [q2] at c2; rw [q3] at c3
  unfold wmul W
  rw [Int.natCast_emod, Int.natCast_mul, hW, e]
  have hsplit : (y0 + 2^64 * y1 + 2^128 * y2 + 2^192 * y3) * (K : Int) =
      y0 * (K : Int) + y1 * (2^64 * (K : Int)) + y2 * (2^128 * (K : Int)) + y3 * (2^192 * (K : Int)) := by
    simp only [Int.add_mul]
    rw [Int.mul_assoc (2^64) y1, Int.mul_comm (2^64) (y1 * (K : Int)), Int.mul_assoc y1,
      Int.mul_comm (K : Int) (2^64),
      Int.mul_assoc (2^128) y2, Int.mul_comm (2^128) (y2 * (K : Int)), Int.mul_assoc y2,
      Int.mul_comm (K : Int) (2^128),
      Int.mul_assoc (2^192) y3, Int.mul_comm (2^192) (y3 * (K : Int)), Int.mul_assoc y3,
      Int.mul_comm (K : Int) (2^192)]
  rw [hsplit]
  have hc : (y0 * (K : Int) + y1 * (2^64 * (K : Int)) + y2 * (2^128 * (K : Int)) + y3 * (2^192 * (K : Int))) % 2^256 =
      P % 2^256 := by
    rw [hP]
    exact emod_add_cong _ _ _ _ _ (emod_add_cong _ _ _ _ _ (emod_add_cong _ _ _ _ _
      (emod_mul_cong _ _ _ _ c0) (emod_mul_cong _ _ _ _ c1)) (emod_mul_cong _ _ _ _ c2))
      (emod_mul_cong _ _ _ _ c3)
  rw [hc]
  exact Int.emod_eq_of_lt h0 h1

/-! ## Words of 32-bit slots -/

/-- Slot j at bits 32 j. -/
def pkv : List Nat → Nat
  | [] => 0
  | v :: L => v + 2^32 * pkv L

theorem lor_slot (a b c d : Nat) (ha : a < 2^32) (hc : c < 2^32) :
    (a + 2^32 * b) ||| (c + 2^32 * d) = (a ||| c) + 2^32 * (b ||| d) := by
  have hac : a ||| c < 2^32 := Nat.or_lt_two_pow ha hc
  rw [Nat.add_comm a, Nat.add_comm c, Nat.add_comm (a ||| c)]
  apply Nat.eq_of_testBit_eq
  intro j
  rw [Nat.testBit_or, Nat.testBit_two_pow_mul_add _ ha, Nat.testBit_two_pow_mul_add _ hc,
    Nat.testBit_two_pow_mul_add _ hac]
  by_cases hj : j < 32
  · rw [if_pos hj, if_pos hj, if_pos hj, Nat.testBit_or]
  · rw [if_neg hj, if_neg hj, if_neg hj, Nat.testBit_or]

theorem pkv_lt : ∀ (L : List Nat), (∀ v ∈ L, v < 2^32) → pkv L < 2 ^ (32 * L.length)
  | [], _ => by simp [pkv]
  | v :: L, h => by
    have hv := h v List.mem_cons_self
    have hL := pkv_lt L (fun w hw => h w (List.mem_cons_of_mem _ hw))
    simp only [pkv, List.length_cons]
    rw [Nat.mul_succ, Nat.pow_add, Nat.mul_comm (2 ^ (32 * L.length))]
    have : 2^32 * pkv L + 2^32 ≤ 2^32 * 2 ^ (32 * L.length) := by
      rw [← Nat.mul_succ]; exact Nat.mul_le_mul_left _ hL
    omega

/-- Merge of two slot lists where no slot is taken twice (a zero slot is free). -/
def mergeZ : List Nat → List Nat → List Nat
  | [], L => L
  | L, [] => L
  | a :: L, b :: M => (a + b) :: mergeZ L M

theorem pkv_or : ∀ (L M : List Nat), (∀ v ∈ L, v < 2^32) → (∀ v ∈ M, v < 2^32) →
    (∀ i, L.getD i 0 = 0 ∨ M.getD i 0 = 0) → pkv L ||| pkv M = pkv (mergeZ L M)
  | [], M, _, _, _ => by simp [pkv, mergeZ]
  | a :: L, [], _, _, _ => by simp [pkv, mergeZ]
  | a :: L, b :: M, hL, hM, hz => by
    have ha := hL a List.mem_cons_self
    have hb := hM b List.mem_cons_self
    simp only [pkv, mergeZ]
    rw [lor_slot _ _ _ _ ha hb,
      pkv_or L M (fun w hw => hL w (List.mem_cons_of_mem _ hw)) (fun w hw => hM w (List.mem_cons_of_mem _ hw))
        (fun i => hz (i + 1))]
    have h0 := hz 0
    simp only [List.getD_cons_zero] at h0
    congr 1
    rcases h0 with h | h <;> rw [h] <;> simp

theorem pkv_shift (L : List Nat) : ∀ k, pkv (List.replicate k 0 ++ L) = 2 ^ (32 * k) * pkv L
  | 0 => by simp
  | k + 1 => by
    show pkv (0 :: (List.replicate k 0 ++ L)) = 2 ^ (32 * (k + 1)) * pkv L
    have e : pkv (0 :: (List.replicate k 0 ++ L)) = 0 + 2^32 * pkv (List.replicate k 0 ++ L) := rfl
    rw [e, Nat.zero_add, pkv_shift L k, ← Nat.mul_assoc, ← Nat.pow_add, show 32 + 32 * k = 32 * (k + 1) by omega]

theorem wshl_pkv (L : List Nat) (k : Nat) (hL : ∀ v ∈ L, v < 2^32) (hk : k + L.length ≤ 8) (hk8 : k < 8) :
    wshl (32 * k) (pkv L) = pkv (List.replicate k 0 ++ L) := by
  rw [pkv_shift]
  have hb := pkv_lt L hL
  unfold wshl W
  rw [if_pos (by omega), Nat.mul_comm]
  apply Nat.mod_eq_of_lt
  have : 2 ^ (32 * k) * pkv L < 2 ^ (32 * k) * 2 ^ (32 * L.length) :=
    Nat.mul_lt_mul_of_pos_left hb (Nat.two_pow_pos _)
  rw [← Nat.pow_add] at this
  exact Nat.lt_of_lt_of_le this (Nat.pow_le_pow_right (by decide) (by omega))

theorem pkv_one (v : Nat) : pkv [v] = v := by simp [pkv]

end L6e
