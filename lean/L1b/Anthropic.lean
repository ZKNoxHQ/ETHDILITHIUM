/- SPDX-License-Identifier: MIT
   L1b: the frame of DFQ65X2 against Anthropic's transcription of FIPS 204 (`ML_DSA.Verify` of
   vendor/standards, behind the length check of 3.6.2: `L7.AVerify`).

   Chains L1b/Frame.lean with L7's `verify_bwd` / `verify_fwd` / `verdict_iff` (L7/Verify.lean).
   `L7.AVerify` runs its loops without bound: `some b` is the verdict b, `none` means that a sampling
   loop never ends. Contexts of at most 255 bytes (for longer ones ZKNOX's transcription returns ⊥ and
   Anthropic's `false`, `L7.ctx_long`; the ctx entry point of the frame only accepts |ctx| ≤ 255).

   dfq65x2_verify_anthropic, dfq65x2_verify_ctx_anthropic: the frame returns `AVerify`'s verdict.
   dfq65x2_verify_sound_anthropic, dfq65x2_verify_ctx_sound_anthropic: on a run that returns the success
   word, `AVerify` does not return `false`, so it returns `true` or does not end; it returns `true` once
   SampleInBall of FIPS 204 ends on c̃ at some budget. -/
import L1b.Frame
import L7.Verify

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2
open MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (selector)

/-- The three facts of the soundness theorems, moved from `FIPS204.Verdict` to `L7.AVerify`. -/
theorem anthropic_of_fips (pk M sig ctx : Bytes) (hctx : ctx.length ≤ 255)
    (h1 : ¬FIPS204.Verdict .l65 pk M sig ctx false)
    (h3 : (∃ a c, (FIPS204.SampleInBall .l65 (FIPS204.shake a c) (FIPS204.sigDecode .l65 sig).1).isSome) →
      FIPS204.Verdict .l65 pk M sig ctx true) :
    L7.AVerify .l65 pk M sig ctx ≠ some false ∧
      (L7.AVerify .l65 pk M sig ctx = some true ∨ L7.AVerify .l65 pk M sig ctx = none) ∧
      ((∃ a c, (FIPS204.SampleInBall .l65 (FIPS204.shake a c) (FIPS204.sigDecode .l65 sig).1).isSome) →
        L7.AVerify .l65 pk M sig ctx = some true) := by
  have hne : L7.AVerify .l65 pk M sig ctx ≠ some false := fun hf =>
    h1 ((L7.verdict_iff .l65 pk M sig ctx hctx false).mpr hf)
  refine ⟨hne, ?_, fun hc => (L7.verdict_iff .l65 pk M sig ctx hctx true).mp (h3 hc)⟩
  cases hv : L7.AVerify .l65 pk M sig ctx with
  | none => exact Or.inr rfl
  | some b =>
    cases b with
    | false => exact absurd hv hne
    | true => exact Or.inl rfl

/-- **`verify(bytes,bytes32,bytes)` returns the verdict of Anthropic's ML_DSA.Verify** (empty context)
    whenever that verdict exists. -/
theorem dfq65x2_verify_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : L7.AVerify .l65 pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65x2_verify_verdict pk key hkey hpk E impl helper hash fw T callee addr dir X Y hraw po so msg sig A hml hm hs b
    (L7.verify_bwd .l65 pk msg sig [] (Nat.zero_le _) b hb)

/-- **`verify(bytes,bytes,bytes,bytes)` returns the verdict of Anthropic's ML_DSA.Verify**, for a signature
    of 3,309 bytes and a context of at most 255 bytes, whenever that verdict exists. -/
theorem dfq65x2_verify_ctx_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : L7.AVerify .l65 pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65x2_verify_ctx_verdict pk key hkey hpk E impl helper hash fw T callee addr dir X Y hraw po mo so co msg sig ctx A
    hsl hcl hm hs hc' b (L7.verify_bwd .l65 pk msg sig ctx hcl b hb)

/-- **An accepting run of `verify(bytes,bytes32,bytes)` against Anthropic's ML_DSA.Verify**: it does not
    return `false` on the message and signature read in the calldata, so it returns `true` or does not
    end, and it returns `true` once SampleInBall ends on c̃ at some budget. -/
theorem dfq65x2_verify_sound_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      L7.AVerify .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false ∧
      (L7.AVerify .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] = some true ∨
        L7.AVerify .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] = none) ∧
      ((∃ a c, (FIPS204.SampleInBall .l65 (FIPS204.shake a c)
          (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome) →
        L7.AVerify .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] = some true) := by
  obtain ⟨po, so, hA, h1, -, h3⟩ := dfq65x2_verify_sound_verdict pk key hkey hpk E impl helper hash fw T callee addr dir
    X Y hraw hsel h4 hsz hok
  exact ⟨po, so, hA, anthropic_of_fips pk _ _ [] (Nat.zero_le _) h1 h3⟩

/-- **An accepting run of `verify(bytes,bytes,bytes,bytes)` against Anthropic's ML_DSA.Verify**: the same
    three facts on the message, signature and context (at most 255 bytes) read in the calldata. -/
theorem dfq65x2_verify_ctx_sound_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      L7.AVerify .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl)
        ≠ some false ∧
      (L7.AVerify .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl)
          = some true ∨
        L7.AVerify .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl)
          = none) ∧
      ((∃ a c, (FIPS204.SampleInBall .l65 (FIPS204.shake a c)
          (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome) →
        L7.AVerify .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl)
          = some true) := by
  obtain ⟨po, mo, so, co, ml, cl, hA, hcl, h1, -, h3⟩ := dfq65x2_verify_ctx_sound_verdict pk key hkey hpk E impl helper
    hash fw T callee addr dir X Y hraw hsel h4 hsz hok
  have hlen : (cdBytes E (4 + co + 32) cl).length ≤ 255 := by
    rw [cdBytes_length]; exact hcl
  exact ⟨po, mo, so, co, ml, cl, hA, hcl, anthropic_of_fips pk _ _ _ hlen h1 h3⟩

end MLDSA.KS.Host
