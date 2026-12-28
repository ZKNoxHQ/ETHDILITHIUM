/- SPDX-License-Identifier: MIT
   L12f: the specification of the generic SHAKE helper (tests/generic/f1600_170.hex) in the shape of L2's
   `HelperCall` / L2d's `HelperCallB`.

   * `Helper170Spec Q hp`: the calls `Q hp` answer `shakeK I` (SHAKE256, 136 output bytes) on every input of
     bytes of length other than 800 and below 2^32 (L13: no statement about unbounded lengths), and the
     permutation `encState (keccakF S)` on the 800-byte encoding of 25 lanes;
   * `HelperCall170 E hp callee`: the frames `callee K` run the image with calldata K, and a return of such a frame
     (inputs below 2^32) is the answer of `E.toEnv.call hp K`;
   * `helper170_spec`: `HelperCall170 → Helper170Spec`;
   * `img170_isJD`: the jump destinations used by the proofs are JUMPDEST instructions of the image for the
     jump-destination analysis of the model (`isJD`), so a frame running the image as code satisfies `HCode`. -/
import L12f.Sponge170
import MLDSA.KS.Deploy.Model

set_option autoImplicit false

namespace L12f
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Helper MLDSA.KS.Host MLDSA.KS.Q

/-! The image as a byte list, and its jump destinations. -/

/-- The runtime code of the generic helper (23,299 bytes). -/
def img170 : List UInt8 := (List.range img170Len).map fun p => UInt8.ofNat (img170Byte p)

theorem img170_length : img170.length = 23299 := by simp [img170, img170Len]

theorem img170Byte_lt (p : Nat) : img170Byte p < 256 := Nat.mod_lt _ (by decide)

theorem img170_getD (p : Nat) (hp : p < img170Len) : (img170.getD p 0).toNat = img170Byte p := by
  unfold img170
  rw [List.getD_eq_getElem?_getD, List.getElem?_map, List.getElem?_range hp, Option.map_some, Option.getD_some,
    UInt8.toNat_ofNat', Nat.mod_eq_of_lt (img170Byte_lt p)]

theorem walk_congr (c1 c2 : Nat → Nat) (t : Nat) (hc : ∀ p, p ≤ t → c1 p = c2 p) :
    ∀ f pc, MLDSA.KS.Deploy.walk c1 f pc t = MLDSA.KS.Deploy.walk c2 f pc t
  | 0, _ => rfl
  | f + 1, pc => by
    unfold MLDSA.KS.Deploy.walk
    split
    · rfl
    · split
      · rfl
      · next h1 h2 => rw [hc pc (by omega)]; exact walk_congr c1 c2 t hc f _

/-- The jump destinations, decoded from pc 0 on the image (one walk each), hold JUMPDEST. -/
theorem jds170_walk : ∀ d ∈ jds170, MLDSA.KS.Deploy.walk img170Byte (d + 1) 0 d = true ∧ img170Byte d = 0x5b := by
  decide +kernel

theorem jds170_lt : ∀ d ∈ jds170, d < img170Len := by decide

/-- **The jump destinations of the proofs are valid** for any code that agrees with the image on its length. -/
theorem img170_isJD (code : Nat → Nat) (hc : ∀ p, p < img170Len → code p = img170Byte p) (d : Nat)
    (hd : d ∈ jds170) : MLDSA.KS.Deploy.isJD code d = true := by
  have hlt := jds170_lt d hd
  obtain ⟨w, b⟩ := jds170_walk d hd
  unfold MLDSA.KS.Deploy.isJD
  rw [walk_congr code img170Byte d (fun p hp => hc p (by omega)), w, hc d hlt, b]
  rfl

/-! The specification. -/

/-- **The specification of the generic helper at address `hp`**, for a call function `Q`. -/
structure Helper170Spec (Q : Nat → List Nat → Option (List Nat)) (hp : Nat) : Prop where
  shake : ∀ I : List Nat, (∀ v ∈ I, v < 256) → I.length < 2 ^ 32 → I.length ≠ 800 →
    Q hp I = some (shakeK I)
  perm : ∀ S : Nat → Nat, (∀ i, S i < 2 ^ 64) → Q hp (encState S) = some (encState (keccakF S))

/-- The calls of `E` to `hp` run the image (L2d's `HelperCallB` for the generic helper, bounded by 2^32). -/
structure HelperCall170 (E : Env3) (hp : Nat) (callee : List Nat → Env3) : Prop where
  cd : ∀ K, (callee K).toEnv.cd = cdOfL K
  size : ∀ K, (callee K).cdsize = K.length
  code : ∀ K, ∀ p, p < img170Len → (callee K).toEnv.code p = img170Byte p
  jd : ∀ K, ∀ d ∈ jds170, (callee K).toEnv.jd d = true
  ret : ∀ K B m' buf', K.length < 2 ^ 32 →
    Reach4 (callee K) ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') → E.toEnv.call hp K = some B

/-- **The generic helper meets its specification.** -/
theorem helper170_spec (E : Env3) (hp : Nat) (callee : List Nat → Env3) (X : HelperCall170 E hp callee) :
    Helper170Spec E.toEnv.call hp where
  shake I hI hn h800 := by
    have hE : HCode (callee I) jds170 := ⟨X.code I, X.jd I⟩
    obtain ⟨m', bb, h⟩ := helper170_shake (callee I) hE I hI (X.cd I) (X.size I) hn h800 0 [] 0
    exact X.ret I _ m' bb hn h
  perm S hS := by
    have hE : HCode (callee (encState S)) jds170 := ⟨X.code _, X.jd _⟩
    obtain ⟨m', bb, h⟩ := helper170_raw (callee (encState S)) hE S (fun i _ => hS i) (X.cd _)
      (by rw [X.size, encState_length]) 0 [] 0
    exact X.ret _ _ m' bb (by rw [encState_length]; decide) h

end L12f
