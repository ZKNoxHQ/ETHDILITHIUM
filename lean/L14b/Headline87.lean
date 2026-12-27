/- SPDX-License-Identifier: MIT
   L14b: the headline theorem of DFQ87X2 (ML-DSA-87), as L5j's `dfq44x2_correct` for DFQ44X2.

   **`dfq87x2_correct`**: for a DFQ87X2 deployed by its constructor (`CtorCtx`, `Returns`, L14b/Deploy87.lean),
   installed (`Installed`) and called (`RunsCode`) in a world whose calls run the callee's code
   (L10's `CallModelD`), whose EXTCODECOPY/EXTCODESIZE read the code (`ExtCodeOf`, `ExtSizeOf`), whose SHAKE
   helper is L2's image (`hH`, `hhuge`), whose key is registered (`KeyReg87`, `hkey`, `hpk`) and whose
   calldata encodes `msg`, `sig` (`Abi3`, `hml`, `hm`, `hs`):

     the call returns the success word  ⇔  FIPS 204 ML-DSA.Verify accepts (`FIPS204.Verdict .l87`)
                                         ⇔  Anthropic's ML_DSA.Verify accepts (L7 `AVerify .l87`),

   under the side condition `hc` of L5k's one-block verify theorem (SampleInBall of the signature's
   commitment hash succeeds within one SHAKE block). The hint decoder is no longer a hypothesis (L14b/Bridge87).

   The theorem is proved generically (`dfq87x2_correct_of`) over a verify theorem `VerifyIff87 pk key P`
   with side condition `P sig`. -/
import L14b.World87
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L14b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns helperImg)
open MLDSA.KS.H87 (HostEnv87)
open L5j (ExtSizeOf)
open MLDSA.KS.Helper (shakeH)
open L10 (CallModelD selfOf)

/-- A verify theorem for DFQ87X2 at key `pk`/`key`, with side condition `P sig` on the signature: in every
    environment `HostEnv87 … shakeH …`, for calldata of `verify(bytes,bytes32,bytes)`, the success word is
    returned iff FIPS 204 accepts. -/
def VerifyIff87 (pk : Bytes) (key : Key) (P : Bytes → Prop) : Prop :=
  ∀ (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8), HostEnv87 E xs key shakeH impl helper hash fw T callee addr dir →
  ∀ (po so : Nat) (msg sig : Bytes), Abi3 E po so sig.length → msg.length = 32 →
    (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) → SigAt E.toEnv.cd (4 + so + 32) sig → P sig →
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true)

/-- The one-block side condition of L5k's verify theorem. -/
def OneBlock87 (sig : Bytes) : Prop :=
  (FIPS204.SampleInBall .l87 (FIPS204.shake 0 1) (FIPS204.sigDecode .l87 sig).1).isSome

/-- L5k's one-block verify theorem, unconditional by L14b's bridge (via `dfq87x2_verdict_iffH`) as a `VerifyIff87`. -/
theorem verifyIff87_oneBlock (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592) :
    VerifyIff87 pk key OneBlock87 :=
  fun E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm hs hc =>
    MLDSA.KS.L14b.dfq87x2_verdict_iffH pk key hkey hpk E xs impl helper hash fw T callee addr dir X po so msg sig A hml hm hs hc

/-- **DFQ87X2 is correct, generic in the verify theorem.** -/
theorem dfq87x2_correct_of (pk : Bytes) (key : Key) (P : Bytes → Prop) (hV : VerifyIff87 pk key P)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87 E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hP : P sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l87 pk msg sig [] = some true) := by
  have X := deployed_env87 key C helper D out T hret W hW E xs hE CM hX hXS hhash hH hhuge addr dir K
  have I := hV E xs C.self helper (C.codehash helper) C.self T (selfOf CM) addr dir X po so msg sig A hml hm hs hP
  exact ⟨I, I.trans (L7.verdict_iff .l87 pk msg sig [] (Nat.zero_le _) true)⟩

/-- **DFQ87X2 is correct: `verify(bytes,bytes32,bytes)` of the deployed contract returns the success word if
    and only if FIPS 204 ML-DSA-87.Verify accepts, if and only if Anthropic's ML_DSA.Verify accepts** (message
    `msg`, signature `sig`, empty context, public key `pk` registered as `key`), under L5k's one-block side
    condition `hc`.

    Hypotheses: the key (`hkey`, `hpk`); the deployment (`D`, `hret`); the world (`hW`, `hE`, `CM`, `hX`,
    `hXS`, `hhash`); the helper (`hH`, `hhuge`); the key registration (`K`); the calldata (`A`, `hml`, `hm`,
    `hs`); the one-block condition `hc`. Non-vacuity: L14b/Witness87.lean. -/
theorem dfq87x2_correct (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg87 E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : (FIPS204.SampleInBall .l87 (FIPS204.shake 0 1) (FIPS204.sigDecode .l87 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l87 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l87 pk msg sig [] = some true) :=
  dfq87x2_correct_of pk key OneBlock87 (verifyIff87_oneBlock pk key hkey hpk) C helper D out T hret W hW E xs hE CM
    hX hXS hhash hH hhuge addr dir K po so msg sig A hml hm hs hc

end L14b
