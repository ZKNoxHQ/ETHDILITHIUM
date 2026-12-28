/- SPDX-License-Identifier: MIT
   L16i: the headline theorems of DFS44G3 / DFS44G3C with the SHAKE helper given by the deployed code.

   L16d's `dfs44g3_correct` assumes, about the helper, `HelperCall` (136-byte answers on every input), `hH`
   (`Hm (marker ++ J) = shakeK J` for every J) and `hno` (the first helper block on the host's c̃ supplies the 39
   draws, quantified over the host memory). Here these three are replaced by `CallModelM`: a call of the contract
   to itself on the marker word 0xface6504 followed by J (|J| + 136 + 32 < 2^256) runs one frame of the deployed
   runtime, and what that frame returns in Evm4 is the answer. It is the restriction of L3c's `CallModelG.self` to
   marked inputs (`CallModelM.of_G`). The helper function is then `hS` (SHAKE256 of what follows the marker),
   computed by the bytes [1135, 18312) of the runtime (L16i/HK, L16i/Shake.lean), and the host's one-block
   condition follows from FIPS 204's (`hc`, as in L5j for DFQ44X2).

   dfs44g3_correct_code / dfs44g3c_correct_code: deployed + installed + run, `CallModelM`, `HostEnvRM` (hint parser,
   root key contract, tail as `TailSpec` for `hS`), the calldata, and `hc` ⇒ success word ⇔ FIPS 204 ⇔ L7.
   dfs44g3_correct_full / dfs44g3c_correct_full: the same with `RefillSpec` (the refill branch of the challenge
   stage, L16i/Full.lean) in place of `hc`: no condition on the signature. -/
import L16i.Full
import L16i.Shake

set_option autoImplicit false
set_option linter.deprecated false

namespace L16i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c
open MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict encState encState_length keccakF)
open MLDSA.KS.Host.M (shakeM)
open L16d.H (HintCall TailSpec)

/-- The self-calls of the contract on marked inputs run the deployed runtime: for every J with
    |J| + 168 < 2^256 there is a frame of the code `W s` at address s with calldata `wordBytes markG ++ J`, and an
    Evm4 result of that frame is the answer of the call. -/
def CallModelM (E : Env3) (W : Codes) (s : Nat) : Prop :=
  ∀ J : List Nat, J.length + 168 < 2 ^ 256 → ∃ F : Env3, FrameOf F (W s) s (wordBytes markG ++ J) ∧
    ∀ B m' buf', Reach4 F ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') →
      E.toEnv.call s (wordBytes markG ++ J) = some B

/-- L3c's self-call model gives `CallModelM`. -/
theorem CallModelM.of_G {E : Env3} {W : Codes} {s : Nat} (CM : CallModelG E W s) : CallModelM E W s := by
  intro J hJ
  obtain ⟨hF, -, h4⟩ := selfOfG_spec CM (wordBytes markG ++ J)
  refine ⟨_, hF, h4 ?_⟩
  rw [List.length_append, Helper.GS.markG_len]; omega

/-- The helper's answers of the deployed DFS44G3 from `CallModelM`. -/
theorem call_shakeS_M (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3) (CM : CallModelM E W C.self)
    (J : List Nat) (hb : J.length + 168 < 2 ^ 256) :
    E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J) := by
  obtain ⟨-, -, hout⟩ := L16d.deployS_returns C D out made hret
  have hs : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨F, hF, h4⟩ := CM J hb
  have hcF : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.S.N L16d.ps C.self).getD p 0 :=
    fun p => by rw [hF.code, hW.self, hout]
  have hl : (wordBytes markG ++ J).length = J.length + 32 := by
    rw [List.length_append, Helper.GS.markG_len]; omega
  obtain ⟨m', buf', r⟩ := shake_run F C.self C.self C.self _ _ (L16d.S.hcode_of_rt F C.self hcF hF.jd hs)
    (RtS.hk_of_rt F C.self hcF hF.jd) hF.self (code_seg L16d.TOP L16d.S.N L16d.ps C.self _ hcF 1134 0x5b RtS.r_b1134)
    (RtS.j1134 F C.self hcF hF.jd) J hF.cd (by rw [hF.size, hl]) hb [] 0
  exact h4 _ m' buf' r

/-- The helper's answers of the deployed DFS44G3C from `CallModelM`. -/
theorem call_shakeC_M (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3) (CM : CallModelM E W C.self)
    (J : List Nat) (hb : J.length + 168 < 2 ^ 256) :
    E.toEnv.call C.self (wordBytes markG ++ J) = some (shakeM J) := by
  obtain ⟨-, -, hout⟩ := L16d.deployC_returns C D out made hret
  have hs : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨F, hF, h4⟩ := CM J hb
  have hcF : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.C.N L16d.ps C.self).getD p 0 :=
    fun p => by rw [hF.code, hW.self, hout]
  have hl : (wordBytes markG ++ J).length = J.length + 32 := by
    rw [List.length_append, Helper.GS.markG_len]; omega
  obtain ⟨m', buf', r⟩ := shake_run F C.self C.self C.self _ _ (L16d.C.hcode_of_rt F C.self hcF hF.jd hs)
    (RtC.hk_of_rt F C.self hcF hF.jd) hF.self (code_seg L16d.TOP L16d.C.N L16d.ps C.self _ hcF 1134 0x5b RtC.r_b1134)
    (RtC.j1134 F C.self hcF hF.jd) J hF.cd (by rw [hF.size, hl]) hb [] 0
  exact h4 _ m' buf' r

/-- L16d's `HostEnvR` without the helper (`helperCall`): the hint parser, the root key contract, the tail. -/
structure HostEnvRM (E : Env3) (xs : Nat → Nat) (key : Key) (s ksz kof : Nat) : Prop where
  hint : ∀ sg, HintCall E s sg
  rootSize : xs (E.sload 0) = ksz
  codeBytes : ∀ i, E.extcode (E.sload 0) i < 256
  tail : TailSpec E xs s s s kof hS key

/-- **DFS44G3 is correct, with its SHAKE helper given by the deployed code** (tail as `TailSpec`, hint parser as
    `HintCall`, one-block condition `hc`). -/
theorem dfs44g3_correct_code (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (R : HostEnvRM E xs key C.self 53110 53046)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  dfs44g3_verify_iff_L7M pk key hkey hpk E xs C.self C.self C.self 53110 53046
    ⟨L16d.deployed_hcodeS C D out made hret W hW E hE, R.hint,
      helperCallM_of E C.self (call_shakeS_M C D out made hret W hW E CM), R.rootSize, R.codeBytes, R.tail⟩
    po so msg sig A hml hm hs hc

/-- **DFS44G3C is correct, with its SHAKE helper given by the deployed code**, same statement. -/
theorem dfs44g3c_correct_code (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (R : HostEnvRM E xs key C.self 47723 47659)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  dfs44g3_verify_iff_L7M pk key hkey hpk E xs C.self C.self C.self 47723 47659
    ⟨L16d.deployed_hcodeC C D out made hret W hW E hE, R.hint,
      helperCallM_of E C.self (call_shakeC_M C D out made hret W hW E CM), R.rootSize, R.codeBytes, R.tail⟩
    po so msg sig A hml hm hs hc

/-! The raw permutation of the helper (used by the refill of the challenge). -/

/-- The self-calls of the contract on an encoded state of 25 lanes run the deployed runtime (Evm4). -/
def CallModelR (E : Env3) (W : Codes) (s : Nat) : Prop :=
  ∀ S : Nat → Nat, (∀ i, S i < 2 ^ 64) → ∃ F : Env3, FrameOf F (W s) s (encState S) ∧
    ∀ B m' buf', Reach4 F ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret B, m'), buf') →
      E.toEnv.call s (encState S) = some B

/-- L3c's self-call model gives `CallModelR`. -/
theorem CallModelR.of_G {E : Env3} {W : Codes} {s : Nat} (CM : CallModelG E W s) : CallModelR E W s := by
  intro S _
  obtain ⟨hF, -, h4⟩ := selfOfG_spec CM (encState S)
  exact ⟨_, hF, h4 (by rw [encState_length]; decide)⟩

/-- **`PermEnv` (the raw Keccak-f[1600] of the helper) of the deployed DFS44G3 from the code.** -/
theorem permEnvS (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3) (CR : CallModelR E W C.self)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) : Host.PermEnv E C.self keccakF where
  perm S hS := by
    obtain ⟨-, -, hout⟩ := L16d.deployS_returns C D out made hret
    have hs : C.self < 2 ^ 256 := by have := D.self; omega
    obtain ⟨F, hF, h4⟩ := CR S hS
    have hcF : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.S.N L16d.ps C.self).getD p 0 :=
      fun p => by rw [hF.code, hW.self, hout]
    obtain ⟨m', buf', r⟩ := raw_run F C.self C.self C.self _ _ (L16d.S.hcode_of_rt F C.self hcF hF.jd hs)
      (RtS.hk_of_rt F C.self hcF hF.jd) hF.self (RtS.j844 F C.self hcF hF.jd) (RtS.j861 F C.self hcF hF.jd) S hS hF.cd
      (by rw [hF.size, encState_length]) [] 0
    exact h4 _ m' buf' r
  lanes S _ i := Host.keccakF_lt S i
  cdz := hcdz

/-- **`PermEnv` of the deployed DFS44G3C from the code.** -/
theorem permEnvC (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made) (W : Codes) (hW : Installed W C out made) (E : Env3) (CR : CallModelR E W C.self)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0) : Host.PermEnv E C.self keccakF where
  perm S hS := by
    obtain ⟨-, -, hout⟩ := L16d.deployC_returns C D out made hret
    have hs : C.self < 2 ^ 256 := by have := D.self; omega
    obtain ⟨F, hF, h4⟩ := CR S hS
    have hcF : ∀ p, F.toEnv.code p = (rtO L16d.TOP L16d.C.N L16d.ps C.self).getD p 0 :=
      fun p => by rw [hF.code, hW.self, hout]
    obtain ⟨m', buf', r⟩ := raw_run F C.self C.self C.self _ _ (L16d.C.hcode_of_rt F C.self hcF hF.jd hs)
      (RtC.hk_of_rt F C.self hcF hF.jd) hF.self (RtC.j844 F C.self hcF hF.jd) (RtC.j861 F C.self hcF hF.jd) S hS hF.cd
      (by rw [hF.size, encState_length]) [] 0
    exact h4 _ m' buf' r
  lanes S _ i := Host.keccakF_lt S i
  cdz := hcdz

/-! Every signature: the refill branch as `RefillSpec`. -/

/-- **DFS44G3 is correct on every signature, with its SHAKE helper given by the deployed code**: no one-block
    condition; the refill branch of the challenge stage is `RefillSpec`, the tail `TailSpec`. -/
theorem dfs44g3_correct_full (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (R : HostEnvRM E xs key C.self 53110 53046)
    (RS : RefillSpec E xs C.self C.self C.self 53046 hS key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  dfs44g3_verify_iff_L7_fullM pk key hkey hpk E xs C.self C.self C.self 53110 53046
    ⟨L16d.deployed_hcodeS C D out made hret W hW E hE, R.hint,
      helperCallM_of E C.self (call_shakeS_M C D out made hret W hW E CM), R.rootSize, R.codeBytes, R.tail⟩
    RS po so msg sig A hml hm hs

/-- **DFS44G3C is correct on every signature, with its SHAKE helper given by the deployed code**, same statement. -/
theorem dfs44g3c_correct_full (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (R : HostEnvRM E xs key C.self 47723 47659)
    (RS : RefillSpec E xs C.self C.self C.self 47659 hS key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) :=
  dfs44g3_verify_iff_L7_fullM pk key hkey hpk E xs C.self C.self C.self 47723 47659
    ⟨L16d.deployed_hcodeC C D out made hret W hW E hE, R.hint,
      helperCallM_of E C.self (call_shakeC_M C D out made hret W hW E CM), R.rootSize, R.codeBytes, R.tail⟩
    RS po so msg sig A hml hm hs

end L16i
