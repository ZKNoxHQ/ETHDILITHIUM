/- SPDX-License-Identifier: MIT
   L1c: a run of a `verify` function of DFQ65X2 that ends has drawn its challenge from finitely many
   blocks of the refill.

   verify3_div, verify4_div: the frames of `verify(bytes,bytes32,bytes)` and `verify(bytes,bytes,bytes,bytes)`
   from their first instruction to the challenge stage (the first part of `verify3_gen` / `ctx_core`),
   followed by `stage_div`: on a well-formed signature whose hints and response pass, when the sampler of
   the base model fails on `tapeN H P n c̃` for every n, the frame does not end.
   dfq65x2_verify_sound_ends, dfq65x2_verify_ctx_sound_ends: an accepting run reads a signature whose
   challenge the sampler draws from n + 1 blocks of the tape for some n, and at that n the base model
   with the XOF `xofN H P n` (the model of the run at tape length n) accepts. -/
import L1c.Loop

namespace MLDSA.KS.Host
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Dec (bt ZRange zcoef PolyOf selector)
open MLDSA.KS.Hint (idxOf cntOf)
open MLDSA.KS.Rec (RecCode sgnOf)

/-! The base model before and at the sampler. -/

theorem core_hint_none (X0 : Xof) (key : Key) (msg sig ctx : Bytes) (hl : sig.length = 3309)
    (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = none) :
    coreNoble .l65 X0 key msg sig ctx = some false := by
  unfold coreNoble
  simp only [bind, pure]
  rw [if_neg (by rw [hl]; decide)]
  simp only [Option.bind]
  rw [hn]

theorem core_good_false (X0 : Xof) (key : Key) (msg sig ctx : Bytes) (hl : sig.length = 3309) (hr : Rows)
    (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hr) (hg : goodN .l65 (fields .l65 sig) = false) :
    coreNoble .l65 X0 key msg sig ctx = some false := by
  unfold coreNoble
  simp only [bind, pure]
  rw [if_neg (by rw [hl]; decide)]
  simp only [Option.bind]
  rw [hn]
  simp only []
  rw [hg]
  rfl

/-- At the tape `tapeN H P n`, a challenge drawn by the sampler gives the base model a verdict. -/
theorem core_some (H : List Nat → List Nat) (P : (Nat → Nat) → Nat → Nat) (n : Nat)
    (hb : ∀ ct, ∀ v ∈ H ct, v < 256) (hl8 : ∀ ct, (H ct).length = 136)
    (key : Key) (msg sig ctx : Bytes) (hl : sig.length = 3309) (hr : Rows)
    (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hr) (hg : goodN .l65 (fields .l65 sig) = true)
    (c : Nat → Nat)
    (hc : sampleNoble .l65 (sgnOf (tapeN H P n ((sig.take 48).map UInt8.toNat)))
      ((tapeN H P n ((sig.take 48).map UInt8.toNat)).drop 8) = some c) :
    ∃ b, coreNoble .l65 (xofN H P n) key msg sig ctx = some b := by
  have hc' : sampleNoble .l65 (signs ((xofN H P n).ball (sig.take 48))) (draws ((xofN H P n).ball (sig.take 48))) =
      some c := by
    show sampleNoble .l65 (signs ((tapeN H P n ((sig.take 48).map UInt8.toNat)).map UInt8.ofNat))
      (draws ((tapeN H P n ((sig.take 48).map UInt8.toNat)).map UInt8.ofNat)) = some c
    rw [signs_of _ (tapeN_lt H P n _ (hb _)) (tapeN_len8 H P n _ (hl8 _)), draws_of _ (tapeN_lt H P n _ (hb _))]
    exact hc
  unfold coreNoble
  simp only [bind, pure]
  rw [if_neg (by rw [hl]; decide)]
  simp only [Option.bind]
  rw [hn]
  simp only []
  rw [hg]
  simp only [Bool.not_true, Bool.false_eq_true, if_false]
  rw [show Level.l65.ct = 48 from rfl, hc']
  exact ⟨_, rfl⟩

/-! From the first instruction to the challenge stage. -/

/-- `verify(bytes,bytes32,bytes)` on a signature of 3,309 bytes whose hints and response pass: when the
    sampler never draws the challenge from the tape `tapeN H P n c̃`, the frame does not end. -/
theorem verify3_div (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hl : sig.length = 3309) (hr : Rows)
    (hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) = some hr) (hg : goodN .l65 (fields .l65 sig) = true)
    (hnv : ∀ n c, sampleNoble .l65 (sgnOf (tapeN H P n ((sig.take 48).map UInt8.toNat)))
      ((tapeN H P n ((sig.take 48).map UInt8.toNat)).drop 8) ≠ some c) :
    NoHalt E ⟨0, [], fun _ => 0, 0⟩ [] := by
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have A' : Abi3 E po so 3309 := hl ▸ A
  have r1 := entry_setup E impl helper hash fw X.host po so A' X.helperHash [] (fun _ => 0) 0 []
  obtain ⟨eb, e98, emsg, eok, efail⟩ := e6_read E (fun _ => 0) hz0
  obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp1, hl48⟩ := decode_accept E impl helper hash fw X.host callee X.self
    (4 + so + 32) hsg (4 + so + 32) helper fw 0x24ad318 [] (e6 E fun _ => 0) eb 0 [] hr
    (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn) ((good_iff _ _ sig hl hs).mp hg)
  -- the message hash
  have tl : wordAt M1 0x3da0 = 98 := by
    rw [← e98]
    apply Rec.wordAt_congr
    intro j hj
    exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
  have hm1 : ∀ i, i < 34 → M1 (0x3e00 + i) = if i < 2 then 0 else (msg.getD (i - 2) 0).toNat := by
    intro i hi
    rw [hfr1 _ (Or.inr (by omega)) (Or.inr (by omega)), emsg i hi]
    by_cases h2 : i < 2
    · rw [if_pos h2, if_pos h2]
    · rw [if_neg h2, if_neg h2, show 34 + i = 36 + (i - 2) by omega, hm _ (by omega)]
  have hT := transcript_eq E M1 key msg hml X.trLen (by rw [X.root]; exact X.dirTr) hm1
  have r3 := mu_run E impl helper hash fw X.host (4 + so + 32) helper fw 0x24ad318 [] M1 2048 o1 98 tl (by decide)
    (by decide) (H (readMem (u1 E M1) 0x3dc0 98)) (X.shake _ (by rw [rm_length]; decide)) (X.shakeLen _)
  rw [hT] at r3
  generalize hTm : (msgN key.tr [] msg).map UInt8.toNat = Tm at r3
  obtain ⟨hM2, hmu, hroot, hdir, hfr2⟩ := u2_read E M1 hM1 (H Tm) (X.shakeBytes Tm) (by rw [X.shakeLen]; decide)
    (by rw [X.root]; exact X.codeBytes)
  -- the memory at the challenge stage
  have keep : ∀ a n, 2592 ≤ a → a + n ≤ 15808 → readMem (u2 E M1 (H Tm)) a n = readMem M1 a n := fun a n h1 h2 =>
    rm_ext _ _ a a n (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have keepw : ∀ a, 2592 ≤ a → a + 32 ≤ 15808 → wordAt (u2 E M1 (H Tm)) a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a (fun j hj => hfr2 (a + j) (Or.inr (by omega)) (Or.inl (by omega)))
  have hct2 : readMem (u2 E M1 (H Tm)) 13632 48 = (sig.take 48).map UInt8.toNat := by
    rw [keep _ _ (by omega) (by omega)]
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  have e64 : wordAt (u2 E M1 (H Tm)) 64 = 0x5650 := by
    rw [← hfp1]
    exact Rec.wordAt_congr _ _ _ (fun j hj => hfr2 _ (Or.inl (by omega)) (Or.inl (by omega)))
  have D := stage_div key H E impl helper hash fw T callee addr dir X P Y (4 + so + 32) _ hnv [0xfdb52ce7, 0x24ad318]
    (u2 E M1 (H Tm)) 136 (H Tm) hM2 hct2 (by rw [keepw _ (by omega) (by omega)]; exact hl48) (by rw [e64]; decide)
    (by rw [e64]; decide)
  exact div_of_run (run_trans (run_trans r1 r2) r3) D

/-- `verify(bytes,bytes,bytes,bytes)` on a signature of 3,309 bytes whose hints and response pass and a
    context of at most 255 bytes: when the sampler never draws the challenge, the frame does not end. -/
theorem verify4_div (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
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
  have hmu : MuRun E H key helper fw so msg ctx := by
    by_cases h800 : 66 + ctx.length + msg.length = 800
    · exact mu_800 key H E impl helper hash fw T callee addr dir X P Y so msg ctx h800
    · exact mu_ne800 key H E impl helper hash fw T callee addr dir X so msg ctx
        (by have := A.mob; have := A.size; omega) h800
  have A' : Abi4 E po mo so co msg.length 3309 ctx.length := hsl ▸ A
  have r1 := entry_setupC E impl helper hash fw X.host po mo so co msg.length ctx.length A' hcl X.helperHash []
    (fun _ => 0) 0 []
  obtain ⟨eb, elen, etr, eok, efail⟩ := e6c_read E (fun _ => 0) hz0 ctx.length msg.length (4 + co + 32) (4 + mo + 32)
    hcl hmlt
  obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp, hl48⟩ := decode_acceptC E impl helper hash fw X.host callee X.self
    (4 + so + 32) hsg (4 + so + 32) helper fw 0x67874cf []
    (e6c E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) eb 0 [] hr
    (by rw [kHint_idx _ _ sig hl hs, kHint_cnt _ _ sig hl hs]; exact hn) ((good_iff _ _ sig hl hs).mp hg)
  -- the message hash
  have tl : wordAt M1 0x3da0 = 66 + ctx.length + msg.length := by
    rw [← elen]
    apply Rec.wordAt_congr
    intro j hj
    exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
  have hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x3e00 + i) =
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
  have hT := transcript_eqC E M1 key msg ctx X.trLen hcl (by rw [X.root]; exact X.dirTr) hm1
  obtain ⟨M2, rds2, buf2, r3, hM2, hmu2, hroot, hdir, hkeep, hfa, hfb⟩ := hmu M1 2048 o1 hM1 tl hfp hT
  have keep : ∀ a n, 2592 ≤ a → a + n ≤ 15808 → readMem M2 a n = readMem M1 a n := fun a n h1 h2 =>
    rm_ext _ _ a a n (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have keepw : ∀ a, 2592 ≤ a → a + 32 ≤ 15808 → wordAt M2 a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have hct2 : readMem M2 13632 48 = (sig.take 48).map UInt8.toNat := by
    rw [keep _ _ (by omega) (by omega)]
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  have D := stage_div key H E impl helper hash fw T callee addr dir X P Y.permEnv (4 + so + 32) _ hnv [0x67874cf]
    M2 rds2 buf2 hM2 hct2 (by rw [keepw _ (by omega) (by omega)]; exact hl48) hfa hfb
  exact div_of_run (run_trans (run_trans r1 r2) r3) D

/-! The soundness without a bound on the refill. -/

/-- **An accepting run of `verify(bytes,bytes32,bytes)` has read finitely many blocks of the refill.**
    On the message and signature read in the calldata, the sampler of the base model draws the
    challenge from the n + 1 blocks of the tape `tapeN H P n c̃` for some n, and the base model with the
    XOF `xofN H P n` of the run at tape length n accepts. -/
theorem dfq65x2_verify_sound_ends (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : PermEnv E helper P) (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (hsel : selector E.toEnv.cd = 0x24ad318) (h4 : 4 ≤ E.cdsize) (hsz : E.cdsize < 2^64)
    (hok : Ends E (.ret (wordBytes OKW))) :
    ∃ po so, Abi3 E po so 3309 ∧
      (∀ n, coreNoble .l65 (xofN H P n) key (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] ≠ some false) ∧
      ∃ n c, sampleNoble .l65 (sgnOf (tapeN H P n (((cdBytes E (4 + so + 32) 3309).take 48).map UInt8.toNat)))
          ((tapeN H P n (((cdBytes E (4 + so + 32) 3309).take 48).map UInt8.toNat)).drop 8) = some c ∧
        coreNoble .l65 (xofN H P n) key (cdBytes E 36 32) (cdBytes E (4 + so + 32) 3309) [] = some true := by
  obtain ⟨po, so, A, hne⟩ := dfq65x2_verify_sound_n key H E impl helper hash fw T callee addr dir X P Y hraw hsel h4 hsz
    hok
  refine ⟨po, so, A, hne, ?_⟩
  generalize hsig : cdBytes E (4 + so + 32) 3309 = sig at hne ⊢
  have hl : sig.length = 3309 := by rw [← hsig, cdBytes_length]
  cases hn : hintsNoble .l65 (indices .l65 sig) (counts .l65 sig) with
  | none => exact absurd (core_hint_none _ key _ sig [] hl hn) (hne 0)
  | some hr =>
    cases hg : goodN .l65 (fields .l65 sig) with
    | false => exact absurd (core_good_false _ key _ sig [] hl hr hn hg) (hne 0)
    | true =>
      by_cases hex : ∃ n c, sampleNoble .l65 (sgnOf (tapeN H P n ((sig.take 48).map UInt8.toNat)))
          ((tapeN H P n ((sig.take 48).map UInt8.toNat)).drop 8) = some c
      · obtain ⟨n, c, hc⟩ := hex
        obtain ⟨b, hb⟩ := core_some H P n X.shakeBytes X.shakeLen key (cdBytes E 36 32) sig [] hl hr hn hg c hc
        refine ⟨n, c, hc, ?_⟩
        cases b with
        | false => exact absurd hb (hne n)
        | true => exact hb
      · exfalso
        have D := verify3_div key H E impl helper hash fw T callee addr dir X P Y po so (cdBytes E 36 32) sig
          (by rw [hl]; exact A) (cdBytes_length _ _ _)
          (fun i hi => cdBytes_at E 36 32 i (by rw [cdBytes_length]; exact hi)) (by rw [← hsig]; exact cdBytes_at _ _ _)
          hl hr hn hg (fun n c hc => hex ⟨n, c, hc⟩)
        obtain ⟨m', b', hR⟩ := hok
        exact D 0 (.ret (wordBytes OKW)) m' b' trivial hR

/-- **An accepting run of `verify(bytes,bytes,bytes,bytes)` has read finitely many blocks of the refill**,
    with the message, signature and context read in the calldata. -/
theorem dfq65x2_verify_ctx_sound_ends (key : Key) (H : List Nat → List Nat) (E : Env3) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv E key H impl helper hash fw T callee addr dir) (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P) (hraw : ∀ K, Dec.RawCode (callee K) 1037)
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
    dfq65x2_verify_ctx_sound_n key H E impl helper hash fw T callee addr dir X P Y hraw hsel h4 hsz hok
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
        have D := verify4_div key H E impl helper hash fw T callee addr dir X P Y po mo so co (cdBytes E (4 + mo + 32) ml)
          sig (cdBytes E (4 + co + 32) cl) (by rw [cdBytes_length, cdBytes_length, hl]; exact A) hl
          (by rw [cdBytes_length]; exact hcl) (cdBytes_at _ _ _) (by rw [← hsig]; exact cdBytes_at _ _ _)
          (cdBytes_at _ _ _) hr hn hg (fun n c hc => hex ⟨n, c, hc⟩)
        obtain ⟨m', b', hR⟩ := hok
        exact D 0 (.ret (wordBytes 1)) m' b' trivial hR

end MLDSA.KS.Host
