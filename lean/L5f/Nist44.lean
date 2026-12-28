/- SPDX-License-Identifier: MIT
   `verify(bytes,bytes32,bytes)` of DFQ44X2 against the Noble model with its SHAKE256 (`fips blocksA 1`)
   and against FIPS 204 ML-DSA.Verify on SHAKE128/SHAKE256 of FIPS 202 (`FIPS204.shake blocksA 1`),
   ported from MLDSA/KS/Host/ShakeLink.lean and MLDSA/KS/Host/Nist.lean.

   The host of DFQ44X2 is proved here on its one-block path: the challenge is drawn from the first
   136 bytes of SHAKE256(c̃) (8 sign bytes, 128 candidates). Hence the budget of the challenge stream
   is one block (`blocksC = 1`); the refill path of the host (more than 128 candidates) is not covered.

   xof44_fips: `fips blocksA 1` is the XOF of the helper `shakeK` (XofOf44).
   dfq44x2_verify_fips: the frame returns the verdict of `verifyNoble .l44 (fips blocksA 1)`.
   dfq44x2_verify_nist: the frame returns the verdict of `FIPS204.Verify .l44 (FIPS204.shake blocksA 1)`,
     for a public key of 1312 bytes on which SampleInBall of FIPS 204 ends within the first block.
   dfq44x2_verify_accept_nist: the same for b = true, with no extra hypothesis.
   dfq44x2_verify_iff: the frame returns the success word iff FIPS 204 accepts (under the hypotheses of
     dfq44x2_verify_nist). -/
import L5f.Verify44
import MLDSA.KS.Host.Nist

set_option autoImplicit false

namespace MLDSA.KS.H44
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict shakeK keccakF squeeze absorb squeeze_take map_ofNat_toNat shake256_shakeP
  fips_hash fips_ball shake256_tape tapeN blocks)

/-- The XOF `fips blocksA 1` of the base model is the XOF of the helper `shakeK`, one block of tape. -/
theorem xof44_fips (blocksA : Nat) : XofOf44 (fips blocksA 1) shakeK where
  h64 I := by
    rw [fips_hash, show shakeK (I.map UInt8.toNat) = squeeze (absorb keccakF (I.map UInt8.toNat)) 136 from rfl,
      squeeze_take _ 64 136 (by decide), ← map_ofNat_toNat (shake256 I 64), shake256_shakeP I 64 (by decide)]
    rfl
  h32 I := by
    rw [fips_hash, show shakeK (I.map UInt8.toNat) = squeeze (absorb keccakF (I.map UInt8.toNat)) 136 from rfl,
      squeeze_take _ 32 136 (by decide), ← map_ofNat_toNat (shake256 I 32), shake256_shakeP I 32 (by decide)]
    rfl
  tape ct := by
    have e := shake256_tape ct 0
    rw [show tapeN shakeK keccakF 0 (ct.map UInt8.toNat) = shakeK (ct.map UInt8.toNat) by
      simp [tapeN, blocks]] at e
    rw [fips_ball, ← e, map_ofNat_toNat]

/-- `verify(bytes,bytes32,bytes)` of DFQ44X2 returns the verdict of `verifyNoble .l44` with the XOF
    `fips blocksA 1`. -/
theorem dfq44x2_verify_fips (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l44 (fips blocksA 1) pk = some key) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key shakeK impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l44 (fips blocksA 1) pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq44x2_verify_noble (fips blocksA 1) shakeK (xof44_fips blocksA) pk key hkey E xs impl helper hash fw T callee
    addr dir X po so msg sig A hml hm hs b hb

/-- FIPS 204 and the Noble model at the same budgets, for the key expanded by the model (level .l44). -/
theorem fips_eq_noble44 (blocksA blocksC : Nat) (pk msg sig ctx : Bytes) (key : Key)
    (hkey : expandNoble .l44 (fips blocksA blocksC) pk = some key) (hpk : pk.length = 1312)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake blocksA blocksC) (FIPS204.sigDecode .l44 sig).1).isSome) :
    FIPS204.Verify .l44 (FIPS204.shake blocksA blocksC) pk msg sig ctx =
      verifyNoble .l44 (fips blocksA blocksC) pk msg sig ctx := by
  rw [← fips_standard] at hc ⊢
  apply FIPS204.verify_eq_noble _ _ _ _ _ _ hpk
  refine ⟨?_, hc⟩
  rw [FIPS204.pkDecode_rho]
  rw [FIPS204.expandNoble_eq] at hkey
  cases hA : FIPS204.ExpandA .l44 (fips blocksA blocksC) (pk.take 32) with
  | none => rw [hA] at hkey; exact absurd hkey (by simp)
  | some A => rfl

/-- `verify(bytes,bytes32,bytes)` of DFQ44X2 returns the verdict of FIPS 204 ML-DSA.Verify (Algorithm 3,
    empty context) on SHAKE128 and SHAKE256 of FIPS 202, when SampleInBall ends within the first block of
    SHAKE256(c̃). -/
theorem dfq44x2_verify_nist (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l44 (fips blocksA 1) pk = some key) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key shakeK impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hpk : pk.length = 1312)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l44 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l44 (FIPS204.shake blocksA 1) pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfq44x2_verify_fips blocksA pk key hkey E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm hs b
    ((fips_eq_noble44 blocksA 1 pk msg sig [] key hkey hpk hc).symm.trans hb)

/-- An acceptance of FIPS 204 (with one block of challenge stream) is returned as the success word;
    no hypothesis on the key length or on SampleInBall. -/
theorem dfq44x2_verify_accept_nist (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l44 (fips blocksA 1) pk = some key) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key shakeK impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hb : FIPS204.Verify .l44 (FIPS204.shake blocksA 1) pk msg sig [] = some true) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict true)) := by
  rw [← fips_standard] at hb
  exact dfq44x2_verify_fips blocksA pk key hkey E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm hs
    true ((FIPS204.accept_iff _ _ _ _ _ _).mp hb)

/-- The success word and the failure word differ. -/
theorem verdict_ne : verdict true ≠ verdict false := by decide

/-- Under the hypotheses of dfq44x2_verify_nist with a verdict of FIPS 204, the frame returns the
    success word if and only if FIPS 204 accepts. -/
theorem dfq44x2_verify_iff (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l44 (fips blocksA 1) pk = some key) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv44 E xs key shakeK impl helper hash fw T callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hpk : pk.length = 1312)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l44 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l44 (FIPS204.shake blocksA 1) pk msg sig [] = some b) :
    Ends5 E xs (.ret (verdict true)) ↔ b = true := by
  have R := dfq44x2_verify_nist blocksA pk key hkey E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm
    hs hpk hc b hb
  have Rb : Ends5 E xs (.ret (verdict b)) := ends5_of E xs _ R
  constructor
  · intro h
    have e := ends5_unique E xs _ _ h Rb trivial trivial
    cases b with
    | true => rfl
    | false => exact absurd (Res.ret.inj e) verdict_ne
  · intro h
    subst h
    exact Rb

end MLDSA.KS.H44
