/- SPDX-License-Identifier: MIT
   L16m: **`verify(bytes,bytes,bytes,bytes)` of DFS44G3 / DFS44G3C** (the context entry), composed from the generic
   pieces: the entry (L16m/Entry4.lean), the hint decoder and µ (L16m/Host4.lean; the 800-byte transcript through
   the host's own sponge, L16m/Mu800.lean), the challenge stage with both branches and the tail (L16m/StageSpec.lean).

   * `Env4`: what the composition uses from the frame (the code, the hint parser, the helper on marked inputs with
     its raw permutation and `Link800`, the root key contract and tr, the tail's code).
   * `verify4_pre`: the run reaches the challenge stage with an `HMem` memory (µ of the base model with context).
   * `verify4_n`: every verdict of the n-block base model with context whose tape supplies the challenge is the word
     that the frame returns; `verify4_div`: no halt when no tape does.
   * `verify4_iff`: for the helper of the code (`hS`), the frame returns 1 iff FIPS 204 ML-DSA-44.Verify with
     context accepts. -/
import L16m.StageSpec
import L16m.Mu800
import L5h.CtxFull44

set_option autoImplicit false
set_option linter.deprecated false

namespace L16m
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c
open MLDSA.KS.Q
open MLDSA.KS.Host (Abi4 SigAt xofN keccakF PermEnv key_at verify_lift verdictC)
open MLDSA.KS.H44 (kHint44 kHint44_idx kHint44_cnt core_xofN44 core_none44 verify_of_core44 NoHalt5 div5_of_run5)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (HCode HintCall MARK hOf mmu mv0 muIn dd dh cdc)
open L16i (HelperCallM hS)

/-- What the context entry uses from the frame. -/
structure Env4 (E : Env3) (xs : Nat → Nat) (key : Key) (Hm : List Nat → List Nat)
    (impl helper fw ksz kof : Nat) : Prop where
  code : HCode E impl helper fw ksz kof
  hint : ∀ sg, HintCall E fw sg
  helperCall : HelperCallM E helper Hm
  link : Link800 Hm
  perm : PermEnv E helper keccakF
  helperLt : helper < 2 ^ 256
  rootSize : xs (E.sload 0) = ksz
  codeBytes : ∀ i, E.extcode (E.sload 0) i < 256
  tc : L16g.T.TCode E
  c44 : L16b.Code44 E
  ci : CodeAt E.toEnv.code 39897 L16c.invB
  keyCall : L16h.KeyCall E (E.sload 0) key
  trLen : key.tr.length = 64
  dirTr : ∀ i, i < 64 → E.extcode (E.sload 0) (kof + i) = (key.tr.getD i 0).toNat

section
attribute [local irreducible] mstore writeMem readMem

theorem dd_fp (E : Env3) (sg : Nat) (D : Nat → Nat) (B : List Nat) : wordAt (dd E sg D B) 64 = 0x5da0 := by
  apply Rec.wordAt_bytes _ _ _ (by decide)
  intro j hj
  simp only [dd, dh, cdc]
  memr

theorem mmu_fp (E : Env3) (kof sg : Nat) (D : Nat → Nat) (B out : List Nat) :
    wordAt (mmu E kof (dd E sg D B) out) 64 = 0x5da0 := by
  rw [← dd_fp E sg D B]
  exact Rec.wordAt_congr _ _ _ (fun j hj => by simp only [mmu, mv0]; memr)

theorem dd_len (E : Env3) (sg : Nat) (D : Nat → Nat) (B : List Nat) :
    wordAt (dd E sg D B) 0x3540 = wordAt D 0x3540 :=
  Rec.wordAt_congr _ _ _ (fun j hj => by simp only [dd, dh, cdc]; memr)

end

/-- **The context entry to the challenge stage.** -/
theorem verify4_pre (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw ksz kof : Nat) (X : Env4 E xs key Hm impl helper fw ksz kof)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = some hr) :
    ∃ B M0 fp rds buf, B.length = 128 ∧ (∀ v ∈ B, v < 256) ∧
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      HMem E (4 + so + 32) B 1 0 (muOf Hm key ctx msg) M0 ∧ wordAt M0 64 = fp ∧ 0x3cc0 ≤ fp ∧ fp < 2 ^ 32 ∧
      Run5 E xs ⟨0, [], fun _ => 0, 0⟩ [] ⟨48910, [0x2cc0, helper, 4 + so + 32, 0x67874cf, impl], M0, rds⟩ buf := by
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have hml : msg.length < 2 ^ 64 := by have := A.mob; have := A.size; omega
  have A' : Abi4 E po mo so co msg.length 2420 ctx.length := hsl ▸ A
  have r1 := entry_setup4 E impl helper fw ksz kof X.code po mo so co msg.length ctx.length A' hcl [] (fun _ => 0) 0 []
  obtain ⟨B, hBl, hBb, hBw, r2⟩ := decode_accept4 E impl helper fw ksz kof X.code (4 + so + 32) hsg (X.hint _)
    [0x67874cf, impl] _ 0 [] hr hn
  obtain ⟨eb, el, -, -, -, -⟩ := e4_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _) ctx.length msg.length
    (4 + co + 32) (4 + mo + 32) hcl hml
  have hlen : wordAt (dd E (4 + so + 32) (e4 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) B)
      0x3540 = 66 + ctx.length + msg.length := by rw [dd_len, el]
  have R12 := run5_of_run E xs (run_trans r1 r2)
  by_cases h800 : 66 + ctx.length + msg.length = 800
  · obtain ⟨M2, rds2, buf2, r3, hM2, hmu, hfr, hfp2⟩ := mu_run800G E xs impl helper fw ksz kof X.code X.perm
      (4 + so + 32) 482 [0x67874cf, impl] _ 128 B (L16d.H.dd_bytes E _ _ eb B hBb) X.rootSize (by rw [hlen, h800])
      (dd_fp E _ _ B) X.codeBytes
    exact ⟨B, M2, 0x60c0, rds2, buf2, hBl, hBb, hBw,
      hmem800 E kof Hm helper X.helperCall X.link key (4 + so + 32) hsg B hBl hBb msg ctx (4 + co + 32) (4 + mo + 32)
        h800 hcl hml hc hm X.trLen X.dirTr X.codeBytes X.keyCall.lt M2 hM2 hmu hfr,
      hfp2, by decide, by decide, run5_trans R12 r3⟩
  · have r3 := mu_run4 E xs impl helper fw ksz kof X.code Hm X.helperCall (4 + so + 32) 482 [0x67874cf, impl] _ 128 B
      X.rootSize _ hlen (by omega) h800
    exact ⟨B, _, 0x5da0, 136, _, hBl, hBb, hBw,
      hmem4 E kof Hm helper X.helperCall key (4 + so + 32) hsg B hBl hBb msg ctx (4 + co + 32) (4 + mo + 32) hcl hml hc
        hm X.trLen X.dirTr X.codeBytes X.keyCall.lt,
      mmu_fp E kof _ _ B _, by decide, by decide, run5_trans R12 r3⟩

/-- **Every verdict of the n-block base model with context whose tape supplies the challenge is the word that
    the context entry returns** (1 or 0). -/
theorem verify4_n (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw ksz kof : Nat) (X : Env4 E xs key Hm impl helper fw ksz kof)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (n : Nat) (b : Bool) (hb : coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig ctx = some b)
    (hsmp : ∃ c, sampleNoble .l44 (signs ((xofN (hOf Hm) keccakF n).ball (sig.take 32)))
      (draws ((xofN (hOf Hm) keccakF n).ball (sig.take 32))) = some c) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdictC b)) := by
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  cases hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) with
  | none =>
    have hn' : hintsNoble .l44 (indices .l44 sig) (counts .l44 sig) = none := by
      rw [← kHint44_idx _ _ sig hsl hs, ← kHint44_cnt _ _ sig hsl hs]; exact hn
    have hbf : b = false := by
      rcases MLDSA.KS.H44.core_cases44 _ key msg sig ctx b hb with ⟨h, -⟩ | ⟨-, -, h⟩ | ⟨-, ⟨hr, h⟩, -, -⟩ |
          ⟨-, hr, -, h, -, -, -⟩
      · exact absurd hsl h
      · exact h
      · rw [hn'] at h; cases h
      · rw [hn'] at h; cases h
    subst hbf
    have A' : Abi4 E po mo so co msg.length 2420 ctx.length := hsl ▸ A
    have r1 := entry_setup4 E impl helper fw ksz kof X.code po mo so co msg.length ctx.length A' hcl [] (fun _ => 0) 0 []
    have r2 := decode_reject4 E impl helper fw ksz kof X.code (4 + so + 32) hsg (X.hint _) [0x67874cf, impl]
      (e4 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 [] hn
    exact end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
  | some hr =>
    obtain ⟨B, M0, fp, rds, buf, hBl, hBb, hBw, HM0, hfp, hf1, hf2, R⟩ := verify4_pre key Hm E xs impl helper fw ksz
      kof X po mo so co msg sig ctx A hsl hcl hm hc hr hn
    have S := stage_gen E xs impl helper fw ksz kof X.code Hm key X.helperCall X.perm X.helperLt X.tc X.c44 X.ci
      X.keyCall (4 + so + 32) hsg msg sig ctx hs hsl hr hn B hBl hBb hBw 1 0 (by decide) (by decide) M0 HM0 fp hfp hf1
      hf2 [0x67874cf, impl] rds buf
    exact run5_end R (S.1 n b hb hsmp)

/-- **No tape supplies the challenge: the context entry does not halt** (for a noble hint section). -/
theorem verify4_div (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw ksz kof : Nat) (X : Env4 E xs key Hm impl helper fw ksz kof)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = some hr)
    (hnone : ∀ n, sampleNoble .l44 (signs ((xofN (hOf Hm) keccakF n).ball (sig.take 32)))
      (draws ((xofN (hOf Hm) keccakF n).ball (sig.take 32))) = none) :
    NoHalt5 E xs ⟨0, [], fun _ => 0, 0⟩ [] := by
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  obtain ⟨B, M0, fp, rds, buf, hBl, hBb, hBw, HM0, hfp, hf1, hf2, R⟩ := verify4_pre key Hm E xs impl helper fw ksz
    kof X po mo so co msg sig ctx A hsl hcl hm hc hr hn
  have S := stage_gen E xs impl helper fw ksz kof X.code Hm key X.helperCall X.perm X.helperLt X.tc X.c44 X.ci
    X.keyCall (4 + so + 32) hsg msg sig ctx hs hsl hr hn B hBl hBb hBw 1 0 (by decide) (by decide) M0 HM0 fp hfp hf1
    hf2 [0x67874cf, impl] rds buf
  exact div5_of_run5 R (S.2 hnone)

/-- An accepting verdict of the base model with context has a challenge. -/
theorem core_true_sample_ctx (Xf : Xof) (key : Key) (msg sig ctx : Bytes)
    (h : coreNoble .l44 Xf key msg sig ctx = some true) :
    ∃ c, sampleNoble .l44 (signs (Xf.ball (sig.take 32))) (draws (Xf.ball (sig.take 32))) = some c := by
  rcases MLDSA.KS.H44.core_cases44 _ key msg sig ctx true h with ⟨-, e⟩ | ⟨-, -, e⟩ | ⟨-, -, -, e⟩ | ⟨-, hr, c, -, -, hc, -⟩
  · cases e
  · cases e
  · cases e
  · exact ⟨c, hc⟩

/-- A base model with context without a verdict has no challenge. -/
theorem core_some_of_sample_ctx (Xf : Xof) (key : Key) (msg sig ctx : Bytes) (c : Nat → Nat)
    (hc : sampleNoble .l44 (signs (Xf.ball (sig.take 32))) (draws (Xf.ball (sig.take 32))) = some c) :
    ∃ b, coreNoble .l44 Xf key msg sig ctx = some b := by
  cases h : coreNoble .l44 Xf key msg sig ctx with
  | some b => exact ⟨b, rfl⟩
  | none =>
    obtain ⟨-, -, -, -, h5⟩ := core_none44 _ key msg sig ctx h
    rw [h5] at hc
    cases hc

/-- **The context entry returns 1 iff FIPS 204 ML-DSA-44.Verify with context accepts**, for the helper of the code
    (`hS`). -/
theorem verify4_iff (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : Env4 E xs key hS impl helper fw ksz kof)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 2420) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : SigAt E.toEnv.cd (4 + co + 32) ctx) :
    Ends5 E xs (.ret (wordBytes 1)) ↔ FIPS204.Verdict .l44 pk msg sig ctx true := by
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have e1 : verdictC true = wordBytes 1 := rfl
  constructor
  · intro hok
    obtain ⟨a, c0, hk⟩ := hkey
    by_cases hex : ∃ n c, sampleNoble .l44 (signs ((xofN (hOf hS) keccakF n).ball (sig.take 32)))
        (draws ((xofN (hOf hS) keccakF n).ball (sig.take 32))) = some c
    · obtain ⟨n, c, hcs⟩ := hex
      obtain ⟨b, hb⟩ := core_some_of_sample_ctx _ key msg sig ctx c hcs
      have Rb := ends5_of E xs _ (verify4_n key hS E xs impl helper fw ksz kof X po mo so co msg sig ctx A hsl hcl hm
        hs hc n b hb ⟨c, hcs⟩)
      rw [← e1] at hok
      have e := ends5_unique E xs _ _ hok Rb trivial trivial
      have hbt : b = true := by
        cases b with
        | true => rfl
        | false => exact absurd (Res.ret.inj e) MLDSA.KS.H44.verdictC_ne
      subst hbt
      have hk' := key_at .l44 a c0 pk key hk a (n + 1) (Nat.le_refl _)
      have hcr := hb
      rw [← core_xofN44 (fips a (n + 1)) (hOf hS) keccakF n (L16i.xofN44_hS a n)] at hcr
      have hv := verify_of_core44 _ pk msg sig ctx key hk' hpk hcl true hcr
      refine ⟨a, n + 1, ?_⟩
      rw [← fips_standard]
      exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv
    · exfalso
      have hnone : ∀ n, sampleNoble .l44 (signs ((xofN (hOf hS) keccakF n).ball (sig.take 32)))
          (draws ((xofN (hOf hS) keccakF n).ball (sig.take 32))) = none := by
        intro n
        cases h : sampleNoble .l44 (signs ((xofN (hOf hS) keccakF n).ball (sig.take 32)))
            (draws ((xofN (hOf hS) keccakF n).ball (sig.take 32))) with
        | none => rfl
        | some c => exact absurd ⟨n, c, h⟩ hex
      cases hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
          (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) with
      | none =>
        have A' : Abi4 E po mo so co msg.length 2420 ctx.length := hsl ▸ A
        have r1 := entry_setup4 E impl helper fw ksz kof X.code po mo so co msg.length ctx.length A' hcl [] (fun _ => 0)
          0 []
        have r2 := decode_reject4 E impl helper fw ksz kof X.code (4 + so + 32) hsg (X.hint _) [0x67874cf, impl]
          (e4 E (fun _ => 0) ctx.length msg.length (4 + co + 32) (4 + mo + 32)) 0 [] hn
        have R0 := end5_of_end E xs (by intro e; cases e) (run_end r1 r2)
        have e := ends5_unique E xs _ _ hok (ends5_of E xs _ R0) trivial trivial
        exact absurd (Res.ret.inj e) (by decide)
      | some hr =>
        have D := verify4_div key hS E xs impl helper fw ksz kof X po mo so co msg sig ctx A hsl hcl hm hs hc hr hn
          hnone
        obtain ⟨m', b', hR⟩ := hok
        exact D 0 (.ret (wordBytes 1)) m' b' trivial hR
  · intro hb
    obtain ⟨a, c, hk⟩ := hkey
    obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l44 a c pk msg sig ctx key true hk hpk hb
    have hcore : coreNoble .l44 (xofN (hOf hS) keccakF n) key msg sig ctx = some true := by
      rw [← core_xofN44 (fips A0 (n + 1)) (hOf hS) keccakF n (L16i.xofN44_hS A0 n)]
      exact MLDSA.KS.H44.verify_core44 _ pk msg sig ctx key hk' true hv
    rw [← e1]
    exact ends5_of E xs _ (verify4_n key hS E xs impl helper fw ksz kof X po mo so co msg sig ctx A hsl hcl hm hs hc
      n true hcore (core_true_sample_ctx _ key msg sig ctx hcore))

end L16m
