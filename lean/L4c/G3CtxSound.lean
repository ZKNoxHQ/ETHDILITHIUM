/- SPDX-License-Identifier: MIT
   L4c: soundness of `verify(bytes,bytes,bytes,bytes)` of DFQ65G3 and its corollaries without budgets
   (ports of the ctx parts of Host/Full, L1c/Reach, Host/ShakeLink, Host/Nist, L1b/Frame, L1b/Anthropic,
   L1c/Complete to the G3 host).

   dfq65g3_verify_ctx_sound_n(_noble): an accepting run (the word 1) has well-formed calldata, an empty
     key argument, 3,309 signature bytes, a context of at most 255 bytes, and the base model does not
     reject at any tape length.
   verify4_divG3, dfq65g3_verify_ctx_sound_ends: the challenge is drawn from finitely many blocks.
   dfq65g3_verify_ctx_sound_fips/_nist/_verdict/_anthropic/_budget/_complete(_anthropic), and
   dfq65g3_verify_ctx_iff(_anthropic): FIPS 204 and Anthropic's ML_DSA.Verify, both directions. -/
import L4c.G3CtxAny
import MLDSA.KS.HostG3.Revert4
import L4c.G3Loop

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef PolyOf selector)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm

/-- An accepting run of `verify(bytes,bytes,bytes,bytes)`: well-formed calldata, an empty key argument,
    3,309 signature bytes, a context of at most 255 bytes, and no rejection by the base model, whatever
    the number of blocks of its challenge tape. -/
theorem dfq65g3_verify_ctx_sound_n (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P) (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      ∀ n, coreNoble .l65 (xofN H P n) key (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) ≠ some false := by
  have C := X.host
  rcases verify4_decG3 E impl helper C hsel h4 hsz [] (fun _ => 0) 0 []
    with ⟨po, mo, so, co, pl, ml, sl, cl, D⟩ | r
  · by_cases hl : sl = 3309
    · subst hl
      by_cases hp : pl = 0
      · subst hp
        by_cases hc : cl ≤ 255
        · have A := abi4_of_dec E po mo so co ml 3309 cl D hsel hsz
          refine ⟨po, mo, so, co, ml, cl, A, hc, fun n hf => ?_⟩
          have e : Ends E (.ret (verdictC false)) :=
            dfq65g3_verify_ctx_any_n key H E impl helper callee addr dir X P Y hraw po mo so co
              (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl)
              (by rw [cdBytes_length, cdBytes_length, cdBytes_length]; exact A) (cdBytes_length _ _ _)
              (by rw [cdBytes_length]; exact hc) (cdBytes_at _ _ _) (cdBytes_at _ _ _) (cdBytes_at _ _ _) n false hf
          exact one_ne (Res.ret.inj (ends_unique E _ _ hok e trivial trivial))
        · have e := ends_of E _ (verify4_ctxG3 E impl helper C po mo so co ml cl D hsel hsz
            (by omega) [] (fun _ => 0) 0 [])
          exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
      · have e := ends_of E _ (verify4_keyG3 E impl helper C po mo so co pl ml cl D hsel hsz hp []
          (fun _ => 0) 0 [])
        exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
    · have e := ends_of E _ (verify4_lengthG3 E impl helper C po mo so co pl ml sl cl D hsel hsz hl []
        (fun _ => 0) 0 [])
      exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
  · exact Res.noConfusion (ends_unique E _ _ hok (ends_of E _ r) trivial trivial)

theorem dfq65g3_verify_ctx_sound_n_noble (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hx : XofN X0 H P n) (pk : Bytes) (key : Key) (hkey : expandNoble .l65 X0 pk = some key) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (Y : Perm800 E H helper P)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      verifyNoble .l65 X0 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) ≠ some false := by
  obtain ⟨po, mo, so, co, ml, cl, A, hc, hne⟩ :=
    dfq65g3_verify_ctx_sound_n key H E impl helper callee addr dir X P Y hraw hsel h4 hsz hok
  refine ⟨po, mo, so, co, ml, cl, A, hc, fun hf => hne n ?_⟩
  rw [← core_xofN X0 H P n hx]
  exact verify_core X0 pk _ _ _ key hkey false hf

/-- `verify(bytes,bytes,bytes,bytes)` on a signature of 3,309 bytes whose hints and response pass and a
    context of at most 255 bytes: when the sampler never draws the challenge, the frame does not end. -/
theorem verify4_divG3 (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) (hr : Rows)
    (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hr) (hg : goodN .l65 (fields .l65 sig) = true)
    (hnv : ∀ n c, sampleNoble .l65 (sgnOf (tapeN H P n ((sig.take 48).map UInt8.toNat)))
      ((tapeN H P n ((sig.take 48).map UInt8.toNat)).drop 8) ≠ some c) :
    NoHalt E ⟨0, [], fun _ => 0, 0⟩ [] := by
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hmlt : msg.length < 2^64 := by have := A.mob; have := A.size; omega
  have hl := hsl
  have hmu : MuRunG3F E H key impl helper so msg ctx := by
    by_cases h800 : 66 + ctx.length + msg.length = 800
    · exact mu_800G3 key H E impl helper callee addr dir X P Y so msg ctx h800
    · exact (mu_ne800G3 key H E impl helper callee addr dir X so msg ctx
        (by have := A.mob; have := A.size; omega) h800).f
  have A' : Abi4 E po mo so co msg.length 3309 ctx.length := hsl ▸ A
  have r1 := entry_setupCG3 E impl helper X.host po mo so co msg.length ctx.length A' hcl []
    (fun _ => 0) 0 []
  obtain ⟨eb, elen, etr, eok, efail⟩ := e6cG3_read E (fun _ => 0) hz0 ctx.length msg.length (4 + co + 32) (4 + mo + 32)
    hcl hmlt
  obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp, hl48⟩ := decode_acceptCG3 E impl helper X.host callee X.self
    (4 + so + 32) hsg helper (4 + so + 32) 0x67874cf impl []
    (e6cG3 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) eb 0 [] hr
    (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn) ((good_iff _ _ sig hl hs).mp hg)
  -- the message hash
  have tl : wordAt M1 0x3d60 = 66 + ctx.length + msg.length := by
    rw [← elen]
    apply Rec.wordAt_congr
    intro j hj
    exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
  have hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x3dc0 + i) =
      if i = 0 then 0 else if i = 1 then ctx.length else if i < 2 + ctx.length then (ctx.getD (i - 2) 0).toNat
        else (msg.getD (i - 2 - ctx.length) 0).toNat := by
    intro i hi
    rw [hfr1 _ (Or.inr (by omega)) (Or.inr (by omega)), etr i hi]
    by_cases h0 : i = 0
    · rw [if_pos h0, if_pos h0]
    · rw [if_neg h0, if_neg h0]
      by_cases h1 : i = 1
      · rw [if_pos h1, if_pos h1]
      · rw [if_neg h1, if_neg h1]
        by_cases h2 : i < 2 + ctx.length
        · rw [if_pos h2, if_pos h2, hc _ (by omega)]
        · rw [if_neg h2, if_neg h2, hm _ (by omega)]
  have hT := transcript_eqCG3 E M1 key msg ctx X.trLen hcl (by rw [X.root]; exact X.dirTr) hm1
  obtain ⟨M2, rds2, buf2, r3, hM2, hmu2, hroot, hdir, hkeep, hfa, hfb⟩ := hmu M1 2048 o1 hM1 tl hfp hT
  have keep : ∀ a n, 2528 ≤ a → a + n ≤ 15712 → readMem M2 a n = readMem M1 a n := fun a n h1 h2 =>
    rm_ext _ _ a a n (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have keepw : ∀ a, 2528 ≤ a → a + 32 ≤ 15712 → wordAt M2 a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have hct2 : readMem M2 13568 48 = (sig.take 48).map UInt8.toNat := by
    rw [keep _ _ (by omega) (by omega)]
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  have D := stage_divG3 key H E impl helper callee addr dir X P Y.permEnv (4 + so + 32) _ hnv 0x67874cf [impl]
    M2 rds2 buf2 hM2 hct2 (by rw [keepw _ (by omega) (by omega)]; exact hl48) hfa hfb
  exact div_of_run (run_trans (run_trans r1 r2) r3) D

/-- **An accepting run of `verify(bytes,bytes,bytes,bytes)` has read finitely many blocks of the refill**,
    with the message, signature and context read in the calldata. -/
theorem dfq65g3_verify_ctx_sound_ends (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P) (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      (∀ n, coreNoble .l65 (xofN H P n) key (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) ≠ some false) ∧
      ∃ n c, sampleNoble .l65 (sgnOf (tapeN H P n (((cdBytes E (4 + so + 32) 3309).take 48).map UInt8.toNat)))
          ((tapeN H P n (((cdBytes E (4 + so + 32) 3309).take 48).map UInt8.toNat)).drop 8) = some c ∧
        coreNoble .l65 (xofN H P n) key (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
          (cdBytes E (4 + co + 32) cl) = some true := by
  obtain ⟨po, mo, so, co, ml, cl, A, hcl, hne⟩ :=
    dfq65g3_verify_ctx_sound_n key H E impl helper callee addr dir X P Y hraw hsel h4 hsz hok
  refine ⟨po, mo, so, co, ml, cl, A, hcl, hne, ?_⟩
  generalize hsig : cdBytes E (4 + so + 32) 3309 = sig at hne ⊢
  have hl : sig.length = 3309 := by rw [← hsig, cdBytes_length]
  cases hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) with
  | none => exact absurd (core_hint_none _ key _ sig _ hl hn) (hne 0)
  | some hr =>
    cases hg : goodN .l65 (fields .l65 sig) with
    | false => exact absurd (core_good_false _ key _ sig _ hl hr hn hg) (hne 0)
    | true =>
      by_cases hex : ∃ n c, sampleNoble .l65 (sgnOf (tapeN H P n ((sig.take 48).map UInt8.toNat)))
          ((tapeN H P n ((sig.take 48).map UInt8.toNat)).drop 8) = some c
      · obtain ⟨n, c, hc⟩ := hex
        obtain ⟨b, hb⟩ := core_some H P n X.shakeBytes X.shakeLen key (cdBytes E (4 + mo + 32) ml) sig
          (cdBytes E (4 + co + 32) cl) hl hr hn hg c hc
        refine ⟨n, c, hc, ?_⟩
        cases b with
        | false => exact absurd hb (hne n)
        | true => exact hb
      · exfalso
        have D := verify4_divG3 key H E impl helper callee addr dir X P Y po mo so co (cdBytes E (4 + mo + 32) ml)
          sig (cdBytes E (4 + co + 32) cl) (by rw [cdBytes_length, cdBytes_length, hl]; exact A) hl
          (by rw [cdBytes_length]; exact hcl) (cdBytes_at _ _ _) (by rw [← hsig]; exact cdBytes_at _ _ _)
          (cdBytes_at _ _ _) hr hn hg (fun n c hc => hex ⟨n, c, hc⟩)
        obtain ⟨m', b', hR⟩ := hok
        exact D 0 (.ret (wordBytes 1)) m' b' trivial hR

/-- An accepting run of `verify(bytes,bytes,bytes,bytes)`. -/
theorem dfq65g3_verify_ctx_sound_fips (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      verifyNoble .l65 (fips blocksA (n + 1)) pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) ≠ some false :=
  dfq65g3_verify_ctx_sound_n_noble (fips blocksA (n + 1)) shakeK keccakF n (xofN_fips blocksA n) pk key hkey E impl helper callee addr dir X (perm800_shakeK E helper Y) hraw hsel h4 hsz hok

/-- An accepting run of `verify(bytes,bytes,bytes,bytes)`: FIPS 204 accepts the message, signature and
    context read in the calldata once SampleInBall ends on the signature within the budget. -/
theorem dfq65g3_verify_ctx_sound_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1)))
    (hpk : pk.length = 1952) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      ((FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1))
          (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome →
        FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk (cdBytes E (4 + mo + 32) ml)
          (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl) = some true) := by
  obtain ⟨po, mo, so, co, ml, cl, hA, hcl, hne⟩ := dfq65g3_verify_ctx_sound_fips blocksA n pk key hkey E impl helper callee addr dir X Y hraw hsel h4 hsz hok
  refine ⟨po, mo, so, co, ml, cl, hA, hcl, fun hc => ?_⟩
  have hlen : (cdBytes E (4 + co + 32) cl).length ≤ 255 := by
    rw [cdBytes_length]; exact hcl
  exact fips_accept_of_noble blocksA (n + 1) pk _ _ _ key hkey hpk hlen hc hne

/-- **An accepting run of `verify(bytes,bytes,bytes,bytes)`, without budgets**: the same three facts on the
    message, signature and context read in the calldata. -/
theorem dfq65g3_verify_ctx_sound_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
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
  obtain ⟨po, mo, so, co, ml, cl, hA, hcl, -⟩ := dfq65g3_verify_ctx_sound_fips a 0 pk key
    (key_at .l65 a c pk key hk a 1 (Nat.le_refl _)) E impl helper callee addr dir X Y hraw hsel h4 hsz hok
  have hlen : (cdBytes E (4 + co + 32) cl).length ≤ 255 := by
    rw [cdBytes_length]; exact hcl
  refine ⟨po, mo, so, co, ml, cl, hA, hcl, fips_of_nonreject a c pk _ _ _ key hk hpk hlen ?_⟩
  intro A' n ha
  obtain ⟨po', mo', so', co', ml', cl', hA', -, hne⟩ := dfq65g3_verify_ctx_sound_fips A' n pk key
    (key_at .l65 a c pk key hk A' (n + 1) ha) E impl helper callee addr dir X Y hraw hsel h4 hsz hok
  have em : mo' = mo := hA'.hmo.symm.trans hA.hmo
  have es : so' = so := hA'.hso.symm.trans hA.hso
  have ec : co' = co := hA'.hco.symm.trans hA.hco
  subst em es ec
  have eml : ml' = ml := hA'.hml.symm.trans hA.hml
  have ecl : cl' = cl := hA'.hcl.symm.trans hA.hcl
  subst eml ecl
  exact hne

/-- **An accepting run of `verify(bytes,bytes,bytes,bytes)` against Anthropic's ML_DSA.Verify**: the same
    three facts on the message, signature and context (at most 255 bytes) read in the calldata. -/
theorem dfq65g3_verify_ctx_sound_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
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
  obtain ⟨po, mo, so, co, ml, cl, hA, hcl, h1, -, h3⟩ := dfq65g3_verify_ctx_sound_verdict pk key hkey hpk E impl helper callee addr dir X Y hraw hsel h4 hsz hok
  have hlen : (cdBytes E (4 + co + 32) cl).length ≤ 255 := by
    rw [cdBytes_length]; exact hcl
  exact ⟨po, mo, so, co, ml, cl, hA, hcl, anthropic_of_fips pk _ _ _ hlen h1 h3⟩

/-- **An accepting run of `verify(bytes,bytes,bytes,bytes)` has a budget**, with the message, signature and
    context read in the calldata. -/
theorem dfq65g3_verify_ctx_sound_budget (pk : Bytes) (key : Key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl n, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      (∀ A, (FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1))
        (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome) ∧
      ∀ a c, expandNoble .l65 (fips a c) pk = some key →
        FIPS204.Verify .l65 (FIPS204.shake a (n + 1)) pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
          (cdBytes E (4 + co + 32) cl) = some true := by
  obtain ⟨po, mo, so, co, ml, cl, hA, hcl, -, n, c, hc, -⟩ := dfq65g3_verify_ctx_sound_ends key shakeK E impl helper callee addr dir X keccakF (perm800_shakeK E helper Y) hraw hsel h4 hsz hok
  have hs : ∀ A, (FIPS204.SampleInBall .l65 (FIPS204.shake A (n + 1))
      (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome := fun A => by
    rw [sigDecode_take]
    exact fips_sample_of_tape A n _ c hc
  refine ⟨po, mo, so, co, ml, cl, n, hA, hcl, hs, fun a c' hk => ?_⟩
  have hk' := key_at .l65 a c' pk key hk a (n + 1) (Nat.le_refl _)
  obtain ⟨po', mo', so', co', ml', cl', hA', -, hne⟩ := dfq65g3_verify_ctx_sound_fips a n pk key hk' E impl helper callee addr dir X Y hraw hsel h4 hsz hok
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

/-- **An accepting run of `verify(bytes,bytes,bytes,bytes)` reads a message, a signature and a context that
    FIPS 204 accepts**, with no hypothesis on SampleInBall. -/
theorem dfq65g3_verify_ctx_sound_complete (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      FIPS204.Verdict .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) true := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨po, mo, so, co, ml, cl, n, hA, hcl, -, hv⟩ := dfq65g3_verify_ctx_sound_budget pk key hpk E impl helper callee addr dir X Y hraw hsel h4 hsz hok
  exact ⟨po, mo, so, co, ml, cl, hA, hcl, a, n + 1, hv a c hk⟩

/-- The same against Anthropic's ML_DSA.Verify, for a context of at most 255 bytes. -/
theorem dfq65g3_verify_ctx_sound_complete_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      L7.AVerify .l65 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl) =
        some true := by
  obtain ⟨po, mo, so, co, ml, cl, hA, hcl, hv⟩ := dfq65g3_verify_ctx_sound_complete pk key hkey hpk E impl helper callee addr dir X Y hraw hsel h4 hsz hok
  have hlen : (cdBytes E (4 + co + 32) cl).length ≤ 255 := by
    rw [cdBytes_length]; exact hcl
  exact ⟨po, mo, so, co, ml, cl, hA, hcl, (L7.verdict_iff .l65 pk _ _ _ hlen true).mp hv⟩

/-- **`verify(bytes,bytes,bytes,bytes)` returns 1 if and only if FIPS 204 accepts** the message, the signature
    (3,309 bytes) and the context (at most 255 bytes) of the calldata. -/
theorem dfq65g3_verify_ctx_iff (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends E (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l65 pk msg sig ctx true := by
  constructor
  · intro hok
    obtain ⟨po', mo', so', co', ml', cl', hA', -, hv⟩ := dfq65g3_verify_ctx_sound_complete pk key hkey hpk E impl helper callee addr dir X Y hraw A.sel (by have := A.head; omega) A.size hok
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
    exact dfq65g3_verify_ctx_any_verdict pk key hkey hpk E impl helper callee addr dir X Y hraw po mo so co msg sig
      ctx A hsl hcl hm hs hc' true hb

/-- **`verify(bytes,bytes,bytes,bytes)` returns 1 if and only if Anthropic's ML_DSA.Verify accepts**, for a
    context of at most 255 bytes. -/
theorem dfq65g3_verify_ctx_iff_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends E (.ret (wordBytes 1)) ↔ L7.AVerify .l65 pk msg sig ctx = some true :=
  (dfq65g3_verify_ctx_iff pk key hkey hpk E impl helper callee addr dir X Y hraw po mo so co msg sig ctx A hsl
    hcl hm hs hc').trans (L7.verdict_iff .l65 pk msg sig ctx hcl true)

end MLDSA.KS.Host
