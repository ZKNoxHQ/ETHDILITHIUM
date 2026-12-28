/- SPDX-License-Identifier: MIT
   L4e: the SHAKE256 helper of DFQ65G2/G3 as the code computes it, `shakeM J = shakeK (J.map (· % 256))` on every
   length (the inlined helper has no 800-byte route on the SHAKE path: L4e/UMain.lean), and the form of L4c's
   `Perm800` that the code can give: the link of the host's own sponge with H on 800 *bytes* only (`Perm800B`).

   Why L4c's chain is restated (L4e/ChainM2.lean, ChainM3.lean): L4c states its frame theorems with
   `HostEnvG … shakeK …` and `Perm800 … shakeK …`. The code of the helper reads its input with CALLDATACOPY
   (bytes), so a call on `marker ++ J` answers `shakeK (J.map (· % 256))`, which differs from `shakeK J` when an
   entry of J is ≥ 256; `HostEnvG.shake` quantifies over every `J : List Nat`, so it holds for `shakeM` and not
   for `shakeK`. With `H = shakeM`, `Perm800.link` (on every list of 800 naturals) fails for the same reason,
   while the proofs of L4c only use it on `(msgN …).map UInt8.toNat`, which are bytes. -/
import MLDSA.KS.Host.Ctx800
import MLDSA.KS.Host.Refill
import MLDSA.KS.Helper.S.Main2
import L1c.Complete

set_option autoImplicit false

namespace MLDSA.KS.Host.M
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Helper (map_mod_of_bytes toNat_bytes)

/-- What the SHAKE256 route of the inlined helper computes on the input J (behind the marker word). -/
def shakeM (I : List Nat) : List Nat := shakeK (I.map (· % 256))

theorem shakeM_bytes (I : List Nat) (hI : ∀ v ∈ I, v < 256) : shakeM I = shakeK I := by
  unfold shakeM; rw [map_mod_of_bytes I hI]

theorem shakeM_length (I : List Nat) : (shakeM I).length = 136 := shakeK_length _

theorem shakeM_lt (I : List Nat) : ∀ v ∈ shakeM I, v < 256 := shakeK_lt _

theorem xofN_shakeM (blocksA n : Nat) : XofN (fips blocksA (n + 1)) shakeM keccakF n where
  h64 I := by rw [shakeM_bytes _ (toNat_bytes I)]; exact (xofN_fips blocksA n).h64 I
  h48 I := by rw [shakeM_bytes _ (toNat_bytes I)]; exact (xofN_fips blocksA n).h48 I
  tape ct := by
    rw [(xofN_fips blocksA n).tape ct]
    unfold tapeN
    rw [shakeM_bytes _ (toNat_bytes ct)]

theorem tapeN_shakeM (n : Nat) (ct : List UInt8) :
    tapeN shakeM keccakF n (ct.map UInt8.toNat) = tapeN shakeK keccakF n (ct.map UInt8.toNat) := by
  unfold tapeN
  rw [shakeM_bytes _ (toNat_bytes ct)]

theorem fips_sample_of_tapeM (A n : Nat) (ct : Bytes) (c : Nat → Nat)
    (hc : sampleNoble .l65 (sgnOf (tapeN shakeM keccakF n (ct.map UInt8.toNat)))
      ((tapeN shakeM keccakF n (ct.map UInt8.toNat)).drop 8) = some c) :
    (FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1)) ct).isSome := by
  rw [tapeN_shakeM] at hc
  exact fips_sample_of_tape A n ct c hc

/-- `Perm800` with the link on 800 bytes only. -/
structure Perm800B (E : Env3) (H : List Nat → List Nat) (helper : Nat) (P : (Nat → Nat) → Nat → Nat) : Prop where
  perm : ∀ S, (∀ i, S i < 2^64) → E.toEnv.call helper (encState S) = some (encState (P S))
  lanes : ∀ S, (∀ i, S i < 2^64) → ∀ i, P S i < 2^64
  link : ∀ I, (∀ v ∈ I, v < 256) → I.length = 800 → (H I).take 64 = shakeP P I 64
  cdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0

theorem Perm800B.permEnv {E : Env3} {H : List Nat → List Nat} {helper : Nat} {P : (Nat → Nat) → Nat → Nat}
    (Y : Perm800B E H helper P) : PermEnv E helper P := ⟨Y.perm, Y.lanes, Y.cdz⟩

/-- `Perm800B` for `shakeM` from `PermEnv` (non-vacuity: any `PermEnv` gives one). -/
theorem perm800B_shakeM (E : Env3) (helper : Nat) (Y : PermEnv E helper keccakF) :
    Perm800B E shakeM helper keccakF :=
  ⟨Y.perm, Y.lanes, fun I hI _ => by rw [shakeM_bytes I hI]; exact squeeze_take _ 64 136 (by decide), Y.cdz⟩

end MLDSA.KS.Host.M
