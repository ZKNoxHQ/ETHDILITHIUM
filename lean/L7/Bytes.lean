/- SPDX-License-Identifier: MIT -/
import L7.Shake
import MLDSA.Fips204
import Standards.Fips204.Lemmas
import MLDSA.Nist.Ntt

/-!
# L7.2: bytes, bits, H and G

ZKNOX writes a byte as a `UInt8`, Anthropic as a `BitVec 8`; `bvs` maps one byte string to the other.
Algorithms 9 to 13 of ZKNOX are compared with the conversions of Anthropic, then H and G of Section 3.7.
-/

namespace L7

open Standards

/-- A ZKNOX byte as an Anthropic byte. -/
def bv (b : UInt8) : Byte := b.toBitVec

/-- A ZKNOX byte string as an Anthropic byte string. -/
def bvs (s : MLDSA.Bytes) : Standards.Bytes := s.map bv

theorem bv_inj {a b : UInt8} (h : bv a = bv b) : a = b := UInt8.toBitVec_inj.mp h

theorem bvs_inj : ∀ {s t : MLDSA.Bytes}, bvs s = bvs t → s = t
  | [], [], _ => rfl
  | a :: s, b :: t, h => by
    simp only [bvs, List.map_cons, List.cons.injEq] at h
    rw [bv_inj h.1, bvs_inj h.2]
  | [], _ :: _, h => by simp [bvs] at h
  | _ :: _, [], h => by simp [bvs] at h

@[simp] theorem bvs_append (s t : MLDSA.Bytes) : bvs (s ++ t) = bvs s ++ bvs t := List.map_append
@[simp] theorem bvs_length (s : MLDSA.Bytes) : (bvs s).length = s.length := List.length_map _
theorem bvs_take (s : MLDSA.Bytes) (n : Nat) : bvs (s.take n) = (bvs s).take n := List.map_take ..
theorem bvs_drop (s : MLDSA.Bytes) (n : Nat) : bvs (s.drop n) = (bvs s).drop n := List.map_drop ..
theorem toNat_bv (b : UInt8) : (bv b).toNat = b.toNat := rfl

theorem integerToBits_byte : ∀ n : Fin 256,
    MLDSA.FIPS204.IntegerToBits n.val 8 = (bitsLsb (BitVec.ofNat 8 n.val)).toList := by
  decide +kernel

theorem bitsLsb_bv (b : UInt8) : MLDSA.FIPS204.IntegerToBits b.toNat 8 = (bitsLsb (bv b)).toList := by
  have h := integerToBits_byte ⟨b.toNat, b.toNat_lt⟩
  rw [h]
  congr
  apply BitVec.eq_of_toNat_eq
  simp [bv]

/-- Algorithm 13 of ZKNOX is the bit order of Anthropic's bytes. -/
theorem BytesToBits_eq (s : MLDSA.Bytes) : MLDSA.FIPS204.BytesToBits s = bitsOfBytesLsb (bvs s) := by
  unfold MLDSA.FIPS204.BytesToBits bitsOfBytesLsb bvs
  rw [List.flatMap_map]
  exact MLDSA.FIPS204.flatMap_congr _ _ _ fun b _ => bitsLsb_bv b

/-- Algorithm 13 of the two transcriptions. -/
theorem BytesToBits_eq' (s : MLDSA.Bytes) :
    MLDSA.FIPS204.BytesToBits s = (Fips204.BytesToBits (bvs s)).toList := by
  rw [BytesToBits_eq, Fips204.BytesToBits_eq]

theorem BitsToInteger_eq (y : List Bool) (c : Nat) :
    MLDSA.FIPS204.BitsToInteger y c = natOfBitsLsb (y.take c) := by
  unfold MLDSA.FIPS204.BitsToInteger natOfBitsLsb
  congr 1
  funext b x
  omega

theorem BitsToBytes_eq {n : Nat} (X : Vector Bool (8 * n)) :
    bvs (MLDSA.FIPS204.BitsToBytes X.toList) = (bytesOfBitsLsb X).toList := by
  unfold MLDSA.FIPS204.BitsToBytes bvs
  rw [List.map_map]
  apply List.ext_getElem (by simp; omega)
  intro i h1 h2
  have hi : i < n := by simpa using h2
  simp only [List.getElem_map, List.getElem_range, Function.comp, Vector.getElem_toList, bytesOfBitsLsb,
    Vector.getElem_ofFn]
  rw [BitsToInteger_eq]
  have e : (List.drop (8 * i) X.toList).take 8 = (Vector.ofFn fun j : Fin 8 => X[8 * i + j.val]).toList := by
    apply List.ext_getElem (by simp; omega)
    intro j h1 h2
    simp
  rw [e]
  apply BitVec.eq_of_toNat_eq
  simp [bv]

/-- H of the two transcriptions (Section 3.7), on bit strings. -/
theorem H_bits_eq (str : List Bool) (ℓ : Nat) :
    bvs (MLDSA.FIPS204.BitsToBytes (MLDSA.FIPS202.SHAKE256 str (8 * ℓ))) = (Fips204.H.bits str ℓ).toList := by
  rw [L7.Shake.shake256_eq, Fips204.H.bits, Fips204.SHAKE256, Fips202.Functions.text_SHAKE256]
  rw [← BitsToBytes_eq]
  rfl

/-- H of the two transcriptions (Section 3.7). -/
theorem H_eq (str : MLDSA.Bytes) (ℓ : Nat) :
    bvs (MLDSA.FIPS204.H str ℓ) = (Fips204.H (bvs str) ℓ).toList := by
  rw [MLDSA.FIPS204.H, H_bits_eq, BytesToBits_eq]
  rfl

/-- G of the two transcriptions (Section 3.7). -/
theorem G_eq (str : MLDSA.Bytes) (ℓ : Nat) :
    bvs (MLDSA.FIPS204.G str ℓ) = (Fips204.G (bvs str) ℓ).toList := by
  rw [MLDSA.FIPS204.G, L7.Shake.shake128_eq, Fips204.G, Fips204.SHAKE128, Fips202.Functions.text_SHAKE128,
    BytesToBits_eq, ← BitsToBytes_eq]
  rfl

end L7
