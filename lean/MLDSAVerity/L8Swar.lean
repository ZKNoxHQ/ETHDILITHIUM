-- SPDX-License-Identifier: MIT
import L8Bits

/-! L8: borrow analysis of the SWAR byte checks of the hint decoders (`x - (x >>> 8) - ones`),
    proved once for all widths with natural-number arithmetic, so that the order checks of
    Order.lean and Order4487.lean need only `decide +kernel` on their constants. -/

namespace L8

theorem xor_decide_mod (a b : Nat) :
    (decide (a % 2 = 1) ^^ decide (b % 2 = 1)) = decide ((a + b) % 2 = 1) := by
  cases h : decide (a % 2 = 1) <;> cases h' : decide (b % 2 = 1) <;> simp_all <;> omega

theorem lt_two_mul_eq {K a b p q : Nat} (ha : a < K) (hb : b < K) (hp : p < 2) (hq : q < 2)
    (h : a + K * p = b + K * q) : a = b ∧ p = q := by
  rcases p with _ | _ | p <;> rcases q with _ | _ | q <;> simp at h ⊢ <;> omega

/-- Parity of the borrows into bit position `K = 2^k` of `X = Y + U + D (mod 2K)`. -/
theorem carry_parity (X Y U D K : Nat) (hK : 0 < K) (h2 : (Y + U + D) % (K * 2) = X % (K * 2)) :
    (X / K + Y / K + U / K + D / K) % 2 = 1 ↔
      (X % K < Y % K + U % K ∧ Y % K + U % K ≤ X % K + K) := by
  have hY := Nat.div_add_mod Y K
  have hU := Nat.div_add_mod U K
  have hD := Nat.div_add_mod D K
  have hyr := Nat.mod_lt Y hK
  have hur := Nat.mod_lt U hK
  have hdr := Nat.mod_lt D hK
  have hxr := Nat.mod_lt X hK
  generalize Y / K = yq at *
  generalize U / K = uq at *
  generalize D / K = dq at *
  generalize Y % K = yr at *
  generalize U % K = ur at *
  generalize D % K = dr at *
  have ht := Nat.div_add_mod (yr + ur + dr) K
  have hs := Nat.mod_lt (yr + ur + dr) hK
  generalize (yr + ur + dr) / K = c at *
  generalize (yr + ur + dr) % K = s at *
  have hS : Y + U + D = K * (yq + uq + dq + c) + s := by
    rw [← hY, ← hU, ← hD, Nat.mul_add, Nat.mul_add, Nat.mul_add]; omega
  have hc : c < 3 := by
    have : K * c < K * 3 := by omega
    exact Nat.lt_of_mul_lt_mul_left this
  rw [Nat.mod_mul, Nat.mod_mul, hS, Nat.mul_add_mod, Nat.mul_add_div hK, Nat.mod_eq_of_lt hs,
    Nat.div_eq_of_lt hs, Nat.add_zero] at h2
  obtain ⟨e1, e2⟩ := lt_two_mul_eq hs hxr (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide)) h2
  subst e1
  rcases c with _ | _ | _ | c
  · simp at ht; omega
  · simp at ht; omega
  · rw [show K * 2 = K + K by omega] at ht; omega
  · omega


theorem xor_sub_sub_bit {w : Nat} (x y u : BitVec w) (k : Nat) (hk : k < w) :
    (x ^^^ y ^^^ u ^^^ (x - y - u)).getLsbD k =
      decide (x.toNat % 2^k < y.toNat % 2^k + u.toNat % 2^k ∧
              y.toNat % 2^k + u.toNat % 2^k ≤ x.toNat % 2^k + 2^k) := by
  have hsum : y + u + (x - y - u) = x := by
    rw [BitVec.sub_sub, BitVec.add_comm (y + u), BitVec.sub_add_cancel]
  have hsumN : (y.toNat + u.toNat + (x - y - u).toNat) % 2^w = x.toNat := by
    have := congrArg BitVec.toNat hsum
    simp only [BitVec.toNat_add] at this
    rw [← this, Nat.add_mod (y.toNat + u.toNat), Nat.add_mod y.toNat]
    simp
  have hdvd : 2^k * 2 ∣ 2^w := by
    rw [← Nat.pow_succ]; exact Nat.pow_dvd_pow 2 hk
  have h2 : (y.toNat + u.toNat + (x - y - u).toNat) % (2^k * 2) = x.toNat % (2^k * 2) := by
    rw [← hsumN, Nat.mod_mod_of_dvd _ hdvd]
  rw [BitVec.getLsbD_xor, BitVec.getLsbD_xor, BitVec.getLsbD_xor]
  simp only [← BitVec.testBit_toNat, Nat.testBit_eq_decide_div_mod_eq, xor_decide_mod]
  exact decide_eq_decide.mpr (carry_parity _ _ _ _ _ (Nat.two_pow_pos k) h2)


/-- `ones i = 1 + 256 + … + 256^(i-1)`: one in each of the low `i` bytes. -/
def ones : Nat → Nat
  | 0 => 0
  | i+1 => ones i + 256^i

/-- Byte `j` of a natural number. -/
def byte (X j : Nat) : Nat := X / 256^j % 256

theorem ones_lt : ∀ i, ones i < 256^i
  | 0 => by decide
  | i+1 => by
    have := ones_lt i
    simp only [ones, Nat.pow_succ]
    omega

theorem mod_succ_byte (X i : Nat) : X % 256^(i+1) = X % 256^i + 256^i * byte X i :=
  Nat.mod_pow_succ

theorem div256_byte (X j : Nat) : byte (X / 256) j = byte X (j+1) := by
  simp only [byte, Nat.div_div_eq_div_mul, Nat.pow_succ, Nat.mul_comm]

/-- Strictly decreasing low bytes: no borrow reaches byte `i` in `X - X/256 - ones`. -/
theorem chain_ok (X : Nat) : ∀ i, (∀ j < i, byte X (j+1) < byte X j) →
    (X / 256) % 256^i + ones i ≤ X % 256^i
  | 0, _ => by simp [ones, Nat.mod_one]
  | i+1, h => by
    have ih := chain_ok X i (fun j hj => h j (Nat.lt_succ_of_lt hj))
    have hi := h i (Nat.lt_succ_self i)
    rw [mod_succ_byte, mod_succ_byte, div256_byte]
    simp only [ones]
    have := Nat.mul_le_mul_left (256^i) (Nat.succ_le_of_lt hi)
    rw [Nat.mul_succ] at this
    omega

/-- First violation at byte `i`: exactly one borrow reaches byte `i+1`. -/
theorem chain_break (X i : Nat) (h : ∀ j < i, byte X (j+1) < byte X j)
    (hv : byte X i ≤ byte X (i+1)) :
    X % 256^(i+1) < (X / 256) % 256^(i+1) + ones (i+1) ∧
      (X / 256) % 256^(i+1) + ones (i+1) ≤ X % 256^(i+1) + 256^(i+1) := by
  have ok := chain_ok X i h
  have hA : X % 256^i < 256^i := Nat.mod_lt X (Nat.pow_pos (by decide))
  have hb : byte X (i+1) < 256 := Nat.mod_lt _ (by decide)
  rw [mod_succ_byte, mod_succ_byte, div256_byte]
  simp only [ones]
  have m1 := Nat.mul_le_mul_left (256^i) hv
  have m2 := Nat.mul_le_mul_left (256^i) (Nat.succ_le_of_lt hb)
  rw [Nat.mul_succ] at m2
  have e : 256^(i+1) = 256^i * 256 := Nat.pow_succ _ _
  rw [e]
  constructor <;> omega


theorem pow256 (i : Nat) : 2^(8*i) = 256^i := by rw [Nat.pow_mul]

theorem ones_mod (U i : Nat) (h1 : U % 256^(i+1) = ones (i+1)) : U % 256^i = ones i := by
  have hd : 256^i ∣ 256^(i+1) := Nat.pow_dvd_pow 256 (Nat.le_succ i)
  rw [← Nat.mod_mod_of_dvd U hd, h1]
  simp only [ones]
  rw [Nat.add_mod_right, Nat.mod_eq_of_lt (ones_lt i)]

theorem ones_bit (U i : Nat) (h1 : U % 256^(i+1) = ones (i+1)) : U.testBit (8*i) = true := by
  have h0 := ones_mod U i h1
  rw [mod_succ_byte, h0] at h1
  simp only [ones] at h1
  have hb : byte U i = 1 := by
    have : 256^i * byte U i = 256^i * 1 := by omega
    exact Nat.eq_of_mul_eq_mul_left (Nat.pow_pos (by decide)) this
  rw [Nat.testBit_eq_decide_div_mod_eq, pow256]
  simp only [byte] at hb
  have : U / 256^i % 256 % 2 = U / 256^i % 2 := Nat.mod_mod_of_dvd _ (by decide)
  simp only [hb] at this
  simp [← this]

/-- The order check of the packed hint decoders: with `u` holding one in each of the low `n` bytes,
    the borrow bits of `x - (x >>> 8) - u` at the byte boundaries `8, 16, …, 8(n-1)` are all clear
    iff the low `n` bytes of `x` decrease strictly. -/
theorem swar_strict (x : BitVec 256) (U n : Nat) (hn : n ≤ 32) (hUlt : U < 2^256)
    (hU : ∀ i ≤ n, U % 256^i = ones i) :
    (∀ i, 1 ≤ i → i < n →
      (~~~(x ^^^ ((x >>> 8) ^^^ (x - (x >>> 8) - BitVec.ofNat 256 U)))).getLsbD (8*i) = false) ↔
    (∀ j, j + 1 < n → byte x.toNat (j+1) < byte x.toNat j) := by
  have bit : ∀ i, i < n →
      (~~~(x ^^^ ((x >>> 8) ^^^ (x - (x >>> 8) - BitVec.ofNat 256 U)))).getLsbD (8*i) =
        decide (x.toNat % 256^i < (x.toNat / 256) % 256^i + ones i ∧
          (x.toNat / 256) % 256^i + ones i ≤ x.toNat % 256^i + 256^i) := by
    intro i hi
    have hk : 8*i < 256 := by omega
    have hu : (BitVec.ofNat 256 U).getLsbD (8*i) = true := by
      rw [← BitVec.testBit_toNat, BitVec.toNat_ofNat, Nat.mod_eq_of_lt hUlt]
      exact ones_bit U i (hU (i+1) (by omega))
    have e := xor_sub_sub_bit x (x >>> 8) (BitVec.ofNat 256 U) (8*i) hk
    rw [BitVec.toNat_ushiftRight, BitVec.toNat_ofNat, Nat.mod_eq_of_lt hUlt, pow256,
      hU i (by omega), Nat.shiftRight_eq_div_pow] at e
    rw [← e]
    simp only [BitVec.getLsbD_not, BitVec.getLsbD_xor, hu, hk, decide_true, Bool.true_and]
    generalize x.getLsbD (8*i) = a
    generalize (x >>> 8).getLsbD (8*i) = b
    generalize (x - (x >>> 8) - BitVec.ofNat 256 U).getLsbD (8*i) = c
    cases a <;> cases b <;> cases c <;> rfl
  constructor
  · intro h j
    induction j using Nat.strongRecOn with
    | _ j ih =>
      intro hj
      refine Nat.lt_of_not_le (fun hv => ?_)
      have br := chain_break x.toNat j (fun j' hj' => ih j' hj' (by omega)) hv
      have := h (j+1) (by omega) hj
      rw [bit (j+1) hj] at this
      simp only [decide_eq_false_iff_not] at this
      exact this br
  · intro h i h1 hi
    rw [bit i hi]
    have ok := chain_ok x.toNat i (fun j hj => h j (by omega))
    simp only [decide_eq_false_iff_not, not_and]
    intro c; omega


/-- `swar_strict` with the checked bit positions described by any predicate equivalent to
    "a byte boundary `8i` with `1 ≤ i < n`". -/
theorem swar_strict' (x : BitVec 256) (U n : Nat) (hn : n ≤ 32) (hUlt : U < 2^256)
    (hU : ∀ i ≤ n, U % 256^i = ones i) (P : Nat → Prop)
    (hP : ∀ k < 256, P k ↔ (k % 8 = 0 ∧ 1 ≤ k / 8 ∧ k / 8 < n)) :
    (∀ k < 256, P k →
      (~~~(x ^^^ ((x >>> 8) ^^^ (x - (x >>> 8) - BitVec.ofNat 256 U)))).getLsbD k = false) ↔
    (∀ j, j + 1 < n → byte x.toNat (j+1) < byte x.toNat j) := by
  rw [← swar_strict x U n hn hUlt hU]
  constructor
  · intro h i h1 hi
    exact h (8*i) (by omega) ((hP _ (by omega)).mpr (by omega))
  · intro h k hk hp
    have := (hP k hk).mp hp
    have e : k = 8 * (k / 8) := by omega
    rw [e]; exact h _ this.2.1 this.2.2

/-- A masked word is zero iff the predicate of the set mask bits selects only zero bits. -/
theorem and_eq_zero_iff' {w : Nat} (z m : BitVec w) :
    z &&& m = 0 ↔ ∀ k < w, m.getLsbD k = true → z.getLsbD k = false := by
  rw [and_eq_zero_iff]
  exact ⟨fun h => allBelow_spec h, allBelow_of_forall⟩

theorem shl_eq_zero_iff {w : Nat} (q : BitVec w) (s : Nat) :
    q <<< s = 0 ↔ ∀ k < w, k + s < w → q.getLsbD k = false := by
  constructor
  · intro h k hk hks
    have := congrArg (fun z => z.getLsbD (k + s)) h
    simp only [BitVec.getLsbD_shiftLeft, Nat.add_sub_cancel] at this
    have h1 : decide (k + s < w) = true := decide_eq_true hks
    have h2 : decide (k + s < s) = false := decide_eq_false (by omega)
    rw [h1, h2] at this
    simp only [Bool.true_and, Bool.not_false] at this
    exact this.trans BitVec.getLsbD_zero
  · intro h; apply BitVec.eq_of_getLsbD_eq; intro j hj
    simp only [BitVec.getLsbD_shiftLeft, hj, decide_true, Bool.true_and]
    by_cases hs : j < s
    · simp [hs]
    · have := h (j - s) (by omega) (by omega)
      simp [hs, this]

/-- Byte comparison of two `extractLsb'` bytes. -/
theorem ult_extract_byte (x : BitVec 256) (j : Nat) :
    BitVec.ult (x.extractLsb' (8*(j+1)) 8) (x.extractLsb' (8*j) 8) = decide (byte x.toNat (j+1) < byte x.toNat j) := by
  simp only [BitVec.ult, BitVec.extractLsb'_toNat, Nat.shiftRight_eq_div_pow, pow256, byte]
  rfl

end L8

namespace L8

/-- Digit `i` of a difference without a borrow into digit `i`. -/
theorem byte_sub (X Y i : Nat) (hYX : Y ≤ X) (hB : Y % 256^i ≤ X % 256^i) :
    byte (X - Y) i = (byte X i + 256 - byte Y i) % 256 := by
  have hP : 0 < 256^i := Nat.pow_pos (by decide)
  have hX := Nat.div_add_mod X (256^i)
  have hY := Nat.div_add_mod Y (256^i)
  have hA := Nat.mod_lt X hP
  generalize X / 256^i = Q at *
  generalize Y / 256^i = R at *
  generalize X % 256^i = A at *
  generalize Y % 256^i = B at *
  have hRQ : R ≤ Q := by
    refine Nat.le_of_not_lt (fun h => ?_)
    have := Nat.mul_le_mul_left (256^i) (Nat.succ_le_of_lt h)
    rw [Nat.mul_succ] at this
    omega
  have e : X - Y = 256^i * (Q - R) + (A - B) := by
    rw [Nat.mul_sub]
    have := Nat.mul_le_mul_left (256^i) hRQ
    omega
  simp only [byte]
  rw [e, Nat.mul_add_div hP, Nat.div_eq_of_lt (by omega), Nat.add_zero, ← hX, ← hY,
    Nat.mul_add_div hP, Nat.mul_add_div hP, Nat.div_eq_of_lt hA,
    Nat.div_eq_of_lt (by omega : B < 256^i)]
  omega

/-- Non-increasing low bytes: no borrow reaches byte `i` in `X - X/256`. -/
theorem chain_le (X : Nat) : ∀ i, (∀ j < i, byte X (j+1) ≤ byte X j) →
    (X / 256) % 256^i ≤ X % 256^i
  | 0, _ => by simp [Nat.mod_one]
  | i+1, h => by
    have ih := chain_le X i (fun j hj => h j (Nat.lt_succ_of_lt hj))
    have hi := h i (Nat.lt_succ_self i)
    rw [mod_succ_byte, mod_succ_byte, div256_byte]
    have := Nat.mul_le_mul_left (256^i) hi
    omega

theorem testBit_byte7 (X i : Nat) : X.testBit (8*i+7) = decide (128 ≤ byte X i) := by
  rw [Nat.testBit_eq_decide_div_mod_eq, Nat.pow_add, ← Nat.div_div_eq_div_mul, pow256]
  simp only [byte]
  apply decide_eq_decide.mpr
  generalize X / 256^i = q
  omega

theorem byte_eq_zero (X k j : Nat) (hX : X < 256^k) (hj : k ≤ j) : byte X j = 0 := by
  simp only [byte]
  rw [Nat.div_eq_of_lt (Nat.lt_of_lt_of_le hX (Nat.pow_le_pow_right (by decide) hj))]

/-- The width check of the hint decoders: `d = x - (x >>> 8)` on a word of `k` bytes. The top bits
    of the low `K ≥ k` bytes of `x` and `d` are clear and byte 0 is at most `ω < 128` iff the bytes
    of `x` do not increase and byte 0 is at most `ω`; then every byte of `d` is the byte difference. -/
theorem swar_counts (X k K ω : Nat) (hk : k ≤ K) (hX : X < 256^k) (hω : ω < 128) :
    ((∀ i < K, byte X i < 128 ∧ byte (X - X / 256) i < 128) ∧ byte X 0 ≤ ω ↔
      byte X 0 ≤ ω ∧ ∀ j, j + 1 < k → byte X (j+1) ≤ byte X j) ∧
    (byte X 0 ≤ ω ∧ (∀ j, j + 1 < k → byte X (j+1) ≤ byte X j) →
      ∀ i, byte (X - X / 256) i = (byte X i + 256 - byte X (i+1)) % 256) := by
  have hYX : X / 256 ≤ X := Nat.div_le_self _ _
  -- non-increasing below k extends to all bytes
  have ext : (∀ j, j + 1 < k → byte X (j+1) ≤ byte X j) → ∀ j, byte X (j+1) ≤ byte X j := by
    intro h j
    by_cases hj : j + 1 < k
    · exact h j hj
    · rw [byte_eq_zero X k (j+1) hX (by omega)]; exact Nat.zero_le _
  have digits : (∀ j, byte X (j+1) ≤ byte X j) →
      ∀ i, byte (X - X / 256) i = (byte X i + 256 - byte X (i+1)) % 256 := by
    intro h i
    rw [byte_sub X (X / 256) i hYX (chain_le X i (fun j _ => h j)), div256_byte]
  refine ⟨⟨fun ⟨hm, h0⟩ => ⟨h0, ?_⟩, fun ⟨h0, h⟩ => ⟨?_, h0⟩⟩, fun ⟨_, h⟩ => digits (ext h)⟩
  · intro j
    induction j using Nat.strongRecOn with
    | _ j ih =>
      intro hj
      refine Nat.le_of_not_lt (fun hv => ?_)
      have nb := chain_le X j (fun j' hj' => ih j' hj' (by omega))
      have e := byte_sub X (X / 256) j hYX nb
      rw [div256_byte] at e
      have h1 := (hm j (by omega)).2
      have h2 := (hm (j+1) (by omega)).1
      have h3 : byte X j < 256 := Nat.mod_lt _ (by decide)
      rw [e] at h1
      omega
  · intro i hi
    have hall := ext h
    have dec : ∀ j, byte X j ≤ byte X 0 := by
      intro j; induction j with
      | zero => exact Nat.le_refl _
      | succ j ih => exact Nat.le_trans (hall j) ih
    refine ⟨by have := dec i; omega, ?_⟩
    rw [digits hall i]
    have := dec i; have := hall i
    omega


theorem byte_extract (x : BitVec 256) (i : Nat) :
    (x.extractLsb' (8*i) 8).toNat = byte x.toNat i := by
  simp only [BitVec.extractLsb'_toNat, Nat.shiftRight_eq_div_pow, pow256, byte]

/-- `swar_counts` for bit vectors: the top-bit mask `M` of the low `K` bytes of `x ||| d`. -/
theorem counts_glue (x : BitVec 256) (k K ω : Nat) (hk : k ≤ K) (hK : K ≤ 32) (hX : x.toNat < 256^k)
    (hω : ω < 128) (M : BitVec 256)
    (hM : ∀ j < 256, M.getLsbD j = true ↔ (j % 8 = 7 ∧ j / 8 < K)) :
    (((x ||| (x - (x >>> 8))) &&& M = 0 ∧ byte x.toNat 0 ≤ ω) ↔
      (byte x.toNat 0 ≤ ω ∧ ∀ j, j + 1 < k → byte x.toNat (j+1) ≤ byte x.toNat j)) ∧
    (byte x.toNat 0 ≤ ω ∧ (∀ j, j + 1 < k → byte x.toNat (j+1) ≤ byte x.toNat j) →
      ∀ i, byte (x - (x >>> 8)).toNat i = (byte x.toNat i + 256 - byte x.toNat (i+1)) % 256) := by
  have hd : (x - (x >>> 8)).toNat = x.toNat - x.toNat / 256 := by
    rw [BitVec.toNat_sub, BitVec.toNat_ushiftRight, Nat.shiftRight_eq_div_pow]
    have := x.isLt
    have : x.toNat / 2^8 ≤ x.toNat := Nat.div_le_self _ _
    omega
  have main := swar_counts x.toNat k K ω hk hX hω
  rw [hd]
  refine ⟨?_, main.2⟩
  rw [← main.1, and_eq_zero_iff']
  apply and_congr_left'
  constructor
  · intro h i hi
    have h7 := h (8*i+7) (by omega) ((hM _ (by omega)).mpr (by omega))
    rw [BitVec.getLsbD_or, Bool.or_eq_false_iff, ← BitVec.testBit_toNat, ← BitVec.testBit_toNat,
      hd, testBit_byte7, testBit_byte7] at h7
    simp only [decide_eq_false_iff_not, Nat.not_le] at h7
    exact h7
  · intro h j hj hm
    have hj' := (hM j hj).mp hm
    have e : j = 8 * (j / 8) + 7 := by omega
    rw [e, BitVec.getLsbD_or, Bool.or_eq_false_iff, ← BitVec.testBit_toNat, ← BitVec.testBit_toNat,
      hd, testBit_byte7, testBit_byte7]
    have := h (j / 8) hj'.2
    simp only [decide_eq_false_iff_not, Nat.not_le]
    exact this

end L8

namespace L8

theorem ones_succ_mul (i : Nat) : 255 * ones i + 1 = 256^i := by
  induction i with
  | zero => rfl
  | succ i ih => simp only [ones, Nat.pow_succ]; omega

theorem ones_add (i t : Nat) : ones (i + t) = ones i + 256^i * ones t := by
  induction t with
  | zero => simp [ones]
  | succ t ih => rw [← Nat.add_assoc, ones, ih, ones, Nat.pow_add, Nat.mul_add]; omega

theorem mul_ones_mod (b m i : Nat) (hb : b < 256) (hi : i ≤ m) : (b * ones m) % 256^i = b * ones i := by
  have h1 := ones_succ_mul i
  have hlt : b * ones i < 256^i := by
    have := Nat.mul_le_mul_right (ones i) (Nat.le_of_lt_succ hb)
    omega
  obtain ⟨t, rfl⟩ : ∃ t, m = i + t := ⟨m - i, by omega⟩
  rw [ones_add, Nat.mul_add, Nat.mul_left_comm, Nat.add_mul_mod_self_left, Nat.mod_eq_of_lt hlt]

theorem byte_mul_ones (b m q : Nat) (hb : b < 256) (hq : q < m) : byte (b * ones m) q = b := by
  have e := mul_ones_mod b m (q+1) hb hq
  rw [mod_succ_byte, mul_ones_mod b m q hb (by omega)] at e
  simp only [ones, Nat.mul_add] at e
  have : 256^q * byte (b * ones m) q = 256^q * b := by rw [Nat.mul_comm (256^q) b]; omega
  exact Nat.eq_of_mul_eq_mul_left (Nat.pow_pos (by decide)) this

/-- Bits of a byte replicated into the low `m` bytes. -/
theorem testBit_mul_ones (b m k : Nat) (hb : b < 256) :
    (b * ones m).testBit k = (decide (k < 8*m) && b.testBit (k % 8)) := by
  by_cases hk : k < 8*m
  · have hq : k / 8 < m := by omega
    have hbyte := byte_mul_ones b m (k / 8) hb hq
    simp only [hk, decide_true, Bool.true_and]
    rw [Nat.testBit_eq_decide_div_mod_eq, Nat.testBit_eq_decide_div_mod_eq]
    have e : 2^k = 256^(k/8) * 2^(k%8) := by
      rw [← pow256, ← Nat.pow_add]; congr 1; omega
    rw [e, ← Nat.div_div_eq_div_mul]
    simp only [byte] at hbyte
    have hr : k % 8 < 8 := Nat.mod_lt _ (by decide)
    generalize b * ones m / 256 ^ (k / 8) = Q at *
    subst hbyte
    apply decide_eq_decide.mpr
    generalize k % 8 = r at *
    rcases r with _ | _ | _ | _ | _ | _ | _ | _ | r <;> (try simp) <;> omega
  · simp only [hk, decide_false, Bool.false_and]
    apply Nat.testBit_lt_two_pow
    have h1 := ones_succ_mul m
    have : b * ones m < 256^m := by
      have := Nat.mul_le_mul_right (ones m) (Nat.le_of_lt_succ hb); omega
    calc b * ones m < 256^m := this
      _ = 2^(8*m) := (pow256 m).symm
      _ ≤ 2^k := Nat.pow_le_pow_right (by decide) (by omega)

/-- `(x & 255) * ones m` replicates byte 0 of `x` into the low `m` bytes. -/
theorem rep_getLsbD (x : BitVec 256) (m k : Nat) (hm : m ≤ 32) :
    ((x &&& 255#256) * BitVec.ofNat 256 (ones m)).getLsbD k =
      (decide (k < 8*m) && x.getLsbD (k % 8)) := by
  have hb : (x &&& 255#256).toNat < 256 := by
    rw [BitVec.toNat_and]; exact Nat.lt_of_le_of_lt Nat.and_le_right (by decide)
  have hlt : (x &&& 255#256).toNat * ones m < 2^256 := by
    have h1 := ones_succ_mul m
    have : (x &&& 255#256).toNat * ones m < 256^m := by
      have := Nat.mul_le_mul_right (ones m) (Nat.le_of_lt_succ hb); omega
    exact Nat.lt_of_lt_of_le this (by rw [← pow256]; exact Nat.pow_le_pow_right (by decide) (by omega))
  have hO : ones m < 2^256 := by
    have h1 := ones_succ_mul m
    exact Nat.lt_of_lt_of_le (by omega : ones m < 256^m)
      (by rw [← pow256]; exact Nat.pow_le_pow_right (by decide) (by omega))
  rw [← BitVec.testBit_toNat, BitVec.toNat_mul, BitVec.toNat_ofNat, Nat.mod_eq_of_lt hO,
    Nat.mod_eq_of_lt hlt, testBit_mul_ones _ _ _ hb, BitVec.testBit_toNat, BitVec.getLsbD_and]
  have h8 : k % 8 < 8 := Nat.mod_lt _ (by decide)
  have : (255#256).getLsbD (k % 8) = true := by
    rw [BitVec.getLsbD_ofNat]
    generalize k % 8 = r at *
    rcases r with _ | _ | _ | _ | _ | _ | _ | _ | r <;> first | rfl | omega
  rw [this, Bool.and_true]


/-- Bits of the padded word `(x & low s bits) | (((x & 255) * ones m) << s)`. -/
theorem pad_getLsbD (x : BitVec 256) (m s k : Nat) (hm : m ≤ 32) (hk : k < 256) :
    ((x &&& ~~~((~~~(0#256)) <<< s)) ||| (((x &&& 255#256) * BitVec.ofNat 256 (ones m)) <<< s)).getLsbD k =
      if k < s then x.getLsbD k else (decide (k - s < 8*m) && x.getLsbD ((k - s) % 8)) := by
  simp only [BitVec.getLsbD_or, BitVec.getLsbD_and, BitVec.getLsbD_not, BitVec.getLsbD_shiftLeft,
    rep_getLsbD x m _ hm, hk, decide_true, Bool.true_and, BitVec.getLsbD_zero, Bool.not_false]
  by_cases hs : k < s
  · simp [hs]
  · simp [hs]; intro _ h; omega

end L8
