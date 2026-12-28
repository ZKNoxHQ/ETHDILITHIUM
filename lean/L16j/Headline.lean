/- SPDX-License-Identifier: MIT
   L16j: the headlines of DFS44G3 / DFS44G3C with the refill branch of the challenge stage proved on the bytes.

   * `verify_nT`: every verdict of the n-block base model whose tape supplies the challenge is returned.
   * `dfs44g3_verify_iffT` / `_L7T`: the success word ⇔ FIPS 204 ML-DSA-44.Verify (any budget) ⇔ L7, under
     `HostEnvM` (first-block tail as `TailSpec`) and `RefillSpecT`.
   * `dfs44g3_correct_fullR` / `dfs44g3c_correct_fullR`: L16i's `dfs44g3_correct_full` /
     `dfs44g3c_correct_full` without `RefillSpec`: `RefillSpecT` is proved from the deployed runtime
     (`refillSpecT_of`), the raw permutation of the helper from the code (L16i `permEnvS/C` with `CallModelR`), the
     tail's code from the deployed runtime (L16g `tail_code`); the frame adds `TailEnvM` (key contract and tr). -/
import L16j.Spec
import L16h.Witness

set_option autoImplicit false
set_option linter.deprecated false

namespace L16j
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Deploy L3c MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict xofOf xofT xofN tapeN blocks absorb keccakF key_at verify_lift FAILW)
open MLDSA.KS.Dec (accepted)
open MLDSA.KS.H44 (kHint44 kHint44_idx kHint44_cnt core_cases44 verdict_ne core_xofN44 core_none44 verify_of_core44
  NoHalt5 div5_of_run5)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (HCode HintCall MARK hOf TailSpec host_length host_hints)
open L16i (HelperCallM HostEnvM NoRefill HostEnvRM CallModelM CallModelR hS)

/-- **Every verdict of the n-block base model whose tape supplies the challenge is returned** (L16i's
    `dfs44g3_verify_nM` with `RefillSpecT`). -/
theorem verify_nT (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key Hm impl helper fw ksz kof)
    (RS : RefillSpecT E xs impl helper fw kof Hm key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (n : Nat) (b : Bool) (hb : coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig [] = some b)
    (hsmp : ∃ c, sampleNoble .l44 (signs ((xofN (hOf Hm) keccakF n).ball (sig.take 32)))
      (draws ((xofN (hOf Hm) keccakF n).ball (sig.take 32))) = some c) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  have hHb : ∀ I, ∀ v ∈ hOf Hm I, v < 256 := fun I => X.helperCall.bytes I
  have hHl : ∀ I, (hOf Hm I).length = 136 := fun I => X.helperCall.len I
  by_cases hR : NoRefill Hm sig
  · have hb1 : coreNoble .l44 (xofOf (hOf Hm)) key msg sig [] = some b := by
      rw [← L16i.core_first (hOf Hm) hHb hHl key msg sig [] n hR]; exact hb
    exact L16i.dfs44g3_verifyM key Hm E xs impl helper fw ksz kof X po so msg sig A hml hm hs hR b hb1
  rcases core_cases44 _ key msg sig [] b hb with ⟨hl, rfl⟩ | ⟨hl, hn, rfl⟩ | ⟨hl, ⟨hr, hn⟩, -, -⟩ | ⟨hl, hr, -, hn, -, -, -⟩
  · exact host_length E xs impl helper fw ksz kof X.code po so sig.length A hl
  · have A' : Abi3 E po so 2420 := hl ▸ A
    exact host_hints E xs impl helper fw ksz kof X.code po so A' (X.hint _)
      (by rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn)
  all_goals
    have A' : Abi3 E po so 2420 := hl ▸ A
    have hn' : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
        (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = some hr := by
      rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn
    obtain ⟨B, hBl, hBb, hBw, R⟩ := L16i.host_pre E xs impl helper fw ksz kof X.code Hm X.helperCall po so A' (X.hint _)
      hr hn' X.rootSize
    exact run5_end R ((RS po so msg sig A' hml hm hs hl hr hn' B hBl hBb hBw hR).1 n b hb hsmp)

/-- **DFS44G3 returns the success word iff FIPS 204 ML-DSA-44.Verify accepts** (any budget), under `HostEnvM` for
    the helper of the code and `RefillSpecT`. -/
theorem dfs44g3_verify_iffT (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key hS impl helper fw ksz kof)
    (RS : RefillSpecT E xs impl helper fw kof hS key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true := by
  have hHb : ∀ I, ∀ v ∈ hOf hS I, v < 256 := fun I => X.helperCall.bytes I
  have hHl : ∀ I, (hOf hS I).length = 136 := fun I => X.helperCall.len I
  have hF : RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (wordBytes FAILW)) →
      Ends5 E xs (.ret (verdict true)) → False := by
    intro R hok
    have e := ends5_unique E xs _ _ hok (ends5_of E xs _ R) trivial trivial
    exact verdict_ne (Res.ret.inj e)
  constructor
  · intro hok
    obtain ⟨a, c0, hk⟩ := hkey
    by_cases hex : ∃ n c, sampleNoble .l44 (signs ((xofN (hOf hS) keccakF n).ball (sig.take 32)))
        (draws ((xofN (hOf hS) keccakF n).ball (sig.take 32))) = some c
    · obtain ⟨n, c, hc⟩ := hex
      obtain ⟨b, hb⟩ := core_some_of_sample _ key msg sig c hc
      have Rb := ends5_of E xs _ (verify_nT key hS E xs impl helper fw ksz kof X RS po so msg sig A hml hm hs
        n b hb ⟨c, hc⟩)
      have e := ends5_unique E xs _ _ hok Rb trivial trivial
      have hbt : b = true := by
        cases b with
        | true => rfl
        | false => exact absurd (Res.ret.inj e) verdict_ne
      subst hbt
      have hk' := key_at .l44 a c0 pk key hk a (n + 1) (Nat.le_refl _)
      have hc' := hb
      rw [← core_xofN44 (fips a (n + 1)) (hOf hS) keccakF n (L16i.xofN44_hS a n)] at hc'
      have hv := verify_of_core44 _ pk msg sig [] key hk' hpk (Nat.zero_le _) true hc'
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
      by_cases hl : sig.length = 2420
      · have A' : Abi3 E po so 2420 := hl ▸ A
        cases hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
            (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) with
        | none => exact hF (host_hints E xs impl helper fw ksz kof X.code po so A' (X.hint _) hn) hok
        | some hr =>
          have hR : ¬ NoRefill hS sig := by
            intro hR
            obtain ⟨c, h1, -⟩ := L16i.sample_tape_first (hOf hS) ((sig.take 32).map UInt8.toNat) (hHb _) (hHl _) 0 hR
            exact hex ⟨0, c, h1⟩
          obtain ⟨B, hBl, hBb, hBw, R⟩ := L16i.host_pre E xs impl helper fw ksz kof X.code hS X.helperCall po so A'
            (X.hint _) hr hn X.rootSize
          have D := div5_of_run5 R ((RS po so msg sig A' hml hm hs hl hr hn B hBl hBb hBw hR).2 hnone)
          obtain ⟨m', b', hR'⟩ := hok
          exact D 0 (.ret (verdict true)) m' b' trivial hR'
      · exact hF (host_length E xs impl helper fw ksz kof X.code po so sig.length A hl) hok
  · intro hb
    obtain ⟨a, c, hk⟩ := hkey
    obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l44 a c pk msg sig [] key true hk hpk hb
    have hcore : coreNoble .l44 (xofN (hOf hS) keccakF n) key msg sig [] = some true := by
      rw [← core_xofN44 (fips A0 (n + 1)) (hOf hS) keccakF n (L16i.xofN44_hS A0 n)]
      exact MLDSA.KS.H44.verify_core44 _ pk msg sig [] key hk' true hv
    exact ends5_of E xs _ (verify_nT key hS E xs impl helper fw ksz kof X RS po so msg sig A hml hm hs n true hcore
      (core_true_sample _ key msg sig hcore))

/-- **The same, with Anthropic's ML_DSA.Verify (L7).** -/
theorem dfs44g3_verify_iff_L7T (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key hS impl helper fw ksz kof)
    (RS : RefillSpecT E xs impl helper fw kof hS key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  have I := dfs44g3_verify_iffT pk key hkey hpk E xs impl helper fw ksz kof X RS po so msg sig A hml hm hs
  exact ⟨I, I.trans (L7.verdict_iff .l44 pk msg sig [] (Nat.zero_le _) true)⟩

/-- **DFS44G3 is correct on every signature, with its SHAKE helper and its raw permutation given by the deployed
    code and the refill branch proved on the bytes**: L16i's `dfs44g3_correct_full` without `RefillSpec`. -/
theorem dfs44g3_correct_fullR (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.S.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CR : CallModelR E W C.self) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (R : HostEnvRM E xs key C.self 53110 53046) (TE : TailEnvM E 53046 key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  obtain ⟨-, -, hout⟩ := L16d.deployS_returns C D out made hret
  have hself : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨TC, C44, CI⟩ := L16g.RtS.tail_code E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd
  have HC := L16d.deployed_hcodeS C D out made hret W hW E hE
  have HM := L16i.helperCallM_of E C.self (L16i.call_shakeS_M C D out made hret W hW E CM)
  have PE := L16i.permEnvS C D out made hret W hW E CR hcdz
  exact dfs44g3_verify_iff_L7T pk key hkey hpk E xs C.self C.self C.self 53110 53046
    ⟨HC, R.hint, HM, R.rootSize, R.codeBytes, R.tail⟩
    (refillSpecT_of E xs C.self C.self C.self 53110 53046 HC hS key HM PE hself R.codeBytes TC C44 CI TE)
    po so msg sig A hml hm hs

/-- **DFS44G3C is correct on every signature, with the refill branch proved on the bytes**, same statement. -/
theorem dfs44g3c_correct_fullR (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (C : Ctx) (D : CtorCtxG C L16d.C.initCode) (out : List Nat) (made : List (Nat × List Nat))
    (hret : Returns C out made)
    (W : Codes) (hW : Installed W C out made) (E : Env3) (xs : Nat → Nat) (hE : RunsCode E (W C.self))
    (CM : CallModelM E W C.self) (CR : CallModelR E W C.self) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (R : HostEnvRM E xs key C.self 47723 47659) (TE : TailEnvM E 47659 key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  obtain ⟨-, -, hout⟩ := L16d.deployC_returns C D out made hret
  have hself : C.self < 2 ^ 256 := by have := D.self; omega
  obtain ⟨TC, C44, CI⟩ := L16g.RtC.tail_code E C.self (fun p => by rw [hE.code, hW.self, hout]) hE.jd
  have HC := L16d.deployed_hcodeC C D out made hret W hW E hE
  have HM := L16i.helperCallM_of E C.self (L16i.call_shakeC_M C D out made hret W hW E CM)
  have PE := L16i.permEnvC C D out made hret W hW E CR hcdz
  exact dfs44g3_verify_iff_L7T pk key hkey hpk E xs C.self C.self C.self 47723 47659
    ⟨HC, R.hint, HM, R.rootSize, R.codeBytes, R.tail⟩
    (refillSpecT_of E xs C.self C.self C.self 47723 47659 HC hS key HM PE hself R.codeBytes TC C44 CI TE)
    po so msg sig A hml hm hs

/-! Non-vacuity of the new hypotheses. -/

/-- `RefillSpecT` holds for every frame when the helper's first block always supplies the 39 draws. -/
theorem refillSpecT_of_noRefill (E : Env3) (xs : Nat → Nat) (impl helper fw kof : Nat) (Hm : List Nat → List Nat)
    (key : Key) (h : ∀ sig, NoRefill Hm sig) : RefillSpecT E xs impl helper fw kof Hm key := by
  intro po so msg sig _ _ _ _ _ _ _ _ _ _ _ hR
  exact absurd (h sig) hR

/-- **`RefillSpecT` is satisfiable** (a helper whose first block always supplies the draws); for the helper and
    raw permutation of the deployed code it is proved, `refillSpecT_of` (used in `dfs44g3(c)_correct_fullR`). -/
theorem refillSpecT_sat (E : Env3) (xs : Nat → Nat) (impl helper fw kof : Nat) (key : Key) :
    RefillSpecT E xs impl helper fw kof (fun _ => List.replicate 136 0) key :=
  refillSpecT_of_noRefill E xs impl helper fw kof _ key (fun _ => by
    show (accepted 39 217 ((List.replicate 136 0).drop 8)).length = 39
    decide)

/-- **`TailEnvM` is satisfiable** (from L16h's witness of `TailEnv`). -/
theorem tailEnvM_fires : ∃ (key : Key) (E : Env3), TailEnvM E 0 key := by
  obtain ⟨key, Hm, E, T⟩ := L16h.tailEnv_fires
  exact ⟨key, E, TailEnvM.of_tailEnv T⟩

end L16j
