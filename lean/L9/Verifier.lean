/- SPDX-License-Identifier: MIT
   L9 finding: L6b's hypothesis `VerifierCall` (Wire/VBase.lean) is unsatisfiable, so the theorems that take
   it (`wire_frontend{44,65,87}_nist`, `wire_frontend{44,65,87}_sound` and the `verify*_model` lemmas) are
   vacuous as stated.

   `VerifierCall E v p x y err a b` prescribes `E.toEnv.call v (verifyInput blob digest sig)` for every
   `blob`, `digest`, `sig : Bytes`. `verifyInput` writes the lengths of blob and sig as 32-byte words
   (`wbytes`, i.e. modulo 2^256), so it is not injective on lists of length ≥ 2^256, which exist in the
   logic. With N = 2^256, σ = p.sigBytes, Y = N - 32 zero bytes and W = wbytes σ:
     input 1: blob = [],      sig = Y ++ W ++ 0^σ   (length N + σ)
     input 2: blob = W ++ Y,  sig = 0^σ            (blob of length N)
   give the same `verifyInput` (`verifyInput_collision`), but `walletCall` answers `.code 0xffffffff` on
   the first (wrong signature length) and `.badPubKeyBlob` on the second (wrong blob shape); after
   `replyOut` one is `some _`, the other `none` (`verifierCall_unsat`).

   A satisfiable form restricts `spec` to the inputs a call can carry, e.g. `blob.length < 2^32 →
   sig.length < 2^32 → …` (the front end's own bound `hs : sig.length < 2^32`); with lengths below 2^256
   `verifyInput` is injective. -/
import MLDSA.KS.Wire.VBase
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L9
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Wire

theorem wbytes_add_pow (n : Nat) : wbytes (n + 2 ^ 256) = wbytes n := by
  unfold wbytes
  apply List.map_congr_left
  intro j hj
  have hj' : j < 32 := List.mem_range.1 hj
  have e : 2 ^ 256 = 256 ^ (31 - j) * (256 * 256 ^ j) := by
    rw [← Nat.pow_succ', ← Nat.pow_add, show 31 - j + (j + 1) = 32 by omega]
  rw [e, Nat.add_mul_div_left _ _ (Nat.pow_pos (by decide : 0 < 256)), Nat.add_mul_mod_self_left]

theorem wbytes_lt (n : Nat) : ∀ v ∈ wbytes n, v < 256 := by
  intro v hv
  unfold wbytes at hv
  obtain ⟨j, _, rfl⟩ := List.mem_map.1 hv
  exact Nat.mod_lt _ (by decide)

theorem map_toNat_ofNat (L : List Nat) (h : ∀ v ∈ L, v < 256) : (L.map UInt8.ofNat).map UInt8.toNat = L := by
  rw [List.map_map]
  conv => rhs; rw [← List.map_id L]
  apply List.map_congr_left
  intro v hv
  show (UInt8.ofNat v).toNat = v
  rw [MLDSA.KS.Evm.u8]
  exact Nat.mod_eq_of_lt (h v hv)

theorem ceil32_add (n : Nat) : ceil32 (2 ^ 256 + n) = 2 ^ 256 + ceil32 n := by
  unfold ceil32
  have e : 2 ^ 256 = 32 * 2 ^ 251 := by decide
  rw [e, Nat.add_assoc, Nat.mul_comm 32 (2 ^ 251), Nat.add_comm (2 ^ 251 * 32), Nat.add_mul_div_right _ _ (by decide),
    Nat.add_mul, Nat.add_comm]

/-- The two calldatas of the collision. -/
def zeros (n : Nat) : Bytes := List.replicate n 0
def wB (σ : Nat) : Bytes := (wbytes σ).map UInt8.ofNat
def sig1 (σ : Nat) : Bytes := zeros (2 ^ 256 - 32) ++ (wB σ ++ zeros σ)
def blob2 (σ : Nat) : Bytes := wB σ ++ zeros (2 ^ 256 - 32)

theorem zeros_toNat (n : Nat) : (zeros n).map UInt8.toNat = List.replicate n 0 := by
  simp [zeros, List.map_replicate]

theorem wB_toNat (σ : Nat) : (wB σ).map UInt8.toNat = wbytes σ := map_toNat_ofNat _ (wbytes_lt σ)

theorem wB_length (σ : Nat) : (wB σ).length = 32 := by simp [wB, wbytes_length]

theorem pow_ge : 32 ≤ 2 ^ 256 := by decide

theorem sig1_length (σ : Nat) : (sig1 σ).length = 2 ^ 256 + σ := by
  simp only [sig1, zeros, List.length_append, List.length_replicate, wB_length]
  have := pow_ge
  omega

theorem blob2_length (σ : Nat) : (blob2 σ).length = 2 ^ 256 := by
  simp only [blob2, zeros, List.length_append, List.length_replicate, wB_length]

/-- **`verifyInput` collides** on the two calldatas. -/
theorem verifyInput_collision (σ : Nat) (d : List Nat) :
    verifyInput (([] : Bytes).map UInt8.toNat) d ((sig1 σ).map UInt8.toNat) =
      verifyInput ((blob2 σ).map UInt8.toNat) d ((zeros σ).map UInt8.toNat) := by
  have l1 : ((sig1 σ).map UInt8.toNat).length = 2 ^ 256 + σ := by rw [List.length_map, sig1_length]
  have l2 : ((blob2 σ).map UInt8.toNat).length = 2 ^ 256 := by rw [List.length_map, blob2_length]
  have l3 : ((zeros σ).map UInt8.toNat).length = σ := by simp [zeros]
  unfold verifyInput
  rw [l1, l2, l3]
  simp only [List.map_nil, List.length_nil, Nat.add_zero]
  rw [show 128 + 2 ^ 256 = 128 + 2 ^ 256 from rfl, wbytes_add_pow 128,
    show (2 : Nat) ^ 256 = 0 + 2 ^ 256 by rw [Nat.zero_add], wbytes_add_pow 0, Nat.zero_add,
    show 0 + 2 ^ 256 + σ = σ + 2 ^ 256 by omega, wbytes_add_pow σ,
    show σ + 2 ^ 256 = 2 ^ 256 + σ by omega, ceil32_add,
    show 2 ^ 256 + ceil32 σ - (2 ^ 256 + σ) = ceil32 σ - σ by omega]
  simp only [sig1, blob2, List.map_append, wB_toNat, List.nil_append, List.append_assoc]

theorem blobBytes_lt (p : Level) : p.blobBytes < 2 ^ 256 := by cases p <;> decide

/-- **`VerifierCall` is unsatisfiable**, for every frame, address, level, budgets and phase parameters. -/
theorem verifierCall_unsat (E : Env3) (v : Nat) (p : Level) (x y : Nat) (err : PhaseError) (a b : Nat)
    (V : VerifierCall E v p x y err a b) : False := by
  let d : Digest := ⟨zeros 32, by simp [zeros]⟩
  have h1 := V.spec [] d (sig1 p.sigBytes)
  have h2 := V.spec (blob2 p.sigBytes) d (zeros p.sigBytes)
  rw [verifyInput_collision, h2] at h1
  have w1 : walletCall p (fips x y) [] d (sig1 p.sigBytes) err a b = some (walletCode false) := by
    unfold walletCall
    rw [if_pos (by rw [sig1_length]; have := pow_ge; omega)]
  have w2 : walletCall p (fips x y) (blob2 p.sigBytes) d (zeros p.sigBytes) err a b = some .badPubKeyBlob := by
    unfold walletCall
    have hs : (zeros p.sigBytes).length = p.sigBytes := by simp [zeros]
    have hb : shape p (blob2 p.sigBytes) = false := by
      unfold shape
      have : decide ((blob2 p.sigBytes).length = p.blobBytes) = false := by
        rw [blob2_length]; exact decide_eq_false (by have := blobBytes_lt p; omega)
      simp only [this, Bool.false_and]
    rw [if_neg (by rw [hs]; exact fun h => h rfl), if_pos hb]
  rw [w1, w2] at h1
  simp [replyOut, walletCode] at h1

end L9
