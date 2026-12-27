/- SPDX-License-Identifier: MIT
   DFQ65G3 `verify(bytes,bytes32,bytes)` against the base model with its SHAKE256 and against FIPS 204
   ML-DSA.Verify, for one block (136 bytes) of challenge stream (Host/ShakeLink.lean and
   Host/Nist.lean for DFQ65X2, at n = 0).

   With one block of challenge stream, `fips blocksA 1` is the XOF of the helper `shakeK` in the sense of
   `XofOf` (`xofOf_fips1_3`): the hashes are prefixes of shakeK and the tape of the challenge is shakeK
   of c̃. The statements hold for the challenges that SampleInBall draws within this block; a challenge
   that needs more of the stream goes through the refill of the host (`_refillBallM`), which these
   statements do not cover.

   dfq65g3_verify_fips1, dfq65g3_verify_nist1, dfq65g3_verify_accept_nist1: the verdict.
   dfq65g3_verify_sound_fips1, dfq65g3_verify_sound_nist1: an accepting run. -/
import MLDSA.KS.HostG3.Total
import MLDSA.KS.Host.Nist

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (selector)

/-- With one block of challenge stream, `fips` is the XOF of the helper `shakeK`. -/
theorem xofOf_fips1_3 (blocksA : Nat) : XofOf (fips blocksA 1) shakeK where
  h64 := (xofN_fips blocksA 0).h64
  h48 := (xofN_fips blocksA 0).h48
  tape ct := by
    rw [(xofN_fips blocksA 0).tape ct]
    simp [tapeN, blocks]

/-- `verify(bytes,bytes32,bytes)` of DFQ65G3 returns the verdict of `verifyNoble` with the XOF `fips`
    and one block of challenge stream. -/
theorem dfq65g3_verify_fips1 (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA 1) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l65 (fips blocksA 1) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65g3_verify_noble (fips blocksA 1) shakeK (xofOf_fips1_3 blocksA) pk key hkey E impl helper callee addr dir X
    po so msg sig A hml hm hs b hb

/-- An accepting run of `verify(bytes,bytes32,bytes)` of DFQ65G3: `verifyNoble` with the XOF `fips` and
    one block of challenge stream does not reject the message and signature read in the calldata. -/
theorem dfq65g3_verify_sound_fips1 (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA 1) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      verifyNoble .l65 (fips blocksA 1) pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false :=
  dfq65g3_verify_sound_noble (fips blocksA 1) shakeK (xofOf_fips1_3 blocksA) pk key hkey E impl helper callee addr dir
    X hsel h4 hsz hok

/-- `verify(bytes,bytes32,bytes)` of DFQ65G3 returns the verdict of FIPS 204 ML-DSA.Verify (Algorithm 3,
    empty context) on SHAKE128 and SHAKE256 of FIPS 202, when SampleInBall ends within one block. -/
theorem dfq65g3_verify_nist1 (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA 1) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA 1) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65g3_verify_fips1 blocksA pk key hkey E impl helper callee addr dir X po so msg sig A hml hm hs b
    ((fips_eq_noble blocksA 1 pk msg sig [] key hkey hpk hc).symm.trans hb)

/-- `verify(bytes,bytes32,bytes)` of DFQ65G3 returns the success word on every signature that FIPS 204
    accepts with one block of challenge stream. -/
theorem dfq65g3_verify_accept_nist1 (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA 1) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA 1) pk msg sig [] = some true) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict true), m'), buf') :=
  dfq65g3_verify_fips1 blocksA pk key hkey E impl helper callee addr dir X po so msg sig A hml hm hs true
    (noble_of_fips_accept blocksA 1 pk msg sig [] hb)

/-- An accepting run of `verify(bytes,bytes32,bytes)` of DFQ65G3: FIPS 204 ML-DSA.Verify accepts the
    message and signature read in the calldata once SampleInBall ends on it within one block. -/
theorem dfq65g3_verify_sound_nist1 (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA 1) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW)))
    (hpk : pk.length = 1952) :
    ∃ po so, Abi3 E po so 3309 ∧
      ((FIPS204.SampleInBall .l65 (FIPS204.shake blocksA 1)
          (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome →
        FIPS204.Verify .l65 (FIPS204.shake blocksA 1) pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) []
          = some true) := by
  obtain ⟨po, so, hA, hne⟩ := dfq65g3_verify_sound_fips1 blocksA pk key hkey E impl helper callee addr dir
    X hsel h4 hsz hok
  exact ⟨po, so, hA, fun hc =>
    fips_accept_of_noble blocksA 1 pk _ _ [] key hkey hpk (Nat.zero_le _) hc hne⟩

end MLDSA.KS.Host
