/- SPDX-License-Identifier: MIT
   L4c: `verify(bytes,bytes,bytes,bytes)` of DFQ65G3 for a transcript of any length, including the
   transcript of exactly 800 bytes that the host hashes through its own sponge (`mu_run800G3`).

   MuRunG3F, ctx_coreG3F: `MuRunG3`, `ctx_coreG3` with the free pointer in [17632, 2^32) at the challenge
     stage (0x5610 on the path of one marked call, 0x5610 + 800 on the sponge path).
   mu_ne800GF, mu_800G3: both paths as `MuRunG3F`.
   dfq65g3_verify_ctx_any_n, _any_n_noble, _any_fips, _any_nist, _any_accept_nist, _any_verdict,
   _any_anthropic: the statements of L4c/G2Ctx.lean without the hypothesis on the length of the
   transcript; the permutation hypothesis is `Perm800` (Host/Ctx800.lean), which adds to `PermEnv` that
   the first 64 bytes of H on 800 bytes are those of the sponge of P (`perm800_shakeK` for SHAKE256). -/
import MLDSA.KS.HostG3.Ctx800
import MLDSA.KS.HostG3.StageF
import L4c.G3Ctx

set_option autoImplicit false

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef PolyOf selector)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Inv MLDSA.KS.Slab MLDSA.KS.QTerm
open MLDSA.KS.Term (ForwardOut)

/-- `MuRunG3` with the free pointer in [17632, 2^32) at the challenge stage. -/
def MuRunG3F (E : Env3) (H : List Nat → List Nat) (key : Key) (impl helper so : Nat) (msg ctx : Bytes) : Prop :=
  ∀ (M1 : Nat → Nat) (rds : Nat) (buf : List Nat), (∀ a, M1 a < 256) →
    wordAt M1 0x3d60 = 66 + ctx.length + msg.length → wordAt M1 64 = 0x5610 →
    readMem (u1G3 E M1) 0x3d80 (66 + ctx.length + msg.length) = (msgN key.tr ctx msg).map UInt8.toNat →
    ∃ M2 rds2 buf2, Run E ⟨61648, 0x34e0 :: helper :: (4 + so + 32) :: 482 :: 0x67874cf :: impl :: [], M1, rds⟩ buf
        ⟨61846, [0x34e0, 4 + so + 32, helper, 0x67874cf, impl], M2, rds2⟩ buf2 ∧
      (∀ a, M2 a < 256) ∧ readMem M2 2464 64 = (H ((msgN key.tr ctx msg).map UInt8.toNat)).take 64 ∧
      (∀ i, i < 32 → M2 (2336 + i) = bt i (E.sload 0)) ∧
      (∀ i, i < 96 → M2 (2368 + i) = E.extcode (E.sload 0) (44026 + i)) ∧
      (∀ a, (2272 ≤ a ∧ a < 2336) ∨ (2528 ≤ a ∧ a < 15712) → M2 a = M1 a) ∧
      17632 ≤ wordAt M2 64 ∧ wordAt M2 64 < 2^32

theorem MuRunG3.f {E : Env3} {H : List Nat → List Nat} {key : Key} {impl helper so : Nat} {msg ctx : Bytes}
    (h : MuRunG3 E H key impl helper so msg ctx) : MuRunG3F E H key impl helper so msg ctx := by
  intro M1 rds buf a1 a2 a3 a4
  obtain ⟨M2, rds2, buf2, r, b1, b2, b3, b4, b5, b6⟩ := h M1 rds buf a1 a2 a3 a4
  exact ⟨M2, rds2, buf2, r, b1, b2, b3, b4, b5, by rw [b6]; decide, by rw [b6]; decide⟩

/-- A transcript of 800 bytes: the stage that computes µ is the sponge of the host. -/
theorem mu_800G3 (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P) (so : Nat) (msg ctx : Bytes) (h800 : 66 + ctx.length + msg.length = 800) :
    MuRunG3F E H key impl helper so msg ctx := by
  intro M1 rds buf hM1 tl hfp hT
  rw [h800] at tl hT
  obtain ⟨M2, rds2, buf2, r, hM2, hmu, hroot, hdir, hkeep, hfp2⟩ := mu_run800G3 E impl helper X.host P Y.permEnv
    (4 + so + 32) 0x67874cf impl M1 rds buf hM1 tl hfp (by rw [X.root]; exact X.codeBytes)
  refine ⟨M2, rds2, buf2, r, hM2, ?_, hroot, hdir, hkeep, by rw [hfp2]; decide, by rw [hfp2]; decide⟩
  have hlen : ((msgN key.tr ctx msg).map UInt8.toNat).length = 800 := by
    have := congrArg List.length hT
    rw [rm_length] at this
    exact this.symm
  rw [hmu, hT, Y.link _ hlen]

set_option maxHeartbeats 800000 in
/-- `verify(bytes,bytes,bytes,bytes)` of DFQ65G3 from the first byte of the runtime to RETURN, for either
    way of computing µ and for any tape `Tp` of the challenge whose challenge stage and tail are given. -/
theorem ctx_coreG3F (key : Key) (H Tp : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir)
    (hTb : ∀ I, ∀ v ∈ Tp I, v < 256) (hTl : ∀ I, 8 ≤ (Tp I).length)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255) (hmuR : MuRunG3F E H key impl helper so msg ctx)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (ST : ∀ c, sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c →
      StageTailG3F E key H helper (4 + so + 32) dir ((sig.take 48).map UInt8.toNat) c)
    (b : Bool) (hb : coreNoble .l65 (xofT H Tp) key msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') := by
  suffices h : RunEnd E ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) from h 0
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hmlt : msg.length < 2^64 := by have := A.mob; have := A.size; omega
  have A' : Abi4 E po mo so co msg.length 3309 ctx.length := hsl ▸ A
  have r1 := entry_setupCG3 E impl helper X.host po mo so co msg.length ctx.length A' hcl [] (fun _ => 0) 0 []
  obtain ⟨eb, elen, etr, eok, efail⟩ := e6cG3_read E (fun _ => 0) hz0 ctx.length msg.length (4 + co + 32)
    (4 + mo + 32) hcl hmlt
  rcases core_cases_x (xofT H Tp) key msg sig ctx b hb with ⟨hl, _⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, hg, rfl⟩ |
    ⟨hl, hr, c, hn, hg, hcc, rfl⟩
  · exact absurd hsl hl
  · -- the hint section is rejected
    have r2 := decode_rejectCG3 E impl helper X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) 0x67874cf impl
      [] (e6cG3 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 []
      (Or.inl (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn))
    exact run_end r1 r2
  · -- a polynomial of the response is out of range
    have nz : ¬ ∀ j, j < 5 → ZRange (cdOfL (kPoly E.toEnv.cd (4 + so + 32) j)) := by
      intro h
      have := (good_iff _ _ sig hl hs).mpr h
      rw [hg] at this
      cases this
    obtain ⟨j, hj⟩ := Classical.not_forall.mp nz
    obtain ⟨hj5, hnz⟩ := Classical.not_imp.mp hj
    have r2 := decode_rejectCG3 E impl helper X.host callee X.self (4 + so + 32) hsg helper (4 + so + 32) 0x67874cf impl
      [] (e6cG3 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 [] (Or.inr ⟨j, hj5, hnz⟩)
    exact run_end r1 r2
  · -- the comparison of c̃
    obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp1, hl48⟩ := decode_acceptCG3 E impl helper X.host callee X.self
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
    obtain ⟨M2, rds2, buf2, r3, hM2, hmu, hroot, hdir, hkeep, e64, e64'⟩ := hmuR M1 2048 o1 hM1 tl hfp1 hT
    generalize hTm : (msgN key.tr ctx msg).map UInt8.toNat = Tm at hmu
    -- the memory at the challenge stage
    have keep : ∀ a n, 2528 ≤ a → a + n ≤ 15712 → readMem M2 a n = readMem M1 a n := fun a n h1 h2 =>
      rm_ext _ _ a a n (fun j hj => hkeep (a + j) (Or.inr (by omega)))
    have keepw : ∀ a, 2528 ≤ a → a + 32 ≤ 15712 → wordAt M2 a = wordAt M1 a := fun a h1 h2 =>
      Rec.wordAt_congr _ _ a (fun j hj => hkeep (a + j) (Or.inr (by omega)))
    have hct2 : readMem M2 13568 48 = (sig.take 48).map UInt8.toNat := by
      rw [keep _ _ (by omega) (by omega)]
      apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
      intro i hi
      rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
    have hc' : sampleNoble .l65 (sgnOf (Tp ((sig.take 48).map UInt8.toNat)))
        ((Tp ((sig.take 48).map UInt8.toNat)).drop 8) = some c := by
      rw [← signs_of _ (hTb _) (hTl _), ← draws_of _ (hTb _)]
      exact hcc
    have hz : ∀ j, j < 5 → BlockOK (zN (fields .l65 sig) j) (readMem M2 (3296 + 2048 * j) 2048) := by
      intro j hj
      rw [keep _ _ (by omega) (by omega)]
      apply blockOK_congr _ _ _ _ (hblk j hj)
      intro k hk
      rw [fields65]
      exact Dec.zcoef_noble _ _ j (kPoly_poly _ _ sig hl hs j hj) k hk
    have hS : ∀ k, k < 2 → ∀ I, E.toEnv.call (wordAt M2 (2336 + 32 * k)) I =
        runCode (slabCode key 2 k ++ dir k) I := by
      intro k hk I
      have e : wordAt M2 (2336 + 32 * k) = addr k := by
        apply word_of _ _ _ (X.addrLt k)
        intro i hi
        have : k = 0 ∨ k = 1 := by omega
        rcases this with rfl | rfl
        · rw [hroot i hi, X.root]
        · rw [show 2336 + 32 * 1 + i = 2368 + i by omega, hdir _ (by omega), X.root]
          exact X.dirAddr i hi
      rw [e]
      exact X.slab k hk I
    have r4 := ST c hc' (zN (fields .l65 sig)) hr 0x67874cf [impl] M2 rds2 buf2 hM2 hct2
      (by rw [keepw _ (by omega) (by omega)]; exact hl48) e64 e64' hz
      (fun r hr6 k _ => by rw [keepw _ (by omega) (by omega)]; exact hmask r hr6 k) hS
    have r := run_end (run_trans (run_trans r1 r2) r3) r4
    -- the returned word
    have eok2 : readMem M2 2272 32 = wordBytes 1 := by
      rw [← eok]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hkeep _ (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    have efail2 : readMem M2 2304 32 = wordBytes 0 := by
      rw [← efail]
      exact rm_ext _ _ _ _ _ (fun j hj => by
        rw [hkeep _ (Or.inl (by omega)), hfr1 _ (Or.inr (by omega)) (Or.inl (by omega))])
    rw [eok2, efail2, hmu] at r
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
        ((xofT H Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat := by
      rw [List.map_append]
      show _ = (((H ((msgN key.tr ctx msg).map UInt8.toNat)).take 64).map UInt8.ofNat).map UInt8.toNat ++ _
      rw [hTm, map_toNat_ofNat _ (take_lt _ _ (X.shakeBytes Tm))]
    rw [ein] at r
    have cmp := cmp48 sig (by omega)
      (H (((xofT H Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l65 key (fields .l65 sig) hr c).map UInt8.toNat))
      (by rw [X.shakeLen]; decide) (X.shakeBytes _) (fun a => (E.toEnv.cd a).toNat) (4 + so + 32)
      (fun i hi => by show (E.toEnv.cd (4 + so + 32 + i)).toNat = _; rw [hs i (by omega)])
    unfold verdictC
    by_cases hcmp : sig.take 48 = (xofT H Tp).hash
        ((xofT H Tp).hash (msgN key.tr ctx msg) 64 ++ wN .l65 key (fields .l65 sig) hr c) 48
    · rw [if_pos (cmp.mpr hcmp)] at r
      rw [decide_eq_true hcmp, if_pos rfl]
      exact r
    · rw [if_neg (fun h => hcmp (cmp.mp h))] at r
      rw [decide_eq_false hcmp, if_neg (by decide)]
      exact r

/-- `verify(bytes,bytes,bytes,bytes)` of DFQ65G3 returns the verdict of the base model for the tape of
    n + 1 blocks of the sponge of P, for a transcript of any length. -/
theorem dfq65g3_verify_ctx_any_n (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P) (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (n : Nat) (b : Bool) (hb : coreNoble .l65 (xofN H P n) key msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') := by
  have hmuR : MuRunG3F E H key impl helper so msg ctx := by
    by_cases h800 : 66 + ctx.length + msg.length = 800
    · exact mu_800G3 key H E impl helper callee addr dir X P Y so msg ctx h800
    · exact (mu_ne800G3 key H E impl helper callee addr dir X so msg ctx
        (by have := A.mob; have := A.size; omega) h800).f
  exact ctx_coreG3F key H (tapeN H P n) E impl helper callee addr dir X
    (fun I => tapeN_lt H P n I (X.shakeBytes I)) (fun I => tapeN_len8 H P n I (X.shakeLen I)) po mo so co msg sig ctx A
    hsl hcl hmuR hm hs hc
    (fun c hc' => stageTail_nG3F key H E impl helper callee addr dir X P Y.permEnv hraw (4 + so + 32)
      (by have := A.sob; have := A.size; omega) _ n c hc') b hb

theorem dfq65g3_verify_ctx_any_n_noble (X0 : Xof) (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hx : XofN X0 H P n) (pk : Bytes) (key : Key) (hkey : expandNoble .l65 X0 pk = some key) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key H impl helper callee addr dir) (Y : Perm800 E H helper P)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : verifyNoble .l65 X0 pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65g3_verify_ctx_any_n key H E impl helper callee addr dir X P Y hraw po mo so co msg sig ctx A hsl hcl hm hs
    hc n b (by rw [← core_xofN X0 H P n hx]; exact verify_core X0 pk msg sig ctx key hkey b hb)

theorem dfq65g3_verify_ctx_any_fips (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : verifyNoble .l65 (fips blocksA (n + 1)) pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65g3_verify_ctx_any_n_noble (fips blocksA (n + 1)) shakeK keccakF n (xofN_fips blocksA n) pk key hkey E impl helper
    callee addr dir X (perm800_shakeK E helper Y) hraw po mo so co msg sig ctx A hsl hcl hm hs hc b hb

/-- `verify(bytes,bytes,bytes,bytes)` of DFQ65G3 returns the verdict of FIPS 204 ML-DSA.Verify
    (Algorithm 3) on SHAKE128 and SHAKE256 of FIPS 202, at any budget n + 1 of challenge blocks. -/
theorem dfq65g3_verify_ctx_any_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65g3_verify_ctx_any_fips blocksA n pk key hkey E impl helper callee addr dir X Y hraw po mo so co msg sig
    ctx A hsl hcl hm hs hc' b ((fips_eq_noble blocksA (n + 1) pk msg sig ctx key hkey hpk hc).symm.trans hb)

theorem dfq65g3_verify_ctx_any_accept_nist (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3) (impl helper : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig ctx = some true) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC true), m'), buf') :=
  dfq65g3_verify_ctx_any_fips blocksA n pk key hkey E impl helper callee addr dir X Y hraw po mo so co msg sig
    ctx A hsl hcl hm hs hc' true (noble_of_fips_accept blocksA (n + 1) pk msg sig ctx hb)

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ65G3 returns the verdict of FIPS 204** ML-DSA.Verify
    (Algorithm 3), for a signature of 3,309 bytes, a context of at most 255 bytes whenever FIPS 204 has a verdict. No budget, no hypothesis on SampleInBall. -/
theorem dfq65g3_verify_ctx_any_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : FIPS204.Verdict .l65 pk msg sig ctx b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A', n, hk', -, hv⟩ := verify_lift .l65 a c pk msg sig ctx key b hk hpk hb
  exact dfq65g3_verify_ctx_any_fips A' n pk key hk' E impl helper callee addr dir X Y hraw po mo so co msg sig
    ctx A hsl hcl hm hs hc' b hv

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ65G3 returns the verdict of Anthropic's ML_DSA.Verify**, for
    a signature of 3,309 bytes and a context of at most 255 bytes,
    whenever that verdict exists. -/
theorem dfq65g3_verify_ctx_any_anthropic (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l65 (fips a c) pk = some key) (hpk : pk.length = 1952) (E : Env3)
    (impl helper : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvG3 E key shakeK impl helper callee addr dir) (Y : PermEnv E helper keccakF)
    (hraw : ∀ K, Deep.G3Code (callee K) 40162)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : L7.AVerify .l65 pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65g3_verify_ctx_any_verdict pk key hkey hpk E impl helper callee addr dir X Y hraw po mo so co msg sig ctx A
    hsl hcl hm hs hc' b (L7.verify_bwd .l65 pk msg sig ctx hcl b hb)

end MLDSA.KS.Host
