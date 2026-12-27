/- SPDX-License-Identifier: MIT
   DFQ65G3 `verify(bytes,bytes32,bytes)` for every length of the challenge tape (Host/Full.lean and
   the FIPS 204 statements of Host/ShakeLink.lean, Host/Nist.lean for DFQ65X2).

   verify3_genG3x: `verify3_genG3` with the stage given as `StageTailG3x`.
   dfq65g3_verify_n: the verdict of the base model whose challenge is drawn from the answer of the
   helper on c̃ followed by n blocks of the sponge of P, with the raw permutation P of the contract.
   dfq65g3_verify_sound_n: an accepting run; the base model does not reject at any n.
   dfq65g3_verify_fips / _nist / _accept_nist / _sound_fips / _sound_nist: the same against
   `verifyNoble` with the XOF `fips` and against FIPS 204 ML-DSA.Verify, at n + 1 blocks. -/
import MLDSA.KS.HostG3.Refill
import MLDSA.KS.HostG3.Total
import MLDSA.KS.Host.Full
import MLDSA.KS.Host.Nist

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef PolyOf selector)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.KS.Term (ForwardOut)

/-- `verify3_genG3` with the stage and the tail given on the stacks with a word below the helper
    address (`StageTailG3x`). `verify(bytes,bytes32,bytes)` of DFQ65G3 returns the verdict of the base model, for any tape `Tp` of
    the challenge whose challenge stage and tail are given (`ST`). -/
theorem verify3_genG3x (key : Key) (H Tp : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (ST : ∀ c, sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c →
      StageTailG3x E key H helper (4 + so + 32) dir ((sig.take 48).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l65 (xofT H Tp) key msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') := by
  suffices h : RunEnd E ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) from h 0
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  rcases core_cases_x (xofT H Tp) key msg sig [] b hb with ⟨hl, rfl⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hc, rfl⟩
  · -- another length
    exact entry_lengthG3 E impl helper X.host po so sig.length A hl [] _ 0 []
  · -- the hint section is rejected
    have A' : Abi3 E po so 3309 := hl ▸ A
    have r1 := entry_setupG3 E impl helper X.host po so A' [] (fun _ => 0) 0 []
    have r2 := decode_rejectG3 E impl helper X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) 0x24ad318 impl
      [] (e6G3 E fun _ => 0) 0 []
      (Or.inl (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn))
    exact run_end r1 r2
  · -- a polynomial of the response is out of range
    have A' : Abi3 E po so 3309 := hl ▸ A
    have r1 := entry_setupG3 E impl helper X.host po so A' [] (fun _ => 0) 0 []
    have nz : ¬ ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd (4 + so + 32) j)) := by
      intro h
      have := (good_iff _ _ sig hl hs).mpr h
      rw [hg] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj5, hnz⟩ := Classical.not_imp.mp hj
    have r2 := decode_rejectG3 E impl helper X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) 0x24ad318 impl
      [] (e6G3 E fun _ => 0) 0 [] (Or.inr ⟨j, hj5, hnz⟩)
    exact run_end r1 r2
  · -- the comparison of c̃
    have A' : Abi3 E po so 3309 := hl ▸ A
    have r1 := entry_setupG3 E impl helper X.host po so A' [] (fun _ => 0) 0 []
    obtain ⟨eb, e98, emsg, eok, efail⟩ := e6G3_read E (fun _ => 0) hz0
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp1, hl48⟩ := decode_acceptG3 E impl helper X.host callee X.self
      (4 + so + 32) hsg helper (4 + so + 32) 0x24ad318 impl [] (e6G3 E fun _ => 0) eb 0 [] hr
      (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn) ((good_iff _ _ sig hl hs).mp hg)
    -- the message hash
    have tl : wordAt M1 0x3d60 = 98 := by
      rw [← e98]
      apply Rec.wordAt_congr
      intro j hj
      exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
    have hm1 : ∀ i, i < 34 → M1 (0x3dc0 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat := by
      intro i hi
      rw [hfr1 _ (Or.inr (by omega)) (Or.inr (by omega)), emsg i hi]
      by_cases h2 : i < 2
      · rw [if_pos h2, if_pos h2]
      · rw [if_neg h2, if_neg h2, show 34 + i = 36 + (i - 2) by omega, hm _ (by omega)]
    have hT := transcript_eqG3 E M1 key msg hml X.trLen (by rw [X.root]; exact X.dirTr) hm1
    have r3 := mu_runG3 E impl helper X.host helper (4 + so + 32) 0x24ad318 impl [] M1 2048 o1 98 tl (by decide)
      (by decide) (H (readMem (u1G3 E M1) 0x3d80 98)) (X.shake _) (X.shakeLen _)
    rw [hT] at r3
    generalize hTm : (msgN key.tr [] msg).map UInt8.toNat = Tm at r3
    obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2G3_read E M1 hM1 (H Tm) (X.shakeBytes Tm) (by rw [X.shakeLen]; decide)
      (by rw [X.root]; exact X.codeBytes)
    -- the memory at the challenge stage
    have keep : ∀ a n, 2528 ≤ a → a + n ≤ 15712 → readMem (u2G3 E M1 (H Tm)) a n = readMem M1 a n := fun a n h1 h2 =>
      rm_ext _ _ a a n (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have keepw : ∀ a, 2528 ≤ a → a + 32 ≤ 15712 → wordAt (u2G3 E M1 (H Tm)) a = wordAt M1 a := fun a h1 h2 =>
      Rec.wordAt_congr _ _ a (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
    have hct2 : readMem (u2G3 E M1 (H Tm)) 13568 48 = (sig.take 48).map UInt8.toNat := by
      rw [keep _ _ (by omega) (by omega)]
      apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
      intro i hi
      rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
    have hc' : sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c := by
      rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
      exact hc
    have hz : ∀ j, j < 5 → BlockOK (zN (fields .l65 sig) j) (readMem (u2G3 E M1 (H Tm)) (3296 + 2048 * j) 2048) := by
      intro j hj
      rw [keep _ _ (by omega) (by omega)]
      apply blockOK_congr _ _ _ _ (hblk j hj)
      intro k hk
      rw [fields65]
      exact Dec.zcoef_noble _ _ j (kPoly_poly _ _ sig hl hs j hj) k hk
    have hS : ∀ k, k < 2 → ∀ I, E.toEnv.call (wordAt (u2G3 E M1 (H Tm)) (2336 + 32 * k)) I =
        runCode (slabCode key 2 k ++ dir k) I := by
      intro k hk I
      have e : wordAt (u2G3 E M1 (H Tm)) (2336 + 32 * k) = addr k := by
        apply word_of _ _ _ (X.addrLt k)
        intro i hi
        have : k = 0 ∨ k = 1 := by omega
        rcases this with rfl | rfl
        · rw [hroot i hi, X.root]
        · rw [show 2336 + 32 * 1 + i = 2368 + i by omega, hdir _ (by omega), X.root]
          exact X.dirAddr i hi
      rw [e]
      exact X.slab k hk I
    have e64 : wordAt (u2G3 E M1 (H Tm)) 64 = 0x5610 := by
      rw [← hfp1]
      exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
    have r4 := ST c hc' (zN (fields .l65 sig)) hr 0xfdb52ce7 [0x24ad318, impl] (u2G3 E M1 (H Tm)) 136 (H Tm) hM2 hct2
      (by rw [keepw _ (by omega) (by omega)]; exact hl48) e64 hz
      (fun r hr6 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr6 k) hS
    have r := run_end (run_trans (run_trans r1 r2) r3) r4
    -- the returned word
    have eok2 : readMem (u2G3 E M1 (H Tm)) 2272 32 = wordBytes OKW := by
      rw [← eok]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have efail2 : readMem (u2G3 E M1 (H Tm)) 2304 32 = wordBytes FAILW := by
      rw [← efail]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have emu : readMem (u2G3 E M1 (H Tm)) 2464 64 = (H Tm).take 64 := by
      apply rm_of_getD _ _ _ _ (by rw [List.length_take, X.shakeLen]; rfl)
      intro i hi
      rw [hmu i hi, getD_take' _ _ _ _ hi]
    rw [eok2, efail2, emu] at r
    -- the input of the last hash and the comparison
    have ez : zOf (fun j => if j < 5 then zN (fields .l65 sig) j else c) = responseN .l65 (fields .l65 sig) := by
      unfold zOf responseN
      apply congrArg List.toArray
      apply List.map_congr_left
      intro j hj
      show transformE false (if j < 5 then zN (fields .l65 sig) j else c) = _
      rw [if_pos (List.mem_range.mp hj), transform_eq]
      rfl
    have ec : cOf (fun j => if j < 5 then zN (fields .l65 sig) j else c) = transformN false c := by
      show transformE false (if (5 : Nat) < 5 then zN (fields .l65 sig) 5 else c) = _
      rw [if_neg (by decide), transform_eq]
    rw [ez, ec] at r
    have ew : ((List.range 6).flatMap fun r =>
        (nobleRow .l65 key (responseN .l65 (fields .l65 sig)) (transformN false c) hr r).map UInt8.toNat) =
        (wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat := by
      unfold wN
      rw [List.map_flatMap]
      rfl
    rw [ew] at r
    have ein : (H Tm).take 64 ++ (wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat =
        ((xofT H Tp).hash (msgN key.tr [] msg) 64 ++ wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat := by
      rw [List.map_append]
      show _ = (((H ((msgN key.tr [] msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat ++ _
      rw [hTm, map_toNat_ofNat _ (take_lt _ _ (X.shakeBytes Tm))]
    rw [ein] at r
    have cmp := cmp48 sig (by omega)
      (H (((xofT H Tp).hash (msgN key.tr [] msg) 64 ++ wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat))
      (by rw [X.shakeLen]; decide) (X.shakeBytes _) (fun a => (E.toEnv.cd a).toNat) (4 + so + 32)
      (fun i hi => by show (E.toEnv.cd (4 + so + 32 + i)).toNat = _; rw [hs i (by omega)])
    unfold verdict
    by_cases hcmp : sig.take 48 = (xofT H Tp).hash
        ((xofT H Tp).hash (msgN key.tr [] msg) 64 ++ wN .l65 key (fields .l65 sig) hr c) 48
    · rw [if_pos (cmp.mpr hcmp)] at r
      rw [decide_eq_true hcmp, if_pos rfl]
      exact r
    · rw [if_neg (fun h => hcmp (cmp.mp h))] at r
      rw [decide_eq_false hcmp, if_neg (by decide)]
      exact r

/-- `verify(bytes,bytes32,bytes)` of DFQ65G3 returns the verdict of the base model whose challenge is
    drawn from the answer of the helper on c̃ followed by n blocks of the sponge of P. -/
theorem dfq65g3_verify_n (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (n : Nat) (b : Bool) (hb : coreNoble .l65 (xofN H P n) key msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  verify3_genG3x key H (tapeN H P n) E impl helper callee addr dir X
    (fun I => tapeN_lt H P n I (X.shakeBytes I)) (fun I => tapeN_len8 H P n I (X.shakeLen I)) po so msg sig A hml hm hs
    (fun c hc => stageTail_nG3 key H E impl helper callee addr dir X P Y hraw (4 + so + 32)
      (by have := A.sob; have := A.size; omega) _ n c hc) b hb

theorem dfq65g3_verify_n_noble (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hx : XofN X0 H P n) (pk : Bytes) (key : Key) (hkey : expandNoble .l65 X0 pk = some key) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (Y : PermEnv E helper P)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l65 X0 pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65g3_verify_n key H E impl helper callee addr dir X P Y hraw po so msg sig A hml hm hs n b
    (by rw [← core_xofN X0 H P n hx]; exact verify_core X0 pk msg sig [] key hkey b hb)

/-- An accepting run of `verify(bytes,bytes32,bytes)` of DFQ65G3: well-formed calldata, an empty key
    argument, 3,309 signature bytes, and no rejection by the base model, whatever the number of blocks
    of its challenge tape. -/
theorem dfq65g3_verify_sound_n (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      ∀ n, coreNoble .l65 (xofN H P n) key (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false := by
  have C := X.host
  rcases verify3_decG3 E impl helper C hsel h4 hsz [] (fun _ => 0) 0 [] with ⟨po, so, pl, sl, D⟩ | r
  · by_cases hl : sl = 3309
    · subst hl
      by_cases hp : pl = 0
      · subst hp
        have A := abi3_of_dec E po so 3309 D hsel hsz
        refine ⟨po, so, A, fun n hf => ?_⟩
        have e : Ends E (.ret (verdict false)) :=
          dfq65g3_verify_n key H E impl helper callee addr dir X P Y hraw po so (cdBytes E 36 32)
            (cdBytes E (4 + so + 32) 3309) (by rw [cdBytes_length]; exact A) (cdBytes_length _ _ _)
            (fun i hi => cdBytes_at E 36 32 i (by rw [cdBytes_length]; exact hi)) (cdBytes_at _ _ _) n false hf
        exact okw_ne (Res.ret.inj (ends_unique E _ _ hok e trivial trivial))
      · have e := ends_of E _ (verify3_keyG3 E impl helper C po so pl D hsel hsz hp [] (fun _ => 0) 0 [])
        exact Res.noConfusion (ends_unique E _ _ hok e trivial trivial)
    · have e := ends_of E _ (verify3_lengthG3 E impl helper C po so pl sl D hsel hsz hl [] (fun _ => 0) 0 [])
      exact absurd (Res.ret.inj (ends_unique E _ _ hok e trivial trivial)) okw_ne
  · exact Res.noConfusion (ends_unique E _ _ hok (ends_of E _ r) trivial trivial)

theorem dfq65g3_verify_sound_n_noble (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hx : XofN X0 H P n) (pk : Bytes) (key : Key) (hkey : expandNoble .l65 X0 pk = some key) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (Y : PermEnv E helper P)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      verifyNoble .l65 X0 pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false := by
  obtain ⟨po, so, A, hne⟩ := dfq65g3_verify_sound_n key H E impl helper callee addr dir X P Y hraw hsel h4 hsz hok
  refine ⟨po, so, A, fun hf => hne n ?_⟩
  rw [← core_xofN X0 H P n hx]
  exact verify_core X0 pk _ _ [] key hkey false hf

/-! FIPS 204 with any number of blocks of challenge stream. -/

theorem dfq65g3_verify_fips (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : verifyNoble .l65 (fips blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65g3_verify_n_noble (fips blocksA (n + 1)) shakeK keccakF n (xofN_fips blocksA n) pk key hkey E impl helper
    callee addr dir X Y hraw po so msg sig A hml hm hs b hb

theorem dfq65g3_verify_sound_fips (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      verifyNoble .l65 (fips blocksA (n + 1)) pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false :=
  dfq65g3_verify_sound_n_noble (fips blocksA (n + 1)) shakeK keccakF n (xofN_fips blocksA n) pk key hkey E impl
    helper callee addr dir X Y hraw hsel h4 hsz hok

/-- `verify(bytes,bytes32,bytes)` of DFQ65G3 returns the verdict of FIPS 204 ML-DSA.Verify (Algorithm 3,
    empty context) on SHAKE128 and SHAKE256 of FIPS 202, at any budget n + 1 of challenge blocks. -/
theorem dfq65g3_verify_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65g3_verify_fips blocksA n pk key hkey E impl helper callee addr dir X Y hraw po so msg sig A hml hm hs b
    ((fips_eq_noble blocksA (n + 1) pk msg sig [] key hkey hpk hc).symm.trans hb)

theorem dfq65g3_verify_accept_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some true) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict true), m'), buf') :=
  dfq65g3_verify_fips blocksA n pk key hkey E impl helper callee addr dir X Y hraw po so msg sig A hml hm hs true
    (noble_of_fips_accept blocksA (n + 1) pk msg sig [] hb)

theorem dfq65g3_verify_sound_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW)))
    (hpk : pk.length = 1952) :
    ∃ po so, Abi3 E po so 3309 ∧
      ((FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1))
          (FIPS204.sigDecode .l65 (cdBytes E (4 + so + 32) 3309)).1).isSome →
        FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) []
          = some true) := by
  obtain ⟨po, so, hA, hne⟩ := dfq65g3_verify_sound_fips blocksA n pk key hkey E impl helper callee addr dir
    X Y hraw hsel h4 hsz hok
  exact ⟨po, so, hA, fun hc =>
    fips_accept_of_noble blocksA (n + 1) pk _ _ [] key hkey hpk (Nat.zero_le _) hc hne⟩

end MLDSA.KS.Host
