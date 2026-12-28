/- SPDX-License-Identifier: MIT
   L14a: DFQ44X2 against FIPS 204 **from the selector alone** (no `Abi3`/`Abi4` hypothesis), both entries, from
   the deployment (port of L1c's `dfq65x2_verify_sound_complete` / `dfq65x2_verify_iff` shape to ML-DSA-44).

   * `verify3_sel_iff44`, `verify4_sel_iff44`: for a frame with `HostEnv44 … shakeH …` and `PermEnv`, the
     selector of the entry, 4 ≤ CALLDATASIZE < 2^64: the frame returns the success word iff the calldata is
     well formed (`Abi3 E po so 2420`, resp. `Abi4 E po mo so co ml 2420 cl` with cl ≤ 255) and FIPS 204
     accepts the message, signature (and context) read in the calldata.
   * **`dfq44x2_correct_sel`**, **`dfq44x2_correct_ctx_sel`**: the same for the deployed contract, also against
     Anthropic's ML_DSA.Verify (L7). -/
import L14a.Headline
import L14a.Reject
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L14a
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 Abi4 SigAt verdict verdictC PermEnv keccakF cdBytes cdBytes_length cdBytes_at)
open MLDSA.KS.Deploy (Codes Installed RunsCode ExtCodeOf Ctx Returns helperImg)
open MLDSA.KS.H44 (HostEnv44)
open MLDSA.KS.Helper (shakeH)
open MLDSA.KS.Dec (selector)
open L10 (CallModelD selfOf)
open L5j (ExtSizeOf KeyReg44 CtorCtx imgLit)

/-- The frame theorem of `verify(bytes,bytes32,bytes)` on the bytes of the calldata. -/
theorem verify3_cd_iff44 (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key shakeH impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF) (po so : Nat) (A : Abi3 E po so 2420) :
    Ends5 E xs (.ret (verdict true)) ↔
      FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true :=
  H44.dfq44x2_verify_iff_fullH pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po so _ _
    (by rw [cdBytes_length]; exact A) (cdBytes_length E 36 32)
    (fun i hi => cdBytes_at E 36 32 i (by rw [cdBytes_length]; exact hi)) (cdBytes_at E _ _)

/-- **`verify(bytes,bytes32,bytes)` from the selector**: the frame returns the success word iff the calldata
    is that of `verify(bytes,bytes32,bytes)` with an empty key argument and a signature of 2420 bytes and FIPS
    204 accepts the message and signature read in it. -/
theorem verify3_sel_iff44 (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key shakeH impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true := by
  constructor
  · intro hok
    obtain ⟨po, so, A⟩ := abi3_of_ok44 E xs key shakeH impl helper hash fw T callee addr dir X hsel h4 hsz hok
    exact ⟨po, so, A, (verify3_cd_iff44 pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po so A).mp hok⟩
  · intro ⟨po, so, A, hv⟩
    exact (verify3_cd_iff44 pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po so A).mpr hv

/-- The frame theorem of `verify(bytes,bytes,bytes,bytes)` on the bytes of the calldata. -/
theorem verify4_cd_iff44 (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key shakeH impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF) (po mo so co ml cl : Nat) (A : Abi4 E po mo so co ml 2420 cl) (hcl : cl ≤ 255) :
    Ends5 E xs (.ret (verdictC true)) ↔
      FIPS204.Verdict .l44 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 2420)
        (cdBytes E (4 + co + 32) cl) true :=
  H44.dfq44x2_verify_ctx_iff_fullH pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po mo so co _ _ _
    (by rw [cdBytes_length, cdBytes_length, cdBytes_length]; exact A) (cdBytes_length _ _ _)
    (by rw [cdBytes_length]; exact hcl) (cdBytes_at E _ _) (cdBytes_at E _ _) (cdBytes_at E _ _)

/-- **`verify(bytes,bytes,bytes,bytes)` from the selector**: the frame returns the word 1 iff the calldata is
    that of `verify(bytes,bytes,bytes,bytes)` with an empty key argument, a signature of 2420 bytes and a
    context of at most 255 bytes, and FIPS 204 accepts the message, signature and context read in it. -/
theorem verify4_sel_iff44 (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44 E xs key shakeH impl helper hash fw T callee addr dir)
    (Y : PermEnv E helper keccakF)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    Ends5 E xs (.ret (verdictC true)) ↔ ∃ po mo so co ml cl, Abi4 E po mo so co ml 2420 cl ∧ cl ≤ 255 ∧
      FIPS204.Verdict .l44 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 2420)
        (cdBytes E (4 + co + 32) cl) true := by
  constructor
  · intro hok
    obtain ⟨po, mo, so, co, ml, cl, A, hcl⟩ :=
      abi4_of_ok44 E xs key shakeH impl helper hash fw T callee addr dir X hsel h4 hsz _ hok
    exact ⟨po, mo, so, co, ml, cl, A, hcl,
      (verify4_cd_iff44 pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po mo so co ml cl A hcl).mp hok⟩
  · intro ⟨po, mo, so, co, ml, cl, A, hcl, hv⟩
    exact (verify4_cd_iff44 pk key hkey hpk E xs impl helper hash fw T callee addr dir X Y po mo so co ml cl A hcl).mpr
      hv

/-- **DFQ44X2 is correct from the selector** (`verify(bytes,bytes32,bytes)`): the deployed contract returns the
    success word iff the calldata is well formed (`Abi3`, signature of 2420 bytes) and FIPS 204 ML-DSA-44.Verify
    accepts the message and signature read in it, iff (same calldata condition) Anthropic's ML_DSA.Verify
    accepts. No calldata hypothesis but the selector and 4 ≤ CALLDATASIZE < 2^64 (and `hcdz`). -/
theorem dfq44x2_correct_sel (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44 E W key addr dir)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      FIPS204.Verdict .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ ∃ po so, Abi3 E po so 2420 ∧
      L7.AVerify .l44 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 2420) [] = some true) := by
  obtain ⟨X, Y⟩ := deployed_full44 key C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir K
  have I := verify3_sel_iff44 pk key hkey hpk E xs C.self helper (C.codehash helper) C.self T (selfOf CM) addr dir X Y
    hsel h4 hsz
  refine ⟨I, I.trans ?_⟩
  constructor
  · intro ⟨po, so, A, hv⟩
    exact ⟨po, so, A, (L7.verdict_iff .l44 pk _ _ [] (Nat.zero_le _) true).mp hv⟩
  · intro ⟨po, so, A, hv⟩
    exact ⟨po, so, A, (L7.verdict_iff .l44 pk _ _ [] (Nat.zero_le _) true).mpr hv⟩

/-- **DFQ44X2 is correct from the selector on its context entry** (`verify(bytes,bytes,bytes,bytes)`): the
    deployed contract returns the word 1 iff the calldata is well formed (`Abi4`, signature of 2420 bytes,
    context of at most 255 bytes) and FIPS 204 ML-DSA-44.Verify accepts the message, signature and context read
    in it, iff (same calldata condition) Anthropic's ML_DSA.Verify accepts. -/
theorem dfq44x2_correct_ctx_sel (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper)
    (hX : ExtCodeOf E W) (hXS : ExtSizeOf xs W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg44 E W key addr dir)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64) :
    (Ends5 E xs (.ret (wordBytes 1)) ↔ ∃ po mo so co ml cl, Abi4 E po mo so co ml 2420 cl ∧ cl ≤ 255 ∧
      FIPS204.Verdict .l44 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 2420)
        (cdBytes E (4 + co + 32) cl) true) ∧
    (Ends5 E xs (.ret (wordBytes 1)) ↔ ∃ po mo so co ml cl, Abi4 E po mo so co ml 2420 cl ∧ cl ≤ 255 ∧
      L7.AVerify .l44 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 2420)
        (cdBytes E (4 + co + 32) cl) = some true) := by
  obtain ⟨X, Y⟩ := deployed_full44 key C helper D out T hret W hW E xs hE CM hX hXS hhash hcdz hH hhuge addr dir K
  have I : Ends5 E xs (.ret (wordBytes 1)) ↔ _ := verify4_sel_iff44 pk key hkey hpk E xs C.self helper
    (C.codehash helper) C.self T (selfOf CM) addr dir X Y hsel h4 hsz
  refine ⟨I, I.trans ?_⟩
  constructor
  · intro ⟨po, mo, so, co, ml, cl, A, hcl, hv⟩
    exact ⟨po, mo, so, co, ml, cl, A, hcl,
      (L7.verdict_iff .l44 pk _ _ _ (by rw [cdBytes_length]; exact hcl) true).mp hv⟩
  · intro ⟨po, mo, so, co, ml, cl, A, hcl, hv⟩
    exact ⟨po, mo, so, co, ml, cl, A, hcl,
      (L7.verdict_iff .l44 pk _ _ _ (by rw [cdBytes_length]; exact hcl) true).mpr hv⟩

end L14a
