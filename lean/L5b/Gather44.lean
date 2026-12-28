/- SPDX-License-Identifier: MIT
   The gather of the ML-DSA-44 stage (slab/pack44.py), in Nat arithmetic.

   For octet t, word k of the octet (row word 8t + k, at 24 + 256t + 32k) is
   read four bytes early; the top 32 bits f of each lane l, times 88, give
   the quotient q = floor(88 f / 2^32) < 88 (qL), placed at bit SLOT k of
   lane l. gath_run: the segment pushes gExpr; gExpr_eq: gExpr is the word
   whose byte 8l + j holds the quotient of lane l of word kOf j. -/
import L5b.Bytes
import L5b.Post44Defs
import MLDSA.KS.Inv.Swar

set_option autoImplicit false

namespace MLDSA.KS.L5b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

def m32 : Nat := 26959946660873538060741835960174461801791452538186943042387869433855
def pS (s : Nat) : Nat := pk (127 * 2^(32+s)) (127 * 2^(32+s)) (127 * 2^(32+s)) (127 * 2^(32+s))

/-- One gathered term: lane l of the word read at a, top half, times 88 · 2^s, bits 32+s .. 38+s. -/
def T (M : Nat → Nat) (a s : Nat) : Nat := wand (pS s) (wmul (88 * 2^s) (wand m32 (wordAt M a)))

def gAddr (t k : Nat) : Nat := 20 + 256 * t + 32 * k

def gExpr (M : Nat → Nat) (t : Nat) : Nat :=
  wadd (T M (gAddr t 7) 16) (wadd (T M (gAddr t 6) 24) (wadd (T M (gAddr t 4) 8) (wadd (T M (gAddr t 2) 0)
    (wshr 32 (wadd (T M (gAddr t 5) 16) (wadd (T M (gAddr t 3) 8) (wadd (T M (gAddr t 1) 0) (T M (gAddr t 0) 24))))))))

def gathT (t : Nat) : List Op :=
  match t with
  | 0 => gath0 | 1 => gath1 | 2 => gath2 | 3 => gath3 | 4 => gath4 | 5 => gath5 | 6 => gath6 | _ => gath7

theorem regsV_eq : regsV = m32 :: pS 0 :: pS 8 :: pS 16 :: pS 24 :: regsV.drop 5 := by decide

set_option maxRecDepth 100000 in
theorem gath_run (t : Nat) (ht : t < 8) (cd : Nat → UInt8) (M : Nat → Nat) (S : List Nat) :
    run cd (gathT t) (.running ⟨regsV ++ S, M⟩) = .running ⟨gExpr M t :: regsV ++ S, M⟩ := by
  rw [regsV_eq]
  match t, ht with
  | 0, _ => rfl
  | 1, _ => rfl
  | 2, _ => rfl
  | 3, _ => rfl
  | 4, _ => rfl
  | 5, _ => rfl
  | 6, _ => rfl
  | 7, _ => rfl

/-! The value. -/

/-- Quotient of lane l of a row word W. -/
def qL (W l : Nat) : Nat := 88 * (W / 2^(64*l+32) % 2^32) / 2^32

theorem qL_lt (W l : Nat) : qL W l < 88 := by
  unfold qL
  have : W / 2^(64*l+32) % 2^32 < 2^32 := Nat.mod_lt _ (by decide)
  omega

theorem word_early (M : Nat → Nat) (hM : ∀ x, M x < 256) (a : Nat) :
    wordAt M a % 2^224 = wordAt M (a + 4) / 2^32 := by
  rw [wordAt_eq, wordAt_eq]
  have e1 := wordN_add 4 28 M a
  have e2 := wordN_add 28 4 M (a + 4)
  have l1 := wordN_lt 4 M a (fun i _ => hM _)
  have l2 := wordN_lt 28 M (a + 4) (fun i _ => hM _)
  have l3 := wordN_lt 4 M (a + 4 + 28) (fun i _ => hM _)
  simp only [Nat.reducePow, Nat.reduceAdd] at *
  rw [e1, e2]
  omega

theorem word_lt (M : Nat → Nat) (hM : ∀ x, M x < 256) (a : Nat) : wordAt M a < 2^256 := by
  rw [wordAt_eq]; have := wordN_lt 32 M a (fun i _ => hM _); simpa using this

theorem pk_lt (a0 a1 a2 a3 : Nat) (h0 : a0 < 2^64) (h1 : a1 < 2^64) (h2 : a2 < 2^64) (h3 : a3 < 2^64) :
    pk a0 a1 a2 a3 < 2^256 := by unfold pk; omega

theorem wmul_pk (c a0 a1 a2 a3 : Nat) (h0 : c * a0 < 2^64) (h1 : c * a1 < 2^64) (h2 : c * a2 < 2^64)
    (h3 : c * a3 < 2^64) : wmul c (pk a0 a1 a2 a3) = pk (c * a0) (c * a1) (c * a2) (c * a3) := by
  unfold wmul W
  have e : c * pk a0 a1 a2 a3 = pk (c * a0) (c * a1) (c * a2) (c * a3) := by
    unfold pk; simp only [Nat.mul_add, Nat.mul_left_comm c]
  rw [e, Nat.mod_eq_of_lt (pk_lt _ _ _ _ h0 h1 h2 h3)]

theorem and_field (y k : Nat) : y &&& (127 * 2^k) = (y / 2^k % 128) * 2^k := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_and, Nat.testBit_mul_two_pow, Nat.testBit_mul_two_pow,
    show (127 : Nat) = 2^7 - 1 from rfl, Nat.testBit_two_pow_sub_one,
    show (128 : Nat) = 2^7 from rfl, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  by_cases h : k ≤ i
  · simp only [h, decide_true, Bool.true_and]
    rw [show i - k + k = i by omega]
    cases y.testBit i <;> simp
  · simp [h]

theorem wshr32_pk (b0 b1 b2 b3 : Nat) :
    wshr 32 (pk (2^32 * b0) (2^32 * b1) (2^32 * b2) (2^32 * b3)) = pk b0 b1 b2 b3 := by
  unfold wshr pk; rw [if_pos (by decide)]; omega

theorem pk_congr {a0 a1 a2 a3 b0 b1 b2 b3 : Nat} (h0 : a0 = b0) (h1 : a1 = b1) (h2 : a2 = b2) (h3 : a3 = b3) :
    pk a0 a1 a2 a3 = pk b0 b1 b2 b3 := by rw [h0, h1, h2, h3]

theorem m32_eq : m32 = pk (2^32 - 1) (2^32 - 1) (2^32 - 1) (2^32 - 1) := by decide

theorem lane_lo (X W : Nat) (hX : X % 2^224 = W / 2^32) (l : Nat) (hl : l < 4) :
    X / 2^(64*l) % 2^64 % 2^32 = W / 2^(64*l+32) % 2^32 := by
  apply Nat.eq_of_testBit_eq
  intro i
  rw [Nat.testBit_mod_two_pow, Nat.testBit_mod_two_pow, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow,
    Nat.testBit_div_two_pow]
  by_cases hi : i < 32
  · simp only [hi, decide_true, Bool.true_and, show i < 64 from by omega]
    have e : X.testBit (i + 64 * l) = (X % 2^224).testBit (i + 64 * l) := by
      rw [Nat.testBit_mod_two_pow]; simp [show i + 64 * l < 224 by omega]
    rw [e, hX, Nat.testBit_div_two_pow, show i + 64 * l + 32 = i + (64 * l + 32) by omega]
  · simp [hi]

theorem lane_q (u s : Nat) (hu : u < 2^32) : 88 * 2^s * u / 2^(32+s) % 128 = 88 * u / 2^32 := by
  rw [show 88 * 2^s * u = 88 * u * 2^s by rw [Nat.mul_assoc, Nat.mul_comm (2^s) u, ← Nat.mul_assoc],
    Nat.pow_add, Nat.mul_div_mul_right _ _ (Nat.two_pow_pos s)]
  exact Nat.mod_eq_of_lt (by omega)

set_option maxHeartbeats 4000000 in
theorem T_eq (M : Nat → Nat) (hM : ∀ x, M x < 256) (a s : Nat) (hs : s = 0 ∨ s = 8 ∨ s = 16 ∨ s = 24) :
    T M a s = pk (qL (wordAt M (a + 4)) 0 * 2^(32+s)) (qL (wordAt M (a + 4)) 1 * 2^(32+s))
      (qL (wordAt M (a + 4)) 2 * 2^(32+s)) (qL (wordAt M (a + 4)) 3 * 2^(32+s)) := by
  have hX := word_early M hM a
  have hXl := word_lt M hM a
  unfold T
  generalize wordAt M a = X at hX hXl
  generalize wordAt M (a + 4) = W at hX
  have hXpk : X = pk (X / 2^(64*0) % 2^64) (X / 2^(64*1) % 2^64) (X / 2^(64*2) % 2^64) (X / 2^(64*3) % 2^64) := by
    unfold pk; simp only [Nat.reducePow, Nat.reduceMul]; omega
  rw [m32_eq, hXpk, and_pk _ _ _ _ _ (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide))
    (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide)) (by decide)]
  simp only [show (2^32 - 1 : Nat) = 0xffffffff from rfl, and_lo]
  rw [lane_lo X W hX 0 (by decide), lane_lo X W hX 1 (by decide), lane_lo X W hX 2 (by decide),
    lane_lo X W hX 3 (by decide)]
  unfold qL
  have f0 : W / 2^(64*0+32) % 2^32 < 2^32 := Nat.mod_lt _ (by decide)
  have f1 : W / 2^(64*1+32) % 2^32 < 2^32 := Nat.mod_lt _ (by decide)
  have f2 : W / 2^(64*2+32) % 2^32 < 2^32 := Nat.mod_lt _ (by decide)
  have f3 : W / 2^(64*3+32) % 2^32 < 2^32 := Nat.mod_lt _ (by decide)
  generalize W / 2^(64*0+32) % 2^32 = u0 at f0 ⊢
  generalize W / 2^(64*1+32) % 2^32 = u1 at f1 ⊢
  generalize W / 2^(64*2+32) % 2^32 = u2 at f2 ⊢
  generalize W / 2^(64*3+32) % 2^32 = u3 at f3 ⊢
  have hm (u : Nat) (hu : u < 2^32) : 88 * 2^s * u < 2^64 := by
    rcases hs with rfl | rfl | rfl | rfl <;> omega
  rw [wmul_pk _ _ _ _ _ (hm _ f0) (hm _ f1) (hm _ f2) (hm _ f3)]
  unfold pS
  rw [and_pk _ _ _ _ _ (hm _ f0) (hm _ f1) (hm _ f2) (hm _ f3) (by rcases hs with rfl | rfl | rfl | rfl <;> decide)]
  rw [and_field, and_field, and_field, and_field, lane_q _ _ f0, lane_q _ _ f1, lane_q _ _ f2, lane_q _ _ f3]

/-- Row word k of octet t. -/
def octW (M : Nat → Nat) (t k : Nat) : Nat := wordAt M (24 + 256 * t + 32 * k)

/-- Lane l of the gathered word: quotient of lane l of word k at bit SLOT k. -/
def vLane (M : Nat → Nat) (t l : Nat) : Nat :=
  qL (octW M t 0) l * 2^24 + qL (octW M t 1) l + qL (octW M t 2) l * 2^32 + qL (octW M t 3) l * 2^8 +
  qL (octW M t 4) l * 2^40 + qL (octW M t 5) l * 2^16 + qL (octW M t 6) l * 2^56 + qL (octW M t 7) l * 2^48

set_option maxHeartbeats 4000000 in
theorem gExpr_eq (M : Nat → Nat) (hM : ∀ x, M x < 256) (t : Nat) :
    gExpr M t = pk (vLane M t 0) (vLane M t 1) (vLane M t 2) (vLane M t 3) := by
  have hw (k : Nat) : gAddr t k + 4 = 24 + 256 * t + 32 * k := by unfold gAddr; omega
  unfold gExpr
  rw [T_eq M hM _ 16 (by decide), T_eq M hM _ 24 (by decide), T_eq M hM _ 8 (by decide), T_eq M hM _ 0 (by decide),
    T_eq M hM _ 16 (by decide), T_eq M hM _ 8 (by decide), T_eq M hM _ 0 (by decide), T_eq M hM _ 24 (by decide)]
  simp only [hw]
  unfold vLane octW
  have b (k l : Nat) := qL_lt (wordAt M (24 + 256 * t + 32 * k)) l
  have := b 0 0; have := b 0 1; have := b 0 2; have := b 0 3; have := b 1 0; have := b 1 1; have := b 1 2
  have := b 1 3; have := b 2 0; have := b 2 1; have := b 2 2; have := b 2 3; have := b 3 0; have := b 3 1
  have := b 3 2; have := b 3 3; have := b 4 0; have := b 4 1; have := b 4 2; have := b 4 3; have := b 5 0
  have := b 5 1; have := b 5 2; have := b 5 3; have := b 6 0; have := b 6 1; have := b 6 2; have := b 6 3
  have := b 7 0; have := b 7 1; have := b 7 2; have := b 7 3
  generalize qL (wordAt M (24 + 256 * t + 32 * 0)) 0 = a00 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 0)) 1 = a01 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 0)) 2 = a02 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 0)) 3 = a03 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 1)) 0 = a10 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 1)) 1 = a11 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 1)) 2 = a12 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 1)) 3 = a13 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 2)) 0 = a20 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 2)) 1 = a21 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 2)) 2 = a22 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 2)) 3 = a23 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 3)) 0 = a30 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 3)) 1 = a31 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 3)) 2 = a32 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 3)) 3 = a33 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 4)) 0 = a40 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 4)) 1 = a41 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 4)) 2 = a42 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 4)) 3 = a43 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 5)) 0 = a50 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 5)) 1 = a51 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 5)) 2 = a52 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 5)) 3 = a53 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 6)) 0 = a60 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 6)) 1 = a61 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 6)) 2 = a62 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 6)) 3 = a63 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 7)) 0 = a70 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 7)) 1 = a71 at *
  generalize qL (wordAt M (24 + 256 * t + 32 * 7)) 2 = a72 at *; generalize qL (wordAt M (24 + 256 * t + 32 * 7)) 3 = a73 at *
  rw [wadd_pk _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by omega)]
  rw [wadd_pk _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by omega)]
  rw [wadd_pk _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by omega)]
  have e (x y z w : Nat) : z * 2^(32+16) + (y * 2^(32+8) + (x * 2^(32+0) + w * 2^(32+24))) =
      2^32 * (x + y * 2^8 + z * 2^16 + w * 2^24) := by omega
  rw [e, e, e, e, wshr32_pk]
  rw [wadd_pk _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by omega)]
  rw [wadd_pk _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by omega)]
  rw [wadd_pk _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by omega)]
  rw [wadd_pk _ _ _ _ _ _ _ _ (by omega) (by omega) (by omega) (by omega)]
  refine pk_congr ?_ ?_ ?_ ?_ <;> omega

end MLDSA.KS.L5b
