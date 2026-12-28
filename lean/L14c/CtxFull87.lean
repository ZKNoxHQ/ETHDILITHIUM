/- SPDX-License-Identifier: MIT
   L14c: `verify(bytes,bytes,bytes,bytes)` of DFQ87X2 with the refill of the challenge, against the base model
   and against FIPS 204 ML-DSA.Verify with a context, in both directions (port of L5h/CtxFull44.lean). The
   hint decoder is L14b's `hint87Spec`; the code of the extra regions is `HostCode87X E`.

   dfq87x2_verify_ctx_n: the frame returns `verdictC b` (the word 1 or 0) when `coreNoble .l87 (xofN H P n)`
     returns b, for a signature of 4,627 bytes, a context of at most 255 bytes and a transcript of any length
     (the 800-byte transcript through the sponge of the host, `Perm800`).
   verify4_div87: when the sampler never ends, the frame does not end.
   dfq87x2_verify_ctx_verdict_gen, dfq87x2_verify_ctx_iff_gen, dfq87x2_verify_ctx_verdict,
   dfq87x2_verify_ctx_nist_full, dfq87x2_verify_ctx_iff_full, and `_H` with `shakeH`. -/
import L14c.Ctx800_87
import L14c.Full87

set_option autoImplicit false

namespace MLDSA.KS.H87
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Host (Abi4 SigAt verdictC xofN signs_of draws_of PermEnv Perm800 Perm800.permEnv tapeN tapeN_lt
  tapeN_len8 shakeK keccakF verify_lift key_at rm_of_getD getD_map_toNat getD_take' squeeze_take)
open MLDSA.KS.Helper (shakeH)
open MLDSA.KS.H44 (NoHalt5 nohalt5_of_nohalt div5_of_run5)
open MLDSA.KS.L14b (hint87Spec)
open MLDSA.KS.L5g (ZRange87)

/-- `verify(bytes,bytes,bytes,bytes)` of DFQ87X2 returns the verdict of the base model whose challenge is
    drawn from the answer of the helper on c̃ followed by n blocks of the sponge of P. -/
theorem dfq87x2_verify_ctx_n (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir) (XC : HostCode87X E)
    (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (n : Nat) (b : Bool) (hb : coreNoble .l87 (xofN H P n) key msg sig ctx = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) := by
  have hmu : MuRun87 E xs H key helper fw so msg ctx := by
    by_cases h800 : 66 + ctx.length + msg.length = 800
    · exact mu_800_87 key H E xs impl helper hash fw T callee addr dir X XC P Y so msg ctx h800
    · exact mu_ne800_87 key H E xs impl helper hash fw T callee addr dir X XC so msg ctx
        (by have := A.mob; have := A.size; omega) h800
  exact ctx_core87 hint87Spec key H (tapeN H P n) E xs impl helper hash fw T callee addr dir X XC
    (fun I => tapeN_lt H P n I (X.shakeBytes I)) (fun I => tapeN_len8 H P n I (X.shakeLen I)) po mo so co msg sig ctx A
    hsl hcl hmu hm hs hc
    (fun c hc' => stageTail_n87 key H E xs impl helper hash fw T callee addr dir X XC P Y.permEnv (4 + so + 32) _ n c hc')
    b hb

/-- `verify(bytes,bytes,bytes,bytes)` on a signature of 2,420 bytes whose hints and response pass and a
    context of at most 255 bytes: when the sampler never draws the challenge, the frame does not end. -/
theorem verify4_div87 (key : Key) (H : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir) (XC : HostCode87X E)
    (P : (Nat → Nat) → Nat → Nat)
    (Y : Perm800 E H helper P)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) (hr : Rows)
    (hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hr) (hg : goodN .l87 (fields .l87 sig) = true)
    (hnv : ∀ n c, sampleNoble .l87 (sgnOf (tapeN H P n ((sig.take 64).map UInt8.toNat)))
      ((tapeN H P n ((sig.take 64).map UInt8.toNat)).drop 8) ≠ some c) :
    NoHalt5 E xs ⟨0, [], fun _ => 0, 0⟩ [] := by
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hmlt : msg.length < 2^64 := by have := A.mob; have := A.size; omega
  have hl := hsl
  have hmu : MuRun87 E xs H key helper fw so msg ctx := by
    by_cases h800 : 66 + ctx.length + msg.length = 800
    · exact mu_800_87 key H E xs impl helper hash fw T callee addr dir X XC P Y so msg ctx h800
    · exact mu_ne800_87 key H E xs impl helper hash fw T callee addr dir X XC so msg ctx
        (by have := A.mob; have := A.size; omega) h800
  have A' : Abi4 E po mo so co msg.length 4627 ctx.length := hsl ▸ A
  have r1 := entry_setupC87 E impl helper hash fw T X.host XC po mo so co msg.length ctx.length A' hcl X.helperHash []
    (fun _ => 0) 0 []
  obtain ⟨eb, elen, etr, eok, efail⟩ := e6c87_read E (fun _ => 0) hz0 ctx.length msg.length (4 + co + 32)
    (4 + mo + 32) hcl hmlt
  obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp, hl64⟩ := decode_acceptC87 hint87Spec E impl helper hash fw T
    X.host XC callee X.self (4 + so + 32) hsg (4 + so + 32) helper fw 0x67874cf []
    (e6c87 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) eb 0 [] hr
    (by rw [kHint87_idx _ _ sig hl hs, kHint87_cnt _ _ sig hl hs]; exact hn) ((good_iff87 _ _ sig hl hs).mp hg)
  have tl : wordAt M1 0x4ee0 = 66 + ctx.length + msg.length := by
    rw [← elen]
    apply Rec.wordAt_congr
    intro j hj
    exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
  have hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x4f40 + i) =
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
  have hT := transcript_eqC87 E M1 key msg ctx X.trLen hcl (by rw [X.root]; exact X.dirTr) hm1
  obtain ⟨M2, rds2, buf2, r3, hM2, hmu2, hroot, hdir, hkeep, hfa, hfb⟩ := hmu M1 2048 o1 hM1 tl hfp hT
  have keep : ∀ a n, 2656 ≤ a → a + n ≤ 20224 → readMem M2 a n = readMem M1 a n := fun a n h1 h2 =>
    rm_ext _ _ a a n (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have keepw : ∀ a, 2656 ≤ a → a + 32 ≤ 20224 → wordAt M2 a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have hct2 : readMem M2 18048 64 = (sig.take 64).map UInt8.toNat := by
    rw [keep _ _ (by omega) (by omega)]
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  have D := stage_div87 key H E xs impl helper hash fw T callee addr dir X XC P Y.permEnv (4 + so + 32) 0x67874cf _ hnv
    [] M2 rds2 buf2 hM2 hct2 (by rw [keepw _ (by omega) (by omega)]; exact hl64) hfa hfb
  exact div5_of_run5 (run5_trans (run5_of_run E xs (run_trans r1 r2)) r3) (nohalt5_of_nohalt E xs _ _ D)

/-- The words 1 and 0 differ. -/
theorem verdictC_ne87 : verdictC true ≠ verdictC false := by decide

/-! Against FIPS 204. -/

/-- **A verdict of FIPS 204 with a context is the word that `verify(bytes,bytes,bytes,bytes)` of DFQ87X2
    returns**, for a helper function whose XOF is FIPS 202 at every budget. -/
theorem dfq87x2_verify_ctx_verdict_gen (H : List Nat → List Nat) (hx : ∀ a n, XofN87 (fips a (n + 1)) H keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : Perm800 E H helper keccakF)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : FIPS204.Verdict .l87 pk msg sig ctx b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l87 a c pk msg sig ctx key b hk hpk hb
  exact dfq87x2_verify_ctx_n key H E xs impl helper hash fw T callee addr dir X XC keccakF Y po mo so co msg sig ctx A hsl
    hcl hm hs hc n b
    (by rw [← core_xofN87 (fips A0 (n + 1)) H keccakF n (hx A0 n)]; exact verify_core87 _ pk msg sig ctx key hk' b hv)

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ87X2 returns 1 if and only if FIPS 204 accepts** the message,
    the signature (2,420 bytes) and the context (at most 255 bytes) of the calldata. -/
theorem dfq87x2_verify_ctx_iff_gen (H : List Nat → List Nat) (hx : ∀ a n, XofN87 (fips a (n + 1)) H keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key H impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : Perm800 E H helper keccakF)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends5 E xs (.ret (verdictC true)) ↔ FIPS204.Verdict .l87 pk msg sig ctx true := by
  constructor
  · intro hok
    obtain ⟨a, c0, hk⟩ := hkey
    by_cases hex : ∃ n b, coreNoble .l87 (xofN H keccakF n) key msg sig ctx = some b
    · obtain ⟨n, b, hb⟩ := hex
      have Rb := ends5_of E xs _ (dfq87x2_verify_ctx_n key H E xs impl helper hash fw T callee addr dir X XC keccakF Y po
        mo so co msg sig ctx A hsl hcl hm hs hc n b hb)
      have e := ends5_unique E xs _ _ hok Rb trivial trivial
      have hbt : b = true := by
        cases b with
        | true => rfl
        | false => exact absurd (Res.ret.inj e) verdictC_ne87
      subst hbt
      have hk' := key_at .l87 a c0 pk key hk a (n + 1) (Nat.le_refl _)
      have hcr := hb
      rw [← core_xofN87 (fips a (n + 1)) H keccakF n (hx a n)] at hcr
      have hv := verify_of_core87 _ pk msg sig ctx key hk' hpk hcl true hcr
      refine ⟨a, n + 1, ?_⟩
      rw [← fips_standard]
      exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv
    · exfalso
      have hnone : ∀ n, coreNoble .l87 (xofN H keccakF n) key msg sig ctx = none := by
        intro n
        cases h : coreNoble .l87 (xofN H keccakF n) key msg sig ctx with
        | none => rfl
        | some b => exact absurd ⟨n, b, h⟩ hex
      obtain ⟨-, hr, hn, hg, -⟩ := core_none87 _ key msg sig ctx (hnone 0)
      have hnv : ∀ n c, sampleNoble .l87 (sgnOf (tapeN H keccakF n ((sig.take 64).map UInt8.toNat)))
          ((tapeN H keccakF n ((sig.take 64).map UInt8.toNat)).drop 8) ≠ some c := by
        intro n c hcs
        obtain ⟨-, -, -, -, hs0⟩ := core_none87 _ key msg sig ctx (hnone n)
        have hc' : sampleNoble .l87 (signs ((xofN H keccakF n).ball (sig.take 64)))
            (draws ((xofN H keccakF n).ball (sig.take 64))) = some c := by
          show sampleNoble .l87 (signs ((tapeN H keccakF n ((sig.take 64).map UInt8.toNat)).map UInt8.ofNat))
            (draws ((tapeN H keccakF n ((sig.take 64).map UInt8.toNat)).map UInt8.ofNat)) = some c
          rw [signs_of _ (tapeN_lt H keccakF n _ (X.shakeBytes _)) (tapeN_len8 H keccakF n _ (X.shakeLen _)),
            draws_of _ (tapeN_lt H keccakF n _ (X.shakeBytes _))]
          exact hcs
        rw [hs0] at hc'
        cases hc'
      have D := verify4_div87 key H E xs impl helper hash fw T callee addr dir X XC keccakF Y po mo so co msg sig ctx A hsl
        hcl hm hs hc hr hn hg hnv
      obtain ⟨m', b', hR⟩ := hok
      exact D 0 (.ret (verdictC true)) m' b' trivial hR
  · intro hb
    exact ends5_of E xs _ (dfq87x2_verify_ctx_verdict_gen H hx pk key hkey hpk E xs impl helper hash fw T callee addr
      dir X XC Y po mo so co msg sig ctx A hsl hcl hm hs hc true hb)

/-! The helper `shakeK`. -/

theorem perm800_shakeK87 (E : Env3) (helper : Nat) (Y : PermEnv E helper keccakF) :
    Perm800 E shakeK helper keccakF :=
  ⟨Y.perm, Y.lanes, fun _ _ => squeeze_take _ 64 136 (by decide), Y.cdz⟩

theorem dfq87x2_verify_ctx_verdict (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeK impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : FIPS204.Verdict .l87 pk msg sig ctx b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) :=
  dfq87x2_verify_ctx_verdict_gen shakeK xofN87_fips pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC
    (perm800_shakeK87 E helper Y) po mo so co msg sig ctx A hsl hcl hm hs hc b hb

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ87X2 returns the verdict of FIPS 204 ML-DSA.Verify** with the
    context of the calldata, at any budget (blocksA, blocksC) of SHAKE, any number of blocks of the
    challenge stream and any length of the transcript. -/
theorem dfq87x2_verify_ctx_nist_full (blocksA blocksC : Nat) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeK impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : FIPS204.Verify .l87 (FIPS204.shake blocksA blocksC) pk msg sig ctx = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) :=
  dfq87x2_verify_ctx_verdict pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC Y po mo so co msg sig ctx A
    hsl hcl hm hs hc b ⟨blocksA, blocksC, hb⟩

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ87X2 returns 1 if and only if FIPS 204 accepts.** -/
theorem dfq87x2_verify_ctx_iff_full (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeK impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends5 E xs (.ret (verdictC true)) ↔ FIPS204.Verdict .l87 pk msg sig ctx true :=
  dfq87x2_verify_ctx_iff_gen shakeK xofN87_fips pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC
    (perm800_shakeK87 E helper Y) po mo so co msg sig ctx A hsl hcl hm hs hc

/-! The helper `shakeH`. -/

theorem perm800_shakeH87 (E : Env3) (helper : Nat) (Y : PermEnv E helper keccakF) :
    Perm800 E shakeH helper keccakF :=
  ⟨Y.perm, Y.lanes, fun I hI => by unfold shakeH; rw [if_pos hI]; exact squeeze_take _ 64 136 (by decide), Y.cdz⟩

theorem dfq87x2_verify_ctx_verdictH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeH impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : FIPS204.Verdict .l87 pk msg sig ctx b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) :=
  dfq87x2_verify_ctx_verdict_gen shakeH xofN87_shakeH pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC
    (perm800_shakeH87 E helper Y) po mo so co msg sig ctx A hsl hcl hm hs hc b hb

theorem dfq87x2_verify_ctx_nist_fullH (blocksA blocksC : Nat) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeH impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : FIPS204.Verify .l87 (FIPS204.shake blocksA blocksC) pk msg sig ctx = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) :=
  dfq87x2_verify_ctx_verdictH pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC Y po mo so co msg sig ctx A
    hsl hcl hm hs hc b ⟨blocksA, blocksC, hb⟩

theorem dfq87x2_verify_ctx_iff_fullH (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87 E xs key shakeH impl helper hash fw T callee addr dir)
    (XC : HostCode87X E) (Y : PermEnv E helper keccakF)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends5 E xs (.ret (verdictC true)) ↔ FIPS204.Verdict .l87 pk msg sig ctx true :=
  dfq87x2_verify_ctx_iff_gen shakeH xofN87_shakeH pk key hkey hpk E xs impl helper hash fw T callee addr dir X XC
    (perm800_shakeH87 E helper Y) po mo so co msg sig ctx A hsl hcl hm hs hc

end MLDSA.KS.H87
