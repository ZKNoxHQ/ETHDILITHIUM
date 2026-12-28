/- SPDX-License-Identifier: MIT
   The two `verify` functions of DFQ65X2 against FIPS 204 (transcription of nist-lean 2.0.0).

   Host/ShakeLink.lean ends with `dfq65x2_verify_fips`, `dfq65x2_verify_ctx_fips` and their `_sound_fips`
   forms: a run of the deployed code against `verifyNoble .l65 (fips blocksA (n + 1))`, the Noble model with
   the SHAKE of MLDSA/Shake.lean cut after blocksA blocks of SHAKE128 and n + 1 blocks of SHAKE256 for the
   challenge. nist-lean 2.0.0 relates that model to `FIPS204.Verify`, the transcription of Algorithms 3
   and 8 of FIPS 204 (MLDSA/Fips204.lean), on `FIPS204.shake`, SHAKE128 and SHAKE256 of the bit-level
   transcription of FIPS 202 (MLDSA/Fips202.lean): `fips_standard` (the two XOFs are equal),
   `FIPS204.accept_iff` (same acceptances, no hypothesis) and `FIPS204.verify_eq_noble` (same answer on
   a key of the right length when the streams suffice for ExpandA and SampleInBall).

   The theorems below keep every hypothesis of the KS theorems and replace the verdict of `verifyNoble`
   by the verdict of `FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1))`. The general forms add:
     hpk  the public key has 1952 bytes (FIPS 204 checks the length, `expandNoble` does not);
     hc   SampleInBall of FIPS 204 ends within the n + 1 blocks of the challenge stream.
   The ExpandA half of `FIPS204.Enough` follows from `hkey`. Without hc a rejection of the standard and
   `none` of the model can meet at the same budgets (see MLDSA/Nist.lean), so `hc` is needed for
   verdicts `false`; the `_accept_nist` forms state the accepting case without hpk and hc.

   dfq65x2_verify_nist, dfq65x2_verify_ctx_nist: the frame returns the verdict b of FIPS 204.
   dfq65x2_verify_accept_nist, dfq65x2_verify_ctx_accept_nist: the same for b = true, no new hypothesis.
   dfq65x2_verify_sound_nist, dfq65x2_verify_ctx_sound_nist: a run that returns the success word reads a
   signature that FIPS 204 accepts (`= some true`, hence does not reject), as soon as SampleInBall ends
   on it within the budget. -/
import MLDSA.KS.Host.ShakeLink
import MLDSA.Nist

namespace MLDSA.FIPS204

/-- With a context of at most 255 bytes and streams long enough for the two sampling loops, FIPS 204
    gives a verdict. -/
theorem verify_isSome (p : Level) (H : Xof) (pk M sigma ctx : Bytes) (hctx : ¬ctx.length > 255)
    (en : Enough p H pk sigma) : (Verify p H pk M sigma ctx).isSome := by
  obtain ⟨A, hA⟩ := Option.isSome_iff_exists.mp en.1
  obtain ⟨c, hc⟩ := Option.isSome_iff_exists.mp en.2
  unfold Verify Verify_internal
  rw [if_neg hctx]
  dsimp only
  split
  · rfl
  · rcases hpd : pkDecode p pk with ⟨rho, t1⟩
    rcases hsd : sigDecode p sigma with ⟨cT, z, h⟩
    rw [hpd] at hA
    rw [hsd] at hc
    dsimp only at hA hc ⊢
    cases h with
    | none => rfl
    | some h =>
      dsimp only
      rw [hA]
      dsimp only
      rw [hc]
      rfl

end MLDSA.FIPS204

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2

/-- FIPS 204 and the Noble model at the same budgets, for the key expanded by the model. -/
theorem fips_eq_noble (blocksA blocksC : Nat) (pk msg sig ctx : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA blocksC) pk = some key) (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA blocksC) (FIPS204.sigDecode .l65 sig).1).isSome) :
    FIPS204.Verify .l65 (FIPS204.shake blocksA blocksC) pk msg sig ctx =
      verifyNoble .l65 (fips blocksA blocksC) pk msg sig ctx := by
  rw [← fips_standard] at hc ⊢
  apply FIPS204.verify_eq_noble _ _ _ _ _ _ hpk
  refine ⟨?_, hc⟩
  rw [FIPS204.pkDecode_rho]
  rw [FIPS204.expandNoble_eq] at hkey
  cases hA : FIPS204.ExpandA .l65 (fips blocksA blocksC) (pk.take 32) with
  | none => rw [hA] at hkey; exact absurd hkey (by simp)
  | some A => rfl

/-- An acceptance of FIPS 204 is an acceptance of the Noble model at the same budgets. -/
theorem noble_of_fips_accept (blocksA blocksC : Nat) (pk msg sig ctx : Bytes)
    (h : FIPS204.Verify .l65 (FIPS204.shake blocksA blocksC) pk msg sig ctx = some true) :
    verifyNoble .l65 (fips blocksA blocksC) pk msg sig ctx = some true := by
  rw [← fips_standard] at h
  exact (FIPS204.accept_iff _ _ _ _ _ _).mp h

/-- A run of the model that does not reject, with SampleInBall of FIPS 204 ending within the budget,
    is an acceptance of FIPS 204. -/
theorem fips_accept_of_noble (blocksA blocksC : Nat) (pk msg sig ctx : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA blocksC) pk = some key) (hpk : pk.length = 1952)
    (hctx : ctx.length ≤ 255)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA blocksC) (FIPS204.sigDecode .l65 sig).1).isSome)
    (hne : verifyNoble .l65 (fips blocksA blocksC) pk msg sig ctx ≠ some false) :
    FIPS204.Verify .l65 (FIPS204.shake blocksA blocksC) pk msg sig ctx = some true := by
  have he := fips_eq_noble blocksA blocksC pk msg sig ctx key hkey hpk hc
  have hs : (FIPS204.Verify .l65 (FIPS204.shake blocksA blocksC) pk msg sig ctx).isSome := by
    apply FIPS204.verify_isSome _ _ _ _ _ _ (by omega)
    refine ⟨?_, hc⟩
    rw [← fips_standard, FIPS204.pkDecode_rho]
    rw [FIPS204.expandNoble_eq] at hkey
    cases hA : FIPS204.ExpandA .l65 (fips blocksA blocksC) (pk.take 32) with
    | none => rw [hA] at hkey; exact absurd hkey (by simp)
    | some A => rfl
  rw [he] at hs ⊢
  cases hv : verifyNoble .l65 (fips blocksA blocksC) pk msg sig ctx with
  | none => rw [hv] at hs; exact absurd hs (by simp)
  | some v =>
    cases v with
    | false => exact absurd hv hne
    | true => rfl

section Nist
open MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (selector)

/-- `verify(bytes,bytes32,bytes)` returns the verdict of FIPS 204 ML-DSA.Verify (Algorithm 3, empty
    context) on SHAKE128 and SHAKE256 of FIPS 202. -/
theorem dfq65x2_verify_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65x2_verify_fips blocksA n pk key hkey E impl helper hash fw T callee addr dir X Y hraw po so msg sig A hml hm
    hs b ((fips_eq_noble blocksA (n + 1) pk msg sig [] key hkey hpk hc).symm.trans hb)

/-- `verify(bytes,bytes,bytes,bytes)` returns the verdict of FIPS 204 ML-DSA.Verify (Algorithm 3) on
    SHAKE128 and SHAKE256 of FIPS 202, for a signature of 3,309 bytes and a context of at most 255
    bytes. -/
theorem dfq65x2_verify_ctx_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65x2_verify_ctx_fips blocksA n pk key hkey E impl helper hash fw T callee addr dir X Y hraw po mo so co msg sig
    ctx A hsl hcl hm hs hc' b ((fips_eq_noble blocksA (n + 1) pk msg sig ctx key hkey hpk hc).symm.trans hb)

/-- `verify(bytes,bytes32,bytes)` returns the success word on every signature that FIPS 204 accepts,
    with no hypothesis beyond those of `dfq65x2_verify_fips`. -/
theorem dfq65x2_verify_accept_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some true) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict true), m'), buf') :=
  dfq65x2_verify_fips blocksA n pk key hkey E impl helper hash fw T callee addr dir X Y hraw po so msg sig A hml hm
    hs true (noble_of_fips_accept blocksA (n + 1) pk msg sig [] hb)

/-- `verify(bytes,bytes,bytes,bytes)` returns 1 on every signature that FIPS 204 accepts, with no
    hypothesis beyond those of `dfq65x2_verify_ctx_fips`. -/
theorem dfq65x2_verify_ctx_accept_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig ctx = some true) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC true), m'), buf') :=
  dfq65x2_verify_ctx_fips blocksA n pk key hkey E impl helper hash fw T callee addr dir X Y hraw po mo so co msg sig
    ctx A hsl hcl hm hs hc' true (noble_of_fips_accept blocksA (n + 1) pk msg sig ctx hb)

/-- An accepting run of `verify(bytes,bytes32,bytes)`: the signature read in the calldata is accepted by
    FIPS 204 ML-DSA.Verify (so FIPS 204 does not reject it) once SampleInBall ends on it within the
    n + 1 blocks of challenge stream. -/
theorem dfq65x2_verify_sound_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW)))
    (hpk : pk.length = 1952) :
    ∃ po so, Abi3 E po so 3309 ∧
      ((FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1))
          (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome →
        FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) []
          = some true) := by
  obtain ⟨po, so, hA, hne⟩ := dfq65x2_verify_sound_fips blocksA n pk key hkey E impl helper hash fw T callee addr dir
    X Y hraw hsel h4 hsz hok
  exact ⟨po, so, hA, fun hc =>
    fips_accept_of_noble blocksA (n + 1) pk _ _ [] key hkey hpk (Nat.zero_le _) hc hne⟩

/-- An accepting run of `verify(bytes,bytes,bytes,bytes)`: FIPS 204 accepts the message, signature and
    context read in the calldata once SampleInBall ends on the signature within the budget. -/
theorem dfq65x2_verify_ctx_sound_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key shakeK impl helper hash fw T callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1)))
    (hpk : pk.length = 1952) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      ((FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1))
          (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome →
        FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk (cdBytes E (4 + mo + 32) ml)
          (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl) = some true) := by
  obtain ⟨po, mo, so, co, ml, cl, hA, hcl, hne⟩ := dfq65x2_verify_ctx_sound_fips blocksA n pk key hkey E impl helper
    hash fw T callee addr dir X Y hraw hsel h4 hsz hok
  refine ⟨po, mo, so, co, ml, cl, hA, hcl, fun hc => ?_⟩
  have hlen : (cdBytes E (4 + co + 32) cl).length ≤ 255 := by
    rw [cdBytes_length]; exact hcl
  exact fips_accept_of_noble blocksA (n + 1) pk _ _ _ key hkey hpk hlen hc hne

end Nist

end MLDSA.KS.Host
