/- SPDX-License-Identifier: MIT
   L4c: the three-argument `verify(bytes,bytes32,bytes)` of DFQ65G3 against FIPS 204 and Anthropic's
   ML_DSA.Verify, without budgets and in both directions (ports of L1b/Frame, L1b/Anthropic, L1c/Complete
   to the G3 host: `HostEnvG3`, raw kernel at 40162). -/
import L4c.G3Reach
import L1c.Complete
import MLDSA.KS.HostG3.Full

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (selector)
open MLDSA.KS.Rec (sgnOf)

/-- **`verify(bytes,bytes32,bytes)` returns the verdict of FIPS 204** ML-DSA.Verify (Algorithm 3, empty
    context, SHAKE of FIPS 202 without bound), whenever FIPS 204 has a verdict. No budget, no hypothesis
    on SampleInBall. -/
theorem dfq65g3_verify_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l65 pk msg sig [] b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A', n, hk', -, hv⟩ := verify_lift .l65 a c pk msg sig [] key b hk hpk hb
  exact dfq65g3_verify_fips A' n pk key hk' E impl helper callee addr dir X Y hraw po so msg sig A hml hm
    hs b hv

/-- **An accepting run of `verify(bytes,bytes32,bytes)`, without budgets.** FIPS 204 does not reject the
    message and signature read in the calldata at any budget; it accepts them, or its run never ends
    (`none` at every budget); and it accepts them once SampleInBall ends on c̃ at some budget. -/
theorem dfq65g3_verify_sound_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      ¬FIPS204.Verdict .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] false ∧
      (FIPS204.Verdict .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] true ∨
        ∀ a c, FIPS204.Verify .l65 (FIPS204.shake a c) pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] = none) ∧
      ((∃ a c, (FIPS204.SampleInBall .l65 (FIPS204.shake a c)
          (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome) →
        FIPS204.Verdict .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] true) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨po, so, hA, -⟩ := dfq65g3_verify_sound_fips a 0 pk key (key_at .l65 a c pk key hk a 1 (Nat.le_refl _))
    E impl helper callee addr dir X Y hraw hsel h4 hsz hok
  refine ⟨po, so, hA, fips_of_nonreject a c pk _ _ [] key hk hpk (Nat.zero_le _) ?_⟩
  intro A' n ha
  obtain ⟨po', so', hA', hne⟩ := dfq65g3_verify_sound_fips A' n pk key (key_at .l65 a c pk key hk A' (n + 1) ha)
    E impl helper callee addr dir X Y hraw hsel h4 hsz hok
  have e : so' = so := hA'.hso.symm.trans hA.hso
  subst e
  exact hne

/-- **`verify(bytes,bytes32,bytes)` returns the verdict of Anthropic's ML_DSA.Verify** (empty context)
    whenever that verdict exists. -/
theorem dfq65g3_verify_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : L7.AVerify .l65 pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65g3_verify_verdict pk key hkey hpk E impl helper callee addr dir X Y hraw po so msg sig A hml hm hs b
    (L7.verify_bwd .l65 pk msg sig [] (Nat.zero_le _) b hb)

/-- **An accepting run of `verify(bytes,bytes32,bytes)` against Anthropic's ML_DSA.Verify**: it does not
    return `false` on the message and signature read in the calldata, so it returns `true` or does not
    end, and it returns `true` once SampleInBall ends on c̃ at some budget. -/
theorem dfq65g3_verify_sound_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      L7.AVerify .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false ∧
      (L7.AVerify .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] = some true ∨
        L7.AVerify .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] = none) ∧
      ((∃ a c, (FIPS204.SampleInBall .l65 (FIPS204.shake a c)
          (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome) →
        L7.AVerify .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] = some true) := by
  obtain ⟨po, so, hA, h1, -, h3⟩ := dfq65g3_verify_sound_verdict pk key hkey hpk E impl helper callee addr dir
    X Y hraw hsel h4 hsz hok
  exact ⟨po, so, hA, anthropic_of_fips pk _ _ [] (Nat.zero_le _) h1 h3⟩

/-- **An accepting run of `verify(bytes,bytes32,bytes)` has a budget.** There is n such that SampleInBall of
    FIPS 204 ends on c̃ within n + 1 blocks of SHAKE256 (whatever the budget of ExpandA), and FIPS 204 accepts
    the message and signature read in the calldata at the budgets (a, n + 1), for every a at which ExpandA of
    the key ends. -/
theorem dfq65g3_verify_sound_budget (pk : Bytes) (key : Key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so n, Abi3 E po so 3309 ∧
      (∀ A, (FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1))
        (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome) ∧
      ∀ a c, expandNoble .l65 (fips a c) pk = some key →
        FIPS204.Verify .l65 (FIPS204.shake a (n + 1)) pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] =
          some true := by
  obtain ⟨po, so, hA, -, n, c, hc, -⟩ := dfq65g3_verify_sound_ends key shakeK E impl helper callee addr dir X
    keccakF Y hraw hsel h4 hsz hok
  have hs : ∀ A, (FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1))
      (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome := fun A => by
    rw [sigDecode_take]
    exact fips_sample_of_tape A n _ c hc
  refine ⟨po, so, n, hA, hs, fun a c' hk => ?_⟩
  have hk' := key_at .l65 a c' pk key hk a (n + 1) (Nat.le_refl _)
  obtain ⟨po', so', hA', hne⟩ := dfq65g3_verify_sound_fips a n pk key hk' E impl helper callee addr dir X Y
    hraw hsel h4 hsz hok
  have e : so' = so := hA'.hso.symm.trans hA.hso
  subst e
  exact fips_accept_of_noble a (n + 1) pk _ _ [] key hk' hpk (Nat.zero_le _) (hs a) hne

/-- **An accepting run of `verify(bytes,bytes32,bytes)` reads a message and a signature that FIPS 204
    accepts**: the conclusion `Verdict … true` of FIPS 204 ML-DSA.Verify (Algorithm 3, empty context), with
    no hypothesis on SampleInBall. -/
theorem dfq65g3_verify_sound_complete (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      FIPS204.Verdict .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] true := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨po, so, n, hA, -, hv⟩ := dfq65g3_verify_sound_budget pk key hpk E impl helper callee addr dir X Y
    hraw hsel h4 hsz hok
  exact ⟨po, so, hA, a, n + 1, hv a c hk⟩

/-- The same against Anthropic's ML_DSA.Verify: `L7.AVerify … = some true`. -/
theorem dfq65g3_verify_sound_complete_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      L7.AVerify .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] = some true := by
  obtain ⟨po, so, hA, hv⟩ := dfq65g3_verify_sound_complete pk key hkey hpk E impl helper callee addr dir X Y
    hraw hsel h4 hsz hok
  exact ⟨po, so, hA, (L7.verdict_iff .l65 pk _ _ [] (Nat.zero_le _) true).mp hv⟩

/-- **`verify(bytes,bytes32,bytes)` returns the success word if and only if FIPS 204 accepts** the message and
    the signature of the calldata (ML-DSA.Verify, Algorithm 3, empty context, at some budget of SHAKE), under the
    hypotheses of the KS theorems on the frame and a public key of 1,952 bytes whose ExpandA ends. -/
theorem dfq65g3_verify_iff (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pk msg sig [] true := by
  constructor
  · intro hok
    obtain ⟨po', so', hA', hv⟩ := dfq65g3_verify_sound_complete pk key hkey hpk E impl helper callee addr dir
      X Y hraw A.sel (by have := A.head; omega) A.size hok
    have e : so' = so := hA'.hso.symm.trans A.hso
    subst e
    have hsl : sig.length = 3309 := A.hsl.symm.trans hA'.hsl
    have es : cdBytes E (4 + so' + 32) 3309 = sig := by rw [← hsl]; exact cdBytes_of E _ sig hs
    have em : cdBytes E 36 32 = msg := by
      rw [← hml]
      exact cdBytes_of E 36 msg (fun i hi => hm i (by omega))
    rw [es, em] at hv
    exact hv
  · intro hb
    exact dfq65g3_verify_verdict pk key hkey hpk E impl helper callee addr dir X Y hraw po so msg sig A hml hm
      hs true hb

/-- **`verify(bytes,bytes32,bytes)` returns the success word if and only if Anthropic's ML_DSA.Verify
    accepts** (empty context). -/
theorem dfq65g3_verify_iff_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pk msg sig [] = some true :=
  (dfq65g3_verify_iff pk key hkey hpk E impl helper callee addr dir X Y hraw po so msg sig A hml hm hs).trans
    (L7.verdict_iff .l65 pk msg sig [] (Nat.zero_le _) true)

end MLDSA.KS.Host
