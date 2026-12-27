/- SPDX-License-Identifier: MIT
   L16k: **the final headlines of DFS44G3 / DFS44G3C** (`verify(bytes,bytes32,bytes)`).

   Composition of
   * L16i: the SHAKE helper from the deployed code (`call_shakeS/C_M` under `CallModelM`), the verify theorems on
     every number of SHAKE blocks under `RefillSpec` (`dfs44g3(c)_correct_full`) or with FIPS's one-block condition
     `hc` (`dfs44g3(c)_correct_code`);
   * L16h: the tail (`TailSpec`), here through `tailSpec_ofM` (L16k/TailM.lean: the helper on marked inputs only)
     with the code of the tail from the deployed runtime (L16g `tail_code`);
   * L16k/HintRt.lean: the hint parser from the deployed code (`hintCall_S/C` under `CallModelH`).

   What stays: the deployment (`CtorCtxG`, `Returns`, `Installed`, `RunsCode`), the self-call model restricted to
   the two kinds of inputs the host sends to itself (`CallModelM`: marked inputs, Evm4; `CallModelH`: 116-byte
   inputs, Evm3; both restrictions of L3c's `CallModelG`), the root key contract (`KeyEnv`: size, bytes,
   `KeyCall`, tr; derived from the world by `keyEnv_of` + L16h's `keyCall_*`), the key registration (`hkey`,
   `hpk`), the calldata (`Abi3`, `hml`, `hm`, `hs`) and, for `_final`, `RefillSpec` (the refill branch of the
   challenge stage, lot L16j), kept as an explicit argument: once it is proved for the deployed code the final
   statement is one instantiation. `_final1` replaces `RefillSpec` by `hc` and has no hypothesis on the code. -/
import L16k.TailM
import L16k.HintRt
import L16i.Headline
import L16g.CodeRt
import L5j.World

set_option autoImplicit false
set_option linter.deprecated false

namespace L16k
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c
open MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict)
open L16d.H (HintCall TailSpec)
open L16h (KeyCall)
open L16i (CallModelM RefillSpec hS)

/-- **The root key contract, as the frame sees it**: SLOAD 0 is an address whose code has ksz bytes, all below
    256; its call answers the junction words of the key (`KeyCall`), and tr (64 bytes) is in its code at kof. -/
structure KeyEnv (E : Env3) (xs : Nat → Nat) (key : Key) (ksz kof : Nat) : Prop where
  rootSize : xs (E.sload 0) = ksz
  codeBytes : ∀ i, E.extcode (E.sload 0) i < 256
  keyCall : KeyCall E (E.sload 0) key
  trLen : key.tr.length = 64
  dirTr : ∀ i, i < 64 → E.extcode (E.sload 0) (kof + i) = (key.tr.getD i 0).toNat

/-- `KeyEnv` from the world: EXTCODECOPY and EXTCODESIZE read the codes, the root's code is a key contract `kc`
    followed by tr. -/
theorem keyEnv_of (E : Env3) (W : Codes) (xs : Nat → Nat) (key : Key) (kc : List Nat)
    (hX : ExtCodeOf E W) (hXS : L5j.ExtSizeOf xs W)
    (hW : W (E.sload 0) = kc ++ key.tr.map UInt8.toNat) (hb : ∀ v ∈ kc, v < 256) (htr : key.tr.length = 64)
    (K : KeyCall E (E.sload 0) key) : KeyEnv E xs key (kc.length + 64) kc.length where
  rootSize := by rw [hXS, hW, List.length_append, List.length_map, htr]
  codeBytes i := by
    rw [hX, hW]
    by_cases h : i < (kc ++ key.tr.map UInt8.toNat).length
    · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_getElem h, Option.getD_some]
      have hm := List.getElem_mem h
      rcases List.mem_append.mp hm with h1 | h1
      · exact hb _ h1
      · obtain ⟨u, -, hu⟩ := List.mem_map.mp h1
        rw [← hu]; exact UInt8.toNat_lt u
    · rw [List.getD_eq_getElem?_getD, List.getElem?_eq_none (by omega)]; decide
  keyCall := K
  trLen := htr
  dirTr i hi := by
    rw [hX, hW, List.getD_eq_getElem?_getD, List.getElem?_append_right (by omega), Nat.add_sub_cancel_left,
      List.getElem?_map, List.getD_eq_getElem?_getD, List.getElem?_eq_getElem (by omega)]
    rfl

/-! The tail of the deployed contracts for the helper of the code. -/

/-- **`TailSpec` of the deployed DFS44G3 for the helper of the code `hS`.** -/
theorem tailSpec_S (key : Key) (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3)
    (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelM E W C.self) (K : KeyEnv E xs key 53110 53046) :
    TailSpec E xs C.self C.self C.self 53046 hS key := by
  obtain ⟨-, -, hout⟩ := L16d.deployS_returns C D out made hret
  obtain ⟨TC, C44, CI⟩ := L16g.RtS.tail_code E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd
  exact tailSpec_ofM E xs C.self C.self C.self 53046 hS key TC C44 CI
    (tailEnvM_hS E C.self 53046 key (L16i.helperCallM_of E C.self (L16i.call_shakeS_M C D out made hret W hW E CM))
      K.keyCall K.trLen K.dirTr)

/-- **`TailSpec` of the deployed DFS44G3C for the helper of the code `hS`.** -/
theorem tailSpec_C (key : Key) (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3)
    (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelM E W C.self) (K : KeyEnv E xs key 47723 47659) :
    TailSpec E xs C.self C.self C.self 47659 hS key := by
  obtain ⟨-, -, hout⟩ := L16d.deployC_returns C D out made hret
  obtain ⟨TC, C44, CI⟩ := L16g.RtC.tail_code E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd
  exact tailSpec_ofM E xs C.self C.self C.self 47659 hS key TC C44 CI
    (tailEnvM_hS E C.self 47659 key (L16i.helperCallM_of E C.self (L16i.call_shakeC_M C D out made hret W hW E CM))
      K.keyCall K.trLen K.dirTr)

/-- L16i's `HostEnvRM` of the deployed DFS44G3 from the code and the world. -/
theorem hostEnvRM_S (key : Key) (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3)
    (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelM E W C.self) (CH : CallModelH E W C.self)
    (K : KeyEnv E xs key 53110 53046) : L16i.HostEnvRM E xs key C.self 53110 53046 :=
  ⟨hintCall_S C D out made hret W hW E CH, K.rootSize, K.codeBytes,
    tailSpec_S key C D out made hret W hW E xs hE CM K⟩

/-- L16i's `HostEnvRM` of the deployed DFS44G3C from the code and the world. -/
theorem hostEnvRM_C (key : Key) (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat)
    (made : List (Nat × List Nat)) (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3)
    (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelM E W C.self) (CH : CallModelH E W C.self)
    (K : KeyEnv E xs key 47723 47659) : L16i.HostEnvRM E xs key C.self 47723 47659 :=
  ⟨hintCall_C C D out made hret W hW E CH, K.rootSize, K.codeBytes,
    tailSpec_C key C D out made hret W hW E xs hE CM K⟩

/-! The headlines. -/

/-- **DFS44G3 is correct on every signature** (`verify(bytes,bytes32,bytes)`): for the contract deployed by its
    constructor, the success word is returned iff FIPS 204 ML-DSA-44.Verify accepts, iff Anthropic's
    ML_DSA.Verify (L7) accepts. Hypotheses: the deployment, the self-call model on marked and on 116-byte inputs,
    the root key contract, the key registration, the calldata, and `RefillSpec` (lot L16j). -/
theorem dfs44g3_correct_final (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (K : KeyEnv E xs key 53110 53046)
    (RS : RefillSpec E xs C.self C.self C.self 53046 hS key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  L16i.dfs44g3_correct_full pk key hkey hpk C D out made hret W hW E xs hE CM
    (hostEnvRM_S key C D out made hret W hW E xs hE CM CH K) RS po so msg sig A hml hm hs

/-- **DFS44G3C is correct on every signature**, same statement (compact key contract, 47,723 bytes). -/
theorem dfs44g3c_correct_final (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (K : KeyEnv E xs key 47723 47659)
    (RS : RefillSpec E xs C.self C.self C.self 47659 hS key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  L16i.dfs44g3c_correct_full pk key hkey hpk C D out made hret W hW E xs hE CM
    (hostEnvRM_C key C D out made hret W hW E xs hE CM CH K) RS po so msg sig A hml hm hs

/-- **DFS44G3 is correct on the signatures whose challenge needs one SHAKE256 block** (FIPS's `hc`), with no
    hypothesis on the code: deployment, self-call model, root key contract, key registration, calldata. -/
theorem dfs44g3_correct_final1 (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (K : KeyEnv E xs key 53110 53046)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  L16i.dfs44g3_correct_code pk key hkey hpk C D out made hret W hW E xs hE CM
    (hostEnvRM_S key C D out made hret W hW E xs hE CM CH K) po so msg sig A hml hm hs hc

/-- **DFS44G3C, one-block signatures**, same statement. -/
theorem dfs44g3c_correct_final1 (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CH : CallModelH E W C.self) (K : KeyEnv E xs key 47723 47659)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  L16i.dfs44g3c_correct_code pk key hkey hpk C D out made hret W hW E xs hE CM
    (hostEnvRM_C key C D out made hret W hW E xs hE CM CH K) po so msg sig A hml hm hs hc

/-- **With L3c's self-call model `CallModelG`** (which gives both restrictions). -/
theorem dfs44g3_correct_final_G (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelG E W C.self) (K : KeyEnv E xs key 53110 53046)
    (RS : RefillSpec E xs C.self C.self C.self 53046 hS key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  dfs44g3_correct_final pk key hkey hpk C D out made hret W hW E xs hE (CallModelM.of_G CM) (CallModelH.of_G CM) K
    RS po so msg sig A hml hm hs

/-- **DFS44G3C with `CallModelG`.** -/
theorem dfs44g3c_correct_final_G (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelG E W C.self) (K : KeyEnv E xs key 47723 47659)
    (RS : RefillSpec E xs C.self C.self C.self 47659 hS key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  dfs44g3c_correct_final pk key hkey hpk C D out made hret W hW E xs hE (CallModelM.of_G CM) (CallModelH.of_G CM) K
    RS po so msg sig A hml hm hs

end L16k
