/- SPDX-License-Identifier: MIT
   L5j: the headline theorem of DFQ44X2 (ML-DSA-44), as L10's `dfq65x2_correct` for DFQ65X2.

   **`dfq44x2_correct`**: for a DFQ44X2 deployed by its constructor (`CtorCtx`, `Returns`, L5j/Deploy.lean),
   installed (`Installed`) and called (`RunsCode`) in a world whose calls run the callee's code
   (L10's `CallModelD`), whose EXTCODECOPY/EXTCODESIZE read the code (`ExtCodeOf`, `ExtSizeOf`), whose SHAKE
   helper is L2's image (`hH`, `hhuge`), whose key is registered (`KeyReg44`, `hkey`, `hpk`) and whose
   calldata encodes `msg`, `sig` (`Abi3`, `hml`, `hm`, `hs`):

     the call returns the success word  ⇔  FIPS 204 ML-DSA.Verify accepts (`FIPS204.Verdict .l44`)
                                         ⇔  Anthropic's ML_DSA.Verify accepts (L7 `AVerify .l44`),

   under the side condition `hc` of L5f's one-block verify theorem (SampleInBall of the signature's
   commitment hash succeeds within one SHAKE block).

   The theorem is proved generically (`dfq44x2_correct_of`) over a verify theorem `VerifyIff44 pk key P`
   with side condition `P sig`: when the refill path is proved (lot L5h), instantiate with `P := fun _ => True`
   (a one-line change of `dfq44x2_correct`). -/
import L5j.World
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L5j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns helperImg)
open MLDSA.KS.H44 (HostEnv44)
open MLDSA.KS.Helper (shakeH)
open L10 (CallModelD selfOf)

/-- A verify theorem for DFQ44X2 at key `pk`/`key`, with side condition `P sig` on the signature: in every
    environment `HostEnv44 … shakeH …`, for calldata of `verify(bytes,bytes32,bytes)`, the success word is
    returned iff FIPS 204 accepts. -/
def VerifyIff44 (pk : Bytes) (key : Key) (P : Bytes → Prop) : Prop :=
  ∀ (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8), HostEnv44 E xs key shakeH impl helper hash fw T callee addr dir →
  ∀ (po so : Nat) (msg sig : Bytes), Abi3 E po so sig.length → msg.length = 32 →
    (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) → SigAt E.toEnv.cd (4 + so + 32) sig → P sig →
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true)

/-- The one-block side condition of L5f's verify theorem. -/
def OneBlock44 (sig : Bytes) : Prop :=
  (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome

/-- L5f's one-block verify theorem (via `dfq44x2_verdict_iffH`) as a `VerifyIff44`. -/
theorem verifyIff44_oneBlock (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312) :
    VerifyIff44 pk key OneBlock44 :=
  fun E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm hs hc =>
    dfq44x2_verdict_iffH pk key hkey hpk E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm hs hc

/-- **DFQ44X2 is correct, generic in the verify theorem.** -/
theorem dfq44x2_correct_of (pk : Bytes) (key : Key) (P : Bytes → Prop) (hV : VerifyIff44 pk key P)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44 E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hP : P sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  have X := deployed_env44 key C helper D out T hret W hW E xs hE CM hX hXS hhash hH hhuge addr dir K
  have I := hV E xs C.self helper (C.codehash helper) C.self T (selfOf CM) addr dir X po so msg sig A hml hm hs hP
  exact ⟨I, I.trans (L7.verdict_iff .l44 pk msg sig [] (Nat.zero_le _) true)⟩

/-- **DFQ44X2 is correct: `verify(bytes,bytes32,bytes)` of the deployed contract returns the success word if
    and only if FIPS 204 ML-DSA-44.Verify accepts, if and only if Anthropic's ML_DSA.Verify accepts** (message
    `msg`, signature `sig`, empty context, public key `pk` registered as `key`), under L5f's one-block side
    condition `hc`.

    Hypotheses: the key (`hkey`, `hpk`); the deployment (`D`, `hret`); the world (`hW`, `hE`, `CM`, `hX`,
    `hXS`, `hhash`); the helper (`hH`, `hhuge`); the key registration (`K`); the calldata (`A`, `hml`, `hm`,
    `hs`); the one-block condition `hc`. Non-vacuity: L5j/Witness.lean. -/
theorem dfq44x2_correct (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44 E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  dfq44x2_correct_of pk key OneBlock44 (verifyIff44_oneBlock pk key hkey hpk) C helper D out T hret W hW E xs hE CM
    hX hXS hhash hH hhuge addr dir K po so msg sig A hml hm hs hc

end L5j
