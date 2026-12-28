/- SPDX-License-Identifier: MIT
   L17c: what the phase tail of the generic ML-DSA-44 matrix kernel returns.

   * `memF`, `runs_blocks`, `final_byte`: the 31 template octets and the last one store their words at 6 i; byte
     x < 192 of the returned memory is byte x mod 6 (big-endian) of the word of octet x / 6. The octets read only
     memory above what earlier octets wrote.
   * `blkV_fld`: in a memory of bytes, octet i's incremented cells are `fld` of 1 + (cell XOR hint bit), the cells
     being ⌊88 t / 2^32⌋ of the upper halves t of the lanes of the words at 24 + 64 i and 56 + 64 i, the hint bits
     the bits 8 i .. 8 i + 7 of the hint word.
   * `mphase44_spec`: from the state where L17a's `matrix44_mphase` leaves the kernel, the phase tail returns the
     192 bytes `w1Bytes44 y mask`: Noble's 6-bit packing of the 256 values `w1c44 y mask m` (KS/Phase `fromDigit .l44`
     of the 64-bit digit of the column word holding coefficient m, with hint bit m of the calldata word 0x3c28). -/
import L17c.Phase44
import L12d.TailSpec65
set_option autoImplicit false

namespace L17c
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Inv

/-! ### The stores of the octets -/

/-- The memory after the first n octets, each word computed from the memory M. -/
def memF (M : Nat → Nat) (h n : Nat) : Nat → Nat :=
  (List.range n).foldl (fun m i => mstore m (6 * i) (blkW M h i)) M

theorem memF_succ (M : Nat → Nat) (h n : Nat) : memF M h (n + 1) = mstore (memF M h n) (6 * n) (blkW M h n) := by
  unfold memF; rw [List.range_succ, List.foldl_append]; rfl

theorem memF_hi (M : Nat → Nat) (h : Nat) : ∀ n x, (n = 0 ∨ 6 * n + 26 ≤ x) → memF M h n x = M x := by
  intro n
  induction n with
  | zero => intro x _; rfl
  | succ n ih =>
    intro x hx
    rw [memF_succ]
    unfold mstore
    rw [if_neg (by omega)]
    exact ih x (by omega)

theorem wordAt_congr_from (m m' : Nat → Nat) (a : Nat) (h : ∀ x, a ≤ x → m x = m' x) : wordAt m a = wordAt m' a := by
  rw [wordAt_eq, wordAt_eq]; exact wordN_congr _ _ _ _ (fun i _ => h _ (by omega))

theorem blkW_congr (M M' : Nat → Nat) (h i : Nat) (hm : ∀ x, 20 + 64 * i ≤ x → M' x = M x) :
    blkW M' h i = blkW M h i := by
  unfold blkW blkV
  rw [wordAt_congr_from M' M (20 + 64 * i) hm, wordAt_congr_from M' M (52 + 64 * i) (fun x hx => hm x (by omega))]

theorem runs_blocks (cd : Nat → UInt8) (h : Nat) (st : List Nat) (M : Nat → Nat) : ∀ n,
    runB cd ((List.range n).flatMap pblk) (.running ⟨h :: (regs44 ++ st), M⟩) =
      .running ⟨h :: (regs44 ++ st), memF M h n⟩ := by
  intro n
  induction n with
  | zero => rfl
  | succ n ih =>
    rw [List.range_succ, List.flatMap_append, runB_append, ih, List.flatMap_singleton, pblk_run, memF_succ,
      blkW_congr M (memF M h n) h n (fun x hx => memF_hi M h n x (by omega))]

theorem memF_byte (M : Nat → Nat) (h : Nat) : ∀ n x, x < 6 * n →
    memF M h n x = blkW M h (x / 6) / 256 ^ (31 - x % 6) % 256 := by
  intro n
  induction n with
  | zero => intro x hx; omega
  | succ n ih =>
    intro x hx
    rw [memF_succ]
    unfold mstore
    by_cases hn : 6 * n ≤ x
    · rw [if_pos (by omega), show x / 6 = n by omega, show 6 * n + 31 - x = 31 - x % 6 by omega]
    · rw [if_neg (by omega)]; exact ih x (by omega)

theorem lastW_congr (M M' : Nat → Nat) (h : Nat) (hm : ∀ x, 2004 ≤ x → M' x = M x) : lastW M' h = lastW M h := by
  unfold lastW lastV
  rw [wordAt_congr_from M' M 2004 hm, wordAt_congr_from M' M 2036 (fun x hx => hm x (by omega))]

/-- **The phase tail's run**: header, 31 octets, last octet; byte x of the result is byte x mod 6 of octet x / 6. -/
theorem phase_run (cd : Nat → UInt8) (st : List Nat) (M : Nat → Nat) :
    runB cd L17a.mphase44 (.running ⟨st, M⟩) =
      .returned ((List.range 192).map fun x => blkW M (cdword cd 0x3c28) (x / 6) / 256 ^ (31 - x % 6) % 256) := by
  rw [mphase44_split, runB_append, hdr_run, runB_append, runs_blocks, pLast_run]
  congr 1
  apply List.map_congr_left
  intro x hx
  have hx' := List.mem_range.mp hx
  rw [Nat.zero_add, lastW_congr M _ _ (fun y hy => memF_hi M _ 31 y (by omega)), lastW_eq]
  unfold mstore
  by_cases h186 : 186 ≤ x
  · rw [if_pos (by omega), show x / 6 = 31 by omega, show 186 + 31 - x = 31 - x % 6 by omega]
  · rw [if_neg (by omega)]; exact memF_byte M _ 31 x (by omega)

/-! ### The cells of one octet -/

/-- The cells of octet i: field k < 4 from the lane ρ(k) of W (the word at 24 + 64 i), field 4 + k' from the lane
    ρ(k') of W' (the word at 56 + 64 i). -/
def cellK (W W' k : Nat) : Nat :=
  [0, 0, 0, 0, cellOf (W' / 2^32 % 2^32), cellOf (W' / 2^160 % 2^32), cellOf (W' / 2^96 % 2^32),
    cellOf (W' / 2^224 % 2^32)].getD k 0 +
  [cellOf (W / 2^32 % 2^32), cellOf (W / 2^160 % 2^32), cellOf (W / 2^96 % 2^32), cellOf (W / 2^224 % 2^32),
    0, 0, 0, 0].getD k 0

theorem cellK_lt (W W' k : Nat) (hk : k < 8) : cellK W W' k < 88 := by
  have c (t : Nat) : cellOf (t % 2^32) < 88 := cellOf_lt _ (Nat.mod_lt _ (by decide))
  have hk' : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 ∨ k = 6 ∨ k = 7 := by omega
  unfold cellK
  rcases hk' with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    simp only [List.getD_cons_zero, List.getD_cons_succ, Nat.zero_add, Nat.add_zero] <;> exact c _

/-- Hint bit k of octet i. -/
def hbk (h i k : Nat) : Nat := byteOf (31 - i) h / 2^k % 2

theorem byteOf_lt (i x : Nat) : byteOf i x < 256 := by
  unfold byteOf; split
  · exact Nat.mod_lt _ (by decide)
  · decide

theorem hbk_le (h i k : Nat) : hbk h i k ≤ 1 := by unfold hbk; omega

theorem xor_small : ∀ c, c < 88 → ∀ e, e < 2 → c ^^^ e < 88 := by decide

theorem blkV_fld (M : Nat → Nat) (hM : ∀ a, M a < 256) (h i : Nat) :
    blkV M h i = fld (fun k => 1 + (cellK (wordAt M (20 + 64 * i + 4)) (wordAt M (52 + 64 * i + 4)) k ^^^ hbk h i k)) := by
  unfold blkV
  have e0 := read_lo32 M hM (20 + 64 * i)
  have e1 := read_lo32 M hM (52 + 64 * i)
  unfold LO32 HI7 LO7
  rw [e0, e1, cells_hi _ _ _ _ (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide))
    (Nat.mod_lt _ (by decide)), cells_lo _ _ _ _ (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide))
    (Nat.mod_lt _ (by decide)) (Nat.mod_lt _ (by decide))]
  generalize wordAt M (20 + 64 * i + 4) = W
  generalize wordAt M (52 + 64 * i + 4) = W'
  have hc : Byt (fun k => cellK W W' k) := fun k hk => by
    show cellK W W' k < 256; have := cellK_lt W W' k hk; omega
  rw [wadd_fld _ _ hc]
  show wadd FLAGS (wxor (fld fun k => cellK W W' k) (wand FLAGS (wmul SPR (byteOf (31 - i) h)))) = _
  rw [spread_fld _ (byteOf_lt _ _), wxor_fld _ _ hc (fun k _ => by show _ / 2^k % 2 < 256; omega),
    flags_fld, wadd_fld]
  · rfl
  · intro k hk
    show 1 + (cellK W W' k ^^^ hbk h i k) < 256
    have := xor_small _ (cellK_lt W W' k hk) (hbk h i k) (by have := hbk_le h i k; omega)
    omega

/-- **Bit 8(31 − b) + j of octet i's word**: bit (8b + j) mod 6 of the corrected w1 value of its field (8b + j)/6. -/
theorem blkW_bit (M : Nat → Nat) (hM : ∀ a, M a < 256) (h i b j : Nat) (hb : b < 6) (hj : j < 8) :
    (blkW M h i).testBit (8 * (31 - b) + j) =
      (cc (1 + (cellK (wordAt M (20 + 64 * i + 4)) (wordAt M (52 + 64 * i + 4)) ((8 * b + j) / 6) ^^^
        hbk h i ((8 * b + j) / 6)))).testBit ((8 * b + j) % 6) := by
  unfold blkW
  rw [blkV_fld M hM]
  apply octet_bits
  · intro k hk
    show 1 ≤ 1 + _ ∧ 1 + (cellK (wordAt M (20 + 64 * i + 4)) (wordAt M (52 + 64 * i + 4)) k ^^^ hbk h i k) ≤ 88
    have := xor_small _ (cellK_lt (wordAt M (20 + 64 * i + 4)) (wordAt M (52 + 64 * i + 4)) k hk) (hbk h i k)
      (by have := hbk_le h i k; omega)
    omega
  · exact hb
  · exact hj

/-! ### The coefficients -/

theorem digit_nat (n : Nat) : ∀ l, Phase.digit (n : Int) l = ((n / 2^(64 * l) % 2^64 : Nat) : Int) := by
  intro l
  induction l generalizing n with
  | zero => show (n : Int) % Phase.B = _; unfold Phase.B; rw [Nat.mul_zero, Nat.pow_zero, Nat.div_one]; omega
  | succ l ih =>
    show Phase.digit ((n : Int) / Phase.B) l = _
    have e : (n : Int) / Phase.B = ((n / 2^64 : Nat) : Int) := by unfold Phase.B; omega
    rw [e, ih, Nat.div_div_eq_div_mul, ← Nat.pow_add, show 64 + 64 * l = 64 * (l + 1) by omega]

theorem cell_dig (X l : Nat) : X / 2^(64 * l) % 2^64 / 2^32 = X / 2^(64 * l + 32) % 2^32 := by
  rw [Nat.pow_add, ← Nat.div_div_eq_div_mul, show (2:Nat)^64 = 2^32 * 2^32 by decide]
  generalize X / 2^(64 * l) = Y
  rw [Nat.mod_mul_right_div_self]

theorem fromDigit44 (X l : Nat) (hb : Bool) :
    Phase.fromDigit .l44 (Phase.digit (X : Int) l) hb =
      cc ((cellOf (X / 2^(64 * l + 32) % 2^32) ^^^ hb.toNat) + 1) := by
  unfold Phase.fromDigit
  rw [digit_nat, Int.toNat_natCast]
  show correctCell 44 ((X / 2^(64 * l) % 2^64) / 4294967296 * 88 / 4294967296) hb = _
  rw [cc_correct, show (4294967296:Nat) = 2^32 from rfl, cell_dig, cellOf, Nat.mul_comm]

/-- **The w1 value of coefficient m** read by the ML-DSA-44 phase tail: `fromDigit .l44` of the 64-bit digit of the
    column word holding m (column m / 4 mod 8, block m / 32, digit ρ(m mod 4)), with hint bit m of the mask. -/
def w1c44 (y : Nat → Nat → Nat) (mask m : Nat) : Nat :=
  Phase.fromDigit .l44 (Phase.digit (colWord (uu y) (m / 4 % 8) (m / 32) : Int) (MLDSA.KS.Inv.rho (m % 4)))
    (mask.testBit m)

/-- **The 192 bytes of the ML-DSA-44 phase tail**: byte x of Noble's 6-bit packing of the 256 values `w1c44`. -/
def w1Bytes44 (y : Nat → Nat → Nat) (mask : Nat) : List Nat :=
  (List.range 192).map fun x => packN 6 ((List.range 256).map (w1c44 y mask)) / 2^(8 * x) % 256

theorem cc_lt : ∀ v, v < 89 → cc v < 64 := by decide

theorem cellK_eq (W W' k : Nat) (hk : k < 8) :
    cellK W W' k = cellOf ((if k < 4 then W else W') / 2^(64 * MLDSA.KS.Inv.rho (k % 4) + 32) % 2^32) := by
  have hk' : k = 0 ∨ k = 1 ∨ k = 2 ∨ k = 3 ∨ k = 4 ∨ k = 5 ∨ k = 6 ∨ k = 7 := by omega
  unfold cellK
  rcases hk' with rfl | rfl | rfl | rfl | rfl | rfl | rfl | rfl <;>
    simp only [List.getD_cons_zero, List.getD_cons_succ, Nat.zero_add, Nat.add_zero] <;> rfl

theorem hbk_eq (h i k : Nat) (hi : i < 32) (hk : k < 8) : hbk h i k = (h.testBit (8 * i + k)).toNat := by
  unfold hbk byteOf
  rw [if_pos (by omega), show 31 - (31 - i) = i by omega, show (256:Nat) ^ i = 2^(8 * i) by
    rw [Nat.pow_mul]]
  have e256 : (256:Nat) = 2^k * 2^(8 - k) := by rw [← Nat.pow_add, show k + (8 - k) = 8 by omega]
  rw [e256, Nat.mod_mul_right_div_self, Nat.mod_mod_of_dvd _ (by
    rw [show 2^(8-k) = 2 * 2^(8-k-1) by rw [← Nat.pow_succ']; congr 1; omega]; exact Nat.dvd_mul_right 2 _),
    Nat.div_div_eq_div_mul, ← Nat.pow_add, Nat.testBit_eq_decide_div_mod_eq]
  have : h / 2 ^ (8 * i + k) % 2 < 2 := Nat.mod_lt _ (by decide)
  rcases (show h / 2 ^ (8 * i + k) % 2 = 0 ∨ h / 2 ^ (8 * i + k) % 2 = 1 by omega) with e | e <;> rw [e] <;> rfl

theorem v_lt (t : Nat) (b : Bool) : (cellOf (t % 2^32) ^^^ b.toNat) + 1 < 89 := by
  have := xor_small _ (cellOf_lt _ (Nat.mod_lt t (by decide))) b.toNat (by cases b <;> decide)
  omega

theorem w1c44_lt (y : Nat → Nat → Nat) (mask m : Nat) : w1c44 y mask m < 64 := by
  unfold w1c44
  rw [fromDigit44]
  exact cc_lt _ (v_lt _ _)

/-- The value of field k of octet i: the w1 value of coefficient 8 i + k. -/
theorem coef44 (y : Nat → Nat → Nat) (M : Nat → Nat) (h i k : Nat) (hi : i < 32) (hk : k < 8)
    (hW : wordAt M (24 + 64 * i) = colWord (uu y) (2 * (i % 4)) (i / 4))
    (hW' : wordAt M (56 + 64 * i) = colWord (uu y) (2 * (i % 4) + 1) (i / 4)) :
    cc (1 + (cellK (wordAt M (20 + 64 * i + 4)) (wordAt M (52 + 64 * i + 4)) k ^^^ hbk h i k)) =
      w1c44 y h (8 * i + k) := by
  unfold w1c44
  rw [fromDigit44, cellK_eq _ _ k hk, hbk_eq h i k hi hk, show 20 + 64 * i + 4 = 24 + 64 * i by omega,
    show 52 + 64 * i + 4 = 56 + 64 * i by omega, hW, hW', show (8 * i + k) % 4 = k % 4 by omega,
    show (8 * i + k) / 32 = i / 4 by omega, Nat.add_comm 1]
  by_cases h4 : k < 4
  · rw [if_pos h4, show (8 * i + k) / 4 % 8 = 2 * (i % 4) by omega]
  · rw [if_neg h4, show (8 * i + k) / 4 % 8 = 2 * (i % 4) + 1 by omega]

theorem byte_bit (A e t : Nat) : (A / 256 ^ e % 256).testBit t = (decide (t < 8) && A.testBit (t + 8 * e)) := by
  rw [show (256:Nat) ^ e = 2 ^ (8 * e) by rw [Nat.pow_mul], show (256:Nat) = 2^8 from rfl,
    Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]

theorem byte_bit' (A e t : Nat) : (A / 2 ^ (8 * e) % 256).testBit t = (decide (t < 8) && A.testBit (t + 8 * e)) := by
  rw [show (256:Nat) = 2^8 from rfl, Nat.testBit_mod_two_pow, Nat.testBit_div_two_pow]

/-- **Byte x of the phase tail's result** is byte x of the 6-bit packing of the w1 values. -/
theorem byte44 (y : Nat → Nat → Nat) (M : Nat → Nat) (hM : ∀ a, M a < 256) (h x : Nat) (hx : x < 192)
    (hW : ∀ i, i < 32 → wordAt M (24 + 64 * i) = colWord (uu y) (2 * (i % 4)) (i / 4))
    (hW' : ∀ i, i < 32 → wordAt M (56 + 64 * i) = colWord (uu y) (2 * (i % 4) + 1) (i / 4)) :
    blkW M h (x / 6) / 256 ^ (31 - x % 6) % 256 = packN 6 ((List.range 256).map (w1c44 y h)) / 2^(8 * x) % 256 := by
  apply Nat.eq_of_testBit_eq
  intro t
  rw [byte_bit, byte_bit']
  by_cases ht : t < 8
  · rw [decide_eq_true ht, Bool.true_and, Bool.true_and, testBit_packN6 _ _ (by
      intro a ha
      obtain ⟨m, _, rfl⟩ := List.mem_map.mp ha
      exact w1c44_lt y h m), Nat.add_comm t, blkW_bit M hM h (x / 6) (x % 6) t (Nat.mod_lt _ (by decide)) ht,
      coef44 y M h (x / 6) ((8 * (x % 6) + t) / 6) (by omega) (by omega) (hW _ (by omega)) (hW' _ (by omega)),
      show (t + 8 * x) / 6 = 8 * (x / 6) + (8 * (x % 6) + t) / 6 by omega,
      show (t + 8 * x) % 6 = (8 * (x % 6) + t) % 6 by omega, List.getD_eq_getElem?_getD, List.getElem?_map,
      List.getElem?_range (by omega)]
    rfl
  · rw [decide_eq_false ht, Bool.false_and, Bool.false_and]

/-- **The phase tail of the generic ML-DSA-44 matrix kernel** (with BYTE): from the memory `memP y m0` where L17a's
    `matrix44_mphase` leaves it (any stack), it returns the 192 bytes `w1Bytes44 y` with the mask at calldata 0x3c28. -/
theorem mphase44_spec (y : Nat → Nat → Nat) (m0 : Nat → Nat) (hm0 : ∀ a, m0 a < 256) (cd : Nat → UInt8)
    (st : List Nat) :
    runB cd L17a.mphase44 (.running ⟨st, L12d.memP y m0⟩) = .returned (w1Bytes44 y (cdword cd 0x3c28)) := by
  rw [phase_run]
  unfold w1Bytes44
  refine congrArg _ (List.map_congr_left fun x hx => ?_)
  apply byte44 y _ (L12d.memP_lt y m0 hm0) _ x (List.mem_range.mp hx)
  · intro i hi
    have := L12d.memP_get y m0 (2 * (i % 4)) (i / 4) (by omega) (by omega)
    unfold slotAddr at this
    rw [← this]; congr 1; omega
  · intro i hi
    have := L12d.memP_get y m0 (2 * (i % 4) + 1) (i / 4) (by omega) (by omega)
    unfold slotAddr at this
    rw [← this]; congr 1; omega

end L17c
