/- SPDX-License-Identifier: MIT
   L22c: 64-bit lane algebra on EVM words (`L4`, `ln`) and the byte packing of `writePhaseHint44`:
   `packW_byte` -- the six top bytes of the packed word are the bytes of `packN 6` of bits 1..6 of the
   eight lanes (four of A, four of B). The packing multiplies masked words by sums of powers of two; the
   shifted copies are disjoint below 2^256 (`dA`..`dB2`, checked by the kernel), so the product is an OR. -/
import MLDSA.KS.Arith
import MLDSA.Codec
set_option autoImplicit false

namespace L22c
open MLDSA MLDSA.KS

theorem add_eq_or (a b : Nat) (h : a &&& b = 0) : a + b = a ||| b := by
  induction a using Nat.strongRecOn generalizing b with
  | ind a ih =>
    rcases Nat.eq_zero_or_pos a with h0 | h0
    · subst h0; simp
    · have h2 : a / 2 &&& b / 2 = 0 := by rw [← Nat.and_div_two, h]
      have ih' := ih (a / 2) (Nat.div_lt_self h0 (by decide)) (b / 2) h2
      have hm : ¬ (a % 2 = 1 ∧ b % 2 = 1) := by
        intro hh; have := (Nat.and_mod_two_eq_one (a := a) (b := b)).2 hh; rw [h] at this; simp at this
      have ho : (a ||| b) % 2 = a % 2 + b % 2 := by
        by_cases hx : (a ||| b) % 2 = 1
        · have := (Nat.or_mod_two_eq_one (a := a) (b := b)).1 hx; omega
        · have : ¬ (a % 2 = 1 ∨ b % 2 = 1) := fun hh => hx ((Nat.or_mod_two_eq_one).2 hh)
          omega
      have hd : (a ||| b) / 2 = a / 2 ||| b / 2 := Nat.or_div_two
      have e := Nat.mod_add_div (a ||| b) 2
      omega

/-- Lanes of a word. -/
def ln (w l : Nat) : Nat := w / 2 ^ (64 * l) % 2 ^ 64

/-- Four 64-bit lanes. -/
def L4 (a b c d : Nat) : Nat := a + 2 ^ 64 * (b + 2 ^ 64 * (c + 2 ^ 64 * d))

theorem testBit_L4 (a b c d : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64) (n : Nat) :
    (L4 a b c d).testBit n = if n < 64 then a.testBit n else if n < 128 then b.testBit (n - 64)
      else if n < 192 then c.testBit (n - 128) else d.testBit (n - 192) := by
  unfold L4
  rw [Nat.add_comm, Nat.testBit_two_pow_mul_add _ ha]
  by_cases h1 : n < 64
  · simp [h1]
  rw [if_neg h1, if_neg h1, Nat.add_comm, Nat.testBit_two_pow_mul_add _ hb]
  by_cases h2 : n - 64 < 64
  · rw [if_pos h2, if_pos (by omega)]
  rw [if_neg h2, if_neg (by omega), Nat.add_comm, Nat.testBit_two_pow_mul_add _ hc]
  by_cases h3 : n - 64 - 64 < 64
  · rw [if_pos h3, if_pos (by omega)]; congr 1
  · rw [if_neg h3, if_neg (by omega), show n - 64 - 64 - 64 = n - 192 by omega]

theorem L4_lt (a b c d : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64) (hd : d < 2 ^ 64) :
    L4 a b c d < 2 ^ 256 := by unfold L4; omega

theorem L4_ln (x : Nat) (hx : x < 2 ^ 256) : x = L4 (ln x 0) (ln x 1) (ln x 2) (ln x 3) := by
  unfold L4 ln; simp only [Nat.mul_zero, Nat.pow_zero, Nat.div_one, Nat.mul_one]
  omega

theorem ln_L4 (a b c d : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64) (hd : d < 2 ^ 64) :
    ln (L4 a b c d) 0 = a ∧ ln (L4 a b c d) 1 = b ∧ ln (L4 a b c d) 2 = c ∧ ln (L4 a b c d) 3 = d := by
  unfold L4 ln; simp only [Nat.mul_zero, Nat.pow_zero, Nat.div_one, Nat.mul_one]
  omega

theorem and_L4 (a b c d a' b' c' d' : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64)
    (ha' : a' < 2 ^ 64) (hb' : b' < 2 ^ 64) (hc' : c' < 2 ^ 64) :
    wand (L4 a b c d) (L4 a' b' c' d') = L4 (a &&& a') (b &&& b') (c &&& c') (d &&& d') := by
  unfold wand
  apply Nat.eq_of_testBit_eq; intro n
  rw [Nat.testBit_and, testBit_L4 _ _ _ _ ha hb hc, testBit_L4 _ _ _ _ ha' hb' hc',
    testBit_L4 _ _ _ _ (Nat.and_lt_two_pow _ ha') (Nat.and_lt_two_pow _ hb') (Nat.and_lt_two_pow _ hc')]
  split <;> (try split) <;> (try split) <;> simp

theorem or_L4 (a b c d a' b' c' d' : Nat) (ha : a < 2 ^ 64) (hb : b < 2 ^ 64) (hc : c < 2 ^ 64)
    (ha' : a' < 2 ^ 64) (hb' : b' < 2 ^ 64) (hc' : c' < 2 ^ 64) :
    wor (L4 a b c d) (L4 a' b' c' d') = L4 (a ||| a') (b ||| b') (c ||| c') (d ||| d') := by
  unfold wor
  apply Nat.eq_of_testBit_eq; intro n
  rw [Nat.testBit_or, testBit_L4 _ _ _ _ ha hb hc, testBit_L4 _ _ _ _ ha' hb' hc',
    testBit_L4 _ _ _ _ (Nat.or_lt_two_pow ha ha') (Nat.or_lt_two_pow hb hb') (Nat.or_lt_two_pow hc hc')]
  split <;> (try split) <;> (try split) <;> simp

theorem add_L4 (a b c d a' b' c' d' : Nat) (ha : a + a' < 2 ^ 64) (hb : b + b' < 2 ^ 64) (hc : c + c' < 2 ^ 64)
    (hd : d + d' < 2 ^ 64) :
    wadd (L4 a b c d) (L4 a' b' c' d') = L4 (a + a') (b + b') (c + c') (d + d') := by
  unfold wadd W L4
  rw [Nat.mod_eq_of_lt (by omega)]; omega

theorem mul_L4 (a b c d k : Nat) (ha : a * k < 2 ^ 64) (hb : b * k < 2 ^ 64) (hc : c * k < 2 ^ 64)
    (hd : d * k < 2 ^ 64) :
    wmul (L4 a b c d) k = L4 (a * k) (b * k) (c * k) (d * k) := by
  have e : L4 a b c d * k = L4 (a * k) (b * k) (c * k) (d * k) := by
    unfold L4; simp only [Nat.add_mul, Nat.mul_assoc]
  unfold wmul W; rw [e, Nat.mod_eq_of_lt (L4_lt _ _ _ _ ha hb hc hd)]

theorem shr32_L4 (a b c d : Nat) :
    wshr 32 (L4 a b c d) = L4 (a / 2 ^ 32 + b % 2 ^ 32 * 2 ^ 32) (b / 2 ^ 32 + c % 2 ^ 32 * 2 ^ 32)
      (c / 2 ^ 32 + d % 2 ^ 32 * 2 ^ 32) (d / 2 ^ 32) := by
  unfold wshr L4; rw [if_pos (by decide)]; omega

theorem shr14_L4 (a b c d : Nat) :
    wshr 14 (L4 a b c d) = L4 (a / 2 ^ 14 + b % 2 ^ 14 * 2 ^ 50) (b / 2 ^ 14 + c % 2 ^ 14 * 2 ^ 50)
      (c / 2 ^ 14 + d % 2 ^ 14 * 2 ^ 50) (d / 2 ^ 14) := by
  unfold wshr L4; rw [if_pos (by decide)]; omega


/-- Sum of shifted copies of X. -/
def sumSh (X : Nat) : List Nat → Nat
  | [] => 0
  | t :: ts => X * 2 ^ t + sumSh X ts

theorem mul_sumSh (X : Nat) (ks : List Nat) : X * sumSh 1 ks = sumSh X ks := by
  induction ks with
  | nil => simp [sumSh]
  | cons t ts ih => simp only [sumSh, Nat.mul_add, Nat.one_mul, ih]

/-- The shift predicate. -/
def shp (X n t : Nat) : Bool := decide (t ≤ n) && X.testBit (n - t)

theorem len_filter_mono (l : List Nat) (p q : Nat → Bool) (h : ∀ t, p t = true → q t = true) :
    (l.filter p).length ≤ (l.filter q).length := by
  induction l with
  | nil => simp
  | cons t ts ih =>
    simp only [List.filter_cons]
    by_cases hp : p t = true
    · rw [if_pos hp, if_pos (h t hp)]; simp only [List.length_cons]; omega
    · rw [if_neg hp]; split
      · simp only [List.length_cons]; omega
      · exact ih

/-- Sum of the shifted copies, each cut to 256 bits. -/
def sumT (X : Nat) : List Nat → Nat
  | [] => 0
  | t :: ts => X * 2 ^ t % 2 ^ 256 + sumT X ts

theorem sumSh_mod (X : Nat) (ks : List Nat) : sumSh X ks % 2 ^ 256 = sumT X ks % 2 ^ 256 := by
  induction ks with
  | nil => rfl
  | cons t ts ih => simp only [sumSh, sumT]; rw [Nat.add_mod, ih, ← Nat.add_mod, Nat.add_mod (X * 2 ^ t % 2 ^ 256), Nat.mod_mod, ← Nat.add_mod]

theorem testBit_sumT (X : Nat) (ks : List Nat) (hd : ∀ n, n < 256 → (ks.filter (shp X n)).length ≤ 1) (n : Nat) :
    (sumT X ks).testBit n = (decide (n < 256) && ks.any (shp X n)) := by
  induction ks generalizing n with
  | nil => simp [sumT]
  | cons t ts ih =>
    have hd' : ∀ n, n < 256 → (ts.filter (shp X n)).length ≤ 1 := by
      intro n hn; have := hd n hn; simp only [List.filter_cons] at this
      split at this
      · simp only [List.length_cons] at this; omega
      · exact this
    have hdis : X * 2 ^ t % 2 ^ 256 &&& sumT X ts = 0 := by
      apply Nat.eq_of_testBit_eq; intro m
      rw [Nat.testBit_and, Nat.testBit_mod_two_pow, Nat.testBit_mul_two_pow, ih hd' m, Nat.zero_testBit]
      by_cases hm256 : m < 256
      · simp only [decide_eq_true hm256, Bool.true_and]
        cases h1 : (decide (t ≤ m) && X.testBit (m - t))
        · simp
        · cases h2 : ts.any (shp X m)
          · simp
          · exfalso
            obtain ⟨u, hu, hpu⟩ := List.any_eq_true.1 h2
            have hm := hd m hm256
            have hpt : shp X m t = true := h1
            simp only [List.filter_cons, hpt, if_true, List.length_cons] at hm
            have : 0 < (ts.filter (shp X m)).length :=
              List.length_pos_of_mem (List.mem_filter.2 ⟨hu, hpu⟩)
            omega
      · simp [hm256]
    simp only [sumT]
    rw [add_eq_or _ _ hdis, Nat.testBit_or, Nat.testBit_mod_two_pow, Nat.testBit_mul_two_pow, ih hd' n, List.any_cons]
    unfold shp
    cases decide (n < 256) <;> simp

theorem shp_and (A M n t : Nat) : shp (A &&& M) n t = (shp M n t && A.testBit (n - t)) := by
  unfold shp; rw [Nat.testBit_and]; cases decide (t ≤ n) <;> cases A.testBit (n - t) <;> simp

/-- Positions read in A for output bit n. -/
def posL (M : Nat) (ks : List Nat) (n : Nat) : List Nat := (ks.filter (shp M n)).map (n - ·)

theorem any_posL (A M : Nat) (ks : List Nat) (n : Nat) :
    ks.any (shp (A &&& M) n) = (posL M ks n).any A.testBit := by
  unfold posL
  induction ks with
  | nil => rfl
  | cons t ts ih =>
    rw [List.any_cons, ih, List.filter_cons, shp_and]
    cases shp M n t <;> simp

theorem disj_of_mask (A M : Nat) (ks : List Nat)
    (hdec : ∀ n, n < 256 → (ks.filter (shp M n)).length ≤ 1) :
    ∀ n, n < 256 → (ks.filter (shp (A &&& M) n)).length ≤ 1 := by
  intro n hn
  refine Nat.le_trans (len_filter_mono _ _ (shp M n) ?_) (hdec n hn)
  intro t h; rw [shp_and] at h; simp only [Bool.and_eq_true] at h; exact h.1

theorem testBit_wmul_mask (A M : Nat) (ks : List Nat)
    (hdec : ∀ n, n < 256 → (ks.filter (shp M n)).length ≤ 1) (n : Nat) :
    (wmul (A &&& M) (sumSh 1 ks)).testBit n = (decide (n < 256) && (posL M ks n).any A.testBit) := by
  unfold wmul W
  rw [mul_sumSh, sumSh_mod, Nat.testBit_mod_two_pow, testBit_sumT _ _ (disj_of_mask A M ks hdec), any_posL]
  cases decide (n < 256) <;> simp

/-! ## The packing constants of `writePhaseHint44`. -/
def MA : Nat := 0x7e000000000000001e0000000000000006000000000000007e
def MB : Nat := 0x6000000000000000780000000000000000
def kA : List Nat := [41, 115, 189, 247]
def kB : List Nat := [99, 173]
def kA2 : List Nat := [17, 91, 165, 223]
def kB2 : List Nat := [75, 149]
def TOP : Nat := 0xffffffffffff0000000000000000000000000000000000000000000000000000

theorem kA_eq : sumSh 1 kA = 0x80000000000000200000000000000000080000000000000000020000000000 := by decide
theorem kB_eq : sumSh 1 kB = 0x20000000000000000008000000000000000000000000 := by decide
theorem kA2_eq : sumSh 1 kA2 = 0x80000000000000200000000000000000080000000000000000020000 := by decide
theorem kB2_eq : sumSh 1 kB2 = 0x20000000000000000008000000000000000000 := by decide

theorem dA : ∀ n, n < 256 → (kA.filter (shp MA n)).length ≤ 1 := by decide +kernel
theorem dB : ∀ n, n < 256 → (kB.filter (shp MB n)).length ≤ 1 := by decide +kernel
theorem dA2 : ∀ n, n < 256 → (kA2.filter (shp MA n)).length ≤ 1 := by decide +kernel
theorem dB2 : ∀ n, n < 256 → (kB2.filter (shp MB n)).length ≤ 1 := by decide +kernel

/-- The packed word of `writePhaseHint44` (before the store). -/
def packW (A B : Nat) : Nat :=
  wand (wor (wor (wmul (wand A MA) (sumSh 1 kA)) (wmul (wand A MB) (sumSh 1 kB)))
    (wor (wmul (wand B MA) (sumSh 1 kA2)) (wmul (wand B MB) (sumSh 1 kB2)))) TOP

def tq (n : Nat) : Nat := 8 * (31 - n / 8) + n % 8
def tw (n : Nat) : Bool := decide (tq n / 6 < 4)
def tp (n : Nat) : Nat := 64 * (tq n / 6 % 4) + tq n % 6 + 1
def posA (n : Nat) : List Nat := posL MA kA n ++ posL MB kB n
def posB (n : Nat) : List Nat := posL MA kA2 n ++ posL MB kB2 n

def chk (n : Nat) : Bool :=
  TOP.testBit n && (if tw n then !(posA n).isEmpty && (posA n).all (· == tp n) && (posB n).isEmpty
    else !(posB n).isEmpty && (posB n).all (· == tp n) && (posA n).isEmpty)

theorem chk208 : chk 208 = true := by decide +kernel
theorem chk209 : chk 209 = true := by decide +kernel
theorem chk210 : chk 210 = true := by decide +kernel
theorem chk211 : chk 211 = true := by decide +kernel
theorem chk212 : chk 212 = true := by decide +kernel
theorem chk213 : chk 213 = true := by decide +kernel
theorem chk214 : chk 214 = true := by decide +kernel
theorem chk215 : chk 215 = true := by decide +kernel
theorem chk216 : chk 216 = true := by decide +kernel
theorem chk217 : chk 217 = true := by decide +kernel
theorem chk218 : chk 218 = true := by decide +kernel
theorem chk219 : chk 219 = true := by decide +kernel
theorem chk220 : chk 220 = true := by decide +kernel
theorem chk221 : chk 221 = true := by decide +kernel
theorem chk222 : chk 222 = true := by decide +kernel
theorem chk223 : chk 223 = true := by decide +kernel
theorem chk224 : chk 224 = true := by decide +kernel
theorem chk225 : chk 225 = true := by decide +kernel
theorem chk226 : chk 226 = true := by decide +kernel
theorem chk227 : chk 227 = true := by decide +kernel
theorem chk228 : chk 228 = true := by decide +kernel
theorem chk229 : chk 229 = true := by decide +kernel
theorem chk230 : chk 230 = true := by decide +kernel
theorem chk231 : chk 231 = true := by decide +kernel
theorem chk232 : chk 232 = true := by decide +kernel
theorem chk233 : chk 233 = true := by decide +kernel
theorem chk234 : chk 234 = true := by decide +kernel
theorem chk235 : chk 235 = true := by decide +kernel
theorem chk236 : chk 236 = true := by decide +kernel
theorem chk237 : chk 237 = true := by decide +kernel
theorem chk238 : chk 238 = true := by decide +kernel
theorem chk239 : chk 239 = true := by decide +kernel
theorem chk240 : chk 240 = true := by decide +kernel
theorem chk241 : chk 241 = true := by decide +kernel
theorem chk242 : chk 242 = true := by decide +kernel
theorem chk243 : chk 243 = true := by decide +kernel
theorem chk244 : chk 244 = true := by decide +kernel
theorem chk245 : chk 245 = true := by decide +kernel
theorem chk246 : chk 246 = true := by decide +kernel
theorem chk247 : chk 247 = true := by decide +kernel
theorem chk248 : chk 248 = true := by decide +kernel
theorem chk249 : chk 249 = true := by decide +kernel
theorem chk250 : chk 250 = true := by decide +kernel
theorem chk251 : chk 251 = true := by decide +kernel
theorem chk252 : chk 252 = true := by decide +kernel
theorem chk253 : chk 253 = true := by decide +kernel
theorem chk254 : chk 254 = true := by decide +kernel
theorem chk255 : chk 255 = true := by decide +kernel

theorem chk_all0 (k : Nat) (hk : k < 48) : chk (208 + k) = true := by
  rcases k with _ | k
  · exact chk208
  rcases k with _ | k
  · exact chk209
  rcases k with _ | k
  · exact chk210
  rcases k with _ | k
  · exact chk211
  rcases k with _ | k
  · exact chk212
  rcases k with _ | k
  · exact chk213
  rcases k with _ | k
  · exact chk214
  rcases k with _ | k
  · exact chk215
  rcases k with _ | k
  · exact chk216
  rcases k with _ | k
  · exact chk217
  rcases k with _ | k
  · exact chk218
  rcases k with _ | k
  · exact chk219
  rcases k with _ | k
  · exact chk220
  rcases k with _ | k
  · exact chk221
  rcases k with _ | k
  · exact chk222
  rcases k with _ | k
  · exact chk223
  rcases k with _ | k
  · exact chk224
  rcases k with _ | k
  · exact chk225
  rcases k with _ | k
  · exact chk226
  rcases k with _ | k
  · exact chk227
  rcases k with _ | k
  · exact chk228
  rcases k with _ | k
  · exact chk229
  rcases k with _ | k
  · exact chk230
  rcases k with _ | k
  · exact chk231
  rcases k with _ | k
  · exact chk232
  rcases k with _ | k
  · exact chk233
  rcases k with _ | k
  · exact chk234
  rcases k with _ | k
  · exact chk235
  rcases k with _ | k
  · exact chk236
  rcases k with _ | k
  · exact chk237
  rcases k with _ | k
  · exact chk238
  rcases k with _ | k
  · exact chk239
  rcases k with _ | k
  · exact chk240
  rcases k with _ | k
  · exact chk241
  rcases k with _ | k
  · exact chk242
  rcases k with _ | k
  · exact chk243
  rcases k with _ | k
  · exact chk244
  rcases k with _ | k
  · exact chk245
  rcases k with _ | k
  · exact chk246
  rcases k with _ | k
  · exact chk247
  rcases k with _ | k
  · exact chk248
  rcases k with _ | k
  · exact chk249
  rcases k with _ | k
  · exact chk250
  rcases k with _ | k
  · exact chk251
  rcases k with _ | k
  · exact chk252
  rcases k with _ | k
  · exact chk253
  rcases k with _ | k
  · exact chk254
  rcases k with _ | k
  · exact chk255
  omega

theorem chk_all (n : Nat) (h2 : n < 256) (h1 : 208 ≤ n) : chk n = true := by
  have := chk_all0 (n - 208) (by omega)
  rwa [show 208 + (n - 208) = n by omega] at this

theorem pack_table (n : Nat) (h2 : n < 256) (h1 : 208 ≤ n) : TOP.testBit n = true ∧
    (tw n = true → posA n ≠ [] ∧ (posA n).all (· == tp n) = true ∧ posB n = []) ∧
    (tw n = false → posB n ≠ [] ∧ (posB n).all (· == tp n) = true ∧ posA n = []) := by
  have h := chk_all n h2 h1
  unfold chk at h
  simp only [Bool.and_eq_true] at h
  refine ⟨h.1, fun hw => ?_, fun hw => ?_⟩
  · have h' := h.2; rw [hw, if_pos rfl] at h'
    simp only [Bool.and_eq_true, Bool.not_eq_true', List.isEmpty_eq_false_iff, List.isEmpty_iff] at h'
    exact ⟨h'.1.1, h'.1.2, h'.2⟩
  · have h' := h.2; rw [hw] at h'
    simp only [Bool.and_eq_true, Bool.not_eq_true', List.isEmpty_eq_false_iff, List.isEmpty_iff, Bool.false_eq_true, ↓reduceIte] at h'
    exact ⟨h'.1.1, h'.1.2, h'.2⟩

theorem any_const (l : List Nat) (f : Nat → Bool) (c : Nat) (h0 : l ≠ []) (h : l.all (· == c) = true) :
    l.any f = f c := by
  induction l with
  | nil => exact absurd rfl h0
  | cons x xs ih =>
    rw [List.all_cons, Bool.and_eq_true, beq_iff_eq] at h
    rw [List.any_cons, h.1]
    by_cases hx : xs = []
    · subst hx; simp
    · rw [ih hx h.2]; simp

theorem wand_eq (x y : Nat) : wand x y = x &&& y := rfl
theorem wor_eq (x y : Nat) : wor x y = x ||| y := rfl

theorem packW_bit (A B n : Nat) (h1 : 208 ≤ n) (h2 : n < 256) :
    (packW A B).testBit n = if tw n then A.testBit (tp n) else B.testBit (tp n) := by
  obtain ⟨hT, hA, hB⟩ := pack_table n h2 h1
  unfold packW
  rewrite [wand_eq, Nat.testBit_and, hT, wor_eq, Nat.testBit_or, wor_eq, Nat.testBit_or, wor_eq, Nat.testBit_or]
  rewrite [wand_eq, wand_eq, wand_eq, wand_eq]
  rewrite [testBit_wmul_mask A MA kA dA, testBit_wmul_mask A MB kB dB,
    testBit_wmul_mask B MA kA2 dA2, testBit_wmul_mask B MB kB2 dB2]
  rewrite [decide_eq_true h2, Bool.true_and, Bool.true_and, Bool.true_and, Bool.true_and, Bool.and_true]
  cases hw : tw n
  · obtain ⟨n0, nc, na⟩ := hB hw
    unfold posA at na; unfold posB at n0 nc
    rewrite [List.append_eq_nil_iff] at na
    rewrite [na.1, na.2, List.any_nil, Bool.false_or, Bool.false_or, ← List.any_append, any_const _ _ _ n0 nc]
    rfl
  · obtain ⟨n0, nc, na⟩ := hA hw
    unfold posB at na; unfold posA at n0 nc
    rewrite [List.append_eq_nil_iff] at na
    rewrite [na.1, na.2, List.any_nil, Bool.or_false, Bool.or_false, ← List.any_append, any_const _ _ _ n0 nc]
    rfl

end L22c

namespace L22c
open MLDSA MLDSA.KS

theorem testBit_packN (w : Nat) (hw : 0 < w) (xs : List Nat) (i : Nat) :
    (packN w xs).testBit i = (xs.getD (i / w) 0 % 2 ^ w).testBit (i % w) := by
  induction xs generalizing i with
  | nil => simp [packN]
  | cons x xs ih =>
    unfold packN at *
    rewrite [List.foldr_cons, Nat.add_comm, Nat.testBit_two_pow_mul_add _ (Nat.mod_lt _ (Nat.pow_pos (by decide)))]
    by_cases hi : i < w
    · rewrite [if_pos hi, Nat.div_eq_of_lt hi, Nat.mod_eq_of_lt hi]; rfl
    · rewrite [if_neg hi, ih (i - w)]
      have e1 : i / w = (i - w) / w + 1 := by
        rw [← Nat.sub_add_cancel (Nat.le_of_not_lt hi)]; rw [Nat.add_div_right _ hw, Nat.add_sub_cancel]
      have e2 : i % w = (i - w) % w := by
        rw [← Nat.sub_add_cancel (Nat.le_of_not_lt hi)]; rw [Nat.add_mod_right, Nat.add_sub_cancel]
      rewrite [e1, e2, List.getD_cons_succ]; rfl

theorem lnbit (Y k c : Nat) (hc : c < 6) : (ln Y k % 128 / 2 % 64).testBit c = Y.testBit (64 * k + c + 1) := by
  rewrite [show (64 : Nat) = 2 ^ 6 from rfl, Nat.testBit_mod_two_pow, show (2 : Nat) = 2 ^ 1 from rfl,
    Nat.testBit_div_two_pow, show (128 : Nat) = 2 ^ 7 from rfl, Nat.testBit_mod_two_pow]
  unfold ln
  rewrite [Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]
  have h1 : c < 6 := hc
  simp only [decide_eq_true h1, decide_eq_true (show c + 1 < 7 by omega), decide_eq_true (show c + 1 < 64 by omega),
    Bool.true_and]
  congr 1; omega

/-- The eight 6-bit values packed by one iteration: bits 1..6 of each lane of A, then of B. -/
def gam (A B : Nat) : List Nat :=
  [ln A 0 % 128 / 2, ln A 1 % 128 / 2, ln A 2 % 128 / 2, ln A 3 % 128 / 2,
   ln B 0 % 128 / 2, ln B 1 % 128 / 2, ln B 2 % 128 / 2, ln B 3 % 128 / 2]

theorem gam_bit (A B m c : Nat) (hm : m < 8) (hc : c < 6) :
    ((gam A B).getD m 0 % 2 ^ 6).testBit c =
      if m < 4 then A.testBit (64 * (m % 4) + c + 1) else B.testBit (64 * (m % 4) + c + 1) := by
  rcases m with _ | _ | _ | _ | _ | _ | _ | _ | m
  all_goals first
    | (exact absurd hm (by omega))
    | (exact lnbit _ _ c hc)

theorem packW_byte (A B j : Nat) (hj : j < 6) :
    packW A B / 256 ^ (31 - j) % 256 = packN 6 (gam A B) / 2 ^ (8 * j) % 256 := by
  apply Nat.eq_of_testBit_eq; intro b
  rewrite [show (256 : Nat) = 2 ^ 8 from rfl, ← Nat.pow_mul, Nat.testBit_mod_two_pow, Nat.testBit_mod_two_pow,
    Nat.testBit_div_two_pow, Nat.testBit_div_two_pow]
  by_cases hb : b < 8
  · simp only [decide_eq_true hb, Bool.true_and]
    rewrite [packW_bit A B _ (by omega) (by omega), testBit_packN 6 (by decide)]
    have hq : tq (b + 8 * (31 - j)) = b + 8 * j := by unfold tq; omega
    unfold tw tp
    rewrite [hq, gam_bit A B _ _ (by omega) (Nat.mod_lt _ (by decide))]
    by_cases h4 : (b + 8 * j) / 6 < 4
    · rw [if_pos h4, decide_eq_true h4]; rfl
    · rw [if_neg h4, decide_eq_false h4]; rfl
  · simp only [decide_eq_false hb, Bool.false_and]

end L22c
