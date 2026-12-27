/- SPDX-License-Identifier: MIT
   L1c: the two `verify` functions of DFQ65X2 against FIPS 204 and against Anthropic's ML_DSA.Verify, in both
   directions and without any hypothesis on SampleInBall.

   L1b/Frame.lean proves, on a run that returns the success word, that FIPS 204 does not reject and that it
   accepts once SampleInBall ends at some budget. L1c/Reach.lean shows that such a run has drawn its
   challenge from n + 1 blocks of the tape for some n; with the helper `shakeK` and the permutation `keccakF`
   these blocks are the first 136 (n + 1) bytes of SHAKE256 of c̃ (`xofN_fips`), so SampleInBall of FIPS 204
   ends at the budget n + 1 (`sampleInBall_eq`, `fips_standard`). This removes the last condition.

   fips_sample_of_tape: a challenge drawn from `tapeN shakeK keccakF n` is a SampleInBall of FIPS 204 that
     ends at the budget n + 1 of the challenge stream, for every budget of ExpandA.
   dfq65x2_verify_sound_budget, dfq65x2_verify_ctx_sound_budget: an accepting run has a budget n + 1 at which
     SampleInBall ends, and FIPS 204 accepts at the budgets (a, n + 1) for every a at which ExpandA ends.
   dfq65x2_verify_sound_complete, dfq65x2_verify_ctx_sound_complete: an accepting run reads a message, a
     signature (and a context) that FIPS 204 accepts (`FIPS204.Verdict … true`).
   dfq65x2_verify_sound_complete_anthropic, dfq65x2_verify_ctx_sound_complete_anthropic: the same with
     `L7.AVerify … = some true`.
   dfq65x2_verify_iff, dfq65x2_verify_ctx_iff (and `_anthropic`): with the hypotheses of the KS theorems, the
     frame returns the success word if and only if FIPS 204 (resp. Anthropic's ML_DSA.Verify) accepts. -/
import L1c.Reach
import L1b.Anthropic

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (selector)
open MLDSA.KS.Rec (sgnOf)

/-- A challenge drawn by the sampler of the base model from the tape `tapeN shakeK keccakF n` (the tape of the
    run at length n) is a run of SampleInBall of FIPS 204 that ends within n + 1 blocks of SHAKE256. -/
theorem fips_sample_of_tape (A n : Nat) (ct : Bytes) (c : Nat → Nat)
    (hc : sampleNoble .l65 (sgnOf (tapeN shakeK keccakF n (ct.map UInt8.toNat)))
      ((tapeN shakeK keccakF n (ct.map UInt8.toNat)).drop 8) = some c) :
    (FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1)) ct).isSome := by
  have hb := tapeN_lt shakeK keccakF n (ct.map UInt8.toNat) (shakeK_lt _)
  have hl := tapeN_len8 shakeK keccakF n (ct.map UInt8.toNat) (shakeK_length _)
  have e := FIPS204.sampleInBall_eq .l65 (fips A (n + 1)) ct
  rw [(xofN_fips A n).tape ct, signs_of _ hb hl, draws_of _ hb, hc, fips_standard] at e
  cases h : FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1)) ct with
  | none => rw [h] at e; cases e
  | some _ => rfl

/-- The bytes of the calldata where a byte string is. -/
theorem cdBytes_of (E : Env3) (off : Nat) (s : Bytes) (h : SigAt E.toEnv.cd off s) : cdBytes E off s.length = s := by
  apply bytes_ext _ _ s.length (cdBytes_length _ _ _) rfl
  intro i hi
  have := cdBytes_at E off s.length i (by rw [cdBytes_length]; exact hi)
  rw [h i hi] at this
  exact this.symm

theorem sigDecode_take (sig : Bytes) : (FIPS204.sigDecode .l65 sig).1 = sig.take 48 :=
  FIPS204.sigDecode_c .l65 sig

/-! Soundness with an explicit budget. -/

/-- **An accepting run of `verify(bytes,bytes32,bytes)` has a budget.** There is n such that SampleInBall of
    FIPS 204 ends on c̃ within n + 1 blocks of SHAKE256 (whatever the budget of ExpandA), and FIPS 204 accepts
    the message and signature read in the calldata at the budgets (a, n + 1), for every a at which ExpandA of
    the key ends. -/
theorem dfq65x2_verify_sound_budget (pk : Bytes) (key : Key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so n, Abi3 E po so 3309 ∧
      (∀ A, (FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1))
        (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome) ∧
      ∀ a c, expandNoble .l65 (fips a c) pk = some key →
        FIPS204.Verify .l65 (FIPS204.shake a (n + 1)) pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] =
          some true := by
  obtain ⟨po, so, hA, -, n, c, hc, -⟩ := dfq65x2_verify_sound_ends key shakeK E impl helper hash fw T callee addr dir X
    keccakF Y hraw hsel h4 hsz hok
  have hs : ∀ A, (FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1))
      (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome := fun A => by
    rw [sigDecode_take]
    exact fips_sample_of_tape A n _ c hc
  refine ⟨po, so, n, hA, hs, fun a c' hk => ?_⟩
  have hk' := key_at .l65 a c' pk key hk a (n + 1) (Nat.le_refl _)
  obtain ⟨po', so', hA', hne⟩ := dfq65x2_verify_sound_fips a n pk key hk' E impl helper hash fw T callee addr dir X Y
    hraw hsel h4 hsz hok
  have e : so' = so := hA'.hso.symm.trans hA.hso
  subst e
  exact fips_accept_of_noble a (n + 1) pk _ _ [] key hk' hpk (Nat.zero_le _) (hs a) hne

/-- **An accepting run of `verify(bytes,bytes,bytes,bytes)` has a budget**, with the message, signature and
    context read in the calldata. -/
theorem dfq65x2_verify_ctx_sound_budget (pk : Bytes) (key : Key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl n, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      (∀ A, (FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1))
        (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome) ∧
      ∀ a c, expandNoble .l65 (fips a c) pk = some key →
        FIPS204.Verify .l65 (FIPS204.shake a (n + 1)) pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
          (cdBytes E (4 + co + 32) cl) = some true := by
  obtain ⟨po, mo, so, co, ml, cl, hA, hcl, -, n, c, hc, -⟩ := dfq65x2_verify_ctx_sound_ends key shakeK E impl helper hash
    fw T callee addr dir X keccakF (perm800_shakeK E helper Y) hraw hsel h4 hsz hok
  have hs : ∀ A, (FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1))
      (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome := fun A => by
    rw [sigDecode_take]
    exact fips_sample_of_tape A n _ c hc
  refine ⟨po, mo, so, co, ml, cl, n, hA, hcl, hs, fun a c' hk => ?_⟩
  have hk' := key_at .l65 a c' pk key hk a (n + 1) (Nat.le_refl _)
  obtain ⟨po', mo', so', co', ml', cl', hA', -, hne⟩ := dfq65x2_verify_ctx_sound_fips a n pk key hk' E impl helper hash
    fw T callee addr dir X Y hraw hsel h4 hsz hok
  have em : mo' = mo := hA'.hmo.symm.trans hA.hmo
  have es : so' = so := hA'.hso.symm.trans hA.hso
  have ec : co' = co := hA'.hco.symm.trans hA.hco
  subst em es ec
  have eml : ml' = ml := hA'.hml.symm.trans hA.hml
  have ecl : cl' = cl := hA'.hcl.symm.trans hA.hcl
  subst eml ecl
  have hlen : (cdBytes E (4 + co' + 32) cl').length ≤ 255 := by
    rw [cdBytes_length]; exact hcl
  exact fips_accept_of_noble a (n + 1) pk _ _ _ key hk' hpk hlen (hs a) hne

/-! Soundness without condition. -/

/-- **An accepting run of `verify(bytes,bytes32,bytes)` reads a message and a signature that FIPS 204
    accepts**: the conclusion `Verdict … true` of FIPS 204 ML-DSA.Verify (Algorithm 3, empty context), with
    no hypothesis on SampleInBall. -/
theorem dfq65x2_verify_sound_complete (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      FIPS204.Verdict .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] true := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨po, so, n, hA, -, hv⟩ := dfq65x2_verify_sound_budget pk key hpk E impl helper hash fw T callee addr dir X Y
    hraw hsel h4 hsz hok
  exact ⟨po, so, hA, a, n + 1, hv a c hk⟩

/-- **An accepting run of `verify(bytes,bytes,bytes,bytes)` reads a message, a signature and a context that
    FIPS 204 accepts**, with no hypothesis on SampleInBall. -/
theorem dfq65x2_verify_ctx_sound_complete (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      FIPS204.Verdict .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) true := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨po, mo, so, co, ml, cl, n, hA, hcl, -, hv⟩ := dfq65x2_verify_ctx_sound_budget pk key hpk E impl helper hash fw
    T callee addr dir X Y hraw hsel h4 hsz hok
  exact ⟨po, mo, so, co, ml, cl, hA, hcl, a, n + 1, hv a c hk⟩

/-- The same against Anthropic's ML_DSA.Verify: `L7.AVerify … = some true`. -/
theorem dfq65x2_verify_sound_complete_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      L7.AVerify .l65 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] = some true := by
  obtain ⟨po, so, hA, hv⟩ := dfq65x2_verify_sound_complete pk key hkey hpk E impl helper hash fw T callee addr dir X Y
    hraw hsel h4 hsz hok
  exact ⟨po, so, hA, (L7.verdict_iff .l65 pk _ _ [] (Nat.zero_le _) true).mp hv⟩

/-- The same against Anthropic's ML_DSA.Verify, for a context of at most 255 bytes. -/
theorem dfq65x2_verify_ctx_sound_complete_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      L7.AVerify .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl) =
        some true := by
  obtain ⟨po, mo, so, co, ml, cl, hA, hcl, hv⟩ := dfq65x2_verify_ctx_sound_complete pk key hkey hpk E impl helper hash
    fw T callee addr dir X Y hraw hsel h4 hsz hok
  have hlen : (cdBytes E (4 + co + 32) cl).length ≤ 255 := by
    rw [cdBytes_length]; exact hcl
  exact ⟨po, mo, so, co, ml, cl, hA, hcl, (L7.verdict_iff .l65 pk _ _ _ hlen true).mp hv⟩

/-! Both directions. -/

/-- **`verify(bytes,bytes32,bytes)` returns the success word if and only if FIPS 204 accepts** the message and
    the signature of the calldata (ML-DSA.Verify, Algorithm 3, empty context, at some budget of SHAKE), under the
    hypotheses of the KS theorems on the frame and a public key of 1,952 bytes whose ExpandA ends. -/
theorem dfq65x2_verify_iff (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends E (.ret (wordBytes OKW)) ↔ FIPS204.Verdict .l65 pk msg sig [] true := by
  constructor
  · intro hok
    obtain ⟨po', so', hA', hv⟩ := dfq65x2_verify_sound_complete pk key hkey hpk E impl helper hash fw T callee addr dir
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
    exact dfq65x2_verify_verdict pk key hkey hpk E impl helper hash fw T callee addr dir X Y hraw po so msg sig A hml hm
      hs true hb

/-- **`verify(bytes,bytes,bytes,bytes)` returns 1 if and only if FIPS 204 accepts** the message, the signature
    (3,309 bytes) and the context (at most 255 bytes) of the calldata. -/
theorem dfq65x2_verify_ctx_iff (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pk msg sig ctx true := by
  constructor
  · intro hok
    obtain ⟨po', mo', so', co', ml', cl', hA', -, hv⟩ := dfq65x2_verify_ctx_sound_complete pk key hkey hpk E impl helper
      hash fw T callee addr dir X Y hraw A.sel (by have := A.head; omega) A.size hok
    have em : mo' = mo := hA'.hmo.symm.trans A.hmo
    have es : so' = so := hA'.hso.symm.trans A.hso
    have ec : co' = co := hA'.hco.symm.trans A.hco
    subst em es ec
    have eml : ml' = msg.length := hA'.hml.symm.trans A.hml
    have ecl : cl' = ctx.length := hA'.hcl.symm.trans A.hcl
    subst eml ecl
    rw [show (3309 : Nat) = sig.length from hsl.symm, cdBytes_of E _ msg hm, cdBytes_of E _ sig hs,
      cdBytes_of E _ ctx hc'] at hv
    exact hv
  · intro hb
    exact dfq65x2_verify_ctx_verdict pk key hkey hpk E impl helper hash fw T callee addr dir X Y hraw po mo so co msg sig
      ctx A hsl hcl hm hs hc' true hb

/-- **`verify(bytes,bytes32,bytes)` returns the success word if and only if Anthropic's ML_DSA.Verify
    accepts** (empty context). -/
theorem dfq65x2_verify_iff_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends E (.ret (wordBytes OKW)) ↔ L7.AVerify .l65 pk msg sig [] = some true :=
  (dfq65x2_verify_iff pk key hkey hpk E impl helper hash fw T callee addr dir X Y hraw po so msg sig A hml hm hs).trans
    (L7.verdict_iff .l65 pk msg sig [] (Nat.zero_le _) true)

/-- **`verify(bytes,bytes,bytes,bytes)` returns 1 if and only if Anthropic's ML_DSA.Verify accepts**, for a
    context of at most 255 bytes. -/
theorem dfq65x2_verify_ctx_iff_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pk msg sig ctx = some true :=
  (dfq65x2_verify_ctx_iff pk key hkey hpk E impl helper hash fw T callee addr dir X Y hraw po mo so co msg sig ctx A hsl
    hcl hm hs hc').trans (L7.verdict_iff .l65 pk msg sig ctx hcl true)

end MLDSA.KS.Host
