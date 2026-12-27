/- SPDX-License-Identifier: MIT
   The two `verify` functions of DFQ65X2 with the refill of the challenge.

   The statements of formal 2.7.0 to 2.10.0 take the verdict of the base model with the XOF `xofOf H`,
   whose challenge tape is one block of 136 bytes: they cover the signatures whose challenge is drawn
   from the first 128 candidates. Here the tape is `tapeN H P n`, the answer of the helper on c̃
   followed by n blocks of the sponge of P, and the frame draws the challenge from as many of these
   blocks as it needs.

   dfq65x2_verify_n, dfq65x2_verify_ctx_n: a frame of the deployed code returns the verdict of
   `coreNoble` with the XOF `xofN H P n`, for every n.
   dfq65x2_verify_sound_n, dfq65x2_verify_ctx_sound_n: a call that returns the success word has
   well-formed calldata, an empty key argument, 3,309 signature bytes, and the base model rejects it
   for no n.
   The forms `_noble` state the same with `verifyNoble` on a public key, for an XOF of the base model
   that has these hashes and this tape (`XofN`). -/
import MLDSA.KS.Host.Refill

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt selector)
open MLDSA.KS.Rec (RecCode sgnOf)

theorem tapeN_len8 (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat) (ct : List Nat)
    (hl : (H ct).length = 136) : 8 ≤ (tapeN H P n ct).length := by
  unfold tapeN
  rw [List.length_append, hl]
  omega

/-- `verify(bytes,bytes32,bytes)` of DFQ65X2 returns the verdict of the base model whose challenge is
    drawn from the answer of the helper on c̃ followed by n blocks of the sponge of P. -/
theorem dfq65x2_verify_n (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (n : Nat) (b : Bool) (hb : coreNoble .l65 (xofN H P n) key msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  verify3_gen key H (tapeN H P n) E impl helper hash fw T callee addr dir X
    (fun I => tapeN_lt H P n I (X.shakeBytes I)) (fun I => tapeN_len8 H P n I (X.shakeLen I)) po so msg sig A hml hm hs
    (fun c hc => stageTail_n key H E impl helper hash fw T callee addr dir X P Y hraw (4 + so + 32)
      (by have := A.sob; have := A.size; omega) _ n c hc) b hb

/-- `verify(bytes,bytes,bytes,bytes)` of DFQ65X2 returns the verdict of the base model whose challenge
    is drawn from the answer of the helper on c̃ followed by n blocks of the sponge of P, for a
    signature of 3,309 bytes, a context of at most 255 bytes and a transcript of any length. -/
theorem dfq65x2_verify_ctx_n (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P) (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (n : Nat) (b : Bool) (hb : coreNoble .l65 (xofN H P n) key msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') := by
  have hmu : MuRun E H key helper fw so msg ctx := by
    by_cases h800 : 66 + ctx.length + msg.length = 800
    · exact mu_800 key H E impl helper hash fw T callee addr dir X P Y so msg ctx h800
    · exact mu_ne800 key H E impl helper hash fw T callee addr dir X so msg ctx
        (by have := A.mob; have := A.size; omega) h800
  exact ctx_core key H (tapeN H P n) E impl helper hash fw T callee addr dir X
    (fun I => tapeN_lt H P n I (X.shakeBytes I)) (fun I => tapeN_len8 H P n I (X.shakeLen I)) po mo so co msg sig ctx A
    hsl hcl hmu hm hs hc
    (fun c hc' => stageTail_n key H E impl helper hash fw T callee addr dir X P Y.permEnv hraw (4 + so + 32)
      (by have := A.sob; have := A.size; omega) _ n c hc') b hb

/-! Against `verifyNoble` on a public key. -/

/-- An XOF of the base model that the helper and the sponge of P compute: the 64-byte and 48-byte
    hashes are prefixes of the answer of the helper, and the tape of the challenge is this answer
    followed by n blocks of the sponge of P. -/
structure XofN (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat) : Prop where
  h64 : ∀ I, X0.hash I 64 = ((H (I.map UInt8.toNat)).take 64).map UInt8.ofNat
  h48 : ∀ I, X0.hash I 48 = ((H (I.map UInt8.toNat)).take 48).map UInt8.ofNat
  tape : ∀ ct, X0.ball ct = (tapeN H P n (ct.map UInt8.toNat)).map UInt8.ofNat

theorem core_xofN (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hx : XofN X0 H P n) (key : Key) (msg sig ctx : Bytes) :
    coreNoble .l65 X0 key msg sig ctx = coreNoble .l65 (xofN H P n) key msg sig ctx := by
  have a64 : ∀ I, (xofN H P n).hash I 64 = X0.hash I 64 := fun I => (hx.h64 I).symm
  have a48 : ∀ I, (xofN H P n).hash I 48 = X0.hash I 48 := fun I => (hx.h48 I).symm
  have at' : ∀ ct, (xofN H P n).ball ct = X0.ball ct := fun ct => (hx.tape ct).symm
  unfold coreNoble
  rw [show Level.l65.ct = 48 from rfl]
  simp only [a64, a48, at']

theorem dfq65x2_verify_n_noble (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hx : XofN X0 H P n) (pk : Bytes) (key : Key) (hkey : expandNoble .l65 X0 pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (Y : PermEnv E helper P)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l65 X0 pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65x2_verify_n key H E impl helper hash fw T callee addr dir X P Y hraw po so msg sig A hml hm hs n b
    (by rw [← core_xofN X0 H P n hx]; exact verify_core X0 pk msg sig [] key hkey b hb)

theorem dfq65x2_verify_ctx_n_noble (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hx : XofN X0 H P n) (pk : Bytes) (key : Key) (hkey : expandNoble .l65 X0 pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (Y : Perm800 E H helper P)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : verifyNoble .l65 X0 pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65x2_verify_ctx_n key H E impl helper hash fw T callee addr dir X P Y hraw po mo so co msg sig ctx A hsl hcl hm hs
    hc n b (by rw [← core_xofN X0 H P n hx]; exact verify_core X0 pk msg sig ctx key hkey b hb)

/-! Soundness. -/

/-- An accepting run of `verify(bytes,bytes32,bytes)`: well-formed calldata, an empty key argument,
    3,309 signature bytes, and no rejection by the base model, whatever the number of blocks of its
    challenge tape. -/
theorem dfq65x2_verify_sound_n (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      ∀ n, coreNoble .l65 (xofN H P n) key (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false := by
  have C := X.host
  rcases verify3_dec E impl helper hash fw C hsel h4 hsz [] (fun _ => 0) 0 [] with ⟨po, so, pl, sl, D⟩ | r
  · by_cases hl : sl = 3309
    · subst hl
      by_cases hp : pl = 0
      · subst hp
        have A := abi3_of_dec E po so 3309 D hsel hsz
        refine ⟨po, so, A, fun n hf => ?_⟩
        have e : Ends E (.ret (verdict false)) :=
          dfq65x2_verify_n key H E impl helper hash fw T callee addr dir X P Y hraw po so (cdBytes E 36 32)
            (cdBytes E (4 + so + 32) 3309) (by rw [cdBytes_length]; exact A) (cdBytes_length _ _ _)
            (fun i hi => cdBytes_at E 36 32 i (by rw [cdBytes_length]; exact hi)) (cdBytes_at _ _ _) n false hf
        exact okw_ne (Res.ret.inj (ends_unique E _ _ hok e trivial trivial))
      · have e := ends_of E _ (verify3_key E impl helper hash fw C po so pl D hsel hsz X.helperHash hp []
          (fun _ => 0) 0 [])
        exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
    · have e := ends_of E _ (verify3_length E impl helper hash fw C po so pl sl D hsel hsz hl [] (fun _ => 0) 0 [])
      exact absurd (Res.ret.inj (ends_unique E _ _ hok e trivial trivial)) okw_ne
  · exact Res.noConfusion (ends_unique E _ _ hok (ends_of E _ r) trivial trivial)

/-- An accepting run of `verify(bytes,bytes,bytes,bytes)`: well-formed calldata, an empty key argument,
    3,309 signature bytes, a context of at most 255 bytes, and no rejection by the base model, whatever
    the number of blocks of its challenge tape. -/
theorem dfq65x2_verify_ctx_sound_n (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P) (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      ∀ n, coreNoble .l65 (xofN H P n) key (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) ≠ some false := by
  have C := X.host
  rcases verify4_dec E impl helper hash fw C hsel h4 hsz [] (fun _ => 0) 0 []
    with ⟨po, mo, so, co, pl, ml, sl, cl, D⟩ | r
  · by_cases hl : sl = 3309
    · subst hl
      by_cases hp : pl = 0
      · subst hp
        by_cases hc : cl ≤ 255
        · have A := abi4_of_dec E po mo so co ml 3309 cl D hsel hsz
          refine ⟨po, mo, so, co, ml, cl, A, hc, fun n hf => ?_⟩
          have e : Ends E (.ret (verdictC false)) :=
            dfq65x2_verify_ctx_n key H E impl helper hash fw T callee addr dir X P Y hraw po mo so co
              (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309) (cdBytes E (4 + co + 32) cl)
              (by rw [cdBytes_length, cdBytes_length, cdBytes_length]; exact A) (cdBytes_length _ _ _)
              (by rw [cdBytes_length]; exact hc) (cdBytes_at _ _ _) (cdBytes_at _ _ _) (cdBytes_at _ _ _) n false hf
          exact one_ne (Res.ret.inj (ends_unique E _ _ hok e trivial trivial))
        · have e := ends_of E _ (verify4_ctx E impl helper hash fw C po mo so co ml cl D hsel hsz X.helperHash
            (by omega) [] (fun _ => 0) 0 [])
          exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
      · have e := ends_of E _ (verify4_key E impl helper hash fw C po mo so co pl ml cl D hsel hsz X.helperHash hp []
          (fun _ => 0) 0 [])
        exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
    · have e := ends_of E _ (verify4_length E impl helper hash fw C po mo so co pl ml sl cl D hsel hsz hl []
        (fun _ => 0) 0 [])
      exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
  · exact Res.noConfusion (ends_unique E _ _ hok (ends_of E _ r) trivial trivial)

/-- The same with `verifyNoble` on a public key whose expansion is `key`, for an XOF of the base model
    with a challenge tape of n more blocks. -/
theorem dfq65x2_verify_sound_n_noble (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hx : XofN X0 H P n) (pk : Bytes) (key : Key) (hkey : expandNoble .l65 X0 pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (Y : PermEnv E helper P)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      verifyNoble .l65 X0 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false := by
  obtain ⟨po, so, A, hne⟩ := dfq65x2_verify_sound_n key H E impl helper hash fw T callee addr dir X P Y hraw hsel h4 hsz
    hok
  refine ⟨po, so, A, fun hf => hne n ?_⟩
  rw [← core_xofN X0 H P n hx]
  exact verify_core X0 pk _ _ [] key hkey false hf

theorem dfq65x2_verify_ctx_sound_n_noble (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hx : XofN X0 H P n) (pk : Bytes) (key : Key) (hkey : expandNoble .l65 X0 pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (Y : Perm800 E H helper P)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x67874cf) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes 1))) :
    ∃ po mo so co ml cl, Abi4 E po mo so co ml 3309 cl ∧ cl ≤ 255 ∧
      verifyNoble .l65 X0 pk (cdBytes E (4 + mo + 32) ml) (cdBytes E (4 + so + 32) 3309)
        (cdBytes E (4 + co + 32) cl) ≠ some false := by
  obtain ⟨po, mo, so, co, ml, cl, A, hc, hne⟩ :=
    dfq65x2_verify_ctx_sound_n key H E impl helper hash fw T callee addr dir X P Y hraw hsel h4 hsz hok
  refine ⟨po, mo, so, co, ml, cl, A, hc, fun hf => hne n ?_⟩
  rw [← core_xofN X0 H P n hx]
  exact verify_core X0 pk _ _ _ key hkey false hf

end MLDSA.KS.Host
