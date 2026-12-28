/- SPDX-License-Identifier: MIT
   L1b: the frame of DFQ65X2 against FIPS 204 without budgets (see L1b/Nist.lean for the budget lemmas).

   Every hypothesis of `dfq65x2_verify_nist` and of its `_sound_` form is kept except:
     blocksA, n, hkey  replaced by `hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key`;
     hc               dropped (forward direction), or replaced by termination of SampleInBall at some
                      budget (soundness, last conjunct only);
     hb               is `FIPS204.Verdict .l65 pk msg sig ctx b`.
   hpk (the key has 1952 bytes) stays: FIPS 204 rejects a key of another length, the Noble model and
   the frame have no verdict for it. -/
import L1b.Nist

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2
open MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (selector)

/-- **`verify(bytes,bytes32,bytes)` returns the verdict of FIPS 204** ML-DSA.Verify (Algorithm 3, empty
    context, SHAKE of FIPS 202 without bound), whenever FIPS 204 has a verdict. No budget, no hypothesis
    on SampleInBall. -/
theorem dfq65x2_verify_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l65 pk msg sig [] b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A', n, hk', -, hv⟩ := verify_lift .l65 a c pk msg sig [] key b hk hpk hb
  exact dfq65x2_verify_fips A' n pk key hk' E impl helper hash fw T callee addr dir X Y hraw po so msg sig A hml hm
    hs b hv

/-- **`verify(bytes,bytes,bytes,bytes)` returns the verdict of FIPS 204** ML-DSA.Verify (Algorithm 3), for a
    signature of 3,309 bytes and a context of at most 255 bytes, whenever FIPS 204 has a verdict. -/
theorem dfq65x2_verify_ctx_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : FIPS204.Verdict .l65 pk msg sig ctx b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A', n, hk', -, hv⟩ := verify_lift .l65 a c pk msg sig ctx key b hk hpk hb
  exact dfq65x2_verify_ctx_fips A' n pk key hk' E impl helper hash fw T callee addr dir X Y hraw po mo so co msg sig
    ctx A hsl hcl hm hs hc' b hv

/-- **An accepting run of `verify(bytes,bytes32,bytes)`, without budgets.** FIPS 204 does not reject the
    message and signature read in the calldata at any budget; it accepts them, or its run never ends
    (`none` at every budget); and it accepts them once SampleInBall ends on c̃ at some budget. -/
theorem dfq65x2_verify_sound_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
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
  obtain ⟨po, so, hA, -⟩ := dfq65x2_verify_sound_fips a 0 pk key (key_at .l65 a c pk key hk a 1 (Nat.le_refl _))
    E impl helper hash fw T callee addr dir X Y hraw hsel h4 hsz hok
  refine ⟨po, so, hA, fips_of_nonreject a c pk _ _ [] key hk hpk (Nat.zero_le _) ?_⟩
  intro A' n ha
  obtain ⟨po', so', hA', hne⟩ := dfq65x2_verify_sound_fips A' n pk key (key_at .l65 a c pk key hk A' (n + 1) ha)
    E impl helper hash fw T callee addr dir X Y hraw hsel h4 hsz hok
  have e : so' = so := hA'.hso.symm.trans hA.hso
  subst e
  exact hne

/-- **An accepting run of `verify(bytes,bytes,bytes,bytes)`, without budgets**: the same three facts on the
    message, signature and context read in the calldata. -/
theorem dfq65x2_verify_ctx_sound_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      ¬FIPS204.Verdict .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) false ∧
      (FIPS204.Verdict .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
          (cdBytes E (4 + co + 32) cl) true ∨
        ∀ a c, FIPS204.Verify .l65 (FIPS204.shake a c) pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
          (cdBytes E (4 + co + 32) cl) = none) ∧
      ((∃ a c, (FIPS204.SampleInBall .l65 (FIPS204.shake a c)
          (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome) →
        FIPS204.Verdict .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
          (cdBytes E (4 + co + 32) cl) true) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨po, mo, so, co, ml, cl, hA, hcl, -⟩ := dfq65x2_verify_ctx_sound_fips a 0 pk key
    (key_at .l65 a c pk key hk a 1 (Nat.le_refl _)) E impl helper hash fw T callee addr dir X Y hraw hsel h4 hsz hok
  have hlen : (cdBytes E (4 + co + 32) cl).length ≤ 255 := by
    rw [cdBytes_length]; exact hcl
  refine ⟨po, mo, so, co, ml, cl, hA, hcl, fips_of_nonreject a c pk _ _ _ key hk hpk hlen ?_⟩
  intro A' n ha
  obtain ⟨po', mo', so', co', ml', cl', hA', -, hne⟩ := dfq65x2_verify_ctx_sound_fips A' n pk key
    (key_at .l65 a c pk key hk A' (n + 1) ha) E impl helper hash fw T callee addr dir X Y hraw hsel h4 hsz hok
  have em : mo' = mo := hA'.hmo.symm.trans hA.hmo
  have es : so' = so := hA'.hso.symm.trans hA.hso
  have ec : co' = co := hA'.hco.symm.trans hA.hco
  subst em es ec
  have eml : ml' = ml := hA'.hml.symm.trans hA.hml
  have ecl : cl' = cl := hA'.hcl.symm.trans hA.hcl
  subst eml ecl
  exact hne

end MLDSA.KS.Host
