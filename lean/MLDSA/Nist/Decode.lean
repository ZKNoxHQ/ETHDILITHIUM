/- SPDX-License-Identifier: MIT -/
import MLDSA.Nist.Hint
import MLDSA.Nist.Ntt

/-!
pkDecode and sigDecode of FIPS 204 against the fields that the Noble model
reads in the public key and in the signature, and the parameter identities
between Table 1 and `Params.lean`.
-/
namespace MLDSA.FIPS204

/-- The derived quantities of the standard, in the names of `Params.lean`. -/
theorem derived (p : Level) :
    lambda p / 4 = p.ct ∧ bitlen (q - 1) - d = 10 ∧ 2 ^ d = 8192 ∧
    1 + bitlen (p.gamma1 - 1) = p.zBits ∧ bitlen (p.gamma1 - 1 + p.gamma1) = p.zBits ∧
    (q - 1) / (2 * p.gamma2) = p.m ∧ bitlen (p.m - 1) = p.wBits ∧
    pkLength p = p.pkBytes ∧ sigLength p = p.sigBytes := by
  cases p <;> decide

theorem getD_map_range {α : Type} (f : Nat → α) (n i : Nat) (d : α) (h : i < n) :
    ((List.range n).map f).getD i d = f i := by
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range h]
  rfl

theorem pkDecode_rho (p : Level) (pk : Bytes) : (pkDecode p pk).1 = pk.take 32 := rfl

/-- Coefficient n of t1[i] is field n of chunk i of the key. -/
theorem pkDecode_t1 (p : Level) (pk : Bytes) (i n : Nat) (hi : i < p.k) (hn : n < 256) :
    coeff ((pkDecode p pk).2.getD i #[]) n =
      (fieldN 10 (little ((pk.drop (32 + 320 * i)).take 320)) n : Nat) := by
  have hd := (derived p).2.1
  unfold pkDecode
  dsimp only
  rw [getD_map_range _ _ _ _ hi]
  unfold SimpleBitUnpack
  dsimp only
  rw [coeff_poly_lt _ _ hn, field_bits, bitsNat_BytesToBits, hd, Nat.mul_comm i]
  rfl

theorem sigDecode_c (p : Level) (sigma : Bytes) : (sigDecode p sigma).1 = sigma.take p.ct := by
  unfold sigDecode
  dsimp only
  rw [(derived p).1]

private theorem zBytes_eq (p : Level) : p.l * (32 * p.zBits) = zBytes p := by
  unfold zBytes
  rw [Nat.mul_comm 32 p.l, Nat.mul_assoc]

/-- Coefficient n of z[i] is γ1 minus field 256·i + n of the response. -/
theorem sigDecode_z (p : Level) (sigma : Bytes) (i n : Nat) (hi : i < p.l) (hn : n < 256) :
    coeff ((sigDecode p sigma).2.1.getD i #[]) n =
      (p.gamma1 : Int) - (fieldN p.zBits (fields p sigma) (256 * i + n) : Nat) := by
  obtain ⟨hct, _, _, hz1, hz2, _⟩ := derived p
  unfold sigDecode
  dsimp only
  rw [getD_map_range _ _ _ _ hi]
  unfold BitUnpack
  dsimp only
  rw [coeff_poly_lt _ _ hn, field_bits, bitsNat_BytesToBits, hz1, hz2, hct]
  have hchunk : (sigma.drop (p.ct + i * (32 * p.zBits))).take (32 * p.zBits) =
      (((sigma.drop p.ct).take (zBytes p)).drop (i * (32 * p.zBits))).take (32 * p.zBits) := by
    rw [List.drop_take, List.take_take, List.drop_drop, Nat.min_eq_left]
    rw [← zBytes_eq]
    have : (i + 1) * (32 * p.zBits) ≤ p.l * (32 * p.zBits) := Nat.mul_le_mul_right _ hi
    rw [Nat.succ_mul] at this
    omega
  rw [hchunk, field_chunk _ _ _ _ hn]
  rfl

/-- The hint field of a signature of the right length, decoded. -/
theorem sigDecode_h (p : Level) (sigma : Bytes) (hlen : sigma.length = p.sigBytes) :
    (sigDecode p sigma).2.2 = hintsNoble p (indices p sigma) (counts p sigma) := by
  obtain ⟨hct, _, _, hz1, _⟩ := derived p
  have hsize : sigma.length = p.ct + zBytes p + p.omega + p.k := by
    rw [hlen, Level.sigBytes, zBytes, Nat.mul_comm p.l 32]
  have hi : (indices p sigma).length = p.omega := by
    simp only [indices, List.length_take, List.length_drop]
    omega
  have hc : (counts p sigma).length = p.k := by
    simp only [counts, List.length_drop]
    omega
  have hy : (sigma.drop (p.ct + zBytes p)).take (p.omega + p.k) =
      indices p sigma ++ counts p sigma := by
    rw [List.take_of_length_le (by simp only [List.length_drop]; omega)]
    have h := (List.take_append_drop p.omega (sigma.drop (p.ct + zBytes p))).symm
    rw [List.drop_drop] at h
    exact h
  unfold sigDecode
  dsimp only
  rw [hz1, hct, zBytes_eq, hy]
  exact hintBitUnpack_eq p _ _ hi hc

end MLDSA.FIPS204
