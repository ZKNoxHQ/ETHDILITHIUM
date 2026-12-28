/- SPDX-License-Identifier: MIT
   L18b: `verify(bytes,bytes,bytes,bytes)` of DFQ87G3 (selector 0x067874cf, with a context) against the base model and
   against FIPS 204 ML-DSA.Verify with a context, in both directions (port of L14c/CtxFull87.lean).

   The transcript tr ‖ 0 ‖ |ctx| ‖ ctx ‖ msg is hashed by one marked call of the helper when its length is not 800
   (`mu_ne800_87`); for a transcript of exactly 800 bytes the host runs its own sponge (the bytes of L14c's
   Ctx800_87/SpRun87 path, not ported here): that case is the hypothesis `Mu800Spec87G`.

   dfq87g3_verify_ctx_n, verify4_div87G: the frame on the n-block tape / no halt when no n gives a verdict.
   dfq87g3_verify_ctx_verdict_gen, dfq87g3_verify_ctx_iff_gen: FIPS 204 with a context, any budget.
   dfq87g3_verify_ctx_verdict_full, dfq87g3_verify_iff_full_ctx: with the helper function of the code (`L16i.hS`). -/
import L18b.CtxCore
import L18b.Full

set_option autoImplicit false

namespace L18b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Host (Abi4 SigAt verdictC xofN signs_of draws_of tapeN tapeN_lt tapeN_len8 keccakF verify_lift key_at
  rm_of_getD getD_map_toNat getD_take')
open MLDSA.KS.H44 (NoHalt5 nohalt5_of_nohalt div5_of_run5)
open MLDSA.KS.L5g (ZRange87)
open MLDSA.KS.H87 (kHint87_idx kHint87_cnt good_iff87 XofN87 core_xofN87 core_none87 verify_of_core87)
open L16i (hS)
open L16d.H (hOf)

/-- **The 800-byte transcript of the context entry, as a hypothesis**: for a transcript of exactly 800 bytes, the
    stage that computes µ (through the host's own sponge) is `MuRun87G` for the helper function `hOf Hm`. -/
def Mu800Spec87G (E : Env3) (xs : Nat → Nat) (Hm : List Nat → List Nat) (key : Key) (impl helper fw : Nat) : Prop :=
  ∀ (so : Nat) (msg ctx : Bytes), 66 + ctx.length + msg.length = 800 →
    MuRun87G E xs (hOf Hm) key impl helper fw so msg ctx

/-- The stage that computes µ for every transcript of the calldata. -/
theorem muRun87G_all (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (KC : Env3 → Prop) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (M8 : Mu800Spec87G E xs Hm key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length) :
    MuRun87G E xs (hOf Hm) key impl helper fw so msg ctx := by
  by_cases h800 : 66 + ctx.length + msg.length = 800
  · exact M8 so msg ctx h800
  · exact mu_ne800_87 key Hm E xs impl helper fw T callee addr dir KC X so msg ctx
      (by have := A.mob; have := A.size; have := A.cob; omega) h800

/-- `verify(bytes,bytes,bytes,bytes)` of DFQ87G3 returns the verdict of the base model whose challenge is drawn
    from the answer of the helper on c̃ followed by n blocks of the sponge of P. -/
theorem dfq87g3_verify_ctx_n (KC : Env3 → Prop) (FS : FwdSpec87G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (P : (Nat → Nat) → Nat → Nat) (RS : RefillSpec87G E key Hm P fw helper dir)
    (M8 : Mu800Spec87G E xs Hm key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (n : Nat) (b : Bool) (hb : coreNoble .l87 (xofN (hOf Hm) P n) key msg sig ctx = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) :=
  ctx_core87 key Hm (tapeN (hOf Hm) P n) E xs impl helper fw T callee addr dir KC X FS
    (fun I => tapeN_lt _ P n I (X.helper.bytes I)) (fun I => tapeN_len8 _ P n I (X.helper.len I)) po mo so co msg sig
    ctx A hsl hcl (muRun87G_all key Hm E xs impl helper fw T callee addr dir KC X M8 po mo so co msg sig ctx A) hm hs hc
    (fun c hc' => stageTail_n87G KC FS key Hm E xs impl helper fw T callee addr dir X P RS (4 + so + 32) _ n c hc')
    b hb

set_option maxHeartbeats 1600000 in
/-- `verify(bytes,bytes,bytes,bytes)` on a signature of 4,627 bytes whose hints and response pass and a context of
    at most 255 bytes: when the sampler never draws the challenge, the frame does not end. -/
theorem verify4_div87G (KC : Env3 → Prop) (FS : FwdSpec87G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (P : (Nat → Nat) → Nat → Nat) (RS : RefillSpec87G E key Hm P fw helper dir)
    (M8 : Mu800Spec87G E xs Hm key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) (hr : Rows)
    (hn : hintsNoble .l87 (indices .l87 sig) (counts .l87 sig) = some hr) (hg : goodN .l87 (fields .l87 sig) = true)
    (hnv : ∀ n c, sampleNoble .l87 (sgnOf (tapeN (hOf Hm) P n ((sig.take 64).map UInt8.toNat)))
      ((tapeN (hOf Hm) P n ((sig.take 64).map UInt8.toNat)).drop 8) ≠ some c) :
    NoHalt5 E xs ⟨0, [], fun _ => 0, 0⟩ [] := by
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hmlt : msg.length < 2^64 := by have := A.mob; have := A.size; omega
  have hl := hsl
  have hmu := muRun87G_all key Hm E xs impl helper fw T callee addr dir KC X M8 po mo so co msg sig ctx A
  have A' : Abi4 E po mo so co msg.length 4627 ctx.length := hsl ▸ A
  have r1 := entry_setupC87 E impl helper fw T X.host po mo so co msg.length ctx.length A' hcl [] (fun _ => 0) 0 []
  obtain ⟨eb, elen, etr, eok, efail⟩ := e6c87_read E (fun _ => 0) hz0 ctx.length msg.length (4 + co + 32)
    (4 + mo + 32) hcl hmlt
  obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp, hl64⟩ := decode_acceptC87 KC FS E impl helper fw T
    X.host callee X.self (4 + so + 32) hsg (4 + so + 32) helper fw 0x67874cf [impl]
    (e6c87 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) eb 0 [] hr
    (by rw [kHint87_idx _ _ sig hl hs, kHint87_cnt _ _ sig hl hs]; exact hn) ((good_iff87 _ _ sig hl hs).mp hg)
  have tl : wordAt M1 0x4e80 = 66 + ctx.length + msg.length := by
    rw [← elen]
    apply Rec.wordAt_congr
    intro j hj
    exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
  have hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x4ee0 + i) =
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
  have keep : ∀ a n, 2560 ≤ a → a + n ≤ 20128 → readMem M2 a n = readMem M1 a n := fun a n h1 h2 =>
    rm_ext _ _ a a n (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have keepw : ∀ a, 2560 ≤ a → a + 32 ≤ 20128 → wordAt M2 a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have hct2 : readMem M2 17952 64 = (sig.take 64).map UInt8.toNat := by
    rw [keep _ _ (by omega) (by omega)]
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  have D := stage_div87G key Hm E helper fw X.helper dir P RS (4 + so + 32) 0x67874cf _ hnv
    [impl] M2 rds2 buf2 hM2 hct2 (by rw [keepw _ (by omega) (by omega)]; exact hl64) hfa hfb
  exact div5_of_run5 (run5_trans (run5_of_run E xs (run_trans r1 r2)) r3) (nohalt5_of_nohalt E xs _ _ D)

/-- The words 1 and 0 differ. -/
theorem verdictC_ne87G : verdictC true ≠ verdictC false := by decide

/-- **A verdict of FIPS 204 with a context is the word that `verify(bytes,bytes,bytes,bytes)` of DFQ87G3
    returns**, for a helper function whose XOF is FIPS 202 at every budget. -/
theorem dfq87g3_verify_ctx_verdict_gen (KC : Env3 → Prop) (FS : FwdSpec87G KC) (Hm : List Nat → List Nat)
    (hx : ∀ a n, XofN87 (fips a (n + 1)) (hOf Hm) keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (RS : RefillSpec87G E key Hm keccakF fw helper dir) (M8 : Mu800Spec87G E xs Hm key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : FIPS204.Verdict .l87 pk msg sig ctx b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l87 a c pk msg sig ctx key b hk hpk hb
  exact dfq87g3_verify_ctx_n KC FS key Hm E xs impl helper fw T callee addr dir X keccakF RS M8 po mo so co msg sig
    ctx A hsl hcl hm hs hc n b
    (by rw [← core_xofN87 (fips A0 (n + 1)) (hOf Hm) keccakF n (hx A0 n)]
        exact MLDSA.KS.H87.verify_core87 _ pk msg sig ctx key hk' b hv)

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ87G3 returns 1 if and only if FIPS 204 accepts** the message, the
    signature (4,627 bytes) and the context (at most 255 bytes) of the calldata. -/
theorem dfq87g3_verify_ctx_iff_gen (KC : Env3 → Prop) (FS : FwdSpec87G KC) (Hm : List Nat → List Nat)
    (hx : ∀ a n, XofN87 (fips a (n + 1)) (hOf Hm) keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key Hm impl helper fw T KC callee addr dir)
    (RS : RefillSpec87G E key Hm keccakF fw helper dir) (M8 : Mu800Spec87G E xs Hm key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends5 E xs (.ret (verdictC true)) ↔ FIPS204.Verdict .l87 pk msg sig ctx true := by
  have hHb : ∀ I, ∀ v ∈ hOf Hm I, v < 256 := X.helper.bytes
  have hHl : ∀ I, (hOf Hm I).length = 136 := X.helper.len
  constructor
  · intro hok
    obtain ⟨a, c0, hk⟩ := hkey
    by_cases hex : ∃ n b, coreNoble .l87 (xofN (hOf Hm) keccakF n) key msg sig ctx = some b
    · obtain ⟨n, b, hb⟩ := hex
      have Rb := ends5_of E xs _ (dfq87g3_verify_ctx_n KC FS key Hm E xs impl helper fw T callee addr dir X keccakF
        RS M8 po mo so co msg sig ctx A hsl hcl hm hs hc n b hb)
      have e := ends5_unique E xs _ _ hok Rb trivial trivial
      have hbt : b = true := by
        cases b with
        | true => rfl
        | false => exact absurd (Res.ret.inj e) verdictC_ne87G
      subst hbt
      have hk' := key_at .l87 a c0 pk key hk a (n + 1) (Nat.le_refl _)
      have hcr := hb
      rw [← core_xofN87 (fips a (n + 1)) (hOf Hm) keccakF n (hx a n)] at hcr
      have hv := verify_of_core87 _ pk msg sig ctx key hk' hpk hcl true hcr
      refine ⟨a, n + 1, ?_⟩
      rw [← fips_standard]
      exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv
    · exfalso
      have hnone : ∀ n, coreNoble .l87 (xofN (hOf Hm) keccakF n) key msg sig ctx = none := by
        intro n
        cases h : coreNoble .l87 (xofN (hOf Hm) keccakF n) key msg sig ctx with
        | none => rfl
        | some b => exact absurd ⟨n, b, h⟩ hex
      obtain ⟨-, hr, hn, hg, -⟩ := core_none87 _ key msg sig ctx (hnone 0)
      have hnv : ∀ n c, sampleNoble .l87 (sgnOf (tapeN (hOf Hm) keccakF n ((sig.take 64).map UInt8.toNat)))
          ((tapeN (hOf Hm) keccakF n ((sig.take 64).map UInt8.toNat)).drop 8) ≠ some c := by
        intro n c hcs
        obtain ⟨-, -, -, -, hs0⟩ := core_none87 _ key msg sig ctx (hnone n)
        have hc' : sampleNoble .l87 (signs ((xofN (hOf Hm) keccakF n).ball (sig.take 64)))
            (draws ((xofN (hOf Hm) keccakF n).ball (sig.take 64))) = some c := by
          show sampleNoble .l87 (signs ((tapeN (hOf Hm) keccakF n ((sig.take 64).map UInt8.toNat)).map UInt8.ofNat))
            (draws ((tapeN (hOf Hm) keccakF n ((sig.take 64).map UInt8.toNat)).map UInt8.ofNat)) = some c
          rw [signs_of _ (tapeN_lt _ keccakF n _ (hHb _)) (tapeN_len8 _ keccakF n _ (hHl _)),
            draws_of _ (tapeN_lt _ keccakF n _ (hHb _))]
          exact hcs
        rw [hs0] at hc'
        cases hc'
      have D := verify4_div87G KC FS key Hm E xs impl helper fw T callee addr dir X keccakF RS M8 po mo so co msg
        sig ctx A hsl hcl hm hs hc hr hn hg hnv
      obtain ⟨m', b', hR⟩ := hok
      exact D 0 (.ret (verdictC true)) m' b' trivial hR
  · intro hb
    exact ends5_of E xs _ (dfq87g3_verify_ctx_verdict_gen KC FS Hm hx pk key hkey hpk E xs impl helper fw T callee
      addr dir X RS M8 po mo so co msg sig ctx A hsl hcl hm hs hc true hb)

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ87G3 returns 1 iff FIPS 204 ML-DSA-87.Verify with the context
    accepts** (any budget), with the helper function of the code, given `FwdSpec87G`, `HostEnv87G3`,
    `RefillSpec87G` and `Mu800Spec87G`. -/
theorem dfq87g3_verify_iff_full_ctx (KC : Env3 → Prop) (FS : FwdSpec87G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l87 (fips a c) pk = some key) (hpk : pk.length = 2592)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv87G3 E xs key hS impl helper fw T KC callee addr dir)
    (RS : RefillSpec87G E key hS keccakF fw helper dir) (M8 : Mu800Spec87G E xs hS key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 4627) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends5 E xs (.ret (verdictC true)) ↔ FIPS204.Verdict .l87 pk msg sig ctx true :=
  dfq87g3_verify_ctx_iff_gen KC FS hS xofN87_hS pk key hkey hpk E xs impl helper fw T callee addr dir X RS M8 po mo
    so co msg sig ctx A hsl hcl hm hs hc

end L18b
