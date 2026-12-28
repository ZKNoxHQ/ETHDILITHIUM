/- SPDX-License-Identifier: MIT
   L10: the headline theorem of DFQ65X2.

   **`dfq65x2_correct`** (`verify(bytes,bytes32,bytes)`, empty context) and **`dfq65x2_correct_ctx`**
   (`verify(bytes,bytes,bytes,bytes)`): for a DFQ65X2 deployed by its constructor (L3: `CtorCtx`,
   `Returns`), installed (`Installed`) and called (`RunsCode`) in a world whose calls run the callee's code
   (`CallModelD`, Headline/World.lean), whose SHAKE helper is given by its code (L2's image, L2/L2b/L2c/L2d:
   `W helper = helperImg`, plus `hhuge` on the lengths ≥ 2^256 − 136 that no EVM calldata reaches), whose
   key is registered (`KeyReg`, `hkey`, `hpk`) and whose calldata encodes `msg`, `sig` (and `ctx`):

     the call returns the success word  ⇔  FIPS 204 ML-DSA.Verify accepts (nist-lean `FIPS204.Verdict`)
                                         ⇔  Anthropic's ML_DSA.Verify accepts (L7 `AVerify`).

   For the context entry no bound on |ctx| and no length of sig is assumed: for |ctx| > 255 or a signature
   of another length than 3309 bytes all three reject (`L7.ctx_long`, `sig_length_of_accept`).

   The proof chains `deployed_env` (World.lean: the environment `HostEnv … shakeH …`, `PermEnv`, `RawCode`
   from the hypotheses above) with `verify_iffH`/`verify_ctx_iffH` (IffH.lean: L1b/L1c's
   `dfq65x2_verify_iff` family for the helper function of the code) and L7's `verdict_iff`.

   Non-vacuity: Headline/Witness.lean. -/
import Headline.World
set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.deprecated false

namespace L10
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Deploy MLDSA.KS.Host

/-- FIPS 204 accepts only signatures of 3309 bytes (ML-DSA-65). -/
theorem sig_length_of_accept (H : Xof) (pk M sig ctx : Bytes)
    (h : FIPS204.Verify .l65 H pk M sig ctx = some true) : sig.length = 3309 := by
  unfold FIPS204.Verify at h
  split at h
  · cases h
  · unfold FIPS204.Verify_internal at h
    by_cases hne : sig.length = 3309
    · exact hne
    · have hne' : sig.length ≠ FIPS204.sigLength .l65 := by show sig.length ≠ 3309; exact hne
      simp only [ne_eq, hne', not_false_eq_true, or_true, if_true] at h
      cases h

/-- The context entry for every context length and signature length (both directions). -/
theorem verify_ctx_iff_all (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key Helper.shakeH impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    (Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pk msg sig ctx true) ∧
    (Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pk msg sig ctx = some true) := by
  -- an accepting run has a signature of 3309 bytes and a context of at most 255 bytes
  have hlen : Ends E (.ret (wordBytes 1)) → sig.length = 3309 ∧ ctx.length ≤ 255 := fun hok => by
    obtain ⟨po', mo', so', co', ml', cl', hA', hcl', -⟩ := ctx_sound_completeH pk key hkey hpk E impl helper
      hash fw T callee addr dir X Y hraw A.sel (by have := A.head; omega) A.size hok
    have es : so' = so := hA'.hso.symm.trans A.hso
    have ec : co' = co := hA'.hco.symm.trans A.hco
    subst es ec
    exact ⟨A.hsl.symm.trans hA'.hsl, A.hcl ▸ hA'.hcl ▸ hcl'⟩
  by_cases hsl : sig.length = 3309
  · by_cases hcl : ctx.length ≤ 255
    · have I := verify_ctx_iffH pk key hkey hpk E impl helper hash fw T callee addr dir X Y hraw po mo so co msg sig
        ctx A hsl hcl hm hs hc'
      exact ⟨I, I.trans (L7.verdict_iff .l65 pk msg sig ctx hcl true)⟩
    · have L := L7.ctx_long .l65 pk msg sig ctx (by omega)
      refine ⟨⟨fun hok => absurd (hlen hok).2 hcl, fun ⟨a, c, h⟩ => by rw [L.1 a c] at h; cases h⟩,
        ⟨fun hok => absurd (hlen hok).2 hcl, fun h => by rw [L.2] at h; cases h⟩⟩
  · refine ⟨⟨fun hok => absurd (hlen hok).1 hsl, fun ⟨a, c, h⟩ => absurd (sig_length_of_accept _ pk msg sig ctx h) hsl⟩,
      ⟨fun hok => absurd (hlen hok).1 hsl, fun h => ?_⟩⟩
    by_cases hcl : ctx.length ≤ 255
    · obtain ⟨a, c, h'⟩ := L7.verify_bwd .l65 pk msg sig ctx hcl true h
      exact absurd (sig_length_of_accept _ pk msg sig ctx h') hsl
    · rw [(L7.ctx_long .l65 pk msg sig ctx (by omega)).2] at h; cases h

/-- **DFQ65X2 is correct: `verify(bytes,bytes32,bytes)` of the deployed contract returns the success word if
    and only if FIPS 204 ML-DSA.Verify accepts, if and only if Anthropic's ML_DSA.Verify accepts** (message
    `msg`, signature `sig`, empty context, public key `pk` registered as `key`).

    Hypotheses (see the L10 report for why each is irreducible here):
    * the key: `hkey` (the registered `key` is ExpandA of `pk` at some budget), `hpk` (1952 bytes);
    * the deployment (L3): `D` (constructor context: init code with argument `helper`, value 0, KECCAK256 of
      the terminal kernel, CREATE semantics, the helper's hash among the 15 accepted), `hret` (the
      constructor returned `out` and created T);
    * the world (L3b): `hW` (the creation installs `out` and T's code), `hE` (the called frame runs the
      installed code), `CM` (calls run the callee's code, `CallModelD`), `hX` (EXTCODECOPY reads code),
      `hhash` (EXTCODEHASH of the helper unchanged since deployment), `hcdz` (calldata reads 0 past its end);
    * the helper: `hH` (its code is L2's image, f1600_65.hex) and `hhuge` (its answers on inputs of at least
      2^256 − 136 bytes);
    * the key registration (L3b): `K` (slot 0, the four key contracts' code and the directory);
    * the calldata: `A` (ABI of `verify(bytes,bytes32,bytes)`, empty key argument), `hml`, `hm`, `hs`. -/
theorem dfq65x2_correct (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper) (hX : ExtCodeOf E W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg E W key addr dir)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pk msg sig [] true) ∧
    (Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pk msg sig [] = some true) := by
  obtain ⟨X, Y, hraw⟩ := deployed_env key C helper D out T hret W hW E hE CM hX hhash hH hhuge hcdz addr dir K
  have I := verify_iffH pk key hkey hpk E C.self helper (C.codehash helper) C.self T (selfOf CM) addr dir X Y hraw
    po so msg sig A hml hm hs
  exact ⟨I, I.trans (L7.verdict_iff .l65 pk msg sig [] (Nat.zero_le _) true)⟩

/-- **DFQ65X2 is correct, context entry: `verify(bytes,bytes,bytes,bytes)` of the deployed contract returns 1
    if and only if FIPS 204 ML-DSA.Verify accepts, if and only if Anthropic's ML_DSA.Verify accepts**
    (message `msg`, signature `sig`, context `ctx`; every length: for |ctx| > 255 or |sig| ≠ 3309 all three
    reject). Hypotheses as in `dfq65x2_correct`, with the ABI of the context entry (`A`, `hm`, `hs`, `hc'`). -/
theorem dfq65x2_correct_ctx (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModelD E W C.self helper) (hX : ExtCodeOf E W)
    (hhash : E.codehash helper = C.codehash helper) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hH : W helper = helperImg)
    (hhuge : ∀ I, Helper.HugeLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256))))
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg E W key addr dir)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    (Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pk msg sig ctx true) ∧
    (Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pk msg sig ctx = some true) := by
  obtain ⟨X, Y, hraw⟩ := deployed_env key C helper D out T hret W hW E hE CM hX hhash hH hhuge hcdz addr dir K
  exact verify_ctx_iff_all pk key hkey hpk E C.self helper (C.codehash helper) C.self T (selfOf CM) addr dir X Y hraw
    po mo so co msg sig ctx A hm hs hc'

/-- The helper's identity from its hash, as in L9's `dfq65x2_verify_nist_deployed5`: no collision of
    KECCAK256 between the installed helper code and L2's image (`CRh`), and the hash of L2's image equal to the
    helper's hash at deployment (`hk`; it is 0x884bab6d…fe51, the 15th accepted hash). With L3b's
    `HelperHash` this gives `hH` and `hhash`. -/
theorem helper_of_hash (C : Ctx) (E : Env3) (W : Codes) (helper : Nat) (HH : HelperHash C E W helper)
    (CRh : C.kec (W helper) = C.kec helperImg → W helper = helperImg) (hk : C.kec helperImg = C.codehash helper) :
    W helper = helperImg ∧ E.codehash helper = C.codehash helper :=
  ⟨CRh (HH.dep.symm.trans hk.symm), HH.eq⟩

end L10
