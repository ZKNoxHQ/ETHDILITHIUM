/- SPDX-License-Identifier: MIT
   L2c: the FIPS 204 theorems of DFQ65X2 with the helper given as code on every length it is called on
   by the verifier: 800 (the permutation, L2), fewer than 136 bytes but 48 (L2b), 48, 832 and 1088 (L2c).
   The hypothesis left, `hlong`, is on the lengths of at least 136 bytes other than 800, 832 and 1088,
   which the verifier never passes to the helper (its calls are on 32, 48, 64, 98, 800, 832, 1088). -/
import MLDSA.KS.Helper.S.Main2
import MLDSA.KS.Helper.T.H48
import MLDSA.KS.Helper.T.HFirst

namespace MLDSA.KS.Helper
open MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Host MLDSA.KS.Q

/-- The lengths on which the sponge path of the helper is proved (L2b and L2c). -/
def CoveredLen3 (n : Nat) : Prop := n < 136 ∨ n = 832 ∨ n = 1088

/-- The lengths left to `hlong`: at least 136 bytes, other than 800, 832 and 1088. -/
def LongLen (n : Nat) : Prop := 136 ≤ n ∧ n ≠ 800 ∧ n ≠ 832 ∧ n ≠ 1088

/-- **A call of the helper on a covered length returns `shakeK` of the input read as bytes.** -/
theorem helper_call3 (E : Env3) (helper : Nat) (callee : List Nat → Env3) (X : HelperCallS E helper callee)
    (I : List Nat) (hn : CoveredLen3 I.length) : E.toEnv.call helper I = some (shakeK (I.map (· % 256))) := by
  by_cases h48 : I.length = 48
  · have hE : HCode (callee I) sJds := ⟨X.code I, X.jdS I⟩
    have h := helper_48 (callee I) hE (I.map (· % 256)) (map_mod_bytes I) (by rw [List.length_map]; exact h48)
      (by rw [X.cd, cdOfL_mod]) (by rw [X.size, List.length_map]) 0 []
    obtain ⟨m', bb, hr⟩ := h 0
    exact X.ret I _ m' bb hr
  rcases hn with h | h | h
  · exact helper_call_short E helper callee X I ⟨h, h48⟩
  · have hE : HCode (callee I) sJds := ⟨X.code I, X.jdS I⟩
    have h := helper_832 (callee I) hE (I.map (· % 256)) (map_mod_bytes I) (by rw [List.length_map]; exact h)
      (by rw [X.cd, cdOfL_mod]) (by rw [X.size, List.length_map]) 0 []
    obtain ⟨m', bb, hr⟩ := h 0
    exact X.ret I _ m' bb hr
  · have hE : HCode (callee I) sJds := ⟨X.code I, X.jdS I⟩
    have h := helper_1088 (callee I) hE (I.map (· % 256)) (map_mod_bytes I) (by rw [List.length_map]; exact h)
      (by rw [X.cd, cdOfL_mod]) (by rw [X.size, List.length_map]) 0 []
    obtain ⟨m', bb, hr⟩ := h 0
    exact X.ret I _ m' bb hr

/-- The answers of the helper on the lengths other than 800, from the code and `hlong`. -/
theorem helper_shake3 (E : Env3) (helper : Nat) (hc : List Nat → Env3) (Hc : HelperCallS E helper hc)
    (hlong : ∀ I, LongLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256))))
    (I : List Nat) (h : I.length ≠ 800) : E.toEnv.call helper I = some (shakeH I) := by
  unfold shakeH
  rw [if_neg h]
  by_cases hcov : CoveredLen3 I.length
  · exact helper_call3 E helper hc Hc I hcov
  · apply hlong I
    unfold CoveredLen3 at hcov
    exact ⟨by omega, h, by omega, by omega⟩

theorem HostEnvC.toHostEnv3 {E : Env3} {key : Key} {impl helper hash fw T : Nat} {callee : List Nat → Env3}
    {addr : Nat → Nat} {dir : Nat → List UInt8} (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hc : List Nat → Env3) (Hc : HelperCallS E helper hc)
    (hlong : ∀ I, LongLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256)))) :
    HostEnv E key shakeH impl helper hash fw T callee addr dir :=
  X.toHostEnv hc Hc fun I h _ => helper_shake3 E helper hc Hc hlong I h |>.trans (by unfold shakeH; rw [if_neg h])

/-- `dfq65x2_verify_nist_code2` with `hrest` narrowed to `hlong` (lengths the verifier never uses). -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem dfq65x2_verify_nist_code3 (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCallS E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hlong : ∀ I, LongLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256))))
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdict b), m'), buf') :=
  dfq65x2_verify_nist_code2 blocksA n pk key hkey E impl helper hash fw T callee addr dir X hcallee Hc hcdz
    (fun I h _ => (helper_shake3 E helper hcallee Hc hlong I h).trans (by unfold shakeH; rw [if_neg h]))
    hraw po so msg sig A hml hm hs hpk hc b hb

/-- `dfq65x2_verify_ctx_nist_code2` with `hrest` narrowed to `hlong`. -/
@[deprecated "vacuous: see L10 REPORT (VACUOUS.md)" (since := "2026-12-25")]
theorem dfq65x2_verify_ctx_nist_code3 (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCallS E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hlong : ∀ I, LongLen I.length → E.toEnv.call helper I = some (shakeK (I.map (· % 256))))
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : SigAt E.toEnv.cd (4 + co + 32) ctx)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig ctx = some b) :
    ∃ m' buf', Reach4 E ((.run ⟨0, [], fun _ => 0, 0⟩, 0), []) ((.ret (verdictC b), m'), buf') :=
  dfq65x2_verify_ctx_nist_code2 blocksA n pk key hkey E impl helper hash fw T callee addr dir X hcallee Hc hcdz
    (fun I h _ => (helper_shake3 E helper hcallee Hc hlong I h).trans (by unfold shakeH; rw [if_neg h]))
    hraw po mo so co msg sig ctx A hsl hcl hm hs hc' hpk hc b hb

end MLDSA.KS.Helper
