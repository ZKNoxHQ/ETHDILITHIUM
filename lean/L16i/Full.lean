/- SPDX-License-Identifier: MIT
   L16i: `verify(bytes,bytes32,bytes)` of DFS44G3 / DFS44G3C on every number of SHAKE256 blocks of the challenge, with
   neither the one-block condition `hc` nor `hno`: the refill branch of the challenge stage is the hypothesis
   `RefillSpec`, the tail of the first-block branch is L16d's `TailSpec` (both left as hypotheses, generic in the
   helper function).

   When the first block of the helper on c̃ does not supply the 39 draws (`¬ NoRefill`), Draw44S.sol's
   `_prepareChallenge44M` calls `_refillBallM` (tail/ShakeM.sol: the sponge of c̃ with the raw permutation of the
   helper, `permEnvS/C` in L16i/Headline.lean) and the tail runs on the 2048-byte challenge. `RefillSpec`: from the
   challenge stage (pc 48910, after the call for µ) with the memory that the host leaves, the frame returns the
   verdict of the base model whose challenge tape is the helper's block on c̃ followed by n blocks of the sponge
   (`xofN (hOf Hm) keccakF n`, L5h), and does not halt when no n supplies the challenge. This is the shape of L5h's
   `StageTail44` + `stage_div44` for DFQ44X2.

   * `core_first`: with `NoRefill`, the base model on the n-block tape is the base model on the first block.
   * `host_pre`: the host to the challenge stage (L16d's prefix of `host_run`, with `HelperCallM`).
   * `dfs44g3_verify_nM`: every verdict of the n-block base model is returned.
   * `verify3_divM`: when no n gives a verdict, the frame does not halt.
   * `dfs44g3_verify_iff_fullM` / `_verdict_fullM` / `_L7`: the success word ⇔ FIPS 204 (any budget), no `hc`. -/
import L16i.VerifyM
import L5h.Full44

set_option autoImplicit false
set_option linter.deprecated false

namespace L16i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict xofOf xofT xofN tapeN blocks absorb shakeK keccakF signs_of draws_of tapeN_lt
  tapeN_len8 key_at verify_lift)
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt shakeM_bytes)
open MLDSA.KS.Rec (sgnOf)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (kHint44 kHint44_idx kHint44_cnt core_cases44 verdict_ne XofN44 core_xofN44 xofN44_fips core_none44
  verify_of_core44 NoHalt5 div5_of_run5 sample_first44 sample_prefix44)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (HCode HintCall MARK hOf TailSpec ctIn muIn mmu dd dh cdc e6 hostMem host_length host_hints)

/-! The base model on the first block. -/

theorem core_congrT (H T T' : List Nat → List Nat) (key : Key) (msg sig ctx : Bytes)
    (h : sampleNoble .l44 (signs ((xofT H T).ball (sig.take 32))) (draws ((xofT H T).ball (sig.take 32))) =
      sampleNoble .l44 (signs ((xofT H T').ball (sig.take 32))) (draws ((xofT H T').ball (sig.take 32)))) :
    coreNoble .l44 (xofT H T) key msg sig ctx = coreNoble .l44 (xofT H T') key msg sig ctx := by
  unfold coreNoble
  rw [show Level.l44.ct = 32 from rfl]
  simp only [h]
  rfl

/-- A tape whose filter supplies the 39 draws gives a challenge. -/
theorem sample_some44 (sg : Nat) (xs : List Nat) (hx : ∀ v ∈ xs, v < 256) (hno : (accepted 39 217 xs).length = 39) :
    ∃ c, sampleNoble .l44 sg xs = some c := by
  obtain ⟨r, hr⟩ := Host.noble_some xs 39 217 sg Ball.zero hno
  refine ⟨fun k => Ball.repr (r.2.1 k), ?_⟩
  unfold sampleNoble Ball.runN
  rw [Rec.map_mod xs hx]
  show (Ball.noble 39 217 sg Ball.zero xs).map _ = _
  rw [hr]
  rfl

/-- The challenge of the n-block tape is the challenge of the first block, when the first block supplies the 39
    draws (in the form of the base model: signs and draws of the tape). -/
theorem sample_tape_first (H : List Nat → List Nat) (ct : List Nat) (hb : ∀ v ∈ H ct, v < 256)
    (hl : (H ct).length = 136) (n : Nat) (hno : (accepted 39 217 ((H ct).drop 8)).length = 39) :
    ∃ c, sampleNoble .l44 (signs ((tapeN H keccakF n ct).map UInt8.ofNat)) (draws ((tapeN H keccakF n ct).map UInt8.ofNat))
        = some c ∧
      sampleNoble .l44 (signs ((H ct).map UInt8.ofNat)) (draws ((H ct).map UInt8.ofNat)) = some c := by
  have hT := tapeN_lt H keccakF n ct hb
  rw [signs_of _ hT (tapeN_len8 H keccakF n ct hl), draws_of _ hT, signs_of _ hb (by rw [hl]; decide), draws_of _ hb]
  have e1 : sgnOf (tapeN H keccakF n ct) = sgnOf (H ct) :=
    Host.sgn8_congr _ _ (fun a ha => Host.getD_append_l _ _ _ _ (by rw [hl]; omega))
  have e2 : (tapeN H keccakF n ct).drop 8 = (H ct).drop 8 ++ blocks keccakF n (absorb keccakF ct) :=
    List.drop_append_of_le_length (by rw [hl]; decide)
  rw [e1, e2]
  obtain ⟨c, hc⟩ := sample_some44 (sgnOf (H ct)) ((H ct).drop 8)
    (fun v hv => hb v (List.mem_of_mem_drop hv)) hno
  exact ⟨c, sample_prefix44 _ _ _ _ hc, hc⟩

/-- **With the host's one-block condition, the base model on the n-block tape is the base model on the first
    block.** -/
theorem core_first (H : List Nat → List Nat) (hb : ∀ I, ∀ v ∈ H I, v < 256) (hl : ∀ I, (H I).length = 136)
    (key : Key) (msg sig ctx : Bytes) (n : Nat)
    (hno : (accepted 39 217 ((H ((sig.take 32).map UInt8.toNat)).drop 8)).length = 39) :
    coreNoble .l44 (xofN H keccakF n) key msg sig ctx = coreNoble .l44 (xofOf H) key msg sig ctx := by
  unfold xofN
  rw [Host.xofOf_eq]
  apply core_congrT
  obtain ⟨c, h1, h2⟩ := sample_tape_first H ((sig.take 32).map UInt8.toNat) (hb _) (hl _) n hno
  exact h1.trans h2.symm

/-- With the host's one-block condition, the base model on the first block has a challenge. -/
theorem first_some (H : List Nat → List Nat) (hb : ∀ I, ∀ v ∈ H I, v < 256) (hl : ∀ I, (H I).length = 136)
    (sig : Bytes) (hno : (accepted 39 217 ((H ((sig.take 32).map UInt8.toNat)).drop 8)).length = 39) :
    ∃ c, sampleNoble .l44 (signs ((xofOf H).ball (sig.take 32))) (draws ((xofOf H).ball (sig.take 32))) = some c := by
  obtain ⟨c, -, h2⟩ := sample_tape_first H ((sig.take 32).map UInt8.toNat) (hb _) (hl _) 0 hno
  exact ⟨c, h2⟩

/-! The host to the challenge stage. -/

/-- The host from pc 0 to the challenge stage (48910), after the call of the helper for µ. -/
theorem host_pre (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (C : HCode E impl helper fw ksz kof)
    (Hm : List Nat → List Nat) (HM : HelperCallM E helper Hm)
    (po so : Nat) (A : Abi3 E po so 2420) (HC : HintCall E fw (4 + so + 32)) (hr : Rows)
    (hn : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = some hr)
    (hsz : xs (E.sload 0) = ksz) :
    ∃ B, B.length = 128 ∧ (∀ v ∈ B, v < 256) ∧
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) ∧
      Run5 E xs ⟨0, [], fun _ => 0, 0⟩ []
        ⟨48910, [0x2cc0, helper, 4 + so + 32, 0xfdb52ce7, 0x24ad318, impl], hostMem E kof Hm (4 + so + 32) B, 136⟩
        (Hm (muIn E kof (dd E (4 + so + 32) (e6 E fun _ => 0) B))) := by
  have hsg : 4 + so + 32 < 2^64 := by have := A.sob; have := A.size; omega
  have r1 := L16d.H.entry_setup E impl helper fw ksz kof C po so A [] (fun _ => 0) 0 []
  obtain ⟨B, hBl, hBb, hBw, r2⟩ := L16d.H.decode_accept E impl helper fw ksz kof C (4 + so + 32) hsg HC []
    (e6 E fun _ => 0) 0 [] hr hn
  obtain ⟨-, e98, -, -, -⟩ := L16d.H.e6_read E (fun _ => 0) (fun _ => Nat.zero_lt_succ _)
  have h98 : wordAt (dd E (4 + so + 32) (e6 E fun _ => 0) B) 0x3540 = 98 := by
    rw [← e98]
    exact Rec.wordAt_congr _ _ _ (fun j hj => by simp only [dd, dh, cdc]; memr)
  have r3 := mu_runM E xs impl helper fw ksz kof C Hm HM (4 + so + 32) 0x24ad318 impl [] _ 128 B hsz h98
  exact ⟨B, hBl, hBb, hBw, run5_trans (run5_of_run E xs (run_trans r1 r2)) r3⟩

/-! The refill branch, as a hypothesis. -/

/-- **The refill branch of the challenge stage and the tail that follows it, as a hypothesis**: for a signature of
    2420 bytes whose hints pass (hint words B) and whose first helper block on c̃ does not supply the 39 draws, the
    run from the challenge stage (48910) with the host memory returns the verdict b of the base model on the tape of
    n refill blocks whenever that model has a verdict, and does not halt when it has none for any n. -/
def RefillSpec (E : Env3) (xs : Nat → Nat) (impl helper fw kof : Nat) (Hm : List Nat → List Nat) (key : Key) :
    Prop :=
  ∀ (po so : Nat) (msg sig : Bytes), Abi3 E po so 2420 → msg.length = 32 →
    (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) → SigAt E.toEnv.cd (4 + so + 32) sig → sig.length = 2420 →
    ∀ (hr : Rows), hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = some hr →
    ∀ (B : List Nat), B.length = 128 → (∀ v ∈ B, v < 256) →
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) →
    ¬ NoRefill Hm sig →
      (∀ (n : Nat) (b : Bool), coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig [] = some b →
        RunEnd5 E xs
          ⟨48910, [0x2cc0, helper, 4 + so + 32, 0xfdb52ce7, 0x24ad318, impl], hostMem E kof Hm (4 + so + 32) B, 136⟩
          (Hm (muIn E kof (dd E (4 + so + 32) (e6 E fun _ => 0) B))) (.ret (verdict b))) ∧
      ((∀ n, coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig [] = none) →
        NoHalt5 E xs
          ⟨48910, [0x2cc0, helper, 4 + so + 32, 0xfdb52ce7, 0x24ad318, impl], hostMem E kof Hm (4 + so + 32) B, 136⟩
          (Hm (muIn E kof (dd E (4 + so + 32) (e6 E fun _ => 0) B))))

/-- `RefillSpec` holds for every frame when the helper's first block always supplies the 39 draws (the refill
    branch is then never taken). -/
theorem refillSpec_of_noRefill (E : Env3) (xs : Nat → Nat) (impl helper fw kof : Nat) (Hm : List Nat → List Nat)
    (key : Key) (h : ∀ sig, NoRefill Hm sig) : RefillSpec E xs impl helper fw kof Hm key := by
  intro po so msg sig _ _ _ _ _ _ _ _ _ _ _ hR
  exact absurd (h sig) hR

/-- Non-vacuity of `RefillSpec`: a helper function whose first block always supplies the draws, for which
    `RefillSpec` holds on every frame. (For the helper of the code, `hS`, `RefillSpec` is the open obligation on
    the refill code of DFS44G3, see REPORT.md.) -/
theorem refillSpec_sat (E : Env3) (xs : Nat → Nat) (impl helper fw kof : Nat) (key : Key) :
    RefillSpec E xs impl helper fw kof (fun _ => List.replicate 136 0) key :=
  refillSpec_of_noRefill E xs impl helper fw kof _ key (fun _ => by
    show (accepted 39 217 ((List.replicate 136 0).drop 8)).length = 39
    decide)

/-! Every verdict of the n-block base model is returned. -/

/-- **`verify(bytes,bytes32,bytes)` of DFS44G3 returns every verdict of the base model on the n-block tape**, under
    `HostEnvM` (tail as `TailSpec`) and `RefillSpec`. No one-block condition. -/
theorem dfs44g3_verify_nM (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key Hm impl helper fw ksz kof)
    (RS : RefillSpec E xs impl helper fw kof Hm key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (n : Nat) (b : Bool) (hb : coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  have hHb : ∀ I, ∀ v ∈ hOf Hm I, v < 256 := fun I => X.helperCall.bytes I
  have hHl : ∀ I, (hOf Hm I).length = 136 := fun I => X.helperCall.len I
  by_cases hR : NoRefill Hm sig
  · have hb1 : coreNoble .l44 (xofOf (hOf Hm)) key msg sig [] = some b := by
      rw [← core_first (hOf Hm) hHb hHl key msg sig [] n hR]; exact hb
    exact dfs44g3_verifyM key Hm E xs impl helper fw ksz kof X po so msg sig A hml hm hs hR b hb1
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
    obtain ⟨B, hBl, hBb, hBw, R⟩ := host_pre E xs impl helper fw ksz kof X.code Hm X.helperCall po so A' (X.hint _) hr
      hn' X.rootSize
    exact run5_end R ((RS po so msg sig A' hml hm hs hl hr hn' B hBl hBb hBw hR).1 n b hb)

/-- **When the base model has no verdict on any number of refill blocks, the frame does not halt.** -/
theorem verify3_divM (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key Hm impl helper fw ksz kof)
    (RS : RefillSpec E xs impl helper fw kof Hm key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hnone : ∀ n, coreNoble .l44 (xofN (hOf Hm) keccakF n) key msg sig [] = none) :
    NoHalt5 E xs ⟨0, [], fun _ => 0, 0⟩ [] := by
  have hHb : ∀ I, ∀ v ∈ hOf Hm I, v < 256 := fun I => X.helperCall.bytes I
  have hHl : ∀ I, (hOf Hm I).length = 136 := fun I => X.helperCall.len I
  obtain ⟨hl, hr, hn, -, -⟩ := core_none44 _ key msg sig [] (hnone 0)
  have hR : ¬ NoRefill Hm sig := by
    intro hR
    have e := core_first (hOf Hm) hHb hHl key msg sig [] 0 hR
    rw [hnone 0] at e
    obtain ⟨-, -, -, -, hs1⟩ := core_none44 _ key msg sig [] e.symm
    obtain ⟨c, hc⟩ := first_some (hOf Hm) hHb hHl sig hR
    rw [hs1] at hc
    cases hc
  have A' : Abi3 E po so 2420 := hl ▸ A
  have hn' : hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = some hr := by
    rw [kHint44_idx _ _ sig hl hs, kHint44_cnt _ _ sig hl hs]; exact hn
  obtain ⟨B, hBl, hBb, hBw, R⟩ := host_pre E xs impl helper fw ksz kof X.code Hm X.helperCall po so A' (X.hint _) hr
    hn' X.rootSize
  exact div5_of_run5 R ((RS po so msg sig A' hml hm hs hl hr hn' B hBl hBb hBw hR).2 hnone)

/-! FIPS 204, every budget, for the helper of the code. -/

/-- The XOF of the base model on n refill blocks, read through `hS`, is FIPS 202's SHAKE at `(blocksA, n + 1)`. -/
theorem xofN44_hS (blocksA n : Nat) : XofN44 (fips blocksA (n + 1)) (hOf hS) keccakF n where
  h64 I := by rw [hOf_hS, shakeM_bytes _ (map_toNat_lt I)]; exact (xofN44_fips blocksA n).h64 I
  h32 I := by rw [hOf_hS, shakeM_bytes _ (map_toNat_lt I)]; exact (xofN44_fips blocksA n).h32 I
  tape ct := by
    rw [(xofN44_fips blocksA n).tape ct, hOf_hS]
    unfold tapeN
    rw [shakeM_bytes _ (map_toNat_lt ct)]

/-- **A verdict of FIPS 204 is the word that `verify(bytes,bytes32,bytes)` of DFS44G3 returns** (no `hc`). -/
theorem dfs44g3_verify_verdict_fullM (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key hS impl helper fw ksz kof)
    (RS : RefillSpec E xs impl helper fw kof hS key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (b : Bool) (hb : FIPS204.Verdict .l44 pk msg sig [] b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  obtain ⟨a, c, hk⟩ := hkey
  obtain ⟨A0, n, hk', -, hv⟩ := verify_lift .l44 a c pk msg sig [] key b hk hpk hb
  exact dfs44g3_verify_nM key hS E xs impl helper fw ksz kof X RS po so msg sig A hml hm hs n b
    (by rw [← core_xofN44 (fips A0 (n + 1)) (hOf hS) keccakF n (xofN44_hS A0 n)]
        exact MLDSA.KS.H44.verify_core44 _ pk msg sig [] key hk' b hv)

/-- **DFS44G3 returns the success word iff FIPS 204 ML-DSA-44.Verify accepts** (any budget), with no hypothesis
    on SampleInBall, under `HostEnvM` for the helper of the code (`TailSpec`) and `RefillSpec`. -/
theorem dfs44g3_verify_iff_fullM (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key hS impl helper fw ksz kof)
    (RS : RefillSpec E xs impl helper fw kof hS key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true := by
  constructor
  · intro hok
    obtain ⟨a, c0, hk⟩ := hkey
    by_cases hex : ∃ n b, coreNoble .l44 (xofN (hOf hS) keccakF n) key msg sig [] = some b
    · obtain ⟨n, b, hb⟩ := hex
      have Rb := ends5_of E xs _ (dfs44g3_verify_nM key hS E xs impl helper fw ksz kof X RS po so msg sig A hml hm hs
        n b hb)
      have e := ends5_unique E xs _ _ hok Rb trivial trivial
      have hbt : b = true := by
        cases b with
        | true => rfl
        | false => exact absurd (Res.ret.inj e) verdict_ne
      subst hbt
      have hk' := key_at .l44 a c0 pk key hk a (n + 1) (Nat.le_refl _)
      have hc := hb
      rw [← core_xofN44 (fips a (n + 1)) (hOf hS) keccakF n (xofN44_hS a n)] at hc
      have hv := verify_of_core44 _ pk msg sig [] key hk' hpk (Nat.zero_le _) true hc
      refine ⟨a, n + 1, ?_⟩
      rw [← fips_standard]
      exact (FIPS204.accept_iff _ _ _ _ _ _).mpr hv
    · exfalso
      have hnone : ∀ n, coreNoble .l44 (xofN (hOf hS) keccakF n) key msg sig [] = none := by
        intro n
        cases h : coreNoble .l44 (xofN (hOf hS) keccakF n) key msg sig [] with
        | none => rfl
        | some b => exact absurd ⟨n, b, h⟩ hex
      have D := verify3_divM key hS E xs impl helper fw ksz kof X RS po so msg sig A hml hm hs hnone
      obtain ⟨m', b', hR⟩ := hok
      exact D 0 (.ret (verdict true)) m' b' trivial hR
  · intro hb
    exact ends5_of E xs _ (dfs44g3_verify_verdict_fullM pk key hkey hpk E xs impl helper fw ksz kof X RS po so msg sig
      A hml hm hs true hb)

/-- **The same, with Anthropic's ML_DSA.Verify (L7).** -/
theorem dfs44g3_verify_iff_L7_fullM (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key hS impl helper fw ksz kof)
    (RS : RefillSpec E xs impl helper fw kof hS key)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  have I := dfs44g3_verify_iff_fullM pk key hkey hpk E xs impl helper fw ksz kof X RS po so msg sig A hml hm hs
  exact ⟨I, I.trans (L7.verdict_iff .l44 pk msg sig [] (Nat.zero_le _) true)⟩

/-! Non-vacuity of the new hypotheses. -/

/-- L16d's `HelperCall` gives `HelperCallM` (so `HelperCallM` is weaker than L16d's assumption). -/
theorem HelperCallM.of_call {E : Env3} {helper : Nat} {Hm : List Nat → List Nat} (h : L16d.H.HelperCall E helper Hm) :
    HelperCallM E helper Hm :=
  ⟨fun J _ => h.call _, fun J => h.len _, fun J => h.bytes _⟩

/-- L16d's `HostEnvS` gives `HostEnvM`. -/
theorem HostEnvM.of_S {E : Env3} {xs : Nat → Nat} {key : Key} {Hm : List Nat → List Nat} {impl helper fw ksz kof : Nat}
    (h : L16d.H.HostEnvS E xs key Hm impl helper fw ksz kof) : HostEnvM E xs key Hm impl helper fw ksz kof :=
  ⟨h.code, h.hint, HelperCallM.of_call h.helperCall, h.rootSize, h.codeBytes, h.tail⟩

/-- `HelperCallM` for the helper function of the code holds in a frame whose calls to the helper answer `hS`. -/
theorem helperCallM_sat (E : Env3) (helper : Nat) :
    HelperCallM { E with toEnv := { E.toEnv with call := fun _ I => some (hS I) } } helper hS :=
  helperCallM_of _ helper (fun J _ => by
    show some (hS (wordBytes markG ++ J)) = some (shakeM J)
    rw [← mark_eq, hS_mark])

end L16i
