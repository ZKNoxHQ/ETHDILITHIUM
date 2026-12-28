/- SPDX-License-Identifier: MIT
   L13: the vacuity of L2's `code`, L2b's `code2`, L2c's `code3` and L9's `deployed5`, in Lean.

   Each of these theorems takes L2's unbounded `HelperCall` (directly, through `HelperCallS`, or through
   L3b's `CallModel4` with the helper's code fixed to L2's image) together with a hypothesis saying that
   the helper answers 136 bytes on every input whose length is not 800 (`HostEnv.shake`/`shakeLen`,
   `hrest`, `hlong`, `HelperRest.shake`/`shakeLen`). On `Kh` (2^256 + 800 zero bytes) the code returns
   2^256 + 800 bytes (`L13.helper_huge`), so the two cannot hold together.

   For each theorem there are two forms:
   - `*_core_unsat : ¬ ∃ …`, on the smallest subset of the hypotheses that is contradictory;
   - `dfq65x2_verify_*_unsat`: the binders of the deprecated theorem, verbatim, with conclusion `False`. -/
import L13.Huge
import MLDSA.KS.Helper.T.Main3
import L9.Kec
import MLDSA.KS.Helper.U.Main4

set_option autoImplicit false
set_option relaxedAutoImplicit false
set_option linter.unusedVariables false

namespace L13
open MLDSA MLDSA.KS MLDSA.KS.Evm MLDSA.KS.Evm2 MLDSA.KS.Evm3 MLDSA.KS.Evm4 MLDSA.KS.Q MLDSA.KS.Helper

theorem Kh_map_length : (Kh.map (· % 256)).length = Nh := by rw [List.length_map, Kh_length]

theorem Kh_ne_800 : Kh.length ≠ 800 := by rw [Kh_length]; exact Nh_ne_800

theorem Kh_not_covered : ¬ CoveredLen Kh.length := by
  rw [Kh_length]; unfold CoveredLen Nh; intro h; exact absurd h.1 (by decide)

theorem Kh_long : LongLen Kh.length := by
  rw [Kh_length]; unfold LongLen Nh; refine ⟨by decide, by decide, by decide, by decide⟩

/-! ## L2: `dfq65x2_verify_nist_code` (`HostEnv` with any answer function `H` of 136 bytes) -/

/-- **`HelperCall` and the fields `shake`/`shakeLen` of `HostEnv` (for any `H`) are jointly unsatisfiable.** -/
theorem code_core_unsat : ¬ ∃ (E : Env3) (helper : Nat) (hcallee : List Nat → Env3) (H : List Nat → List Nat),
    HelperCall E helper hcallee ∧ (∀ I, I.length ≠ 800 → E.toEnv.call helper I = some (H I)) ∧
      ∀ I, (H I).length = 136 := by
  rintro ⟨E, helper, hcallee, H, Hc, hs, hl⟩
  exact huge_conflict136 E helper hcallee Hc H (hs Kh Kh_ne_800) (hl Kh)

/-- `HostEnv` (any `H`) with `HelperCall`: the hypotheses `X` and `Hc` of `dfq65x2_verify_nist_code`. -/
theorem hostEnv_helperCall_unsat : ¬ ∃ (E : Env3) (key : Key) (H : List Nat → List Nat) (impl helper hash fw T : Nat)
    (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8) (hcallee : List Nat → Env3),
    Host.HostEnv E key H impl helper hash fw T callee addr dir ∧ HelperCall E helper hcallee := by
  rintro ⟨E, _, H, _, helper, _, _, _, _, _, _, hcallee, X, Hc⟩
  exact code_core_unsat ⟨E, helper, hcallee, H, Hc, X.shake, X.shakeLen⟩

/-- **The hypotheses of `MLDSA.KS.Helper.dfq65x2_verify_nist_code` (L2), verbatim, imply `False`.** -/
theorem dfq65x2_verify_nist_code_unsat (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : Host.HostEnv E key Host.shakeK impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCall E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Host.Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : Host.SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) : False :=
  hostEnv_helperCall_unsat ⟨E, key, _, impl, helper, hash, fw, T, callee, addr, dir, hcallee, X, Hc⟩

/-! ## L2b: `dfq65x2_verify_nist_code2`, `dfq65x2_verify_ctx_nist_code2` (`HelperCallS` + `hrest`) -/

/-- **`HelperCall` (a fortiori `HelperCallS`) and `hrest` are jointly unsatisfiable.** -/
theorem code2_core_unsat : ¬ ∃ (E : Env3) (helper : Nat) (hcallee : List Nat → Env3),
    HelperCall E helper hcallee ∧
      ∀ I, I.length ≠ 800 → ¬ CoveredLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))) := by
  rintro ⟨E, helper, hcallee, Hc, hrest⟩
  exact huge_conflict136 E helper hcallee Hc (fun I => Host.shakeK (I.map (· % 256)))
    (hrest Kh Kh_ne_800 Kh_not_covered) (Host.shakeK_length _)

/-- **The hypotheses of `MLDSA.KS.Helper.dfq65x2_verify_nist_code2` (L2b), verbatim, imply `False`.** -/
theorem dfq65x2_verify_nist_code2_unsat (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCallS E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hrest : ∀ I, I.length ≠ 800 → ¬ CoveredLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Host.Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : Host.SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) : False :=
  code2_core_unsat ⟨E, helper, hcallee, Hc.toHelperCall, hrest⟩

/-- **The hypotheses of `MLDSA.KS.Helper.dfq65x2_verify_ctx_nist_code2` (L2b), verbatim, imply `False`.** -/
theorem dfq65x2_verify_ctx_nist_code2_unsat (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCallS E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hrest : ∀ I, I.length ≠ 800 → ¬ CoveredLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Host.Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : Host.SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : Host.SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : Host.SigAt E.toEnv.cd (4 + co + 32) ctx)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig ctx = some b) : False :=
  code2_core_unsat ⟨E, helper, hcallee, Hc.toHelperCall, hrest⟩

/-! ## L2c: `dfq65x2_verify_nist_code3`, `dfq65x2_verify_ctx_nist_code3` (`HelperCallS` + `hlong`) -/

/-- **`HelperCall` (a fortiori `HelperCallS`) and `hlong` are jointly unsatisfiable.** -/
theorem code3_core_unsat : ¬ ∃ (E : Env3) (helper : Nat) (hcallee : List Nat → Env3),
    HelperCall E helper hcallee ∧
      ∀ I, LongLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))) := by
  rintro ⟨E, helper, hcallee, Hc, hlong⟩
  exact huge_conflict136 E helper hcallee Hc (fun I => Host.shakeK (I.map (· % 256))) (hlong Kh Kh_long)
    (Host.shakeK_length _)

/-- **The hypotheses of `MLDSA.KS.Helper.dfq65x2_verify_nist_code3` (L2c), verbatim, imply `False`.** -/
theorem dfq65x2_verify_nist_code3_unsat (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCallS E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hlong : ∀ I, LongLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po so : Nat) (msg sig : Bytes) (A : Host.Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : Host.SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) : False :=
  code3_core_unsat ⟨E, helper, hcallee, Hc.toHelperCall, hlong⟩

/-- **The hypotheses of `MLDSA.KS.Helper.dfq65x2_verify_ctx_nist_code3` (L2c), verbatim, imply `False`.** -/
theorem dfq65x2_verify_ctx_nist_code3_unsat (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key) (E : Env3)
    (impl helper hash fw T : Nat) (callee : List Nat → Env3) (addr : Nat → Nat) (dir : Nat → List UInt8)
    (X : HostEnvC E key impl helper hash fw T callee addr dir)
    (hcallee : List Nat → Env3) (Hc : HelperCallS E helper hcallee) (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (hlong : ∀ I, LongLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))))
    (hraw : ∀ K, Dec.RawCode (callee K) 1037)
    (po mo so co : Nat) (msg sig ctx : Bytes) (A : Host.Abi4 E po mo so co msg.length sig.length ctx.length)
    (hsl : sig.length = 3309) (hcl : ctx.length ≤ 255)
    (hm : Host.SigAt E.toEnv.cd (4 + mo + 32) msg) (hs : Host.SigAt E.toEnv.cd (4 + so + 32) sig)
    (hc' : Host.SigAt E.toEnv.cd (4 + co + 32) ctx)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig ctx = some b) : False :=
  code3_core_unsat ⟨E, helper, hcallee, Hc.toHelperCall, hlong⟩

/-! ## L9: `dfq65x2_verify_nist_deployed5` (`CallModel4` + helper = L2's image + `HelperRest`) -/

open MLDSA.KS.Deploy in
/-- **`CallModel4`, "the helper's code is L2's image" and `HelperRest` (any `H`) are jointly unsatisfiable.** -/
theorem deployed5_core_unsat : ¬ ∃ (E : Env3) (W : Codes) (helper : Nat) (H : List Nat → List Nat),
    CallModel4 E W ∧ W helper = helperImg ∧ HelperRest E H helper := by
  rintro ⟨E, W, helper, H, CM4, hH, R⟩
  exact huge_conflict136 E helper _ (helperCall_of_world E W CM4 helper hH) H (R.shake Kh Kh_ne_800) (R.shakeLen Kh)

open MLDSA.KS.Deploy in
/-- The same with the helper's code identified from its hash as in `deployed5` (`HH`, `CRh`, `hk`). -/
theorem deployed5_hyps_unsat : ¬ ∃ (C : Ctx) (E : Env3) (W : Codes) (helper : Nat) (H : List Nat → List Nat),
    CallModel4 E W ∧ HelperHash C E W helper ∧ (C.kec (W helper) = C.kec helperImg → W helper = helperImg) ∧
      C.kec helperImg = C.codehash helper ∧ HelperRest E H helper := by
  rintro ⟨C, E, W, helper, H, CM4, HH, CRh, hk, R⟩
  exact deployed5_core_unsat ⟨E, W, helper, H, CM4, CRh (HH.dep.symm.trans hk.symm), R⟩

open MLDSA.KS.Deploy in
/-- **The hypotheses of `L9.dfq65x2_verify_nist_deployed5`, verbatim, imply `False`.** -/
theorem dfq65x2_verify_nist_deployed5_unsat (blocksA n : Nat) (pk : Bytes) (key : Key)
    (hkey : expandNoble .l65 (fips blocksA (n + 1)) pk = some key)
    (C : Ctx) (helper : Nat) (D : CtorCtx C helper) (out : List Nat) (T : Nat) (hret : Returns C out [(T, imgLit)])
    (W : Codes) (hW : Installed W C out [(T, imgLit)])
    (E : Env3) (hE : RunsCode E (W C.self)) (CM : CallModel E W) (CM4 : CallModel4 E W) (hX : ExtCodeOf E W)
    (HH : HelperHash C E W helper)
    (CRh : C.kec (W helper) = C.kec helperImg → W helper = helperImg)
    (hk : C.kec helperImg = C.codehash helper)
    (hcdz : ∀ i, E.cdsize ≤ i → E.toEnv.cd i = 0)
    (addr : Nat → Nat) (dir : Nat → List UInt8) (K : KeyReg E W key addr dir)
    (R : HelperRest E Host.shakeK helper)
    (po so : Nat) (msg sig : Bytes) (A : Host.Abi3 E po so sig.length)
    (hml : msg.length = 32) (hm : ∀ i, i < 32 → E.toEnv.cd (36 + i) = msg.getD i 0)
    (hs : Host.SigAt E.toEnv.cd (4 + so + 32) sig)
    (hpk : pk.length = 1952)
    (hc : (FIPS204.SampleInBall .l65 (FIPS204.shake blocksA (n + 1)) (FIPS204.sigDecode .l65 sig).1).isSome)
    (b : Bool) (hb : FIPS204.Verify .l65 (FIPS204.shake blocksA (n + 1)) pk msg sig [] = some b) : False :=
  deployed5_hyps_unsat ⟨C, E, W, helper, _, CM4, HH, CRh, hk, R⟩

/-! ## L3b's world model with `hhuge` (not a deprecated theorem: a remark on `CallModelD.of_world`) -/

theorem Kh_huge : HugeLen Kh.length := by rw [Kh_length]; unfold HugeLen Nh; omega

open MLDSA.KS.Deploy in
/-- **L3b's `CallModel4`, "the helper's code is L2's image" and L10's `hhuge` are jointly unsatisfiable.**
    So the hypotheses of `L10.dfq65x2_correct` cannot be obtained from L3b's world model through
    `L10.CallModelD.of_world` when the helper is L2's image (`hH`): `CallModelD` (bounded) must be
    assumed directly, as the headline does. `L10.dfq65x2_correct_nonvacuous` builds it without
    `CallModel4`. -/
theorem callModel4_hhuge_unsat : ¬ ∃ (E : Env3) (W : Codes) (helper : Nat),
    CallModel4 E W ∧ W helper = helperImg ∧
      ∀ I, HugeLen I.length → E.toEnv.call helper I = some (Host.shakeK (I.map (· % 256))) := by
  rintro ⟨E, W, helper, CM4, hH, hhuge⟩
  exact huge_conflict136 E helper _ (helperCall_of_world E W CM4 helper hH) (fun I => Host.shakeK (I.map (· % 256)))
    (hhuge Kh Kh_huge) (Host.shakeK_length _)

end L13
