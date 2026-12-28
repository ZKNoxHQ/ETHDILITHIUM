/- SPDX-License-Identifier: MIT
   L16d: `verify(bytes,bytes32,bytes)` of DFS44G3 / DFS44G3C from the first byte of the runtime to RETURN,
   against the verification of the base model at level .l44 and FIPS 204, with the tail as a hypothesis.

   `TailSpec`: the run from the jump into the tail (19049) with a memory `AtTail` over the host memory returns the
   verdict b of the base model (`coreNoble .l44` with the helper as XOF: H J = Hm (marker ++ J)). This is the
   statement left to the tail [19049, 48416) of the runtime and to the key contract: the replay of the draw record
   into the challenge, the decoder and the forward kernel (lot L16b), the key contract call and the inverse kernel
   (lot L16c), the final SHAKE256, the comparison with c̃ and the return (see REPORT.md for the obligations).

   dfs44g3_verify: under `TailSpec`, every verdict b of `coreNoble .l44` is returned (rejections included).
   dfs44g3_verify_noble / dfs44g3_verify_nist: the same from `verifyNoble .l44` / FIPS 204 ML-DSA-44.Verify.
   dfs44g3_verify_iff: the success word is returned iff FIPS 204 accepts. -/
import L16d.Host
import L5f.Verify44
import L5j.Nist

set_option autoImplicit false
set_option linter.deprecated false

namespace L16d.H
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Evm5 MLDSA.KS.Q
open MLDSA.KS.Host (Abi3 SigAt verdict xofOf shakeK FAILW)
open MLDSA.KS.Dec (bt accepted)
open MLDSA.KS.H44 (kHint44 kHint44_idx kHint44_cnt core_cases44 XofOf44 core_xof44 verify_core44 verdict_ne
  fips_eq_noble44 xof44_fips)
open MLDSA.KS.L5e (idxOf44 cntOf44)

/-- The XOF of the helper as the base model reads it: the helper on the marker word and the input. -/
abbrev hOf (Hm : List Nat → List Nat) : List Nat → List Nat := fun J => Hm (wordBytes MARK ++ J)

/-- **The tail, as a hypothesis**: from 19049, with the memory that the host leaves (`AtTail` over `hostMem`),
    the frame returns the verdict of the base model. -/
def TailSpec (E : Env3) (xs : Nat → Nat) (impl helper fw kof : Nat) (Hm : List Nat → List Nat) (key : Key) : Prop :=
  ∀ (po so : Nat) (msg sig : Bytes), Abi3 E po so 2420 → msg.length = 32 →
    (∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0) → SigAt E.toEnv.cd (4 + so + 32) sig → sig.length = 2420 →
    ∀ (hr : Rows), hintsNoble .l44 (idxOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32))))
      (cntOf44 (cdOfL (kHint44 E.toEnv.cd (4 + so + 32)))) = some hr →
    ∀ (B : List Nat), B.length = 128 → (∀ v ∈ B, v < 256) →
      (∀ r, r < 4 → ∀ k, (wordN 32 (fun x => B.getD x 0) (32 * r)).testBit k = (hr[r]?.getD (fun _ => false)) k) →
    ∀ (b : Bool), coreNoble .l44 (xofOf (hOf Hm)) key msg sig [] = some b →
    ∀ (M : Nat → Nat), AtTail E helper (4 + so + 32) (hostMem E kof Hm (4 + so + 32) B)
      (Hm (ctIn E kof Hm (4 + so + 32) B)) M →
      RunEnd5 E xs ⟨19049, [0xfdb52ce7, 0x24ad318, impl], M, 136⟩ (Hm (ctIn E kof Hm (4 + so + 32) B)) (.ret (verdict b))

/-- The frame around a call of `verify` of DFS44G3 / DFS44G3C: code, hint parser, helper, root key contract,
    one block of the helper on c̃ enough for SampleInBall, and the tail. -/
structure HostEnvS (E : Env3) (xs : Nat → Nat) (key : Key) (Hm : List Nat → List Nat)
    (impl helper fw ksz kof : Nat) : Prop where
  code : HCode E impl helper fw ksz kof
  hint : ∀ sg, HintCall E fw sg
  helperCall : HelperCall E helper Hm
  rootSize : xs (E.sload 0) = ksz
  codeBytes : ∀ i, E.extcode (E.sload 0) i < 256
  tail : TailSpec E xs impl helper fw kof Hm key

/-- **`verify(bytes,bytes32,bytes)` of DFS44G3 returns the verdict of the base model** (rejections included). -/
theorem dfs44g3_verify (key : Key) (Hm : List Nat → List Nat) (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat)
    (X : HostEnvS E xs key Hm impl helper fw ksz kof)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hno : ∀ B, (accepted 39 217 ((Hm (ctIn E kof Hm (4 + so + 32) B)).drop 8)).length = 39)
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
    obtain ⟨B, M, hBl, hBb, hBw, hT, R⟩ := host_run E xs impl helper fw ksz kof X.code Hm X.helperCall po so A'
      (X.hint _) hr hn' X.rootSize X.codeBytes hno
    exact run5_end R (X.tail po so msg sig A' hml hm hs hl hr hn' B hBl hBb hBw b hb0 M hT)

/-- The same from `verifyNoble .l44` on the public key whose expansion is `key`, for an XOF that the helper
    computes. -/
theorem dfs44g3_verify_noble (X0 : Xof) (Hm : List Nat → List Nat) (hx : XofOf44 X0 (hOf Hm)) (pk : Bytes)
    (key : Key) (hkey : expandNoble .l44 X0 pk = some key) (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat)
    (X : HostEnvS E xs key Hm impl helper fw ksz kof)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hno : ∀ B, (accepted 39 217 ((Hm (ctIn E kof Hm (4 + so + 32) B)).drop 8)).length = 39)
    (b : Bool) (hb : verifyNoble .l44 X0 pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) :=
  dfs44g3_verify key Hm E xs impl helper fw ksz kof X po so msg sig A hml hm hs hno b
    (by rw [← core_xof44 X0 (hOf Hm) hx]; exact verify_core44 X0 pk msg sig [] key hkey b hb)

/-- The same from FIPS 204 ML-DSA-44.Verify, for the helper that computes SHAKE256 behind its marker. -/
theorem dfs44g3_verify_nist (blocksA : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l44 (fips blocksA 1) pk = some key) (hpk : pk.length = 1312)
    (Hm : List Nat → List Nat) (hH : ∀ J, Hm (wordBytes MARK ++ J) = shakeK J)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : HostEnvS E xs key Hm impl helper fw ksz kof)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hno : ∀ B, (accepted 39 217 ((Hm (ctIn E kof Hm (4 + so + 32) B)).drop 8)).length = 39)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake blocksA 1) (FIPS204.sigDecode .l44 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l44 (FIPS204.shake blocksA 1) pk msg sig [] = some b) :
    RunEnd5 E xs ⟨0, [], fun _ => 0, 0⟩ [] (.ret (verdict b)) := by
  have hx : XofOf44 (fips blocksA 1) (hOf Hm) := by
    have e : hOf Hm = shakeK := funext hH
    rw [e]; exact xof44_fips blocksA
  exact dfs44g3_verify_noble (fips blocksA 1) Hm hx pk key hkey E xs impl helper fw ksz kof X po so msg sig A hml hm hs hno b
    ((fips_eq_noble44 blocksA 1 pk msg sig [] key hkey hpk hc).symm.trans hb)

/-- **DFS44G3 returns the success word iff FIPS 204 ML-DSA-44.Verify accepts** (some budget), under `HostEnvS`. -/
theorem dfs44g3_verify_iff (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (Hm : List Nat → List Nat) (hH : ∀ J, Hm (wordBytes MARK ++ J) = shakeK J)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : HostEnvS E xs key Hm impl helper fw ksz kof)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hno : ∀ B, (accepted 39 217 ((Hm (ctIn E kof Hm (4 + so + 32) B)).drop 8)).length = 39)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true := by
  obtain ⟨a, c, hk⟩ := hkey
  have hk1 : expandNoble .l44 (fips a 1) pk = some key := by rw [MLDSA.KS.Host.expandNoble_ball .l44 a 1 c]; exact hk
  have hc1 : (FIPS204.SampleInBall .l44 (FIPS204.shake a 1) (FIPS204.sigDecode .l44 sig).1).isSome := by
    rw [L5j.sample_budget a 0 1]; exact hc
  obtain ⟨b, hb⟩ := L5j.verify_some44 a pk msg sig key hk1 hc1
  have Rb : Ends5 E xs (.ret (verdict b)) := ends5_of E xs _
    (dfs44g3_verify_nist a pk key hk1 hpk Hm hH E xs impl helper fw ksz kof X po so msg sig A hml hm hs hno hc1 b hb)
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
theorem dfs44g3_verify_iff_L7 (pk : Bytes) (key : Key)
    (hkey : ∃ a c, expandNoble .l44 (fips a c) pk = some key) (hpk : pk.length = 1312)
    (Hm : List Nat → List Nat) (hH : ∀ J, Hm (wordBytes MARK ++ J) = shakeK J)
    (E : Env3) (xs : Nat → Nat) (impl helper fw ksz kof : Nat) (X : HostEnvS E xs key Hm impl helper fw ksz kof)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hno : ∀ B, (accepted 39 217 ((Hm (ctIn E kof Hm (4 + so + 32) B)).drop 8)).length = 39)
    (hc : (FIPS204.SampleInBall .l44 (FIPS204.shake 0 1) (FIPS204.sigDecode .l44 sig).1).isSome) :
    (Ends5 E xs (.ret (verdict true)) ↔ FIPS204.Verdict .l44 pk msg sig [] true) ∧
    (Ends5 E xs (.ret (verdict true)) ↔ L7.AVerify .l44 pk msg sig [] = some true) := by
  have I := dfs44g3_verify_iff pk key hkey hpk Hm hH E xs impl helper fw ksz kof X po so msg sig A hml hm hs hno hc
  exact ⟨I, I.trans (L7.verdict_iff .l44 pk msg sig [] (Nat.zero_le _) true)⟩

end L16d.H
