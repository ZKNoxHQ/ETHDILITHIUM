/- SPDX-License-Identifier: MIT
   L16l: **the closed headlines of DFS44G3 / DFS44G3C** (`verify(bytes,bytes32,bytes)`), with no hypothesis on the
   code of the contract.

   Composition of
   * L16k: `hostEnvRM_S/C` (the hint parser from the code under `CallModelH`, the first-block tail `TailSpec` by
     `tailSpec_ofM` for the helper of the code on marked inputs, the root key contract `KeyEnv`);
   * L16j: `dfs44g3(c)_correct_fullR` (the refill branch `RefillSpecT` proved on the bytes by `refillSpecT_of`, with
     the tail in the raw mode `tail_refill`, the raw permutation from the code under `CallModelR`); its `TailEnvM`
     is the part of L16k's `KeyEnv` about the key contract and tr.

   What stays: the deployment (`CtorCtxG`, `Returns`, `Installed`, `RunsCode`), the self-call model restricted to
   the three kinds of inputs the host sends to itself (`CallModelM`: marked inputs, `CallModelH`: 116-byte inputs,
   `CallModelR`: encoded Keccak states; all three restrictions of L3c's `CallModelG`, see `_closed_G`), the root key
   contract (`KeyEnv`), the key registration (`hkey`, `hpk`), the calldata (`Abi3`, `hml`, `hm`, `hs`, and `hcdz`:
   calldata reads past CALLDATASIZE are zero).

   **The non-returning case.** The contract loops forever when no n-block SHAKE256 tape of c̃ supplies the 39
   draws of SampleInBall. The statements are exact about it:
   * `_closed`: success word ⇔ FIPS204.Verdict true ⇔ L7.AVerify = some true (`Ends5`: some run of the frame from
     its first byte ends with the success word);
   * `_closed_accept`: when FIPS accepts, the frame ends, and its only result is the success word;
   * `_closed_reject`: when FIPS rejects, no run of the frame ends with the success word (it returns another word,
     reverts, fails, or does not halt);
   * `_closed_reject_halts`: when FIPS rejects and some n-block tape supplies the challenge, the frame returns the
     failure word;
   * `fips_accept_tape`: on the FIPS-accept side there is always a tape that supplies the challenge (and on which
     the base model accepts), so the divergence never meets an accepting signature. -/
import L16j.Headline
import L16k.Final

set_option autoImplicit false
set_option linter.deprecated false

namespace L16l
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c
open MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict xofN keccakF key_at verify_lift)
open MLDSA.KS.H44 (core_xofN44 verify_of_core44 verdict_ne)
open L16d.H (hOf)
open L16i (CallModelM CallModelR HostEnvM hS)
open L16k (CallModelH KeyEnv)

/-! The tape on the FIPS-accept side. -/

/-- **An accepting signature has a terminating tape**: if FIPS 204 ML-DSA-44.Verify accepts (at some budget), then
    for some n the n-block SHAKE256 tape of the helper of the code (`hS`) supplies the 39 draws of the challenge,
    and the base model accepts on it. -/
theorem fips_accept_tape (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312) (msg sig : Bytes)
    (hb : FIPS204.Verdict .l44 pk msg sig [] true) :
    ∃ n, coreNoble .l44 (xofN (hOf hS) keccakF n) key msg sig [] = some true ∧
      ∃ c, sampleNoble .l44 (signs ((xofN (hOf hS) keccakF n).ball (sig.take 32)))
        (draws ((xofN (hOf hS) keccakF n).ball (sig.take 32))) = some c := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l44 a c pk msg sig [] key true hk hpk hb
  have hcore : coreNoble .l44 (xofN (hOf hS) keccakF n) key msg sig [] = some true := by
    rw [← core_xofN44 (fips A0 (n + 1)) (hOf hS) keccakF n (L16i.xofN44_hS A0 n)]
    exact MLDSA.KS.H44.verify_core44 _ pk msg sig [] key hk' true hv
  exact ⟨n, hcore, L16j.core_true_sample _ key msg sig hcore⟩

/-- An accepting verdict of the base model on an n-block tape of `hS` is an accepting FIPS verdict. -/
theorem fips_of_core (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312) (msg sig : Bytes) (n : Nat)
    (h : coreNoble .l44 (xofN (hOf hS) keccakF n) key msg sig [] = some true) :
    FIPS204.Verdict .l44 pk msg sig [] true := by
  obtain ⟨a, c0, hk⟩ := hkey
  have hk' := key_at .l44 a c0 pk key hk a (n + 1) (Nat.le_refl _)
  have hc' := h
  rw [← core_xofN44 (fips a (n + 1)) (hOf hS) keccakF n (L16i.xofN44_hS a n)] at hc'
  have hv := verify_of_core44 _ pk msg sig [] key hk' hpk (Nat.zero_le _) true hc'
  refine ⟨a, n + 1, ?_⟩
  rw [← fips_standard]
  exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv

/-! The environment of the host from the deployment and the world. -/

/-- **`HostEnvM` and `RefillSpecT` of the deployed DFS44G3** from the deployment and the world: no hypothesis on
    the code. -/
theorem envs_S (key : Key) (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3)
    (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelM E W C.self) (CH : CallModelH E W C.self)
    (CR : CallModelR E W C.self) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (K : KeyEnv E xs key 53110 53046) :
    HostEnvM E xs key hS C.self C.self C.self 53110 53046 ∧
      L16j.RefillSpecT E xs C.self C.self C.self 53046 hS key := by
  obtain ⟨-, -, hout⟩ := L16d.deployS_returns C D out made hret
  have hself : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨TC, C44, CI⟩ := L16g.RtS.tail_code E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd
  have HC := L16d.deployed_hcodeS C D out made hret W hW E hE
  have HM := L16i.helperCallM_of E C.self (L16i.call_shakeS_M C D out made hret W hW E CM)
  have PE := L16i.permEnvS C D out made hret W hW E CR hcdz
  have R := L16k.hostEnvRM_S key C D out made hret W hW E xs hE CM CH K
  exact ⟨⟨HC, R.hint, HM, R.rootSize, R.codeBytes, R.tail⟩,
    L16j.refillSpecT_of E xs C.self C.self C.self 53110 53046 HC hS key HM PE hself R.codeBytes TC C44 CI
      ⟨K.keyCall, K.trLen, K.dirTr⟩⟩

/-- **`HostEnvM` and `RefillSpecT` of the deployed DFS44G3C** from the deployment and the world. -/
theorem envs_C (key : Key) (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3)
    (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelM E W C.self) (CH : CallModelH E W C.self)
    (CR : CallModelR E W C.self) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) (K : KeyEnv E xs key 47723 47659) :
    HostEnvM E xs key hS C.self C.self C.self 47723 47659 ∧
      L16j.RefillSpecT E xs C.self C.self C.self 47659 hS key := by
  obtain ⟨-, -, hout⟩ := L16d.deployC_returns C D out made hret
  have hself : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨TC, C44, CI⟩ := L16g.RtC.tail_code E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd
  have HC := L16d.deployed_hcodeC C D out made hret W hW E hE
  have HM := L16i.helperCallM_of E C.self (L16i.call_shakeC_M C D out made hret W hW E CM)
  have PE := L16i.permEnvC C D out made hret W hW E CR hcdz
  have R := L16k.hostEnvRM_C key C D out made hret W hW E xs hE CM CH K
  exact ⟨⟨HC, R.hint, HM, R.rootSize, R.codeBytes, R.tail⟩,
    L16j.refillSpecT_of E xs C.self C.self C.self 47723 47659 HC hS key HM PE hself R.codeBytes TC C44 CI
      ⟨K.keyCall, K.trLen, K.dirTr⟩⟩

/-! Generic consequences of the composition, for any host environment. -/

section Generic
variable (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key)
  (hpk : pk.length = 1312) (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat)
  (X : HostEnvM E xs key hS impl helper fw ksz kof) (RS : L16j.RefillSpecT E xs impl helper fw kof hS key)
  (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
  (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
  (hs : SigAt E.toEnv.cd (4 + so + 32) sig)

include hkey hpk X RS A hml hm hs

/-- FIPS accepts: the frame ends, and every halted result it reaches is the success word. -/
theorem accept_gen (hb : FIPS204.Verdict .l44 pk msg sig [] true) :
    Ends5 E xs (.ret (verdict true)) ∧ ∀ r, Halted5 r → Ends5 E xs r → r = .ret (verdict true) := by
  have h := (L16j.dfs44g3_verify_iffT pk key hkey hpk E xs impl helper fw ksz kof X RS po so msg sig A hml hm hs).2 hb
  exact ⟨h, fun r hr hE => ends5_unique E xs r _ hE h hr trivial⟩

/-- FIPS rejects: no run of the frame ends with the success word. -/
theorem reject_gen (hb : ¬ FIPS204.Verdict .l44 pk msg sig [] true) :
    ∀ m' buf', ¬ Reach5 E xs ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict true), m'), buf') :=
  fun m' buf' h => hb
    ((L16j.dfs44g3_verify_iffT pk key hkey hpk E xs impl helper fw ksz kof X RS po so msg sig A hml hm hs).1
      ⟨m', buf', h⟩)

/-- FIPS rejects and some n-block tape supplies the challenge: the frame returns the failure word. -/
theorem reject_halts_gen (hb : ¬ FIPS204.Verdict .l44 pk msg sig [] true) (n : Nat) (c : Nat → Nat)
    (hc : sampleNoble .l44 (signs ((xofN (hOf hS) keccakF n).ball (sig.take 32)))
      (draws ((xofN (hOf hS) keccakF n).ball (sig.take 32))) = some c) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict false)) := by
  obtain ⟨b, hcb⟩ := L16j.core_some_of_sample _ key msg sig c hc
  cases b with
  | true => exact absurd (fips_of_core pk key hkey hpk msg sig n hcb) hb
  | false =>
    exact L16j.verify_nT key hS E xs impl helper fw ksz kof X RS po so msg sig A hml hm hs n false hcb ⟨c, hc⟩

end Generic

/-! The headlines. -/

/-- **DFS44G3 is correct on every signature, with no hypothesis on the code** (`verify(bytes,bytes32,bytes)`):
    for the contract deployed by its constructor, a run of the frame returns the success word iff FIPS 204
    ML-DSA-44.Verify accepts, iff Anthropic's ML_DSA.Verify (L7) accepts. Hypotheses: deployment, the self-call
    model on its three kinds of self-calls (restrictions of L3c's `CallModelG`), the root key contract, the key
    registration, the calldata. -/
theorem dfs44g3_correct_closed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (CR : CallModelR E W C.self)
    (K : KeyEnv E xs key 53110 53046)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  L16j.dfs44g3_correct_fullR pk key hkey hpk C D out made hret W hW E xs hE CM CR hcdz
    (L16k.hostEnvRM_S key C D out made hret W hW E xs hE CM CH K) ⟨K.keyCall, K.trLen, K.dirTr⟩
    po so msg sig A hml hm hs

/-- **DFS44G3C is correct on every signature, with no hypothesis on the code**, same statement (compact key
    contract, 47,723 bytes). -/
theorem dfs44g3c_correct_closed (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (CR : CallModelR E W C.self)
    (K : KeyEnv E xs key 47723 47659)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  L16j.dfs44g3c_correct_fullR pk key hkey hpk C D out made hret W hW E xs hE CM CR hcdz
    (L16k.hostEnvRM_C key C D out made hret W hW E xs hE CM CH K) ⟨K.keyCall, K.trLen, K.dirTr⟩
    po so msg sig A hml hm hs

/-- **DFS44G3, the two sides stated apart.** FIPS accepts ⇒ the frame ends, with the success word as its only
    result; FIPS rejects ⇒ no run of the frame ends with the success word; FIPS rejects and some n-block tape
    supplies the challenge ⇒ the frame returns the failure word. -/
theorem dfs44g3_closed_sides (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (CR : CallModelR E W C.self)
    (K : KeyEnv E xs key 53110 53046)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (FIPS204.Verdict .l44 pk msg sig [] true →
      Ends5 E xs (.ret (verdict true)) ∧ ∀ r, Halted5 r → Ends5 E xs r → r = .ret (verdict true)) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true →
      ∀ m' buf', ¬ Reach5 E xs ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict true), m'), buf')) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true → ∀ (n : Nat) (c : Nat → Nat),
      sampleNoble .l44 (signs ((xofN (hOf hS) keccakF n).ball (sig.take 32)))
        (draws ((xofN (hOf hS) keccakF n).ball (sig.take 32))) = some c →
      RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict false))) := by
  obtain ⟨X, RS⟩ := envs_S key C D out made hret W hW E xs hE CM CH CR hcdz K
  exact ⟨accept_gen pk key hkey hpk E xs _ _ _ _ _ X RS po so msg sig A hml hm hs,
    reject_gen pk key hkey hpk E xs _ _ _ _ _ X RS po so msg sig A hml hm hs,
    reject_halts_gen pk key hkey hpk E xs _ _ _ _ _ X RS po so msg sig A hml hm hs⟩

/-- **DFS44G3C, the two sides stated apart**, same statement. -/
theorem dfs44g3c_closed_sides (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (CR : CallModelR E W C.self)
    (K : KeyEnv E xs key 47723 47659)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (FIPS204.Verdict .l44 pk msg sig [] true →
      Ends5 E xs (.ret (verdict true)) ∧ ∀ r, Halted5 r → Ends5 E xs r → r = .ret (verdict true)) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true →
      ∀ m' buf', ¬ Reach5 E xs ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict true), m'), buf')) ∧
    (¬ FIPS204.Verdict .l44 pk msg sig [] true → ∀ (n : Nat) (c : Nat → Nat),
      sampleNoble .l44 (signs ((xofN (hOf hS) keccakF n).ball (sig.take 32)))
        (draws ((xofN (hOf hS) keccakF n).ball (sig.take 32))) = some c →
      RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict false))) := by
  obtain ⟨X, RS⟩ := envs_C key C D out made hret W hW E xs hE CM CH CR hcdz K
  exact ⟨accept_gen pk key hkey hpk E xs _ _ _ _ _ X RS po so msg sig A hml hm hs,
    reject_gen pk key hkey hpk E xs _ _ _ _ _ X RS po so msg sig A hml hm hs,
    reject_halts_gen pk key hkey hpk E xs _ _ _ _ _ X RS po so msg sig A hml hm hs⟩

/-- **With L3c's self-call model `CallModelG`** (which gives the three restrictions). -/
theorem dfs44g3_correct_closed_G (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelG E W C.self) (K : KeyEnv E xs key 53110 53046)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  dfs44g3_correct_closed pk key hkey hpk C D out made hret W hW E xs hE (CallModelM.of_G CM) (CallModelH.of_G CM)
    (CallModelR.of_G CM) K po so msg sig A hml hm hs hcdz

/-- **DFS44G3C with `CallModelG`.** -/
theorem dfs44g3c_correct_closed_G (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelG E W C.self) (K : KeyEnv E xs key 47723 47659)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  dfs44g3c_correct_closed pk key hkey hpk C D out made hret W hW E xs hE (CallModelM.of_G CM) (CallModelH.of_G CM)
    (CallModelR.of_G CM) K po so msg sig A hml hm hs hcdz

end L16l
