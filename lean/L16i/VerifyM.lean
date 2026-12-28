/- SPDX-License-Identifier: MIT
   L16i: `verify(bytes,bytes32,bytes)` of DFS44G3 / DFS44G3C with the helper's answers on marked inputs
   (`HelperCallM`) in place of L16d's `HelperCall`, and the one-block condition of the host stated on the
   signature (`hno1`, the first block of the helper on c̃ = sig[0, 32) supplies the 39 draws) in place of L16d's
   `hno`, which quantified over the host memory.

   For the helper function of the code (`hS I = shakeM (I.drop 32)`, L16i/Shake.lean) the XOF is FIPS 202 at
   every budget (`xof44_hS`), and `hno1` follows from the FIPS one-block condition `hc` (`hno1_of_hc`): the
   FIPS 204 theorems below have neither `hH` nor `hno`. -/
import L16i.HostM
import L16d.Verify
import L4e.ShakeM

set_option autoImplicit false
set_option linter.deprecated false

namespace L16i
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict xofOf shakeK FAILW)
open MLDSA.KS.Host.M (shakeM shakeM_length shakeM_lt shakeM_bytes)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (kHint44 kHint44_idx kHint44_cnt core_cases44 XofOf44 core_xof44 verify_core44 verdict_ne
  fips_eq_noble44 xof44_fips)
open MLDSA.KS.L5e (idxOf44 cntOf44)
open L16d.H (HCode HintCall MARK hOf TailSpec ctIn host_length host_hints)

/-- L16d's `HostEnvS` with `HelperCallM` in place of `HelperCall`. -/
structure HostEnvM (E : Env3) (xs : Nat → Nat) (key : Key) (Hm : List Nat → List Nat)
    (impl helper fw ksz kof : Nat) : Prop where
  code : HCode E impl helper fw ksz kof
  hint : ∀ sg, HintCall E fw sg
  helperCall : HelperCallM E helper Hm
  rootSize : xs (E.sload 0) = ksz
  codeBytes : ∀ i, E.extcode (E.sload 0) i < 256
  tail : TailSpec E xs impl helper fw kof Hm key

/-- The host's one-block condition on the signature: the first block of the helper on c̃ supplies 39 draws. -/
abbrev NoRefill (Hm : List Nat → List Nat) (sig : Bytes) : Prop :=
  (accepted 39 217 ((Hm (wordBytes MARK ++ (sig.take 32).map UInt8.toNat)).drop 8)).length = 39

/-- **`verify(bytes,bytes32,bytes)` of DFS44G3 returns the verdict of the base model** (rejections included),
    with `HelperCallM` and the one-block condition on the signature. -/
theorem dfs44g3_verifyM (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat)
    (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key Hm impl helper fw ksz kof)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig) (hno1 : NoRefill Hm sig)
    (b : Bool) (hb : coreNoble .l44 (xofOf (hOf Hm)) key msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  have hb0 := hb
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
    have hno : ∀ B, (accepted 39 217 ((Hm (ctIn E kof Hm (4 + so + 32) B)).drop 8)).length = 39 := by
      intro B
      rw [ct_eq E kof Hm (4 + so + 32) B sig hs (by omega)]
      exact hno1
    obtain ⟨B, M, hBl, hBb, hBw, hT, R⟩ := host_runM E xs impl helper fw ksz kof X.code Hm X.helperCall po so A'
      (X.hint _) hr hn' X.rootSize X.codeBytes hno
    exact run5_end R (X.tail po so msg sig A' hml hm hs hl hr hn' B hBl hBb hBw b hb0 M hT)

/-! The helper function of the code. -/

/-- The helper as the code computes it: SHAKE256 (bytes reduced mod 256) of what follows the marker word. -/
def hS (I : List Nat) : List Nat := shakeM (I.drop 32)

theorem wb_len (v : Nat) : (wordBytes v).length = 32 := by simp [wordBytes]

theorem hS_mark (J : List Nat) : hS (wordBytes MARK ++ J) = shakeM J := by
  unfold hS
  rw [List.drop_left' (wb_len MARK)]

/-- `HelperCallM` for `hS` from the answers of the helper on marked inputs. -/
theorem helperCallM_of (E : Env3) (helper : Nat)
    (h : ∀ J, J.length + 168 < 2 ^ 256 → E.toEnv.call helper (wordBytes markG ++ J) = some (shakeM J)) :
    HelperCallM E helper hS where
  call J hJ := by rw [hS_mark, L16i.mark_eq]; exact h J hJ
  len J := by rw [hS_mark]; exact shakeM_length J
  bytes J := by rw [hS_mark]; exact shakeM_lt J

theorem hOf_hS : hOf hS = shakeM := funext hS_mark

theorem map_toNat_lt (I : Bytes) : ∀ v ∈ I.map UInt8.toNat, v < 256 := by
  intro v hv
  obtain ⟨b, -, rfl⟩ := List.mem_map.mp hv
  exact UInt8.toNat_lt b

/-- The XOF of the base model read through `hS` is FIPS 202 at every SHAKE128 budget. -/
theorem xof44_hS (blocksA : Nat) : XofOf44 (fips blocksA 1) (hOf hS) := by
  have X := xof44_fips blocksA
  rw [hOf_hS]
  exact ⟨fun I => by rw [X.h64, shakeM_bytes _ (map_toNat_lt I)], fun I => by rw [X.h32, shakeM_bytes _ (map_toNat_lt I)],
    fun ct => by rw [X.tape, shakeM_bytes _ (map_toNat_lt ct)]⟩

/-- **The one-block condition of the host from FIPS 204**: when SampleInBall of FIPS 204 ends within the first
    block of SHAKE256(c̃), the host's first block supplies the 39 draws. -/
theorem noRefill_of_hc (blocksA : Nat) (sig : Bytes)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    NoRefill hS sig := by
  unfold NoRefill
  rw [hS_mark, shakeM_bytes _ (map_toNat_lt _)]
  rw [FIPS204.sigDecode_c, ← fips_standard] at hc
  obtain ⟨c, hc'⟩ := Option.isSome_iff_exists.mp hc
  have e := FIPS204.sampleInBall_eq .l44 (fips blocksA 1) (sig.take Level.l44.ct)
  rw [hc', Option.map_some] at e
  rw [(xof44_fips blocksA).tape] at e
  have hct : Level.l44.ct = 32 := rfl
  rw [hct] at e
  have hd : draws ((shakeK ((sig.take 32).map UInt8.toNat)).map UInt8.ofNat) =
      (shakeK ((sig.take 32).map UInt8.toNat)).drop 8 := by
    unfold draws
    rw [List.map_drop, List.map_map]
    conv => rhs; rw [← List.map_id ((shakeK ((sig.take 32).map UInt8.toNat)).drop 8)]
    rw [← List.map_drop]
    apply List.map_congr_left
    intro x hx
    have := Host.shakeK_lt _ x (List.mem_of_mem_drop hx)
    show (UInt8.ofNat x).toNat = x
    rw [show (UInt8.ofNat x).toNat = x % 256 from rfl]
    exact Nat.mod_eq_of_lt this
  rw [hd] at e
  unfold sampleNoble Ball.runN at e
  have hb : ∀ v ∈ (shakeK ((sig.take 32).map UInt8.toNat)).drop 8, v < 256 :=
    fun v hv => Host.shakeK_lt _ v (List.mem_of_mem_drop hv)
  rw [Rec.map_mod _ hb] at e
  cases hn : Ball.noble Level.l44.tau (256 - Level.l44.tau) _ Ball.zero ((shakeK ((sig.take 32).map UInt8.toNat)).drop 8) with
  | none => rw [hn] at e; cases e
  | some r => exact Rec.noble_len _ _ _ _ _ r hn

/-! The FIPS 204 theorems with the helper of the code. -/

/-- **The verdict of FIPS 204 ML-DSA-44.Verify is returned** (one-block condition `hc`), with `HelperCallM` for the
    helper function of the code: no `hH`, no `hno`. -/
theorem dfs44g3_verify_nistM (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l44 (fips blocksA 1) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key hS impl helper fw ksz kof)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l44 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l44 (FIPS204.shake blocksA 1) pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfs44g3_verifyM key hS E xs impl helper fw ksz kof X po so msg sig A hml hm hs (noRefill_of_hc blocksA sig hc) b
    (by rw [← core_xof44 (fips blocksA 1) (hOf hS) (xof44_hS blocksA)]
        exact verify_core44 (fips blocksA 1) pk msg sig [] key hkey b
          ((fips_eq_noble44 blocksA 1 pk msg sig [] key hkey hpk hc).symm.trans hb))

/-- **DFS44G3 returns the success word iff FIPS 204 ML-DSA-44.Verify accepts** (some budget), under `HostEnvM` for
    the helper of the code and the one-block condition `hc`. -/
theorem dfs44g3_verify_iffM (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key hS impl helper fw ksz kof)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true := by
  obtain ⟨a, c, hk⟩ := hkey
  have hk1 : expandNoble .l44 (fips a 1) pk = some key := by rw [MLDSA.KS.Host.expandNoble_ball .l44 a 1 c]; exact hk
  have hc1 : (FIPS204.SampleInBall .l44 (FIPS204.shake a 1) (FIPS204.sigDecode .l44 sig).1).isSome := by
    rw [L5j.sample_budget a 0 1]; exact hc
  obtain ⟨b, hb⟩ := L5j.verify_some44 a pk msg sig key hk1 hc1
  have Rb : Ends5 E xs (.ret (verdict b)) := ends5_of E xs _
    (dfs44g3_verify_nistM a pk key hk1 hpk E xs impl helper fw ksz kof X po so msg sig A hml hm hs hc1 b hb)
  have I : Ends5 E xs (.ret (verdict true)) ↔ b = true := by
    constructor
    · intro h
      have e := ends5_unique E xs _ _ h Rb trivial trivial
      cases b with
      | true => rfl
      | false => exact absurd (Res.ret.inj e) verdict_ne
    · intro h; subst h; exact Rb
  rw [I]
  constructor
  · intro h; subst h; exact ⟨a, 1, hb⟩
  · intro ⟨a', c', h'⟩
    have e1 := FIPS204.verify_stable .l44 (Nat.le_max_left a a') (Nat.le_max_left 1 c') pk msg sig [] b hb
    have e2 := FIPS204.verify_stable .l44 (Nat.le_max_right a a') (Nat.le_max_right 1 c') pk msg sig [] true h'
    rw [e1] at e2
    exact Option.some.inj e2

/-- **The same, with Anthropic's ML_DSA.Verify (L7).** -/
theorem dfs44g3_verify_iff_L7M (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : HostEnvM E xs key hS impl helper fw ksz kof)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  have I := dfs44g3_verify_iffM pk key hkey hpk E xs impl helper fw ksz kof X po so msg sig A hml hm hs hc
  exact ⟨I, I.trans (L7.verdict_iff .l44 pk msg sig [] (Nat.zero_le _) true)⟩

end L16i
