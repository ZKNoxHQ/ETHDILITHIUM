/- SPDX-License-Identifier: MIT
   L20b: `verify(bytes,bytes,bytes,bytes)` of DFQ44G3 against FIPS 204 with a context (port of L18f/B/CtxFull.lean).

   * `Mu800Spec44G`: the 800-byte transcript (µ through the host's own sponge), as a hypothesis: `MuRun44G`.
   * dfq44g3_verify_ctx_n, verify4_div44G: the frame on the n-block tape / no halt when the sampler never ends.
   * dfq44g3_verify_ctx_verdict_gen, dfq44g3_verify_ctx_iff_gen, dfq44g3_verify_iff_full_ctx: FIPS 204 with the
     context at every budget, given `RefillSpec44G` and `Mu800Spec44G`. -/
import L20b.CtxCore
import L20b.Full

set_option autoImplicit false
set_option relaxedAutoImplicit false

namespace L20b
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q MLDSA.KS.Fwd
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Host (Abi4 SigAt verdictC xofN signs_of draws_of tapeN tapeN_lt tapeN_len8 keccakF verify_lift key_at
  rm_of_getD getD_map_toNat getD_take')
open MLDSA.KS.H44 (NoHalt5 nohalt5_of_nohalt div5_of_run5)
open MLDSA.KS.H44 (kHint44_idx kHint44_cnt good_iff44 XofN44 core_xofN44 core_none44 verify_of_core44)
open L16d.H (hOf)

/-- **The 800-byte transcript of the context entry, as a hypothesis**: for a transcript of exactly 800 bytes, the
    stage that computes µ (through the host's own sponge) is `MuRun44G` for the helper function `hOf Hm`. -/
def Mu800Spec44G (E : Env3) (xs : Nat → Nat) (Hm : List Nat → List Nat) (key : Key) (impl helper fw : Nat) : Prop :=
  ∀ (so : Nat) (msg ctx : Bytes), 66 + ctx.length + msg.length = 800 →
    MuRun44G E xs (hOf Hm) key impl helper fw so msg ctx

theorem verdictC_ne44G : verdictC true ≠ verdictC false := by decide

/-- The stage that computes µ for every transcript of the calldata. -/
theorem muRun44G_all (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (KC : Env3 → Prop) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir)
    (M8 : Mu800Spec44G E xs Hm key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length) :
    MuRun44G E xs (hOf Hm) key impl helper fw so msg ctx := by
  by_cases h800 : 66 + ctx.length + msg.length = 800
  · exact M8 so msg ctx h800
  · exact mu_ne800_44 key Hm E xs impl helper fw T callee addr dir KC X so msg ctx
      (by have := A.mob; have := A.size; have := A.cob; omega) h800

/-- `verify(bytes,bytes,bytes,bytes)` of DFQ44G3 returns the verdict of the base model whose challenge is drawn
    from the answer of the helper on c̃ followed by n blocks of the sponge of P. -/
theorem dfq44g3_verify_ctx_n (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir)
    (P : (Nat → Nat) → Nat → Nat) (RS : RefillSpec44G E key Hm P fw helper dir)
    (M8 : Mu800Spec44G E xs Hm key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (n : Nat) (b : Bool) (hb : coreNoble .l44 (xofN (hOf Hm) P n) key msg sig ctx = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) :=
  ctx_core44 key Hm (tapeN (hOf Hm) P n) E xs impl helper fw T callee addr dir KC X FS
    (fun I => tapeN_lt _ P n I (X.helper.bytes I)) (fun I => tapeN_len8 _ P n I (X.helper.len I)) po mo so co msg sig
    ctx A hsl hcl (muRun44G_all key Hm E xs impl helper fw T callee addr dir KC X M8 po mo so co msg sig ctx A) hm hs hc
    (fun c hc' => stageTail_n44G KC FS key Hm E xs impl helper fw T callee addr dir X P RS (4 + so + 32) _ n c hc')
    b hb

set_option maxHeartbeats 1600000 in
/-- `verify(bytes,bytes,bytes,bytes)` on a signature of 2,420 bytes whose hints and response pass and a context of
    at most 255 bytes: when the sampler never draws the challenge, the frame does not end. -/
theorem verify4_div44G (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (key : Key) (Hm : List Nat → List Nat)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir)
    (P : (Nat → Nat) → Nat → Nat) (RS : RefillSpec44G E key Hm P fw helper dir)
    (M8 : Mu800Spec44G E xs Hm key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) (hr : Rows)
    (hn : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = some hr) (hg : goodN .l44 (fields .l44 sig) = true)
    (hnv : ∀ n c, sampleNoble .l44 (sgnOf (tapeN (hOf Hm) P n ((sig.take 32).map UInt8.toNat)))
      ((tapeN (hOf Hm) P n ((sig.take 32).map UInt8.toNat)).drop 8) ≠ some c) :
    NoHalt5 E xs ⟨0, [], fun _ => 0, 0⟩ [] := by
  have hz0 : ∀ a, (fun _ : Nat => 0) a < 256 := fun _ => Nat.zero_lt_succ _
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hmlt : msg.length < 2^64 := by have := A.mob; have := A.size; omega
  have hl := hsl
  have hmu := muRun44G_all key Hm E xs impl helper fw T callee addr dir KC X M8 po mo so co msg sig ctx A
  have A' : Abi4 E po mo so co msg.length 2420 ctx.length := hsl ▸ A
  have r1 := entry_setupC44 E impl helper fw T X.host po mo so co msg.length ctx.length A' hcl [] (fun _ => 0) 0 []
  obtain ⟨eb, elen, etr, eok, efail⟩ := e6c44_read E (fun _ => 0) hz0 ctx.length msg.length (4 + co + 32)
    (4 + mo + 32) hcl hmlt
  obtain ⟨M1, o1, r2, hM1, hmask, hblk, hct, hfr1, hfp, hl32⟩ := decode_acceptC E impl helper fw T
    X.host KC FS callee X.self (4 + so + 32) hsg helper (4 + so + 32) fw 0x67874cf [impl]
    (e6c44 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) eb 0 [] hr
    (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn) ((good_iff44 _ _ sig hl hs).mp hg)
  have tl : wordAt M1 0x3540 = 66 + ctx.length + msg.length := by
    rw [← elen]
    apply Rec.wordAt_congr
    intro j hj
    exact hfr1 _ (Or.inr (by omega)) (Or.inr (by omega))
  have hm1 : ∀ i, i < 2 + ctx.length + msg.length → M1 (0x35a0 + i) =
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
  have hT := transcript_eqC44 E M1 key msg ctx X.trLen hcl (by rw [X.root]; exact X.dirTr) hm1
  obtain ⟨M2, rds2, buf2, r3, hM2, hmu2, hroot, hkeep, hfa, hfb⟩ := hmu M1 2048 o1 hM1 tl hfp hT
  have keep : ∀ a n, 2496 ≤ a → a + n ≤ 13664 → readMem M2 a n = readMem M1 a n := fun a n h1 h2 =>
    rm_ext _ _ a a n (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have keepw : ∀ a, 2496 ≤ a → a + 32 ≤ 13664 → wordAt M2 a = wordAt M1 a := fun a h1 h2 =>
    Rec.wordAt_congr _ _ a (fun j hj => hkeep (a + j) (Or.inr (by omega)))
  have hct2 : readMem M2 11488 32 = (sig.take 32).map UInt8.toNat := by
    rw [keep _ _ (by omega) (by omega)]
    apply rm_of_getD _ _ _ _ (by rw [List.length_map, List.length_take, hl]; rfl)
    intro i hi
    rw [hct i hi, getD_map_toNat, getD_take' _ _ _ _ hi, hs i (by omega)]
  have D := stage_div44G key Hm E helper fw X.helper dir P RS (4 + so + 32) 0x67874cf _ hnv
    [impl] M2 rds2 buf2 hM2 hct2 (by rw [keepw _ (by omega) (by omega)]; exact hl32) hfa hfb
  exact div5_of_run5 (run5_trans (run5_of_run E xs (run_trans r1 r2)) r3) (nohalt5_of_nohalt E xs _ _ D)

/-- **A verdict of FIPS 204 with a context is the word that `verify(bytes,bytes,bytes,bytes)` of DFQ44G3
    returns**, for a helper function whose XOF is FIPS 202 at every budget. -/
theorem dfq44g3_verify_ctx_verdict_gen (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (Hm : List Nat → List Nat)
    (hx : ∀ a n, XofN44 (fips a (n + 1)) (hOf Hm) keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir)
    (RS : RefillSpec44G E key Hm keccakF fw helper dir) (M8 : Mu800Spec44G E xs Hm key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (b : Bool) (hb : FIPS204.Verdict .l44 pk msg sig ctx b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l44 a c pk msg sig ctx key b hk hpk hb
  exact dfq44g3_verify_ctx_n KC FS key Hm E xs impl helper fw T callee addr dir X keccakF RS M8 po mo so co msg sig
    ctx A hsl hcl hm hs hc n b
    (by rw [← core_xofN44 (fips A0 (n + 1)) (hOf Hm) keccakF n (hx A0 n)]
        exact MLDSA.KS.H44.verify_core44 _ pk msg sig ctx key hk' b hv)

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ44G3 returns 1 if and only if FIPS 204 accepts** the message, the
    signature (2,420 bytes) and the context (at most 255 bytes) of the calldata. -/
theorem dfq44g3_verify_ctx_iff_gen (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (Hm : List Nat → List Nat)
    (hx : ∀ a n, XofN44 (fips a (n + 1)) (hOf Hm) keccakF n)
    (pk : Bytes) (key : Key) (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key Hm impl helper fw T KC callee addr dir)
    (RS : RefillSpec44G E key Hm keccakF fw helper dir) (M8 : Mu800Spec44G E xs Hm key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends5 E xs (.ret (verdictC true)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true := by
  have hHb : ∀ I, ∀ v ∈ hOf Hm I, v < 256 := X.helper.bytes
  have hHl : ∀ I, (hOf Hm I).length = 136 := X.helper.len
  constructor
  · intro hok
    obtain ⟨a, c0, hk⟩ := hkey
    by_cases hex : ∃ n b, coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig ctx = some b
    · obtain ⟨n, b, hb⟩ := hex
      have Rb := ends5_of E xs _ (dfq44g3_verify_ctx_n KC FS key Hm E xs impl helper fw T callee addr dir X keccakF
        RS M8 po mo so co msg sig ctx A hsl hcl hm hs hc n b hb)
      have e := ends5_unique E xs _ _ hok Rb trivial trivial
      have hbt : b = true := by
        cases b with
        | true => rfl
        | false => exact absurd (Res.ret.inj e) verdictC_ne44G
      subst hbt
      have hk' := key_at .l44 a c0 pk key hk a (n + 1) (Nat.le_refl _)
      have hcr := hb
      rw [← core_xofN44 (fips a (n + 1)) (hOf Hm) keccakF n (hx a n)] at hcr
      have hv := verify_of_core44 _ pk msg sig ctx key hk' hpk hcl true hcr
      refine ⟨a, n + 1, ?_⟩
      rw [← fips_standard]
      exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv
    · exfalso
      have hnone : ∀ n, coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig ctx = none := by
        intro n
        cases h : coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig ctx with
        | none => rfl
        | some b => exact absurd ⟨n, b, h⟩ hex
      obtain ⟨-, hr, hn, hg, -⟩ := core_none44 _ key msg sig ctx (hnone 0)
      have hnv : ∀ n c, sampleNoble .l44 (sgnOf (tapeN (hOf Hm) keccakF n ((sig.take 32).map UInt8.toNat)))
          ((tapeN (hOf Hm) keccakF n ((sig.take 32).map UInt8.toNat)).drop 8) ≠ some c := by
        intro n c hcs
        obtain ⟨-, -, -, -, hs0⟩ := core_none44 _ key msg sig ctx (hnone n)
        have hc' : sampleNoble .l44 (signs ((xofN (hOf Hm) keccakF n).ball (sig.take 32)))
            (draws ((xofN (hOf Hm) keccakF n).ball (sig.take 32))) = some c := by
          show sampleNoble .l44 (signs ((tapeN (hOf Hm) keccakF n ((sig.take 32).map UInt8.toNat)).map UInt8.ofNat))
            (draws ((tapeN (hOf Hm) keccakF n ((sig.take 32).map UInt8.toNat)).map UInt8.ofNat)) = some c
          rw [signs_of _ (tapeN_lt _ keccakF n _ (hHb _)) (tapeN_len8 _ keccakF n _ (hHl _)),
            draws_of _ (tapeN_lt _ keccakF n _ (hHb _))]
          exact hcs
        rw [hs0] at hc'
        cases hc'
      have D := verify4_div44G KC FS key Hm E xs impl helper fw T callee addr dir X keccakF RS M8 po mo so co msg
        sig ctx A hsl hcl hm hs hc hr hn hg hnv
      obtain ⟨m', b', hR⟩ := hok
      exact D 0 (.ret (verdictC true)) m' b' trivial hR
  · intro hb
    exact ends5_of E xs _ (dfq44g3_verify_ctx_verdict_gen KC FS Hm hx pk key hkey hpk E xs impl helper fw T callee
      addr dir X RS M8 po mo so co msg sig ctx A hsl hcl hm hs hc true hb)

/-- **`verify(bytes,bytes,bytes,bytes)` of DFQ44G3 returns 1 iff FIPS 204 ML-DSA-44.Verify with the context
    accepts** (any budget), with the helper function of the code, given `L19e.FwdSpec44G`, `HostEnv44G3S`,
    `RefillSpec44G` and `Mu800Spec44G`. -/
theorem dfq44g3_verify_iff_full_ctx (KC : Env3 → Prop) (FS : L19e.FwdSpec44G KC) (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat)
    (dir : Nat → List UInt8) (X : HostEnv44G3S E xs key L16i.hS impl helper fw T KC callee addr dir)
    (RS : RefillSpec44G E key L16i.hS keccakF fw helper dir) (M8 : Mu800Spec44G E xs L16i.hS key impl helper fw)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends5 E xs (.ret (verdictC true)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true :=
  dfq44g3_verify_ctx_iff_gen KC FS L16i.hS L16i.xofN44_hS pk key hkey hpk E xs impl helper fw T callee addr dir X RS M8 po mo
    so co msg sig ctx A hsl hcl hm hs hc

end L20b
