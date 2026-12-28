import Standards.Fips204.Lemmas.Bits

/-! Algorithms 16 to 19 of FIPS 204: what they compute, and that they undo each other. Without Mathlib. -/
namespace Standards.Fips204

theorem lt_two_pow_bitlen (b : Nat) : b < 2 ^ bitlen b := Nat.lt_log2_self

/-- If `b + 1` is a power of 2, it is `2^(bitlen b)`. -/
theorem two_pow_bitlen {b e : Nat} (pos : 0 < b) (h : b + 1 = 2 ^ e) : 2 ^ bitlen b = b + 1 := by
  cases e with
  | zero => omega
  | succ e =>
    have := Nat.two_pow_pos e
    rw [h, bitlen, (Nat.log2_eq_iff (k := e) (by omega)).2 (by omega)]

/-- 256 numbers of `c` bits each, as bytes. -/
def pack (c : Nat) (w : Vector Nat 256) : 𝔹 (32 * c) :=
  (BitsToBytes (w.flatMap (IntegerToBits · c))).cast (by unfold ceilDiv; omega)

/-- The numbers that segments of `c` bits represent. -/
def unpack (c : Nat) (v : 𝔹 (32 * c)) : Vector Nat 256 :=
  .ofFn fun i => BitsToInteger (.ofFn fun j : Fin c => (BytesToBits v)[i.val * c + j]'(bit_lt v i j))

theorem unpack_lt (c v) (i : Nat) (hi : i < 256) : (unpack c v)[i] < 2 ^ c := by
  rw [unpack, Vector.getElem_ofFn]; exact BitsToInteger_lt _

private theorem bit_pack (c w) (t : Nat) (h : t < 256 * c) :
    (pack c w)[t / 8][t % 8] = (w[t / c]'(Nat.div_lt_of_lt_mul (by omega))).testBit (t % c) := by
  simp [pack, getElem_BitsToBytes, Nat.div_add_mod, h, Vector.getElem_flatMap]

theorem unpack_pack (c w) (i : Nat) (hi : i < 256) : (unpack c (pack c w))[i] = w[i] % 2 ^ c := by
  rw [← BitsToInteger_IntegerToBits, unpack, Vector.getElem_ofFn]
  congr 1; ext1 j hj
  have := bit_pack c w (i * c + j) (parts_lt ⟨i, hi⟩ ⟨j, hj⟩)
  simpa [Nat.mul_comm i c, Nat.mul_add_div (show 0 < c by omega), Nat.div_eq_of_lt hj, Nat.mod_eq_of_lt hj] using this

theorem pack_unpack (c v) : pack c (unpack c v) = v := by
  ext i hi j hj
  have pos : 0 < c := by omega
  have := bit_pack c (unpack c v) (8 * i + j) (by omega)
  rw [unpack, Vector.getElem_ofFn, testBit_BitsToInteger, dif_yes (Nat.mod_lt _ pos), Vector.getElem_ofFn,
    getElem_BytesToBits] at this
  simp only [Nat.div_add_mod', Nat.mul_add_div (show 0 < 8 by decide), Nat.div_eq_of_lt hj, Nat.mul_add_mod,
    Nat.mod_eq_of_lt hj, Nat.add_zero, Vector.getElem_toList] at this
  exact this

theorem SimpleBitPack_eq (w b h) : SimpleBitPack w b h = pack (bitlen b) (w.map (·.toNat)) := by
  simp only [SimpleBitPack, pack]; congr 2; ext1; simp [Vector.getElem_flatMap]

theorem BitPack_eq (w a b h) : BitPack w a b h = pack (bitlen (a + b)) (w.map fun x : Int => (b - x).toNat) := by
  simp only [BitPack, pack]; congr 2; ext1; simp [Vector.getElem_flatMap]

theorem SimpleBitUnpack_eq (b v) : SimpleBitUnpack b v = (unpack (bitlen b) v).map (↑·) := by
  ext1; simp [SimpleBitUnpack, unpack]

theorem BitUnpack_eq (a b v) : BitUnpack a b v = (unpack (bitlen (a + b)) v).map fun x : Nat => (b - x : Int) := by
  ext1; simp [BitUnpack, unpack]

/-- The range that Algorithm 18 states. -/
theorem SimpleBitUnpack_range (b v) : Within 0 (2 ^ bitlen b - 1) (SimpleBitUnpack b v) := fun i => by
  have := Int.ofNat_lt.2 (unpack_lt _ v i i.isLt)
  simp [SimpleBitUnpack_eq] at this ⊢; omega

theorem SimpleBitUnpack_range_of_pow {b e : Nat} (pos : 0 < b) (h : b + 1 = 2 ^ e) (v) :
    Within 0 b (SimpleBitUnpack b v) := fun i => by
  have := two_pow_bitlen pos h ▸ unpack_lt _ v i i.isLt
  simp [SimpleBitUnpack_eq]; omega

/-- The range that Algorithm 19 states. -/
theorem BitUnpack_range (a b v) : Within (b - 2 ^ bitlen (a + b) + 1) b (BitUnpack a b v) := fun i => by
  have := Int.ofNat_lt.2 (unpack_lt _ v i i.isLt)
  simp [BitUnpack_eq] at this ⊢; omega

theorem BitUnpack_range_of_pow {a b e : Nat} (pos : 0 < a + b) (h : a + b + 1 = 2 ^ e) (v) :
    Within (-a) b (BitUnpack a b v) := fun i => by
  have := two_pow_bitlen pos h ▸ unpack_lt _ v i i.isLt
  simp [BitUnpack_eq]; omega

/-- For `η = 2` and `η = 4`, the string of ones decodes to coefficients below `-η`. -/
theorem BitUnpack_malformed : ∀ η ∈ [2, 4], ¬Within (-(η : Nat)) η (BitUnpack η η (.replicate _ 255)) := by
  decide +kernel

theorem SimpleBitUnpack_SimpleBitPack (w b h) : SimpleBitUnpack b (SimpleBitPack w b h) = w := by
  ext1 i hi
  have := And.intro (h ⟨i, hi⟩) (lt_two_pow_bitlen b)
  simp only [Fin.getElem_fin] at this
  rw [SimpleBitUnpack_eq, SimpleBitPack_eq, Vector.getElem_map, unpack_pack, Vector.getElem_map,
    Nat.mod_eq_of_lt (by omega)]
  omega

theorem BitUnpack_BitPack (w a b h) : BitUnpack a b (BitPack w a b h) = w := by
  ext1 i hi
  have := And.intro (h ⟨i, hi⟩) (lt_two_pow_bitlen (a + b))
  simp only [Fin.getElem_fin] at this
  rw [BitUnpack_eq, BitPack_eq, Vector.getElem_map, unpack_pack, Vector.getElem_map, Nat.mod_eq_of_lt (by omega)]
  omega

theorem SimpleBitPack_SimpleBitUnpack (b v h) : SimpleBitPack (SimpleBitUnpack b v) b h = v := by
  refine (SimpleBitPack_eq ..).trans (.trans (congrArg _ ?_) (pack_unpack _ v))
  ext1; simp [SimpleBitUnpack_eq]

theorem BitPack_BitUnpack (a b v h) : BitPack (BitUnpack a b v) a b h = v := by
  refine (BitPack_eq ..).trans (.trans (congrArg _ ?_) (pack_unpack _ v))
  ext1; simp [BitUnpack_eq]; omega

private theorem unpack_inj {c} {v v' : 𝔹 (32 * c)} (e : ∀ i (hi : i < 256), (unpack c v)[i] = (unpack c v')[i]) :
    v = v' := by rw [← pack_unpack c v, Vector.ext e, pack_unpack]

theorem SimpleBitUnpack_inj {b v v'} (e : SimpleBitUnpack b v = SimpleBitUnpack b v') : v = v' :=
  unpack_inj fun i hi => by simpa [SimpleBitUnpack_eq, Int.natCast_inj] using congrArg (·[i]) e

theorem BitUnpack_inj {a b v v'} (e : BitUnpack a b v = BitUnpack a b v') : v = v' :=
  unpack_inj fun i hi => by have := congrArg (·[i]) e; simp [BitUnpack_eq] at this; omega

end Standards.Fips204
